# API changes — 2026-12-04 (d)

Fixes from the twenty-first audit pass (`docs/reviews/2026-12-04-advertising-finance-wallet-withdrawal-mobile-gap-audit-21.md`).
Migration `V138`. Errors are `ErrorResponse` (`success`, `errorCode`, `message`). Nothing is breaking for the app.

## Mobile app

| # | Change | Client action |
| --- | --- | --- |
| 1 | `DELETE /api/v1/mobile/payment-methods/{id}` answers `404` for an unknown, already removed or another user's method (it was `400`) | Treat 404 as already gone |
| 2 | `POST /api/v1/mobile/payment-methods` no longer lists `providerAgreementId` / `providerToken`; they were never used and are ignored if sent | Stop sending them |
| 3 | `POST /api/v1/mobile/campaigns/cashback/check` is limited to 6 calls a minute per user (`429` above) | Call it from a user action only, not in a loop |
| 4 | `GET /api/v1/mobile/campaigns/participations` and `/cashback` read a negative `page` as 0 and a `size` below 1 as 1 (they answered `400`); at most 100 a page, as before | None |

## Back office

- **Quizzes can be edited**: `PUT /api/v1/admin/quizzes/{id}`, same body as `POST`, with `id` on each question and option
  to keep. Before anyone answers, anything can change. Once answered, only rewording, reward, limits and visibility:
  adding or removing questions or options, or changing points or correct answers, is `409 QUIZ_HAS_RESPONSES`. The reward
  ceiling (`engagement.max-reward-per-participant`) applies to a changed reward. Quiz responses carry `answered`.
  Portal: Advertising → Surveys → Quizzes → Edit.
- Unknown or deleted quiz ids on the admin quiz routes answer `404` (were `400`).
