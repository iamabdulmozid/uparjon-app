# API changes — 2026-12-04 (c)

Fixes from the twentieth audit pass (`docs/reviews/2026-12-04-advertising-finance-wallet-withdrawal-mobile-gap-audit-20.md`).
Migration `V137`. Errors are `ErrorResponse` (`success`, `errorCode`, `message`). Nothing is breaking for the app.

## Mobile app

| # | Change | Client action |
| --- | --- | --- |
| 1 | `GET /api/v1/mobile/surveys/{id}` (open a survey) checks the survey's dates and limits, as submit already did: before its start it answers `409 SURVEY_NOT_STARTED`, after its end or once its respondents or budget are used up `409 SURVEY_CLOSED`. No questions are returned and no capacity slot is taken. The survey list and home feed never showed such surveys | Show the message; drop the card |
| 2 | `GET /api/v1/mobile/social-tasks/{id}` answers only for a task the list shows the user, or one they sent a proof for (with their status and any rejection reason). A deleted, hidden or ended task they never took part in is `404` (it used to come back as `available`; an unknown id answered `400`) | Treat 404 as "no longer available" |
| 3 | A rejected social-task proof always carries a `rejectionReason` (at least 5 characters) | None |

## Back office

- **Top-up refunds**: new page Finance → General ledger → Top-up refunds. It refunds a gateway top-up
  (`POST /api/v1/admin/payments/top-ups/{reference}/refund`, unchanged) and resolves a refund the gateway did not
  clearly confirm (`POST /api/v1/admin/payments/top-up-refunds/{id}/resolve`, unchanged). New list:
  `GET /api/v1/admin/payments/top-up-refunds?status=REQUESTED|COMPLETED|FAILED&page=&size=` (newest first, at most 100
  a page), granted to whoever may list the unconfirmed ones.
- **Social tasks**: new page Advertising → Social tasks (create, edit, hide, show; `GET/POST/PUT /api/v1/admin/social-tasks`).
  The task link must be an `https` web address naming a host, without a user name or password (400 otherwise).
  Rejecting a proof (`POST /api/v1/admin/social-tasks/submissions/{id}/reject`) needs `rejectionReason`, 5–500
  characters: `400 SOCIAL_TASK_REJECTION_REASON_REQUIRED`.
- **Daily tasks**: new page Finance → Rewards → Daily tasks (`GET/POST/PUT/DELETE /api/v1/admin/daily-tasks`).
- **Reward ceiling**: setting `engagement.max-reward-per-participant` (500.00 BDT seeded; 0 = no limit). A quiz, survey
  or social task paying one participant more, or a daily-task bonus above it, is refused when created or when its
  reward changes: `400 REWARD_ABOVE_CEILING`. Content saved earlier keeps its reward while it is not changed.
- **Removed**: `GET /api/v1/feed/health` (no caller; the feed health page reads `/api/v1/feed/health/components`), and
  the portal pages Campaigns → Targeting center (saved nothing), Rewards → Reward calculator (a made-up formula),
  Rewards → Reward reports and Withdrawals → Settlement reports (every tile downloaded the same export). The Export
  pages of Rewards and Withdrawals keep their one real CSV export.
