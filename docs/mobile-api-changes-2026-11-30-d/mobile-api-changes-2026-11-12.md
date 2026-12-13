# Mobile API changes — 2026-11-12 (for the Flutter app)

None of these are breaking: every change adds a field or accepts an optional one. Everything is under `/api/v1`.

## 1. Standalone quiz and survey rewards can be held for review

`POST /mobile/quizzes/{id}/submit` and `POST /mobile/surveys/{id}/submit` now run the same two risk checks as ad rewards (behaviour score and the fraud team's assessment of IP address, device and user agent).

- When both pass, the reward is credited at once, as before.
- When either objects, the reward goes to the **pending balance** until an admin approves or rejects it. The response says so:
  - quiz: `message` is "You passed. Your reward is under review and shows in your pending balance."
  - survey: `rewardHeld: true` (new field) and the same kind of `message`.

Both bodies accept an optional **`deviceId`**: send the same stable id you send to `POST /ad-views/start`. It must be a UUID; any other value is ignored by the fraud checks and counts against the user.

```json
{ "answers": [ { "questionId": "…", "optionId": "…" } ], "deviceId": "3f0c…" }
```

## 2. Each question is answered exactly once

`POST /mobile/quizzes/{id}/submit` and `POST /mobile/surveys/{id}/submit` now refuse a body that answers the same `questionId` twice (`400`). A quiz must answer every question once, as the app already does.

## 3. KYC status tells "not started" from "under review"

`GET /mobile/kyc` (and the `POST` response) has a new boolean **`submitted`**. `status: "PENDING"` with `submitted: false` means nothing was sent yet (show the form); with `submitted: true` it is under review.

## 4. Promo banners

The admin portal can now create banners for position `MOBILE_HOME_PROMO`, the one `GET /mobile/banners` returns by default, and activate, deactivate, re-order or re-link them. Nothing changes in the call.
