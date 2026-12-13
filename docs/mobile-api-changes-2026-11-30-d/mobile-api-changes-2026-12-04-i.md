# API changes — 2026-12-04 (i)

Fixes from the twenty-sixth audit pass (`docs/reviews/2026-12-04-advertising-finance-wallet-withdrawal-mobile-gap-audit-26.md`).
No migration. No request or response shape changed.

## Mobile app

| # | Change | Client action |
| --- | --- | --- |
| 1 | Withdrawal, pending/rejected reward and referral bonus notifications are sent only after the change is saved, so they can arrive a moment later and are never sent for a change that failed | None |
| 2 | `GET /api/v1/mobile/campaigns/{id}/availability` now looks at every running ad of the campaign: `available: true` when any is open to the user. When none is, `code` is the reason for one of them (never `EXPERIMENT_OTHER_VARIANT` if another reason exists); a campaign whose ads are all paused or in review answers `CAMPAIGN_INACTIVE`. A deleted campaign answers 404 | None; the codes are the documented ones |

## Back office and advertisers

- Ad endpoints (`/api/v1/ads/{id}`, `/api/v1/admin/ads/{id}/approve|reject|pause`, archive, duplicate, delete) take an
  ad id or uuid only; a campaign id or an unknown id answers 404 (was: the campaign's first ad, or 400).
- Rejecting an archived or completed ad answers 409 `INVALID_STATE`.
- `POST /api/v1/campaigns/{id}/conversions`: a value above 99,999,999,999,999,999.99 or an `occurredAt` more than a day
  ahead is listed in `rejected`; the rest of the batch is recorded (it used to fail the whole batch with 500).
