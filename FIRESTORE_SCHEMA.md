# Firestore Schema

All monetary fields use integer pesewas.

## users/{uid}

- fullName: string
- dateOfBirth: string
- gender: string
- phone: string
- email: string
- address: string
- ghanaCardNumber: string
- memberId: string
- role: `customer | branchOfficer | admin | superAdmin`
- mobileVerified: boolean
- kycStatus: `pending | approved | rejected`
- branch: string
- transactionPinHash: string
- twoFactorEnabled: boolean
- biometricEnabled: boolean
- createdAt: timestamp

## accounts/{accountId}

- ownerUid: string
- accountNumber: string
- name: string
- type: `daily_savings | shares | fixed_deposit`
- balancePesewas: integer
- status: `active | inactive`
- branch: string

## transactions/{transactionId}

- ownerUid: string
- accountId: string
- action: `deposit | withdrawal | payment | purchase`
- type: string
- amountPesewas: integer
- feesPesewas: integer
- status: `pending | completed | failed | reversed`
- reference: string
- provider: string
- createdAt: timestamp

## loans/{loanId}

- ownerUid: string
- product: `Susu | Personal | Business`
- principalPesewas: integer
- interestPesewas: integer
- feePesewas: integer
- totalRepayablePesewas: integer
- paidPesewas: integer
- remainingPesewas: integer
- purpose: string
- dueDate: timestamp
- status: `pending | active | rejected | completed`
- createdAt: timestamp

## investments/{investmentId}

- ownerUid: string
- product: `Cash Plus Fixed Deposit`
- principalPesewas: integer
- interestRate: number
- durationMonths: integer
- maturityAmountPesewas: integer
- currency: `GHS`
- maturityDate: timestamp
- status: `pending | active | matured | rejected`

## shares/{shareId}

- ownerUid: string
- quantity: integer
- pricePerSharePesewas: integer
- totalPesewas: integer
- status: `pending | active | cancelled`

## notifications/{notificationId}

- ownerUid: string
- title: string
- body: string
- type: string
- read: boolean
- createdAt: timestamp

## scores/{uid}

- creditScore: integer
- creditBreakdown: map
- affordabilityScore: integer
- affordabilityBreakdown: map
- updatedAt: timestamp
