import * as admin from "firebase-admin";
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {onSchedule} from "firebase-functions/v2/scheduler";
import {defineSecret} from "firebase-functions/params";
import axios from "axios";
import {
  createHash,
  randomBytes,
  randomInt,
  scrypt,
  timingSafeEqual,
} from "crypto";
export * from "./scoring";

admin.initializeApp();

const db = admin.firestore();
const RESEND_API_KEY = defineSecret("RESEND_API_KEY");
const UNVERIFIABLE_PASSWORD_HASH =
  `scrypt$${"00".repeat(16)}$${"00".repeat(64)}`;

function sha256(value: string): string {
  return createHash("sha256").update(value).digest("hex");
}

function normalizedPhone(value: string): string {
  const digits = value.replace(/\D/g, "");
  if (digits.startsWith("233") && digits.length === 12) return `+${digits}`;
  if (digits.startsWith("0") && digits.length === 10) return `+233${digits.slice(1)}`;
  return value.startsWith("+") ? `+${digits}` : digits;
}

function derivePasswordHash(password: string, salt: Buffer): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    scrypt(password, salt, 64, (error, derivedKey) => {
      if (error) {
        reject(error);
      } else {
        resolve(derivedKey);
      }
    });
  });
}

async function hashPassword(password: string): Promise<string> {
  const salt = randomBytes(16);
  const derivedKey = await derivePasswordHash(password, salt);
  return `scrypt$${salt.toString("hex")}$${derivedKey.toString("hex")}`;
}

async function verifyPassword(password: string, encodedHash: string): Promise<boolean> {
  const [algorithm, saltHex, keyHex] = encodedHash.split("$");
  if (algorithm !== "scrypt" || !/^[a-f0-9]{32}$/i.test(saltHex ?? "") ||
      !/^[a-f0-9]{128}$/i.test(keyHex ?? "")) {
    return false;
  }
  const salt = Buffer.from(saltHex, "hex");
  const expected = Buffer.from(keyHex, "hex");
  const actual = await derivePasswordHash(password, salt);
  return timingSafeEqual(actual, expected);
}

async function findUserByIdentifier(identifier: string) {
  const normalized = identifier.trim().toUpperCase();
  const byMemberId = await db.collection("users")
    .where("memberId", "==", normalized)
    .limit(1)
    .get();
  if (!byMemberId.empty) return byMemberId.docs[0];

  const phone = normalizedPhone(normalized);
  const phoneDigits = phone.replace(/\D/g, "");
  const phoneCandidates = new Set([normalized, phone, phoneDigits]);
  if (phoneDigits.startsWith("233") && phoneDigits.length === 12) {
    phoneCandidates.add(`0${phoneDigits.slice(3)}`);
  }
  for (const candidate of phoneCandidates) {
    const result = await db.collection("users")
      .where("phone", "==", candidate)
      .limit(1)
      .get();
    if (!result.empty) return result.docs[0];
  }
  return null;
}

async function reserveResetRequest(targets: string[]): Promise<boolean> {
  const refs = [...new Set(targets)].map((target) =>
    db.collection("passwordResetRateLimits").doc(sha256(target)),
  );
  const now = Date.now();
  const windowStart = now - 60 * 60 * 1000;
  return db.runTransaction(async (transaction) => {
    const snapshots = await Promise.all(refs.map((ref) => transaction.get(ref)));
    const recentRequests = snapshots.map((snapshot) =>
      (snapshot.data()?.requestTimestamps as number[] | undefined)
        ?.filter((timestamp) => timestamp > windowStart) ?? [],
    );
    if (recentRequests.some((timestamps) => timestamps.length >= 3)) {
      return false;
    }

    refs.forEach((ref, index) => {
      transaction.set(ref, {
        requestTimestamps: [...recentRequests[index], now],
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    });
    return true;
  });
}

function requireAuth(auth: unknown) {
  if (!auth) throw new HttpsError("unauthenticated", "Authentication required");
}

export const registerMember = onCall(
  {enforceAppCheck: true},
  async (request) => {
    requireAuth(request.auth);
    const uid = request.auth!.uid;
    const phone = normalizedPhone(String(request.data.phone ?? ""));
    const verifiedPhone = String(request.auth!.token.phone_number ?? "");
    const fullName = String(request.data.fullName ?? "").trim();
    const dateOfBirth = String(request.data.dateOfBirth ?? "").trim();
    const gender = String(request.data.gender ?? "");
    const email = String(request.data.email ?? "").trim().toLowerCase();
    const address = String(request.data.address ?? "").trim();
    const ghanaCardNumber = String(request.data.ghanaCardNumber ?? "")
      .trim()
      .toUpperCase();
    const password = String(request.data.password ?? "");
    if (!phone || phone !== verifiedPhone ||
        !/^\+233\d{9}$/.test(phone) ||
        fullName.length < 2 || fullName.length > 120 ||
        !dateOfBirth || address.length < 3 || address.length > 300 ||
        !["Male", "Female", "Other"].includes(gender) ||
        !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) ||
        ghanaCardNumber.length < 5 || ghanaCardNumber.length > 40 ||
        password.length < 8 || password.length > 128) {
      throw new HttpsError("invalid-argument", "Check the registration details and try again.");
    }

    const userRef = db.collection("users").doc(uid);
    const credentialsRef = db.collection("loginCredentials").doc(uid);
    const passwordHash = await hashPassword(password);
    await db.runTransaction(async (transaction) => {
      const user = await transaction.get(userRef);
      if (user.exists) {
        throw new HttpsError("already-exists", "This member account is already registered.");
      }
      transaction.create(userRef, {
        fullName,
        dateOfBirth,
        gender,
        phone,
        email,
        address,
        ghanaCardNumber,
        mobileVerified: true,
        kycStatus: "pending",
        role: "customer",
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      transaction.create(credentialsRef, {
        passwordHash,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    });
    return {registered: true};
  },
);

export const verifyMemberLogin = onCall(
  {enforceAppCheck: true},
  async (request) => {
    const identifier = String(request.data.identifier ?? "").trim().toUpperCase();
    const password = String(request.data.password ?? "");
    if (!identifier) {
      throw new HttpsError("unauthenticated", "Invalid Member ID or password.");
    }

    const user = await findUserByIdentifier(identifier);
    if (!user ||
        user.get("role") !== "customer" ||
        user.get("kycStatus") !== "approved") {
      throw new HttpsError("unauthenticated", "Invalid Member ID or password.");
    }

    const credentials = user
      ? await db.collection("loginCredentials").doc(user.id).get()
      : null;
    if (!credentials?.exists || !credentials.get("passwordHash")) {
      const customToken = await admin.auth().createCustomToken(user.id);
      return {setupRequired: true, customToken};
    }

    if (password.length < 8 || password.length > 128) {
      throw new HttpsError("unauthenticated", "Invalid Member ID or password.");
    }
    const storedHash = credentials?.get("passwordHash");
    const passwordMatches = await verifyPassword(
      password,
      typeof storedHash === "string" ? storedHash : UNVERIFIABLE_PASSWORD_HASH,
    );
    if (!user || !credentials?.exists || !passwordMatches ||
        user.get("role") !== "customer" ||
        user.get("kycStatus") !== "approved") {
      throw new HttpsError("unauthenticated", "Invalid Member ID or password.");
    }

    const customToken = await admin.auth().createCustomToken(user.id);
    return {customToken};
  },
);

export const setMemberPassword = onCall(
  {enforceAppCheck: true},
  async (request) => {
    requireAuth(request.auth);
    const password = String(request.data.password ?? "");
    if (password.length < 8 || password.length > 128) {
      throw new HttpsError("invalid-argument", "Password must be at least 8 characters.");
    }
    const passwordHash = await hashPassword(password);
    await Promise.all([
      admin.auth().updateUser(request.auth!.uid, {password}),
      db.collection("loginCredentials").doc(request.auth!.uid).set({
        passwordHash,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }),
    ]);
    return {updated: true};
  },
);

export const deleteMyAccount = onCall(
  {enforceAppCheck: true},
  async (request) => {
    requireAuth(request.auth);
    if (request.data.confirm !== true) {
      throw new HttpsError("invalid-argument", "Account deletion was not confirmed.");
    }

    const uid = request.auth!.uid;
    const authTime = Number(request.auth!.token.auth_time);
    const authAge = Date.now() - authTime * 1000;
    if (!Number.isFinite(authTime) || authAge < 0 ||
        authAge > 10 * 60 * 1000) {
      throw new HttpsError(
        "failed-precondition",
        "Sign in again before deleting your account.",
      );
    }

    const userRef = db.collection("users").doc(uid);
    const profile = await userRef.get();
    const phone = normalizedPhone(String(profile.get("phone") ?? ""));
    const email = String(profile.get("email") ?? "").trim().toLowerCase();
    const memberId = String(profile.get("memberId") ?? "").trim().toUpperCase();
    const writer = db.bulkWriter();

    const [notifications, accessRequests, accounts] = await Promise.all([
      db.collection("notifications").where("ownerUid", "==", uid).get(),
      phone
        ? db.collection("loginAccessRequests").where("phone", "==", phone).get()
        : Promise.resolve(null),
      db.collection("accounts").where("ownerUid", "==", uid).get(),
    ]);

    for (const document of notifications.docs) writer.delete(document.ref);
    if (accessRequests) {
      for (const document of accessRequests.docs) writer.delete(document.ref);
    }
    for (const account of accounts.docs) {
      writer.update(account.ref, {
        status: "closed",
        closedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }

    for (const collectionName of [
      "loans",
      "investments",
      "shares",
      "hirePurchases",
      "insurance",
    ]) {
      const pendingRequests = await db.collection(collectionName)
        .where("ownerUid", "==", uid)
        .where("status", "==", "pending")
        .get();
      for (const document of pendingRequests.docs) writer.delete(document.ref);
    }

    for (const collectionName of [
      "loginCredentials",
      "passwordResets",
      "scores",
      "users",
    ]) {
      writer.delete(db.collection(collectionName).doc(uid));
    }
    if (memberId) {
      writer.delete(db.collection("memberIds").doc(sha256(memberId)));
    }
    if (phone) {
      writer.delete(
        db.collection("loginAccessRateLimits").doc(sha256(phone)),
      );
      writer.delete(
        db.collection("passwordResetRateLimits").doc(sha256(`phone:${phone}`)),
      );
    }
    if (email) {
      writer.delete(
        db.collection("passwordResetRateLimits").doc(sha256(`email:${email}`)),
      );
    }

    await writer.close();
    await admin.auth().deleteUser(uid);
    return {deleted: true};
  },
);

export const submitLoginAccessRequest = onCall(
  {enforceAppCheck: true},
  async (request) => {
    const fullName = String(request.data.fullName ?? "").trim();
    const phone = normalizedPhone(String(request.data.phone ?? ""));
    const memberId = String(request.data.memberId ?? "").trim();
    const ghanaCardNumber = String(request.data.ghanaCardNumber ?? "")
      .trim()
      .toUpperCase();
    const branch = String(request.data.branch ?? "").trim();
    if (fullName.length < 2 || fullName.length > 120 ||
        !/^\+233\d{9}$/.test(phone) ||
        memberId.length > 64 ||
        ghanaCardNumber.length < 5 || ghanaCardNumber.length > 40 ||
        !["Adenta Branch", "Adenta Head Office"].includes(branch)) {
      throw new HttpsError("invalid-argument", "Check the request details and try again.");
    }

    const rateLimitRef = db.collection("loginAccessRateLimits").doc(sha256(phone));
    const now = Date.now();
    const windowStart = now - 60 * 60 * 1000;
    const allowed = await db.runTransaction(async (transaction) => {
      const snapshot = await transaction.get(rateLimitRef);
      const timestamps = (snapshot.data()?.requestTimestamps as number[] | undefined)
        ?.filter((timestamp) => timestamp > windowStart) ?? [];
      if (timestamps.length >= 3) return false;
      transaction.set(rateLimitRef, {
        requestTimestamps: [...timestamps, now],
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return true;
    });
    if (!allowed) {
      throw new HttpsError("resource-exhausted", "Too many requests. Try again later.");
    }

    await db.collection("loginAccessRequests").add({
      fullName,
      phone,
      memberId,
      ghanaCardNumber,
      branch,
      status: "pending",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return {submitted: true};
  },
);

export const assignMemberId = onCall(
  {enforceAppCheck: true},
  async (request) => {
    requireAuth(request.auth);
    const targetUid = String(request.data.userId ?? "").trim();
    const memberId = String(request.data.memberId ?? "").trim().toUpperCase();
    if (!targetUid || !/^[A-Z0-9][A-Z0-9-]{2,63}$/.test(memberId)) {
      throw new HttpsError("invalid-argument", "Enter a valid Member ID.");
    }

    const adminRef = db.collection("users").doc(request.auth!.uid);
    const userRef = db.collection("users").doc(targetUid);
    const memberIdRef = db.collection("memberIds").doc(sha256(memberId));
    await db.runTransaction(async (transaction) => {
      const adminProfile = await transaction.get(adminRef);
      if (!["admin", "branchOfficer", "superAdmin"].includes(
        String(adminProfile.get("role") ?? ""),
      )) {
        throw new HttpsError("permission-denied", "Administrator access required.");
      }

      const user = await transaction.get(userRef);
      if (!user.exists || user.get("role") !== "customer") {
        throw new HttpsError("not-found", "Member account not found.");
      }
      const currentMemberId = String(user.get("memberId") ?? "");
      const currentMappingRef = currentMemberId
        ? db.collection("memberIds").doc(sha256(currentMemberId))
        : null;
      const [mapping, currentMapping] = await Promise.all([
        transaction.get(memberIdRef),
        currentMappingRef && currentMemberId !== memberId
          ? transaction.get(currentMappingRef)
          : Promise.resolve(null),
      ]);
      if (mapping.exists && mapping.get("uid") !== targetUid) {
        throw new HttpsError("already-exists", "That Member ID is already assigned.");
      }

      if (currentMappingRef && currentMemberId !== memberId &&
          currentMapping?.get("uid") === targetUid) {
        transaction.delete(currentMappingRef);
      }
      transaction.set(memberIdRef, {
        uid: targetUid,
        assignedAt: admin.firestore.FieldValue.serverTimestamp(),
        assignedBy: request.auth!.uid,
      });
      transaction.update(userRef, {memberId});
    });
    return {assigned: true};
  },
);

export const requestPasswordReset = onCall(
  {enforceAppCheck: true, secrets: [RESEND_API_KEY]},
  async (request) => {
    const identifier = String(request.data.memberIdOrPhone ?? "").trim();
    if (!identifier) {
      throw new HttpsError("invalid-argument", "Member ID or phone is required");
    }

    const user = await findUserByIdentifier(identifier);
    const email = String(user?.get("email") ?? "").trim().toLowerCase();
    const phone = user
      ? normalizedPhone(String(user.get("phone") ?? ""))
      : "";
    const rateLimitTargets: string[] = [];
    if (email) rateLimitTargets.push(`email:${email}`);
    if (phone) rateLimitTargets.push(`phone:${phone}`);
    if (rateLimitTargets.length === 0) {
      const normalizedIdentifier = normalizedPhone(identifier);
      if (/^\+233\d{9}$/.test(normalizedIdentifier)) {
        rateLimitTargets.push(`phone:${normalizedIdentifier}`);
      } else {
        rateLimitTargets.push(`identifier:${identifier.toLowerCase()}`);
      }
    }
    const allowed = await reserveResetRequest(rateLimitTargets);
    if (!allowed) {
      return {
        sent: false,
        error: "Too many reset requests. Try again in an hour.",
      };
    }

    if (!user) return {sent: false, error: "Could not send reset code"};

    if (!email) {
      return {sent: false, channel: "phone", needsPhoneAuth: true};
    }

    const uid = String(user.get("uid") ?? user.id);
    const otp = randomInt(0, 1000000).toString().padStart(6, "0");
    const resetRef = db.collection("passwordResets").doc(uid);
    await resetRef.set({
      otpHash: sha256(otp),
      expiresAt: admin.firestore.Timestamp.fromMillis(Date.now() + 5 * 60 * 1000),
      attempts: 0,
      channel: "email",
    });

    try {
      const response = await axios.post(
        "https://api.resend.com/emails",
        {
          from: "G-Value Siti Finance <noreply@gvaluesitifinance.com>",
          to: [email],
          subject: "Your G-Value Password Reset Code",
          text: `Your G-Value password reset code is ${otp}. It expires in 5 minutes.`,
        },
        {
          headers: {
            Authorization: `Bearer ${RESEND_API_KEY.value()}`,
            "Content-Type": "application/json",
          },
          timeout: 10000,
        },
      );
      if (response.status < 200 || response.status >= 300) {
        await resetRef.delete();
        return {sent: false, error: "Could not send email"};
      }
      return {sent: true, channel: "email"};
    } catch {
      await resetRef.delete();
      console.error("Password reset email delivery failed.");
      return {sent: false, error: "Could not send email"};
    }
  },
);

export const verifyOtpAndReset = onCall({enforceAppCheck: true}, async (request) => {
  const identifier = String(request.data.memberIdOrPhone ?? "").trim();
  const otp = String(request.data.otp ?? "").trim();
  const newPassword = String(request.data.newPassword ?? "");
  if (!identifier || !/^\d{6}$/.test(otp) || newPassword.length < 8) {
    throw new HttpsError("invalid-argument", "Invalid reset details");
  }

  const user = await findUserByIdentifier(identifier);
  if (!user) return {success: false, error: "Invalid code"};

  const uid = String(user.get("uid") ?? user.id);
  const ref = db.collection("passwordResets").doc(uid);
  const otpHash = sha256(otp);
  const verified = await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(ref);
    if (!snapshot.exists) return {success: false, error: "Code expired"};
    const data = snapshot.data()!;
    if (Date.now() >= data.expiresAt.toMillis()) {
      transaction.delete(ref);
      return {success: false, error: "Code expired"};
    }
    if (Number(data.attempts) >= 3) {
      transaction.delete(ref);
      return {success: false, error: "Too many attempts"};
    }

    const storedHash = String(data.otpHash ?? "");
    const matches = /^[a-f0-9]{64}$/.test(storedHash) &&
      timingSafeEqual(Buffer.from(otpHash, "hex"), Buffer.from(storedHash, "hex"));
    if (!matches) {
      const attempts = Number(data.attempts) + 1;
      if (attempts >= 3) {
        transaction.delete(ref);
        return {success: false, error: "Too many attempts"};
      }
      transaction.update(ref, {attempts});
      return {success: false, error: "Wrong code"};
    }
    transaction.delete(ref);
    return {success: true};
  });

  if (!verified.success) return verified;
  const passwordHash = await hashPassword(newPassword);
  await Promise.all([
    admin.auth().updateUser(uid, {password: newPassword}),
    db.collection("loginCredentials").doc(uid).set({
      passwordHash,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }),
  ]);
  return {success: true};
});

export const deleteExpiredPasswordResets = onSchedule("every 60 minutes", async () => {
  const expired = await db.collection("passwordResets")
    .where("expiresAt", "<=", admin.firestore.Timestamp.now())
    .limit(500)
    .get();
  if (expired.empty) return;
  const batch = db.batch();
  expired.docs.forEach((document) => batch.delete(document.ref));
  await batch.commit();
});

