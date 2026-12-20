# Kasho UI direction and spec (v6)

Owner: UI Lead · Status: **v4 built in WP 1b-UI-08, for CEO review** · Date: 2026-12-15

## v6 Spent beside left, accounts and categories (CEO, 2026-12-18)

v6 keeps v5 and changes the following. Where v5 says otherwise, v6 wins.

1. **Hero:** spent and left side by side on one shared scale, then a "% spent" pill, "of ₹X for today", and the balance line.
2. **Tank colours, both modes:** green, yellow from 50% used, orange from 75%, red from 90%, with a faint wash of the same colour behind the fuel so an empty tank still reads red (`fuelShade`).
3. **Pop messages** (`showPopMessage`) replace every snackbar: they grow in and shrink away near the bottom, instant under Remove animations, and leave when a sheet opens.
4. **Balance line:** "All spending accounts ₹X ⌄" or one account's name. Tap to choose; credit cards are listed apart as owed and never added in.
5. **Accounts page:** a pencil per account opens its balance and "Use for daily spending". A different balance asks what happened before saving.
6. **Bills page:** the yearly section always shows, with "+ Add a yearly bill"; a bill's details have Edit and Delete (Undo).
7. **Spend categories** (menu, with a small count while payees wait): Needs a category, This month by category, Who you paid this month. One tap picks a category, or the user types their own.
8. **Settings** starts with a search that knows everyday words and the user's own bills and accounts.

## v5 Reach, past days and the living tank (CEO reviews of the UI-08 preview, 2026-12-16)

v5 keeps v4 and changes the following. Where v4 says otherwise, v5 wins.

1. **Add an entry** is a 56 dp round glass **+** at the bottom right everywhere on home except at the bottom of the page, where it widens to the full glass pill (it never covers content). Tap opens the add sheet.
2. **Every primary button is glass** (`PrimaryButton`: blur, `glassFillStrong`, hairline edge, primary text), like Add an entry.
3. **Reach:** menu and eye sit in a row under the greeting, on the left. A swipe in from the left edge opens the menu, from the right edge Settings; both start just inside Android's back-gesture inset.
4. **Settings by category** (v4 §6) with its own eye: every amount (salary, bills, balances) masks with it. **Yearly bills** (the `billfund-*` pots) are listed, edited, added and removed under Bills & subscriptions.
5. **A past day** replaces the hero with "Spent on <day>": that day's spending, its limit (the ADR-0005 snapshot, or "(about)" if the app wasn't opened), and the effect on the days after ("₹630 unspent: about ₹30 more a day for the 21 days after"). The voice line looks back too (`pastDayLine`). Tapping the bar returns to today. Both heroes share one fixed layout (two-line slots), so nothing moves when the date changes; days already seen are cached and the previous day stays (dimmed) while a new one loads.
6. **The fuel tank** (ADR-0013 §3): the hero sits in a rounded tank holding `1 − used` of its height, with a slow 3 dp wave. Dark mode: neutral fuel, soft red from 90% used. Light mode: pastel green → orange past half → soft red from 90% (`KashoTokens.tankPlenty/Half/Low`). The home glow warms toward soft red from 90% in both modes. The surface stays level as the phone tilts (accelerometer via `sensors_plus`, eased, ±20°); the sensor runs only while home is visible and the app is in the foreground. Remove animations: no wave, no tilt, no sensor. Hidden amounts: the tank shows full and neutral.
7. **Goals** has "+ Add a goal" (by a date, or every month; "Keep it a surprise").
8. **Undo** follows every swipe (6 s); All activity → Ignored payments lists what was swiped away or ignored, with "Count it again".

## v4 Calm home (CEO review of UI-07 on device, 2026-12-15)

v4 keeps v3's interaction model (review on home, day selector, line-item details, reveal, glass, light/dark) and changes the look and the layout. Where v3 or v2 say otherwise, v4 wins.

1. **Calm palette, no gold.** "Elegant" means clean and restrained, not luxury. Dark: graphite layers (`#0B0B0C` / `#141416` / `#1C1C1F`), soft white text, quiet greys. Light: off-white layers (`#F3F3F5` / `#FFFFFF` / `#E9E9EC`), ink text. One cool slate accent (dark `#AEBBCC`, light `#4C5F78`) **only for selected and interactive states** (selected day, chips, focus, cursor, switches, the review count). Progress and bars are neutral (primary text colour, or the secondary grey at 45% for unselected bars). Money in stays muted green, over-spending muted coral. The backdrop glow is neutral white plus a faint cool tint. `theme_test.dart` checks AA contrast on glass and that no accent or glow is a warm saturated hue.
2. **Add an entry is glass.** A translucent, blurred pill (`GlassButton`): low-opacity fill, hairline edge, label and icon in the primary text colour; pinned at the bottom over the content, which scrolls under it.
3. **Home holds only:** greeting, eye and menu button; the hero with "left today" and its bar; To review (when items wait); the day selector with a **collapsed day summary** ("12 payments · ₹724 spent · ₹31 received") whose View opens the day: stats first (count, spent, received, by account, by source, biggest payees, spending by hour), then the entries, then each entry's details; then two widgets: **Planned to save** (this month's savings plan from the goal plan, and saved so far against the targets) and **This week** (spending chart; tap a bar to pick that day). Bills, goals and accounts are no longer on home.
4. **Side menu.** A glass drawer from the menu button or the left edge: Home, All activity, Bills & subscriptions, Goals, Accounts, Settings. Analytics joins later.
5. **Yearly-bill pots are not goals.** The monthly set-asides for quarterly and yearly bills (`billfund-*`, e.g. Prime, Hotstar, Insurance) show under Bills & subscriptions as "Set aside for yearly bills" with progress and renewal date; Goals shows savings goals only.
6. **Settings by category.** A list of categories, each its own page: Salary & pay; Bills & subscriptions; Accounts & cards; Automatic tracking; Appearance & privacy; Voice & language; Data.

## v3 Interactive home (CEO review after the first device test, 2026-12-15)

v3 keeps v2's palette, spacing, icons and one-page rule and changes the rest as below. Where v2 says otherwise, v3 wins (v2 rule 8 "no glassmorphism cards" and v2.3 "Instrument Serif … italic" are **superseded**).

1. **Home is the centre.** Everything the user acts on daily happens on home: the safe-to-spend number, the review of captured items, the day's entries and their details, and the working cards. Settings keeps only setup answers, privacy, voice, automatic-tracking status/permissions and reset.
2. **No italics, one upright family.** Inter for the interface; Inter Display (Light 300 / Regular 400) for the hero, questions, titles and the purse's voice. Instrument Serif is removed from the bundle. The voice line is a calm Inter Display Light line in the secondary colour.
3. **Glass.** Cards, the review strip and sheets are `GlassSurface`: a backdrop blur (sigma `KashoTokens.glassBlur`) over a soft tonal glow, a translucent fill (`glassFill`) and a 1 px `glassEdge` hairline. One blur layer per card; never a blur inside a scrolling list row. Text on glass keeps AA contrast (fills are at least 55% opaque).
4. **Everything is tappable.** The hero opens "How today's number works" (the engine's own figures: free this month, days left, bills and goals set aside); the spending bar opens today's entries; every entry opens its details; every card opens what it summarises. Each tap gives a light haptic.
5. **To review, on home.** When captured items wait, a "To review" section with a count badge sits under the hero: each item shows amount, paid to / received from, account, source and the question. Swipe right confirms, swipe left ignores (medium haptic), tap opens the full choice sheet (type, account, bill).
6. **Day selector.** A horizontal strip of days, today selected by default, the last 30 days scrollable, no future days. The selected day lists every counted entry: typed by you or captured (spend, salary, money in, bills, transfers, refunds), newest first, each with time, payee and a source mark (typed / SMS / app).
7. **Line-item details** (sheet): amount, direction, date and time, paid to / received from, type, account (and the other account of a transfer), source ("Typed by you", "HDFC Bank SMS", "PhonePe"…), status (confirmed / waiting for review), plus Change (captured items: the review choices) and Delete (typed items). No raw notification text exists to show (ADR-0012).
8. **Reveal animation.** Showing amounts (eye or press-and-hold) counts the digits up to their value and fills the spending bar (`KashoMotion.reveal`); hiding swaps to `₹ ••••` at once. Light haptic on the eye. Under Remove animations both are instant.
9. **Working cards** (only when they have data): Bills due soon (next three, with dates), This week (seven-day bar chart of spending; tap a bar to select that day), Goals (progress; surprise goals labelled "Surprise", never their name), Accounts (tracked balance per account; tap for its entries). Bars and progress lie flat while amounts are hidden, so their size never hints at a hidden amount.
10. **Every payment visible: All activity.** "All activity" under the day list (and an account on the Accounts card) opens every counted entry up to today: spends, money in, salary, refunds, transfers (one row per pair), bill payments, typed or captured, items waiting for review marked. Grouped by day, newest first. Two dropdowns: All / Paid / Received (own transfers show only under All) and an account (either leg of a transfer matches). Every row opens the same line-item details. Amounts follow the mask; the view has its own eye.
11. **Light and dark, by choice.** Settings → Appearance: System (default), Light or Dark, saved in `KashoSettings.appearance`. Switching cross-fades every token at once (backgrounds, glass fills, glass edges, hairlines, text, accent) through `KashoTokens.lerp` over `KashoMotion.theme` (400 ms), so nothing flashes; instant under Remove animations. Glass is checked in both palettes: body text and accent stay ≥ 4.5:1 and captions ≥ 3:1 on glass over the strongest glow (`theme_test.dart`); the dark caption colour moved to `#74736D` for this.

### v3 build notes (WP 1b-UI-07)

| Piece | Where |
|---|---|
| Glass, backdrop glow | `GlassSurface`, `GlassBackdrop`, `GroupedList(glass: true)`, sheets via `showKashoSheet` |
| To review | `features/home/review_section.dart`, `ReviewChoiceSheet` |
| Day strip, entries, details | `features/home/day_entries.dart` (`DayStrip`, `DayEntryList`, `EntryRow`), `EntryDetailSheet`; view models in `app/home_view.dart` |
| Cards | `features/home/home_cards.dart`; sheets `AllowanceBreakdownSheet`, `BillDetailSheet`, `GoalDetailSheet` |
| Reveal | `HeroAmount` (counts from 0 on reveal), `RollingMoney`, the spending bar |
| All activity | `features/home/activity_screen.dart`, `HomeController.activity()` |
| Appearance | `app/appearance.dart`, `KashoSettings.appearance`, `KashoMotion.theme`, Settings → Appearance |

## v2 (2026-12-15), kept for palette, spacing and setup

v2 replaces the look of v1. The CEO ruled on 2026-12-15 that the purse illustration goes; the persona stays only as a voice line. Everything in v1 below that is about the drawn purse, the character, its speech bubble, marigold or the green accent is **superseded**. v1's flows (§3–§8: navigation, onboarding steps, the find-today moment, screens, inputs, yearly bills) still apply unless v2 says otherwise.

## v2.0 The direction in one paragraph

Kasho looks like a quiet private-banking app: near-black surfaces (or a warm paper white when the phone is in light mode), one champagne accent used sparingly, an editorial serif for the few big sentences and a light, wide number as the hero. There is no illustration and no mascot. The purse speaks in one italic serif line above each question and under the home number; it never has a bubble, an avatar or an emoji. The interface is built from hairlines, tonal surfaces and space rather than shadows, cards and colour.

## v2.1 Rules

1. **One accent.** Champagne `#C8A96A` on dark, bronze `#85652B` on light. Used for: selected state, progress, focus ring, the range underline. Never for large fills or text blocks.
2. **Dark first, follows the system.** `ThemeMode.system`; both themes come from the same `KashoTokens` names, so a widget never asks which theme it is in.
3. **No stock Material.** No ripples (`NoSplash`), no elevation shadows, no FABs, no ListTiles or AppBars on Kasho screens. Pressed state is a 0.98 scale plus a dim (`Pressable`).
4. **Hairlines, not boxes.** Groups are tonal surfaces with a 1 px hairline (`hairline`, about 9% white / 10% ink). Separators are hairlines inset to the text.
5. **Radii:** sheet 28 · card / group 18 · controls 14–16 · pills full. Nothing else.
6. **The primary button is an inverse pill**, 56 dp, full width, pinned at the bottom (above the keyboard when it is open). Secondary actions are quiet text buttons.
7. **Icons:** Lucide at weight 300 (`lucide_icons_flutter`, `LucideIcons300`), 22 dp, in the secondary text colour. No filled icons, no sparkles.
8. **Not an AI template:** no emoji anywhere in the UI or the voice (stripped at render by `voiceText`), no sparkle or wand icons, no gradient blobs, no centred stock illustration, no glassmorphism cards.
9. **One page per step.** Every setup step and every sheet fits on 360×740 dp, keyboard open or closed, without scrolling to reach the field or the button. When the keyboard opens the voice line collapses and the title steps down from display to title size (instant under Remove animations).
10. **Privacy by default.** Amounts on home start hidden as `₹ ••••` (fixed width, so the length does not leak the size). The eye toggles and remembers; press and hold the hero to peek.

## v2.2 Colour tokens (`lib/app/theme/kasho_tokens.dart`)

| Token | Dark | Light | Use |
|---|---|---|---|
| bg | `#0A0A0B` | `#F5F3EE` | screen |
| surface | `#131315` | `#FCFBF8` | groups, sheets |
| raised | `#1B1B1E` | `#ECE9E2` | fields, pressed keys, wheel band |
| hairline / hairlineStrong | 9% / 18% white | 10% / 20% ink | borders, separators |
| textPrimary / Secondary / Tertiary | `#F4F3EF` / `#9B9A94` / `#74736D` (v3, was `#6B6A65`) | `#171614` / `#63605A` / `#86827A` | |
| accent / onAccent / accentSoft | `#C8A96A` / `#15120B` / `#26211A` | `#85652B` / `#FFFFFF` / `#F0E8D8` | selection, progress |
| inverse / onInverse | `#F4F3EF` / `#0A0A0B` | `#171614` / `#F5F3EE` | primary button |
| positive · attention · caution | `#8DC4A0` · `#E59A85` · `#D8B676` | `#2F6E4C` · `#A9503B` · `#85590F` | under budget · over / errors · warnings |

Contrast is tested in `test/app/theme/theme_test.dart` (body text ≥ 4.5:1, tertiary ≥ 3:1). Why champagne: it reads as "money, quietly" without the cliché of green-for-money or the loudness of v1's marigold, and it sits well on both near-black and paper. It is warm, so the neutrals are warm too (no blue-grey).

## v2.3 Type (`KashoType`)

- **Inter** for all UI text (already bundled, OFL). Body 15, label 13 w500, overline 11 w500 tracked 1.4 and uppercase for section labels.
- **Inter Display Light (300)** for numbers that matter: the hero (76, −3 tracking), the keypad display (56) and keys (28), the wheel (22). Tabular figures (`tnum`) and Indian grouping (₹1,50,000). The ₹ is drawn separately at 0.42× size, raised and in the secondary colour.
- **Instrument Serif** (OFL, Google Fonts) for step titles (36, 28 with the keyboard open) and, in italic at 21, for the purse's voice line. It has no ₹ and no tabular figures, so serif styles fall back to Inter for those. Why: a serif gives the editorial, private-bank feel and lets the purse have a "voice" without a drawing; Instrument Serif is narrow, so long questions still fit on one or two lines at 360 dp.
- Fonts are subset (Latin + ₹) to keep the APK small; licences are in `assets/fonts/`.

## v2.4 Motion (`KashoMotion`, all collapse to zero under Remove animations)

- **Number roll:** the hero tweens from the old to the new value (`reveal`, ease-out-quart).
- **Staggered fade-up:** home sections and reveal lines rise 8 dp and fade in, 40 ms apart (`FadeUp`).
- **Sheets:** 340 ms spring-like ease (`sheet`); no drag handle, a small grabber line.
- **Hide/show amounts:** a short blur cross-fade (`AmountBlurSwitcher`), no bounce.
- **Keyboard:** the voice line collapses (`Collapsible`) and the title size animates.
- **Haptics:** selection tick on chips, wheel detents and keypad keys; a light impact on save (`KashoHaptics`).

## v2.5 Components (`lib/features/common/components/components.dart`)

`Pressable`, `PrimaryButton`, `QuietButton`, `KashoIconButton`, `ChoiceCard`, `KashoChip`, `KashoChoiceChips`, `SectionLabel`, `KashoTextField`, `GroupedList`, `DetailRow`, `QuietProgress`, `HeroAmount`, `MoneyText`, `AmountBlurSwitcher`, `KashoSheet` + `showKashoSheet`, `VoiceLine`, `Collapsible`, `FadeUp`. The inputs in `lib/features/inputs/` keep their v1 behaviour (iOS-like wheel, rough dates, keypad with "Varies") in the v2 look.

## v2.6 What changed on each screen

- **Setup:** a thin header (back, four progress lines with the chapter name, Skip), the voice line, a serif title with a one-line "why", the control, the pinned button. The review uses a grouped list; editing one item returns to the review with "Save".
- **Home:** greeting and date, the eye toggle and the avatar (settings) in the top row; the overline "Safe to spend today", the hero, a 2 dp progress line and "₹x left today"; the voice line; "This month" and "Today" groups; "Add an entry" pinned.
- **Sheets:** add entry (Spend / Salary / Other in), leftover, bill (Name · Amount · Due pages) and the settings sheets all use `KashoSheet`.
- **Settings:** a serif title, grouped sections (Salary, Monthly bills, Accounts, Privacy, Voice) and a quiet "Erase all data" row at the bottom.

---

# v1 (2026-12-14), kept for its flows

> **Superseded in part (CEO ruling 2026-12-15).** §0's look, §2.1 colour, §2.2 type, every mention of the purse illustration, its poses, the speech bubble and emoji, the marigold and green accents, and all of §9 are replaced by v2 above. The flows in §3–§8 still apply.


Owner: UI Lead · Status: **proposed, for CEO review** · Date: 2026-12-14
Scope: visual language, motion, the companion onboarding, home, add-entry, settings ("You"), the "find today's spending" moment, the date/amount inputs, and yearly subscriptions. Money rules stay in `BLUEPRINT.md` §4; this document never changes them. Where a design needs new data or engine behaviour, it is flagged **[Architect]**.

---

## 0. The direction in one paragraph

Kasho should feel like a calm, premium Apple-style app with one charming character in it. The UI around the purse is quiet: warm off-white (or near-black) surfaces, one green accent, one typeface (Inter), lots of space, big numbers, no clutter. The **purse is the only loud thing.** It is drawn and animated in code, so it is free, tiny, themeable and can change mood smoothly. Setup is a conversation: one question per screen, with the purse asking and reacting. Every answer is editable later from the same component. Motion is short, springy and meaningful, and each confirmed choice gets a small haptic tick.

---

## 1. Design principles

1. **One question, one screen, one thumb.** Each onboarding step asks one thing. The primary action is always a full-width button in the bottom 25% of the screen. No step scrolls on a 6.1" phone at default text size.
2. **The purse talks; the UI stays quiet.** Personality lives in the character and its speech bubble. Labels, buttons and settings use plain, neutral words ("Salary day", not "When does the money rain?"). This keeps the app fun without becoming confusing.
3. **The number is the hero.** "Safe to spend today" is the largest element on home, in tabular digits with Indian grouping (₹1,50,000). Everything else on home is secondary and can be collapsed.
4. **Rough is fine.** People don't remember exact dates or amounts. Every date input accepts "early / mid / late", every amount accepts a range ("varies ₹8,000–₹12,000"), and skipping an optional step is never punished.
5. **Edit anything, anywhere, the same way.** Each setup step is a reusable widget. Onboarding shows it full-screen; "You" (settings) opens the same widget in a sheet. Users learn one control and it works everywhere.
6. **Motion explains, never decorates.** Every animation answers a question: where did that come from, what changed, did it work? Durations are 100–450 ms, except the purse's idle breathing and one-off celebrations. With "Remove animations" switched on, the app is still complete and still friendly.
7. **On this phone, never shamed.** Copy never implies upload ("saved on this phone", never "synced" or "saved to your account"). Overspending shows a dizzy purse and a way forward, never red alarms, warning haptics or guilt.

---

## 2. Design tokens

Implement as a `ThemeExtension<KashoTokens>` (colors, spacing, radius, motion) plus a Material `ThemeData` built from it (`lib/app/theme/`). Widgets read tokens and never hard-code hex values or durations.

### 2.1 Color

> **Superseded by v2.2.**

Neutrals are slightly warm, so the app feels softer than stock grey. The brand green is the existing seed `#1F7A55`. **Marigold** is the purse's colour: it is used for the character and celebratory accents, **never for text**.

| Token | Light | Dark | Use |
|---|---|---|---|
| `bg` | `#F7F7F4` | `#0E1110` | Scaffold background |
| `surface` | `#FFFFFF` | `#181C1A` | Cards, sheets, grouped lists |
| `surfaceAlt` | `#EFEFEA` | `#222724` | Input fills, keypad keys, chips |
| `divider` | `#E3E3DE` | `#2B302D` | Hairlines (0.5–1 px) |
| `textPrimary` | `#14181A` | `#F2F4F3` | Titles, amounts, body |
| `textSecondary` | `#5B6360` | `#A4ACA8` | Supporting text |
| `textTertiary` | `#8A918E` | `#737B77` | Placeholders, disabled, icons only (≥3:1, not for body text) |
| `brand` | `#1F7A55` | `#4CC38A` | Primary buttons, progress, links, selected states |
| `onBrand` | `#FFFFFF` | `#06140D` | Text/icons on `brand` |
| `brandSoft` | `#E4F2EA` | `#12301F` | Selected chip, wheel selection band, progress track |
| `purse` | `#F2A93B` | `#F5B54F` | Purse body, celebration accents |
| `purseDeep` | `#D9862A` | `#D99A3A` | Purse shading, stitching |
| `clasp` | `#C9A24A` | `#E6C77A` | Purse kiss-lock clasp (gold) |
| `attention` | `#B4472F` | `#FF8A73` | Over-allowance amount only, validation text. Never a full red background. |
| `caution` | `#8F5A00` | `#F5B54F` | "Nearly used" hints, partial scan results |

Measured contrast (WCAG): light `textPrimary` on `bg` 16.7:1, `textSecondary` on `bg` 5.8:1, `brand` on white 5.3:1, white on `brand` 5.3:1, `attention` on white 5.4:1, `caution` on white 5.8:1. Dark `textSecondary` on `surface` 7.4:1, `brand` on `surface` 7.8:1, `onBrand` on `brand` 8.5:1, `attention` on `surface` 7.5:1. All body text passes AA (4.5:1). Tertiary is for icons and large text only.

Theme mode follows the system by default; "You → Appearance" offers System / Light / Dark.

### 2.2 Typography

> **Superseded by v2.3.**

**One family: Inter** (SIL OFL 1.1), with **Inter Display** for large numbers and titles. Inter is the closest free relative of Apple's SF Pro. Verified: the Google Fonts build of Inter contains the **₹ (U+20B9)** glyph and the **`tnum`** (tabular figures) feature. (Manrope and Plus Jakarta Sans also pass; they are the alternatives if the CEO wants a rounder voice.)

- **Bundle the font files** in `app/assets/fonts/` and include `OFL.txt`. Do **not** use the `google_fonts` package: it downloads fonts at runtime, which conflicts with the "nothing leaves the phone" posture and breaks offline.
- Use the static instances from the official Inter v4.1 release (github.com/rsms/inter/releases): Inter 400/500/600/700 and InterDisplay 500/600. Optional: subset to Latin + `₹•–—…` with `pyftsubset` to keep the APK small. Telugu/Tamil/Hindi scripts (D9, later) will need Noto Sans fonts added then.
- Every amount uses `fontFeatures: [FontFeature.tabularFigures()]` so digits don't jitter while counting up.

| Style | Font | Size/line (sp) | Weight | Tracking | Use |
|---|---|---|---|---|---|
| `hero` | Inter Display | 56/60 | 600 | −1.2 | Safe-to-spend number, reveal number |
| `display` | Inter Display | 32/38 | 600 | −0.6 | Onboarding question, large screen titles |
| `title` | Inter | 22/28 | 600 | −0.3 | Sheet titles, section heroes |
| `headline` | Inter | 17/22 | 600 | −0.2 | List section headers, card titles |
| `speech` | Inter | 17/24 | 500 | 0 | Purse speech bubble |
| `body` | Inter | 16/24 | 400 | 0 | Default text (16 is the minimum for body) |
| `callout` | Inter | 14/20 | 400 | 0 | Secondary lines, helper text |
| `label` | Inter | 13/18 | 500 | +0.1 | Chips, small buttons, captions on cards |
| `caption` | Inter | 12/16 | 500 | +0.2 | Timestamps, footnotes (never essential info) |
| `keypad` | Inter Display | 28/32 | 500 | 0 | Keypad digits |
| `amountInput` | Inter Display | 48/52 | 600 | −1.0 | Amount being typed |

Text scaling: support system font scale up to 200%. The `hero` and `amountInput` numbers sit in a `FittedBox(fit: BoxFit.scaleDown)` so a long amount shrinks instead of wrapping. Rows reflow vertically when the scale is 1.5 or more.

### 2.3 Spacing, radius, elevation

- **Spacing (4-pt grid):** `s1 4 · s2 8 · s3 12 · s4 16 · s5 20 · s6 24 · s8 32 · s10 40 · s14 56`. Screen side gutter: **20**. Gap between cards: 12. Gap between a section header and its content: 8.
- **Tap targets:** at least **48×48 dp**. Primary button height **56**, full width, radius `pill`. List rows at least 56 tall.
- **Radius:** `xs 8` (chips inside cards) · `sm 12` (inputs, keypad keys) · `md 16` (list groups, small cards) · `lg 24` (hero card, bottom-sheet top corners) · `xl 32` (onboarding illustration frame) · `pill 999` (buttons, chips, segmented control).
- **Elevation:** surfaces are separated by **colour, not shadow**. Shadows appear only on floating elements (the Add button, bottom sheets):
  - Light: `BoxShadow(color: #14181A @ 8%, blurRadius: 24, offset: (0, 8))`.
  - Dark: no shadow. Floating elements use `surfaceAlt` and a 1 px `divider` border.
- **Grouped lists** (iOS Settings style): rows inside a `surface` container with radius `md`, inset 20 from the screen edges, and hairline dividers starting at the text (not under the icon).

### 2.4 Motion tokens

| Token | Duration | Curve | Use |
|---|---|---|---|
| `tap` | 100 ms | `Curves.easeOut` | Press-down scale to 0.97 and release |
| `quick` | 180 ms | `Curves.easeOutCubic` | Chip select, toggle, segmented control, colour changes |
| `standard` | 280 ms | `Cubic(0.2, 0, 0, 1)` (emphasized decelerate) | Sheet content, list item enter, speech bubble pop |
| `step` | 420 ms | `Cubic(0.2, 0, 0, 1)` enter / `Curves.easeInCubic` exit (200 ms) | Onboarding step transition (shared-axis X) |
| `reveal` | 900 ms | `Curves.easeOutQuart` | Number count-up/count-down on result reveal |
| `ambient` | 3200 ms loop | `Curves.easeInOutSine` | Purse idle breathing |
| `spring` | physics | `SpringDescription(mass: 1, stiffness: 380, damping: 24)` | Purse bounce, sheet settle, Add-button pop |

Stagger for lists: 40 ms per item, at most 6 items staggered; the rest appear with the 6th.

**Reduce motion.** Read `MediaQuery.disableAnimationsOf(context)`. On Android this follows *Settings → Accessibility → Remove animations*. When it is true:
- no idle breathing, bounces, confetti, typewriter text or count-up (show final values);
- step transitions become a 150 ms cross-fade;
- the purse still changes mood, with a 150 ms cross-fade between poses.

Put this in one helper (`KashoMotion.of(context)`) that returns `Duration.zero`, or the cross-fade variant, so no widget checks it by hand.

**Haptics** (`KashoHaptics`, wrapping `HapticFeedback`; on Android these map to `HapticFeedbackConstants`: `selectionClick`→CLOCK_TICK, `lightImpact`→VIRTUAL_KEY, `mediumImpact`→KEYBOARD_TAP, `successNotification`→CONFIRM on API 30+):

| Event | Haptic |
|---|---|
| Wheel picker passes an item; segmented control or chip selection changes | `selectionClick` |
| Keypad key press, toggle switch, bottom-sheet snap | `lightImpact` |
| Primary confirm (Save entry, Next with a new value) | `mediumImpact` |
| Onboarding finished, scan result revealed, goal reached, payday | `successNotification` |
| Validation blocked | `lightImpact` plus a 3-cycle horizontal shake (4 dp, 300 ms) on the field |
| Overspending, errors, warnings | **none.** We never buzz at someone for spending. |

Rules: throttle to at most one haptic per 35 ms (fast wheel flings). Never use haptics on plain scrolling. "You → Sounds & haptics → Vibration" switches haptics off in-app. Android's system "Touch vibration" setting still overrides us, which is correct.

---

## 3. Navigation model

Three destinations plus one profile entry. Nothing else at the top level.

```
┌────────────────────────────────────────┐
│ Good morning, Asha            (A)   │ ← avatar opens "You" (settings), full screen
│                                        │
│              TODAY (home)              │
│                                        │
├────────────────────────────────────────┤
│   ◉ Today      ○ Goals      ○ Activity │ ← NavigationBar, 64 dp, labels always shown
└────────────────────────────────────────┘
```

| Place | What lives there |
|---|---|
| **Today** (home) | Purse + safe to spend today + today's entries + month glance + Add button. Review list badge (from 1C). |
| **Goals** | Goal cards in priority order (drag to reorder), add goal, surprise goals shown as 🎁 until opened (D13). |
| **Activity** | Full history grouped by day, search, filter by account/category. Month summary at top. Later: weekly report. |
| **You** (avatar, top right on Today) | Profile, salary, accounts & cards, bills & subscriptions, savings, purse voice & language, auto-tracking, appearance, sounds & haptics, privacy & lock, backup, about. |

Rules:
- **Add** is a single pill button anchored above the nav bar on Today only. Long-press opens quick actions: Spend · Money in · Cash ±.
- Destinations keep their scroll position. Switching tabs uses a fade-through (`quick`), not a slide.
- Deep screens (a goal, a bill) push with the platform default transition, so Android 16 predictive back works.
- Before Goals ships (WP order), the bar shows only Today and Activity. Do not show disabled tabs.

---

## 4. Companion onboarding

### 4.1 Structure

```
Welcome → [You] Name → Birthday
        → [Salary] Amount → Day → Arrived?
        → [Money] Bank & balance → Cash → Credit card
        → [Bills] Bills & subscriptions → Savings
        → Voice → Review → Purse thinks… → First reveal → "Find today's spending?" → Home
```

- **Progress:** a 4-segment bar at the top (You · Salary · Money · Bills), not 12 dots. Each segment fills as its steps are completed. Below it, a small caption: "Step 2 of 4 · Salary".
- **Layout of every step:**

```
┌────────────────────────────────────────┐
│ ‹  ▬▬▬▬ ▬▬▬▬ ▭▭▭▭ ▭▭▭▭        Skip     │ ← back, progress, Skip (only if optional)
│                                        │
│      (purse, 96 dp)  ╭──────────────╮  │
│                      │ speech line  │  │ ← bubble, typewriter text
│                      ╰──────────────╯  │
│                                        │
│  Question title (display, 32)          │
│  one-line why (callout, secondary)     │
│                                        │
│  [ the input for this step ]           │
│                                        │
│                                        │
│  ┌──────────────────────────────────┐  │
│  │             Continue             │  │ ← 56 dp pill, disabled until valid
│  └──────────────────────────────────┘  │
└────────────────────────────────────────┘
```

- **Purse behaviour each step:** the purse slides in once on Welcome and then **stays in place** (a `Hero`-like persistent layer above the `PageView`) while the content below transitions. At each step it does a small "talk" (mouth animates while text types) and reacts to the answer on Continue (nod or happy bounce) before the next question. This is the "guide like a companion" effect.
- **Typewriter:** 28 ms per character, capped at 900 ms per line. Tapping the bubble completes it. Screen readers get the full line at once (`Semantics(liveRegion: true)`).
- **Transitions:** shared-axis horizontal (`SharedAxisTransition`, `step` token). Content slides 30 dp and fades. Back reverses the direction.
- **Back:** the top-left chevron, system back or the predictive back gesture goes to the previous step with values kept. Back on Welcome exits the app (Android default).
- **Skip:** only on optional steps (Birthday, Cash, Credit card, Bills, Savings). Skip stores "not set", and the purse says a no-pressure line ("No worries, you can add this later from You.").
- **Draft:** after each Continue, the answers are saved as a draft on the phone (settings store, key `onboarding.draft`, JSON). Killing the app resumes at the same step. **[Architect]** The final save stays one atomic `completeOnboarding` transaction. The draft is deleted after it succeeds.
- **Language:** a small `EN | Hinglish` segmented pill on Welcome (default from the phone's locale: `hi` → Hinglish, otherwise English). It applies to purse lines immediately. Labels stay English in v1.

### 4.2 Step-by-step

Purse lines below are for the default **sassy** voice. Sweet/calm variants should be added to the message bank in the same style. Hinglish is given for the first three steps. The rest follow the message-bank rules (Roman script, no gendered first-person verbs).

---

**S0 · Welcome**

```
┌────────────────────────────────────────┐
│                         [ EN|Hinglish ]│
│                                        │
│                                        │
│              ( purse,                  │
│               160 dp,                  │
│              wakes up )                │
│                                        │
│   ╭────────────────────────────────╮   │
│   │ Hi! I'm your purse. Give me 2  │   │
│   │ minutes and I'll tell you what │   │
│   │ you can spend every day. 👋     │   │
│   ╰────────────────────────────────╯   │
│                                        │
│   🔒 Everything stays on this phone.   │
│  ┌──────────────────────────────────┐  │
│  │            Let's start           │  │
│  └──────────────────────────────────┘  │
└────────────────────────────────────────┘
```
- EN: "Hi! I'm your purse. Give me 2 minutes and I'll tell you what you can spend every day. 👋"
- Hinglish: "Hi! Main aapka purse. Bas 2 minute do, phir roz pata chalega kitna kharch kar sakte ho 👋" (worded to avoid gendered verbs, per the message-bank rule).
- Animation: the screen starts empty. The purse drops in from 40 dp above (spring), lands with a squash (scaleY 0.92 → 1.0), its eyes open (blink-open, 160 ms), the clasp "clicks" (`lightImpact`), and then the bubble pops in (scale 0.9 → 1, `standard`). Total about 1.1 s.
- Collects: language.

**S1 · Name** (required, but "Skip" fills a friendly default)
- Title: "What should I call you?" · Why: "Just for greetings."
- Input: one text field, auto-focused, capitalised words, max 24 characters. A "Skip" chip under it uses no name ("Good morning!").
- EN: "First things first. What do I call you?" → on Continue: "Nice to meet you, {name}! 😄"
- Hinglish: "Pehle naam batao. Kya bulaun aapko?" → "Milke accha laga, {name}! 😄"
- Animation: as letters are typed, the purse's eyes track the caret horizontally (±3 dp). On Continue it does a happy bounce.
- **[Architect]** new profile field `displayName` (string, optional).

**S2 · Birthday** (optional)
- Title: "When's your birthday?" · Why: "So I can celebrate you. Nothing else."
- Input: three-wheel date picker (Day · Month · Year; §7.1) with a toggle chip **"Just month & year"**, which hides the day wheel. The year wheel's default is 25 years ago.
- EN: "And your birthday? I love a good party 🎂" → on Continue: "Noted! I'll remember."
- Hinglish: "Birthday kab hai? Party toh banti hai 🎂" → "Note kar liya!"
- Animation: as the month wheel turns, a tiny confetti dot drifts off the purse on every tick (disabled with reduce motion).
- Use: a birthday morning message and, later, a "birthday fund" goal suggestion. Age is never shown and never used in money maths.
- **[Architect]** `birthMonth`, `birthYear`, optional `birthDay`.

**S3 · Salary amount** (required)
- Title: "How much salary hits your bank each month?" · Why: "In-hand, after tax and PF."
- Input: the amount display + in-app keypad (§7.3). No quick chips, because salaries vary too much for presets.
- EN: "Now the good part. How much lands in your account every month? 💰"
- Hinglish: "Ab asli baat. Har mahine account mein kitna aata hai? 💰"
- Animation: the purse fattens slightly as the amount grows. It does this on a log scale and is capped, so a ₹20,000 salary still looks happy.
- Reacts on Continue: "Ooh, {amount}. Let's make every rupee count."

**S4 · Salary day** (required)
- Title: "Which day does it usually arrive?"
- Input: the **day wheel** (1–31 and "Last day") in Exact mode. A secondary toggle, **"It moves around"**, switches to rough mode (Early 1–10 / Mid 11–20 / Late 21–end). Rough mode then asks "Earliest it has come?" (a day wheel limited to that window). The engine needs one anchor day; we use the earliest day, so a month is never longer than real life.
- EN: "Which day does salary usually show up?"
- Animation: a mini calendar strip under the wheel highlights the chosen day for the current month ("Next: Mon, 5 Jan").

**S5 · Salary already arrived?** (required)
- Title: "Has this month's salary already come?" · Why: shows the actual date range ("For 5 Dec – 4 Jan").
- Input: two large choice cards (each 88 dp tall, icon + label): **"Yes, it's in"** / **"Not yet"**.
- EN: "Quick check: did this month's salary already arrive?"
- Reacts: yes → excited mood ("Payday energy! 💸"); not yet → calm ("Okay, I'll count it when it comes.").

**S6 · Bank & balance** (required)
- Title: "Where does your salary go, and what's in there right now?"
- Input: bank chips (HDFC, SBI, ICICI, Axis, Kotak, TMB, Other…). "Other" opens a text field. Then the keypad: "Balance right now". ₹0 is valid. Link: "+ Add another account" (adds a second bank or wallet card inline, at most 3 in onboarding).
- EN: "Which bank gets your salary? And roughly what's in it right now? Rough is fine."
- Helper: "Open your bank app if you want the exact number. I'll wait 👀"

**S7 · Cash** (optional)
- Title: "Any cash in your wallet?"
- Input: keypad with quick chips `No cash` · `₹500` · `₹1,000` · `₹2,000`.
- EN: "Any cash on you? Even the emergency ₹500 note counts."

**S8 · Credit card** (optional)
- Title: "Do you use a credit card?"
- Input: Yes/No cards. Yes reveals: card name (chips: HDFC, SBI, ICICI, Axis, Amex, Other) · "Amount you owe right now" (keypad) · "Bill due" (day wheel, rough allowed).
- EN: "Credit card? No judgement. I just need to know what you owe so it doesn't surprise us."
- **[Architect]** onboarding currently has no card; reuse the existing card account plus the opening liability (§4.2).

**S9 · Bills & subscriptions** (optional, but encouraged)
- Title: "What do you pay regularly?"
- Input: a grid of **template chips** with icons: Rent · Home loan EMI · Phone · Internet · Electricity · Netflix · Prime · Hotstar · Spotify · YouTube · Gym · SIP · Insurance · + Custom. Tapping one opens the **Bill sheet** (§8) prefilled with name, icon and a typical frequency (Prime → Yearly). Added bills appear as rows above the grid: "Netflix · ₹649/mo · ~5th". Swipe a row left to remove it; tap it to edit.
- Running total under the list: "₹14,246 a month set aside for bills".
- EN: "Rent, EMIs, OTT, gym, anything that repeats. Tap what you pay. Yearly stuff counts too!"
- Animation: each added bill flies as a small coin into the purse (300 ms arc), and the purse's clasp closes with a `lightImpact`.

**S10 · Savings** (optional)
- Title: "Want to save a fixed amount every month?"
- Input: keypad with suggestion chips computed from salary: 10% · 20% · 30% (rounded to ₹500), plus "Not now".
- EN: "Pay yourself first! How much should I tuck away before we spend?"

**S11 · Voice**
- Title: "How should I talk to you?"
- Input: three tall cards (Sassy 😏 / Sweet 💛 / Calm 🌿). Selecting a card makes the purse **say a sample line in that voice right away** (from `morning`). The language pill repeats here.
- EN (sassy sample): the existing `morning` line with ₹870.

**S12 · Review**
- Title: "Here's what I know"
- Grouped list (one group per chapter). Each row shows its value and a chevron; tapping it jumps to that step in **edit-and-return** mode (Continue becomes "Save" and returns to Review).
- Footer: "🔒 Saved only on this phone. Change anything later in You."
- Button: **"Looks good"**.

**S13 · Purse thinks → First reveal**
```
┌────────────────────────────────────────┐
│                                        │
│            ( purse, 160 dp )           │
│        coins circle around it          │
│                                        │
│       "Doing the maths… 🧮"            │
│                                        │
│        Safe to spend today             │
│             ₹1,669                     │ ← counts up 0 → value, 900 ms
│   Bills ₹14,246 · Savings ₹12,000 kept │
│   aside · 22 days to salary            │
│                                        │
│  ┌──────────────────────────────────┐  │
│  │              Nice!               │  │
│  └──────────────────────────────────┘  │
└────────────────────────────────────────┘
```
- Runs `completeOnboarding`. The "thinking" pose lasts at least 800 ms (so it reads as an event) and at most until the save completes.
- Then the number counts up with tabular digits, `successNotification`, and the purse switches to excited/happy with a jump.
- EN: "Done! You can spend ₹1,669 today and still pay every bill. 🎉"
- Error path: the existing message ("Couldn't save on this phone. Try again; nothing was half-saved.") in the bubble, with the purse in "nervous" pose, plus a Retry button.

**S14 · Find today's spending** → §5. Then Home.

### 4.3 Editable later

Every step is a widget `SetupStep<T>` with `value`, `onChanged`, and a `mode` (`onboarding` | `edit`). "You" opens the same widget in a modal sheet with **Save** / **Cancel**. Mapping:

| You → row | Opens step |
|---|---|
| Profile → Name, Birthday | S1, S2 |
| Salary → Amount, Day | S3, S4 |
| Accounts & cards → each account | S6 / S7 / S8 (single-account variants) |
| Bills & subscriptions → each bill | Bill sheet (§8) |
| Savings | S10 |
| Purse → Voice, Language | S11 |

Changing salary, bills or savings shows a one-line preview before saving: "Today's safe-to-spend: ₹1,669 → ₹1,540". **[Architect]** This needs a "what-if" call on the engine with draft input. Per ADR-0005, the confirmed change applies from tomorrow's allowance, or immediately if the user confirms "Apply today", the same as mid-cycle goals.

---

## 5. "Find today's spending" moment

The Architect owns the source (notification access per ADR-0002, and whether already-delivered messages can be read). The UX below works for either source. Copy variants are marked **[N]** (notification access) and **[S]** (message inbox).

### 5.1 The ask (right after the first reveal)

```
┌────────────────────────────────────────┐
│            ( purse, curious )          │
│  ╭──────────────────────────────────╮  │
│  │ Spent anything today already?    │  │
│  │ I can check your bank alerts and │  │
│  │ count it for you. 🔍              │  │
│  ╰──────────────────────────────────╯  │
│                                        │
│  ✓  Only bank and UPI payment alerts   │
│  ✓  Read on this phone. Never uploaded │
│  ✓  Switch it off any time in You      │
│                                        │
│  ┌──────────────────────────────────┐  │
│  │       Check today's spending      │  │
│  └──────────────────────────────────┘  │
│             Not now                    │
└────────────────────────────────────────┘
```
- "Not now" goes to Home. Home then shows a dismissible card: "Want me to count today's spends automatically? Set up".

### 5.2 Permission handoff

- **[N]** Notification access is a system settings page, not a dialog. First show a coach screen: a mock of the Android toggle row "Kasho ○" animating to "Kasho ●" (a loop, 1.6 s). Copy: "On the next screen, find **Kasho** and switch it on. Then come back." Button: "Open settings".
- When the app resumes (`AppLifecycleState.resumed`), check the permission. If granted, go straight to scanning with "Thanks! 🙌". If not granted, show the denied state (§5.5).
- **[S]** If a runtime permission dialog is used, show the same three bullets first, then the system dialog.

### 5.3 Scanning animation (1.2–4 s)

```
┌────────────────────────────────────────┐
│                                        │
│     ▢ HDFC  ▢ GPay   ▢ PhonePe        │ ← small message "envelopes" drift down
│          ↘     ↓     ↙                │
│            ( purse, mouth open,        │
│              reading glasses )         │
│                                        │
│   Checking today's alerts…             │
│   Found 3 payments                     │ ← counter ticks up (selectionClick per find)
└────────────────────────────────────────┘
```
- Envelopes are simple rounded rects with a 2-line skeleton and an icon. They are drawn in code, spawned every 250 ms, and fall into the purse's mouth with a slight arc.
- Each *found* payment increments the counter (with `selectionClick`). The purse chews briefly (mouth squash 2×, 160 ms).
- Minimum display 1.2 s, so it doesn't feel fake-fast. If the scan takes more than 4 s, show the text "Still reading… lots of alerts today!"
- Reduce motion: a static purse, a linear progress bar and the counter only.

### 5.4 Result confirm → home reveal

```
┌────────────────────────────────────────┐
│  I found 3 payments today              │
│  ₹640 in total                         │
│                                        │
│  ┌──────────────────────────────────┐  │
│  │ ☕ Chai Point · HDFC UPI   ₹40  ●│  │ ← each row has an include switch
│  │ 🛒 Zepto · HDFC CC        ₹480 ●│  │
│  │ 🚕 Uber · GPay            ₹120 ●│  │
│  └──────────────────────────────────┘  │
│  2 alerts for the same payment merged  │ ← caption, only when dedup happened
│                                        │
│  ┌──────────────────────────────────┐  │
│  │            Looks right            │  │
│  └──────────────────────────────────┘  │
│          Add one I missed              │
└────────────────────────────────────────┘
```
- Rows stagger in (40 ms). Switching a row off greys it out and updates the total (`quick`).
- Ambiguous items (salary-like credits, transfers to own account) are **off by default** with a "?" chip that opens a choice: Spend / Transfer / Money in.
- "Looks right" saves the entries and goes to **Home**. There, the hero number animates **from today's allowance down to "left today"** (₹1,669 → ₹1,126, 900 ms) and the purse reacts with the matching `spendOk` / `spendOver` mood and line.

### 5.5 States

| State | Purse | Copy (EN) | Actions |
|---|---|---|---|
| Denied / not switched on | calm, shrugs | "No problem! Add spends with + any time. Want me to count them later? It's in You → Auto-tracking." | "Go to home" · "Try again" |
| None found | happy | "Nothing spent today yet, or no alerts to read. Fresh start! ✨" | "Go to home" |
| **[N]** None found, likely cleared | calm | "I can only read alerts still sitting in your notifications. From now on, I'll catch them as they come." | "Go to home" |
| Partial (some unreadable) | nervous-friendly | "Found 3 payments. 2 alerts I couldn't understand. Tap to add them yourself?" | list + a "2 to check" row that opens the review list |
| Error | nervous | "Something went wrong reading alerts. Nothing was saved. Try again?" | "Try again" · "Skip" |

All states keep the privacy line visible: "Read on this phone. Never uploaded."

---

## 6. Screens

### 6.1 Home (Today)

```
┌────────────────────────────────────────┐
│ Good morning, Asha            (A)   │ ← headline; avatar 40 dp
│ Sun, 14 Dec · 22 days to salary        │ ← callout, secondary
│                                        │
│          ( purse 120 dp, mood )        │
│   ╭──────────────────────────────────╮ │
│   │ You can spend ₹870 today. Chai's │ │
│   │ on me ☕                          │ │
│   ╰──────────────────────────────────╯ │
│                                        │
│          Safe to spend today           │ ← label
│               ₹870                     │ ← hero 56, tabular
│   ▓▓▓▓▓▓▓▓▓▓▓░░░░░  ₹330 of ₹1,200     │ ← 6 dp rounded bar, brand on brandSoft
│                                        │
│ ┌─────────────────┐ ┌────────────────┐ │
│ │ This month      │ │ 🏖 Goa          │ │ ← glance cards, horizontally scrollable
│ │ ₹18,400 left    │ │ 62% · on track │ │
│ └─────────────────┘ └────────────────┘ │
│                                        │
│ Today                        See all › │
│ ┌──────────────────────────────────┐   │
│ │ ☕ Chai Point      9:12   −₹40    │   │
│ │ 🚕 Uber            8:40   −₹120   │   │
│ └──────────────────────────────────┘   │
│                                        │
│            ( + Add )                   │ ← floating pill, 56 dp
├────────────────────────────────────────┤
│   ◉ Today      ○ Goals      ○ Activity │
└────────────────────────────────────────┘
```
- Hero states: **over allowance** shows "₹120 over today" in `attention` colour (not red background), the purse dizzy, and the line from `spendOver` (which already offers a path forward). **Zero allowance morning** uses `morningZero`.
- Tapping the purse makes it say the next variant (seeded), with a bounce. Rate limit 1/s.
- Pull to refresh re-reads storage (keep current behaviour).
- Leftover choice (D4) and "salary arrived?" prompts appear as **one** card above "Today", never as dialogs on launch.
- Entry rows: swipe left to delete (with undo snackbar), tap to edit. Amounts are right-aligned and tabular. Money in shows "+₹" in `brand`.
- Empty "Today": the purse line covers it; the list area shows "No spends yet today" in `textTertiary`, plus the auto-tracking card if not set up.

### 6.2 Add-entry sheet

A modal bottom sheet, 92% height, top radius `lg`, drag handle. It opens **straight onto the keypad**: amount first, as in Apple Cash.

```
┌────────────────────────────────────────┐
│                 ───                    │
│   [ Spend | Money in | Salary ]        │ ← segmented, selectionClick
│                                        │
│                ₹480                    │ ← amountInput 48, live Indian grouping
│        ₹390 left today after this      │ ← live preview, secondary
│                                        │
│  [🍔 Food][🛒 Groceries][🚕 Travel][⋯] │ ← category chips, horizontal scroll
│  Where?  Zepto                     ›   │ ← optional row → text field
│  From    HDFC Credit Card          ›   │ ← account row → small picker sheet
│  When    Today, now                ›   │ ← date row → wheel (today default)
│                                        │
│   1   2   3                            │
│   4   5   6                            │
│   7   8   9                            │
│   00  0   ⌫                            │
│  ┌──────────────────────────────────┐  │
│  │             Add ₹480              │  │ ← label carries the amount
│  └──────────────────────────────────┘  │
└────────────────────────────────────────┘
```
- The live preview uses the same engine path as home ("₹390 left today after this", or "That's ₹120 over today. Tomorrow adjusts." in `caution`).
- Save: the sheet slides down, the entry row appears on home with a 280 ms highlight, the hero number counts to its new value, and the purse reacts (existing snackbar message moves into the purse bubble).
- "Salary" segment: keypad + "Received in" account + date. Copy: "Pay that funds this month".

### 6.3 You (settings)

Large title "You" that collapses on scroll (`SliverAppBar.large`). Grouped inset lists:

```
┌────────────────────────────────────────┐
│ You                                    │
│ ┌────────────────────────────────────┐ │
│ │ (A) Asha                        │ │
│ │     Birthday in March   Edit ›     │ │
│ └────────────────────────────────────┘ │
│ MONEY                                  │
│ ┌────────────────────────────────────┐ │
│ │ 💼 Salary       ₹78,000 · 5th   ›  │ │
│ │ 🏦 Accounts & cards       3     ›  │ │
│ │ 🧾 Bills & subscriptions  ₹14,246/mo ›│
│ │ 🐷 Savings      ₹15,000/mo      ›  │ │
│ └────────────────────────────────────┘ │
│ PURSE                                  │
│ ┌────────────────────────────────────┐ │
│ │ 😏 Voice                Sassy   ›  │ │
│ │ 🗣 Language             English ›  │ │
│ │ 🔔 Morning & night messages     ›  │ │
│ └────────────────────────────────────┘ │
│ APP                                    │
│ ┌────────────────────────────────────┐ │
│ │ 🔍 Auto-tracking         Off    ›  │ │
│ │ 🎨 Appearance            System ›  │ │
│ │ 📳 Sounds & haptics             ›  │ │
│ │ 🔒 Privacy & app lock           ›  │ │
│ │ 💾 Backup & export              ›  │ │
│ │ ℹ️ About Kasho                   ›  │ │
│ └────────────────────────────────────┘ │
│   🔒 All your money data stays on      │
│      this phone.                        │
└────────────────────────────────────────┘
```
- Emoji in the mock stand for **Lucide icons** in a 32 dp rounded-square tile tinted `brandSoft`.
- Rows show their current value so most visits need no tap. Detail screens are short lists of rows that open steps from §4.3.

---

## 7. Date and amount input

### 7.1 `KashoWheel`: the wheel picker

Build our own on `ListWheelScrollView.useDelegate` + `FixedExtentScrollController` + `FixedExtentScrollPhysics`, so we control Android haptics and styling. Do not rely on `CupertinoPicker`'s built-in haptic feedback, which targets iOS; `CupertinoPicker` remains a fallback.

| Property | Value |
|---|---|
| `itemExtent` | 44 |
| Visible items | 5 (height 220) |
| `diameterRatio` | 1.4 · `perspective` 0.003 · `squeeze` 1.0 |
| `useMagnifier` / `magnification` | true / 1.12 |
| `overAndUnderCenterOpacity` | 0.45 |
| Selection band | rounded rect radius `sm`, `brandSoft`, behind the centre row, full width minus 16 |
| Edge fade | `ShaderMask` with a vertical linear gradient to transparent over the top and bottom 30% |
| Text | centre `title` 22/600 `textPrimary`; others 20/400 `textSecondary`; tabular digits |
| Looping | day and month wheels loop (`ListWheelChildLoopingListDelegate`); the year wheel does not |
| Haptic | `selectionClick` in `onSelectedItemChanged` (fires per item passed), throttled to 35 ms |
| Snap | `FixedExtentScrollPhysics` (always lands centred); a settle tick is the last item-change haptic |
| Tap | tapping a non-centre item animates to it (`standard`) |
| Multi-wheel | day/month/year wheels side by side with an 8 dp gap and one shared selection band |
| Invalid dates | 31 Feb: the day wheel clamps to the month's last day after the month settles (animated) |
| Accessibility | `Semantics(value: '5th', increasedValue, decreasedValue, onIncrease, onDecrease)`. TalkBack swipe up/down changes the value. A visible "Type instead" link opens a numeric field. |

### 7.2 `RoughDatePicker` modes

One widget with a segmented header `Exact | Roughly`:

| Use | Exact | Roughly |
|---|---|---|
| Monthly day (bill due, salary day, card due) | Day wheel: 1…31, "Last day" | Three big chips: **Early** (1–10) · **Mid** (11–20) · **Late** (21–end) |
| Yearly date (subscription renewal) | Month wheel + day wheel | Month wheel + Early/Mid/Late chips |
| Birthday | Day + Month + Year wheels | Month + Year wheels ("Just month & year") |
| Past date (add entry) | Chips: Today · Yesterday · then a Day+Month wheel | n/a |

Display text: exact "5th" or "5 Mar"; rough "~early month" or "~mid-March". The tilde always signals rough.

**[Architect] Storage and meaning of rough dates:** store `day` plus `precision` (`exact` | `early` | `mid` | `late`). Proposed engine mapping:
- reserving (when it counts as already due in a mid-month setup): use the **last** day of the window, so we never assume a bill is already paid;
- reminders: use the **first** day of the window;
- "Last day" = the month's last day (28–31).

### 7.3 `AmountKeypad`

- Custom 3×4 grid (1–9, `00`, `0`, `⌫`). Keys are 64 dp tall, `surfaceAlt`, radius `sm`, with the `tap` press-scale and `lightImpact` per press. The system keyboard is not used, so it is consistent, fast and has no decimal confusion. Whole rupees only in v1, which matches how people think. Paise are not needed for manual entry.
- Display: `₹` in `textSecondary` + digits in `amountInput`, grouped live the Indian way as you type (`1,50,000`). Each new digit slides up 8 dp and fades in (`quick`). A blinking caret is not needed.
- Long-press ⌫ clears with a quick fade. The maximum is 9 digits (₹99,99,99,999); extra presses give a shake and no haptic.
- Optional quick chips above the keypad (per context: `+₹100` `+₹500` `+₹1,000`, or the percentage chips in Savings).
- **Range mode** (bills that vary): a `Fixed | Varies` toggle; "Varies" shows two stacked displays "From ₹8,000" / "Up to ₹12,000", with the active one underlined in `brand`. Validation: "Up to" must be ≥ "From" (inline `attention` text: "Highest should be more than lowest").
- Accessibility: each key has a semantics label ("5", "Delete"). The display is a live region that reads "₹1,50,000".

---

## 8. Yearly subscriptions

### 8.1 Entering (Bill sheet)

```
┌────────────────────────────────────────┐
│                 ───                    │
│  (🎬)  Prime Video                      │ ← icon + editable name
│                                        │
│  How often?                            │
│  [ Monthly | Every 3 months | Yearly ] │ ← segmented, selectionClick
│                                        │
│  Amount        ₹1,499            ›     │ ← keypad (Fixed / Varies)
│  Renews        ~mid-March        ›     │ ← RoughDatePicker (yearly mode)
│                                        │
│  ┌──────────────────────────────────┐  │
│  │ I'll set aside ₹125 a month, so  │  │ ← purse tip card (brandSoft)
│  │ March doesn't hurt. 😌            │  │
│  └──────────────────────────────────┘  │
│  ┌──────────────────────────────────┐  │
│  │               Save               │  │
│  └──────────────────────────────────┘  │
└────────────────────────────────────────┘
```
- Template chips preset frequency (Prime, Amazon Prime, YouTube Premium yearly plans → Yearly; Netflix, Spotify → Monthly; insurance → Yearly).
- "Every 3 months" is included because it is common in India (quarterly broadband, school fees). If the CEO wants it simpler, hide it (open question 2).

### 8.2 Showing

- In lists: **"Prime Video · ₹1,499/yr · renews ~mid-March"**, with a second line "₹125/mo set aside" in `textSecondary`.
- In "Bills & subscriptions": a total header "₹14,246 a month" plus a breakdown: "Monthly bills ₹13,746 · Yearly & quarterly (set aside) ₹500".
- In the renewal month: the row gets a `brandSoft` chip "Renews this month", and when matched it shows "Paid ✓ from savings-for-subs".
- On home, a renewal shows in the month glance card ("Prime renews ~mid-month · covered ✓"). It is never an alarm.

### 8.3 How it counts monthly **[Architect + CEO decision]**

Recommended: **spread it.** A yearly bill reserves `amount ÷ 12` (rounded up to whole rupees) every cycle into an invisible "subscriptions pot". When the renewal debit arrives, it is consumed from the pot like any fixed cost. If the pot is short (bill added a few months before renewal), the remaining months share the gap. If the renewal is in the current cycle and nothing is saved, the full amount is reserved now. This avoids a "bad month" and matches the "every rupee has a job" story.

Alternative: reserve the full amount only in the renewal cycle. It is simpler, but that month's daily allowance drops sharply. Not recommended.

---

## 9. The purse, drawn in code

> **Superseded (CEO ruling 2026-12-15):** the purse illustration was removed in WP 1b-UI-06. The persona is a voice line only (v2.1 rule 8, v2.3).

Free, small, and changes mood smoothly. Implement as `PurseView(mood, fullness, talking, size)` with a `CustomPainter`. The painter draws a `PursePose`, and poses `lerp` between moods over 350 ms (`spring` for bounces).

**Shape (on a 160 × 160 canvas, scale to size):**
- Body: an Indian *batua*-style kiss-lock pouch. A rounded trapezoid, top width 96, bottom width 120, height 92, corner radius 36 at the bottom and 18 at the top. Vertical gradient `purse` → `purseDeep`. A dashed stitch line 6 dp inside the edge (`purseDeep`, 1.5 dp, dash 4/3).
- Clasp: a gold frame arc across the top (stroke 5, `clasp`) and two **kiss-lock balls** (r 7) meeting at the centre. When "open" (excited/celebrating), the balls part by 10 dp and 2–3 coin circles peek out.
- Face (centre at 0, +8): eyes are ellipses 7×9 at x ±18; the mouth is a quadratic path with width 22; cheeks are blush circles r 6 at 25% opacity (pink `#F28B82`).
- **Fullness** (0…1, from left-today ÷ allowance): body width × (0.88 + 0.12 × fullness). It never looks "empty", even at 0.

**Poses per `Mood`:**

| Mood | Eyes | Mouth | Body / extras | Motion |
|---|---|---|---|---|
| `happy` | open, gentle | smile (curve +0.6) | normal | idle breathe, blink every 3–6 s |
| `nervous` | slightly smaller, looking sideways | small wavy line | 1 sweat drop at top-right | tiny side-to-side shiver every 4 s (2 dp) |
| `dizzy` | swirl spirals | small "o" | thinner (fullness clamp 0.3), tilt ±4° | slow wobble (3 s); **cute, not sad** |
| `excited` | big round + sparkle highlight | open grin | clasp open, coins pop | two hops (spring), then idle |
| `celebrating` | happy arcs (^ ^) | wide open smile | clasp open, confetti burst (code particles, 40 pieces, 1.2 s) | jump + 360° coin orbit |
| `proud` | closed happy arcs | smug smile | chin up (tilt −6°), small star near clasp | slow nod |
| `missingYou` | open, looking up-left | small pout | holds a tiny 👋 hand shape | gentle wave every 5 s |
| `lowCash` | open, peeking down | flat line | thinner, looks into its own clasp | peek-down loop |

**Motions:** idle breathe (scaleY 1.00 ↔ 1.02, `ambient`); blink (eyelid scaleY 1 → 0.1 → 1 over 140 ms, at seeded random 3–6 s intervals); talk (mouth openness 0 ↔ 0.7 every 110 ms while the typewriter runs); react bounce (translateY −14 dp, spring, squash 0.94 on landing). With reduce motion: static pose, cross-fade between moods, no particles.

Performance: one `AnimationController` per purse, `RepaintBoundary` around it, nothing animates offscreen (`TickerMode`). Confetti uses a simple particle list in the same painter. No extra package is needed.

Why not Rive or Lottie for the purse: Rive adds a native runtime (`rive_native`) and needs the Rive editor workflow. LottieFiles assets are free for commercial use under the Lottie Simple License, but no existing file is *our* purse, and changing mood smoothly needs a state machine. Code gives exact brand control at ~0 KB. Revisit Rive in v2 if a designer joins.

---

## 10. Packages and assets

All are free for commercial use. Versions were checked on pub.dev on 2026-12-14. Analysis by pub.dev was run on Flutter 3.50.2 / Dart 3.14.2.

| Item | URL | License | Pin | Why | Risk |
|---|---|---|---|---|---|
| **flutter_animate** | https://pub.dev/packages/flutter_animate | BSD-3-Clause | `4.5.2` | Declarative fades, slides, shake, shimmer, stagger; less boilerplate for list and step entrances | Last release ~2 years ago (150/160 points, no errors on 3.50). Reduce motion is not built in, so wrap in `KashoMotion`. If it breaks, it's replaceable with implicit animations. |
| **animations** (flutter.dev) | https://pub.dev/packages/animations | BSD-3-Clause | `3.0.0` | `SharedAxisTransition` / `PageTransitionSwitcher` / fade-through for onboarding steps and tab switches | Depends on `material_ui ^1.0.0`, which matches our import. Low risk. |
| **lucide_icons_flutter** | https://pub.dev/packages/lucide_icons_flutter | MIT (icons: Lucide, ISC) | `4.0.5` | Clean 1.5–2 px line icons close to SF Symbols; includes `indian-rupee`, `wallet`, `piggy-bank`, `receipt`, `repeat` | 160/160 points on 3.50, published recently. Keep the ISC/MIT notice in About → Licenses (`LicenseRegistry` does this automatically for packages). |
| **sensors_plus** | https://pub.dev/packages/sensors_plus | BSD-3-Clause | ^7.1.1 | Accelerometer for the tank's tilt (v5 §6) | Stream paused in the background and under Remove animations. |
| **Inter / Inter Display** font | https://github.com/rsms/inter/releases (v4.1) · https://fonts.google.com/specimen/Inter | SIL OFL 1.1 | v4.1 static TTFs, bundled | Apple-like UI type; ₹ glyph and `tnum` verified | Bundle `OFL.txt` and register it with `LicenseRegistry`. If subsetting, keep the licence file with the subset. |
| Material Symbols (built-in `Icons`) | https://fonts.google.com/icons | Apache-2.0 | ships with Flutter | Fallback icons | none |
| Flutter `HapticFeedback`, `ListWheelScrollView`, `CustomPainter` | SDK | BSD-3-Clause | SDK | Haptics, wheel picker, purse | none |

**Considered and rejected:**
- `phosphor_flutter` 2.1.0 (MIT): **fails analysis on Flutter 3.50**, because it extends `IconData`, which is now `final`. Do not use it.
- `material_symbols_icons` (Apache-2.0): analysis warnings on 3.50 and a very large font. Not needed.
- `google_fonts`: runtime download conflicts with privacy and offline use. Bundle instead.
- `rive` 0.14.11 (MIT runtime): a native runtime and editor workflow; overkill for v1. Rive community files carry per-file licenses (often requiring attribution). Not used.
- `lottie` 3.8.2 (MIT) plus LottieFiles free animations (Lottie Simple License: commercial use OK, attribution optional, redistributed files keep the same licence). Allowed as a **fallback** for one-off illustrations if we ever need one, recording each file's URL and licence in `docs/design/assets.md`. Not needed for v1.
- `confetti` 0.8.0 (MIT): old; our painter does confetti in ~60 lines.

Net new dependencies: **3 packages + 1 font.**

---

## 11. Implementation plan (for the UI developer)

Each WP is one branch (`wp/1b-ui-NN-slug`), has widget tests, passes `bash app/tool/check.sh`, and is verified on the S26 Ultra in both light and dark, with font scale 1.0 and 2.0, and with "Remove animations" on.

| WP | Deliverable | Test / acceptance | Depends on |
|---|---|---|---|
| **UI-00 Spike** | Add the 3 packages + Inter fonts to `pubspec.yaml`; one throwaway screen using each; record APK size delta | `check.sh` green on 3.50; APK delta < 1.5 MB | none |
| **UI-01 Tokens & theme** | `lib/app/theme/`: `KashoTokens` ThemeExtension, `ThemeData` light/dark, text theme, `KashoMotion`, `KashoHaptics` (with in-app off switch + throttle) | Unit tests: contrast pairs ≥ thresholds (compute in test); `KashoMotion` returns zero/cross-fade when `disableAnimations` | UI-00 |
| **UI-02 Base components** | `PrimaryButton`, `ChoiceCard`, `KashoChip`, `GroupedList`/`GroupedRow`, `KashoSheet`, `Pressable` (tap scale), `SpeechBubble` (typewriter) | Widget tests for semantics, 48 dp targets, typewriter tap-to-complete | UI-01 |
| **UI-03 Purse** | `PurseView` + `PursePose` + painter, all 8 moods, idle/blink/talk/bounce, confetti; a debug gallery page (dev builds only) | Golden tests per mood (static frame); pose `lerp` unit tests; reduce motion shows no ticker | UI-01 |
| **UI-04 Inputs** | `KashoWheel`, `RoughDatePicker` (all modes in §7.2), `AmountKeypad` (fixed + range), `formatRupeesLive` (reuse `rupee_format.dart`) | Tests: haptic called per item change (mock `SystemChannels.platform`), throttle, day clamping 31→28/29, range validation, Indian grouping while typing | UI-02 |
| **UI-05 Onboarding shell** | Step framework (`SetupStep`, progress bar, persistent purse layer, shared-axis transitions, back/skip, draft save/resume), S0–S5 | Test: kill/resume restores step and values; back keeps values; skip only on optional steps | UI-03, UI-04, **[Architect]** profile fields |
| **UI-06 Onboarding money & bills** | S6–S12, Bill sheet with frequency and rough dates, review with edit-and-return, S13 reveal | Persona A scenario through the UI gives **₹1,669 on Dec 5**; review edits return to Review | UI-05, **[Architect]** yearly bills, rough dates, card in onboarding |
| **UI-07 Home** | New home layout, hero states, glance cards, entry rows (swipe delete + undo), purse tap lines, NavigationBar (Today + Activity) | Golden numbers on home unchanged; over-allowance shows `attention` and no red background | UI-03 |
| **UI-08 Add sheet** | Keypad-first add sheet, category chips, live "left today after this" preview, date chips | Test: saving updates hero via count animation; salary saves as `TxnType.salary` | UI-04, UI-07 |
| **UI-09 You** | Settings redesign; each row opens the same `SetupStep` in a sheet; what-if preview before saving | Test: editing salary from You and from onboarding hits the same code path | UI-06, **[Architect]** what-if |
| **UI-10 Find today's spending** | Ask, handoff coach, scanning animation, confirm list, home reveal, all 5 states, against a **fake source** interface | Widget tests for each state with the fake; real source plugged in by the 1C capture WP | UI-07, **[Architect]** capture API |
| **UI-11 Polish & a11y pass** | TalkBack walk-through of onboarding and home, 200% text, contrast spot-check, reduce motion, haptics off, Hinglish lines | Checklist signed off on device | all |

Suggested order: UI-00 → 01 → (02, 03, 04 in parallel; file-disjoint) → 05 → 07 → 06 → 08 → 09 → 10 → 11.

**Hand-offs to the Chief Architect** (contract or data changes this design needs):
1. Profile: `displayName`, birthday (`birthDay?`, `birthMonth`, `birthYear`).
2. Bills: `frequency` (monthly | quarterly | yearly), `renewalMonth` for non-monthly, `dayPrecision` (exact | early | mid | late), and the engine rule for spreading yearly bills (§8.3) and rough-date mapping (§7.2).
3. Onboarding answers: multiple accounts, credit card + opening liability, cash optional.
4. Draft persistence key for onboarding.
5. What-if engine call ("today's safe-to-spend if these settings change").
6. "Find today's spending" source API: `Stream<ScanProgress>` with `found`, `unreadable`, `merged` counts and a final list of candidate entries (ambiguous flagged).

---

## 12. Open questions for the CEO

1. **Yearly subscriptions: spread or lump?** Recommended: spread (₹1,499/yr → ₹125 set aside every month). The alternative is reserving the whole amount in the renewal month. *My default if no answer: spread.*
2. **Include "Every 3 months"** as a frequency, or only Monthly and Yearly? *Default: include it.*
3. **Birthday:** OK to ask for full date with a "just month & year" option, used only for a birthday message and never for money? *Default: yes, optional.*
4. **Navigation:** 3 tabs (Today · Goals · Activity) plus the avatar for settings, as in §3. *Default: yes.*
5. **Purse look:** a marigold Indian kiss-lock *batua* (§9). Happy with that colour and shape, or would you prefer a modern wallet or a different colour?
6. **Hinglish UI labels:** v1 keeps buttons and labels in English and only the purse speaks Hinglish. Should labels also switch? (Doing so means a translation pass.)
7. **Haptics default:** on, with an in-app off switch. OK?
8. **App lock prompt:** offer "Lock Kasho with fingerprint" at the end of onboarding (one extra screen), or only in You → Privacy? *Default: only in You, to keep setup short.*

---

*Reference patterns we borrowed (patterns only, no branding or assets copied): Apple Health / Apple Wallet setup (one question per screen, large titles, grouped inset settings); Apple Cash (keypad-first amount entry); Duolingo (mascot-led onboarding where the character reacts to each answer); Cleo (a money companion with a sassy voice, used as a tone reference); Monzo ("left to spend today" as the hero number, a calm feed); iOS date wheels (picker feel), with Android haptics added by us.*
