package com.kashoapp.kasho.capture

/**
 * Packages Kasho reads notifications from (ADR-0002, ADR-0012 section 1).
 * Mirrors lib/domain/capture/capture_packages.dart; keep the two in step.
 */
object CapturePackages {
    val SMS = setOf(
        "com.google.android.apps.messaging", // Google Messages
        "com.samsung.android.messaging", // Samsung Messages
        "com.android.mms", // Xiaomi/Redmi/POCO and other AOSP-based messaging
        "com.android.messaging", // AOSP Messaging
        "com.oneplus.mms", // OnePlus Messages
        "com.truecaller", // Truecaller (often the SMS app)
        "com.microsoft.android.smsorganizer", // SMS Organizer
    )

    /** Marks the default SMS app when it is not in [SMS]. */
    const val SMS_PREFIX = "sms:"

    val ALL = SMS + setOf(
        "com.snapwork.hdfc", // HDFC Bank MobileBanking
        "com.tmb.mbank", // TMB MBank
        "com.google.android.apps.nbu.paisa.user", // Google Pay
        "com.phonepe.app", // PhonePe
        "net.one97.paytm", // Paytm
        "in.org.npci.upiapp", // BHIM
        "com.dreamplug.androidapp", // CRED
        "in.amazon.mShop.android.shopping", // Amazon (Amazon Pay)
        "com.naviapp", // Navi
        "money.super.payments", // super.money
        "money.jupiter", // Jupiter
        "com.epifi.paisa", // Fi
        "indwin.c3.shareapp", // slice
        "com.mobikwik_new", // MobiKwik
        "com.sbi.lotusintouch", // YONO SBI
        "com.csam.icici.bank.imobile", // ICICI iMobile
        "com.axis.mobile", // Axis Mobile
        "com.msf.kbank.mobile", // Kotak Bank
    )

    private val MONEY = Regex(
        "(?i)(\\brs[.:]?|\\binr|₹)\\s*[0-9]|\\b(a/c|acct|debited|credited|upi)\\b",
    )

    private val OTP =
        Regex("(?i)\\b(otp|one[- ]time password|verification code|security code)\\b")

    private val OTP_CODE = Regex(
        "(?i)\\b(?:otp|one[- ]time password)\\s*(?:is\\s*)?:?\\s*[0-9]{4,8}\\b|" +
            "\\b[0-9]{4,8} is (?:your |the )?(?:otp|one[- ]time password)\\b|" +
            "\\b(?:otp|one[- ]time password)\\b[^\\n]{0,60}?\\bis\\s*:?\\s*[0-9]{4,8}\\b",
    )

    // "sent" counts only before an amount ("Sent Rs.150", "Money sent: ₹80"):
    // "An OTP has been sent to your mobile" moved no money.
    private val MOVED = Regex(
        "(?i)\\b(debited|credited|spent|deducted|withdrawn|transferred|paid|" +
            "sent(?=\\s*:?\\s*(?:rs|inr|₹))|received|dr|cr)\\b",
    )

    private val PAID_VERB = Regex(
        "(?i)\\b(debited|credited|spent|deducted|withdrawn|transferred|paid|sent|" +
            "received|deposited|refunded|dr|cr)\\b",
    )

    private val AMOUNT = Regex("(?i)(\\brs[.:]?|\\binr|₹)\\s*[0-9]")

    private val BANK_WORD = Regex(
        "(?i)\\b(a/c|acct|account|card|upi|ref|txn|vpa|bank|wallet)\\b|[x*]{2,}[0-9]{3,}",
    )

    /**
     * Data minimisation: only notifications that mention money are queued,
     * so a friend's chat shown by the SMS app is never stored. `rs`/`inr`
     * must start a word ("2 hours 30" is not money); mirrors `currency` in
     * lib/domain/capture/capture_text.dart.
     */
    fun looksFinancial(text: String): Boolean = MONEY.containsMatchIn(text)

    /**
     * A payment alert from an app Kasho doesn't read: an amount, a money
     * verb and an account, card or UPI word. Only counted (WP 1e-04); a
     * friend's chat mentioning money is not one. Mirrors
     * `CaptureFilter.looksLikePayment`.
     */
    fun looksLikePayment(text: String): Boolean =
        AMOUNT.containsMatchIn(text) && PAID_VERB.containsMatchIn(text) &&
            BANK_WORD.containsMatchIn(text)

    /** Anything mentioning an OTP is never kept in the developer Sample inbox. */
    fun looksLikeOtp(text: String): Boolean =
        OTP.containsMatchIn(text) || OTP_CODE.containsMatchIn(text)

    /**
     * An OTP message (not an alert for money that already moved, which may
     * say "never share your OTP"): never queued, as the consent screen
     * promises. A message carrying the code itself is always an OTP.
     * Same rule as Dart's NoiseFilter; mirrored by
     * `CaptureFilter.isOtpOnly` in lib/domain/capture/capture_packages.dart.
     */
    fun isOtpOnly(text: String): Boolean =
        OTP_CODE.containsMatchIn(text) ||
            (OTP.containsMatchIn(text) && !MOVED.containsMatchIn(text))
}
