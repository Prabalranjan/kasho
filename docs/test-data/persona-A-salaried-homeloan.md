# Test Persona A: Salaried, home loan, multi-bank, credit card

Canonical test profile for developers and QA. **Fully synthetic** (2026-12-20): every figure is made up for tests; it describes no real person.
All Phase 1 engine scenario tests and on-device golden-path checks use this persona unless a test says otherwise.


## Profile

| Item | Value | Notes |
|---|---|---|
| Salary | **₹78,000** | Credited on the **5th** of every month to HDFC |
| Cycle | **5th → 4th** of next month | Salary-cycle month (BLUEPRINT §4.2) |
| Home loan EMI | **₹7,000–11,000, varies** | Auto-debit monthly; amount not known in advance |
| Credit card | HDFC Credit Card | Bill due on the **3rd**; typically **₹2,500–5,500** |
| Subscriptions | Netflix, Amazon Prime, JioHotstar, YouTube Premium, Claude | Monthly; fixture amounts below are **assumed** test values, not real prices |
| Bank 1 | HDFC savings: salary + daily spending | Primary |
| Bank 2 | TMB: spending + occasional savings | Secondary |
| UPI apps | GPay, Paytm (→ HDFC, to be learnt), PhonePe, BHIM (→ TMB), CRED (CC bill payments) | |
| Savings goal | **₹12,000 this cycle** ("Savings", priority 1) | Fixture target for the Dec 2026 cycle |
| Trip goal | **New Year trip with friends, Dec 30–31, ₹10,000–14,000** ("NYE Trip", priority 2) | Created **mid-cycle (Dec 14)**, deadline **Dec 31** (the trip's last day; a deadline is the last day goal money may be spent, and unused money is released the day after), inside the same cycle. Range amount → reserve the max. Group trip; in v1 tracked as the user's own share (shared goals are v2). |
| Gift goal | **Birthday gift, ₹36,000–45,000**, **May 2027** (fixture day: 20th) ("Gift", priority 3) | Long-range, multi-cycle goal starting Jan 2027 cycle. Range → reserve towards the max. Candidate for "surprise mode" (hidden goal name). |

## Fixture subscription amounts (assumed for tests)

| Subscription | Fixture amount | Debit day (fixture) |
|---|---|---|
| Netflix | ₹499 | 10th |
| Amazon Prime | ₹299 | 15th |
| JioHotstar | ₹299 | 20th |
| YouTube Premium | ₹149 | 22nd |
| Claude | ₹2,000 | 25th |
| **Total** | **₹3,246** | |

## Expected engine output (golden numbers)

Cycle 2026-12-05 → 2027-01-04 = **31 days**.

### Stage 1: cycle start (Dec 5), savings goal only
```
Income                                   ₹78,000
− Home loan EMI (reserve the MAX)        ₹11,000
− Subscriptions                           ₹3,246
− Savings goal                           ₹12,000
═════════════════════════════════════════════════
Free to spend this cycle                 ₹51,754
Day 1 allowance = floor(51,754 ÷ 31)     ₹1,669
```

### Stage 2: trip goal added mid-cycle (start of Dec 14)
Fixture assumption: **₹17,000 spent Dec 5–13** (9 days).
```
Free to spend this cycle                 ₹51,754
− Spent so far (Dec 5–13)                ₹17,000
= Remaining at start of Dec 14           ₹34,754
− NYE Trip goal (reserve MAX of range)   ₹14,000
═════════════════════════════════════════════════
Remaining free                           ₹20,754
Days left Dec 14 → Jan 4 (incl.)         22
Dec 14 allowance = floor(20,754 ÷ 22)    ₹943
```

### Stage 3: the trip (Dec 30–31)
- Trip payments tagged "NYE Trip" are **GoalSpending**: deducted from the ₹14,000 reserve, **not** from the daily allowance.
- If the trip costs ₹11,500, the unused **₹2,500 is released** and the purse asks: add to Savings, or spend?
- If the trip costs ₹15,200, the extra ₹1,200 comes out of free-to-spend for the remaining days (Jan 1–4).

### Stage 4: long-range gift goal (from the Jan 2027 cycle)
Monthly reserve = (target − saved) ÷ salary cycles left before the date. Birthday month: **May 2027**. Fixture date: **2027-05-20** → cycles starting Jan 5, Feb 5, Mar 5, Apr 5, May 5 = **5 cycles**. (If the day were before May 5, only 4 cycles → ₹11,250/cycle; covered by A-24.)
```
Gift reserve = ceil(45,000 ÷ 5)             ₹9,000 / cycle

Jan cycle (31 days, assuming EMI max and no trip):
Income                                   ₹78,000
− EMI max                                ₹11,000
− Subscriptions                           ₹3,246
− Savings goal                           ₹12,000
− Gift goal                              ₹9,000
═════════════════════════════════════════════════
Free to spend                            ₹42,754
Day 1 allowance = floor(42,754 ÷ 31)     ₹1,379
```
If a cycle under-funds the gift (overspending), the shortfall is spread over the remaining cycles, and the purse warns if the per-cycle amount exceeds a sensible share of income.

If the EMI actually debits ₹9,500, the unused reserve of ₹1,500 is released back to free-to-spend, which raises the following days' allowances.

## Test scenarios this persona must cover

| ID | Scenario | Expected behaviour |
|---|---|---|
| A-01 | Salary ₹78,000 lands on the 5th | New cycle starts; reserves applied; day-1 allowance ₹1,669 |
| A-02 | **Variable EMI** debits ₹9,500 | Matched to EMI fixed cost (not counted as Spend); ₹1,500 surplus released |
| A-03 | EMI debits ₹11,800 (above max) | Extra ₹800 reduces free-to-spend; purse warns gently |
| A-04 | **CC bill paid on the 3rd via CRED**, ₹4,200 | Classified as **Transfer** HDFC bank → HDFC CC; free-to-spend unchanged (purchases were counted on swipe days) |
| A-05 | **First cycle after install:** an outstanding CC bill exists from *before* Kasho | Treated as a one-time opening liability in cycle 1 (those swipes were never counted) |
| A-06 | **CC bill on the 3rd falls in the last 2 days of the cycle** (salary on the 5th) | Bill must not drain the final days' allowance, since it is a transfer; the bank balance check must still show enough cash to pay it |
| A-07 | Netflix ₹499 debits on the 10th | Matched to the subscription fixed cost; not a Spend |
| A-08 | ₹200 PhonePe payment from TMB → PhonePe + TMB SMS notifications | Recorded **once** (dedup), on the TMB account |
| A-09 | GPay payment from HDFC | Learned mapping GPay → HDFC after first confirmation |
| A-10 | ₹5,000 moved HDFC → TMB for savings | Transfer, or GoalSaving if the user tags it to a goal; never a Spend |
| A-11 | ATM withdrawal ₹2,000 from HDFC | Transfer bank → Cash; Cash wallet +₹2,000 |
| A-12 | Salary arrives a day late (6th) | Cycle stays anchored on the 5th; expected income is used until the salary lands; no negative allowance on the 5th |
| A-13 | Overspend ₹3,000 on day 3 (allowance per fixture) | Left today negative; next day's allowance recomputed lower; purse "dizzy" mood, never shaming |
| A-14 | Month-end leftover ₹3,200 | Leftover ceremony; default → top-priority goal after ~2 days |
| A-15 | **Trip goal created mid-cycle** (Dec 14), deadline inside the cycle | Reserve ₹14,000 from remaining free money immediately; allowance drops to ₹943 from Dec 14 |
| A-16 | **Range goal** ₹10,000–14,000 | Reserve the max; release the surplus after the deadline |
| A-17 | Trip spending Dec 30–31 tagged to NYE Trip | GoalSpending; daily allowance untouched |
| A-18 | Trip costs ₹11,500 | ₹2,500 released; purse asks: Savings or spend? |
| A-19 | Trip costs ₹15,200 | ₹1,200 overflow comes out of free-to-spend for Jan 1–4 |
| A-20 | Goal unaffordable: remaining free < goal reserve | Purse offers: lower the amount, use the lower end of the range (₹10,000), or move money from a lower-priority goal. Never a silent negative allowance. |
| A-21 | Savings goal (priority 1) vs trip (priority 2) under shortfall | Savings is protected first; the trip shows as underfunded with options |
| A-22 | **Multi-cycle goal** ₹45,000 by 2027-05-20 (5 cycles) | ₹9,000 reserved each cycle; progress bar across months |
| A-23 | Gift goal under-funded in one cycle by ₹3,000 | Shortfall spread across remaining cycles; next reserves rise; purse explains |
| A-24 | User moves the gift date earlier | Per-cycle reserve recalculated; purse warns if it becomes unrealistic and offers options |
| A-25 | Gift bought for ₹39,000 | GoalSpending; ₹6,000 surplus released, purse asks where it goes |
| A-26 | **Surprise mode** (D13, approved): gift goal hidden behind 🎁 with no name on the home screen and in notifications | Name never appears in notifications or widgets |
