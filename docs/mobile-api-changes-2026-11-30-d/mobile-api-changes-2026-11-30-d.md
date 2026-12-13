# Mobile API changes — 2026-11-30 (fourth hand-off)

Fixes from the sixth pass of the 2026-11-30 audit
(`docs/reviews/2026-11-30-advertising-finance-wallet-withdrawal-mobile-gap-audit-6.md`), migration V126. Earlier
hand-offs of the day: `docs/mobile-api-changes-2026-11-30.md`, `-b.md`, `-c.md`. Errors are `ErrorResponse`
(`success`, `errorCode`, `message`). Branch on `errorCode` and show `message`.

| # | Change | App action |
| --- | --- | --- |
| 1 | **Money owed from a refunded order blocks withdrawals.** When an order is refunded after its cashback (or an affiliate commission) was paid, the wallet now gives back as much as it holds at once, and the rest from later earnings. While anything is owed, `POST /mobile/withdrawals` (and `/withdrawals`) answers **409 `CLAWBACK_OUTSTANDING`**, checked before `currentPassword`/`otp` so a code is not used up. `GET /mobile/withdrawals/eligibility` lists `CLAWBACK_OUTSTANDING` in `blockers` and has a new `owedAmount`. | Show "You owe ৳X from a refunded order" from `owedAmount`; disable Withdraw while it is above 0 |
| 2 | **Wallet overview shows what is owed.** `GET /mobile/wallet/overview` has `owedAmount` (0 when nothing). | Show it next to `lockedBalance` when above 0 |
| 3 | **New wallet transaction type.** `INCENTIVE_REVERSAL`: an incentive bonus paid on top of a cashback, taken back because the order was refunded. A cashback taken back in parts shows one `CAMPAIGN_CASHBACK_REVERSAL` per part. | Label `INCENTIVE_REVERSAL` ("Bonus taken back") |
| 4 | **Cashback status `WRITTEN_OFF`.** `GET /mobile/campaigns/cashback` items can be `WRITTEN_OFF`: staff forgave what was still owed on a refunded order. | Show it like `REVERSED` |
| 5 | **`GET /referrals/my` returns a small list.** Each item: `referralCode`, `referredName` (masked: "Rahim U."), `referredAt`, `converted`, `convertedAt`, `bonusAmount`, `bonusWithheldReason`. It used to return raw records. The app's referral screen should keep using `/mobile/referrals` and `/mobile/referrals/history`. | Only if the app called `/referrals/my` |
| 6 | **Referral link clicks are a POST.** `POST /referrals/track` with `{ "code", "deviceId", "fingerprint" }` (was `GET` with query parameters). Unknown code: 404; your own code: 400; 10 a minute per user (429). The address is taken from the connection. | Switch to POST if the app reports clicks |

Advertiser portal and admin (no app change):

- **Company money roles.** Company members are `OWNER`, `FINANCE` or `MEMBER` (`companyRole` on `GET /companies/me/members`
  and the admin member list). Only owners and finance members can request or cancel a company withdrawal or change the
  payout account (**403 `COMPANY_ROLE_REQUIRED`**). Both need `currentPassword` or `otp` (**403 `STEP_UP_REQUIRED`**).
  Owners set roles with `PATCH /companies/me/members/{userId}/role`, admins with
  `PATCH /admin/companies/{id}/members/{userId}/role`; a company always keeps one owner. V126 made each company's
  longest-standing member its owner.
- **Incentives need a second person.** `PUT /incentives/{id}/activate` puts an incentive in `PENDING_APPROVAL`
  (a paused one within its approved amount and budget resumes at once). Someone else approves with
  `PUT /incentives/{id}/approve` or rejects with `PUT /incentives/{id}/reject` `{note}` (**403 `INCENTIVE_SAME_PERSON`**).
  A total budget is required (**400 `INCENTIVE_BUDGET_REQUIRED`**), one payout is at most `incentive.max-reward-amount`
  (1,000 BDT, **400 `INCENTIVE_REWARD_TOO_HIGH`**), and raising the amount, budget or payout cap of a running incentive
  sends it back for approval. `GET /incentives/{id}/spend` shows paid, taken back and left. V126 stopped running
  incentives without a budget (or above 1,000 BDT) until someone approves them.
- **Amounts owed and write-offs.** `GET /admin/clawbacks`; write-offs `POST /admin/clawbacks/write-offs`
  `{kind, recordId, reason}`, `/{id}/approve`, `/{id}/reject`, `/{id}/cancel` (**403 `WRITE_OFF_SAME_PERSON`**).
  Pages: Finance → General ledger → Amounts owed / Write-off requests.
- **Gateway settlements.** Recording one above the clearing balance: **409 `SETTLEMENT_EXCEEDS_CLEARING`**.
  `POST /finance/gateway-settlements/{id}/reverse` `{reason}` by someone other than the recorder
  (**403 `SETTLEMENT_SAME_PERSON`**). `POST /finance/gateway-settlements/{id}/lines` (CSV `reference,amount[,fee]`)
  matches each payment; `GET .../{id}/lines`, `GET /finance/gateway-settlements/unsettled?gateway=&olderThanDays=`.
