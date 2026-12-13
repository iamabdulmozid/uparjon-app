# API changes — 2026-12-03

Fixes and features from the ninth audit pass
(`docs/reviews/2026-12-02-advertising-finance-wallet-withdrawal-mobile-gap-audit-9.md`), migration V129. Errors are
`ErrorResponse` (`success`, `errorCode`, `message`). Branch on `errorCode` and show `message`.

## Mobile app

| # | Change | App action |
| --- | --- | --- |
| 1 | **Names are checked.** `POST /api/v1/auth/register` (`fullName`) and `PUT /api/v1/mobile/profile` (`firstName`, `lastName`) answer **400** (validation) for a name that does not start with a letter or holds anything but letters, marks, digits, spaces, `.`, `'` and `-` (at most 100 characters for profile names). Bangla and other scripts are accepted. | Show the field error; optionally check the same pattern before sending: `^[\p{L}\p{M}][\p{L}\p{M}\p{N} .'\-]*$` |
| 2 | **Money owed blocks withdrawals.** A user whose top-up was charged back by bKash or SSLCommerz after it was spent owes the platform the difference. Until it is recovered, asking for a withdrawal answers **409 `CLAWBACK_OUTSTANDING`** (the existing code; its message now also mentions a reversed top-up). New money in the wallet pays it back first. The wallet history shows `CHARGEBACK` and `RECEIVABLE_RECOVERY` entries (both debits). | Show the message; label the two new transaction types ("Top-up charged back", "Recovery of money owed") |

Nothing else changes for the app.

## Advertiser portal

| # | Change | Client action |
| --- | --- | --- |
| 3 | **A paid campaign stays with its company.** Changing `companyId` on a campaign that is not a draft, under review, rejected or awaiting payment, or that has any ledger entry, answers **409 `CAMPAIGN_COMPANY_LOCKED`**. | Show the message |
| 4 | **A company that owes the platform.** While a company has an open receivable (a reversed deposit shortfall or a top-up chargeback), funding a campaign from the company wallet, and asking for, approving or claiming a company withdrawal, answer **409 `RECEIVABLE_OUTSTANDING`**. Its running campaigns are paused as an admin pause when the receivable opens. Money that reaches the wallet (a deposit or a top-up) pays the receivable first; a job retries every hour. | Show the message |

## Back office

- **Releasing a manual payout claim** (`POST /admin/withdrawals/{id}/release`, `POST /admin/companies/withdrawals/{withdrawalId}/release`):
  the person who claimed it releases it at any time. Anyone else needs `ROLE_FINANCE_MANAGER` (or admin), and only once
  the claim is older than `withdrawal.claim.stale-minutes` (60): 403 `WITHDRAWAL_RELEASE_NOT_ALLOWED`, 409
  `WITHDRAWAL_CLAIM_NOT_STALE`. After a release, neither the releaser nor the released claimant can fail or reject the
  withdrawal (403 `WITHDRAWAL_RELEASE_SAME_PERSON`). A released withdrawal that is then failed or rejected raises a
  `WITHDRAWAL_RELEASED_THEN_REFUNDED` event. The finance manager now has the release routes.
- **Payout references.** Marking a manual payout paid checks the reference: a bKash TrxID is 10 letters and digits;
  others are 4 to 64 letters, digits and `- _ / .` (400 `PAYOUT_REFERENCE_INVALID`). It is stored upper-case. A
  reference already on another user or company withdrawal is refused (409 `PAYOUT_REFERENCE_USED`); V129 adds unique
  indexes when the existing data allows.
- **Reward review.** `POST /admin/rewards/{id}/approve` and `/reject` answer 403 `HELD_REWARD_SAME_PERSON` when the
  reviewer earned the reward. Automatic settlement and expiry are unchanged.
- **CSV exports.** The wallet, transaction, user, category and advertiser campaign exports prefix `'` to a cell that
  starts with `=`, `+`, `-`, `@`, a tab or a carriage return.
- **Ledger accounts.** The accounts the platform posts to by itself cannot be deactivated (409 `LEDGER_ACCOUNT_SYSTEM`).
- **Receivables** (`/admin/receivables`): list (`status` = `OPEN`, `SETTLED`, `WRITTEN_OFF`), detail, `POST /{id}/recover`
  (take what the wallet holds now), and a two-person write-off: `POST /{id}/write-off` with a reason, then another
  person approves or rejects (`/write-off/approve`, `/write-off/reject`; 403 `RECEIVABLE_WRITE_OFF_SAME_PERSON`); the
  requester can withdraw (`/write-off/cancel`). Ledger: Dr `WALLET_RECEIVABLE` on opening, Cr on recovery, Dr
  `BAD_DEBT_EXPENSE` on write-off. A reversed company deposit whose money was already spent opens one for the shortfall.
  The company page shows "Owed to the platform".
- **Top-up chargebacks.** `POST /admin/payments/top-ups/{transactionReference}/chargeback` with `{amount?, gatewayCaseId,
  reason}` (amount defaults to what is left of the top-up). Takes what the wallet holds (Dr `USER_WALLET_LIABILITY` /
  Cr `PAYMENT_GATEWAY_CLEARING`); the rest becomes a receivable. 409 `CHARGEBACK_DUPLICATE` (case id seen), 400
  `CHARGEBACK_ABOVE_TOP_UP`, 409 `CHARGEBACK_NOT_TOP_UP` (a commerce or campaign payment). Reads:
  `GET /admin/payments/top-ups/{transactionReference}/chargebacks`, `GET /admin/payments/chargebacks`.
- **Payout reconciliation** (`/finance/payout-reconciliations`): `POST ?methodCode=BKASH&from=…&to=…[&fileName=…]`
  with a `text/csv` body of `reference,amount` lines (header optional). Each line is `MATCHED` (the withdrawal is
  marked reconciled), `AMOUNT_MISMATCH`, `UNKNOWN_REFERENCE` or `DUPLICATE_LINE`; hand-paid payouts of that method in
  the period that the statement does not list are added as `MISSING_FROM_STATEMENT`. A statement that is not clean
  raises `PAYOUT_RECONCILIATION_MISMATCH`. `GET` lists imports, `GET /{id}` and `/{id}/lines` show one, and
  `GET /overdue` counts hand-paid payouts older than `payout.reconciliation.max-days` (3) that no statement matched; a
  daily job raises `PAYOUT_UNRECONCILED` for them. Finance officers and managers import; payout operators, auditors read.
- **Admin pages** (V130, menu under Finance → General ledger): *Owed to the platform* (`/w/finance/general-ledger/receivables`:
  filter by status, recover now, ask for / approve / reject / withdraw a write-off), *Top-up chargebacks*
  (`/w/finance/general-ledger/chargebacks`: list and record), *Payout reconciliation*
  (`/w/finance/general-ledger/payout-reconciliation`: import a pasted statement, the overdue warning, and each import's
  lines). Each page is shown to the roles that can call its list API.
