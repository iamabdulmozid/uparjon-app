# API changes — 2026-12-03 (f)

Fixes from the sixteenth audit pass (`docs/reviews/2026-12-03-advertising-finance-wallet-withdrawal-mobile-gap-audit-16.md`).
Migration `V134` (one column). Errors are `ErrorResponse` (`success`, `errorCode`, `message`). No route is added or
removed, and nothing is breaking for the app.

## Mobile app

| # | Change | Client action |
| --- | --- | --- |
| 1 | Campaigns can now have a landing page. `destinationUrl` on campaign content items (`GET /api/v1/mobile/campaigns/**`, content lists) is filled when the advertiser set one; it was always null for campaigns created since V66. | Show "Learn more" when it is set (as the app already does for a non-null link) |
| 2 | `POST /api/v1/ad-views/{id}/click` answers a `destinationUrl` with `upx_click_id=<adViewId>` added to its query (before any `#fragment`). | Open the `destinationUrl` from the click response as it is, not the one from the content item, so the advertiser can attribute the visit |

## Advertiser portal and API

- **Landing page**: `POST /api/v1/campaigns` and `PUT /api/v1/campaigns/{id}` take `destinationUrl` (absolute `https://`
  link to a named site, no user name or password, at most 1,024 characters; anything else is `400`). On an update, left
  out keeps it and an empty string removes it. Like every other edit of an approved campaign, a change waits for an
  admin's review (shown as "Landing page" in the pending changes). `CampaignResponse.destinationUrl` returns it.
  The portal's campaign form has the field.
- **Conversion attribution**: each visit through the link carries `upx_click_id`; report it back as `adViewId` with
  `POST /api/v1/campaigns/{id}/conversions` to tie the conversion to the ad and view.
- **Conversion list** (`GET /api/v1/campaigns/{id}/conversions`): `userId` and `recordedBy` are no longer returned (the
  viewer's platform user id is not the advertiser's to see). The other fields are unchanged.
- **Campaign banners** must be uploaded files (`POST /api/v1/files/upload`, then the link it returns), as ad media
  already are: a new banner on another site is `400 AD_MEDIA_NOT_ON_OUR_STORAGE`. A banner the campaign already has is
  kept. The same applies to question media on questions with reward types (`rewardMode`), which skipped the check.

## Back office (finance)

- The general ledger's day is the **Bangladesh day**. A posting without its own accounting date is dated by the
  Bangladesh calendar (it was the server's UTC date, so anything posted between 00:00 and 06:00 in Dhaka counted for the
  previous day and, on the 1st, the previous month). "Cannot be dated in the future", period close ("has not ended
  yet") and report defaults (trial balance, statements, tax report, payables and BNPL ageing, revaluation, exchange
  rates) use the same day. The tax report counts advertising VAT, paid orders and seller withholdings from Bangladesh
  midnight, like the advertiser VAT statement. Journals posted before this change keep their dates.
