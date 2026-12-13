# Mobile API changes — 2026-11-30 (third hand-off)

Fixes from the fifth pass of the 2026-11-30 audit
(`docs/reviews/2026-11-30-advertising-finance-wallet-withdrawal-mobile-gap-audit-5.md`), migration V125. Earlier
hand-offs of the day: `docs/mobile-api-changes-2026-11-30.md`, `docs/mobile-api-changes-2026-11-30-b.md`. Errors are
`ErrorResponse` (`success`, `errorCode`, `message`). Branch on `errorCode` and show `message`.

| # | Change | App action |
| --- | --- | --- |
| 1 | **Reward history explains itself.** `GET /mobile/rewards/history` items carry three new fields: `type` (`CAMPAIGN`, `QUIZ`, `SURVEY`), `statusReason` (why it is pending, rejected or expired; null when approved) and `expiresAt` (set while `PENDING`: the reward is taken back if nobody decides it by then). `status` can now also be `EXPIRED`. Standalone quiz and survey rewards that were held for review now appear too (their `campaignName` is the quiz or survey title). Items come newest first; the page is still a `PageResponse`. | Show the reason and the date under a pending reward; add the `EXPIRED` state |
| 2 | **Held quiz and survey rewards are announced and expire.** The user gets a notification when one is held (`REWARD_RECEIVED`, "Reward under review"), approved (`REWARD_APPROVED`), rejected or expired (`REWARD_REJECTED`). A held one is taken out of the pending balance if it is not decided within 30 days. | Nothing to change (handled by the notification list) |
| 3 | **Wallet overview shows money in a withdrawal.** `GET /mobile/wallet/overview` has `lockedBalance`: the amount in withdrawals not paid yet. It is not part of `availableBalance`. | Show "In withdrawal: ৳X" when it is above 0 |
| 4 | **A withdrawal over the withdrawable part is refused before the code is checked.** `POST /mobile/withdrawals` asking for more than `withdrawableBalance` (but not more than `availableBalance`) now answers **409 `NON_WITHDRAWABLE_FUNDS`** before `currentPassword`/`otp` is checked, so a money-action code is not used up. The message names the withdrawable amount. | Cap the amount field at `withdrawableBalance` (from the overview or `/mobile/withdrawals/eligibility`) |
| 5 | **Ad clicks count once per ad.** `POST /ad-views/{id}/click` still returns `destinationUrl`; `firstClick` is `true` only the first time this user clicks through this ad, and never on a view that ended (`FAILED`). | Open the link whatever `firstClick` says |
| 6 | **BNPL repayments are confirmed.** `POST /commerce/store/credit/repay` takes `currentPassword` or `otp` next to `installmentId`, and `POST /commerce/store/credit/auto-pay` with `enabled: true` does too. Otherwise **403 `STEP_UP_REQUIRED`** (`STEP_UP_PASSWORD_LOCKED` after 5 wrong passwords, as for the other money actions). Turning auto-pay off needs nothing. | Ask for the password before "Repay" and before switching auto-pay on |
| 7 | **BNPL repayments have their own wallet type.** Wallet transactions (`/mobile/wallet/transactions`, `/transactions/{id}`, `/statement`) show a repayment as `BNPL_REPAYMENT` instead of `ADMIN_ADJUSTMENT`; old ones were re-typed by V125. A repayment now uses top-up money before withdrawable earnings. | Label `BNPL_REPAYMENT` ("BNPL repayment") |

Admin only (no app change): deciding a held quiz/survey reward that was already decided answers **409
`HELD_REWARD_ALREADY_DECIDED`**, and deciding your own **403 `HELD_REWARD_SAME_PERSON`**.
