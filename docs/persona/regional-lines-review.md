# Tamlish and Tenglish purse lines: naturalness review

Every Tamlish (Tamil in Roman script, Chennai casual) and Tenglish (Telugu in Roman script, Hyderabad casual) line the purse can say, next to the English line it translates. The code is the source of truth: `app/lib/domain/persona/message_bank.dart` (message bank) and `app/lib/features/onboarding/companion/setup_lines.dart` (setup chat). If this file and the code differ, the code wins.

## How to review

Paste one section at a time into ChatGPT, or show it to a native speaker, with this prompt:

> These are short messages from a friendly talking purse in an Indian budgeting app, written in Tamlish / Tenglish the way young people in Chennai / Hyderabad text. For each line: is it natural? Is it warm and never shaming or scary? Does it avoid gendered forms for the purse and the user (the purse has no gender, and the user can be anyone)? Suggest a more natural version where needed. Keep `{placeholders}` exactly as they are.

Notes for the reviewer:

- `{amount}`, `{left}`, `{over}` and other money placeholders are filled by the app with a formatted rupee amount such as ₹1,669. `{goal}` is a goal name, `{cost}` a bill name, `{days}` a number.
- `{merchant}` is a shop or category name. When it is unknown it becomes "indha item" (Tamlish) or "ee item" (Tenglish), so lines read "indha item la ₹200" / "ee item ki ₹200".
- 🎁 stands in for a surprise goal's name, which must never be shown.
- Each line is a close translation of the English line on its row; small changes for idiom are deliberate (e.g. "filter coffee" in Tamlish, "chai bandi" in Tenglish).
- Gendered address words (machaan, da, di, ra, bro) are deliberately not used, because the user can be of any gender. Respectful-casual "neenga" / "meeru" is used instead.

## salaryArrived

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | PAYDAY! I'm so full I can barely zip! 💰 | PAYDAY! Purse full-aa nirambiduchu, zip-e poda mudiyala! 💰 | PAYDAY! Purse full ayipoyindi, zip kuda padatledu! 💰 |
| 2 | Ka-ching! {amount} just landed. Bills first, then we plan the fun 😎 | Ka-ching! {amount} vandhaachu. First bills, apram jolly plan 😎 | Ka-ching! {amount} vachesindi. Mundu bills, tarvata fun plan 😎 |
| 3 | Salary's in! {amount} of pure joy. Let's make it last the whole month 💪 | Salary vandhaachu! {amount}, semma santhosham. Maasam full-aa varra maadhiri paathukalaam 💪 | Salary vachindi! {amount}, full happy. Nela antha saripoyela chuddam 💪 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Your salary is here! {amount} safe with me 💛 | Unga salary vandhaachu! {amount} en kitta safe-aa irukku 💛 | Mee salary vachindi! {amount} naa daggara safe ga undi 💛 |
| 2 | Payday hugs! {amount} arrived and I'm feeling so cosy 🥰 | Payday hug! {amount} vandhuruchu, romba cosy-aa feel aagudhu 🥰 | Payday hug! {amount} vachindi, chala cosy ga undi 🥰 |
| 3 | Yay, {amount} came in! You worked hard for this 💛 | Yay, {amount} vandhaachu! Neenga kashtapattu sambaadhichadhu 💛 | Yay, {amount} vachindi! Meeru kashtapadi sampadinchindi 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Salary received: {amount}. A fresh cycle begins. | Salary vandhuduchu: {amount}. Pudhu cycle start. | Salary vachindi: {amount}. Kotha cycle start. |
| 2 | {amount} has arrived. Fixed costs first, then your goals, then your days. | {amount} vandhaachu. Mudhalla fixed selavu, apram goals, apram daily budget. | {amount} vachindi. Mundu fixed kharchulu, tarvata goals, tarvata daily budget. |
| 3 | Payday. {amount} in, and a calm plan ahead 🌿 | Payday. {amount} vandhaachu, nidhaanamaa plan pannalaam 🌿 | Payday. {amount} vachindi, prashantanga plan cheddam 🌿 |

## extraIncome

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Ooh, bonus money! {amount} extra. Goal or treat? You decide 😏 | Ooh, bonus kaasu! {amount} extra. Goal-aa illa treat-aa? Neenga sollunga 😏 | Ooh, bonus dabbulu! {amount} extra. Goal aa leka treat aa? Meere cheppandi 😏 |
| 2 | {amount} out of nowhere? I like it. Shall we park some in a goal? ✨ | Thideernu {amount}? Enakku pudichirukku. Konjam goal la park pannalaamaa? ✨ | Sudden ga {amount}? Naaku nachindi. Konchem goal lo park cheddama? ✨ |
| 3 | Extra {amount} just walked in. Let's give it a job 💼 | Extra {amount} ulla vandhuruchu. Adhukku oru velai kudukkalaam 💼 | Extra {amount} lopaliki vachindi. Daaniki oka pani iddam 💼 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | A little extra! {amount} came in. Want to give some to a goal? 💛 | Konjam extra! {amount} vandhuchu. Konjam goal-ukku kudukkalaamaa? 💛 | Konchem extra! {amount} vachindi. Konchem goal ki iddama? 💛 |
| 2 | {amount} extra, how lovely! Let's decide together where it goes 🥰 | {amount} extra, evlo nalla vishayam! Enga poganum-nu serndhu decide pannalaam 🥰 | {amount} extra, entha baagundi! Ekkadiki vellalo kalisi decide cheddam 🥰 |
| 3 | Bonus {amount}! Maybe a little for your goals? 💛 | Bonus {amount}! Konjam unga goals-ukku vechukalaamaa? 💛 | Bonus {amount}! Konchem mee goals kosam pettukundama? 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Extra income: {amount}. Decide where it goes: a goal, savings, or spending. | Extra income: {amount}. Goal, savings, illa selavu, neenga mudivu pannunga. | Extra income: {amount}. Goal, savings, leka kharchu, meere decide cheyyandi. |
| 2 | {amount} received. Giving it a purpose now keeps the month steady. | {amount} vandhuchu. Ippove plan pannina maasam steady-aa irukkum. | {amount} vachindi. Ippude plan chesthe nela steady ga untundi. |
| 3 | {amount} extra. A good moment to top up a goal 🌿 | {amount} extra. Oru goal-a top up panna nalla time 🌿 | {amount} extra. Oka goal ni top up cheyyadaniki manchi time 🌿 |

## spendOk

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Noted: {amount} on {merchant}. Still {left} left today, we're cruising 😌 | Noted: {merchant} la {amount}. Innaikku innum {left} irukku, jolly-aa poyittu irukkom 😌 | Noted: {merchant} ki {amount}. Ivvala inka {left} undi, smooth ga veltunnam 😌 |
| 2 | Easy day! I'm feeling full and comfy 😌 {left} left for today. | Easy day! Naan full-aa comfy-aa irukken 😌 Innaikku {left} meedhi. | Easy day! Nenu full ga comfy ga unna 😌 Ivvala ki {left} migilindi. |
| 3 | {amount} for {merchant}? Fair. {left} still in the tank 😎 | {merchant} la {amount}-aa? Okay dhaan. Tank la innum {left} irukku 😎 | {merchant} ki {amount} aa? Fair eh. Tank lo inka {left} undi 😎 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Got it, {amount} on {merchant}. You still have {left} for today 💛 | Seri, {merchant} la {amount}. Innaikku ungalukku innum {left} irukku 💛 | Sare, {merchant} ki {amount}. Ivvala meeku inka {left} undi 💛 |
| 2 | {amount} for {merchant}, all good! {left} left to enjoy today 🥰 | {merchant} la {amount}, ellaam okay! Innaikku enjoy panna {left} irukku 🥰 | {merchant} ki {amount}, antha okay! Ivvala enjoy cheyyadaniki {left} undi 🥰 |
| 3 | Nice and steady. {left} left for today 💛 | Nalla steady-aa poguthu. Innaikku {left} meedhi 💛 | Baaga steady ga undi. Ivvala ki {left} migilindi 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Recorded {amount} on {merchant}. {left} remains for today. | {merchant} la {amount} record panniten. Innaikku {left} meedhi irukku. | {merchant} ki {amount} record chesanu. Ivvala ki {left} migilindi. |
| 2 | {amount} spent on {merchant}. {left} left for the rest of the day. | {merchant} la {amount} selavu. Innaikku meedhi neraththukku {left}. | {merchant} ki {amount} kharchu. Migilina roju ki {left}. |
| 3 | Noted. {left} left today. Steady as you go 🌿 | Noted. Innaikku {left} irukku. Nidhaanamaa ponga 🌿 | Noted. Ivvala {left} undi. Nidhananga veldam 🌿 |

## spendAllUsed

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {amount} on {merchant} and that's today's allowance, spot on! Wallet's resting now 😅 | {merchant} la {amount}, innaikku allowance correct-aa mudinjiduchu! Wallet ippo rest edukkudhu 😅 | {merchant} ki {amount}, ivvali allowance correct ga ayipoyindi! Wallet ippudu rest teeskuntundi 😅 |
| 2 | Bullseye! Today's allowance is all used up. Tomorrow's a fresh start 🎯 | Bullseye! Innaikku allowance full-aa use aayiduchu. Naalaikku fresh start 🎯 | Bullseye! Ivvali allowance motham use ayipoyindi. Repu fresh start 🎯 |
| 3 | And... that's exactly today's budget. Shall we call it a day? 😅 | Aaa... innaikku budget correct-aa mudinjiduchu. Innaikku podhum-nu vechukalaamaa? 😅 | Inka... ivvali budget exact ga ayipoyindi. Ivvalaki chaalu anukundama? 😅 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | That {amount} used up today's allowance. You did fine, tomorrow refills 💛 | Indha {amount} oda innaikku allowance mudinjiduchu. Neenga nalla dhaan panneenga, naalaikku thirumba nirambidum 💛 | Ee {amount} tho ivvali allowance ayipoyindi. Meeru baagane chesaru, repu malli nindutundi 💛 |
| 2 | Today's allowance is all used now. Let's rest the wallet till tomorrow 🥰 | Innaikku allowance full-aa use aayiduchu. Naalai varaikkum wallet-ku rest kudukkalaam 🥰 | Ivvali allowance motham use ayipoyindi. Repati varaku wallet ki rest iddam 🥰 |
| 3 | All of today's money is spent, right on the line. Gentle evening ahead? 💛 | Innaikku kaasu correct-aa line la mudinjiduchu. Saayangaalam relax-aa irukkalaamaa? 💛 | Ivvali dabbulu correct ga line daggara ayipoyayi. Saayantram relax ga undama? 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {amount} on {merchant}. Today's allowance is now fully used. | {merchant} la {amount}. Innaikku allowance full-aa use aayiduchu. | {merchant} ki {amount}. Ivvali allowance poorthiga use ayindi. |
| 2 | You've reached today's allowance exactly. Tomorrow starts fresh. | Innaikku allowance-a correct-aa reach panniteenga. Naalaikku pudhu start. | Ivvali allowance ni exact ga reach ayyaru. Repu kotha start. |
| 3 | Today's budget is complete. Anything else can wait for tomorrow 🌿 | Innaikku budget complete. Vera edhuvaa irundhaalum naalaikku paathukalaam 🌿 | Ivvali budget complete. Inkemaina repu chuddam 🌿 |

## spendOver

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Ouch! {merchant} hurt a little 🥲 Let's go easy tomorrow? | Ouch! {merchant} konjam valichiduchu 🥲 Naalaikku konjam light-aa povomaa? | Ouch! {merchant} konchem noppi pettindi 🥲 Repu konchem light ga veldama? |
| 2 | Whoa, {amount}! I'm a bit dizzy, {over} past today's line 😵 No stress, tomorrow we tighten up. | Whoa, {amount}! Enakku konjam thala suthudhu, innaikku {over} line thaandiyaachu 😵 Tension venaam, naalaikku tight pannikalaam. | Whoa, {amount}! Naaku konchem thala tirugutondi, ivvala {over} line daatindi 😵 Tension vaddu, repu tight cheddam. |
| 3 | We went {over} over today. Happens! The next few days will absorb it, you just chill tonight 🙃 | Innaikku {over} jaasthi aayiduchu. Nadakkum dhaan! Adutha sila naal adjust pannidum, neenga innaikku chill pannunga 🙃 | Ivvala {over} ekkuva ayindi. Jarugutundi! Next konni rojulu adjust chestayi, meeru ivvala chill avvandi 🙃 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | That's {over} over today, and that's okay 💛 The coming days will adjust for you. | Innaikku {over} jaasthi, paravaa illa 💛 Varra naatkal ungalukkaaga adjust aagum. | Ivvala {over} ekkuva, parledu 💛 Raboye rojulu meekosam adjust avtayi. |
| 2 | {amount} on {merchant}. A little over today, no worries. Tomorrow is a fresh page 🥰 | {merchant} la {amount}. Innaikku konjam jaasthi, kavalai venaam. Naalaikku pudhu page 🥰 | {merchant} ki {amount}. Ivvala konchem ekkuva, worry vaddu. Repu kotha page 🥰 |
| 3 | We're {over} over, it happens to everyone. A light day tomorrow and we're back 💛 | {over} jaasthi aayiduchu, ellarukkum nadakkuradhu dhaan. Naalaikku oru light day, thirumba track la irupom 💛 | {over} ekkuva ayindi, andarikee jarugutundi. Repu oka light day, malli track lo untam 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {over} over today's allowance. The rest of the cycle adjusts slightly. | Innaikku allowance-a vida {over} jaasthi. Meedhi cycle konjam adjust aagum. | Ivvali allowance kante {over} ekkuva. Migilina cycle konchem adjust avtundi. |
| 2 | {amount} on {merchant} took today {over} past the allowance. Tomorrow's will be a bit smaller. | {merchant} la {amount} naala innaikku {over} allowance-a thaandiduchu. Naalaikku allowance konjam kammi-aa irukkum. | {merchant} ki {amount} valla ivvala allowance {over} daatindi. Repati allowance konchem takkuva untundi. |
| 3 | Over by {over} today. One lighter day brings things back in balance 🌿 | Innaikku {over} jaasthi. Oru light-aana naal ellathaiyum balance pannidum 🌿 | Ivvala {over} ekkuva. Oka light day anni balance chestundi 🌿 |

## morning

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Rise and shine! You can spend {allowance} today. Make it count 😎 | Ezhundhirunga! Innaikku {allowance} selavu pannalaam. Smart-aa use pannunga 😎 | Levandi levandi! Ivvala {allowance} kharchu cheyyochu. Smart ga vaadandi 😎 |
| 2 | Good morning! Today's spending money: {allowance}. Let's keep me chubby 😌 | Good morning! Innaikku selavu kaasu: {allowance}. Enna kozhu kozhu-nu vechukonga 😌 | Good morning! Ivvali kharchu dabbulu: {allowance}. Nannu chubby ga unchandi 😌 |
| 3 | {allowance} for today, boss. Coffee's on me (well, on you) ☕ | Innaikku {allowance}, boss. Filter coffee en treat (adhaavadhu, unga treat) ☕ | Ivvala ki {allowance}, boss. Chai naa treat (ante, mee treat eh) ☕ |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Good morning! You have {allowance} to spend today 💛 | Good morning! Innaikku neenga {allowance} selavu pannalaam 💛 | Good morning! Ivvala meeru {allowance} kharchu cheyyochu 💛 |
| 2 | Morning, sunshine! {allowance} for today, enjoy it 🌞 | Morning, sunshine! Innaikku {allowance}, enjoy pannunga 🌞 | Morning, sunshine! Ivvala ki {allowance}, enjoy cheyyandi 🌞 |
| 3 | A new day and {allowance} to enjoy. You've got this 🥰 | Pudhu naal, enjoy panna {allowance}. Ungalaala mudiyum 🥰 | Kotha roju, enjoy cheyyadaniki {allowance}. Meeru cheyagalaru 🥰 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Good morning. Today's allowance is {allowance}. | Good morning. Innaikku allowance {allowance}. | Good morning. Ivvali allowance {allowance}. |
| 2 | You can spend {allowance} today and stay on track. | Innaikku {allowance} selavu pannaalum track la dhaan irupeenga. | Ivvala {allowance} kharchu chesina track lone untaru. |
| 3 | {allowance} for today. One day at a time 🌿 | Innaikku {allowance}. Oru naal, oru adi 🌿 | Ivvala ki {allowance}. Oka roju, oka adugu 🌿 |

## morningZero

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Morning! Today's a no-spend day, let's see how creative we get 😏 | Good morning! Innaikku no-spend day, evlo creative-aa irukkom-nu paapom 😏 | Good morning! Ivvala no-spend day, manam entha creative o chuddam 😏 |
| 2 | Zero allowance today, so we play it cool. Home chai tastes better anyway ☕ | Innaikku allowance zero, so cool-aa irupom. Veetu coffee dhaan best ☕ | Ivvala allowance zero, so cool ga undam. Intlo chai ne best ☕ |
| 3 | Plot twist: today's a free-fun-only day. I believe in us 😎 | Plot twist: innaikku free fun mattum dhaan. Namma mela enakku nambikkai irukku 😎 | Plot twist: ivvala free fun maatrame. Mana meeda naaku nammakam undi 😎 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Good morning! Today is a cosy no-spend day 💛 Tomorrow gets easier. | Good morning! Innaikku oru cosy no-spend day 💛 Naalaikku easy-aa irukkum. | Good morning! Ivvala oka cosy no-spend day 💛 Repu easy ga untundi. |
| 2 | No spending money today, and that's okay. We'll find free joys 🥰 | Innaikku selavu kaasu illa, paravaa illa. Free-aa kidaikkura santhoshangala thedalaam 🥰 | Ivvala kharchu dabbulu levu, parledu. Free ga dorike santoshalu vedukudam 🥰 |
| 3 | Today we rest the wallet. I'm right here with you 💛 | Innaikku wallet-ku rest. Naan unga kooda dhaan irukken 💛 | Ivvala wallet ki rest. Nenu mee pakkane unnanu 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Good morning. Today's allowance is zero; essentials only. | Good morning. Innaikku allowance zero; avasiyamaanadhu mattum. | Good morning. Ivvali allowance zero; avasaramainavi maatrame. |
| 2 | A no-spend day today. The plan recovers from here. | Innaikku no-spend day. Plan inga irundhu thirumba track-ku varum. | Ivvala no-spend day. Plan ikkadi nundi malli track ki vastundi. |
| 3 | Nothing to spend today. A quiet day keeps the cycle healthy 🌿 | Innaikku selavu edhuvum illa. Amaidhiyaana naal, healthy cycle 🌿 | Ivvala kharchu emi ledu. Prashantamaina roju, healthy cycle 🌿 |

## nightZero

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Zero spent today?! Look at you, legend 🏆 | Innaikku zero selavaa?! Neenga legend dhaan 🏆 | Ivvala zero kharchu aa?! Meeru legend 🏆 |
| 2 | Not a single rupee out today. I'm practically glowing ✨ | Innaikku oru rupaa kooda pogala. En glow-a paarunga ✨ | Ivvala okka rupaayi kuda bayataki vellaledu. Naa glow chudandi ✨ |
| 3 | No-spend day unlocked! I'm feeling extra plump tonight 😌 | No-spend day unlocked! Innaikku raathiri naan extra full 😌 | No-spend day unlocked! Ee raatri nenu extra full 😌 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | You didn't spend anything today. I'm so proud of you 💛 | Innaikku neenga edhuvum selavu pannala. Ungala nenachu romba perumaiyaa irukku 💛 | Ivvala meeru emi kharchu cheyyaledu. Mimmalni chusi chala garvanga undi 💛 |
| 2 | A whole day with zero spending, how wonderful! Sleep well 🌙 | Muzhu naal zero selavu, evlo azhagu! Nalla thoongunga 🌙 | Roju motham zero kharchu, entha baagundi! Haayiga padukondi 🌙 |
| 3 | Nothing spent today. That's a lovely little win 🥰 | Innaikku edhuvum selavu illa. Oru chinna cute win 🥰 | Ivvala emi kharchu kaaledu. Chinna cute win 🥰 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Zero spent today. That allowance now strengthens the rest of the cycle. | Innaikku zero selavu. Indha allowance meedhi cycle-a strong aakkum. | Ivvala zero kharchu. Ee allowance migilina cycle ni strong chestundi. |
| 2 | A no-spend day. Well done. | No-spend day. Nalla panneenga. | No-spend day. Baaga chesaru. |
| 3 | Nothing spent today. Rest easy 🌙 | Innaikku selavu illa. Nimmadhiyaa thoongunga 🌙 | Ivvala kharchu ledu. Haayiga rest teesukondi 🌙 |

## nightUnder

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Day done: {spent} spent, {saved} saved. I'm full and comfy 😌 | Naal mudinjudhu: {spent} selavu, {saved} save. Naan full-aa comfy-aa irukken 😌 | Roju ayipoyindi: {spent} kharchu, {saved} save. Nenu full ga comfy ga unna 😌 |
| 2 | Wrapped up under budget with {saved} to spare. Smooth 😎 | Budget-ukulla mudichaachu, {saved} meedhi. Smooth 😎 | Budget lopale mugincham, {saved} migilindi. Smooth 😎 |
| 3 | {spent} today and {saved} left over. Who's the boss? You are 💪 | Innaikku {spent}, {saved} meedhi. Boss yaaru? Neenga dhaan 💪 | Ivvala {spent}, {saved} migilindi. Boss evaru? Meere 💪 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Today you spent {spent} and saved {saved}. Lovely work 💛 | Innaikku {spent} selavu, {saved} save panneenga. Romba nalla velai 💛 | Ivvala {spent} kharchu, {saved} save chesaru. Chala manchi pani 💛 |
| 2 | Under budget today, with {saved} to spare. Sleep well 🌙 | Innaikku budget-ukulla, {saved} meedhi. Nalla thoongunga 🌙 | Ivvala budget lopale, {saved} migilindi. Haayiga padukondi 🌙 |
| 3 | {saved} left from today. Little wins add up 🥰 | Innaikku {saved} meedhi. Chinna chinna win ellaam serndhu periyadhaagum 🥰 | Ivvala {saved} migilindi. Chinna chinna wins kalisi pedda win avtayi 🥰 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Today: {spent} spent, {saved} under the allowance. | Innaikku: {spent} selavu, allowance-a vida {saved} kammi. | Ivvala: {spent} kharchu, allowance kante {saved} takkuva. |
| 2 | You finished {saved} under budget. That rolls into the coming days. | Budget-a vida {saved} kammi-aa mudichiteenga. Adhu varra naatkalukku serum. | Budget kante {saved} takkuva tho mugincharu. Adi raboye rojulaki kalustundi. |
| 3 | A balanced day. {saved} carried forward 🌿 | Balanced-aana naal. {saved} munnaadi poguthu 🌿 | Balanced roju. {saved} mundu ki veltundi 🌿 |

## nightNear

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Close one! {spent} spent, just {saved} to spare. Still counts 😅 | Close call! {spent} selavu, {saved} dhaan meedhi. Aanaalum win dhaan 😅 | Close call! {spent} kharchu, {saved} maatrame migilindi. Ainaa win eh 😅 |
| 2 | Phew, under budget by {saved}. Squeaky, but a win 😅 | Appaada, {saved} budget-ukulla. Konjam tight, aanaa win 😅 | Hammayya, {saved} tho budget lopale. Konchem tight, kaani win 😅 |
| 3 | Landed it with {saved} left. Living on the edge, I see 😏 | {saved} meedhi vechu land panniteenga. Edge la dhaan vaazhreenga pola 😏 | {saved} migilchi land chesaru. Edge meedane untunnaru laa undi 😏 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | You spent {spent} today and stayed under, with {saved} to spare 💛 | Innaikku {spent} selavu, aanaa budget-ukulla irundheenga, {saved} meedhi 💛 | Ivvala {spent} kharchu, kaani budget lopale unnaru, {saved} migilindi 💛 |
| 2 | Just under budget today. Well balanced 🥰 | Innaikku budget-ukku konjam keezha. Nalla balance 🥰 | Ivvala budget ki konchem lopala. Manchi balance 🥰 |
| 3 | Close to the line, but you made it. {saved} left 💛 | Line pakkathula, aanaa panniteenga. {saved} meedhi 💛 | Line daggara, kaani chesesaru. {saved} migilindi 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Today: {spent} spent, {saved} under the allowance. Close, and fine. | Innaikku: {spent} selavu, allowance-a vida {saved} kammi. Close, aanaa okay. | Ivvala: {spent} kharchu, allowance kante {saved} takkuva. Close, kaani okay. |
| 2 | Most of today's allowance was used; {saved} remains. | Innaikku allowance perumbaalum use aachu; {saved} meedhi. | Ivvali allowance chaala varaku use ayindi; {saved} migilindi. |
| 3 | Near the limit, still within it. Tomorrow resets 🌿 | Limit pakkathula, aanaa ulla dhaan. Naalaikku reset 🌿 | Limit daggara, ainaa lopale. Repu reset 🌿 |

## nightOver

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Today ran {over} over. I'm a little dizzy 😵 Tomorrow we take it easy, deal? | Innaikku {over} jaasthi aayiduchu. Enakku konjam thala suthudhu 😵 Naalaikku easy-aa povom, deal? | Ivvala {over} ekkuva ayindi. Naaku konchem thala tirugutondi 😵 Repu easy ga veldam, deal? |
| 2 | {spent} today, {over} past the line. No biggie, it gets spread out. Light day tomorrow? 🙃 | Innaikku {spent}, line-a {over} thaandiyaachu. Periya vishayam illa, adhu spread aayidum. Naalaikku light day? 🙃 | Ivvala {spent}, line kante {over} ekkuva. Pedda vishayam kaadu, adi spread avtundi. Repu light day? 🙃 |
| 3 | Bit of a splurge day, {over} over. Shake it off, fresh start tomorrow 💪 | Konjam splurge day, {over} jaasthi. Thatti vittutu, naalaikku fresh start 💪 | Konchem splurge day, {over} ekkuva. Dulupukondi, repu fresh start 💪 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Today went {over} over, and that's okay 💛 The next days will balance it. | Innaikku {over} jaasthi, adhu paravaa illa 💛 Adutha naatkal balance pannidum. | Ivvala {over} ekkuva, adi parledu 💛 Next rojulu balance chestayi. |
| 2 | You spent {spent} today. A little extra, nothing to worry about. Rest well 🌙 | Innaikku {spent} selavu. Konjam extra, kavalai pada vendaam. Nalla rest edunga 🌙 | Ivvala {spent} kharchu. Konchem extra, worry avvakandi. Baaga rest teesukondi 🌙 |
| 3 | {over} over today. Tomorrow is a gentle reset 🥰 | Innaikku {over} jaasthi. Naalaikku oru soft reset 🥰 | Ivvala {over} ekkuva. Repu oka soft reset 🥰 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Today: {spent} spent, {over} over. The coming days adjust a little. | Innaikku: {spent} selavu, {over} jaasthi. Varra naatkal konjam adjust aagum. | Ivvala: {spent} kharchu, {over} ekkuva. Raboye rojulu konchem adjust avtayi. |
| 2 | {over} above today's allowance. It's spread across the rest of the cycle. | Innaikku allowance-a vida {over} jaasthi. Adhu meedhi cycle la pirinju pogum. | Ivvali allowance kante {over} ekkuva. Adi migilina cycle lo panchabadutundi. |
| 3 | Over by {over}. One lighter day restores balance 🌿 | {over} jaasthi. Oru light naal balance-a thirumba kondu varum 🌿 | {over} ekkuva. Oka light roju balance ni malli testundi 🌿 |

## goalReached

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal}: DONE! Look at us go 🎉 | {goal}: MUDINJUDHU! Namma level-a paarunga 🎉 | {goal}: AYIPOYINDI! Mana range chudandi 🎉 |
| 2 | We did it! {goal} is fully funded. I'm doing a happy dance 💃 | Senjittom! {goal} full-aa fund aayiduchu. Naan happy dance aadaren 💃 | Chesesam! {goal} full ga fund ayipoyindi. Nenu happy dance chestunna 💃 |
| 3 | Goal smashed: {goal}! Who's amazing? You're amazing 🎉 | Goal smash: {goal}! Yaaru semma? Neenga dhaan semma 🎉 | Goal smash: {goal}! Evaru keka? Meere keka 🎉 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | You reached {goal}! I'm so happy for you 💛 | Neenga {goal} reach panniteenga! Enakku romba santhosham 💛 | Meeru {goal} reach ayyaru! Naaku chala santoshanga undi 💛 |
| 2 | {goal} is complete. You made it happen 🥰 | {goal} complete. Neenga saadhichiteenga 🥰 | {goal} complete. Meeru saadhincharu 🥰 |
| 3 | Goal reached: {goal}. Every little step got you here 🎉 | Goal reached: {goal}. Ovvoru chinna adiyum ungala inga kondu vandhuchu 🎉 | Goal reached: {goal}. Prati chinna adugu mimmalni ikkadiki teesukochindi 🎉 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} is fully funded. | {goal} full-aa fund aayiduchu. | {goal} poorthiga fund ayindi. |
| 2 | Goal complete: {goal}. Patience paid off. | Goal complete: {goal}. Porumaikku palan kidaichiduchu. | Goal complete: {goal}. Opikaki phalitam dakkindi. |
| 3 | {goal} reached. Well planned, well done 🌿 | {goal} reach aayiduchu. Nalla plan, nalla velai 🌿 | {goal} reach ayindi. Manchi plan, manchi pani 🌿 |

## goalReachedSurprise

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Psst... your secret 🎁 goal is complete! My lips are zipped 🤐 | Psst... unga secret 🎁 goal mudinjiduchu! En vaai zip 🤐 | Psst... mee secret 🎁 goal ayipoyindi! Naa noru zip 🤐 |
| 2 | Secret mission accomplished 🎁 I won't say a word 😏 | Secret mission accomplished 🎁 Naan oru vaarthai kooda solla maatten 😏 | Secret mission accomplished 🎁 Nenu okka maata kuda cheppanu 😏 |
| 3 | Your 🎁 is fully funded! Open the app to peek 🎉 | Unga 🎁 full-aa fund aayiduchu! App-a open panni paarunga 🎉 | Mee 🎁 full ga fund ayindi! App open chesi chudandi 🎉 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Your secret 🎁 goal is complete! I kept it safe for you 💛 | Unga secret 🎁 goal complete! Ungalukkaaga safe-aa vechirundhen 💛 | Mee secret 🎁 goal complete! Meekosam safe ga daachaanu 💛 |
| 2 | 🎁 done! Your little secret is complete and safe 🥰 | 🎁 done! Unga chinna secret complete, safe-aa irukku 🥰 | 🎁 done! Mee chinna secret complete, safe ga undi 🥰 |
| 3 | Your hidden 🎁 goal is ready. Open the app to see 💛 | Unga olichu vecha 🎁 goal ready. App open panni paarunga 💛 | Mee daachina 🎁 goal ready. App open chesi chudandi 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Your 🎁 goal is fully funded. | Unga 🎁 goal full-aa fund aayiduchu. | Mee 🎁 goal poorthiga fund ayindi. |
| 2 | 🎁 complete. Details are inside the goal. | 🎁 complete. Details goal-ukku ulla irukku. | 🎁 complete. Details goal lopala unnayi. |
| 3 | Secret goal reached 🎁 Open it to see the details. | Secret goal reach aayiduchu 🎁 Details-ku adha open pannunga. | Secret goal reach ayindi 🎁 Details kosam daanni open cheyyandi. |

## goalProgress

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} is {percent}% there! Just {remaining} to go 🚀 | {goal} {percent}% aayiduchu! Innum {remaining} dhaan 🚀 | {goal} {percent}% ayipoyindi! Inka {remaining} maatrame 🚀 |
| 2 | {percent}% of {goal} done. {remaining} more and it's ours 😎 | {goal} la {percent}% done. Innum {remaining}, apram adhu nammadhu 😎 | {goal} lo {percent}% done. Inka {remaining}, tarvata adi manade 😎 |
| 3 | Look at {goal} grow: {percent}%! {remaining} left 💪 | {goal} valarradha paarunga: {percent}%! {remaining} meedhi 💪 | {goal} perugutondi chudandi: {percent}%! {remaining} migilindi 💪 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} is {percent}% funded. Only {remaining} more 💛 | {goal} {percent}% fund aayiduchu. Innum {remaining} mattum 💛 | {goal} {percent}% fund ayindi. Inka {remaining} maatrame 💛 |
| 2 | You're {percent}% of the way to {goal}. So proud 🥰 | {goal}-ku {percent}% dhooram vandhaachu. Romba perumai 🥰 | {goal} ki {percent}% daari ayipoyindi. Chala garvam 🥰 |
| 3 | {goal}: {percent}% done, {remaining} to go. Lovely progress 💛 | {goal}: {percent}% done, innum {remaining}. Azhagaana progress 💛 | {goal}: {percent}% done, inka {remaining}. Chakkani progress 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal}: {percent}% funded, {remaining} remaining. | {goal}: {percent}% fund, {remaining} meedhi. | {goal}: {percent}% fund, {remaining} migilindi. |
| 2 | {goal} has reached {percent}%. {remaining} to go. | {goal} {percent}% reach aayiduchu. Innum {remaining}. | {goal} {percent}% ki cherindi. Inka {remaining}. |
| 3 | Steady progress on {goal}: {percent}% 🌿 | {goal} la steady progress: {percent}% 🌿 | {goal} lo steady progress: {percent}% 🌿 |

## goalProgressSurprise

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Your secret 🎁 is {percent}% there! {remaining} to go 🤫 | Unga secret 🎁 {percent}% aayiduchu! Innum {remaining} 🤫 | Mee secret 🎁 {percent}% ayipoyindi! Inka {remaining} 🤫 |
| 2 | 🎁 update: {percent}% done. My lips are zipped 🤐 | 🎁 update: {percent}% done. En vaai zip 🤐 | 🎁 update: {percent}% done. Naa noru zip 🤐 |
| 3 | {percent}% of the 🎁 is funded. {remaining} more, shhh 😏 | 🎁 {percent}% fund aayiduchu. Innum {remaining}, shhh 😏 | 🎁 {percent}% fund ayindi. Inka {remaining}, shhh 😏 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Your secret 🎁 is {percent}% funded 💛 | Unga secret 🎁 {percent}% fund aayiduchu 💛 | Mee secret 🎁 {percent}% fund ayindi 💛 |
| 2 | 🎁 is growing: {percent}%, {remaining} to go 🥰 | 🎁 valarndhuttu irukku: {percent}%, innum {remaining} 🥰 | 🎁 perugutondi: {percent}%, inka {remaining} 🥰 |
| 3 | {percent}% there on your 🎁 goal. I'm keeping it safe 💛 | Unga 🎁 goal {percent}% vandhaachu. Naan safe-aa paathukaren 💛 | Mee 🎁 goal {percent}% ayindi. Nenu safe ga chuskuntunna 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | 🎁 goal: {percent}% funded, {remaining} remaining. | 🎁 goal: {percent}% fund, {remaining} meedhi. | 🎁 goal: {percent}% fund, {remaining} migilindi. |
| 2 | Your 🎁 has reached {percent}%. | Unga 🎁 {percent}% reach aayiduchu. | Mee 🎁 {percent}% ki cherindi. |
| 3 | Steady progress on your 🎁: {percent}%. | Unga 🎁 la steady progress: {percent}%. | Mee 🎁 lo steady progress: {percent}%. |

## zeroSpendDay

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | A no-spend day! I'm feeling so full I might burst 😌 | No-spend day! Naan vedikkira alavukku full 😌 | No-spend day! Nenu pelipoye antha full 😌 |
| 2 | Zero-spend day in the bag. Iconic 🏆 | Zero-spend day pocket la. Iconic 🏆 | Zero-spend day jebulo. Iconic 🏆 |
| 3 | Not a rupee spent. Teach me your ways 😎 | Oru rupaa kooda selavu illa. Enakkum konjam sollikudunga 😎 | Okka rupaayi kuda kharchu kaaledu. Naaku kuda nerpinchandi 😎 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | A whole no-spend day. You're amazing 💛 | Muzhu no-spend day. Neenga vera level 💛 | Roju motham no-spend. Meeru keka 💛 |
| 2 | Zero spending today. That's a beautiful win 🥰 | Innaikku zero selavu. Azhagaana win 🥰 | Ivvala zero kharchu. Andamaina win 🥰 |
| 3 | You kept every rupee today. I'm so proud 💛 | Innaikku ovvoru rupaayum kaapathiteenga. Romba perumai 💛 | Ivvala prati rupaayi kaapadaaru. Chala garvanga undi 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | A zero-spend day. The cycle gets a little stronger. | Zero-spend day. Cycle konjam strong aagudhu. | Zero-spend day. Cycle konchem strong avtundi. |
| 2 | No spending today. Quietly excellent. | Innaikku selavu illa. Amaidhiyaa, arumaiyaa. | Ivvala kharchu ledu. Nishabdanga, adbhutanga. |
| 3 | Zero-spend day complete 🌿 | Zero-spend day mudinjudhu 🌿 | Zero-spend day poorthi ayindi 🌿 |

## streakMilestone

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {days} days on a roll! Who even are you?! 🔥 | {days} naal non-stop! Neenga yaarunga?! 🔥 | {days} rojulu non-stop! Asalu meeru evaru?! 🔥 |
| 2 | {days}-day streak! I'm getting used to this luxury 😎 | {days} naal streak! Indha luxury enakku pazhagiduchu 😎 | {days} rojula streak! Ee luxury naaku alavaatu aipotondi 😎 |
| 3 | Streak alert: {days} days strong. Don't stop now 🔥 | Streak alert: {days} naal strong. Ippo nirutha vendaam 🔥 | Streak alert: {days} rojulu strong. Ippudu aapakandi 🔥 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {days} days in a row! You're doing so well 💛 | Thodarndhu {days} naal! Romba nalla panreenga 💛 | Varusaga {days} rojulu! Chala baaga chestunnaru 💛 |
| 2 | A {days}-day streak. I'm cheering for you 🥰 | {days} naal streak. Ungalukkaaga naan clap panren 🥰 | {days} rojula streak. Meekosam nenu chappatlu kodutunna 🥰 |
| 3 | {days} days strong. Every one of them counts 💛 | {days} naal strong. Ovvoru naalum mukkiyam 💛 | {days} rojulu strong. Prati roju mukhyame 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {days}-day streak. Consistency builds freedom. | {days} naal streak. Consistency dhaan sudhandhiram. | {days} rojula streak. Consistency ne swatantryam. |
| 2 | {days} days in a row. Well done. | Thodarndhu {days} naal. Nalla panneenga. | Varusaga {days} rojulu. Baaga chesaru. |
| 3 | Streak: {days} days 🌿 | Streak: {days} naal 🌿 | Streak: {days} rojulu 🌿 |

## leftover

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Month's done and {amount} is left over! Savings, a goal, or a little treat? 😏 | Maasam mudinjudhu, {amount} meedhi! Savings-aa, goal-aa, illa chinna treat-aa? 😏 | Nela ayipoyindi, {amount} migilindi! Savings aa, goal aa, leka chinna treat aa? 😏 |
| 2 | Leftover ceremony! {amount} survived the month 🎉 Where shall it go? | Leftover function! {amount} maasam full-aa survive pannidhu 🎉 Enga anuppalaam? | Leftover function! {amount} nela antha survive ayindi 🎉 Ekkadiki pampudam? |
| 3 | {amount} extra at the end of the cycle. Not bad at all 😎 Pick its new home. | Cycle mudivula {amount} extra. Semma 😎 Adhukku pudhu veedu choose pannunga. | Cycle chivarilo {amount} extra. Keka 😎 Daaniki kotha illu choose cheyyandi. |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | You finished the cycle with {amount} to spare 💛 Where would you like it to go? | {amount} meedhi vechu cycle-a mudichiteenga 💛 Idhu enga poganum? | {amount} migilchi cycle mugincharu 💛 Idi ekkadiki vellali? |
| 2 | {amount} left over! That's your care showing 🥰 | {amount} meedhi! Unga akkarai theriyudhu 🥰 | {amount} migilindi! Mee shraddha kanipistondi 🥰 |
| 3 | A little present from past you: {amount}. Save it or enjoy it? 💛 | Pazhaiya ungakitta irundhu oru chinna surprise: {amount}. Save pannalaamaa, enjoy pannalaamaa? 💛 | Paata meeru icchina chinna surprise: {amount}. Save cheddama, enjoy cheddama? 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Cycle complete with {amount} left. Choose: savings, a goal, or spend. | Cycle complete, {amount} meedhi. Choose pannunga: savings, goal, illa selavu. | Cycle complete, {amount} migilindi. Choose cheyyandi: savings, goal, leka kharchu. |
| 2 | {amount} remains from this cycle. Give it a purpose. | Indha cycle la {amount} meedhi. Adhukku oru purpose kudunga. | Ee cycle lo {amount} migilindi. Daaniki oka purpose ivvandi. |
| 3 | {amount} left over. A good foundation for next month 🌿 | {amount} meedhi. Adutha maasathukku nalla adithalam 🌿 | {amount} migilindi. Vachhe nelaki manchi punaadi 🌿 |

## inactive

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Hey stranger! {days} days without you. I've been counting 🥺 | Hey stranger! Neenga illaama {days} naal. Naan ennikittu dhaan irundhen 🥺 | Hey stranger! Meeru lekunda {days} rojulu. Nenu lekka pedutune unnanu 🥺 |
| 2 | {days} days?! I thought you forgot me 😢 Got any spends to log? | {days} naal-aa?! Ennai marandhuteengalo-nu nenachen 😢 Log panna selavu edhaavadhu irukkaa? | {days} rojulaa?! Nannu marchipoyaremo anukunna 😢 Log cheyyadaniki emaina kharchulu unnaya? |
| 3 | Knock knock! It's me, your purse. {days} days is too long 🥺 | Knock knock! Naan dhaan, unga purse. {days} naal romba jaasthi 🥺 | Knock knock! Nene, mee purse. {days} rojulu chala ekkuva 🥺 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | I missed you! It's been {days} days 💛 Shall we catch up? | Unga nyabagam vandhuchu! {days} naal aachu 💛 Catch up pannalaamaa? | Mimmalni miss ayyanu! {days} rojulu ayindi 💛 Catch up cheddama? |
| 2 | {days} days apart. Welcome back whenever you're ready 🥰 | {days} naal pirinji irundhom. Eppo ready-o, appo vaanga 🥰 | {days} rojulu dooranga unnam. Eppudu ready aite appudu randi 🥰 |
| 3 | Hi! Just checking in after {days} days 💛 | Hi! {days} naal kazhichu summa eppadi irukeenga-nu kekkaren 💛 | Hi! {days} rojula tarvata ela unnaro adugutunna 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | It's been {days} days. A quick check-in keeps the numbers right. | {days} naal aachu. Oru quick check-in numbers-a correct-aa vechikkum. | {days} rojulu ayindi. Oka quick check-in numbers ni correct ga unchutundi. |
| 2 | {days} days since we last spoke. Anything to add? | Kadaisiyaa pesi {days} naal aachu. Edhaavadhu add pannanumaa? | Chivariga maatladi {days} rojulu ayindi. Emaina add cheyyala? |
| 3 | Welcome back when you can. {days} days to catch up, a minute is enough 🌿 | Mudiyumbodhu vaanga. {days} naal catch-up, oru nimisham podhum 🌿 | Veelainappudu randi. {days} rojula catch-up, oka nimisham chaalu 🌿 |

## lowCash

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Psst, only {cash} cash left in the wallet. ATM run soon? 🏧 | Psst, wallet la {cash} cash dhaan irukku. ATM pogalaamaa? 🏧 | Psst, wallet lo {cash} cash maatrame undi. ATM ki veldama? 🏧 |
| 2 | Cash check: {cash}. Running on fumes, boss 😅 | Cash check: {cash}. Reserve la dhaan oduthu, boss 😅 | Cash check: {cash}. Reserve meeda nadustondi, boss 😅 |
| 3 | Your cash pocket is down to {cash}. Maybe grab some before the chaiwala? ☕ | Unga cash pocket {cash}-ku vandhuduchu. Tea kadai-ku munnaadi konjam edukkalaamaa? ☕ | Mee cash pocket {cash} ki vachindi. Chai bandi mundu konchem teesukundama? ☕ |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Just a heads-up: {cash} cash left 💛 You might want to withdraw a little. | Summa solren: {cash} cash dhaan meedhi 💛 Konjam edukkalaam. | Oorike chepthunna: {cash} cash maatrame undi 💛 Konchem draw cheskondi. |
| 2 | Your cash is down to {cash}. Plan a quick ATM stop? 🥰 | Cash {cash}-ku kurainjiduchu. Oru chinna ATM stop plan pannalaamaa? 🥰 | Cash {cash} ki taggindi. Oka chinna ATM stop plan cheddama? 🥰 |
| 3 | Only {cash} in cash now. Just a nudge so you're never stuck 💛 | Ippo {cash} cash dhaan. Neenga engaiyum stuck aaga koodaadhu-nu dhaan solren 💛 | Ippudu {cash} cash maatrame. Meeru ekkada stuck avvakudadani chepthunna 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Cash balance: {cash}. Consider withdrawing if you need cash soon. | Cash balance: {cash}. Seekiram cash venumnaa edunga. | Cash balance: {cash}. Twaraga cash kaavali ante teeskondi. |
| 2 | {cash} cash remaining. | {cash} cash meedhi. | {cash} cash migilindi. |
| 3 | Low on cash: {cash}. Digital payments still work fine 🌿 | Cash kammi: {cash}. Digital payment nalla dhaan velai seyyum 🌿 | Cash takkuva: {cash}. Digital payments baagane pani chestayi 🌿 |

## fixedCostExceeded

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {cost} came in {excess} higher than usual 😬 Trimmed it from your free money, all sorted. | {cost} vazhakkatha vida {excess} jaasthi vandhuchu 😬 Free money la irundhu adjust panniten, ellaam set. | {cost} maamool kante {excess} ekkuva vachindi 😬 Free money nundi adjust chesanu, antha set. |
| 2 | Plot twist: {cost} asked for {excess} extra. Handled it, the daily number adjusts 😏 | Plot twist: {cost} {excess} extra kettuchu. Handle panniten, daily number adjust aagum 😏 | Plot twist: {cost} {excess} extra adigindi. Handle chesanu, daily number adjust avtundi 😏 |
| 3 | {cost} went {excess} over the max. No stress, the plan already absorbed it 😎 | {cost} max-a vida {excess} thaandiduchu. Tension venaam, plan already paathukichu 😎 | {cost} max kante {excess} daatindi. Tension vaddu, plan already chuskundi 😎 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {cost} was {excess} more this time 💛 It is covered; your daily amount just shifts a little. | Indha thadavai {cost} {excess} jaasthi 💛 Cover aayiduchu; unga daily amount konjam maarum. | Ee saari {cost} {excess} ekkuva 💛 Cover ayindi; mee daily amount konchem maarutundi. |
| 2 | Heads-up: {cost} needed {excess} extra. All taken care of 🥰 | Oru info: {cost}-ku {excess} extra thevai pattuchu. Ellaam paathukiten 🥰 | Oka info: {cost} ki {excess} extra kaavalsi vachindi. Antha chuskunna 🥰 |
| 3 | {cost} came in {excess} above the usual. These things happen, and you are still on track 💛 | {cost} vazhakkatha vida {excess} mela vandhuchu. Ippadi nadakkum, neenga innum track la dhaan irukeenga 💛 | {cost} maamool kante {excess} ekkuva vachindi. Ilaa jarugutundi, meeru inka track lone unnaru 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {cost} was {excess} above its maximum. The excess came from free money. | {cost} adhoda max-a vida {excess} jaasthi. Andha extra free money la irundhu pochu. | {cost} daani max kante {excess} ekkuva. Aa extra free money nundi vellindi. |
| 2 | {cost}: {excess} over the usual. Daily allowance updated. | {cost}: vazhakkatha vida {excess} jaasthi. Daily allowance update aayiduchu. | {cost}: maamool kante {excess} ekkuva. Daily allowance update ayindi. |
| 3 | {cost} exceeded its max by {excess}. You may want to raise its max 🌿 | {cost} max-a {excess} thaandiduchu. Venumnaa adhoda max-a koottikonga 🌿 | {cost} max ni {excess} daatindi. Kaavalante daani max penchukondi 🌿 |

## goalSurplus

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} done and {amount} left over! Savings, another goal, or a treat? 😏 | {goal} mudinjudhu, {amount} meedhi! Savings-aa, innoru goal-aa, illa treat-aa? 😏 | {goal} ayipoyindi, {amount} migilindi! Savings aa, inko goal aa, leka treat aa? 😏 |
| 2 | Look who came in under budget: {goal} saved {amount} 🎉 Where to now? | Budget-ukulla mudinja {goal}, {amount} save aachu 🎉 Ippo enga anuppalaam? | Budget lopale ayina {goal}, {amount} save ayindi 🎉 Ippudu ekkadiki pampudam? |
| 3 | {amount} back from {goal}. Pick its next job 😎 | {goal} la irundhu {amount} thirumba vandhuchu. Adhoda adutha velai-a choose pannunga 😎 | {goal} nundi {amount} tirigi vachindi. Daani next pani choose cheyyandi 😎 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} is wrapped up with {amount} to spare 💛 Where would you like it to go? | {goal} mudinjudhu, {amount} meedhi 💛 Idhu enga poganum? | {goal} poorthi ayindi, {amount} migilindi 💛 Idi ekkadiki vellali? |
| 2 | You kept {goal} under budget: {amount} is free again 🥰 | {goal}-a budget-ukulla vechiteenga: {amount} thirumba free 🥰 | {goal} ni budget lopale unchaaru: {amount} malli free 🥰 |
| 3 | {amount} came back from {goal}. Save it or enjoy it, your call 💛 | {goal} la irundhu {amount} thirumba vandhuchu. Save-aa enjoy-aa, unga istam 💛 | {goal} nundi {amount} tirigi vachindi. Save aa enjoy aa, mee ishtam 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal}: {amount} unused. Choose: savings, a goal, or spend. | {goal}: {amount} use aagala. Choose pannunga: savings, goal, illa selavu. | {goal}: {amount} use kaaledu. Choose cheyyandi: savings, goal, leka kharchu. |
| 2 | {amount} from {goal} is free money again. Give it a purpose. | {goal} oda {amount} thirumba free money. Adhukku oru purpose kudunga. | {goal} lo {amount} malli free money. Daaniki oka purpose ivvandi. |
| 3 | {goal} finished under target by {amount} 🌿 | {goal} target-a vida {amount} kammi-aa mudinjudhu 🌿 | {goal} target kante {amount} takkuva lo poorthi ayindi 🌿 |

## reserveUp

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} now needs {to} a cycle instead of {from}. Still doable, just a bit tighter 😏 | {goal}-ku ippo cycle-ku {from} illa, {to} venum. Mudiyum, konjam tight-aa irukkum 😏 | {goal} ki ippudu cycle ki {from} kaadu, {to} kaavali. Avtundi, konchem tight ga untundi 😏 |
| 2 | Quick update: {goal} went from {from} to {to} per cycle. We catch up together 💪 | Quick update: {goal} cycle-ku {from} la irundhu {to} aayiduchu. Serndhu catch up pannalaam 💪 | Quick update: {goal} cycle ki {from} nundi {to} ayindi. Kalisi catch up cheddam 💪 |
| 3 | {goal} asks for {to} each cycle now (was {from}). Small stretch, big payoff 😎 | {goal} ippo ovvoru cycle-um {to} kekkudhu ({from} irundhuchu). Chinna stretch, periya payan 😎 | {goal} ippudu prati cycle {to} adugutondi ({from} undedi). Chinna stretch, pedda laabham 😎 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} now sets aside {to} each cycle instead of {from} 💛 So it still arrives on time. | {goal} ippo ovvoru cycle-um {from}-ku badhila {to} othukkum 💛 Appo dhaan time-ku varum. | {goal} ippudu prati cycle {from} ki badulu {to} pakkana pedutundi 💛 Appude time ki vastundi. |
| 2 | A small change: {goal} goes from {from} to {to} per cycle. You have got this 🥰 | Chinna maatram: {goal} cycle-ku {from} la irundhu {to}. Ungalaala mudiyum 🥰 | Chinna maarpu: {goal} cycle ki {from} nundi {to}. Meeru cheyagalaru 🥰 |
| 3 | To keep {goal} on its date, it now takes {to} a cycle (was {from}) 💛 | {goal} date-la varanum-naa, ippo cycle-ku {to} ({from} irundhuchu) 💛 | {goal} date ki raavalante, ippudu cycle ki {to} ({from} undedi) 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} reserve: {from} → {to} per cycle, to stay on its date. | {goal} reserve: {from} → {to} per cycle, date-la irukka. | {goal} reserve: {from} → {to} per cycle, date ki undadaniki. |
| 2 | {goal} now reserves {to} each cycle (was {from}). | {goal} ippo ovvoru cycle-um {to} reserve pannudhu ({from} irundhuchu). | {goal} ippudu prati cycle {to} reserve chestundi ({from} undedi). |
| 3 | {goal} per-cycle amount rose from {from} to {to} 🌿 | {goal} per-cycle amount {from} la irundhu {to}-ku yeriduchu 🌿 | {goal} per-cycle amount {from} nundi {to} ki perigindi 🌿 |

## reserveDown

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | Good news: {goal} only needs {to} a cycle now, down from {from} 😎 | Good news: {goal}-ku ippo cycle-ku {to} podhum, {from} illa 😎 | Good news: {goal} ki ippudu cycle ki {to} chaalu, {from} kaadu 😎 |
| 2 | {goal} got lighter: {from} → {to} per cycle. More breathing room 🎉 | {goal} light aayiduchu: {from} → {to} per cycle. Konjam free-aa moochu vidalaam 🎉 | {goal} light ayindi: {from} → {to} per cycle. Konchem free ga oopiri teesukovachu 🎉 |
| 3 | You are ahead! {goal} drops to {to} a cycle (was {from}) 😏 | Neenga munnaadi irukeenga! {goal} cycle-ku {to}-ku kurainjiduchu ({from} irundhuchu) 😏 | Meeru mundunnaru! {goal} cycle ki {to} ki taggindi ({from} undedi) 😏 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} now needs just {to} each cycle instead of {from} 💛 | {goal}-ku ippo ovvoru cycle-um {from} illa, {to} mattum podhum 💛 | {goal} ki ippudu prati cycle {from} kaadu, {to} chaalu 💛 |
| 2 | Lovely: {goal} went down from {from} to {to} per cycle 🥰 | Super: {goal} cycle-ku {from} la irundhu {to}-ku kurainjiduchu 🥰 | Super: {goal} cycle ki {from} nundi {to} ki taggindi 🥰 |
| 3 | Your progress paid off. {goal} takes {to} a cycle now (was {from}) 💛 | Unga progress-ku palan kidaichiduchu. {goal} ippo cycle-ku {to} ({from} irundhuchu) 💛 | Mee progress ki phalitam dakkindi. {goal} ippudu cycle ki {to} ({from} undedi) 💛 |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} reserve: {from} → {to} per cycle. | {goal} reserve: {from} → {to}, ovvoru cycle-um. | {goal} reserve: {from} → {to}, prati cycle. |
| 2 | {goal} now reserves {to} each cycle (was {from}). | {goal} ippo ovvoru cycle-um {to} reserve pannudhu ({from} irundhuchu). | {goal} ippudu prati cycle {to} reserve chestundi ({from} undedi). |
| 3 | {goal} per-cycle amount fell from {from} to {to} 🌿 | {goal} per-cycle amount {from} la irundhu {to}-ku kurainjudhu 🌿 | {goal} per-cycle amount {from} nundi {to} ki taggindi 🌿 |

## goalUnrealistic

### Sassy

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} needs {needed} a cycle and we are {short} short. Lower the amount, move the date, or shift money? 🤔 | {goal}-ku cycle-ku {needed} venum, {short} kammi-aa irukku. Amount-a kuraikkalaamaa, date-a thallalaamaa, illa kaasa shift pannalaamaa? 🤔 | {goal} ki cycle ki {needed} kaavali, {short} takkuva padutondi. Amount taggiddama, date jarupudama, leka dabbulu shift cheddama? 🤔 |
| 2 | Real talk: {goal} is {short} a cycle out of reach. Pick a fix: smaller target, later date, or move money 😏 | Straight-aa solren: {goal} cycle-ku {short} dhooram. Oru fix choose pannunga: chinna target, late date, illa kaasu move 😏 | Straight ga cheptunna: {goal} cycle ki {short} dooram lo undi. Oka fix choose cheyyandi: chinna target, late date, leka dabbulu move 😏 |
| 3 | {goal} wants {needed} each cycle; {short} is missing. Want a later date? 🤔 | {goal} ovvoru cycle-um {needed} kekkudhu; {short} kammi. Date-a konjam thallalaamaa? 🤔 | {goal} prati cycle {needed} adugutondi; {short} takkuva. Date konchem jarupudama? 🤔 |

### Sweet

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} needs {needed} a cycle, and {short} of it is not there yet 💛 A later date or a smaller amount could help. | {goal}-ku cycle-ku {needed} venum, adhula {short} innum illa 💛 Date-a thalli vechaa illa amount-a kuraichaa help aagum. | {goal} ki cycle ki {needed} kaavali, andulo {short} inka ledu 💛 Date jaripinaa leka amount tagginchinaa help avtundi. |
| 2 | Let us make {goal} work: it is {short} short each cycle. Shall we adjust the date? 🥰 | {goal}-a nadathi kaattalaam: ovvoru cycle-um {short} kammi. Date-a adjust pannalaamaa? 🥰 | {goal} ni work ayyela cheddam: prati cycle {short} takkuva. Date adjust cheddama? 🥰 |
| 3 | {goal} is a stretch right now ({short} short per cycle) 💛 We can lower it, move the date, or move some money. | {goal} ippo konjam kashtam (cycle-ku {short} kammi) 💛 Amount kuraikkalaam, date thallalaam, illa konjam kaasu move pannalaam. | {goal} ippudu konchem kashtam (cycle ki {short} takkuva) 💛 Amount taggiddam, date jarupudam, leka konchem dabbulu move cheddam. |

### Calm

| # | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| 1 | {goal} needs {needed} per cycle; {short} is uncovered. Options: lower the target, move the date, or move money. | {goal}-ku cycle-ku {needed} venum; {short} cover aagala. Options: target kuraikkalaam, date thallalaam, illa kaasu move pannalaam. | {goal} ki cycle ki {needed} kaavali; {short} cover kaaledu. Options: target tagginchadam, date jarupadam, leka dabbulu move cheyyadam. |
| 2 | {goal} is {short} short per cycle. Consider a later date 🌿 | {goal} cycle-ku {short} kammi. Date-a thalli vekkalaam-nu yosinga 🌿 | {goal} cycle ki {short} takkuva. Date jarupadam gurinchi aalochinchandi 🌿 |
| 3 | {goal}: {needed} needed per cycle, {short} not available. Adjust to keep it realistic. | {goal}: cycle-ku {needed} venum, {short} illa. Realistic-aa irukka adjust pannunga. | {goal}: cycle ki {needed} kaavali, {short} ledu. Realistic ga undadaniki adjust cheyyandi. |

## Setup chat (guided setup)

Lines the purse says during first-run setup. `$name` and `$amount` are filled in by the app.

| Where | English (meaning) | Tamlish | Tenglish |
|---|---|---|---|
| Ask: welcome | Hi! I'm your purse. Give me 2 minutes and I'll tell you what you can spend every day. 👋 | Hi! Naan unga purse. Enakku 2 nimisham kudunga, apram dhinamum evlo selavu pannalaam-nu solren 👋 | Hi! Nenu mee purse. Naaku 2 nimishalu ivvandi, tarvata roju entha kharchu cheyyochu cheptanu 👋 |
| Ask: name | First things first. What do I call you? | Mudhalla, ungala eppadi koopidanum? | Mundu, mimmalni ela pilavali? |
| Ask: birthday | And your birthday? I love a good party 🎂 | Unga birthday eppo? Party venumla 🎂 | Mee birthday eppudu? Party undali kada 🎂 |
| Ask: salary | Now the good part. How much lands in your account every month? 💰 | Ippo main matter. Maasa maasam account-ku evlo varudhu? 💰 | Ippudu asalu vishayam. Prati nela account lo entha padutundi? 💰 |
| Ask: salary day | Which day does salary usually show up? | Salary vazhakkamaa endha thethi varum? | Salary saadharananga ye tedi ki vastundi? |
| Ask: arrived? | Quick check: did this month's salary already arrive? | Quick check: indha maasa salary vandhaachaa? | Quick check: ee nela salary vachesindaa? |
| Ask: bank | Which bank gets your salary? And roughly what is in it right now? Rough is fine. | Salary endha bank-ku varudhu? Ippo adhula roughly evlo irukku? Rough-aa sonnaa podhum. | Salary ye bank lo padutundi? Ippudu andulo roughly entha undi? Rough ga cheppina chaalu. |
| Ask: cash | Any cash on you? Even the emergency ₹500 note counts. | Kaila cash irukkaa? Emergency-ku vecha ₹500 kooda count aagum. | Chetilo cash undaa? Emergency kosam pettukunna ₹500 kuda count avtundi. |
| Ask: credit card | Credit card? No judgement. I just need what you owe so it doesn't surprise us. | Credit card irukkaa? Judgement illa. Evlo kattanum-nu mattum sollunga, surprise varaama irukka. | Credit card undaa? Judgement ledu. Entha kattaalo cheppandi chaalu, surprise raakunda. |
| Ask: card owed (new, UI-06) | Roughly what's on it right now? I'll keep that aside first. | Ippo adhula roughly evlo baaki? Adha mudhalla side-la vechidalaam. | Ippudu daanilo roughly entha baaki undi? Adi mundu pakkana pedadaam. |
| Ask: card due (new, UI-06) | And when is the card bill due? | Card bill eppo due aagum? | Card bill eppudu due avutundi? |
| Ask: bills | Rent, EMIs, OTT, gym, anything that repeats. Yearly stuff counts too! | Rent, EMI, OTT, gym, thirumba thirumba varra edhuvaa irundhaalum. Yearly-aa varradhum okay! | Rent, EMI, OTT, gym, prati saari vachhevi emaina. Yearly vi kuda okay! |
| Ask: savings | Pay yourself first! How much should I tuck away before we spend? | Mudhalla ungalukku neengale pay pannikonga! Maasam evlo side-la vekkalaam? | Mundu meeku meere pay cheskondi! Prati nela entha pakkana pettali? |
| Ask: voice | How should I talk to you? | Naan ungakitta eppadi pesanum? | Nenu meetho ela maatladali? |
| Ask: review | Here's what I know. Take a quick look. | Idho ellaam. Oru thadavai paarunga. | Idigo antha. Okasari chudandi. |
| React: name given | Nice to meet you, $name! 😄 | Ungala meet pannadhula santhosham, $name! 😄 | Mimmalni kalavadam santosham, $name! 😄 |
| React: name skipped | No problem, friend! | Paravaa illa, friend! | Parledu, friend! |
| React: birthday | Noted! I'll remember. | Note panniten! Nyabagam vechikaren. | Note chesanu! Gurtu pettukuntaanu. |
| React: salary | Ooh, $amount. Let's make every rupee count. | Ooh, $amount. Ovvoru rupaayum count aagura maadhiri paathukalaam. | Ooh, $amount. Prati rupaayi count ayyela chuddam. |
| React: salary arrived | Payday energy! 💸 | Payday mood dhaan! 💸 | Payday mood eh! 💸 |
| React: not arrived yet | Okay, I'll count it when it comes. | Seri, vandhadhum count pannikaren. | Sare, vachaaka count chestaanu. |
| Skip (any optional step) | No worries, you can add this later from Settings. | Tension venaam, apram Settings la add pannikalaam. | Tension vaddu, tarvata Settings lo add cheskovachu. |
| Last step: spent today | One last thing: roughly how much have you spent today? From now on I'll keep count. | Kadaisiyaa onnu: innaikku roughly evlo selavu aachu? Ini kanakku naan paathukaren. | Chivariga okkati: ivvala roughly entha kharchu ayindi? Ikkada nundi lekka nenu chuskuntaanu. |
