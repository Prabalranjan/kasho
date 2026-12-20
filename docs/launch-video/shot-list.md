# Launch video: shot list (backlog L-01)

Filmed on the **Kasho Demo** app (`com.kashoapp.kasho.demo`), which opens with
the synthetic persona "Riya": 14 days of everyday spending, rent, electricity,
Netflix and a mobile bill, a Goa trip goal and payee categories. No real money
appears anywhere.

**Automatic tracking is filmed for real:** the laptop posts an invented HDFC
SMS on the phone over USB (`app/tool/demo_alert.sh`), a real notification
drops down, and Kasho Demo reads it by itself. Only the demo app reads these;
the real Kasho ignores them.

```bash
bash app/tool/demo_alert.sh spend 250 "SAMPLE CAFE"   # a payment
bash app/tool/demo_alert.sh in 2000 "PRIYA SAMPLE"    # money in
```

## Before filming

- Do Not Disturb on, dark mode, battery above 50%, default font size.
- Open Kasho Demo once and turn on **Automatic tracking** (allow notification
  access for Kasho Demo only).
- Each shot 2–3 takes; slow, calm moves; a one-second pause before and after
  each tap.
- Record with Samsung's screen recorder (highest quality) and copy the clips
  to `video/raw/` (git-ignored), or say "recording N" and the laptop records
  over USB.

## Shots

The fuel tank and the purse's mood follow today's spending, so shots 3–6 are
filmed in order: each alert drains the tank a little further.

| # | Shot | What happens | Who does what |
|---|---|---|---|
| 1 | **Opening** | Tap the Kasho Demo icon; home appears with a full, calm tank and the morning companion line. Hold 3 s. | You |
| 2 | **The purse is alive** | Tilt the phone left and right, then one small shake: the fuel sloshes. | You |
| 3 | **A payment, read by itself** | Phone on home. A bank SMS drops down ("Sent Rs.180 … CHAI POINT"); a moment later SPENT TODAY goes up, the tank drops and the purse reacts. Don't touch anything. | Laptop sends `spend 180 "CHAI POINT"` on your "go" |
| 4 | **Half a tank** | Another alert (`spend 420 "SWIGGY"`): the tank sits about half full and the colour warms. Hold 3 s. | Laptop |
| 5 | **Running low** | `spend 300 "ZEPTO"`: close to the limit, the companion turns careful and the tank is low and amber. Hold 3 s. | Laptop |
| 6 | **Over the limit** | `spend 250 "UBER"`: over today's limit, and the purse responds kindly, not with a scolding. Hold 3 s. | Laptop |
| 7 | **Money in → refill** | `in 2000 "PRIYA SAMPLE"`: the pop-up offers a higher limit; tap **Refresh** and let the whole refill play (count-up, fuel rises, rising vibration). | Laptop, then you tap |
| 8 | **Daily use** | Swipe the day strip back a few days: each day with its own limit and spending, then back to today. | You |
| 9 | **Streak** | Show the streak line on home (days in a row within the limit). | You |
| 10 | **Categories** | Side menu → Activity: by category (Food, Travel, Groceries…), scroll slowly, then turn on "Every payment". | You |
| 11 | **Your plan** | Tap the plan chip: rent, bills, savings, the Goa trip and what is safe to spend. Hold 3 s. | You |
| 12 | **Goal** | Open the Goa trip goal and show its progress. | You |
| 13 | **Month in review** | Open the month in review. | You |
| 14 | **Companion every open** | Close the app and open it again twice: a new companion line each time. | You |
| 15 | **Lock** | Turn on the lock in Kasho Demo's settings; switch away, come back, unlock with your fingerprint. | You |
| 16 | **Closing frame** | Home in dark mode, purse calm; don't touch the phone for 6 s. | You |

Shot 14 can be filmed first thing too: the first open of the day shows the
morning line.

## Typed entries

Typing a spend is shown only briefly (a cash payment), so viewers do not think
every payment has to be entered: the video leads with alerts read by
themselves (CEO 2026-12-21).
