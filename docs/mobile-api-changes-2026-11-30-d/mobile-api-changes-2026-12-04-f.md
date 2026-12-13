# API changes — 2026-12-04 (f)

Fixes from the twenty-third audit pass (`docs/reviews/2026-12-04-advertising-finance-wallet-withdrawal-mobile-gap-audit-23.md`).
No migration. Errors are `ErrorResponse` (`success`, `errorCode`, `message`).

## Mobile app

| # | Change | Client action |
| --- | --- | --- |
| 1 | `GET /api/v1/mobile/campaigns/{id}`: in a campaign running an A/B experiment, `adId`, `rewardAmount`, `estimatedDuration`, `firstItemRewardAmount`, the thumbnail, the passing score and `questions` now describe the user's own arm (they described the oldest live item, which could be the other arm and was refused at start with `409 EXPERIMENT_OTHER_VARIANT`). Campaigns without an experiment answer as before | None; start the `adId` given |
| 2 | `GET /api/v1/mobile/content/ads`, `/content/quizzes`, `/content/surveys` and `/mobile/campaigns/{id}/items` answer the same items, faster (the availability of all items is checked together) | None |

## Back office and operations

- `POST /api/v1/campaigns/{id}/targeting/rules` refuses rules it cannot apply with `400 TARGETING_RULE_INVALID`: types
  other than age, gender, division, district, profession, interests and device type; `BETWEEN` except on age (`min-max`);
  ages outside 0–120; empty items in an `IN` list; values over 255 characters; more than 20 rules. Values are trimmed.
- Campaign pages have a staff-only **Targeting rules** tab to view and edit those rules (editable while the campaign is a
  draft, rejected, in review or paused). Advertisers can open their campaign pages again (they ended on the
  access-denied page).
- The weekly view cap counts the last seven days by the campaign clock, like the daily and lifetime caps.
- The QA mobile preview's ad timer waits for the server's `requiredSeconds`.
