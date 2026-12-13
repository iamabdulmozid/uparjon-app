# Mobile API changes — 2026-12-02

Fixes from the seventh audit pass
(`docs/reviews/2026-12-02-advertising-finance-wallet-withdrawal-mobile-gap-audit-7.md`), migration V127. Errors are
`ErrorResponse` (`success`, `errorCode`, `message`). Branch on `errorCode` and show `message`.

| # | Change | App action |
| --- | --- | --- |
| 1 | **Onboarding answers need a verified phone.** `POST /mobile/onboarding/answers` answers **403 `PHONE_NOT_VERIFIED`** until the sign-up code is entered, as the onboarding quiz and survey cards under `/mobile/quizzes` and `/mobile/surveys` already did. `GET /mobile/onboarding` and the questions still work. | Send the user to phone verification first, as for the cards |
| 2 | **Onboarding rewards can be held for review.** When the reward risk checks object (risk score, shared device or fingerprint), an onboarding answer's reward goes to the pending balance as "… (held for review)" and the user gets a "Reward under review" notification. Finishing onboarding no longer approves held rewards: staff decide them. `AnswerResult.reward` is unchanged. Send `X-Device-Id` on the call (as on sign-in) so the device check works. | Send `X-Device-Id`; nothing else |
| 3 | **Onboarding rewards in the reward history.** `GET /mobile/rewards/history` lists onboarding rewards with `type` **`ONBOARDING`**: `PENDING` with `statusReason` "Added to your balance when you finish onboarding" until onboarding is finished, then `APPROVED`. A held one is `PENDING` with the review reason and `expiresAt`, like held quiz and survey rewards. | Label `ONBOARDING` ("Onboarding") |
| 4 | **Push tokens are tied to the sign-in.** `POST /mobile/notifications/register-token` now records the sign-in (device session) of the bearer token. Signing out, removing the device, signing out everywhere, changing or resetting the password, or a suspension ends the token: no more pushes to that phone. | Register the token again after **every** sign-in and token refresh (already documented); never rely on an old registration |
| 5 | **Analytics limits.** `POST /mobile/analytics/batch`: at most **100** events per call (400 otherwise). Each event: `eventType` required, ≤80 characters; `screen` ≤120; `metadata` ≤4096. `occurredAt` is kept only within a day of the server time (else the server time is used). `/analytics/batch`, `/analytics/session` and `/connection-quality` together: 30 calls a minute per user (429). `latencyMs` 0–600000. | Batch events; drop oversized metadata |
| 6 | **Uploads are virus-scanned.** Every upload (`POST /files/upload`, KYC, cheque photos, social-task screenshots) is scanned. Infected: **422 `FILE_INFECTED`**. Scanner unavailable: **503 `FILE_SCAN_UNAVAILABLE`** (try again later). A file not yet scanned has `url: null` in the upload answer, and reading it answers **409 `FILE_QUARANTINED`** until it is scanned. | Show the message; retry on 503 |

Admin and back office (no app change):

- `PUT /mobile/admin/feature-flags` is recorded in the configuration change log (`MOBILE_FEATURE_FLAG`, before and
  after) and accepts only names in upper case, digits and underscores (`WITHDRAW_ENABLED`); 400 otherwise.
- Held onboarding rewards appear in Finance → Rewards → Approvals (`/api/v1/admin/rewards/held-engagement`) with the
  reference `held-engagement:ONBOARDING-<userId>-<code>`.
- KYC national ids and dates of birth are stored encrypted (`DATA_ENCRYPTION_KEY`); existing rows are encrypted at the
  first start after V127. The review page still shows them in full. Duplicate ids are still flagged
  (`duplicateNationalId`), now by a keyed hash.
- Production runs a `clamav` container (`docker-compose.prod.yml`); its first start downloads the virus signatures,
  and uploads are refused until it answers.
