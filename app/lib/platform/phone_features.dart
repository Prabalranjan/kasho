/// What the phone's system lets Kasho do (ADR-0017).
library;

import 'package:flutter/foundation.dart';

/// Whether this phone has the parts Kasho wrote for Android: reading other
/// apps' alerts (an iPhone gets bank SMS through Shortcuts, ADR-0018), spend
/// alerts, daily reminders, home-screen widgets and the backup
/// key in Google Password Manager.
///
/// False on an iPhone or iPad, where Kasho hides them instead of offering
/// something that can't work. Host tests count as Android.
bool get hasAndroidFeatures => defaultTargetPlatform != TargetPlatform.iOS;
