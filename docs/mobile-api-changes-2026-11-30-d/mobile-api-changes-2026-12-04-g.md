# API changes — 2026-12-04 (g)

Fixes from the twenty-fourth audit pass (`docs/reviews/2026-12-04-advertising-finance-wallet-withdrawal-mobile-gap-audit-24.md`).
No migration. Errors are `ErrorResponse` (`success`, `errorCode`, `message`).

## Mobile app

| # | Change | Client action |
| --- | --- | --- |
| 1 | `GET /api/v1/mobile/withdrawals/eligibility`: two new blockers. `WITHDRAWAL_METHOD_INACTIVE` when the user has payout accounts but every one is on a method that is switched off; `BALANCE_BELOW_MINIMUM` when the withdrawable balance is above zero but below the minimum, or not above the fee, of every method the user can use (the active methods when there is no account yet). Both make `canWithdraw` false; before, the request itself was refused with `409 WITHDRAWAL_METHOD_INACTIVE` or `AMOUNT_BELOW_MINIMUM` / `AMOUNT_BELOW_FEE` | Explain both like the other blockers ("your payout methods are unavailable right now", "your balance is below the minimum withdrawal") |
| 2 | `accounts[]` in the same answer has `methodActive` (false while the account's method is switched off). The cooling-off blocker now looks only at accounts whose method is on | Grey out, and do not offer for a withdrawal, an account with `methodActive: false` |

## Back office and QA

- The QA mobile preview's **Wallet** tab (`/mobile/wallet` in the portal) now runs on the real routes: balance,
  earnings, ledger, eligibility blockers, payout accounts (add, make default, remove), withdrawals (request, cancel), each
  money action confirmed with the password or an SMS code. Before, it was a mock that never called the server.
