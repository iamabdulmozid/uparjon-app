# Flutter hand-off: Mandatory onboarding

Nov 20, 2026 · @Takbir

## Summary

New users get a few platform-written surveys and one quiz (the onboarding cards). The app shows and runs them exactly like every other survey and quiz in the Uparjon tab, and the user can't tell them apart. The app needs only small changes, and there are **no new screens and no new endpoints**.

- The cards come from the same lists and open, submit and pay through the same survey and quiz APIs.
- Until a new user finishes every card, no other survey, quiz, ad or campaign is listed. Home, wallet, profile and withdrawals work as normal.
- Answers fill in the user's targeting profile: age group, gender, division, district, income group and interests.
- Rewards total up to ৳120. Each card shows up in the wallet history like any other survey ("Completed Survey: Your vibe").
- Users who signed up before this release are not held back. They see the cards next to everything else and can earn from them.

Backend reference: `docs/app/onboarding.md` in the platform repo.

## Where the cards appear

The cards come back from the endpoints the app already calls. Open cards sort first, in order. Once a card is submitted it drops off the open lists, like any finished survey.

| Endpoint | New user, onboarding not done | Everyone else |
| --- | --- | --- |
| `GET /mobile/home-feed` | `surveys` / `quizzes` hold only onboarding cards; no campaigns; `onboardingRequired: true` | Onboarding cards (if any left) first, then the usual items |
| `GET /mobile/surveys`, `GET /mobile/quizzes` | Only onboarding cards | Onboarding cards first, then the usual ones |
| `GET /mobile/content/surveys`, `/mobile/content/quizzes` | Only onboarding cards (`source: STANDALONE`) | Onboarding cards first, then the usual ones |
| `GET /mobile/content/ads`, `/mobile/campaigns` | Empty | As usual |

No routing change is needed: the user lands on Home as usual and finds the cards in the Uparjon tab.

## The cards

There are six cards: five surveys and one quiz. Two of them appear only after an earlier card is submitted, so reload the lists after every submit.

| Card (EN / BN) | Kind | Questions | Appears | Reward |
| --- | --- | --- | --- | --- |
| Let's meet you! / চলুন পরিচিত হই! | Survey | age group, gender, division, monthly income, what keeps you busy | at sign-up | ৳40 |
| Let's meet you! · 2 | Survey | district of the division picked | after the card above | ৳5 |
| This or That / এটা না ওটা? | Survey | 6 two-option picks | at sign-up | ৳6 |
| Your vibe / আপনার স্টাইল | Survey | 17 questions, pick 1 to 3 each | at sign-up | ৳58 |
| Brain teaser / মাথা খাটান | Survey | pick exactly 2 quiz topics | at sign-up | ৳3 |
| Brain teaser · 2 | Quiz | 2 questions for each picked topic (4 in all) | after the topic pick | ৳8 |

The card ids are fixed per card. Treat them like any other survey or quiz id; the app never needs to know which cards are onboarding.

## App changes

All five are small, and each one also helps ordinary surveys.

1. **Language header.** Send `Accept-Language: bn` when the app is in Bangla and `en` otherwise. Onboarding cards come back with Bangla titles, questions and options; other content is unchanged.
2. **Pick limits on multiple choice.** On `MULTIPLE_CHOICE` questions, read `minVal` / `maxVal` as the fewest and most options to pick (for example 1 to 3 on Your vibe, exactly 2 on the topic pick). Show "Pick up to {maxVal}" (or "Pick {n}" when equal), block extra picks and enable Submit only once `minVal` are picked. When they are `null`, keep today's behaviour. The server refuses other counts with 400.
3. **Reload after submit.** After a survey or quiz is submitted, reload the list or the home feed: a follow-up card may have appeared (district, then the topic quiz).
4. **Pending reward message.** Onboarding survey submits return `rewardHeld: true`. Show the same "reward is pending" state the app already uses for held survey rewards.
5. **Optional hint.** When the home feed has `onboardingRequired: true`, you may show a line such as "Finish your welcome surveys to unlock more tasks" above the survey list.

Everything else stays the standard contract:

- **Open:** `GET /mobile/surveys/{id}` or `GET /mobile/quizzes/{id}`. Questions are `SINGLE_CHOICE` or `MULTIPLE_CHOICE`; every question is required. A privacy note on the income question is part of its question text.
- **Keep-alive:** `POST /mobile/surveys/{id}/heartbeat` and `/discard` work and are harmless; onboarding cards hold no slot.
- **Submit survey:** `POST /mobile/surveys/{id}/submit` with `{ "answers": [{ "questionId": "…", "optionIds": ["…"] }] }`. `optionId` works for single choice too. All questions must be answered once.
- **Submit quiz:** `POST /mobile/quizzes/{id}/submit` with `{ "answers": [{ "questionId": "…", "optionId": "…" }] }`. The result is the usual `score`, `totalQuestions`, `passed`, `rewardAmount`, `message`. On the onboarding quiz `passed` is always `true`, because every answer is paid.

## Rewards

A user can earn up to ৳120 across the six cards (amounts in the cards table). Each card's reward is the sum of its questions; the income question pays the most (৳15).

- Submitting a card adds its reward to the **pending** balance as one wallet line, "Completed Survey: \<title>" or "Completed Quiz: \<title>", the same as a normal survey under review.
- When the last card is submitted, every card's reward moves to the **approved** balance, one line per card with the same remarks. At that moment the other surveys, quizzes, ads and campaigns appear.
- The onboarding quiz pays for every answer, right or wrong.
- Admins can change the amounts, so always show `rewardAmount` from the API.

The app makes no extra call for any of this; wallet, history and balances come from the usual wallet endpoints.

## Errors

The lists never show a blocked item, so these come up only through deep links or stale screens. On **403 `ONBOARDING_REQUIRED`**, go back to the Uparjon tab and reload; don't show a raw error.

| Request (new user, onboarding not done) | Response |
| --- | --- |
| Open or submit any other survey or quiz | 403 `ONBOARDING_REQUIRED` |
| `POST /ad-views/start` (campaign ads) | 403 `ONBOARDING_REQUIRED` |
| Submit an onboarding card with a missing answer or wrong number of picks | 400 `BUSINESS_ERROR`, `message` says what to fix |
| Submit an onboarding card twice | 400 `BUSINESS_ERROR` "You have already completed this survey." |

## Other API changes

- **Home feed:** `GET /api/v1/mobile/home-feed` has a new boolean `onboardingRequired`.
- **Salary group:** a new value `NO_INCOME` ("No income yet" / "কোনো আয় নেই"). If the profile screen lists salary groups, add it as the first option.
- **Profile:** onboarding fills gender (`MALE` / `FEMALE`), division, district, salary group and interests. Refresh the profile screen after the cards are done if it shows these.

## Acceptance checklist

- [ ] A new sign-up lands on Home as usual; the Uparjon tab shows only the 4 starting onboarding cards and no ads or campaigns.
- [ ] Existing account `user@test.com` sees the onboarding cards next to the usual items.
- [ ] The cards open and submit with the normal survey and quiz screens.
- [ ] Multiple-choice questions respect `minVal` / `maxVal` (Your vibe: up to 3; topic pick: exactly 2).
- [ ] Submitting "Let's meet you!" makes "Let's meet you! · 2" (district) appear; submitting the topic pick makes the quiz appear.
- [ ] Each submit adds one pending line in Wallet history named like a normal survey.
- [ ] With the app in Bangla, card titles, questions and options are in Bangla.
- [ ] After the last card: pending moves to approved (৳120 with default rewards), and other surveys, quizzes, ads and campaigns show up.
- [ ] A deep link to another survey before finishing returns `ONBOARDING_REQUIRED` and the app handles it.
- [ ] Salary group `NO_INCOME` shows correctly on the profile screen.
