# Mobile API Changes — 2026-10-09

Campaigns now carry a **content type** (survey, quiz, video, image or other), and the app can list them by it with a count per category. Only **live** campaigns reach the app. Everything is **additive**: existing fields keep their names and meaning.

- **Auth**: `Authorization: Bearer <accessToken>` from `POST /api/v1/auth/login`

## Summary

| # | Endpoint | Change | Action for the app |
|---|---|---|---|
| 1 | `GET /mobile/campaigns/categories` | **New.** Every content category with how many live campaigns the user can take part in | Show the category tiles or tabs with their counts |
| 2 | `GET /mobile/campaigns` | Adds `contentType` and `contentTypeLabel` to each item; new `contentType` filter; `type` now filters by content type or campaign type | Pass `contentType=SURVEY` (etc.) to list one category |
| 3 | `GET /mobile/campaigns/featured`, `/trending` | Adds `contentType`, `contentTypeLabel` | Show the type badge |
| 4 | `GET /mobile/campaigns/{id}` | Adds `contentType`, `contentTypeLabel`; returns **404** for a campaign that is not live (unless the user already took part in it) | Treat 404 as "no longer available" |
| 5 | `GET /mobile/home-feed` | Adds `contentCategories` (same shape as #1); campaign cards add `contentType`, `contentTypeLabel` | Show the categories on the dashboard after login |
| 6 | `GET /mobile/ads/feed` | Adds `contentType`, `contentTypeLabel`; only ads of live campaigns | — |

## `contentType`

| Value | Label | Meaning |
|---|---|---|
| `SURVEY` | Survey | Opinion questions after the banner |
| `QUIZ` | Quiz | Graded questions after the banner |
| `VIDEO` | Video | A video to watch |
| `IMAGE` | Image | An image to view |
| `OTHER` | Other | Anything else |

`campaignType` (brand awareness, product launch, ...) still says what the campaign is for; `contentType` says what the user does.

## `GET /mobile/campaigns/categories`

Always lists every category, in this order, even with a count of 0:

```json
{
  "success": true,
  "data": [
    { "type": "SURVEY", "label": "Survey", "count": 3 },
    { "type": "QUIZ", "label": "Quiz", "count": 1 },
    { "type": "VIDEO", "label": "Video", "count": 0 },
    { "type": "IMAGE", "label": "Image", "count": 2 },
    { "type": "OTHER", "label": "Other", "count": 0 }
  ]
}
```

## Live campaigns only

A campaign reaches the app only after: the advertiser submits it, an admin reviews and approves it, the advertiser pays the budget, and an admin gives the final approval. Before that it is never in any list, feed or count, and its details return 404.
