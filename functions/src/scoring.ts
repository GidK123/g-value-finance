import * as admin from "firebase-admin";
import {onDocumentCreated} from "firebase-functions/v2/firestore";

const db = admin.firestore();

export const calculateCreditScoreOnDeposit = onDocumentCreated(
  "depositEvents/{eventId}",
  async (event) => {
    const data = event.data?.data();
    if (!data) return;
    const uid = data.ownerUid as string;
    const deposits = await db.collection("depositEvents")
      .where("ownerUid", "==", uid)
      .get();

    const amountDepositedPesewas = deposits.docs.reduce(
      (sum, doc) => sum + (Number(doc.data().amountPesewas) || 0),
      0,
    );
    const count = deposits.size;
    const average = count ? amountDepositedPesewas / count : 0;
    let lastDeposit = 0;
    deposits.docs.forEach((doc) => {
      const at = doc.data().at?.toMillis?.() ?? 0;
      if (at > lastDeposit) lastDeposit = at;
    });
    const daysSince = lastDeposit
      ? Math.floor((Date.now() - lastDeposit) / 86400000)
      : 365;

    const depositFrequency = Math.min(100, count * 5);
    const depositedAmount = Math.min(100, Math.floor(amountDepositedPesewas / 10000));
    const averageSize = Math.min(50, Math.floor(average / 5000));
    const recentActivity = Math.max(0, 50 - daysSince);

    const loanPayments = await db.collection("loanPayments")
      .where("ownerUid", "==", uid)
      .get();
    const repaidPesewas = loanPayments.docs
      .filter((doc) => doc.data().status === "completed")
      .reduce((sum, doc) => sum + (Number(doc.data().amountPesewas) || 0), 0);
    const loanRepaid = Math.min(100, Math.floor(repaidPesewas / 10000));

    const onTime = loanPayments.docs.filter(
      (doc) => doc.data().status === "completed" && doc.data().onTime === true,
    ).length;
    const onTimeRepayments = Math.min(100, onTime * 10);

    const account = await db.collection("accounts")
      .where("ownerUid", "==", uid)
      .limit(1)
      .get();
    const balancePesewas = account.empty
      ? 0
      : Number(account.docs[0].data().balancePesewas) || 0;
    const accountBalance = Math.min(100, Math.floor(balancePesewas / 10000));

    const total = Math.min(
      600,
      depositFrequency + depositedAmount + averageSize + recentActivity +
      loanRepaid + onTimeRepayments + accountBalance,
    );
    await db.collection("scores").doc(uid).set({
      creditScore: total,
      creditBreakdown: {
        depositFrequency,
        depositedAmount,
        averageSize,
        recentActivity,
        loanRepaid,
        onTimeRepayments,
        accountBalance,
      },
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
  },
);

export const calculateAffordabilityScoreOnDeposit = onDocumentCreated(
  "depositEvents/{eventId}",
  async (event) => {
    const data = event.data?.data();
    if (!data) return;
    const uid = data.ownerUid as string;
    const deposits = await db.collection("depositEvents")
      .where("ownerUid", "==", uid)
      .get();
    const loans = await db.collection("loans")
      .where("ownerUid", "==", uid)
      .where("status", "==", "active")
      .get();

    const depositCount = deposits.size;
    const savingActivity = Math.min(20, depositCount * 2);
    const owedPesewas = loans.docs.reduce(
      (sum, doc) => sum + (Number(doc.data().remainingPesewas) || 0),
      0,
    );
    const fundsVsOwe = owedPesewas === 0 ? 50 : 25;
    const repaymentHabit = 30;
    const total = fundsVsOwe + repaymentHabit + savingActivity;

    await db.collection("scores").doc(uid).set({
      affordabilityScore: Math.min(100, total),
      affordabilityBreakdown: {
        fundsVsOwe,
        repaymentHabit,
        savingActivity,
      },
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
  },
);
