# Phase 0: Foundation

**Status:** ✅ Gate passed and **approved by CEO 2026-12-14** (see [phase-0-report.md](phase-0-report.md))
**Started:** 2026-12-13
**Goal:** a working Android toolchain and a clean, documented Flutter project skeleton that runs on the CEO's phone.

## Work packages
| WP | Title | Role | Status | Commit |
|---|---|---|---|---|
| 0-01 | Install VS Code, Flutter SDK (D:\dev\flutter), Android cmdline-tools (D:\dev\android-sdk); user env vars; licences | Platform Engineer | ✅ Done | — |
| 0-02 | `flutter create` Kasho app in `app/`, skeleton per BLUEPRINT §7.2, strict lints, low-RAM Gradle config | Platform Engineer | ✅ Done | 0054be8 |
| 0-03 | Documentation set (index, process, git conventions, templates, ADRs, changelog) | Chief Architect | ✅ Done | b918945 |
| 0-04 | Name locked as Kasho; app scaffolded directly as `com.kashoapp.kasho` | Chief Architect | ✅ Done | 662eaa4 |
| 0-05 | Private GitHub remote `kasho` + push | Chief Architect | ✅ Done | — |
| 0-06 | Test Persona A with golden numbers (A-01…A-26) | Chief Architect | ✅ Done | 362dbec |
| 0-07 | `.gitattributes` line-ending normalisation | Chief Architect | ✅ Done | 5471af7 |

## CEO actions
- [x] Enable Developer options + USB debugging on S26 Ultra
- [x] Connect phone via USB, tap "Allow" on the debugging prompt
- [x] Banks shared: HDFC (salary, primary), TMB (secondary). HDFC Credit Card. UPI apps: Paytm, GPay, PhonePe (TMB), BHIM (TMB), CRED
- [x] Employment contract checked: no issues

## Gate checklist (verified independently by the Architect)
- [x] `flutter doctor`: no issues; Android toolchain ✓, all licences accepted
- [x] `flutter analyze`: 0 issues
- [x] `flutter test`: 1/1 passing
- [x] `dart format`: clean
- [x] `flutter build apk --debug`: succeeds (≈3 min with warm caches; 158 MB debug APK)
- [x] App launches on the S26 Ultra (SM-S948B, serial RZGL412XRXM): `topResumedActivity = com.kashoapp.kasho/.MainActivity`, screenshot confirmed
- [x] All work committed and pushed to private remote

## Notes
- First Dart SDK download stalled ~5 h on an unreliable network; recovered with checksum-verified resumable downloads. See BLUEPRINT §9 "Known environment gotchas".
- NDK 28.2.13676358 installed manually (required by Flutter 3.50.3).
