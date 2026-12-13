# API changes — 2026-12-03 (b)

Fixes from the tenth audit pass (`docs/reviews/2026-12-03-advertising-finance-wallet-withdrawal-mobile-gap-audit-10.md`),
migration V131. Errors are `ErrorResponse` (`success`, `errorCode`, `message`). Branch on `errorCode` and show `message`.

## Mobile app

| # | Change | App action |
| --- | --- | --- |
| 1 | **Notification settings work.** `GET`/`PUT /api/v1/mobile/settings/notifications` (the specification wrongly said `/mobile/notification-preferences`) now decide what is pushed: `rewardNotifications` (rewards, referrals), `campaignNotifications`, `surveyNotifications` (quizzes and surveys), `withdrawalNotifications`, `marketingNotifications` (announcements and promotions). A switched-off kind still appears in the in-app inbox. Security alerts, payments and system notices always push. | Point the settings screen at `/mobile/settings/notifications`; say "Turned-off notifications still appear in your inbox" |
| 2 | **Announcements are promotions.** Admin broadcasts now arrive with type `PROMOTION` (was `SYSTEM_NOTIFICATION`) and only reach active accounts. | Show `PROMOTION` like other announcements |

Nothing else changes for the app.

## Advertiser portal

| # | Change | Client action |
| --- | --- | --- |
| 3 | **Someone else reviews.** Approving a campaign (`POST /campaigns/{id}/approve`, or a status change that approves it), its pending changes (`POST /campaigns/{id}/changes/approve`) or one of its ads (`POST /admin/ads/{id}/approve`) answers **403 `CAMPAIGN_SELF_REVIEW`** when the reviewer created the campaign, submitted the changes, or is a member of the campaign's company. Rejecting, pausing and completing are unchanged. | Show the message |

## Back office

- **Withdrawals whose owner owes money.** Approving or claiming a user withdrawal answers **409 `WITHDRAWAL_OWNER_OWES`**
  while the owner owes the platform (a reversed top-up, a refunded order's cashback or commission). Reject it: the
  amount returns to the balance, from which the debt is recovered.
- **Recording a payout already sent.** `POST /admin/withdrawals/{id}/paid` no longer refuses because the owner was
  suspended or lost KYC after the claim; the money is already gone, so it is recorded.
- **Account deletion.** An open receivable blocks completing a deletion ("the user owes the platform …"). Forfeiting the
  spend-only balance first recovers what is owed.
- **Payout reconciliation.** Two new line outcomes: `METHOD_MISMATCH` (the reference is a payout of another method;
  counted with the unknown ones) and `ALREADY_RECONCILED` (an earlier statement matched that payout; counted with the
  duplicates). Neither marks the payout reconciled.
- **Top-up chargebacks need two people.** `POST /admin/payments/top-ups/{transactionReference}/chargeback` now only
  records the chargeback (`status: PENDING_APPROVAL`, nothing taken). Another person decides it:
  `POST /admin/payments/chargebacks/{id}/approve` (optional `{reason}` note; the wallet is charged and any shortfall is
  owed), `POST /admin/payments/chargebacks/{id}/reject` (`{reason}` required). The recorder can withdraw it with
  `POST /admin/payments/chargebacks/{id}/cancel`. 403 `CHARGEBACK_SAME_PERSON` for the recorder, the top-up's user or a
  member of its company; 409 `CHARGEBACK_NOT_PENDING` once decided. Responses carry `status` (`PENDING_APPROVAL`,
  `APPLIED`, `REJECTED`, `CANCELLED`), `decidedBy`, `decidedAt`, `decisionNote`. A rejected or withdrawn gateway case
  can be recorded again. Finance officers record and withdraw; finance managers also approve and reject. The Top-up
  chargebacks page shows the status and the Approve / Reject / Withdraw buttons.
- **Configuration.** `campaign.review.allow-self-review` (`CAMPAIGN_ALLOW_SELF_REVIEW`, default `false`, forced `false`
  in production): set `true` only on a local machine where the seeded admin creates and approves test campaigns.
