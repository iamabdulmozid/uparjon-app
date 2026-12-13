# API changes — 2026-12-04 (e)

Fixes from the twenty-second audit pass (`docs/reviews/2026-12-04-advertising-finance-wallet-withdrawal-mobile-gap-audit-22.md`).
No migration. Errors are `ErrorResponse` (`success`, `errorCode`, `message`).

## Mobile app

| # | Change | Client action |
| --- | --- | --- |
| 1 | `POST /api/v1/ad-views/start` answers `requiredSeconds` next to `adViewId` and `startedAt`: how long the view must play before `/complete` is accepted (80 % of the ad's duration, **never less than 5 seconds**, also for image, app-install and website ads that declare 0) | Lock the complete button for `max(your timer, requiredSeconds)`. Completing sooner is `422 WATCH_TIME_TOO_SHORT`, as before |
| 2 | `POST /api/v1/ad-views/{id}/complete` and `/answers` answer `409 AD_NOT_ACTIVE` when the ad was paused, rejected, archived or sent back to review after the view started. Nothing is paid | Show "This ad is no longer available" and refresh the list |
| 3 | `deviceId` on `POST /ad-views/start` is at most 255 characters (`400`; it used to fail with `500`) | Send the install id as is (a UUID fits) |
| 4 | The stored `watchedDurationSeconds` of a view is never more than the time that really passed since it started | None |
| 5 | `POST /api/v1/mobile/withdrawals/{id}/cancel` on a withdrawal past review is `409 WITHDRAWAL_NOT_CANCELLABLE` (was `400 BUSINESS_ERROR`); on another user's withdrawal `404` (was `403`) | Branch on the code; refresh the withdrawal |
| 6 | `DELETE /api/v1/mobile/withdrawals/accounts/{id}` while a withdrawal to it is under way is `409 PAYOUT_ACCOUNT_BUSY` (was `400`). Removing or defaulting another user's account is `404` (was `403`) | Show the message; retry once the withdrawal is done |

## Back office and operations

- New setting `adview.min-view-seconds` (`ADVIEW_MIN_VIEW_SECONDS`, default 5).
- The customer portal's Watch ads and campaign item pages wait for the server's `requiredSeconds`.
- The settlement simulators log payout numbers as their last four digits only.
