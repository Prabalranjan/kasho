/// What the purse says at each setup step (ui-direction §4.2), in every
/// [PurseLanguage]. Regional lines avoid gendered first-person verbs and
/// gendered address words (message-bank rules); Tamlish and Tenglish are
/// listed for review in `docs/persona/regional-lines-review.md`.
library;

import '../../../domain/persona/persona.dart';

/// Setup steps, in order.
enum SetupStepId {
  /// Hello + language.
  welcome,

  /// What to call the user.
  name,

  /// Birthday (optional).
  birthday,

  /// Monthly salary.
  salary,

  /// Salary day.
  salaryDay,

  /// Arrived this month?
  arrived,

  /// Bank and balance.
  bank,

  /// Cash in wallet (optional).
  cash,

  /// Credit card (optional).
  card,

  /// What is owed on the card now (only with a card).
  cardOwed,

  /// When the card bill is due (only with a card).
  cardDue,

  /// Bills and subscriptions (optional).
  bills,

  /// Monthly savings (optional).
  savings,

  /// Purse voice.
  voice,

  /// Review.
  review,
}

/// The four progress chapters (ui-direction §4.1).
enum SetupChapter {
  /// Name, birthday.
  you,

  /// Salary amount, day, arrived.
  salary,

  /// Bank, cash, card.
  money,

  /// Bills, savings, voice, review.
  bills,
}

/// Chapter of each step (welcome counts as before the first).
SetupChapter? chapterOf(SetupStepId step) => switch (step) {
  SetupStepId.welcome => null,
  SetupStepId.name || SetupStepId.birthday => SetupChapter.you,
  SetupStepId.salary ||
  SetupStepId.salaryDay ||
  SetupStepId.arrived => SetupChapter.salary,
  SetupStepId.bank ||
  SetupStepId.cash ||
  SetupStepId.card ||
  SetupStepId.cardOwed ||
  SetupStepId.cardDue => SetupChapter.money,
  _ => SetupChapter.bills,
};

/// Steps that can be skipped.
const optionalSteps = {
  SetupStepId.birthday,
  SetupStepId.cash,
  SetupStepId.card,
  SetupStepId.bills,
  SetupStepId.savings,
};

/// Picks the line for [lang] (keeps the per-step tables readable).
String _say(
  PurseLanguage lang, {
  required String en,
  required String hi,
  required String ta,
  required String te,
}) => switch (lang) {
  PurseLanguage.english => en,
  PurseLanguage.hinglish => hi,
  PurseLanguage.tamlish => ta,
  PurseLanguage.tenglish => te,
};

/// The purse's question line for [step].
String askLine(SetupStepId step, PurseLanguage lang) => switch (step) {
  SetupStepId.welcome => _say(
    lang,
    en: "Hi! I'm your purse. Give me 2 minutes and I'll tell you what you can spend every day.",
    hi: 'Hi! Main aapka purse. Bas 2 minute do, phir roz pata chalega kitna kharch kar sakte ho',
    ta: 'Hi! Naan unga purse. Enakku 2 nimisham kudunga, apram dhinamum evlo selavu pannalaam-nu solren',
    te: 'Hi! Nenu mee purse. Naaku 2 nimishalu ivvandi, tarvata roju entha kharchu cheyyochu cheptanu',
  ),
  SetupStepId.name => _say(
    lang,
    en: 'First things first. What do I call you?',
    hi: 'Pehle naam batao. Kya bulaun aapko?',
    ta: 'Mudhalla, ungala eppadi koopidanum?',
    te: 'Mundu, mimmalni ela pilavali?',
  ),
  SetupStepId.birthday => _say(
    lang,
    en: 'And your birthday? I love a good party',
    hi: 'Birthday kab hai? Party toh banti hai',
    ta: 'Unga birthday eppo? Party venumla',
    te: 'Mee birthday eppudu? Party undali kada',
  ),
  SetupStepId.salary => _say(
    lang,
    en: 'Now the good part. How much lands in your account every month?',
    hi: 'Ab asli baat. Har mahine account mein kitna aata hai?',
    ta: 'Ippo main matter. Maasa maasam account-ku evlo varudhu?',
    te: 'Ippudu asalu vishayam. Prati nela account lo entha padutundi?',
  ),
  SetupStepId.salaryDay => _say(
    lang,
    en: 'Which day does salary usually show up?',
    hi: 'Salary usually kis din aati hai?',
    ta: 'Salary vazhakkamaa endha thethi varum?',
    te: 'Salary saadharananga ye tedi ki vastundi?',
  ),
  SetupStepId.arrived => _say(
    lang,
    en: "Quick check: did this month's salary already arrive?",
    hi: 'Quick check: is mahine ki salary aa gayi?',
    ta: 'Quick check: indha maasa salary vandhaachaa?',
    te: 'Quick check: ee nela salary vachesindaa?',
  ),
  SetupStepId.bank => _say(
    lang,
    en: 'Which bank gets your salary? And roughly what is in it right now? Rough is fine.',
    hi: 'Salary kis bank mein aati hai? Aur abhi roughly kitna hai? Rough bhi chalega.',
    ta: 'Salary endha bank-ku varudhu? Ippo adhula roughly evlo irukku? Rough-aa sonnaa podhum.',
    te: 'Salary ye bank lo padutundi? Ippudu andulo roughly entha undi? Rough ga cheppina chaalu.',
  ),
  SetupStepId.cash => _say(
    lang,
    en: 'Any cash on you? Even the emergency ₹500 note counts.',
    hi: 'Wallet mein cash hai? Emergency wala ₹500 bhi count hota hai.',
    ta: 'Kaila cash irukkaa? Emergency-ku vecha ₹500 kooda count aagum.',
    te: 'Chetilo cash undaa? Emergency kosam pettukunna ₹500 kuda count avtundi.',
  ),
  SetupStepId.card => _say(
    lang,
    en: "Credit card? No judgement. I just need what you owe so it doesn't surprise us.",
    hi: 'Credit card hai? Koi judgement nahi. Bas kitna dena hai woh batao, taaki surprise na ho.',
    ta: 'Credit card irukkaa? Judgement illa. Evlo kattanum-nu mattum sollunga, surprise varaama irukka.',
    te: 'Credit card undaa? Judgement ledu. Entha kattaalo cheppandi chaalu, surprise raakunda.',
  ),
  SetupStepId.cardOwed => _say(
    lang,
    en: "Roughly what's on it right now? I'll keep that aside first.",
    hi: 'Abhi roughly kitna baaki hai? Woh pehle side mein rakh denge.',
    ta: 'Ippo adhula roughly evlo baaki? Adha mudhalla side-la vechidalaam.',
    te: 'Ippudu daanilo roughly entha baaki undi? Adi mundu pakkana pedadaam.',
  ),
  SetupStepId.cardDue => _say(
    lang,
    en: 'And when is the card bill due?',
    hi: 'Aur card ka bill kab due hota hai?',
    ta: 'Card bill eppo due aagum?',
    te: 'Card bill eppudu due avutundi?',
  ),
  SetupStepId.bills => _say(
    lang,
    en: 'Rent, EMIs, OTT, gym, anything that repeats. Yearly stuff counts too!',
    hi: 'Rent, EMI, OTT, gym, jo bhi har baar aata hai. Yearly wale bhi chalenge!',
    ta: 'Rent, EMI, OTT, gym, thirumba thirumba varra edhuvaa irundhaalum. Yearly-aa varradhum okay!',
    te: 'Rent, EMI, OTT, gym, prati saari vachhevi emaina. Yearly vi kuda okay!',
  ),
  SetupStepId.savings => _say(
    lang,
    en: 'Pay yourself first! How much should I tuck away before we spend?',
    hi: 'Pehle khud ko pay karo! Har mahine kitna side mein rakhein?',
    ta: 'Mudhalla ungalukku neengale pay pannikonga! Maasam evlo side-la vekkalaam?',
    te: 'Mundu meeku meere pay cheskondi! Prati nela entha pakkana pettali?',
  ),
  SetupStepId.voice => _say(
    lang,
    en: 'How should I talk to you?',
    hi: 'Main aapse kaise baat karun?',
    ta: 'Naan ungakitta eppadi pesanum?',
    te: 'Nenu meetho ela maatladali?',
  ),
  SetupStepId.review => _say(
    lang,
    en: "Here's what I know. Take a quick look.",
    hi: 'Yeh raha sab kuch. Ek baar dekh lo.',
    ta: 'Idho ellaam. Oru thadavai paarunga.',
    te: 'Idigo antha. Okasari chudandi.',
  ),
};

/// The purse's reaction after Continue on [step] (empty: no reaction).
String reactLine(
  SetupStepId step,
  PurseLanguage lang, {
  String? name,
  String? amount,
  bool? yes,
}) => switch (step) {
  SetupStepId.name when name != null => _say(
    lang,
    en: 'Nice to meet you, $name!',
    hi: 'Milke accha laga, $name!',
    ta: 'Ungala meet pannadhula santhosham, $name!',
    te: 'Mimmalni kalavadam santosham, $name!',
  ),
  SetupStepId.name => _say(
    lang,
    en: 'No problem, friend!',
    hi: 'Koi baat nahi, dost!',
    ta: 'Paravaa illa, friend!',
    te: 'Parledu, friend!',
  ),
  SetupStepId.birthday => _say(
    lang,
    en: "Noted! I'll remember.",
    hi: 'Note kar liya!',
    ta: 'Note panniten! Nyabagam vechikaren.',
    te: 'Note chesanu! Gurtu pettukuntaanu.',
  ),
  SetupStepId.salary when amount != null => _say(
    lang,
    en: "Ooh, $amount. Let's make every rupee count.",
    hi: 'Ooh, $amount. Har rupee ka hisaab rakhenge.',
    ta: 'Ooh, $amount. Ovvoru rupaayum count aagura maadhiri paathukalaam.',
    te: 'Ooh, $amount. Prati rupaayi count ayyela chuddam.',
  ),
  SetupStepId.arrived when yes ?? false => _say(
    lang,
    en: 'Payday energy!',
    hi: 'Payday wali energy!',
    ta: 'Payday mood dhaan!',
    te: 'Payday mood eh!',
  ),
  SetupStepId.arrived => _say(
    lang,
    en: "Okay, I'll count it when it comes.",
    hi: 'Theek hai, aayegi toh count karenge.',
    ta: 'Seri, vandhadhum count pannikaren.',
    te: 'Sare, vachaaka count chestaanu.',
  ),
  _ => '',
};

/// What the purse says while skipping an optional step.
String skipLine(PurseLanguage lang) => _say(
  lang,
  en: 'No worries, you can add this later from Settings.',
  hi: 'Koi tension nahi, baad mein Settings se add kar sakte ho.',
  ta: 'Tension venaam, apram Settings la add pannikalaam.',
  te: 'Tension vaddu, tarvata Settings lo add cheskovachu.',
);

/// The purse's last setup line, asking what was already spent today.
String todaySpendLine(PurseLanguage lang) => _say(
  lang,
  en: "One last thing: roughly how much have you spent today? From now on I'll keep count.",
  hi: 'Last cheez: aaj roughly kitna kharch ho gaya? Ab se hisaab mera kaam.',
  ta: 'Kadaisiyaa onnu: innaikku roughly evlo selavu aachu? Ini kanakku naan paathukaren.',
  te: 'Chivariga okkati: ivvala roughly entha kharchu ayindi? Ikkada nundi lekka nenu chuskuntaanu.',
);

/// Display name of each [PurseLanguage] for pickers.
String purseLanguageLabel(PurseLanguage lang) =>
    _say(lang, en: 'English', hi: 'Hinglish', ta: 'Tamlish', te: 'Telugish');
