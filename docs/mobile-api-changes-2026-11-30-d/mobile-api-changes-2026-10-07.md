# Mobile API Changes — 2026-10-07

Image and video ads can now ask one or more questions **after the media**, as a **quiz** (graded) or a **survey** (answers only). Everything is **additive**: existing fields keep their names and meaning, so current app builds keep working.

- **Stage API**: `https://api.avytor.com/api/v1`
- **Auth**: `Authorization: Bearer <accessToken>` from `POST /api/v1/auth/login`

## Summary

| # | Endpoint | Change | Action for the app |
|---|---|---|---|
| 1 | `GET /mobile/ads/feed` | Adds `questionMode` and `questionCount` | Show a "Quiz" or "Survey" badge when `questionMode` is set |
| 2 | `GET /mobile/campaigns/{id}` | Adds `questionMode` | After the media, show `questions` in that mode |
| 3 | `GET /ads/{id}` | Adds `questionMode` | Same as above when loading the ad directly |
| 4 | `POST /mobile/ads/{id}/view` | Adds `questionMode` and `awaitingAnswers` | When `awaitingAnswers` is true, show the questions; no reward has been paid yet |
| 5 | `POST /quizzes/submit` | Adds `questionMode`; accepts survey answers for media ads | Show pass/fail for `QUIZ`, a thank-you for `SURVEY` |

## `questionMode`

| Value | Meaning | Reward |
|---|---|---|
| `null` | The ad asks nothing | Paid when the view completes |
| `QUIZ` | Graded questions with correct answers | Paid only if the score reaches `passingScore` (default 100%) |
| `SURVEY` | Opinion questions, no correct answers | Paid once the answers are submitted (every question needs an answer) |

`adType` still says what the media is (`IMAGE`, `VIDEO`) or that the ad is only questions (`QUIZ`, `SURVEY`). For `QUIZ` and `SURVEY` ad types, `questionMode` equals the type. An `IMAGE` or `VIDEO` ad with `questionMode` set means: show the media first, then the questions.

Survey questions can be `SINGLE_CHOICE`, `MULTIPLE_CHOICE`, `TEXT` (send `textAnswer`) or `RATING` (`minVal`..`maxVal`, send the value as `textAnswer`). Quiz questions are always single or multiple choice.

## Flow for an image or video ad with questions

1. `GET /mobile/ads/feed` → item has `adType: "VIDEO"`, `questionMode: "SURVEY"`, `questionCount: 2`.
2. Load the questions: `GET /mobile/campaigns/{campaignId}` or `GET /ads/{adId}` (correct answers are never included).
3. Play the video (or show the image).
4. `POST /mobile/ads/{adId}/view` → `status: "COMPLETED"`, `awaitingAnswers: true`, `rewardEarned: 0`.
5. Show the questions, then `POST /quizzes/submit`:

```json
{
  "adId": "054266f2-5faa-4850-80d6-e4b67e552dc2",
  "answers": [
    { "questionId": "9e073534-6943-4938-a08e-8f85b144bd6d", "optionId": "0e093b03-97da-4e5b-9507-ab9026c97513" },
    { "questionId": "1b2c3d4e-0000-4000-8000-000000000002", "textAnswer": "Shorter intro" }
  ]
}
```

Response:

```json
{
  "passed": true,
  "score": 0,
  "totalQuestions": 2,
  "pointsEarned": 0,
  "rewardTriggered": true,
  "questionMode": "SURVEY"
}
```

For `QUIZ`, `passed: false` means no reward; the user may resubmit up to `maxAttempts` times (empty means one attempt) without watching again.

## Feed item example

```json
{
  "adId": "054266f2-5faa-4850-80d6-e4b67e552dc2",
  "title": "Summer offer",
  "videoUrl": "https://api.avytor.com/api/v1/files/download/df448967.mp4",
  "duration": 25,
  "reward": 10.00,
  "viewed": false,
  "status": "ACTIVE",
  "adType": "VIDEO",
  "thumbnailUrl": null,
  "questionMode": "SURVEY",
  "questionCount": 2
}
```

---

# Update: one form for all four ad types, per-question payouts and media type

Campaigns now run one of four ad types, `IMAGE`, `VIDEO`, `QUIZ` or `SURVEY`, built from the same form: any of them can carry media (an image, GIF or video) and questions, and **each question pays its own amount**. Still additive; old ads keep their flat `reward` and passing score.

| # | Endpoint | Change | Action for the app |
|---|---|---|---|
| 6 | `GET /mobile/ads/feed` | Adds `mediaType` and `paysPerQuestion` | Render `videoUrl` by `mediaType`; when `paysPerQuestion`, show "Earn up to `reward`" |
| 7 | `GET /mobile/campaigns/{id}` | Adds `mediaType`, `paysPerQuestion`; questions add `points`, `rewardAmount`, `wrongAnswerReward` | Show each question's marks and amount |
| 8 | `GET /ads/{id}` | Same additions as #7 | Same |
| 9 | `POST /quizzes/submit` | Adds `rewardEarned`, `wrongAnswers`, `paysPerQuestion` and per-question `results` | Show what each answer earned and the total |
| 10 | `POST /mobile/ads/{id}/view` | `rewardEarned` is now what the view actually paid | No change needed |

## `mediaType`

`IMAGE`, `GIF` or `VIDEO`, describing the file at `videoUrl` (feed) / `videoUrl` (campaign details) / `mediaUrl` (ad). `null` when the ad has no media. `QUIZ` and `SURVEY` ads can now carry media too: show it before the questions.

## Per-question payouts (`paysPerQuestion: true`)

Each question has:

| Field | Meaning |
|---|---|
| `points` | Marks for a correct answer |
| `rewardAmount` | BDT for a correct answer; on a question with no correct answer (survey or opinion question), BDT for any answer |
| `wrongAnswerReward` | BDT for a wrong answer; `0` means a wrong answer earns nothing |

The ad's `reward` / `rewardAmount` is then the **most** one user can earn (each question's larger amount, added up). There is no passing score: the user is paid the sum of what each answer earned, once. If that sum is `0` (all wrong, no wrong-answer pay), nothing is paid.

An `IMAGE` or `VIDEO` ad may mix graded and opinion questions; its `questionMode` is `QUIZ` when any question has a correct answer, else `SURVEY`.

## `POST /quizzes/submit` response

```json
{
  "passed": true,
  "score": 1,
  "wrongAnswers": 1,
  "totalQuestions": 2,
  "pointsEarned": 10,
  "rewardTriggered": true,
  "rewardEarned": 4.00,
  "paysPerQuestion": true,
  "questionMode": "QUIZ",
  "results": [
    { "questionId": "9e073534-6943-4938-a08e-8f85b144bd6d", "correct": false, "rewardEarned": 1.00 },
    { "questionId": "1b2c3d4e-0000-4000-8000-000000000002", "correct": true, "rewardEarned": 3.00 }
  ]
}
```

`results[].correct` is `null` for opinion questions. `passed` and `rewardTriggered` are `true` when `rewardEarned` is more than 0. `results` is only present when `paysPerQuestion` is true.

## Question media

Each question in `questions[]` (campaign details, `GET /ads/{id}`) can carry its own media:

| Field | Meaning |
|---|---|
| `mediaUrl` | Image, GIF or video to show with the question; `null` when it has none |
| `mediaType` | `IMAGE`, `GIF` or `VIDEO` for `mediaUrl` |

`QUIZ` and `SURVEY` ads no longer carry ad-level media; their media is on the questions. `IMAGE` and `VIDEO` ads still have their own `mediaUrl`.

---

# Update: campaign banner, start and end time, one budget

Additive fields only; nothing was removed or renamed.

## Campaign banner
Every campaign can carry a banner (image or GIF). It is the campaign's picture:
- `GET /api/v1/mobile/campaigns`, `/featured`, `/trending` and the home feed cards: `thumbnailUrl` (and `thumbnail`) is the banner when the campaign has one, otherwise the ad thumbnail as before. New: `bannerUrl`, `startAt`, `endAt`.
- `GET /api/v1/mobile/campaigns/{id}`: `image` is the banner when there is one. New: `bannerUrl`, `bannerType` (`IMAGE` or `GIF`), `startAt`, `endAt`.
- `GET /api/v1/mobile/ads/feed`: `thumbnailUrl` falls back to the banner. New: `bannerUrl`, `bannerType`, `startAt`, `endAt`.

Image ads show the banner as the ad, so for `adType: IMAGE` the `videoUrl`/`mediaUrl` is the banner URL.

## Start and end time
`startAt` and `endAt` are ISO-8601 local date-times (`2026-10-08T09:00:00`). Campaigns and their ads only appear in lists and feeds, and can only be started, between the two. Starting an ad outside them returns an error ("This campaign is not running right now").

## One budget and the amount per user
`rewardAmount` is the fixed amount every user gets from the campaign, once, after viewing the ad and answering its questions, whatever their score. New campaigns have no per-question amounts (`paysPerQuestion: false`); older ads that still have them pay the answers' total, capped at `rewardAmount`. The `POST /quizzes/submit` response's `rewardEarned` is what was actually paid (`results[].rewardEarned` still shows each answer's own amount). Payouts come out of the campaign budget; when it runs out the campaign completes and stops appearing, and the last user may receive less than `rewardAmount`.

# Update (2026-10-08): campaign type replaces ad type

Campaigns no longer have an ad type or an uploaded ad video. Every campaign shows its banner, then asks its questions
if it has any (`questionMode` and `questionCount` say so). Each campaign has a **campaign type** picked from a list.

| Endpoint | Removed | Added |
|---|---|---|
| `GET /mobile/ads/feed` | `adType`, `videoUrl`, `mediaUrl`, `mediaType` | `campaignType`, `campaignTypeLabel` |
| `GET /mobile/campaigns/{id}` | `adType`, `videoUrl`, `mediaType` | `campaignType`, `campaignTypeLabel` |
| Campaign cards (home feed, campaign lists) | `type` / `campaignType` used to carry the ad type | `type` / `campaignType` now carry the campaign type; adds `campaignTypeLabel` |

Show the banner from `bannerUrl` (IMAGE or GIF, see `bannerType`). `duration` / `estimatedDuration` is the time allowed
to answer the questions, or 0 when there are none.

## Campaign types

| `campaignType` | `campaignTypeLabel` |
|---|---|
| `BRAND_AWARENESS` | Brand awareness |
| `PRODUCT_LAUNCH` | Product launch |
| `SALES_PROMOTION` | Sales and offers |
| `FESTIVAL` | Festival and seasonal |
| `EVENT` | Event promotion |
| `APP_INSTALL` | App install |
| `WEBSITE_TRAFFIC` | Website traffic |
| `LEAD_GENERATION` | Lead generation |
| `MARKET_RESEARCH` | Market research |
| `CUSTOMER_FEEDBACK` | Customer feedback |
| `CONTEST` | Contest and quiz |
| `RECRUITMENT` | Recruitment |
| `EDUCATION` | Education and training |
| `PUBLIC_AWARENESS` | Public awareness |
| `OTHER` | Other |
