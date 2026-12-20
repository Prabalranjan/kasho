/// The purse looking back at a past day (CEO 2026-12-16: the voice line
/// must change with the picked date, not repeat this morning's briefing).
///
/// Same rules as the message bank: no gendered address, Roman script for
/// the mixes, amounts only through `{spent}`, `{saved}`, `{over}` so the
/// privacy mask can hide them.
library;

import '../../core/money.dart';
import 'persona.dart';
import 'rupee_format.dart';

enum _Shape { zero, under, near, over }

const _lines = <PurseLanguage, Map<_Shape, List<String>>>{
  PurseLanguage.english: {
    _Shape.zero: [
      'Not a rupee out that day. I loved it 😌',
      'A no-spend day. That one fed the rest of the month ✨',
    ],
    _Shape.under: [
      'That day: {spent} out, {saved} kept for later 😌',
      'Under the limit by {saved}. The days after felt it 💪',
    ],
    _Shape.near: [
      'Close call that day: {spent}, only {saved} spare 😅',
      'Right up to the edge with {spent}. Still made it 🙂',
    ],
    _Shape.over: [
      '{over} over that day. The days after are covering it 🫣',
      'That day went {over} past the limit. We bounce back 💪',
    ],
  },
  PurseLanguage.hinglish: {
    _Shape.zero: [
      'Us din ek rupaya bhi nahi gaya. Mazaa aa gaya 😌',
      'No-spend day tha. Baaki mahine ko fayda hua ✨',
    ],
    _Shape.under: [
      'Us din {spent} gaye, {saved} aage ke liye bache 😌',
      'Limit se {saved} kam. Agle dinon ko fayda hua 💪',
    ],
    _Shape.near: [
      'Us din close tha: {spent}, sirf {saved} bache 😅',
      '{spent} ke saath edge tak gaye. Phir bhi ho gaya 🙂',
    ],
    _Shape.over: [
      'Us din {over} zyada gaya. Agle din cover kar rahe hain 🫣',
      'Us din limit se {over} upar. Wapas aa jayenge 💪',
    ],
  },
  PurseLanguage.tamlish: {
    _Shape.zero: [
      'Andha naal oru rupaa kooda pogala. Semma 😌',
      'No-spend day. Meedhi maasathukku help aachu ✨',
    ],
    _Shape.under: [
      'Andha naal {spent} pochu, {saved} appuram-ukku irukku 😌',
      'Limit-a vida {saved} kammi. Adutha naatkalukku help 💪',
    ],
    _Shape.near: [
      'Andha naal close: {spent}, {saved} dhaan meedhi 😅',
      '{spent}-oda edge varaikkum ponom. Irundhaalum ok 🙂',
    ],
    _Shape.over: [
      'Andha naal {over} adhigam. Adutha naatkal cover pannudhu 🫣',
      'Limit-a vida {over} mela pochu. Thirumbi varuvom 💪',
    ],
  },
  PurseLanguage.tenglish: {
    _Shape.zero: [
      'Aa roju okka rupaayi kuda pole. Super 😌',
      'No-spend day. Migatha nelaki help ayyindi ✨',
    ],
    _Shape.under: [
      'Aa roju {spent} poyindi, {saved} taruvata kosam undi 😌',
      'Limit kanna {saved} takkuva. Taruvata rojulaki help 💪',
    ],
    _Shape.near: [
      'Aa roju close: {spent}, {saved} matrame migilindi 😅',
      '{spent} tho edge daaka vellam. Ayina ok 🙂',
    ],
    _Shape.over: [
      'Aa roju {over} ekkuva ayyindi. Taruvata rojulu cover chestunnayi 🫣',
      'Limit kanna {over} paina poyindi. Malli set chestam 💪',
    ],
  },
};

/// One line about a past day: [spent] against that day's [limit]. "Near"
/// is 90% of the limit or more (the tank's low zone). [seed] picks the
/// variant (the day of month keeps it stable for a day).
String pastDayLine({
  required Money spent,
  required Money limit,
  required PurseLanguage language,
  int seed = 0,
}) {
  final shape = !spent.isPositive
      ? _Shape.zero
      : spent > limit
      ? _Shape.over
      : spent.paise * 10 >= limit.paise * 9
      ? _Shape.near
      : _Shape.under;
  final options = _lines[language]![shape]!;
  final over = spent - limit;
  return options[seed % options.length]
      .replaceAll('{spent}', formatRupees(spent))
      .replaceAll('{saved}', formatRupees(limit - spent))
      .replaceAll(
        '{over}',
        formatRupeesUp(over.isNegative ? Money.zero : over),
      );
}
