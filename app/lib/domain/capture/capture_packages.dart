/// The notification allow-list (ADR-0002, ADR-0012 §1).
///
/// Mirrors `CapturePackages.kt` in the Android listener, which is what
/// actually filters; this copy lets Dart route notifications to parsers and
/// refuse anything else. Keep the two lists in step.
library;

/// Android package names Kasho reads notifications from.
abstract final class CapturePackages {
  /// Google Messages (bank SMS alerts). Verified.
  static const googleMessages = 'com.google.android.apps.messaging';

  /// Samsung Messages, the S26 Ultra's default SMS app. Verified.
  static const samsungMessages = 'com.samsung.android.messaging';

  /// HDFC Bank MobileBanking (classic app). Verified (third-party listings;
  /// the Play page was not reachable from the build machine).
  static const hdfcBank = 'com.snapwork.hdfc';

  /// TMB MBank. Verified (link on tmb.bank.in).
  static const tmbMbank = 'com.tmb.mbank';

  /// Google Pay (India). Well known; not re-checked online.
  static const googlePay = 'com.google.android.apps.nbu.paisa.user';

  /// PhonePe. Well known; not re-checked online.
  static const phonePe = 'com.phonepe.app';

  /// Paytm. Well known; not re-checked online.
  static const paytm = 'net.one97.paytm';

  /// BHIM (NPCI). Well known; not re-checked online.
  static const bhim = 'in.org.npci.upiapp';

  /// CRED. Well known; not re-checked online.
  static const cred = 'com.dreamplug.androidapp';

  /// Xiaomi, Redmi and POCO Messaging (MIUI) and other AOSP-based SMS
  /// apps. Well known; not re-checked online.
  static const aospMms = 'com.android.mms';

  /// AOSP Messaging. Well known; not re-checked online.
  static const aospMessaging = 'com.android.messaging';

  /// OnePlus Messages. Well known; not re-checked online.
  static const onePlusMessages = 'com.oneplus.mms';

  /// Truecaller, often set as the SMS app. Well known.
  static const truecaller = 'com.truecaller';

  /// Microsoft SMS Organizer, popular in India. Well known.
  static const smsOrganizer = 'com.microsoft.android.smsorganizer';

  /// Amazon shopping app, which carries Amazon Pay. Well known.
  static const amazonPay = 'in.amazon.mShop.android.shopping';

  /// Navi. Well known; not re-checked online.
  static const navi = 'com.naviapp';

  /// super.money (Flipkart). From a third-party listing; unverified.
  static const superMoney = 'money.super.payments';

  /// Jupiter. Well known; not re-checked online.
  static const jupiter = 'money.jupiter';

  /// Fi. Well known; not re-checked online.
  static const fi = 'com.epifi.paisa';

  /// slice. Well known; not re-checked online.
  static const slice = 'indwin.c3.shareapp';

  /// MobiKwik. Well known; not re-checked online.
  static const mobikwik = 'com.mobikwik_new';

  /// YONO SBI. Well known.
  static const yonoSbi = 'com.sbi.lotusintouch';

  /// ICICI iMobile Pay. Well known.
  static const iMobile = 'com.csam.icici.bank.imobile';

  /// Axis Mobile. Well known.
  static const axisMobile = 'com.axis.mobile';

  /// Kotak Bank app. Well known.
  static const kotakBank = 'com.msf.kbank.mobile';

  /// Marks the phone's default SMS app when it is not one of [sms]: the
  /// listener queues its package as `sms:<package>`, so any messaging app
  /// the user chose works without a list of them (WP 1c-04).
  static const smsPrefix = 'sms:';

  /// SMS apps: their notifications carry bank SMS alerts.
  static const sms = {
    googleMessages,
    samsungMessages,
    aospMms,
    aospMessaging,
    onePlusMessages,
    truecaller,
    smsOrganizer,
  };

  /// UPI and wallet apps read with the shared UPI templates (WP 1e-04).
  static const otherUpiApps = {
    amazonPay,
    navi,
    superMoney,
    jupiter,
    fi,
    slice,
    mobikwik,
  };

  /// Bank apps (read by the generic fallback).
  static const bankApps = {
    hdfcBank,
    tmbMbank,
    yonoSbi,
    iMobile,
    axisMobile,
    kotakBank,
  };

  /// Every allow-listed package.
  static const all = {
    ...sms,
    ...bankApps,
    googlePay,
    phonePe,
    paytm,
    bhim,
    cred,
    ...otherUpiApps,
  };

  /// True if notifications from [package] may be read.
  static bool isAllowed(String package) =>
      all.contains(package) || package.startsWith(smsPrefix);

  /// True if [package] is an SMS app.
  static bool isSms(String package) =>
      sms.contains(package) || package.startsWith(smsPrefix);

  /// Human name for the status and sample screens.
  static String label(String package) => switch (package) {
    googleMessages => 'Google Messages (bank SMS)',
    samsungMessages => 'Samsung Messages (bank SMS)',
    hdfcBank => 'HDFC Bank',
    tmbMbank => 'TMB MBank',
    googlePay => 'Google Pay',
    phonePe => 'PhonePe',
    paytm => 'Paytm',
    bhim => 'BHIM',
    cred => 'CRED',
    aospMms => 'Messaging (bank SMS)',
    aospMessaging => 'Messaging (bank SMS)',
    onePlusMessages => 'OnePlus Messages (bank SMS)',
    truecaller => 'Truecaller (bank SMS)',
    smsOrganizer => 'SMS Organizer (bank SMS)',
    amazonPay => 'Amazon Pay',
    navi => 'Navi',
    superMoney => 'super.money',
    jupiter => 'Jupiter',
    fi => 'Fi',
    slice => 'slice',
    mobikwik => 'MobiKwik',
    yonoSbi => 'YONO SBI',
    iMobile => 'ICICI iMobile',
    axisMobile => 'Axis Mobile',
    kotakBank => 'Kotak Bank',
    'com.whatsapp' => 'WhatsApp',
    'com.whatsapp.w4b' => 'WhatsApp Business',
    _ when package.startsWith(smsPrefix) => 'SMS app (bank SMS)',
    _ => package,
  };
}

/// Copy of the listener's queue filters in `CapturePackages.kt`, which run
/// before anything is stored. Kotlin has no tests here, so this copy is
/// what the tests pin down; keep the patterns identical, also in the iPhone's
/// `CaptureFilter` (`AppDelegate.swift`, ADR-0018).
abstract final class CaptureFilter {
  static final _money = RegExp(
    r'(\brs[.:]?|\binr|₹)\s*[0-9]|\b(a/c|acct|debited|credited|upi)\b',
    caseSensitive: false,
  );

  static final _otp = RegExp(
    r'\b(otp|one[- ]time password|verification code|security code)\b',
    caseSensitive: false,
  );

  static final _moved = RegExp(
    // "sent" counts only before an amount ("Sent Rs.150", "Money sent: ₹80"):
    // "An OTP has been sent to your mobile" moved no money.
    r'\b(debited|credited|spent|deducted|withdrawn|transferred|paid|'
    r'sent(?=\s*:?\s*(?:rs|inr|₹))|received|dr|cr)\b',
    caseSensitive: false,
  );

  static final _paidVerb = RegExp(
    r'\b(debited|credited|spent|deducted|withdrawn|transferred|paid|sent|'
    r'received|deposited|refunded|dr|cr)\b',
    caseSensitive: false,
  );

  static final _amount = RegExp(
    r'(\brs[.:]?|\binr|₹)\s*[0-9]',
    caseSensitive: false,
  );

  static final _bankWord = RegExp(
    r'\b(a/c|acct|account|card|upi|ref|txn|vpa|bank|wallet)\b|[x*]{2,}[0-9]{3,}',
    caseSensitive: false,
  );

  static final _otpCode = RegExp(
    r'\b(?:otp|one[- ]time password)\s*(?:is\s*)?:?\s*[0-9]{4,8}\b|'
    r'\b[0-9]{4,8} is (?:your |the )?(?:otp|one[- ]time password)\b|'
    r'\b(?:otp|one[- ]time password)\b[^\n]{0,60}?\bis\s*:?\s*[0-9]{4,8}\b',
    caseSensitive: false,
  );

  /// Mentions money, so it may be queued (data minimisation: a friend's
  /// chat in the SMS app is not).
  static bool looksFinancial(String text) => _money.hasMatch(text);

  /// A payment alert from an app Kasho doesn't read (an amount, a money
  /// verb, an account, card or UPI word): only counted, never kept
  /// (WP 1e-04).
  static bool looksLikePayment(String text) =>
      _amount.hasMatch(text) &&
      _paidVerb.hasMatch(text) &&
      _bankWord.hasMatch(text);

  /// An OTP message rather than an alert for money that moved: never
  /// queued (the consent screen says OTPs are never saved).
  ///
  /// A message that carries the code itself is an OTP whatever else it says
  /// ("OTP123456 to confirm Rs. 5000 debited from ...").
  static bool isOtpOnly(String text) =>
      _otpCode.hasMatch(text) ||
      (_otp.hasMatch(text) && !_moved.hasMatch(text));
}
