/// Alerts of common Indian banks: SBI, ICICI, Axis, Kotak, PNB, Bank of
/// Baroda, Canara, Union Bank, Indian Bank and Bank of India (BLUEPRINT §7.4,
/// WP 1c-03), and since WP 1e-04 Federal, IndusInd, Yes, IDFC FIRST, AU,
/// IDBI, Central Bank, IOB, UCO, RBL, South Indian, Karnataka, KVB, City
/// Union, Equitas, Ujjivan and Jana.
///
/// The banks share a handful of sentence shapes, so one grammar reads them
/// all: a head ("A/c X1234 debited by Rs.50", "Rs.50 Cr. to A/c X1234",
/// "Sent Rs.50 from ..."), then date, payee, reference and balance from the
/// rest. Wordings come from publicly documented samples
/// (test/capture/corpus/common_banks.dart) and give [Confidence.medium]
/// (always reviewed, ADR-0012 §6). Only Union Bank's two mobile-banking
/// wordings are verified against real alerts (REAL R11, R12).
library;

import '../capture_packages.dart';
import '../capture_text.dart';
import '../notification_parser.dart';
import '../parsed_transaction.dart';
import '../raw_notification.dart';
import 'bank_grammar.dart';

/// SMS sender ids ("VA-UNIONB-S") per bank, matched against the title.
final _senders = {
  Institution.sbi: pattern(r'(?:^|[-\s])(?:cbs|atm)?sbi'),
  Institution.icici: pattern(r'(?:^|[-\s])icici'),
  Institution.axis: pattern(r'(?:^|[-\s])axis'),
  Institution.kotak: pattern(r'(?:^|[-\s])kotak'),
  Institution.pnb: pattern(r'(?:^|[-\s])pnb'),
  Institution.bankOfBaroda: pattern(r'(?:^|[-\s])(?:bob|bank ?of ?baroda)'),
  Institution.canara: pattern(r'(?:^|[-\s])(?:canbnk|canara)'),
  Institution.unionBank: pattern(r'(?:^|[-\s])(?:unionb|union bank of india)'),
  Institution.indianBank: pattern(r'(?:^|[-\s])(?:indbnk|indian ?bank)'),
  Institution.bankOfIndia: pattern(
    r'(?:^|[-\s])(?:boiind|boibnk|starbi)|^bank of india',
  ),
  // WP 1e-04. Sender ids from public lists; checked before the text.
  Institution.federal: pattern(r'(?:^|[-\s])(?:fedbnk|federal)'),
  Institution.indusInd: pattern(r'(?:^|[-\s])(?:indusb|indusind|ibl)'),
  Institution.yes: pattern(r'(?:^|[-\s])(?:yesbnk|yesbk|yes ?bank)'),
  Institution.idfcFirst: pattern(r'(?:^|[-\s])(?:idfcfb|idfcbk|idfc)'),
  Institution.auSmallFinance: pattern(r'(?:^|[-\s])(?:aubank|ausfbl|au ?bank)'),
  Institution.idbi: pattern(r'(?:^|[-\s])idbi'),
  Institution.centralBank: pattern(
    r'(?:^|[-\s])(?:centbk|cbisms|central ?bank)',
  ),
  Institution.iob: pattern(r'(?:^|[-\s])(?:iobchn|iobbnk|iobank|iob\b)'),
  Institution.uco: pattern(r'(?:^|[-\s])(?:ucobnk|ucobank|uco\b)'),
  Institution.rbl: pattern(r'(?:^|[-\s])(?:rblbnk|rblcrd|rbl ?bank)'),
  Institution.southIndian: pattern(r'(?:^|[-\s])(?:sibsms|sibbnk|sibank)'),
  Institution.karnataka: pattern(r'(?:^|[-\s])(?:kblbnk|kbl ?bank|karbnk)'),
  Institution.kvb: pattern(r'(?:^|[-\s])(?:kvbank|kvbbnk|kvb\b)'),
  Institution.cityUnion: pattern(r'(?:^|[-\s])(?:cubank|cublte|cubltd|cub\b)'),
  Institution.equitas: pattern(r'(?:^|[-\s])(?:equtas|eqitas|esfbnk|equitas)'),
  Institution.ujjivan: pattern(r'(?:^|[-\s])(?:ujjivn|ujjvan|ujjivan|usfbnk)'),
  Institution.jana: pattern(r'(?:^|[-\s])(?:janabk|janasf|jsfbnk|jana\b)'),
};

/// How each bank names itself as the sender inside the text. Not merely a
/// mention: a payee or a UPI handle may carry another bank's name.
final _signatures = {
  Institution.sbi: pattern(
    r'[-–]\s*sbi\b|\bdear sbi\b|\bsbi (?:credit|debit) card\b|'
    r'[-–]\s*sbi card\b',
  ),
  Institution.icici: pattern(
    r'\bicici bank (?:acct?|account|(?:credit |debit |prepaid )?card)\b|'
    r'icici bank\.?\s*$',
  ),
  Institution.axis: pattern(
    r'\baxis bank (?:credit |debit )?card\b|axis bank\.?\s*$',
  ),
  Institution.kotak: pattern(
    r'\bkotak(?:811)?(?: bank)? (?:a/?c|credit card|debit card)\b|'
    r'-\s*kotak\b',
  ),
  Institution.pnb: pattern(r'-\s*pnb\b|\bpnb credit card\b'),
  Institution.bankOfBaroda: pattern(
    r'-\s*bank of baroda\b|\bbobcard\b|-\s*bob\b|\bbob upi user\b',
  ),
  Institution.canara: pattern(
    r'-\s*canara ?bank\b|\bcanara ?bank credit ?card\b',
  ),
  Institution.unionBank: pattern(
    r'\bunion bank of india\s+a/c|-\s*union bank of india\b',
  ),
  Institution.indianBank: pattern(r'[-.]\s*indian ?bank\.?\s*$'),
  Institution.bankOfIndia: pattern(r'-\s*boi\b|\bboi\s*-'),
  Institution.federal: pattern(
    r'[-–]\s*federal bank\b|\bfederal bank (?:a/c|debit|credit)',
  ),
  Institution.indusInd: pattern(r'\bindusind bank\b'),
  Institution.yes: pattern(
    r'[-–]\s*yes ?bank\b|\byes ?bank (?:a/c|account|debit|credit)',
  ),
  Institution.idfcFirst: pattern(r'\bidfc first(?: bank)?\b'),
  Institution.auSmallFinance: pattern(
    r'\bau small finance bank\b|[-–]\s*au bank\b|\bau bank a/c',
  ),
  Institution.idbi: pattern(
    r'[-–]\s*idbi(?: bank)?\b|\bidbi bank (?:a/c|debit|credit)',
  ),
  Institution.centralBank: pattern(r'\bcentral bank of india\b|[-–]\s*cbi\b'),
  Institution.iob: pattern(r'[-.]\s*iob\.?\s*$|\bindian overseas bank\b'),
  Institution.uco: pattern(
    r'[-–]\s*uco ?bank\b|\buco-upi\b|\buco bank (?:a/c|debit|credit)',
  ),
  Institution.rbl: pattern(r'\brbl bank\b'),
  Institution.southIndian: pattern(r'\bsouth indian bank\b|[-–]\s*sib\b'),
  Institution.karnataka: pattern(r'\bkarnataka bank\b'),
  Institution.kvb: pattern(r'[-–]\s*kvb\b|\bkarur vysya\b'),
  Institution.cityUnion: pattern(r'\bcity union bank\b|[-–]\s*cub\b'),
  Institution.equitas: pattern(r'\bequitas\b'),
  Institution.ujjivan: pattern(r'\bujjivan\b'),
  Institution.jana: pattern(r'\bjana (?:small finance )?bank\b'),
};

/// Banks with their own parser.
final _ownParser = pattern(r'(?:^|[-\s])(?:hdfc|tmb)');

/// The bank that sent [n]: its sender id, else the one bank that signs the
/// text. Null when neither says, or several do.
Institution? issuerOf(RawNotification n) {
  if (_ownParser.hasMatch(n.title)) return null;
  for (final MapEntry(key: bank, value: sender) in _senders.entries) {
    if (sender.hasMatch(n.title)) return bank;
  }
  final flat = flatText(n);
  if (pattern(r'\bhdfc bank (?:a/c|(?:credit |debit )?card)').hasMatch(flat)) {
    return null;
  }
  final signed = [
    for (final MapEntry(key: bank, value: signature) in _signatures.entries)
      if (signature.hasMatch(flat)) bank,
  ];
  return signed.length == 1 ? signed.single : null;
}

/// Alerts of the banks above.
final class CommonBanksParser implements NotificationParser {
  /// Creates the parser.
  const CommonBanksParser();

  @override
  String get id => 'common-banks';

  @override
  bool handles(RawNotification n) =>
      CapturePackages.isSms(n.packageName) && issuerOf(n) != null;

  @override
  ParsedTransaction? parse(RawNotification n) {
    final bank = issuerOf(n);
    return readBankGrammar(
      n,
      parserId: id,
      institution: bank,
      confidence:
          bank == Institution.unionBank && _unionReal.hasMatch(flatText(n))
          ? Confidence.high
          : Confidence.medium,
    );
  }
}

/// REAL (R11, R12), from a tester's Union Bank account:
/// "A/c *1234 Credited for Rs:35.00 on 16-12-2026 11:21:40 by Mob Bk ref no
///  600000000041 Avl Bal Rs:880.52.Never Share OTP/PIN/CVV-Union Bank of India"
/// "Union Bank of India A/c*1234 Dr Rs35.00 on 16-12-26 11:24 by MB
///  600000000042 Fv.samplep, Bal Rs845.52 Not U?Call ..."
final _unionReal = pattern(
  r'\ba/c \*\d{4} credited for rs:[\d,.]+ on [\d-]+ [\d:]+ by mob bk ref no '
  r'\d+ avl bal rs:|'
  r'\bunion bank of india a/c\*\d{4} dr rs[\d,.]+ on [\d-]+ [\d:]+ by mb \d+ '
  r'fv\.',
);
