# STWOKE — Apple App Store & Google Play Compliance Checklist

**Audit Date:** December 3, 2026  
**Target Platforms:** Apple App Store (iOS/iPadOS) & Google Play (Android)  
**Maintainer:** `testyfishy`  
**Audit Scope:** Current 2025/2026 Apple App Store Review Guidelines, Google Play Health Content and Services Policy, FDA Non-Device CDS Framework (FD&C Act § 520(o)(1)(E)), `AndroidManifest.xml`, `Info.plist`, `build.gradle.kts`, `project.pbxproj`, `pubspec.lock`, `assets/nihss/`, and in-app compliance UI (`hcp_gate_screen.dart`, `settings_and_about_screen.dart`).

---

## 1. Prioritized Pre-Submission Blockers (Must Resolve Before Store Upload)

| Priority | Blocker / Red Flag | Store Policy Triggered | Current State in Repo | Required Fix |
|---|---|---|---|---|
| ~~P0 (CRITICAL)~~ **RESOLVED** | **Third-Party Copyright on March 2025 NIHSS Visual Plates (Removed)** | Apple Guideline **5.2.1** (IP); Google Play **Intellectual Property** Policy; GPLv3 license conflict | **RESOLVED:** Both third-party copyrighted scene/naming PNGs (`assets/nihss/scene_2025.png` and `assets/nihss/naming_2025.png`) have been deleted from disk and the app bundle. Only NIH/NINDS U.S. Government public-domain scale text, reading sentences (`sentences_2025.png`), and 7-word dysarthria list (`words_2025.png`) are bundled. | **Completed.** Bedside Stimuli viewer displays the 2 public-domain cards (`Sentences`, `Words`) plus a `Scene & Naming` tab directing clinicians to their official NINDS booklet (`stroke.nih.gov`) or bedside objects. |
| ~~P0 (CRITICAL)~~ **RESOLVED** | **Default Flutter Launcher Icons (Replaced)** | Apple Guidelines **2.3 / 4.2** (template/placeholder assets); Google Play **Metadata / Impersonation** | **RESOLVED:** Master `1024×1024` RGB PNG (`assets/icon/stwoke_icon_1024.png`) and custom STWOKE brain + lightning icon assets have been packaged across **iOS** (all 15 unique RGB PNGs / 19 `Contents.json` entries, zero alpha channel), **Android** (5 legacy `mipmap-*` `ic_launcher.png` + API 26+ adaptive icon `mipmap-anydpi-v26/ic_launcher.xml`, `#0B1528` `ic_launcher_background.xml`, and 5 safe-zone `ic_launcher_foreground.png`), **Web** (`favicon.png` + 4 standard/maskable PNGs), and **Windows** (6-resolution `app_icon.ico`). | **Completed.** Custom STWOKE launcher icons deployed across iOS, Android (adaptive + legacy), Web, and Windows. |
| **P0 (CRITICAL)** | **Missing In-App Privacy Policy & Terms of Service Access + Incomplete HCP Gate** | Apple Guidelines **1.4.1** & **5.1.1(i)**; Google Play **Health Content & Services** & **User Data** policies | `hcp_gate_screen.dart` lacks ToS/Privacy Policy links/viewer, NIHSS certification notice, and explicit "not for patients / seek doctor's advice / call 911" notice. `settings_and_about_screen.dart` has no Privacy Policy or ToS viewer/links. | Upgrade `hcp_gate_screen.dart` (see Section 5 below) and add **Privacy Policy** and **Terms of Service** readable offline in-app inside `settings_and_about_screen.dart` (plus public HTTPS URLs in App Store Connect & Play Console). |
| **P1 (HIGH)** | **Missing iOS `PrivacyInfo.xcprivacy` Privacy Manifest** | Apple **Required Reason APIs** (enforced since May 2024; strict in 2025/2026 App Store Connect uploads) | `ios/Runner/PrivacyInfo.xcprivacy` does not exist. App uses `shared_preferences` (`NSUserDefaults`). | Add `ios/Runner/PrivacyInfo.xcprivacy` to the `Runner` Xcode target declaring `NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []`, and `NSPrivacyAccessedAPICategoryUserDefaults` with reason `CA92.1` (and verify Xcode Privacy Report for `sqflite_darwin`/`path_provider_foundation`). |
| **P1 (HIGH)** | **Android Release Signing Config Uses Debug Key** | Google Play App Signing rejection | `android/app/build.gradle.kts` lines 34–36 set `release { signingConfig = signingConfigs.getByName("debug") }`. | Configure release upload keystore (via local `key.properties`, gitignored) and enroll in Google Play App Signing. Confirm `targetSdk` meets current Play requirement (API 35+ / Android 15+). |
| **P1 (HIGH)** | **Android Auto Backup Enabled by Default (`allowBackup`)** | Privacy Policy / Data Safety consistency ("100% offline, zero cloud backup") | `android/app/src/main/AndroidManifest.xml` omits `android:allowBackup="false"`, so Android defaults to backing up app SQLite/prefs to Google Drive. | Add `android:allowBackup="false"` and Android 12+ `android:dataExtractionRules` disabling cloud backup (and exclude `stwoke_local_v1.db` from iOS iCloud backup via `NSURLIsExcludedFromBackupKey` if strict zero-cloud-backup is claimed). |
| ~~P1 (HIGH)~~ **RESOLVED** | **Placeholder Maintainer Email (Resolved)** | Apple App Store Connect & Google Play Developer Contact requirements | **RESOLVED:** Updated `SECURITY.md`, `PRIVACY_POLICY.md`, `TERMS_OF_SERVICE.md`, and in-app `lib/core/legal/legal_documents.dart` with active maintainer contact email `testyfishy@outlook.com`. | **Completed in repo.** Use `testyfishy@outlook.com` in App Store Connect and Google Play Console. |
| **P2 (MEDIUM)** | **Missing `ITSAppUsesNonExemptEncryption` & Inconsistent Display Name** | Apple Export Compliance friction & Brand consistency | `Info.plist` lacks `ITSAppUsesNonExemptEncryption`; `Info.plist` has `CFBundleDisplayName = Stwoke`; `AndroidManifest.xml` has `android:label="stwoke"`; `project.pbxproj` lacks `DEVELOPMENT_TEAM`. | Add `<key>ITSAppUsesNonExemptEncryption</key><false/>` to `Info.plist`; standardize display name to `STWOKE` on both platforms; set Apple `DEVELOPMENT_TEAM` in Xcode. |
| **P2 (MEDIUM)** | **Verify Bundle ID / Application ID Domain Ownership** | Permanent Store ID lock-in | Both Android `applicationId` and iOS `PRODUCT_BUNDLE_IDENTIFIER` are `com.stwoke.stwoke` (clean — not `com.example`). | Confirm `testyfishy` intends to keep `com.stwoke.stwoke` (or change to a domain `testyfishy` controls, e.g., `io.github.testyfishy.stwoke`) **before** first upload — IDs cannot be changed post-publication. |

---

## 2. Manifest, `Info.plist`, & Codebase Audit Results (Read-Only Verification)

### 2.1 Android (`android/app/src/main/AndroidManifest.xml` & `build.gradle.kts`)
- [x] **Zero dangerous permissions:** Release `AndroidManifest.xml` declares **0** `<uses-permission>` entries — **no** `INTERNET`, `CAMERA`, `RECORD_AUDIO`, `ACCESS_FINE_LOCATION`, `READ_CONTACTS`, `BODY_SENSORS`, or `ACTIVITY_RECOGNITION`.
- [x] **Debug/Profile manifests clean:** `android/app/src/debug/AndroidManifest.xml` and `profile/AndroidManifest.xml` declare `INTERNET` solely for Flutter dev/hot-reload and are stripped from release AABs.
- [x] **No `com.example` ID:** `applicationId = "com.stwoke.stwoke"` and `namespace = "com.stwoke.stwoke"`.
- [x] **Zero tracking/network SDKs:** Verified `pubspec.lock` contains only Flutter/Dart core, `flutter_riverpod`, `sqflite`/`sqflite_common_ffi`, `path`/`path_provider`, `shared_preferences`, `uuid`, `intl`, and `material_ui` — zero HTTP clients, analytics, ads, crash reporters, or AI SDKs.
- [ ] **Fix `android:allowBackup="false"`** (+ `android:dataExtractionRules` for API 31+) in `AndroidManifest.xml` so local SQLite/SharedPreferences are not auto-backed up to Google Drive.
- [ ] **Fix `android:label="stwoke"` → `"STWOKE"`** in `AndroidManifest.xml`.
- [ ] **Replace debug release signing config** in `android/app/build.gradle.kts` lines 33–38.
- [x] **RESOLVED — Replace default Flutter launcher icon** in `android/app/src/main/res/mipmap-*` with custom STWOKE brain icon (5 legacy `ic_launcher.png` + API 26+ adaptive `mipmap-anydpi-v26/ic_launcher.xml`, `values/ic_launcher_background.xml` `#0B1528`, and 5 safe-zone `ic_launcher_foreground.png`).

### 2.2 iOS (`ios/Runner/Info.plist` & `project.pbxproj`)
- [x] **Zero privacy-sensitive usage descriptions needed/requested:** `Info.plist` declares **0** `NS*UsageDescription` keys (no camera, mic, location, contacts, HealthKit, or App Tracking Transparency).
- [x] **Clean deployment target & Bundle ID:** `IPHONEOS_DEPLOYMENT_TARGET = 15.0`, `PRODUCT_BUNDLE_IDENTIFIER = com.stwoke.stwoke`.
- [ ] **Add `ios/Runner/PrivacyInfo.xcprivacy`** (added to `Runner` target membership):
  ```xml
  <?xml version="1.0" encoding="UTF-8"?>
  <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
  <plist version="1.0">
  <dict>
      <key>NSPrivacyTracking</key>
      <false/>
      <key>NSPrivacyTrackingDomains</key>
      <array/>
      <key>NSPrivacyCollectedDataTypes</key>
      <array/>
      <key>NSPrivacyAccessedAPITypes</key>
      <array>
          <dict>
              <key>NSPrivacyAccessedAPIType</key>
              <string>NSPrivacyAccessedAPICategoryUserDefaults</string>
              <key>NSPrivacyAccessedAPITypeReasons</key>
              <array>
                  <string>CA92.1</string>
              </array>
          </dict>
      </array>
  </dict>
  </plist>
  ```
- [ ] **Add `<key>ITSAppUsesNonExemptEncryption</key><false/>`** to `ios/Runner/Info.plist`.
- [ ] **Update `CFBundleDisplayName`** from `Stwoke` to `STWOKE` (if all-caps brand consistency desired).
- [x] **RESOLVED (App Icon) — Replace default Flutter app icon** in `ios/Runner/Assets.xcassets/AppIcon.appiconset/` with custom STWOKE brain icon across all 15 unique RGB PNGs (19 `Contents.json` entries, zero alpha channel). *(Optional: customize `LaunchImage.imageset` if desired.)*
- [ ] **Configure `DEVELOPMENT_TEAM`** in Xcode Signing & Capabilities.

---

## 3. Apple App Store Compliance Checklist (2025/2026 Guidelines)

### 3.1 Guideline 1.4.1 — Safety: Physical Harm (Medical Apps)
- [x] **Authoritative Citations In-App:** Every clinical pathway in STWOKE cites exact primary literature (2026 AHA/ASA AIS Guideline Prabhakaran et al. DOI `10.1161/STR.0000000000000513`; 2022 AHA/ASA ICH Guideline Greenberg et al. DOI `10.1161/STR.0000000000000407`; Feb 2025 TNKase FDA USPI Ref ID 5540622; March 2025 NINDS NIHSS; PedNIHSS Ichord et al./TIPS) via inline `EvidenceTag` badges + `SettingsAndAboutScreen`.
- [x] **Methodology Transparency:** Transparent rule-based decision trees and explicit inline FDA-vs-AHA divergence notes enable HCPs to independently verify every recommendation (satisfies FDA Non-Device CDS Criterion 4).
- [x] **No Sensor / Unproven Biometric Claims:** STWOKE does not claim to measure vitals or read imaging via smartphone hardware (satisfies FDA Non-Device CDS Criterion 1 & Apple 1.4.1).
- [ ] **Mandatory "Seek a Doctor's Advice" + HCP-Only Disclaimer (In-App & Store Description):** Apple reviewers frequently reject medical apps under 1.4.1 if they omit an explicit reminder to seek a doctor's advice before making medical decisions. Include **both**:
  - *"Strictly for qualified healthcare professionals; not for patients or self-triage."*
  - *"Not a medical device and does not substitute for clinical judgment or local protocols. If you are not a clinician or suspect a stroke, seek a doctor's advice and call emergency services (911) immediately."*
- [ ] **App Store Connect Regulated Medical Device Declaration:** Declare **Not a Regulated Medical Device** (where prompted for US/UK/EEA) and include a concise **Non-Device CDS (FD&C Act § 520(o)(1)(E))** explanation in **App Review Information → Notes** (template in Section 6).
- [ ] **App Store Metadata Sanitization:** Ensure App Store description, subtitle, keywords, and screenshots NEVER claim STWOKE "diagnoses," "treats," "cures," or "prevents" stroke. Use: *"Clinical reference, bedside NIHSS/PedNIHSS scoring aid, and stroke-code timer for healthcare professionals."*

### 3.2 Guidelines 5.1.1 & 5.1.2 — Privacy & Data Collection
- [ ] **Public Privacy Policy URL (5.1.1(i)):** Host `PRIVACY_POLICY.md` at a stable public HTTPS URL (e.g., `https://github.com/testyfishy/STWOKE/blob/main/PRIVACY_POLICY.md` or GitHub Pages) and enter it in App Store Connect.
- [ ] **In-App Privacy Policy & ToS Access (5.1.1(i)):** Make Privacy Policy & Terms of Service readable **directly inside the app** (offline modal/screen in `SettingsAndAboutScreen` AND on `HcpGateScreen`).
- [ ] **App Privacy ("Nutrition Labels"):** Select **"No, we do not collect data from this app"** → displays **"Data Not Collected"**. Must match `PRIVACY_POLICY.md` and `PrivacyInfo.xcprivacy`.
- [x] **Account Deletion (5.1.1(v)):** N/A (no user accounts). Local case erasure ("Erase All Local Cases Now") already implemented.
- [x] **Third-Party & AI Sharing (5.1.2(i)):** None (100% offline, zero third-party/AI sharing, no ATT required).

### 3.3 Guideline 5.2 — Intellectual Property & GPLv3 App Store Publishing Note
- [x] **RESOLVED — Third-Party Copyrighted Scene & Naming Plates Removed — Guideline 5.2.1:**
  - *Resolution:* Both third-party copyrighted illustration plates (`assets/nihss/scene_2025.png` and `assets/nihss/naming_2025.png`) have been permanently deleted from the repository and app bundle.
  - *Bundled Assets:* Only NIH/NINDS U.S. Government public-domain scale text, reading sentences (`assets/nihss/sentences_2025.png`), and the 7-word dysarthria list (`assets/nihss/words_2025.png`) are bundled, eliminating all third-party copyright and GPLv3 licensing conflicts. The Bedside Stimuli viewer includes a `Scene & Naming` tab directing clinicians to their official NINDS booklet (`stroke.nih.gov`) or bedside objects for Item 9.
- [x] **GPLv3 & Apple App Store Sole-Owner Note:**
  - *Legal reality:* Apple does not ban GPLv3 apps, but Apple's Standard EULA & iOS DRM/code-signing impose downstream restrictions that conflict with GPLv3 §§ 6–7 for third-party redistributors.
  - *Why STWOKE is safe:* `testyfishy` is the **sole copyright owner** (external PRs are blocked via `.github/workflows/restrict-external-prs.yml` and `CONTRIBUTING.md`, and all `pubspec.lock` dependencies are permissive BSD/MIT/Apache). As sole copyright holder, `testyfishy` has the legal right to publish the iOS App Store binary under Apple's Standard EULA while licensing the source code on GitHub under GPLv3.
  - *Ongoing rule:* Never merge third-party GPLv3-only code without a Contributor License Agreement (CLA) granting App Store distribution rights, and never add copyleft-only Dart/iOS pods.

---

## 4. Google Play Compliance Checklist (2025/2026 Policies)

### 4.1 Health Content and Services Policy — Health Apps Declaration
Navigate to **Google Play Console → Policy and programs → App content → Health apps**:
- [ ] **Complete Mandatory Health Apps Declaration:**
  - Select **Medical Reference and Education** (authoritative stroke guidelines, dosing reference, NIHSS/PedNIHSS bedside scoring reference).
  - Evaluate **Clinical Decision Support (CDS)**: Because STWOKE presents structured IVT/EVT/ICH eligibility pathways and weight-tiered dosing calculations for HCPs, selecting **Clinical Decision Support** alongside **Medical Reference and Education** is the most transparent, audit-proof declaration—*provided* you clearly document Non-Device CDS status (FD&C Act § 520(o)(1)(E)) and do **not** claim SaMD/medical device status.
  - Do **NOT** check *Medical Device Apps*, *Healthcare Services and Management* (no telehealth/EHR/patient portal), or *Health & Fitness Trackers* (no sensors/Health Connect).
- [ ] **Required Disclaimers (Store Listing + In-App):**
  - Explicitly state in the Google Play Store description AND inside the app: *"STWOKE is intended strictly for qualified healthcare professionals as a clinical reference and Non-Device CDS tool. It is not a medical device and does not diagnose, treat, cure, or prevent any medical condition. Always exercise independent clinical judgment and consult institutional protocols. Patients should never use this app for self-triage — seek a doctor's advice or call emergency services (911) immediately."*
- [x] **Authoritative Citations:** All 4 clinical sources (2026 AHA/ASA AIS, 2022 AHA/ASA ICH, Feb 2025 TNKase FDA USPI, March 2025 NINDS NIHSS / PedNIHSS) clearly attributed in-app.

### 4.2 Data Safety Form & Privacy Policy
Navigate to **Google Play Console → Policy and programs → App content → Data safety** & **Privacy policy**:
- [ ] **Complete Data Safety Form:** Answer **"No"** to *"Does your app collect or share any of the required user data types?"* → Store listing displays **"No data collected"** and **"No data shared"**.
- [ ] **Public Privacy Policy URL:** Mandatory **even when zero data is collected**. Provide the stable public HTTPS URL to `PRIVACY_POLICY.md` in Play Console AND make it accessible inside the app.
- [x] **Zero Hidden SDK Transmission:** Confirmed zero analytics, crash, ad, or HTTP libraries in `pubspec.lock`, and zero `INTERNET` permission in release `AndroidManifest.xml`.

### 4.3 Intellectual Property & Release Packaging
- [x] **RESOLVED — Third-Party Copyrighted NIHSS Scene & Naming Plates Removed:** `scene_2025.png` and `naming_2025.png` have been deleted; only NIH/NINDS U.S. Government public-domain text, reading sentences (`sentences_2025.png`), and dysarthria words (`words_2025.png`) are bundled (zero third-party copyright issues under Google Play IP Policy).
- [ ] **Build Signed Release AAB (`flutter build appbundle --release`)** using a production upload keystore (not debug key) and verify `targetSdk` meets current Google Play API level requirements (Android 15 / API 35+).
- [ ] **Complete Content Rating (IARC), Target Audience (18+ / Adults Only — NOT directed to children), Ads Declaration ("No ads"), and News/Government Apps Declarations ("No")** in Play Console.

---

## 5. Exact Must-Have Elements for the In-App ToS / HCP Gate & Settings

Use this exact specification when updating `lib/features/onboarding/hcp_gate_screen.dart` and `lib/features/settings/settings_and_about_screen.dart`:

### 5.1 First-Launch Gate (`hcp_gate_screen.dart`) — Required Elements
1. **Prominent Audience & Emergency Banner:**
   - *"Healthcare Professionals Only — Not for Patients."*
   - *"If you are a patient or suspect a stroke, stop using this app, call emergency services (911), and seek a doctor's advice immediately."*
2. **Concise Bullet Disclosures:**
   - **Reference & Non-Device CDS Only:** Not a medical device (aligned with FDA Non-Device CDS, FD&C Act § 520(o)(1)(E)); does **not** diagnose, treat, cure, or prevent any disease, and **never replaces independent clinical acumen/judgment** or local institutional stroke protocols.
   - **Formal NIHSS / PedNIHSS Certification Required:** Administering and scoring the NIHSS/PedNIHSS requires formal training and certification; STWOKE is a bedside scoring aid only.
   - **Authoritative Sources Cited Inline:** Aligned with 2026 AHA/ASA AIS, 2022 AHA/ASA ICH, Feb 2025 TNKase FDA USPI, and March 2025 NINDS NIHSS / PedNIHSS — verify against current institutional protocols.
   - **Zero-PHI Offline Architecture:** 100% local on-device storage; zero data collected or transmitted; never enter patient names, MRNs, or DOBs.
3. **Offline In-App Document Access (Before Accepting):**
   - Tappable buttons/links right on the gate screen: **"View Terms of Service & Disclaimer"** and **"View Privacy Policy"** opening clean scrollable offline dialogs/sheets (no internet required!).
4. **Explicit Affirmative Checkboxes (All Required to Enable "Enter Clinical Workspace"):**
   - [ ] **Checkbox 1 (HCP + Clinical Judgment + NIHSS Certification):** *"I am a qualified healthcare professional or clinical trainee. I understand STWOKE is a reference-only Non-Device CDS tool that does not replace my clinical judgment, and that formal certification is required to administer the NIHSS/PedNIHSS."*
   - [ ] **Checkbox 2 (Zero-PHI Obligation):** *"I will never enter patient-identifying information (PHI) and understand all data stays strictly offline on this device."*
   - [ ] **Checkbox 3 (ToS & Privacy Policy Acceptance):** *"I have read and agree to the Terms of Service & Clinical Disclaimer and Privacy Policy."*
   - *(Tip: Persist a `tosVersion` integer/string alongside `hcpAttested` in `SharedPreferences` so future material ToS updates can re-prompt cleanly.)*

### 5.2 Persistent Legal Access in `settings_and_about_screen.dart`
- Add two list tiles under **About & Clinical References** (or a **Legal & Privacy** card):
  - **Privacy Policy** → opens offline in-app viewer (matching `PRIVACY_POLICY.md`) + Copy URL button.
  - **Terms of Service & Clinical Disclaimer** → opens offline in-app viewer (matching `TERMS_OF_SERVICE.md`) + Copy URL button.
  - Include **NIHSS / PedNIHSS formal certification notice** inside the About card and/or NIHSS tab header.

---

## 6. Copy-Paste Reviewer Notes Template (App Store Connect & Play Console)

> **App Review Notes — Clinical Safety, Regulatory Status & Privacy:**
> - **Intended Audience:** STWOKE is a free, open-source, 100% offline clinical reference and workflow timer strictly for qualified healthcare professionals (physicians, neurology trainees, acute stroke clinicians), gated on first launch by mandatory HCP, Zero-PHI, and Terms of Service attestations.
> - **Regulatory Status (FDA Non-Device CDS — Guideline 1.4.1):** STWOKE is **not** a regulated medical device (SaMD). It meets all four statutory criteria for Non-Device Clinical Decision Support under Section 520(o)(1)(E) of the Federal Food, Drug, and Cosmetic Act: (1) it does not acquire, process, or analyze medical images or physiological signals; (2) it displays published peer-reviewed guidelines and discrete clinician-entered parameters; (3) it is intended solely for healthcare professionals (and explicitly directs non-clinicians to seek a doctor's advice / call emergency services); and (4) it surfaces inline citations (guideline sections, COR/LOE, DOIs, and FDA USPI notes) so clinicians independently review the clinical basis for every pathway.
> - **Authoritative Citations:** Every clinical recommendation is mapped to primary literature viewable inline and under *Settings & About → About & Clinical References*: 2026 AHA/ASA AIS Guideline (Prabhakaran et al., *Stroke* 2026;57:e316–e436, DOI `10.1161/STR.0000000000000513`), 2022 AHA/ASA ICH Guideline (Greenberg et al., *Stroke* 2022;53:e282–e361, DOI `10.1161/STR.0000000000000407`), TNKase FDA Prescribing Information (Genentech, Rev. 02/2025, Ref ID 5540622), and NINDS Know Stroke NIHSS (Updated March 2025) / PedNIHSS (Ichord et al. / TIPS).
> - **Privacy (Guideline 5.1.1):** Zero data collected, zero data transmitted, zero analytics/tracking SDKs, zero network permissions, zero login required. Privacy Policy and Terms of Service are accessible both via the store URL and offline inside *Settings & About* and the onboarding gate.
> - **IP / Open Source (Guideline 5.2):** Published by the sole copyright owner (`testyfishy`); source code available at `https://github.com/testyfishy/STWOKE` under GNU GPLv3. Only NIH/NINDS U.S. Government public-domain NIHSS scale text, reading sentences, and dysarthria words are bundled; third-party copyrighted visual scene and object-naming plates have been omitted.
