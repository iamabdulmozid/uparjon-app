# API changes — 2026-12-02 (b)

Fixes from the eighth audit pass
(`docs/reviews/2026-12-02-advertising-finance-wallet-withdrawal-mobile-gap-audit-8.md`), migration V128. Errors are
`ErrorResponse` (`success`, `errorCode`, `message`). Branch on `errorCode` and show `message`.

## Mobile app

| # | Change | App action |
| --- | --- | --- |
| 1 | **Ticket attachments must be your own upload.** `POST /support/tickets/{ref}/messages` with an `attachmentFileId` the caller did not upload answers **403 `ATTACHMENT_NOT_YOURS`**. Upload the file first (`POST /files/upload`), then send its id. | None if the app already uploads before replying |

Nothing else changes for the app.

## Advertiser and seller portals

| # | Change | Client action |
| --- | --- | --- |
| 2 | **Audience estimates are rounded.** `POST /campaigns/targeting/estimate` returns three new fields: `belowMinimum`, `minimumAudience` and `exact`. For advertisers, an audience under `minimumAudience` (100) comes back as `belowMinimum: true` with zero counts. Larger audiences are rounded down: to the ten below 1,000, otherwise to the hundred. Staff get exact counts (`exact: true`). 10 estimates a minute per user (429). | Show "fewer than 100" when `belowMinimum` (done in the web portal) |
| 3 | **Campaigns of a suspended company.** Suspending or deactivating a company pauses its live and scheduled campaigns as an admin pause, and its members are notified. Resuming a campaign answers **409 `COMPANY_NOT_ACTIVE`**, and so does an admin approving one, until the company is active again. Reactivating the company leaves the campaigns paused. | Show the message |
| 4 | **Seller webhooks go through an outbox.** Events are queued in the transaction of the change (order, POS sale) and sent after it commits, so a slow endpoint no longer holds up checkout. Each request has a 3 s connect and 5 s response limit, and redirects are not followed. A failure is retried after 1 min, 5 min, 30 min, 2 h and 6 h; after that the delivery is `DEAD`. New: `GET /commerce/seller/webhooks/{id}/deliveries` (status, attempts, last HTTP status or error, next retry) and `POST .../deliveries/{deliveryId}/retry` for a `DEAD` or `CANCELLED` delivery (409 `WEBHOOK_DELIVERY_NOT_FAILED` otherwise). `X-UparjonX-Delivery` is now the delivery id, and is the same on every retry. | Deduplicate on `X-UparjonX-Delivery` |
| 5 | **Webhook URLs must be public.** Creating a seller webhook answers **400 `OUTBOUND_URL_NOT_ALLOWED`** for these, and the address is checked again before every send:<br>• a URL that is not http(s), or has a user name or password in it;<br>• a host that does not resolve;<br>• a host with any private, loopback, link-local, unique-local, carrier-grade-NAT or reserved address. | Show the message |
| 6 | **The signing secret is shown once.** The answer to `POST /commerce/seller/webhooks` carries `signingSecret`: the one sent, or the one generated when none was sent. Before this, a generated secret was never returned, so signatures could not be checked. `X-UparjonX-Signature` is the hex HMAC-SHA256 of the raw body with that secret. | Store it on creation (the seller page shows it) |

## Back office

- **BNPL credit limits.** The response of `POST /finance/admin/credit/accounts/limit` is now
  `{applied, account, request}`. The rules:
  - **Ceiling.** No limit above `commerce.credit.limit-max` (100,000 BDT; 400 `CREDIT_LIMIT_ABOVE_MAX`).
  - **Second person.** Above `commerce.credit.limit-approval-threshold` (20,000 BDT), the change waits under
    `/finance/admin/credit/limit-requests`. Another person approves it (403 `CREDIT_LIMIT_SAME_PERSON`) or rejects it
    with a reason. The requester can withdraw it (`/cancel`). One open request per user (409
    `CREDIT_LIMIT_REQUEST_PENDING`).
  - **Who.** Never for your own account (403 `CREDIT_LIMIT_SELF`).
  - **KYC.** Approved KYC is required (409 `CREDIT_KYC_REQUIRED`).
  - **Account status.** Never on an account in collections, written off or closed (409 `CREDIT_ACCOUNT_LIMIT_LOCKED`). A
    frozen account keeps its freeze.
  - **Locking.** The change takes the account's row lock.

  `ROLE_FINANCE_OFFICER` can now ask for limits. UI: Finance → Credit → Limit approvals.
- **Company exposure.** `GET /admin/companies/{id}/exposure` returns:
  - campaigns that are live, scheduled, paused and awaiting review;
  - the wallet's available, locked and pending balances;
  - open withdrawals and pending deposits.

  The company page shows them, and asks for confirmation before a suspension.
- **Withdrawal methods.** Create, update, activate and deactivate are recorded in the configuration change log
  (`WITHDRAWAL_METHOD`, one entry per field) and in the withdrawal audit. A minimum above the maximum is refused (400
  `WITHDRAWAL_METHOD_LIMITS_INVALID`). Codes are unique (409 `WITHDRAWAL_METHOD_CODE_TAKEN`). Once a payout account
  uses a method, its code and type cannot change (409 `WITHDRAWAL_METHOD_IN_USE`).
- **Support agents.** `ROLE_SUPPORT_AGENT` can now read and answer every ticket under `/support/tickets/{ref}/messages`.
- **Targeting rules.** `POST /campaigns/{id}/targeting/rules` is staff-only, and only for a campaign that is a draft,
  rejected, under review or paused (409 `CAMPAIGN_TARGETING_LOCKED`).
- **Developer webhooks** (`/admin/webhooks`):
  - **Secrets in the body.** The API key and the signing secret go in the request body (`apiKey`, `secret`, at
    least 16 characters), not the query string.
  - **Event subscriptions.** A hook picks its `events` from `GET /admin/webhooks/event-types`:
    `withdrawal.status_changed`, `campaign.status_changed`, `payment.succeeded`, `payment.failed`.
  - **Signing.** The secret is stored encrypted, and requests are signed with it. Hooks registered before V128 had only
    a hash, so V128 switched them off (`signable: false`); register them again.
  - **Delivery.** Events go through the same outbox, limits and retries as seller webhooks. `/events` shows `status`,
    `attempts`, `lastStatusCode`, `lastError` and `nextAttemptAt`. Replay queues an event again.
