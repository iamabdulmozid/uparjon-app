# API changes — 2026-12-03 (c)

Fixes from the eleventh audit pass (`docs/reviews/2026-12-03-advertising-finance-wallet-withdrawal-mobile-gap-audit-11.md`).
No migration. Errors are `ErrorResponse` (`success`, `errorCode`, `message`). Branch on `errorCode` and show `message`.

## Mobile app

Nothing changes for the app. `POST /api/v1/ad-views/{id}/complete` and `/click` were already used only by the viewer;
anyone else now gets 404, as for an unknown view.

## Advertiser portal

| # | Change | Client action |
| --- | --- | --- |
| 1 | **Payout account alerts.** When a member asks to change the company's payout account, and again when the change is approved, every member of the company gets a notification (`SECURITY_PAYOUT_ACCOUNT_ADDED`, title "Company payout account") and an email naming the method and the last four digits. | None; show it like other security notices |

## Back office

- **Company change requests.** `POST /api/v1/admin/companies/change-requests/{id}/approve` answers
  **403 `COMPANY_CHANGE_SAME_COMPANY`** when the reviewer is a member of that company. Someone outside it approves.
- **Raw journals retired.** `POST /api/v1/finance/journals` always answers **410 `RAW_JOURNAL_RETIRED`**. Post manual
  adjustments with `POST /api/v1/finance/journals/manual` (period check, second-person approval, audited).
  `GET /api/v1/finance/journals/{id}` is unchanged.

## Operations

- A server started with the `production` profile now **refuses to start** while any of these is true:
  `PAYMENT_SIMULATOR_ENABLED`, `WITHDRAWAL_SETTLEMENT_SIMULATE`, `MANUAL_JOURNAL_ALLOW_SELF_APPROVAL`,
  `WALLET_ADJUSTMENT_ALLOW_SELF_APPROVAL`, `COMPANY_DEPOSIT_ALLOW_SELF_CONFIRM`, `CAMPAIGN_ALLOW_SELF_REVIEW` (or the
  matching properties). Remove them from the server's `.env` before deploying.
