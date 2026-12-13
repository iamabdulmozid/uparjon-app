# API changes — 2026-12-04 (b)

Fixes from the nineteenth audit pass (`docs/reviews/2026-12-04-advertising-finance-wallet-withdrawal-mobile-gap-audit-19.md`).
Migration `V136`. Errors are `ErrorResponse` (`success`, `errorCode`, `message`). Nothing is breaking for the app.

## Mobile app

| # | Change | Client action |
| --- | --- | --- |
| 1 | `GET /api/v1/mobile/content?kind=QUIZ` and `?kind=SURVEY` list standalone quizzes and surveys only within their dates, as `GET /mobile/quizzes`, `GET /mobile/surveys` and the home feed already did. A quiz or survey that has not started or has ended is no longer shown as available (it used to answer 409 `QUIZ_NOT_STARTED` / `QUIZ_CLOSED` on submit) | None |
| 2 | An admin can now reword a live survey without breaking it: question and option ids stay the same, so a user who opened the survey before the change can still submit | None |

## Back office

- **Wallet adjustments**: new page Finance → Wallets → Adjustment approvals. Requests wait there for a second admin,
  who applies them or rejects them with a reason (`POST /api/v1/admin/wallet/adjustment-requests/{id}/reject`, `note`
  required). Neither the requester nor the wallet's owner decides; the requester withdraws a waiting request with
  `POST /api/v1/admin/wallet/adjustment-requests/{id}/cancel` (anyone else: `403 WALLET_ADJUSTMENT_NOT_YOURS`). The
  list, approve, reject and cancel answers carry `userName`, `userMobile`, `requestedByName`, `decidedByName` and
  `mine`; the entity's bookkeeping fields (`version`, `active`, `deleted`, …) are no longer in them.
- **Surveys**: `PUT /api/v1/admin/surveys/{id}` matches questions and options by `id`. On a survey with responses,
  leaving out a question or option, or changing a question's type, answers `409 SURVEY_HAS_RESPONSES`; rewording,
  reordering and adding are fine.
- **Lists**: `GET /api/v1/admin/quizzes`, `/admin/surveys` and `/admin/companies` serve at most 100 rows a page;
  surveys sort by `createdAt`, `updatedAt`, `title`, `rewardAmount` or `active`.
- **Audit**: creating or showing/hiding a quiz, and creating, changing or deleting a survey or social task are recorded
  in the audit log (module `FINANCE`).
- **Database**: 45 tables no code uses any more (the legacy advertisement/creative/delivery stack, the old `campaign`
  tables, assessments, and the finance side ledger `wallet` / `wallet_hold` / `wallet_adjustment` /
  `balance_snapshot` / `reconciliation`) move to the `retired` schema. Reports or tools that read them directly must
  use `retired.<table>`.
