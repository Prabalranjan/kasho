/// How to stop a phone brand from closing Kasho in the background
/// (BLUEPRINT §7.4 risks; WP 1c-04). Menu names differ between versions,
/// so every text names the setting to look for.
library;

/// Steps for the phone made by [maker] (`Build.MANUFACTURER`), starting
/// from Kasho's App info page.
String backgroundHelp(String maker) => switch (maker.trim().toLowerCase()) {
  'samsung' =>
    'Samsung may stop Kasho in the background. Open App info > Battery and '
        'choose Unrestricted.',
  'oneplus' || 'oppo' || 'realme' =>
    'This phone may stop Kasho in the background. Open App info > Battery '
        'usage, then allow background activity and auto launch.',
  'xiaomi' || 'redmi' || 'poco' =>
    'This phone may stop Kasho in the background. Open App info, turn on '
        'Autostart, then set Battery saver to No restrictions.',
  'vivo' || 'iqoo' =>
    'This phone may stop Kasho in the background. Open App info > Battery '
        'and allow high background power use, then turn on Autostart.',
  _ =>
    'Your phone may stop Kasho in the background. Open App info > Battery '
        'and choose Unrestricted.',
};
