/// The purse's curated lines: every message kind × personality × language
/// (BLUEPRINT §5, D8, D9, D13).
///
/// Pure const data so it can be reviewed, diffed and tested like code.
/// Templates use `{placeholder}` tokens filled by the engine; amounts arrive
/// already formatted (e.g. `₹1,00,000`), so templates never write `₹`.
///
/// Writing rules (enforced by tests in `test/domain/persona/`):
/// - Never shame, never fear; overspend lines always offer a path forward.
/// - At most 2 emojis per line; no multi-code-point (ZWJ) emoji.
/// - Surprise lines ([MessageKind.goalReachedSurprise],
///   [MessageKind.goalProgressSurprise]) show 🎁 and have no `{goal}`.
/// - Hinglish, Tamlish and Tenglish are Roman script and avoid gendered
///   first-person verbs and adjectives, so the purse has no fixed gender.
///   They also avoid gendered address words (machaan, da/di, ra, bro):
///   the user can be anyone. Tamlish uses "neenga", Tenglish "meeru".
/// - Tamlish and Tenglish variant i translates English variant i, so
///   `docs/persona/regional-lines-review.md` can show them side by side.
/// - Tamlish writes `{merchant} la` and Tenglish `{merchant} ki`, so the
///   [MessageBank.unknownMerchant] fallback must read well in that slot.
/// - Streak lines stay neutral to streak type (under-budget or zero-spend),
///   because [MessageKind.streakMilestone] does not carry it.
/// - At least 3 variants per kind × personality × language.
library;

import 'persona.dart';

/// Which bank entry a [PersonaEvent] maps to. Some events split into
/// several kinds (e.g. a spend that stays under vs goes over).
enum MessageKind {
  /// Salary arrived ([IncomeArrived.isSalary]). `{amount}`.
  salaryArrived,

  /// Extra income arrived; nudge to allocate it (D1). `{amount}`.
  extraIncome,

  /// Spend recorded, allowance still left. `{amount}`, `{merchant}`, `{left}`.
  spendOk,

  /// Spend recorded, today's allowance exactly used. `{amount}`, `{merchant}`.
  spendAllUsed,

  /// Spend recorded, today is over allowance (A-13). `{amount}`,
  /// `{merchant}`, `{over}`.
  spendOver,

  /// Morning briefing with a positive allowance. `{allowance}`.
  morning,

  /// Morning briefing when today's allowance is zero.
  morningZero,

  /// Night recap after a zero-spend day.
  nightZero,

  /// Night recap comfortably under. `{spent}`, `{saved}`.
  nightUnder,

  /// Night recap under but ≥ 80% used. `{spent}`, `{saved}`.
  nightNear,

  /// Night recap over allowance. `{spent}`, `{over}`.
  nightOver,

  /// Goal reached, name visible. `{goal}`.
  goalReached,

  /// Goal reached, surprise-redacted (D13).
  goalReachedSurprise,

  /// Goal milestone, name visible. `{goal}`, `{percent}`, `{remaining}`.
  goalProgress,

  /// Goal milestone, surprise-redacted (D13). `{percent}`, `{remaining}`.
  goalProgressSurprise,

  /// A day ended with zero spending.
  zeroSpendDay,

  /// A streak hit a milestone. `{days}`.
  streakMilestone,

  /// Money left at cycle end (D4). `{amount}`.
  leftover,

  /// App not opened for a while. `{days}`.
  inactive,

  /// Cash wallet low. `{cash}`.
  lowCash,

  /// A fixed cost went above its max (A-03). `{cost}`, `{excess}`.
  fixedCostExceeded,

  /// A goal's unused money is free again; ask where it goes (A-18, A-25).
  /// `{goal}` (a name or 🎁), `{amount}`.
  goalSurplus,

  /// A goal's per-cycle reserve went up (A-23, A-24). `{goal}`, `{from}`,
  /// `{to}`.
  reserveUp,

  /// A goal's per-cycle reserve went down. `{goal}`, `{from}`, `{to}`.
  reserveDown,

  /// A goal can't be fully funded by its date (A-24); offer options.
  /// `{goal}`, `{needed}`, `{short}`.
  goalUnrealistic,
}

/// Lookup over the const message bank.
abstract final class MessageBank {
  /// Placeholders each kind may use. Tests assert templates use no others.
  static const Map<MessageKind, Set<String>> placeholders = {
    MessageKind.salaryArrived: {'amount'},
    MessageKind.extraIncome: {'amount'},
    MessageKind.spendOk: {'amount', 'merchant', 'left'},
    MessageKind.spendAllUsed: {'amount', 'merchant'},
    MessageKind.spendOver: {'amount', 'merchant', 'over'},
    MessageKind.morning: {'allowance'},
    MessageKind.morningZero: {},
    MessageKind.nightZero: {},
    MessageKind.nightUnder: {'spent', 'saved'},
    MessageKind.nightNear: {'spent', 'saved'},
    MessageKind.nightOver: {'spent', 'over'},
    MessageKind.goalReached: {'goal'},
    MessageKind.goalReachedSurprise: {},
    MessageKind.goalProgress: {'goal', 'percent', 'remaining'},
    MessageKind.goalProgressSurprise: {'percent', 'remaining'},
    MessageKind.zeroSpendDay: {},
    MessageKind.streakMilestone: {'days'},
    MessageKind.leftover: {'amount'},
    MessageKind.inactive: {'days'},
    MessageKind.lowCash: {'cash'},
    MessageKind.fixedCostExceeded: {'cost', 'excess'},
    MessageKind.goalSurplus: {'goal', 'amount'},
    MessageKind.reserveUp: {'goal', 'from', 'to'},
    MessageKind.reserveDown: {'goal', 'from', 'to'},
    MessageKind.goalUnrealistic: {'goal', 'needed', 'short'},
  };

  /// Word used for `{merchant}` when neither merchant nor category is known.
  /// Templates are written so it reads naturally mid-sentence.
  static const Map<PurseLanguage, String> unknownMerchant = {
    PurseLanguage.english: 'this one',
    PurseLanguage.hinglish: 'is cheez',
    PurseLanguage.tamlish: 'indha item',
    PurseLanguage.tenglish: 'ee item',
  };

  /// All variants for one cell of the bank.
  static List<String> variants(
    MessageKind kind,
    Personality personality,
    PurseLanguage language,
  ) => _bank[kind]![personality]![language]!;

  /// Picks a variant deterministically: `seed mod count` (negative seeds
  /// wrap, so any int is valid).
  static String pick(
    MessageKind kind,
    Personality personality,
    PurseLanguage language,
    int seed,
  ) {
    final list = variants(kind, personality, language);
    return list[seed % list.length];
  }

  static const _en = PurseLanguage.english;
  static const _hi = PurseLanguage.hinglish;
  static const _ta = PurseLanguage.tamlish;
  static const _te = PurseLanguage.tenglish;
  static const _sassy = Personality.sassy;
  static const _sweet = Personality.sweet;
  static const _calm = Personality.calm;

  static const Map<
    MessageKind,
    Map<Personality, Map<PurseLanguage, List<String>>>
  >
  _bank = {
    MessageKind.salaryArrived: {
      _sassy: {
        _en: [
          "PAYDAY! I'm so full I can barely zip! 💰",
          'Ka-ching! {amount} just landed. Bills first, then we plan the fun 😎',
          "Salary's in! {amount} of pure joy. Let's make it last the whole month 💪",
        ],
        _hi: [
          'PAYDAY! Purse itna full hai ki zip band nahi ho rahi! 💰',
          'Ka-ching! {amount} aa gaye boss. Pehle bills, phir masti 😎',
          'Salary aa gayi yaar! {amount}, ab poora mahina chalana hai 💪',
        ],
        _ta: [
          'PAYDAY! Purse full-aa nirambiduchu, zip-e poda mudiyala! 💰',
          'Ka-ching! {amount} vandhaachu. First bills, apram jolly plan 😎',
          'Salary vandhaachu! {amount}, semma santhosham. Maasam full-aa varra maadhiri paathukalaam 💪',
        ],
        _te: [
          'PAYDAY! Purse full ayipoyindi, zip kuda padatledu! 💰',
          'Ka-ching! {amount} vachesindi. Mundu bills, tarvata fun plan 😎',
          'Salary vachindi! {amount}, full happy. Nela antha saripoyela chuddam 💪',
        ],
      },
      _sweet: {
        _en: [
          'Your salary is here! {amount} safe with me 💛',
          "Payday hugs! {amount} arrived and I'm feeling so cosy 🥰",
          'Yay, {amount} came in! You worked hard for this 💛',
        ],
        _hi: [
          'Salary aa gayi! {amount} mere paas safe hai 💛',
          'Payday ki jhappi! {amount} aaye, main bahut khush hoon 🥰',
          'Yay, {amount} aa gaye! Aapki mehnat ka phal 💛',
        ],
        _ta: [
          'Unga salary vandhaachu! {amount} en kitta safe-aa irukku 💛',
          'Payday hug! {amount} vandhuruchu, romba cosy-aa feel aagudhu 🥰',
          'Yay, {amount} vandhaachu! Neenga kashtapattu sambaadhichadhu 💛',
        ],
        _te: [
          'Mee salary vachindi! {amount} naa daggara safe ga undi 💛',
          'Payday hug! {amount} vachindi, chala cosy ga undi 🥰',
          'Yay, {amount} vachindi! Meeru kashtapadi sampadinchindi 💛',
        ],
      },
      _calm: {
        _en: [
          'Salary received: {amount}. A fresh cycle begins.',
          '{amount} has arrived. Fixed costs first, then your goals, then your days.',
          'Payday. {amount} in, and a calm plan ahead 🌿',
        ],
        _hi: [
          'Salary mil gayi: {amount}. Naya cycle shuru.',
          '{amount} aa gaye. Pehle fixed kharche, phir goals, phir roz ka budget.',
          'Payday. {amount} aaye, aaram se plan karte hain 🌿',
        ],
        _ta: [
          'Salary vandhuduchu: {amount}. Pudhu cycle start.',
          '{amount} vandhaachu. Mudhalla fixed selavu, apram goals, apram daily budget.',
          'Payday. {amount} vandhaachu, nidhaanamaa plan pannalaam 🌿',
        ],
        _te: [
          'Salary vachindi: {amount}. Kotha cycle start.',
          '{amount} vachindi. Mundu fixed kharchulu, tarvata goals, tarvata daily budget.',
          'Payday. {amount} vachindi, prashantanga plan cheddam 🌿',
        ],
      },
    },
    MessageKind.extraIncome: {
      _sassy: {
        _en: [
          'Ooh, bonus money! {amount} extra. Goal or treat? You decide 😏',
          '{amount} out of nowhere? I like it. Shall we park some in a goal? ✨',
          "Extra {amount} just walked in. Let's give it a job 💼",
        ],
        _hi: [
          'Ooh, extra paisa! {amount}. Goal mein daalein ya treat? 😏',
          '{amount} achanak se? Mujhe pasand aaya. Thoda goal mein park karein? ✨',
          'Extra {amount} aaye hain. Inko koi kaam dete hain 💼',
        ],
        _ta: [
          'Ooh, bonus kaasu! {amount} extra. Goal-aa illa treat-aa? Neenga sollunga 😏',
          'Thideernu {amount}? Enakku pudichirukku. Konjam goal la park pannalaamaa? ✨',
          'Extra {amount} ulla vandhuruchu. Adhukku oru velai kudukkalaam 💼',
        ],
        _te: [
          'Ooh, bonus dabbulu! {amount} extra. Goal aa leka treat aa? Meere cheppandi 😏',
          'Sudden ga {amount}? Naaku nachindi. Konchem goal lo park cheddama? ✨',
          'Extra {amount} lopaliki vachindi. Daaniki oka pani iddam 💼',
        ],
      },
      _sweet: {
        _en: [
          'A little extra! {amount} came in. Want to give some to a goal? 💛',
          "{amount} extra, how lovely! Let's decide together where it goes 🥰",
          'Bonus {amount}! Maybe a little for your goals? 💛',
        ],
        _hi: [
          'Thoda extra aaya! {amount}. Kuch goal ko dena hai? 💛',
          '{amount} extra, kitna accha! Saath mein decide karte hain 🥰',
          'Bonus {amount}! Thoda goals ke liye rakh lein? 💛',
        ],
        _ta: [
          'Konjam extra! {amount} vandhuchu. Konjam goal-ukku kudukkalaamaa? 💛',
          '{amount} extra, evlo nalla vishayam! Enga poganum-nu serndhu decide pannalaam 🥰',
          'Bonus {amount}! Konjam unga goals-ukku vechukalaamaa? 💛',
        ],
        _te: [
          'Konchem extra! {amount} vachindi. Konchem goal ki iddama? 💛',
          '{amount} extra, entha baagundi! Ekkadiki vellalo kalisi decide cheddam 🥰',
          'Bonus {amount}! Konchem mee goals kosam pettukundama? 💛',
        ],
      },
      _calm: {
        _en: [
          'Extra income: {amount}. Decide where it goes: a goal, savings, or spending.',
          '{amount} received. Giving it a purpose now keeps the month steady.',
          '{amount} extra. A good moment to top up a goal 🌿',
        ],
        _hi: [
          'Extra income: {amount}. Goal, savings ya kharcha, aap chuniye.',
          '{amount} mile. Abhi inka plan bana lein toh mahina steady rahega.',
          '{amount} extra. Goal top up karne ka accha mauka 🌿',
        ],
        _ta: [
          'Extra income: {amount}. Goal, savings, illa selavu, neenga mudivu pannunga.',
          '{amount} vandhuchu. Ippove plan pannina maasam steady-aa irukkum.',
          '{amount} extra. Oru goal-a top up panna nalla time 🌿',
        ],
        _te: [
          'Extra income: {amount}. Goal, savings, leka kharchu, meere decide cheyyandi.',
          '{amount} vachindi. Ippude plan chesthe nela steady ga untundi.',
          '{amount} extra. Oka goal ni top up cheyyadaniki manchi time 🌿',
        ],
      },
    },
    MessageKind.spendOk: {
      _sassy: {
        _en: [
          "Noted: {amount} on {merchant}. Still {left} left today, we're cruising 😌",
          "Easy day! I'm feeling full and comfy 😌 {left} left for today.",
          '{amount} for {merchant}? Fair. {left} still in the tank 😎',
        ],
        _hi: [
          'Aaj toh mast day hai! {left} aur bache hain 😌',
          '{merchant} pe {amount}? Chalega. Abhi bhi {left} bache hain 😎',
          'Noted boss: {amount} gaye. {left} abhi bhi tank mein 😌',
        ],
        _ta: [
          'Noted: {merchant} la {amount}. Innaikku innum {left} irukku, jolly-aa poyittu irukkom 😌',
          'Easy day! Naan full-aa comfy-aa irukken 😌 Innaikku {left} meedhi.',
          '{merchant} la {amount}-aa? Okay dhaan. Tank la innum {left} irukku 😎',
        ],
        _te: [
          'Noted: {merchant} ki {amount}. Ivvala inka {left} undi, smooth ga veltunnam 😌',
          'Easy day! Nenu full ga comfy ga unna 😌 Ivvala ki {left} migilindi.',
          '{merchant} ki {amount} aa? Fair eh. Tank lo inka {left} undi 😎',
        ],
      },
      _sweet: {
        _en: [
          'Got it, {amount} on {merchant}. You still have {left} for today 💛',
          '{amount} for {merchant}, all good! {left} left to enjoy today 🥰',
          'Nice and steady. {left} left for today 💛',
        ],
        _hi: [
          'Note kar liya, {merchant} pe {amount}. Aaj ke liye {left} bache hain 💛',
          'Sab theek hai! {left} aur bache hain aaj ke liye 🥰',
          '{amount} gaye, koi baat nahi. {left} abhi bhi aapke 💛',
        ],
        _ta: [
          'Seri, {merchant} la {amount}. Innaikku ungalukku innum {left} irukku 💛',
          '{merchant} la {amount}, ellaam okay! Innaikku enjoy panna {left} irukku 🥰',
          'Nalla steady-aa poguthu. Innaikku {left} meedhi 💛',
        ],
        _te: [
          'Sare, {merchant} ki {amount}. Ivvala meeku inka {left} undi 💛',
          '{merchant} ki {amount}, antha okay! Ivvala enjoy cheyyadaniki {left} undi 🥰',
          'Baaga steady ga undi. Ivvala ki {left} migilindi 💛',
        ],
      },
      _calm: {
        _en: [
          'Recorded {amount} on {merchant}. {left} remains for today.',
          '{amount} spent on {merchant}. {left} left for the rest of the day.',
          'Noted. {left} left today. Steady as you go 🌿',
        ],
        _hi: [
          '{merchant} pe {amount} record kiya. Aaj {left} baaki hai.',
          '{amount} kharch hue. Baaki din ke liye {left}.',
          'Noted. Aaj {left} bache hain. Aaram se chalte hain 🌿',
        ],
        _ta: [
          '{merchant} la {amount} record panniten. Innaikku {left} meedhi irukku.',
          '{merchant} la {amount} selavu. Innaikku meedhi neraththukku {left}.',
          'Noted. Innaikku {left} irukku. Nidhaanamaa ponga 🌿',
        ],
        _te: [
          '{merchant} ki {amount} record chesanu. Ivvala ki {left} migilindi.',
          '{merchant} ki {amount} kharchu. Migilina roju ki {left}.',
          'Noted. Ivvala {left} undi. Nidhananga veldam 🌿',
        ],
      },
    },
    MessageKind.spendAllUsed: {
      _sassy: {
        _en: [
          "{amount} on {merchant} and that's today's allowance, spot on! Wallet's resting now 😅",
          "Bullseye! Today's allowance is all used up. Tomorrow's a fresh start 🎯",
          "And... that's exactly today's budget. Shall we call it a day? 😅",
        ],
        _hi: [
          '{merchant} pe {amount} aur aaj ka budget khatam, ekdum perfect! Ab wallet ko rest do 😅',
          'Bullseye! Aaj ka allowance poora use ho gaya. Kal fresh start 🎯',
          'Aur... aaj ka budget exactly khatam. Ab bas karein? 😅',
        ],
        _ta: [
          '{merchant} la {amount}, innaikku allowance correct-aa mudinjiduchu! Wallet ippo rest edukkudhu 😅',
          'Bullseye! Innaikku allowance full-aa use aayiduchu. Naalaikku fresh start 🎯',
          'Aaa... innaikku budget correct-aa mudinjiduchu. Innaikku podhum-nu vechukalaamaa? 😅',
        ],
        _te: [
          '{merchant} ki {amount}, ivvali allowance correct ga ayipoyindi! Wallet ippudu rest teeskuntundi 😅',
          'Bullseye! Ivvali allowance motham use ayipoyindi. Repu fresh start 🎯',
          'Inka... ivvali budget exact ga ayipoyindi. Ivvalaki chaalu anukundama? 😅',
        ],
      },
      _sweet: {
        _en: [
          'That {amount} used up today\'s allowance. You did fine, tomorrow refills 💛',
          "Today's allowance is all used now. Let's rest the wallet till tomorrow 🥰",
          "All of today's money is spent, right on the line. Gentle evening ahead? 💛",
        ],
        _hi: [
          'Is {amount} se aaj ka allowance poora ho gaya. Koi baat nahi, kal phir bharega 💛',
          'Aaj ke paise poore use ho gaye. Wallet ko kal tak aaram dete hain 🥰',
          'Aaj ka budget ekdum line pe khatam hua. Shaam aaram se? 💛',
        ],
        _ta: [
          'Indha {amount} oda innaikku allowance mudinjiduchu. Neenga nalla dhaan panneenga, naalaikku thirumba nirambidum 💛',
          'Innaikku allowance full-aa use aayiduchu. Naalai varaikkum wallet-ku rest kudukkalaam 🥰',
          'Innaikku kaasu correct-aa line la mudinjiduchu. Saayangaalam relax-aa irukkalaamaa? 💛',
        ],
        _te: [
          'Ee {amount} tho ivvali allowance ayipoyindi. Meeru baagane chesaru, repu malli nindutundi 💛',
          'Ivvali allowance motham use ayipoyindi. Repati varaku wallet ki rest iddam 🥰',
          'Ivvali dabbulu correct ga line daggara ayipoyayi. Saayantram relax ga undama? 💛',
        ],
      },
      _calm: {
        _en: [
          "{amount} on {merchant}. Today's allowance is now fully used.",
          "You've reached today's allowance exactly. Tomorrow starts fresh.",
          "Today's budget is complete. Anything else can wait for tomorrow 🌿",
        ],
        _hi: [
          '{merchant} pe {amount}. Aaj ka allowance poora use ho gaya.',
          'Aaj ka allowance exactly poora hua. Kal naya din hai.',
          'Aaj ka budget complete. Baaki cheezein kal tak ruk sakti hain 🌿',
        ],
        _ta: [
          '{merchant} la {amount}. Innaikku allowance full-aa use aayiduchu.',
          'Innaikku allowance-a correct-aa reach panniteenga. Naalaikku pudhu start.',
          'Innaikku budget complete. Vera edhuvaa irundhaalum naalaikku paathukalaam 🌿',
        ],
        _te: [
          '{merchant} ki {amount}. Ivvali allowance poorthiga use ayindi.',
          'Ivvali allowance ni exact ga reach ayyaru. Repu kotha start.',
          'Ivvali budget complete. Inkemaina repu chuddam 🌿',
        ],
      },
    },
    // A-13: overspend is met with humour and a path forward, never blame.
    MessageKind.spendOver: {
      _sassy: {
        _en: [
          "Ouch! {merchant} hurt a little 🥲 Let's go easy tomorrow?",
          "Whoa, {amount}! I'm a bit dizzy, {over} past today's line 😵 No stress, tomorrow we tighten up.",
          'We went {over} over today. Happens! The next few days will absorb it, you just chill tonight 🙃',
        ],
        _hi: [
          'Ouch! {merchant} ne thoda dard diya 🥲 Kal thoda aaram se?',
          'Whoa, {amount}! Sar thoda ghoom raha hai, aaj {over} upar 😵 Tension nahi, kal tight karte hain.',
          'Aaj {over} zyada ho gaya. Hota hai! Aage ke din adjust ho jayenge, aap chill karo 🙃',
        ],
        _ta: [
          'Ouch! {merchant} konjam valichiduchu 🥲 Naalaikku konjam light-aa povomaa?',
          'Whoa, {amount}! Enakku konjam thala suthudhu, innaikku {over} line thaandiyaachu 😵 Tension venaam, naalaikku tight pannikalaam.',
          'Innaikku {over} jaasthi aayiduchu. Nadakkum dhaan! Adutha sila naal adjust pannidum, neenga innaikku chill pannunga 🙃',
        ],
        _te: [
          'Ouch! {merchant} konchem noppi pettindi 🥲 Repu konchem light ga veldama?',
          'Whoa, {amount}! Naaku konchem thala tirugutondi, ivvala {over} line daatindi 😵 Tension vaddu, repu tight cheddam.',
          'Ivvala {over} ekkuva ayindi. Jarugutundi! Next konni rojulu adjust chestayi, meeru ivvala chill avvandi 🙃',
        ],
      },
      _sweet: {
        _en: [
          "That's {over} over today, and that's okay 💛 The coming days will adjust for you.",
          '{amount} on {merchant}. A little over today, no worries. Tomorrow is a fresh page 🥰',
          "We're {over} over, it happens to everyone. A light day tomorrow and we're back 💛",
        ],
        _hi: [
          'Aaj {over} zyada hua, koi baat nahi 💛 Aage ke din adjust ho jayenge.',
          '{merchant} pe {amount}. Thoda zyada hua, chinta mat karo. Kal naya din 🥰',
          '{over} upar gaye, sabke saath hota hai. Kal halka din aur hum wapas track pe 💛',
        ],
        _ta: [
          'Innaikku {over} jaasthi, paravaa illa 💛 Varra naatkal ungalukkaaga adjust aagum.',
          '{merchant} la {amount}. Innaikku konjam jaasthi, kavalai venaam. Naalaikku pudhu page 🥰',
          '{over} jaasthi aayiduchu, ellarukkum nadakkuradhu dhaan. Naalaikku oru light day, thirumba track la irupom 💛',
        ],
        _te: [
          'Ivvala {over} ekkuva, parledu 💛 Raboye rojulu meekosam adjust avtayi.',
          '{merchant} ki {amount}. Ivvala konchem ekkuva, worry vaddu. Repu kotha page 🥰',
          '{over} ekkuva ayindi, andarikee jarugutundi. Repu oka light day, malli track lo untam 💛',
        ],
      },
      _calm: {
        _en: [
          "{over} over today's allowance. The rest of the cycle adjusts slightly.",
          "{amount} on {merchant} took today {over} past the allowance. Tomorrow's will be a bit smaller.",
          'Over by {over} today. One lighter day brings things back in balance 🌿',
        ],
        _hi: [
          'Aaj ke allowance se {over} zyada. Baaki cycle thoda adjust hoga.',
          '{merchant} pe {amount} se aaj {over} upar gaye. Kal ka allowance thoda kam hoga.',
          'Aaj {over} zyada. Ek halka din sab balance kar dega 🌿',
        ],
        _ta: [
          'Innaikku allowance-a vida {over} jaasthi. Meedhi cycle konjam adjust aagum.',
          '{merchant} la {amount} naala innaikku {over} allowance-a thaandiduchu. Naalaikku allowance konjam kammi-aa irukkum.',
          'Innaikku {over} jaasthi. Oru light-aana naal ellathaiyum balance pannidum 🌿',
        ],
        _te: [
          'Ivvali allowance kante {over} ekkuva. Migilina cycle konchem adjust avtundi.',
          '{merchant} ki {amount} valla ivvala allowance {over} daatindi. Repati allowance konchem takkuva untundi.',
          'Ivvala {over} ekkuva. Oka light day anni balance chestundi 🌿',
        ],
      },
    },
    MessageKind.morning: {
      _sassy: {
        _en: [
          'Rise and shine! You can spend {allowance} today. Make it count 😎',
          "Good morning! Today's spending money: {allowance}. Let's keep me chubby 😌",
          "{allowance} for today, boss. Coffee's on me (well, on you) ☕",
        ],
        _hi: [
          'Uth jao! Aaj {allowance} kharch kar sakte ho. Smartly udaana 😎',
          'Good morning! Aaj ka pocket money: {allowance}. Mujhe mota rakhna 😌',
          'Aaj ke liye {allowance}, boss. Chai pe chalein? ☕',
        ],
        _ta: [
          'Ezhundhirunga! Innaikku {allowance} selavu pannalaam. Smart-aa use pannunga 😎',
          'Good morning! Innaikku selavu kaasu: {allowance}. Enna kozhu kozhu-nu vechukonga 😌',
          'Innaikku {allowance}, boss. Filter coffee en treat (adhaavadhu, unga treat) ☕',
        ],
        _te: [
          'Levandi levandi! Ivvala {allowance} kharchu cheyyochu. Smart ga vaadandi 😎',
          'Good morning! Ivvali kharchu dabbulu: {allowance}. Nannu chubby ga unchandi 😌',
          'Ivvala ki {allowance}, boss. Chai naa treat (ante, mee treat eh) ☕',
        ],
      },
      _sweet: {
        _en: [
          'Good morning! You have {allowance} to spend today 💛',
          'Morning, sunshine! {allowance} for today, enjoy it 🌞',
          "A new day and {allowance} to enjoy. You've got this 🥰",
        ],
        _hi: [
          'Good morning! Aaj aap {allowance} kharch kar sakte ho 💛',
          'Subah ho gayi! Aaj ke liye {allowance}, enjoy karo 🌞',
          'Naya din, {allowance} ke saath. Aap kar loge 🥰',
        ],
        _ta: [
          'Good morning! Innaikku neenga {allowance} selavu pannalaam 💛',
          'Morning, sunshine! Innaikku {allowance}, enjoy pannunga 🌞',
          'Pudhu naal, enjoy panna {allowance}. Ungalaala mudiyum 🥰',
        ],
        _te: [
          'Good morning! Ivvala meeru {allowance} kharchu cheyyochu 💛',
          'Morning, sunshine! Ivvala ki {allowance}, enjoy cheyyandi 🌞',
          'Kotha roju, enjoy cheyyadaniki {allowance}. Meeru cheyagalaru 🥰',
        ],
      },
      _calm: {
        _en: [
          "Good morning. Today's allowance is {allowance}.",
          'You can spend {allowance} today and stay on track.',
          '{allowance} for today. One day at a time 🌿',
        ],
        _hi: [
          'Good morning. Aaj ka allowance hai {allowance}.',
          'Aaj {allowance} kharch karke bhi aap track pe rahoge.',
          'Aaj ke liye {allowance}. Ek din, ek kadam 🌿',
        ],
        _ta: [
          'Good morning. Innaikku allowance {allowance}.',
          'Innaikku {allowance} selavu pannaalum track la dhaan irupeenga.',
          'Innaikku {allowance}. Oru naal, oru adi 🌿',
        ],
        _te: [
          'Good morning. Ivvali allowance {allowance}.',
          'Ivvala {allowance} kharchu chesina track lone untaru.',
          'Ivvala ki {allowance}. Oka roju, oka adugu 🌿',
        ],
      },
    },
    MessageKind.morningZero: {
      _sassy: {
        _en: [
          "Morning! Today's a no-spend day, let's see how creative we get 😏",
          'Zero allowance today, so we play it cool. Home chai tastes better anyway ☕',
          "Plot twist: today's a free-fun-only day. I believe in us 😎",
        ],
        _hi: [
          'Good morning! Aaj no-spend day hai, dekhte hain kitne creative ho 😏',
          'Aaj allowance zero, toh cool rehte hain. Ghar ki chai best hai ☕',
          'Plot twist: aaj sirf free wali masti. Mujhe bharosa hai 😎',
        ],
        _ta: [
          'Good morning! Innaikku no-spend day, evlo creative-aa irukkom-nu paapom 😏',
          'Innaikku allowance zero, so cool-aa irupom. Veetu coffee dhaan best ☕',
          'Plot twist: innaikku free fun mattum dhaan. Namma mela enakku nambikkai irukku 😎',
        ],
        _te: [
          'Good morning! Ivvala no-spend day, manam entha creative o chuddam 😏',
          'Ivvala allowance zero, so cool ga undam. Intlo chai ne best ☕',
          'Plot twist: ivvala free fun maatrame. Mana meeda naaku nammakam undi 😎',
        ],
      },
      _sweet: {
        _en: [
          'Good morning! Today is a cosy no-spend day 💛 Tomorrow gets easier.',
          "No spending money today, and that's okay. We'll find free joys 🥰",
          "Today we rest the wallet. I'm right here with you 💛",
        ],
        _hi: [
          'Good morning! Aaj ek cosy no-spend day hai 💛 Kal aasaan hoga.',
          'Aaj kharch ke paise nahi hain, aur woh theek hai. Free khushiyan dhoondte hain 🥰',
          'Aaj wallet ko aaram. Main aapke saath hoon 💛',
        ],
        _ta: [
          'Good morning! Innaikku oru cosy no-spend day 💛 Naalaikku easy-aa irukkum.',
          'Innaikku selavu kaasu illa, paravaa illa. Free-aa kidaikkura santhoshangala thedalaam 🥰',
          'Innaikku wallet-ku rest. Naan unga kooda dhaan irukken 💛',
        ],
        _te: [
          'Good morning! Ivvala oka cosy no-spend day 💛 Repu easy ga untundi.',
          'Ivvala kharchu dabbulu levu, parledu. Free ga dorike santoshalu vedukudam 🥰',
          'Ivvala wallet ki rest. Nenu mee pakkane unnanu 💛',
        ],
      },
      _calm: {
        _en: [
          "Good morning. Today's allowance is zero; essentials only.",
          'A no-spend day today. The plan recovers from here.',
          'Nothing to spend today. A quiet day keeps the cycle healthy 🌿',
        ],
        _hi: [
          'Good morning. Aaj ka allowance zero hai; sirf zaroori cheezein.',
          'Aaj no-spend day. Plan yahin se wapas track pe aayega.',
          'Aaj kuch kharch nahi. Shaant din, healthy cycle 🌿',
        ],
        _ta: [
          'Good morning. Innaikku allowance zero; avasiyamaanadhu mattum.',
          'Innaikku no-spend day. Plan inga irundhu thirumba track-ku varum.',
          'Innaikku selavu edhuvum illa. Amaidhiyaana naal, healthy cycle 🌿',
        ],
        _te: [
          'Good morning. Ivvali allowance zero; avasaramainavi maatrame.',
          'Ivvala no-spend day. Plan ikkadi nundi malli track ki vastundi.',
          'Ivvala kharchu emi ledu. Prashantamaina roju, healthy cycle 🌿',
        ],
      },
    },
    MessageKind.nightZero: {
      _sassy: {
        _en: [
          'Zero spent today?! Look at you, legend 🏆',
          "Not a single rupee out today. I'm practically glowing ✨",
          "No-spend day unlocked! I'm feeling extra plump tonight 😌",
        ],
        _hi: [
          'Aaj zero kharcha?! Legend ho aap 🏆',
          'Aaj ek rupaya bhi nahi gaya. Mera glow dekho ✨',
          'No-spend day unlocked! Aaj raat main extra full hoon 😌',
        ],
        _ta: [
          'Innaikku zero selavaa?! Neenga legend dhaan 🏆',
          'Innaikku oru rupaa kooda pogala. En glow-a paarunga ✨',
          'No-spend day unlocked! Innaikku raathiri naan extra full 😌',
        ],
        _te: [
          'Ivvala zero kharchu aa?! Meeru legend 🏆',
          'Ivvala okka rupaayi kuda bayataki vellaledu. Naa glow chudandi ✨',
          'No-spend day unlocked! Ee raatri nenu extra full 😌',
        ],
      },
      _sweet: {
        _en: [
          "You didn't spend anything today. I'm so proud of you 💛",
          'A whole day with zero spending, how wonderful! Sleep well 🌙',
          "Nothing spent today. That's a lovely little win 🥰",
        ],
        _hi: [
          'Aaj aapne kuch kharch nahi kiya. Mujhe aap pe bahut garv hai 💛',
          'Poora din zero kharcha, kitna accha! Achhe se sona 🌙',
          'Aaj kuch nahi gaya. Pyaari si jeet 🥰',
        ],
        _ta: [
          'Innaikku neenga edhuvum selavu pannala. Ungala nenachu romba perumaiyaa irukku 💛',
          'Muzhu naal zero selavu, evlo azhagu! Nalla thoongunga 🌙',
          'Innaikku edhuvum selavu illa. Oru chinna cute win 🥰',
        ],
        _te: [
          'Ivvala meeru emi kharchu cheyyaledu. Mimmalni chusi chala garvanga undi 💛',
          'Roju motham zero kharchu, entha baagundi! Haayiga padukondi 🌙',
          'Ivvala emi kharchu kaaledu. Chinna cute win 🥰',
        ],
      },
      _calm: {
        _en: [
          'Zero spent today. That allowance now strengthens the rest of the cycle.',
          'A no-spend day. Well done.',
          'Nothing spent today. Rest easy 🌙',
        ],
        _hi: [
          'Aaj zero kharch. Yeh allowance baaki cycle ko mazboot karega.',
          'No-spend day. Shabash.',
          'Aaj kuch kharch nahi hua. Aaram se soiye 🌙',
        ],
        _ta: [
          'Innaikku zero selavu. Indha allowance meedhi cycle-a strong aakkum.',
          'No-spend day. Nalla panneenga.',
          'Innaikku selavu illa. Nimmadhiyaa thoongunga 🌙',
        ],
        _te: [
          'Ivvala zero kharchu. Ee allowance migilina cycle ni strong chestundi.',
          'No-spend day. Baaga chesaru.',
          'Ivvala kharchu ledu. Haayiga rest teesukondi 🌙',
        ],
      },
    },
    MessageKind.nightUnder: {
      _sassy: {
        _en: [
          "Day done: {spent} spent, {saved} saved. I'm full and comfy 😌",
          'Wrapped up under budget with {saved} to spare. Smooth 😎',
          "{spent} today and {saved} left over. Who's the boss? You are 💪",
        ],
        _hi: [
          'Din khatam: {spent} gaye, {saved} bache. Main full aur comfy 😌',
          'Budget ke andar, {saved} extra ke saath. Smooth 😎',
          'Aaj {spent} aur {saved} bach gaye. Boss kaun? Aap 💪',
        ],
        _ta: [
          'Naal mudinjudhu: {spent} selavu, {saved} save. Naan full-aa comfy-aa irukken 😌',
          'Budget-ukulla mudichaachu, {saved} meedhi. Smooth 😎',
          'Innaikku {spent}, {saved} meedhi. Boss yaaru? Neenga dhaan 💪',
        ],
        _te: [
          'Roju ayipoyindi: {spent} kharchu, {saved} save. Nenu full ga comfy ga unna 😌',
          'Budget lopale mugincham, {saved} migilindi. Smooth 😎',
          'Ivvala {spent}, {saved} migilindi. Boss evaru? Meere 💪',
        ],
      },
      _sweet: {
        _en: [
          'Today you spent {spent} and saved {saved}. Lovely work 💛',
          'Under budget today, with {saved} to spare. Sleep well 🌙',
          '{saved} left from today. Little wins add up 🥰',
        ],
        _hi: [
          'Aaj {spent} kharch kiye aur {saved} bachaye. Bahut accha 💛',
          'Aaj budget ke andar, {saved} bach gaye. Achhe se sona 🌙',
          'Aaj ke {saved} bache. Chhoti jeet, badi baat 🥰',
        ],
        _ta: [
          'Innaikku {spent} selavu, {saved} save panneenga. Romba nalla velai 💛',
          'Innaikku budget-ukulla, {saved} meedhi. Nalla thoongunga 🌙',
          'Innaikku {saved} meedhi. Chinna chinna win ellaam serndhu periyadhaagum 🥰',
        ],
        _te: [
          'Ivvala {spent} kharchu, {saved} save chesaru. Chala manchi pani 💛',
          'Ivvala budget lopale, {saved} migilindi. Haayiga padukondi 🌙',
          'Ivvala {saved} migilindi. Chinna chinna wins kalisi pedda win avtayi 🥰',
        ],
      },
      _calm: {
        _en: [
          'Today: {spent} spent, {saved} under the allowance.',
          'You finished {saved} under budget. That rolls into the coming days.',
          'A balanced day. {saved} carried forward 🌿',
        ],
        _hi: [
          'Aaj: {spent} kharch, allowance se {saved} kam.',
          'Aaj {saved} budget ke andar. Yeh aage ke dinon mein judega.',
          'Balanced din. {saved} aage ke liye 🌿',
        ],
        _ta: [
          'Innaikku: {spent} selavu, allowance-a vida {saved} kammi.',
          'Budget-a vida {saved} kammi-aa mudichiteenga. Adhu varra naatkalukku serum.',
          'Balanced-aana naal. {saved} munnaadi poguthu 🌿',
        ],
        _te: [
          'Ivvala: {spent} kharchu, allowance kante {saved} takkuva.',
          'Budget kante {saved} takkuva tho mugincharu. Adi raboye rojulaki kalustundi.',
          'Balanced roju. {saved} mundu ki veltundi 🌿',
        ],
      },
    },
    MessageKind.nightNear: {
      _sassy: {
        _en: [
          'Close one! {spent} spent, just {saved} to spare. Still counts 😅',
          'Phew, under budget by {saved}. Squeaky, but a win 😅',
          'Landed it with {saved} left. Living on the edge, I see 😏',
        ],
        _hi: [
          'Close call! {spent} gaye, bas {saved} bache. Phir bhi jeet 😅',
          'Phew, {saved} se budget ke andar. Thoda tight, par jeet 😅',
          '{saved} bacha ke land kiya. Edge pe jeete ho aap 😏',
        ],
        _ta: [
          'Close call! {spent} selavu, {saved} dhaan meedhi. Aanaalum win dhaan 😅',
          'Appaada, {saved} budget-ukulla. Konjam tight, aanaa win 😅',
          '{saved} meedhi vechu land panniteenga. Edge la dhaan vaazhreenga pola 😏',
        ],
        _te: [
          'Close call! {spent} kharchu, {saved} maatrame migilindi. Ainaa win eh 😅',
          'Hammayya, {saved} tho budget lopale. Konchem tight, kaani win 😅',
          '{saved} migilchi land chesaru. Edge meedane untunnaru laa undi 😏',
        ],
      },
      _sweet: {
        _en: [
          'You spent {spent} today and stayed under, with {saved} to spare 💛',
          'Just under budget today. Well balanced 🥰',
          'Close to the line, but you made it. {saved} left 💛',
        ],
        _hi: [
          'Aaj {spent} kharch hue aur aap andar rahe, {saved} bache 💛',
          'Aaj budget ke bas andar. Accha balance 🥰',
          'Line ke paas, par kar dikhaya. {saved} bache 💛',
        ],
        _ta: [
          'Innaikku {spent} selavu, aanaa budget-ukulla irundheenga, {saved} meedhi 💛',
          'Innaikku budget-ukku konjam keezha. Nalla balance 🥰',
          'Line pakkathula, aanaa panniteenga. {saved} meedhi 💛',
        ],
        _te: [
          'Ivvala {spent} kharchu, kaani budget lopale unnaru, {saved} migilindi 💛',
          'Ivvala budget ki konchem lopala. Manchi balance 🥰',
          'Line daggara, kaani chesesaru. {saved} migilindi 💛',
        ],
      },
      _calm: {
        _en: [
          'Today: {spent} spent, {saved} under the allowance. Close, and fine.',
          "Most of today's allowance was used; {saved} remains.",
          'Near the limit, still within it. Tomorrow resets 🌿',
        ],
        _hi: [
          'Aaj: {spent} kharch, allowance se {saved} kam. Theek hai.',
          'Aaj ka zyada tar allowance use hua; {saved} baaki.',
          'Limit ke paas, par andar. Kal naya reset 🌿',
        ],
        _ta: [
          'Innaikku: {spent} selavu, allowance-a vida {saved} kammi. Close, aanaa okay.',
          'Innaikku allowance perumbaalum use aachu; {saved} meedhi.',
          'Limit pakkathula, aanaa ulla dhaan. Naalaikku reset 🌿',
        ],
        _te: [
          'Ivvala: {spent} kharchu, allowance kante {saved} takkuva. Close, kaani okay.',
          'Ivvali allowance chaala varaku use ayindi; {saved} migilindi.',
          'Limit daggara, ainaa lopale. Repu reset 🌿',
        ],
      },
    },
    MessageKind.nightOver: {
      _sassy: {
        _en: [
          "Today ran {over} over. I'm a little dizzy 😵 Tomorrow we take it easy, deal?",
          '{spent} today, {over} past the line. No biggie, it gets spread out. Light day tomorrow? 🙃',
          'Bit of a splurge day, {over} over. Shake it off, fresh start tomorrow 💪',
        ],
        _hi: [
          'Aaj {over} zyada ho gaya. Sar thoda ghoom raha hai 😵 Kal aaram se, deal?',
          'Aaj {spent}, line se {over} upar. Koi nahi, aage adjust ho jayega. Kal halka din? 🙃',
          'Thoda splurge day, {over} upar. Jhatak do, kal fresh start 💪',
        ],
        _ta: [
          'Innaikku {over} jaasthi aayiduchu. Enakku konjam thala suthudhu 😵 Naalaikku easy-aa povom, deal?',
          'Innaikku {spent}, line-a {over} thaandiyaachu. Periya vishayam illa, adhu spread aayidum. Naalaikku light day? 🙃',
          'Konjam splurge day, {over} jaasthi. Thatti vittutu, naalaikku fresh start 💪',
        ],
        _te: [
          'Ivvala {over} ekkuva ayindi. Naaku konchem thala tirugutondi 😵 Repu easy ga veldam, deal?',
          'Ivvala {spent}, line kante {over} ekkuva. Pedda vishayam kaadu, adi spread avtundi. Repu light day? 🙃',
          'Konchem splurge day, {over} ekkuva. Dulupukondi, repu fresh start 💪',
        ],
      },
      _sweet: {
        _en: [
          "Today went {over} over, and that's okay 💛 The next days will balance it.",
          'You spent {spent} today. A little extra, nothing to worry about. Rest well 🌙',
          '{over} over today. Tomorrow is a gentle reset 🥰',
        ],
        _hi: [
          'Aaj {over} zyada hua, aur woh theek hai 💛 Aage ke din balance kar denge.',
          'Aaj {spent} kharch hue. Thoda extra, chinta mat karo. Achhe se aaram karo 🌙',
          'Aaj {over} upar. Kal ek pyaara sa reset 🥰',
        ],
        _ta: [
          'Innaikku {over} jaasthi, adhu paravaa illa 💛 Adutha naatkal balance pannidum.',
          'Innaikku {spent} selavu. Konjam extra, kavalai pada vendaam. Nalla rest edunga 🌙',
          'Innaikku {over} jaasthi. Naalaikku oru soft reset 🥰',
        ],
        _te: [
          'Ivvala {over} ekkuva, adi parledu 💛 Next rojulu balance chestayi.',
          'Ivvala {spent} kharchu. Konchem extra, worry avvakandi. Baaga rest teesukondi 🌙',
          'Ivvala {over} ekkuva. Repu oka soft reset 🥰',
        ],
      },
      _calm: {
        _en: [
          'Today: {spent} spent, {over} over. The coming days adjust a little.',
          "{over} above today's allowance. It's spread across the rest of the cycle.",
          'Over by {over}. One lighter day restores balance 🌿',
        ],
        _hi: [
          'Aaj: {spent} kharch, {over} zyada. Aage ke din thoda adjust honge.',
          'Aaj ke allowance se {over} upar. Yeh baaki cycle mein bant jayega.',
          '{over} zyada. Ek halka din balance wapas laayega 🌿',
        ],
        _ta: [
          'Innaikku: {spent} selavu, {over} jaasthi. Varra naatkal konjam adjust aagum.',
          'Innaikku allowance-a vida {over} jaasthi. Adhu meedhi cycle la pirinju pogum.',
          '{over} jaasthi. Oru light naal balance-a thirumba kondu varum 🌿',
        ],
        _te: [
          'Ivvala: {spent} kharchu, {over} ekkuva. Raboye rojulu konchem adjust avtayi.',
          'Ivvali allowance kante {over} ekkuva. Adi migilina cycle lo panchabadutundi.',
          '{over} ekkuva. Oka light roju balance ni malli testundi 🌿',
        ],
      },
    },
    MessageKind.goalReached: {
      _sassy: {
        _en: [
          '{goal}: DONE! Look at us go 🎉',
          "We did it! {goal} is fully funded. I'm doing a happy dance 💃",
          "Goal smashed: {goal}! Who's amazing? You're amazing 🎉",
        ],
        _hi: [
          '{goal}: HO GAYA! Kya baat hai 🎉',
          'Kar dikhaya! {goal} poora fund ho gaya. Mera happy dance chalu 💃',
          'Goal smash: {goal}! Kaun hai star? Aap 🎉',
        ],
        _ta: [
          '{goal}: MUDINJUDHU! Namma level-a paarunga 🎉',
          'Senjittom! {goal} full-aa fund aayiduchu. Naan happy dance aadaren 💃',
          'Goal smash: {goal}! Yaaru semma? Neenga dhaan semma 🎉',
        ],
        _te: [
          '{goal}: AYIPOYINDI! Mana range chudandi 🎉',
          'Chesesam! {goal} full ga fund ayipoyindi. Nenu happy dance chestunna 💃',
          'Goal smash: {goal}! Evaru keka? Meere keka 🎉',
        ],
      },
      _sweet: {
        _en: [
          "You reached {goal}! I'm so happy for you 💛",
          '{goal} is complete. You made it happen 🥰',
          'Goal reached: {goal}. Every little step got you here 🎉',
        ],
        _hi: [
          'Aapne {goal} poora kar liya! Main bahut khush hoon 💛',
          '{goal} complete. Aapne kar dikhaya 🥰',
          'Goal poora: {goal}. Har chhota kadam kaam aaya 🎉',
        ],
        _ta: [
          'Neenga {goal} reach panniteenga! Enakku romba santhosham 💛',
          '{goal} complete. Neenga saadhichiteenga 🥰',
          'Goal reached: {goal}. Ovvoru chinna adiyum ungala inga kondu vandhuchu 🎉',
        ],
        _te: [
          'Meeru {goal} reach ayyaru! Naaku chala santoshanga undi 💛',
          '{goal} complete. Meeru saadhincharu 🥰',
          'Goal reached: {goal}. Prati chinna adugu mimmalni ikkadiki teesukochindi 🎉',
        ],
      },
      _calm: {
        _en: [
          '{goal} is fully funded.',
          'Goal complete: {goal}. Patience paid off.',
          '{goal} reached. Well planned, well done 🌿',
        ],
        _hi: [
          '{goal} poora fund ho gaya.',
          'Goal complete: {goal}. Sabr ka phal.',
          '{goal} poora hua. Accha plan, accha kaam 🌿',
        ],
        _ta: [
          '{goal} full-aa fund aayiduchu.',
          'Goal complete: {goal}. Porumaikku palan kidaichiduchu.',
          '{goal} reach aayiduchu. Nalla plan, nalla velai 🌿',
        ],
        _te: [
          '{goal} poorthiga fund ayindi.',
          'Goal complete: {goal}. Opikaki phalitam dakkindi.',
          '{goal} reach ayindi. Manchi plan, manchi pani 🌿',
        ],
      },
    },
    // D13: no {goal}, always 🎁. Avoid words like "gift" that could hint
    // at (or literally be) the hidden goal's name.
    MessageKind.goalReachedSurprise: {
      _sassy: {
        _en: [
          'Psst... your secret 🎁 goal is complete! My lips are zipped 🤐',
          "Secret mission accomplished 🎁 I won't say a word 😏",
          'Your 🎁 is fully funded! Open the app to peek 🎉',
        ],
        _hi: [
          'Psst... aapka secret 🎁 goal poora! Mera muh band 🤐',
          'Secret mission complete 🎁 Raaz raaz hi rahega 😏',
          'Aapka 🎁 poora fund ho gaya! App khol ke dekho 🎉',
        ],
        _ta: [
          'Psst... unga secret 🎁 goal mudinjiduchu! En vaai zip 🤐',
          'Secret mission accomplished 🎁 Naan oru vaarthai kooda solla maatten 😏',
          'Unga 🎁 full-aa fund aayiduchu! App-a open panni paarunga 🎉',
        ],
        _te: [
          'Psst... mee secret 🎁 goal ayipoyindi! Naa noru zip 🤐',
          'Secret mission accomplished 🎁 Nenu okka maata kuda cheppanu 😏',
          'Mee 🎁 full ga fund ayindi! App open chesi chudandi 🎉',
        ],
      },
      _sweet: {
        _en: [
          'Your secret 🎁 goal is complete! I kept it safe for you 💛',
          '🎁 done! Your little secret is complete and safe 🥰',
          'Your hidden 🎁 goal is ready. Open the app to see 💛',
        ],
        _hi: [
          'Aapka secret 🎁 goal poora ho gaya! Maine sambhal ke rakha 💛',
          '🎁 ho gaya! Aapka chhota sa secret poora aur safe hai 🥰',
          'Aapka chhupa 🎁 goal ready hai. App khol ke dekhiye 💛',
        ],
        _ta: [
          'Unga secret 🎁 goal complete! Ungalukkaaga safe-aa vechirundhen 💛',
          '🎁 done! Unga chinna secret complete, safe-aa irukku 🥰',
          'Unga olichu vecha 🎁 goal ready. App open panni paarunga 💛',
        ],
        _te: [
          'Mee secret 🎁 goal complete! Meekosam safe ga daachaanu 💛',
          '🎁 done! Mee chinna secret complete, safe ga undi 🥰',
          'Mee daachina 🎁 goal ready. App open chesi chudandi 💛',
        ],
      },
      _calm: {
        _en: [
          'Your 🎁 goal is fully funded.',
          '🎁 complete. Details are inside the goal.',
          'Secret goal reached 🎁 Open it to see the details.',
        ],
        _hi: [
          'Aapka 🎁 goal poora fund ho gaya.',
          '🎁 complete. Details goal ke andar hain.',
          'Secret goal poora 🎁 Details ke liye goal kholiye.',
        ],
        _ta: [
          'Unga 🎁 goal full-aa fund aayiduchu.',
          '🎁 complete. Details goal-ukku ulla irukku.',
          'Secret goal reach aayiduchu 🎁 Details-ku adha open pannunga.',
        ],
        _te: [
          'Mee 🎁 goal poorthiga fund ayindi.',
          '🎁 complete. Details goal lopala unnayi.',
          'Secret goal reach ayindi 🎁 Details kosam daanni open cheyyandi.',
        ],
      },
    },
    MessageKind.goalProgress: {
      _sassy: {
        _en: [
          '{goal} is {percent}% there! Just {remaining} to go 🚀',
          "{percent}% of {goal} done. {remaining} more and it's ours 😎",
          'Look at {goal} grow: {percent}%! {remaining} left 💪',
        ],
        _hi: [
          '{goal} {percent}% ho gaya! Bas {remaining} aur 🚀',
          '{goal} ka {percent}% done. {remaining} aur, phir apna 😎',
          '{goal} badh raha hai: {percent}%! {remaining} baaki 💪',
        ],
        _ta: [
          '{goal} {percent}% aayiduchu! Innum {remaining} dhaan 🚀',
          '{goal} la {percent}% done. Innum {remaining}, apram adhu nammadhu 😎',
          '{goal} valarradha paarunga: {percent}%! {remaining} meedhi 💪',
        ],
        _te: [
          '{goal} {percent}% ayipoyindi! Inka {remaining} maatrame 🚀',
          '{goal} lo {percent}% done. Inka {remaining}, tarvata adi manade 😎',
          '{goal} perugutondi chudandi: {percent}%! {remaining} migilindi 💪',
        ],
      },
      _sweet: {
        _en: [
          '{goal} is {percent}% funded. Only {remaining} more 💛',
          "You're {percent}% of the way to {goal}. So proud 🥰",
          '{goal}: {percent}% done, {remaining} to go. Lovely progress 💛',
        ],
        _hi: [
          '{goal} {percent}% fund ho gaya. Bas {remaining} aur 💛',
          '{goal} tak {percent}% raasta poora. Bahut proud 🥰',
          '{goal}: {percent}% done, {remaining} baaki. Pyaari progress 💛',
        ],
        _ta: [
          '{goal} {percent}% fund aayiduchu. Innum {remaining} mattum 💛',
          '{goal}-ku {percent}% dhooram vandhaachu. Romba perumai 🥰',
          '{goal}: {percent}% done, innum {remaining}. Azhagaana progress 💛',
        ],
        _te: [
          '{goal} {percent}% fund ayindi. Inka {remaining} maatrame 💛',
          '{goal} ki {percent}% daari ayipoyindi. Chala garvam 🥰',
          '{goal}: {percent}% done, inka {remaining}. Chakkani progress 💛',
        ],
      },
      _calm: {
        _en: [
          '{goal}: {percent}% funded, {remaining} remaining.',
          '{goal} has reached {percent}%. {remaining} to go.',
          'Steady progress on {goal}: {percent}% 🌿',
        ],
        _hi: [
          '{goal}: {percent}% fund, {remaining} baaki.',
          '{goal} {percent}% tak pahunch gaya. {remaining} aur.',
          '{goal} pe steady progress: {percent}% 🌿',
        ],
        _ta: [
          '{goal}: {percent}% fund, {remaining} meedhi.',
          '{goal} {percent}% reach aayiduchu. Innum {remaining}.',
          '{goal} la steady progress: {percent}% 🌿',
        ],
        _te: [
          '{goal}: {percent}% fund, {remaining} migilindi.',
          '{goal} {percent}% ki cherindi. Inka {remaining}.',
          '{goal} lo steady progress: {percent}% 🌿',
        ],
      },
    },
    MessageKind.goalProgressSurprise: {
      _sassy: {
        _en: [
          'Your secret 🎁 is {percent}% there! {remaining} to go 🤫',
          '🎁 update: {percent}% done. My lips are zipped 🤐',
          '{percent}% of the 🎁 is funded. {remaining} more, shhh 😏',
        ],
        _hi: [
          'Aapka secret 🎁 {percent}% ho gaya! {remaining} aur 🤫',
          '🎁 update: {percent}% done. Mera muh band 🤐',
          '🎁 ka {percent}% fund ho gaya. {remaining} aur, shhh 😏',
        ],
        _ta: [
          'Unga secret 🎁 {percent}% aayiduchu! Innum {remaining} 🤫',
          '🎁 update: {percent}% done. En vaai zip 🤐',
          '🎁 {percent}% fund aayiduchu. Innum {remaining}, shhh 😏',
        ],
        _te: [
          'Mee secret 🎁 {percent}% ayipoyindi! Inka {remaining} 🤫',
          '🎁 update: {percent}% done. Naa noru zip 🤐',
          '🎁 {percent}% fund ayindi. Inka {remaining}, shhh 😏',
        ],
      },
      _sweet: {
        _en: [
          'Your secret 🎁 is {percent}% funded 💛',
          '🎁 is growing: {percent}%, {remaining} to go 🥰',
          "{percent}% there on your 🎁 goal. I'm keeping it safe 💛",
        ],
        _hi: [
          'Aapka secret 🎁 {percent}% fund ho gaya 💛',
          '🎁 badh raha hai: {percent}%, {remaining} baaki 🥰',
          '🎁 goal {percent}% tak. Sab safe hai 💛',
        ],
        _ta: [
          'Unga secret 🎁 {percent}% fund aayiduchu 💛',
          '🎁 valarndhuttu irukku: {percent}%, innum {remaining} 🥰',
          'Unga 🎁 goal {percent}% vandhaachu. Naan safe-aa paathukaren 💛',
        ],
        _te: [
          'Mee secret 🎁 {percent}% fund ayindi 💛',
          '🎁 perugutondi: {percent}%, inka {remaining} 🥰',
          'Mee 🎁 goal {percent}% ayindi. Nenu safe ga chuskuntunna 💛',
        ],
      },
      _calm: {
        _en: [
          '🎁 goal: {percent}% funded, {remaining} remaining.',
          'Your 🎁 has reached {percent}%.',
          'Steady progress on your 🎁: {percent}%.',
        ],
        _hi: [
          '🎁 goal: {percent}% fund, {remaining} baaki.',
          'Aapka 🎁 {percent}% tak pahuncha.',
          '🎁 pe steady progress: {percent}%.',
        ],
        _ta: [
          '🎁 goal: {percent}% fund, {remaining} meedhi.',
          'Unga 🎁 {percent}% reach aayiduchu.',
          'Unga 🎁 la steady progress: {percent}%.',
        ],
        _te: [
          '🎁 goal: {percent}% fund, {remaining} migilindi.',
          'Mee 🎁 {percent}% ki cherindi.',
          'Mee 🎁 lo steady progress: {percent}%.',
        ],
      },
    },
    MessageKind.zeroSpendDay: {
      _sassy: {
        _en: [
          "A no-spend day! I'm feeling so full I might burst 😌",
          'Zero-spend day in the bag. Iconic 🏆',
          'Not a rupee spent. Teach me your ways 😎',
        ],
        _hi: [
          'No-spend day! Main toh ekdum full 😌',
          'Zero-spend day pakka. Iconic 🏆',
          'Ek rupaya bhi nahi gaya. Mujhe bhi sikhao 😎',
        ],
        _ta: [
          'No-spend day! Naan vedikkira alavukku full 😌',
          'Zero-spend day pocket la. Iconic 🏆',
          'Oru rupaa kooda selavu illa. Enakkum konjam sollikudunga 😎',
        ],
        _te: [
          'No-spend day! Nenu pelipoye antha full 😌',
          'Zero-spend day jebulo. Iconic 🏆',
          'Okka rupaayi kuda kharchu kaaledu. Naaku kuda nerpinchandi 😎',
        ],
      },
      _sweet: {
        _en: [
          "A whole no-spend day. You're amazing 💛",
          "Zero spending today. That's a beautiful win 🥰",
          "You kept every rupee today. I'm so proud 💛",
        ],
        _hi: [
          'Poora no-spend day. Aap kamaal ho 💛',
          'Aaj zero kharcha. Kitni pyaari jeet 🥰',
          'Aaj har rupaya bacha liya. Bahut proud 💛',
        ],
        _ta: [
          'Muzhu no-spend day. Neenga vera level 💛',
          'Innaikku zero selavu. Azhagaana win 🥰',
          'Innaikku ovvoru rupaayum kaapathiteenga. Romba perumai 💛',
        ],
        _te: [
          'Roju motham no-spend. Meeru keka 💛',
          'Ivvala zero kharchu. Andamaina win 🥰',
          'Ivvala prati rupaayi kaapadaaru. Chala garvanga undi 💛',
        ],
      },
      _calm: {
        _en: [
          'A zero-spend day. The cycle gets a little stronger.',
          'No spending today. Quietly excellent.',
          'Zero-spend day complete 🌿',
        ],
        _hi: [
          'Zero-spend day. Cycle thoda aur mazboot.',
          'Aaj koi kharch nahi. Shaant aur behtareen.',
          'Zero-spend day complete 🌿',
        ],
        _ta: [
          'Zero-spend day. Cycle konjam strong aagudhu.',
          'Innaikku selavu illa. Amaidhiyaa, arumaiyaa.',
          'Zero-spend day mudinjudhu 🌿',
        ],
        _te: [
          'Zero-spend day. Cycle konchem strong avtundi.',
          'Ivvala kharchu ledu. Nishabdanga, adbhutanga.',
          'Zero-spend day poorthi ayindi 🌿',
        ],
      },
    },
    MessageKind.streakMilestone: {
      _sassy: {
        _en: [
          '{days} days on a roll! Who even are you?! 🔥',
          "{days}-day streak! I'm getting used to this luxury 😎",
          "Streak alert: {days} days strong. Don't stop now 🔥",
        ],
        _hi: [
          '{days} din se full form mein! Kaun ho aap?! 🔥',
          '{days} din ki streak! Mujhe aadat ho rahi hai 😎',
          'Streak alert: {days} din. Ab rukna nahi 🔥',
        ],
        _ta: [
          '{days} naal non-stop! Neenga yaarunga?! 🔥',
          '{days} naal streak! Indha luxury enakku pazhagiduchu 😎',
          'Streak alert: {days} naal strong. Ippo nirutha vendaam 🔥',
        ],
        _te: [
          '{days} rojulu non-stop! Asalu meeru evaru?! 🔥',
          '{days} rojula streak! Ee luxury naaku alavaatu aipotondi 😎',
          'Streak alert: {days} rojulu strong. Ippudu aapakandi 🔥',
        ],
      },
      _sweet: {
        _en: [
          "{days} days in a row! You're doing so well 💛",
          "A {days}-day streak. I'm cheering for you 🥰",
          '{days} days strong. Every one of them counts 💛',
        ],
        _hi: [
          'Lagatar {days} din! Bahut accha kar rahe ho 💛',
          '{days} din ki streak. Taaliyan aapke liye 🥰',
          '{days} din se strong. Har din count karta hai 💛',
        ],
        _ta: [
          'Thodarndhu {days} naal! Romba nalla panreenga 💛',
          '{days} naal streak. Ungalukkaaga naan clap panren 🥰',
          '{days} naal strong. Ovvoru naalum mukkiyam 💛',
        ],
        _te: [
          'Varusaga {days} rojulu! Chala baaga chestunnaru 💛',
          '{days} rojula streak. Meekosam nenu chappatlu kodutunna 🥰',
          '{days} rojulu strong. Prati roju mukhyame 💛',
        ],
      },
      _calm: {
        _en: [
          '{days}-day streak. Consistency builds freedom.',
          '{days} days in a row. Well done.',
          'Streak: {days} days 🌿',
        ],
        _hi: [
          '{days} din ki streak. Consistency se azaadi.',
          'Lagatar {days} din. Shabash.',
          'Streak: {days} din 🌿',
        ],
        _ta: [
          '{days} naal streak. Consistency dhaan sudhandhiram.',
          'Thodarndhu {days} naal. Nalla panneenga.',
          'Streak: {days} naal 🌿',
        ],
        _te: [
          '{days} rojula streak. Consistency ne swatantryam.',
          'Varusaga {days} rojulu. Baaga chesaru.',
          'Streak: {days} rojulu 🌿',
        ],
      },
    },
    // D4: month-end leftover ceremony; always ask where it goes.
    MessageKind.leftover: {
      _sassy: {
        _en: [
          "Month's done and {amount} is left over! Savings, a goal, or a little treat? 😏",
          'Leftover ceremony! {amount} survived the month 🎉 Where shall it go?',
          '{amount} extra at the end of the cycle. Not bad at all 😎 Pick its new home.',
        ],
        _hi: [
          'Mahina khatam aur {amount} bach gaye! Savings, goal, ya chhota treat? 😏',
          'Leftover ceremony! {amount} ne poora mahina survive kiya 🎉 Kahan bhejein?',
          'Cycle ke end mein {amount} extra. Kya baat 😎 Naya ghar chuno.',
        ],
        _ta: [
          'Maasam mudinjudhu, {amount} meedhi! Savings-aa, goal-aa, illa chinna treat-aa? 😏',
          'Leftover function! {amount} maasam full-aa survive pannidhu 🎉 Enga anuppalaam?',
          'Cycle mudivula {amount} extra. Semma 😎 Adhukku pudhu veedu choose pannunga.',
        ],
        _te: [
          'Nela ayipoyindi, {amount} migilindi! Savings aa, goal aa, leka chinna treat aa? 😏',
          'Leftover function! {amount} nela antha survive ayindi 🎉 Ekkadiki pampudam?',
          'Cycle chivarilo {amount} extra. Keka 😎 Daaniki kotha illu choose cheyyandi.',
        ],
      },
      _sweet: {
        _en: [
          'You finished the cycle with {amount} to spare 💛 Where would you like it to go?',
          "{amount} left over! That's your care showing 🥰",
          'A little present from past you: {amount}. Save it or enjoy it? 💛',
        ],
        _hi: [
          'Cycle {amount} bacha ke khatam hua 💛 Inhe kahan rakhna hai?',
          '{amount} bache! Aapki samajhdaari dikh rahi hai 🥰',
          'Pichhle aap se ek tohfa: {amount}. Bachaayein ya enjoy karein? 💛',
        ],
        _ta: [
          '{amount} meedhi vechu cycle-a mudichiteenga 💛 Idhu enga poganum?',
          '{amount} meedhi! Unga akkarai theriyudhu 🥰',
          'Pazhaiya ungakitta irundhu oru chinna surprise: {amount}. Save pannalaamaa, enjoy pannalaamaa? 💛',
        ],
        _te: [
          '{amount} migilchi cycle mugincharu 💛 Idi ekkadiki vellali?',
          '{amount} migilindi! Mee shraddha kanipistondi 🥰',
          'Paata meeru icchina chinna surprise: {amount}. Save cheddama, enjoy cheddama? 💛',
        ],
      },
      _calm: {
        _en: [
          'Cycle complete with {amount} left. Choose: savings, a goal, or spend.',
          '{amount} remains from this cycle. Give it a purpose.',
          '{amount} left over. A good foundation for next month 🌿',
        ],
        _hi: [
          'Cycle complete, {amount} baaki. Chuniye: savings, goal ya kharcha.',
          'Is cycle se {amount} bache. Inhe ek maksad dijiye.',
          '{amount} bache. Agle mahine ki acchi neev 🌿',
        ],
        _ta: [
          'Cycle complete, {amount} meedhi. Choose pannunga: savings, goal, illa selavu.',
          'Indha cycle la {amount} meedhi. Adhukku oru purpose kudunga.',
          '{amount} meedhi. Adutha maasathukku nalla adithalam 🌿',
        ],
        _te: [
          'Cycle complete, {amount} migilindi. Choose cheyyandi: savings, goal, leka kharchu.',
          'Ee cycle lo {amount} migilindi. Daaniki oka purpose ivvandi.',
          '{amount} migilindi. Vachhe nelaki manchi punaadi 🌿',
        ],
      },
    },
    MessageKind.inactive: {
      _sassy: {
        _en: [
          "Hey stranger! {days} days without you. I've been counting 🥺",
          '{days} days?! I thought you forgot me 😢 Got any spends to log?',
          "Knock knock! It's me, your purse. {days} days is too long 🥺",
        ],
        _hi: [
          'Arre stranger! {days} din ho gaye, intezaar mein hoon 🥺',
          '{days} din?! Laga bhool gaye mujhe 😢 Kuch kharche log karne hain?',
          'Knock knock! Main hoon, aapka purse. {days} din bahut zyada hain 🥺',
        ],
        _ta: [
          'Hey stranger! Neenga illaama {days} naal. Naan ennikittu dhaan irundhen 🥺',
          '{days} naal-aa?! Ennai marandhuteengalo-nu nenachen 😢 Log panna selavu edhaavadhu irukkaa?',
          'Knock knock! Naan dhaan, unga purse. {days} naal romba jaasthi 🥺',
        ],
        _te: [
          'Hey stranger! Meeru lekunda {days} rojulu. Nenu lekka pedutune unnanu 🥺',
          '{days} rojulaa?! Nannu marchipoyaremo anukunna 😢 Log cheyyadaniki emaina kharchulu unnaya?',
          'Knock knock! Nene, mee purse. {days} rojulu chala ekkuva 🥺',
        ],
      },
      _sweet: {
        _en: [
          "I missed you! It's been {days} days 💛 Shall we catch up?",
          "{days} days apart. Welcome back whenever you're ready 🥰",
          'Hi! Just checking in after {days} days 💛',
        ],
        _hi: [
          'Aapki yaad aayi! {days} din ho gaye 💛 Milte hain?',
          '{days} din door rahe. Jab mann ho, wapas aa jaana 🥰',
          'Hi! {days} din baad bas haal poochh rahe hain 💛',
        ],
        _ta: [
          'Unga nyabagam vandhuchu! {days} naal aachu 💛 Catch up pannalaamaa?',
          '{days} naal pirinji irundhom. Eppo ready-o, appo vaanga 🥰',
          'Hi! {days} naal kazhichu summa eppadi irukeenga-nu kekkaren 💛',
        ],
        _te: [
          'Mimmalni miss ayyanu! {days} rojulu ayindi 💛 Catch up cheddama?',
          '{days} rojulu dooranga unnam. Eppudu ready aite appudu randi 🥰',
          'Hi! {days} rojula tarvata ela unnaro adugutunna 💛',
        ],
      },
      _calm: {
        _en: [
          "It's been {days} days. A quick check-in keeps the numbers right.",
          '{days} days since we last spoke. Anything to add?',
          'Welcome back when you can. {days} days to catch up, a minute is enough 🌿',
        ],
        _hi: [
          '{days} din ho gaye. Ek chhota check-in numbers sahi rakhta hai.',
          'Pichhli baar se {days} din. Kuch add karna hai?',
          'Jab samay ho, wapas aaiye. {days} din ka catch-up, ek minute kaafi hai 🌿',
        ],
        _ta: [
          '{days} naal aachu. Oru quick check-in numbers-a correct-aa vechikkum.',
          'Kadaisiyaa pesi {days} naal aachu. Edhaavadhu add pannanumaa?',
          'Mudiyumbodhu vaanga. {days} naal catch-up, oru nimisham podhum 🌿',
        ],
        _te: [
          '{days} rojulu ayindi. Oka quick check-in numbers ni correct ga unchutundi.',
          'Chivariga maatladi {days} rojulu ayindi. Emaina add cheyyala?',
          'Veelainappudu randi. {days} rojula catch-up, oka nimisham chaalu 🌿',
        ],
      },
    },
    MessageKind.lowCash: {
      _sassy: {
        _en: [
          'Psst, only {cash} cash left in the wallet. ATM run soon? 🏧',
          'Cash check: {cash}. Running on fumes, boss 😅',
          'Your cash pocket is down to {cash}. Maybe grab some before the chaiwala? ☕',
        ],
        _hi: [
          'Psst, wallet mein sirf {cash} cash. ATM chalein? 🏧',
          'Cash check: {cash}. Bas khinch rahe hain boss 😅',
          'Cash pocket {cash} pe aa gaya. Chaiwale se pehle thoda nikaal lo ☕',
        ],
        _ta: [
          'Psst, wallet la {cash} cash dhaan irukku. ATM pogalaamaa? 🏧',
          'Cash check: {cash}. Reserve la dhaan oduthu, boss 😅',
          'Unga cash pocket {cash}-ku vandhuduchu. Tea kadai-ku munnaadi konjam edukkalaamaa? ☕',
        ],
        _te: [
          'Psst, wallet lo {cash} cash maatrame undi. ATM ki veldama? 🏧',
          'Cash check: {cash}. Reserve meeda nadustondi, boss 😅',
          'Mee cash pocket {cash} ki vachindi. Chai bandi mundu konchem teesukundama? ☕',
        ],
      },
      _sweet: {
        _en: [
          'Just a heads-up: {cash} cash left 💛 You might want to withdraw a little.',
          'Your cash is down to {cash}. Plan a quick ATM stop? 🥰',
          "Only {cash} in cash now. Just a nudge so you're never stuck 💛",
        ],
        _hi: [
          'Bas batana tha: {cash} cash bacha hai 💛 Thoda nikaal lena.',
          'Cash {cash} reh gaya. ATM ka chhota sa stop? 🥰',
          'Abhi sirf {cash} cash. Yaad dila rahe hain taaki aap kahin atko nahi 💛',
        ],
        _ta: [
          'Summa solren: {cash} cash dhaan meedhi 💛 Konjam edukkalaam.',
          'Cash {cash}-ku kurainjiduchu. Oru chinna ATM stop plan pannalaamaa? 🥰',
          'Ippo {cash} cash dhaan. Neenga engaiyum stuck aaga koodaadhu-nu dhaan solren 💛',
        ],
        _te: [
          'Oorike chepthunna: {cash} cash maatrame undi 💛 Konchem draw cheskondi.',
          'Cash {cash} ki taggindi. Oka chinna ATM stop plan cheddama? 🥰',
          'Ippudu {cash} cash maatrame. Meeru ekkada stuck avvakudadani chepthunna 💛',
        ],
      },
      _calm: {
        _en: [
          'Cash balance: {cash}. Consider withdrawing if you need cash soon.',
          '{cash} cash remaining.',
          'Low on cash: {cash}. Digital payments still work fine 🌿',
        ],
        _hi: [
          'Cash balance: {cash}. Zaroorat ho toh nikaal lijiye.',
          '{cash} cash baaki.',
          'Cash kam hai: {cash}. Digital payment chal jayega 🌿',
        ],
        _ta: [
          'Cash balance: {cash}. Seekiram cash venumnaa edunga.',
          '{cash} cash meedhi.',
          'Cash kammi: {cash}. Digital payment nalla dhaan velai seyyum 🌿',
        ],
        _te: [
          'Cash balance: {cash}. Twaraga cash kaavali ante teeskondi.',
          '{cash} cash migilindi.',
          'Cash takkuva: {cash}. Digital payments baagane pani chestayi 🌿',
        ],
      },
    },
    // A-03: a fixed cost above its max. Gentle, no blame: bills move.
    MessageKind.fixedCostExceeded: {
      _sassy: {
        _en: [
          '{cost} came in {excess} higher than usual 😬 Trimmed it from your free money, all sorted.',
          'Plot twist: {cost} asked for {excess} extra. Handled it, the daily number adjusts 😏',
          '{cost} went {excess} over the max. No stress, the plan already absorbed it 😎',
        ],
        _hi: [
          '{cost} is baar {excess} zyada aaya 😬 Free money se adjust kar diya, sab set.',
          'Twist: {cost} ne {excess} extra maange. Handle ho gaya, daily number adjust hoga 😏',
          '{cost} max se {excess} upar gaya. Tension nahi, plan ne sambhaal liya 😎',
        ],
        _ta: [
          '{cost} vazhakkatha vida {excess} jaasthi vandhuchu 😬 Free money la irundhu adjust panniten, ellaam set.',
          'Plot twist: {cost} {excess} extra kettuchu. Handle panniten, daily number adjust aagum 😏',
          '{cost} max-a vida {excess} thaandiduchu. Tension venaam, plan already paathukichu 😎',
        ],
        _te: [
          '{cost} maamool kante {excess} ekkuva vachindi 😬 Free money nundi adjust chesanu, antha set.',
          'Plot twist: {cost} {excess} extra adigindi. Handle chesanu, daily number adjust avtundi 😏',
          '{cost} max kante {excess} daatindi. Tension vaddu, plan already chuskundi 😎',
        ],
      },
      _sweet: {
        _en: [
          '{cost} was {excess} more this time 💛 It is covered; your daily amount just shifts a little.',
          'Heads-up: {cost} needed {excess} extra. All taken care of 🥰',
          '{cost} came in {excess} above the usual. These things happen, and you are still on track 💛',
        ],
        _hi: [
          '{cost} is baar {excess} zyada tha 💛 Cover ho gaya, daily amount thoda sa badlega.',
          'Bas batana tha: {cost} ko {excess} extra chahiye tha. Sab sambhal gaya 🥰',
          '{cost} usual se {excess} upar aaya. Aisa hota hai, aap ab bhi track pe ho 💛',
        ],
        _ta: [
          'Indha thadavai {cost} {excess} jaasthi 💛 Cover aayiduchu; unga daily amount konjam maarum.',
          'Oru info: {cost}-ku {excess} extra thevai pattuchu. Ellaam paathukiten 🥰',
          '{cost} vazhakkatha vida {excess} mela vandhuchu. Ippadi nadakkum, neenga innum track la dhaan irukeenga 💛',
        ],
        _te: [
          'Ee saari {cost} {excess} ekkuva 💛 Cover ayindi; mee daily amount konchem maarutundi.',
          'Oka info: {cost} ki {excess} extra kaavalsi vachindi. Antha chuskunna 🥰',
          '{cost} maamool kante {excess} ekkuva vachindi. Ilaa jarugutundi, meeru inka track lone unnaru 💛',
        ],
      },
      _calm: {
        _en: [
          '{cost} was {excess} above its maximum. The excess came from free money.',
          '{cost}: {excess} over the usual. Daily allowance updated.',
          '{cost} exceeded its max by {excess}. You may want to raise its max 🌿',
        ],
        _hi: [
          '{cost} max se {excess} upar tha. Extra free money se gaya.',
          '{cost}: usual se {excess} zyada. Daily allowance update ho gaya.',
          '{cost} max se {excess} zyada aaya. Iska max badhana chahein toh badha lijiye 🌿',
        ],
        _ta: [
          '{cost} adhoda max-a vida {excess} jaasthi. Andha extra free money la irundhu pochu.',
          '{cost}: vazhakkatha vida {excess} jaasthi. Daily allowance update aayiduchu.',
          '{cost} max-a {excess} thaandiduchu. Venumnaa adhoda max-a koottikonga 🌿',
        ],
        _te: [
          '{cost} daani max kante {excess} ekkuva. Aa extra free money nundi vellindi.',
          '{cost}: maamool kante {excess} ekkuva. Daily allowance update ayindi.',
          '{cost} max ni {excess} daatindi. Kaavalante daani max penchukondi 🌿',
        ],
      },
    },
    // A-18, A-25: unused goal money is free again; always ask where it goes.
    MessageKind.goalSurplus: {
      _sassy: {
        _en: [
          '{goal} done and {amount} left over! Savings, another goal, or a treat? 😏',
          'Look who came in under budget: {goal} saved {amount} 🎉 Where to now?',
          '{amount} back from {goal}. Pick its next job 😎',
        ],
        _hi: [
          '{goal} ho gaya aur {amount} bach gaye! Savings, doosra goal, ya treat? 😏',
          'Budget se kam mein {goal} ho gaya, {amount} bache 🎉 Ab kahan bhejein?',
          '{goal} se {amount} wapas aaye. Inka agla kaam chuno 😎',
        ],
        _ta: [
          '{goal} mudinjudhu, {amount} meedhi! Savings-aa, innoru goal-aa, illa treat-aa? 😏',
          'Budget-ukulla mudinja {goal}, {amount} save aachu 🎉 Ippo enga anuppalaam?',
          '{goal} la irundhu {amount} thirumba vandhuchu. Adhoda adutha velai-a choose pannunga 😎',
        ],
        _te: [
          '{goal} ayipoyindi, {amount} migilindi! Savings aa, inko goal aa, leka treat aa? 😏',
          'Budget lopale ayina {goal}, {amount} save ayindi 🎉 Ippudu ekkadiki pampudam?',
          '{goal} nundi {amount} tirigi vachindi. Daani next pani choose cheyyandi 😎',
        ],
      },
      _sweet: {
        _en: [
          '{goal} is wrapped up with {amount} to spare 💛 Where would you like it to go?',
          'You kept {goal} under budget: {amount} is free again 🥰',
          '{amount} came back from {goal}. Save it or enjoy it, your call 💛',
        ],
        _hi: [
          '{goal} poora hua aur {amount} bache 💛 Inhe kahan rakhna hai?',
          'Aapne {goal} budget mein rakha: {amount} phir se free hain 🥰',
          '{goal} se {amount} wapas aaye. Bachaayein ya enjoy karein, aapki marzi 💛',
        ],
        _ta: [
          '{goal} mudinjudhu, {amount} meedhi 💛 Idhu enga poganum?',
          '{goal}-a budget-ukulla vechiteenga: {amount} thirumba free 🥰',
          '{goal} la irundhu {amount} thirumba vandhuchu. Save-aa enjoy-aa, unga istam 💛',
        ],
        _te: [
          '{goal} poorthi ayindi, {amount} migilindi 💛 Idi ekkadiki vellali?',
          '{goal} ni budget lopale unchaaru: {amount} malli free 🥰',
          '{goal} nundi {amount} tirigi vachindi. Save aa enjoy aa, mee ishtam 💛',
        ],
      },
      _calm: {
        _en: [
          '{goal}: {amount} unused. Choose: savings, a goal, or spend.',
          '{amount} from {goal} is free money again. Give it a purpose.',
          '{goal} finished under target by {amount} 🌿',
        ],
        _hi: [
          '{goal}: {amount} use nahi hue. Chuniye: savings, goal ya kharcha.',
          '{goal} ke {amount} phir se free money hain. Inhe ek maksad dijiye.',
          '{goal} target se {amount} kam mein poora hua 🌿',
        ],
        _ta: [
          '{goal}: {amount} use aagala. Choose pannunga: savings, goal, illa selavu.',
          '{goal} oda {amount} thirumba free money. Adhukku oru purpose kudunga.',
          '{goal} target-a vida {amount} kammi-aa mudinjudhu 🌿',
        ],
        _te: [
          '{goal}: {amount} use kaaledu. Choose cheyyandi: savings, goal, leka kharchu.',
          '{goal} lo {amount} malli free money. Daaniki oka purpose ivvandi.',
          '{goal} target kante {amount} takkuva lo poorthi ayindi 🌿',
        ],
      },
    },
    // A-23, A-24: reserve went up. Explain, never alarm.
    MessageKind.reserveUp: {
      _sassy: {
        _en: [
          '{goal} now needs {to} a cycle instead of {from}. Still doable, just a bit tighter 😏',
          'Quick update: {goal} went from {from} to {to} per cycle. We catch up together 💪',
          '{goal} asks for {to} each cycle now (was {from}). Small stretch, big payoff 😎',
        ],
        _hi: [
          '{goal} ko ab har cycle {from} ki jagah {to} chahiye. Ho jayega, bas thoda tight 😏',
          'Update: {goal} {from} se {to} per cycle ho gaya. Saath mein catch up karenge 💪',
          '{goal} ab har cycle {to} maangta hai ({from} tha). Thoda stretch, bada fayda 😎',
        ],
        _ta: [
          '{goal}-ku ippo cycle-ku {from} illa, {to} venum. Mudiyum, konjam tight-aa irukkum 😏',
          'Quick update: {goal} cycle-ku {from} la irundhu {to} aayiduchu. Serndhu catch up pannalaam 💪',
          '{goal} ippo ovvoru cycle-um {to} kekkudhu ({from} irundhuchu). Chinna stretch, periya payan 😎',
        ],
        _te: [
          '{goal} ki ippudu cycle ki {from} kaadu, {to} kaavali. Avtundi, konchem tight ga untundi 😏',
          'Quick update: {goal} cycle ki {from} nundi {to} ayindi. Kalisi catch up cheddam 💪',
          '{goal} ippudu prati cycle {to} adugutondi ({from} undedi). Chinna stretch, pedda laabham 😎',
        ],
      },
      _sweet: {
        _en: [
          '{goal} now sets aside {to} each cycle instead of {from} 💛 So it still arrives on time.',
          'A small change: {goal} goes from {from} to {to} per cycle. You have got this 🥰',
          'To keep {goal} on its date, it now takes {to} a cycle (was {from}) 💛',
        ],
        _hi: [
          '{goal} ab har cycle {from} ki jagah {to} rakhega 💛 Taaki time pe pahunch sake.',
          'Chhota sa badlav: {goal} {from} se {to} per cycle. Aap kar loge 🥰',
          '{goal} ko date pe rakhne ke liye ab har cycle {to} ({from} tha) 💛',
        ],
        _ta: [
          '{goal} ippo ovvoru cycle-um {from}-ku badhila {to} othukkum 💛 Appo dhaan time-ku varum.',
          'Chinna maatram: {goal} cycle-ku {from} la irundhu {to}. Ungalaala mudiyum 🥰',
          '{goal} date-la varanum-naa, ippo cycle-ku {to} ({from} irundhuchu) 💛',
        ],
        _te: [
          '{goal} ippudu prati cycle {from} ki badulu {to} pakkana pedutundi 💛 Appude time ki vastundi.',
          'Chinna maarpu: {goal} cycle ki {from} nundi {to}. Meeru cheyagalaru 🥰',
          '{goal} date ki raavalante, ippudu cycle ki {to} ({from} undedi) 💛',
        ],
      },
      _calm: {
        _en: [
          '{goal} reserve: {from} → {to} per cycle, to stay on its date.',
          '{goal} now reserves {to} each cycle (was {from}).',
          '{goal} per-cycle amount rose from {from} to {to} 🌿',
        ],
        _hi: [
          '{goal} reserve: {from} → {to} per cycle, date pe rehne ke liye.',
          '{goal} ab har cycle {to} reserve karta hai ({from} tha).',
          '{goal} ka per-cycle amount {from} se {to} hua 🌿',
        ],
        _ta: [
          '{goal} reserve: {from} → {to} per cycle, date-la irukka.',
          '{goal} ippo ovvoru cycle-um {to} reserve pannudhu ({from} irundhuchu).',
          '{goal} per-cycle amount {from} la irundhu {to}-ku yeriduchu 🌿',
        ],
        _te: [
          '{goal} reserve: {from} → {to} per cycle, date ki undadaniki.',
          '{goal} ippudu prati cycle {to} reserve chestundi ({from} undedi).',
          '{goal} per-cycle amount {from} nundi {to} ki perigindi 🌿',
        ],
      },
    },
    MessageKind.reserveDown: {
      _sassy: {
        _en: [
          'Good news: {goal} only needs {to} a cycle now, down from {from} 😎',
          '{goal} got lighter: {from} → {to} per cycle. More breathing room 🎉',
          'You are ahead! {goal} drops to {to} a cycle (was {from}) 😏',
        ],
        _hi: [
          'Achhi khabar: {goal} ko ab har cycle sirf {to} chahiye, {from} se kam 😎',
          '{goal} halka hua: {from} → {to} per cycle. Thodi aur jagah 🎉',
          'Aap aage ho! {goal} ab {to} per cycle ({from} tha) 😏',
        ],
        _ta: [
          'Good news: {goal}-ku ippo cycle-ku {to} podhum, {from} illa 😎',
          '{goal} light aayiduchu: {from} → {to} per cycle. Konjam free-aa moochu vidalaam 🎉',
          'Neenga munnaadi irukeenga! {goal} cycle-ku {to}-ku kurainjiduchu ({from} irundhuchu) 😏',
        ],
        _te: [
          'Good news: {goal} ki ippudu cycle ki {to} chaalu, {from} kaadu 😎',
          '{goal} light ayindi: {from} → {to} per cycle. Konchem free ga oopiri teesukovachu 🎉',
          'Meeru mundunnaru! {goal} cycle ki {to} ki taggindi ({from} undedi) 😏',
        ],
      },
      _sweet: {
        _en: [
          '{goal} now needs just {to} each cycle instead of {from} 💛',
          'Lovely: {goal} went down from {from} to {to} per cycle 🥰',
          'Your progress paid off. {goal} takes {to} a cycle now (was {from}) 💛',
        ],
        _hi: [
          '{goal} ko ab har cycle sirf {to} chahiye, {from} nahi 💛',
          'Badhiya: {goal} {from} se {to} per cycle ho gaya 🥰',
          'Aapki progress ka fayda: {goal} ab {to} per cycle ({from} tha) 💛',
        ],
        _ta: [
          '{goal}-ku ippo ovvoru cycle-um {from} illa, {to} mattum podhum 💛',
          'Super: {goal} cycle-ku {from} la irundhu {to}-ku kurainjiduchu 🥰',
          'Unga progress-ku palan kidaichiduchu. {goal} ippo cycle-ku {to} ({from} irundhuchu) 💛',
        ],
        _te: [
          '{goal} ki ippudu prati cycle {from} kaadu, {to} chaalu 💛',
          'Super: {goal} cycle ki {from} nundi {to} ki taggindi 🥰',
          'Mee progress ki phalitam dakkindi. {goal} ippudu cycle ki {to} ({from} undedi) 💛',
        ],
      },
      _calm: {
        _en: [
          '{goal} reserve: {from} → {to} per cycle.',
          '{goal} now reserves {to} each cycle (was {from}).',
          '{goal} per-cycle amount fell from {from} to {to} 🌿',
        ],
        _hi: [
          '{goal} reserve: {from} → {to} per cycle.',
          '{goal} ab har cycle {to} reserve karta hai ({from} tha).',
          '{goal} ka per-cycle amount {from} se {to} hua 🌿',
        ],
        _ta: [
          '{goal} reserve: {from} → {to}, ovvoru cycle-um.',
          '{goal} ippo ovvoru cycle-um {to} reserve pannudhu ({from} irundhuchu).',
          '{goal} per-cycle amount {from} la irundhu {to}-ku kurainjudhu 🌿',
        ],
        _te: [
          '{goal} reserve: {from} → {to}, prati cycle.',
          '{goal} ippudu prati cycle {to} reserve chestundi ({from} undedi).',
          '{goal} per-cycle amount {from} nundi {to} ki taggindi 🌿',
        ],
      },
    },
    // A-24: can't be fully funded by its date. Always offer options.
    MessageKind.goalUnrealistic: {
      _sassy: {
        _en: [
          '{goal} needs {needed} a cycle and we are {short} short. Lower the amount, move the date, or shift money? 🤔',
          'Real talk: {goal} is {short} a cycle out of reach. Pick a fix: smaller target, later date, or move money 😏',
          '{goal} wants {needed} each cycle; {short} is missing. Want a later date? 🤔',
        ],
        _hi: [
          '{goal} ko har cycle {needed} chahiye, {short} kam pad rahe hain. Amount kam, date aage, ya paisa shift? 🤔',
          'Seedhi baat: {goal} har cycle {short} se door hai. Fix chuno: chhota target, aage ki date, ya paisa move 😏',
          '{goal} har cycle {needed} maangta hai; {short} kam hai. Date thodi aage karein? 🤔',
        ],
        _ta: [
          '{goal}-ku cycle-ku {needed} venum, {short} kammi-aa irukku. Amount-a kuraikkalaamaa, date-a thallalaamaa, illa kaasa shift pannalaamaa? 🤔',
          'Straight-aa solren: {goal} cycle-ku {short} dhooram. Oru fix choose pannunga: chinna target, late date, illa kaasu move 😏',
          '{goal} ovvoru cycle-um {needed} kekkudhu; {short} kammi. Date-a konjam thallalaamaa? 🤔',
        ],
        _te: [
          '{goal} ki cycle ki {needed} kaavali, {short} takkuva padutondi. Amount taggiddama, date jarupudama, leka dabbulu shift cheddama? 🤔',
          'Straight ga cheptunna: {goal} cycle ki {short} dooram lo undi. Oka fix choose cheyyandi: chinna target, late date, leka dabbulu move 😏',
          '{goal} prati cycle {needed} adugutondi; {short} takkuva. Date konchem jarupudama? 🤔',
        ],
      },
      _sweet: {
        _en: [
          '{goal} needs {needed} a cycle, and {short} of it is not there yet 💛 A later date or a smaller amount could help.',
          'Let us make {goal} work: it is {short} short each cycle. Shall we adjust the date? 🥰',
          '{goal} is a stretch right now ({short} short per cycle) 💛 We can lower it, move the date, or move some money.',
        ],
        _hi: [
          '{goal} ko har cycle {needed} chahiye, abhi {short} kam hain 💛 Date aage ya amount kam karne se madad milegi.',
          'Chaliye {goal} ko possible banate hain: har cycle {short} kam hai. Date adjust karein? 🥰',
          '{goal} abhi thoda mushkil hai (har cycle {short} kam) 💛 Amount kam, date aage, ya kuch paisa move kar sakte hain.',
        ],
        _ta: [
          '{goal}-ku cycle-ku {needed} venum, adhula {short} innum illa 💛 Date-a thalli vechaa illa amount-a kuraichaa help aagum.',
          '{goal}-a nadathi kaattalaam: ovvoru cycle-um {short} kammi. Date-a adjust pannalaamaa? 🥰',
          '{goal} ippo konjam kashtam (cycle-ku {short} kammi) 💛 Amount kuraikkalaam, date thallalaam, illa konjam kaasu move pannalaam.',
        ],
        _te: [
          '{goal} ki cycle ki {needed} kaavali, andulo {short} inka ledu 💛 Date jaripinaa leka amount tagginchinaa help avtundi.',
          '{goal} ni work ayyela cheddam: prati cycle {short} takkuva. Date adjust cheddama? 🥰',
          '{goal} ippudu konchem kashtam (cycle ki {short} takkuva) 💛 Amount taggiddam, date jarupudam, leka konchem dabbulu move cheddam.',
        ],
      },
      _calm: {
        _en: [
          '{goal} needs {needed} per cycle; {short} is uncovered. Options: lower the target, move the date, or move money.',
          '{goal} is {short} short per cycle. Consider a later date 🌿',
          '{goal}: {needed} needed per cycle, {short} not available. Adjust to keep it realistic.',
        ],
        _hi: [
          '{goal} ko har cycle {needed} chahiye; {short} cover nahi. Options: target kam, date aage, ya paisa move.',
          '{goal} har cycle {short} kam hai. Date aage karne ka sochiye 🌿',
          '{goal}: har cycle {needed} chahiye, {short} available nahi. Realistic rakhne ke liye adjust kijiye.',
        ],
        _ta: [
          '{goal}-ku cycle-ku {needed} venum; {short} cover aagala. Options: target kuraikkalaam, date thallalaam, illa kaasu move pannalaam.',
          '{goal} cycle-ku {short} kammi. Date-a thalli vekkalaam-nu yosinga 🌿',
          '{goal}: cycle-ku {needed} venum, {short} illa. Realistic-aa irukka adjust pannunga.',
        ],
        _te: [
          '{goal} ki cycle ki {needed} kaavali; {short} cover kaaledu. Options: target tagginchadam, date jarupadam, leka dabbulu move cheyyadam.',
          '{goal} cycle ki {short} takkuva. Date jarupadam gurinchi aalochinchandi 🌿',
          '{goal}: cycle ki {needed} kaavali, {short} ledu. Realistic ga undadaniki adjust cheyyandi.',
        ],
      },
    },
  };
}
