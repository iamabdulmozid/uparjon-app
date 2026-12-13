# API changes — 2026-12-04 (h)

Fixes from the twenty-fifth audit pass (`docs/reviews/2026-12-04-advertising-finance-wallet-withdrawal-mobile-gap-audit-25.md`).
No migration. No request or response changed.

## Mobile app

| # | Change | Client action |
| --- | --- | --- |
| 1 | A reward held for review is no longer rejected after 7 days. It stays in the pending balance until an admin decides it or it expires after `reward.pending.expiry-days` (30 by default); an expired one shows in `/mobile/rewards/history` as `EXPIRED`, not `REJECTED` | None; show `EXPIRED` as you already do |
| 2 | The "reward approved" push is sent only after the approval is saved, so it can arrive a moment later than before and is never sent for an approval that failed | None |

## Back office

- `WITHDRAWAL_SLA_BREACHED` now also counts company (advertiser) withdrawals waiting past `withdrawal.monitoring.sla-hours`
  or claimed for a manual payout past `withdrawal.monitoring.paying-hours`.
- Campaigns that run out of time are completed only by the five-minute campaign job, with their real completion reason
  (some were recorded as "completed by admin").
