# API changes — 2026-12-04

Fixes from the eighteenth audit pass (`docs/reviews/2026-12-04-advertising-finance-wallet-withdrawal-mobile-gap-audit-18.md`).
Migration `V135` (API rows only). Errors are `ErrorResponse` (`success`, `errorCode`, `message`). Nothing is breaking for
the app.

## Mobile app

| # | Change | Client action |
| --- | --- | --- |
| 1 | `GET /api/v1/mobile/content/{id}` answers 404 for an item of another A/B experiment arm than the user's (unless they already took part in it). Lists and the campaign page never showed those items | None: treat as any missing item |
| 2 | `GET /api/v1/rewards` serves at most 100 rows a page and sorts only by `createdAt`, `amount`, `status` or `approvedAt` (anything else falls back to newest first) | None. The app's reward history is `GET /mobile/rewards/history` |
| 3 | An unknown `sort` field on any list answers `400 INVALID_SORT` instead of 500 | None |

## Back office

- **Finance**: `POST /api/v1/finance/transactions`, `/api/v1/finance/wallets/**` and `/api/v1/finance/wallet-holds/**`
  are removed. Post staff adjustments as manual journals (`POST /api/v1/finance/journals/manual`), which a second
  person approves. `GET /api/v1/finance/transactions/{id}` stays. The Wallet holds page lists the user-wallet holds of
  pending withdrawals only.
- **Incentives**: lifting a cap, lowering a minimum, widening the campaigns or extending the end date of an approved
  incentive sends it back for a second person's approval (`PENDING_APPROVAL`); a paused one asks again when resumed.
- **Withdrawals**: only the user, or the staff member who asked for the withdrawal for them, cancels it; anyone else gets
  `403 WITHDRAWAL_CANCEL_NOT_YOURS` and rejects it with a reason.
