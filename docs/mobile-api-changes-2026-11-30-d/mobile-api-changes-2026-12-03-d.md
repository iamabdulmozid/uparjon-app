# API changes — 2026-12-03 (d)

Fixes from the twelfth audit pass (`docs/reviews/2026-12-03-advertising-finance-wallet-withdrawal-mobile-gap-audit-12.md`).
No migration. Errors are `ErrorResponse` (`success`, `errorCode`, `message`). Branch on `errorCode` and show `message`.

## Mobile app

No request or response shape changes. `currentStreak` (home feed progress and profile stats) now counts Bangladesh days
and is no longer capped by the number of rewards per day, so active users may see a longer streak.

## Advertiser portal

| # | Change | Client action |
| --- | --- | --- |
| 1 | `GET /api/v1/campaigns/{id}/cashback` returns `orderNumber` and `lastError` as `null` for advertisers (staff still see them). | Hide those columns when empty |

## Back office

- **Company withdrawals.** `POST /api/v1/admin/companies/withdrawals/{id}/approve` and `/claim` answer
  **403 `COMPANY_WITHDRAWAL_SAME_COMPANY`** when the staff member belongs to that company. Someone outside it decides.
- **Audit log.** New entries: `ONBOARDING_QUESTION_UPDATED`, `ONBOARDING_OPTION_UPDATED` (module `FINANCE`) and
  `PAYOUT_ACCOUNT_REMOVED_FOR_USER` (module `WITHDRAWAL`).

## Operations

- The `production` profile now uses the live bKash API by default (`BKASH_SANDBOX` defaults to `false` there) and
  **refuses to start** while `BKASH_SANDBOX` or `SSLCOMMERZ_SANDBOX` is `true`, or `BKASH_BASE_URL` names a sandbox
  host. Remove those from a production `.env`; a staging server that uses the sandbox should not run the `production`
  profile.
- Unused finance account, snapshot, adjustment and campaign-session code was removed. Their tables stay untouched.
