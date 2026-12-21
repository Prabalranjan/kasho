/// The first-payment guide (CEO 2026-12-21). A new user does not know where
/// notification access is, and Kasho does not know how this phone's bank
/// and UPI alerts look. So, after setup:
///
/// 1. Home walks the user through turning on notification access.
/// 2. Once it is on, home asks for one small payment: "your payment is
///    Kasho's first food".
/// 3. That first alert always waits in To review (home opens it); once the
///    user confirms it, Kasho knows that kind of alert and home says so.
///
/// Later, every new kind of alert is reviewed once the same way
/// (`captureShape`, `CaptureSettings.learnedShapes`).
library;

import '../../core/calendar_date.dart';
import '../../platform/notification_bridge.dart';
import 'capture_settings.dart';

/// What home should show now.
enum GuidePrompt {
  /// How to turn on notification access, step by step.
  turnOn,

  /// Access is on: make one small payment.
  makePayment,

  /// The first alert was confirmed: Kasho learned it.
  learned,
}

/// Drives [FirstPaymentStep] from home.
final class FirstPaymentGuide {
  /// Creates the guide.
  const FirstPaymentGuide({
    required this.settings,
    required this.bridge,
    required this.today,
  });

  /// Where the guide stands.
  final CaptureSettings settings;

  /// Notification access.
  final NotificationBridge bridge;

  /// Today (for the consent record).
  final CalendarDate Function() today;

  /// The prompt to show now, if any; moves the guide on as access turns on
  /// and the first alert is confirmed. Call on open and on resume.
  Future<GuidePrompt?> next() async {
    final step = await settings.firstPaymentStep();
    if (step == FirstPaymentStep.done) return null;
    final granted = await bridge.isAccessGranted();
    switch (step) {
      case null:
        // Set up before the guide existed: a phone already reading alerts
        // has nothing to learn from the guide.
        if (granted) {
          await settings.setFirstPaymentStep(FirstPaymentStep.done);
          return null;
        }
        await settings.setFirstPaymentStep(FirstPaymentStep.turnOn);
        return GuidePrompt.turnOn;
      case FirstPaymentStep.turnOn || FirstPaymentStep.turnOnLater:
        if (!granted) {
          return step == FirstPaymentStep.turnOn ? GuidePrompt.turnOn : null;
        }
        await settings.setFirstPaymentStep(FirstPaymentStep.firstPayment);
        return GuidePrompt.makePayment;
      case FirstPaymentStep.firstPayment:
        return null;
      case FirstPaymentStep.learned:
        await settings.setFirstPaymentStep(FirstPaymentStep.done);
        return GuidePrompt.learned;
      case FirstPaymentStep.done:
        return null;
    }
  }

  /// True while Kasho waits for the first alert (home opens it in To
  /// review when it comes).
  Future<bool> waitingForFirstAlert() async =>
      await settings.firstPaymentStep() == FirstPaymentStep.firstPayment;

  /// The user tapped Later on the turn-on steps: not asked again on open;
  /// Settings > Automatic tracking still turns it on, and the payment step
  /// follows when it does.
  Future<void> later() =>
      settings.setFirstPaymentStep(FirstPaymentStep.turnOnLater);

  /// True once the user agreed to the disclosure (Play policy, §7.5).
  Future<bool> consented() async => await settings.consentOn() != null;

  /// Records consent and opens Android's notification-access page.
  Future<void> agreeAndOpen() async {
    await settings.recordConsent(today().toString());
    await bridge.openAccessSettings();
  }

  /// Opens Android's notification-access page (consent already given).
  Future<void> openAccess() => bridge.openAccessSettings();
}
