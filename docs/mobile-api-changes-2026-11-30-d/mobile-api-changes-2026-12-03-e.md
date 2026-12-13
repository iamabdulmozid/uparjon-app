# API changes — 2026-12-03 (e)

Fixes from the fourteenth audit pass (`docs/reviews/2026-12-03-advertising-finance-wallet-withdrawal-mobile-gap-audit-14.md`).
Migration `V133`. Errors are `ErrorResponse` (`success`, `errorCode`, `message`). Branch on `errorCode` and show `message`.

## Mobile app

> **Breaking (one route).** `POST /api/v1/payments/initiate` (wallet top-up) now answers in the standard envelope like
> every other route: `{ "success": true, "message": "Payment session initiated", "data": { "paymentUrl", "transactionReference" } }`.
> It used to answer `{ "paymentUrl", "transactionReference" }` at the top level. Read both from `data`; an app build
> that still reads the top level finds no `paymentUrl` and cannot open the checkout, so ship the app update with (or
> before) this backend. Errors are unchanged. The web customer portal is updated in the same change.

| # | Change | Client action |
| --- | --- | --- |
| 1 | `POST /api/v1/mobile/withdrawals` refusals that answered `400 BUSINESS_ERROR` now carry their own `errorCode` (still 400, same `message`): `KYC_REQUIRED`, `ACCOUNT_RESTRICTED`, `NO_PAYOUT_ACCOUNT`, `PAYOUT_ACCOUNT_NOT_FOUND`, `PAYOUT_ACCOUNT_REMOVED`, `WALLET_INACTIVE`, `NO_WITHDRAWABLE_BALANCE`, `WITHDRAWAL_METHOD_INACTIVE`, `AMOUNT_BELOW_MINIMUM`, `AMOUNT_ABOVE_MAXIMUM`, `AMOUNT_BELOW_FEE`, `DAILY_LIMIT_REACHED`, `MONTHLY_LIMIT_REACHED`, `WITHDRAWAL_RISK_BLOCKED`. Where `GET /mobile/withdrawals/eligibility` reports the same condition as a blocker, the code is the same. | Branch on them as on the eligibility blockers (e.g. `KYC_REQUIRED` opens the KYC screen) |
| 2 | `GET /api/v1/mobile/wallet/transactions` takes `flow=IN\|OUT\|HELD`; `type=CREDIT` / `type=DEBIT` (which are no transaction types and used to be ignored, so every transaction came back) are read as `flow=IN` / `flow=OUT`. Each line has a new `flow` field (IN, OUT or HELD, as in the statement). | Credit / Debit tabs: send `flow` (or keep `type=CREDIT|DEBIT`) |
| 3 | `GET /api/v1/mobile/wallet/earnings-summary`: `today`, `thisWeek` and `thisMonth` now start at midnight Bangladesh time (they started at 06:00 local on a UTC server). | None |
| 4 | `POST /api/v1/ad-views/{id}/complete` sent twice at once for the same view: the second now answers `409 AD_VIEW_ENDED` instead of also succeeding. | None (already handled for a repeated completion) |

## Back office

- **Settlement batches** leave out withdrawals whose owner's KYC is no longer approved or who owes the platform money
  (as an admin's claim already refused them), and re-check the owner just before each transfer, a retry included. A
  transfer whose owner can no longer be paid is not sent: its settlement is `CANCELLED` and the withdrawal goes back to
  `APPROVED`, where an admin rejects it (the amount returns to the balance). Audit entry `SETTLEMENT_OWNER_BLOCKED`
  (module `WITHDRAWAL`).
- **Removed routes** (their API rows and grants are retired by V133): `POST /api/v1/admin/payments/payout` (answered 410
  since 2026-11-28; pay by hand or by settlement batch) and `GET /api/v1/fraud/flags`, `GET /api/v1/fraud/flags/user/{userId}`,
  `POST /api/v1/fraud/flags/{id}/resolve` (nothing ever raised a fraud flag; fraud cases are under `/api/v1/admin/fraud`).
  Both answer 404 now.

## Operations

- The hourly analytics job no longer writes `campaign_analytics` (nothing read it, and building it loaded every ad view
  three times per live campaign); the platform overview and the daily aggregation count users and ad views in the
  database instead of loading them. The `campaign_analytics` and `fraud_flags` tables stay untouched.
