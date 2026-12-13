# Mobile API changes — 2026-11-13

Small, non-breaking changes to the ad flow (`/api/v1/ad-views/*`). Full reference: `docs/mobile-api-specification.md` §8.3.

| # | Change | App action |
| --- | --- | --- |
| 1 | The daily limit of 100 counts **completed** views only. Views that were started but never completed no longer use it up. | None |
| 2 | A view still `STARTED` a day after it began becomes `FAILED`. Completing it then fails. | Start a new view (`POST /ad-views/start`) |
| 3 | `POST /ad-views/{id}/answers` adds `attemptsLeft`. On an older quiz ad with a pass mark and `maxAttempts`, a failed attempt with attempts left marks the view `FAILED` and takes no participant slot. | When `passed` is false and `attemptsLeft > 0`, offer "Try again" (start a new view) |
| 4 | `GET /api/v1/ads/eligible` is removed (404). | None (the app lists items with `/mobile/content/*`) |
