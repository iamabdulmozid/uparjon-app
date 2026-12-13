# Mobile API changes — 2026-11-28

Finance, wallet and advertising security fixes. All changes are backward compatible: fields are added, none removed or
renamed. Errors are `ErrorResponse` (`success`, `errorCode`, `message`). Full reference: `docs/mobile-api-specification.md`.

> Follow-up (2026-11-29): `GET /payments/verify` now really accepts `ref` (and still `reference`) and answers the
> payment's status; `/payments/initiate` accepts `successUrl` / `failUrl`. See `docs/mobile-api-changes-2026-11-29.md`.

| # | Change | App action |
| --- | --- | --- |
| 1 | **Withdrawable vs spend-only money** (`GET /mobile/wallet/overview`, `GET /wallet`): new `withdrawableBalance` and `nonWithdrawableBalance`. Money that came **in** (gateway / offline top-ups, shop refunds and shop cashback, campaign refunds) can be spent in the app (shop, campaigns, ads) but not withdrawn; earnings (ad rewards, referral and engagement bonuses, campaign cashback) stay withdrawable. Spending uses the spend-only part first. Balances held before this release stay fully withdrawable. `POST /mobile/withdrawals` above `withdrawableBalance` → 409 `NON_WITHDRAWABLE_FUNDS`. | Show `withdrawableBalance` on the withdraw screen and as the maximum; keep `availableBalance` as the total |
| 2 | **Payout accounts** (`POST /mobile/withdrawals/accounts`): a bKash / Nagad / bank number already saved by another user is refused with 409 `PAYOUT_ACCOUNT_IN_USE` (spaces and dashes ignored). | Show the message; ask the user to use their own number |
| 3 | **Top-ups** (`POST /payments/initiate`): at most 25,000 BDT per top-up and 50,000 BDT per Bangladesh day (pending + paid top-ups), more than two decimals refused → 409 `TOP_UP_LIMIT_EXCEEDED` / 400. `successUrl` / `cancelUrl` / `failUrl` must be an allowed web origin or the `uparjonx://` app scheme, else 400 `INVALID_REDIRECT_URL`. | Use the `uparjonx://` deep link for the return URLs; show the limit message |
| 4 | **Payment verify** (`GET /payments/verify?ref=`): only the user who started the payment (or an admin) can verify it; anyone else gets 404. A payment the provider still reports as pending stays `PENDING` (it is no longer marked `FAILED`). | Keep polling a `PENDING` payment a few times before telling the user it failed |
| 5 | **Uploads** (`POST /api/v1/files/upload`, avatar): the file's content must match its extension (real image, video, audio, PDF or Office header), else 400. Re-uploading the same file returns your own earlier copy, never someone else's. | Send the real file bytes with the right extension |
| 6 | **Own campaigns**: a user who is the campaign's advertiser or a member of its company cannot take part (403 `OWN_CAMPAIGN` when starting an ad or submitting). A user linked to the advertiser (same device or browser fingerprint) can take part, but the reward is held for review (pending). | Show the message |
| 7 | **Ad views**: a user can have at most **two** ad views playing at once. `POST /ad-views/start` ends the oldest still-playing view(s); completing one of those afterwards fails with the existing "This ad view has ended (FAILED); start the ad again" message. | Start a view only when playback starts; complete or abandon it before starting several more |
| 8 | **Wallet transactions** (`GET /mobile/wallet/transactions`, `GET /wallet/transactions`): at most 100 rows per page (bigger `size` is reduced); `sort` only by `createdAt`, `amount`, `transactionType` or `status` — anything else sorts newest first instead of failing. | None |
| 9 | **Withdrawal limits** (daily 50,000 / monthly 250,000 BDT) now reset at midnight Bangladesh time. | None |
