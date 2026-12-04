# STWOKE — Apple App Store & Google Play Compliance Checklist

**Audit Date:** December 4, 2026  
**Target Platforms:** Apple App Store (iOS/iPadOS) & Google Play (Android)  
**Maintainer:** `testyfishy`  
**Audit Scope:** Current 2025/2026 Apple App Store Review Guidelines, Google Play Health Content and Services Policy, FDA Non-Device CDS Framework (FD&C Act § 520(o)(1)(E)), `AndroidManifest.xml`, `Info.plist`, `PrivacyInfo.xcprivacy`, `build.gradle.kts`, `project.pbxproj`, `pubspec.lock`, `assets/nihss/`, `.github/workflows/restrict-external-prs.yml`, and in-app compliance UI (`hcp_gate_screen.dart`, `settings_and_about_screen.dart`).

---

## 1. Prioritized Pre-Submission Blockers (Must Resolve Before Store Upload)

| Priority | Blocker / Red Flag | Store Policy Triggered | Current State in Repo | Required Fix |
|---|---|---|---|---|
| ~~P0 (CRITICAL)~~ **RESOLVED** | **Third-Party Copyright on March 2025 NIHSS Visual Plates (Replaced with Original STWOKE Plates)** | Apple Guideline **5.2.1** (IP); Google Play **Intellectual Property** Policy; GPLv3 license conflict | **RESOLVED:** Both third-party copyrighted scene/naming PNGs (`scene_2025.png`, `naming_2025.png`) were removed and replaced with owner-created, 100% original, non-validated STWOKE bedside line-art plates (`assets/nihss/scene_stwoke.png` and `assets/nihss/naming_stwoke.png`, created with AI assistance; zero third-party copyright), alongside U.S. Government public-domain NINDS reading sentences (`sentences_2025.png`) and 7-word dysarthria list (`words_2025.png`). | **Completed.** 4-tab Bedside Stimuli viewer (`Scene`, `Naming`, `Sentences`, `Words`) renders original STWOKE plates and public-domain NINDS cards with concise factual attribution. |
| ~~P0 (CRITICAL)~~ **RESOLVED** | **Default Flutter Launcher Icons (Replaced)** | Apple Guidelines **2.3 / 4.2** (template/placeholder assets); Google Play **Metadata / Impersonation** | **RESOLVED:** Master `1024×1024` RGB PNG (`assets/icon/stwoke_icon_1024.png`) and custom STWOKE brain + lightning icon assets have been packaged across **iOS** (all 15 unique RGB PNGs / 19 `Contents.json` entries, zero alpha channel), **Android** (5 legacy `mipmap-*` `ic_launcher.png` + API 26+ adaptive icon `mipmap-anydpi-v26/ic_launcher.xml`, `#0B1528` `ic_launcher_background.xml`, and 5 safe-zone `ic_launcher_foreground.png`), **Web** (`favicon.png` + 4 standard/maskable PNGs), and **Windows** (6-resolution `app_icon.ico`). | **Completed.** Custom STWOKE launcher icons deployed across iOS, Android (adaptive + legacy), Web, and Windows. |
| ~~P0 (CRITICAL)~~ **RESOLVED** | **In-App Privacy Policy, Terms of Service & Mandatory HCP Gate** | Apple Guidelines **1.4.1** & **5.1.1(i)**; Google Play **Health Content & Services** & **User Data** policies | **RESOLVED:** `hcp_gate_screen.dart` enforces a prominent not-for-patients / call-911 banner, NIHSS/PedNIHSS certification & Non-Device CDS disclosures, offline `LegalDocumentSheet` buttons (Terms & Privacy), and 3 required affirmative checkboxes with `kCurrentTosVersion` tracking. `settings_and_about_screen.dart` provides persistent offline Terms/Privacy access and gate re-review. | **Completed in repo.** Host public HTTPS URLs (`PRIVACY_POLICY.md`) in App Store Connect & Play Console before upload. |
| **P1 (HIGH)** | **Link `ios/Runner/PrivacyInfo.xcprivacy` in Xcode Target** | Apple **Required Reason APIs** (enforced since May 2024; strict in 2025/2026 App Store Connect uploads) | **PARTIAL:** `ios/Runner/PrivacyInfo.xcprivacy` exists on disk with `NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []`, and `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`), **but is NOT yet referenced in `ios/Runner.xcodeproj/project.pbxproj`**. | In Xcode on macOS, add `ios/Runner/PrivacyInfo.xcprivacy` to the `Runner` target membership (**Copy Bundle Resources**) and verify Xcode Privacy Report for `sqflite_darwin`, `path_provider_foundation`, and `flutter_tts`. |
| ~~P1 (HIGH)~~ **READY (LOCAL KEYSTORE NEEDED)** | **Android Release Signing Config** | Google Play App Signing rejection | **CONFIGURED IN REPO:** `android/app/build.gradle.kts` now loads `android/key.properties` automatically for `signingConfigs.release` (falling back to debug only when absent so local/CI debug builds still run). `android/key.properties.example` documents all 4 fields, and `.gitignore` strictly excludes `android/key.properties`, `*.jks`, `*.keystore`, `*.p12`, `*.mobileprovision`, `*.cer`, `*.pem`, `.env`, `.env.*`. Flutter Gradle SDK defaults resolve to `compileSdk = 36`, `targetSdk = 36` (exceeds Play API 35+ rule), `minSdk = 24`. | Generate local `android/upload-keystore.jks`, copy `android/key.properties.example` → `android/key.properties` (never commit), and enroll in Google Play App Signing before running `flutter build appbundle --release`. |
| ~~P1 (HIGH)~~ **RESOLVED** | **Android Auto Backup Disabled (`allowBackup`)** | Privacy Policy / Data Safety consistency ("100% offline, zero cloud backup") | **RESOLVED (Manifest):** `android/app/src/main/AndroidManifest.xml` sets `android:allowBackup="false"` and `android:fullBackupContent="false"`. | **Core fix completed.** *(Optional hardening before public GA: add Android 12+ `android:dataExtractionRules` XML and iOS `NSURLIsExcludedFromBackupKey` on `stwoke_local_v1.db`.)* |
| ~~P1 (HIGH)~~ **RESOLVED** | **Placeholder Maintainer Email (Resolved)** | Apple App Store Connect & Google Play Developer Contact requirements | **RESOLVED:** Updated `SECURITY.md`, `CONTRIBUTING.md`, `PRIVACY_POLICY.md`, `TERMS_OF_SERVICE.md`, and in-app `lib/core/legal/legal_documents.dart` with active maintainer contact email `testyfishy@outlook.com`. | **Completed in repo.** Use `testyfishy@outlook.com` in App Store Connect and Google Play Console. |
| **P2 (MEDIUM)** | **Set Xcode `DEVELOPMENT_TEAM` (`Info.plist` & Display Name Resolved)** | Apple Code Signing / TestFlight Archive | `Info.plist` already has `<key>ITSAppUsesNonExemptEncryption</key><false/>` and `CFBundleDisplayName = STWOKE`; `AndroidManifest.xml` has `android:label="STWOKE"`. `ios/Runner.xcodeproj/project.pbxproj` still has no `DEVELOPMENT_TEAM`. | Select your personal Apple Developer Team under **Runner → Signing & Capabilities** in Xcode on macOS before archiving for TestFlight. |
| **P2 (MEDIUM)** | **Verify Bundle ID / Application ID Domain Ownership** | Permanent Store ID lock-in | Both Android `applicationId` and iOS `PRODUCT_BUNDLE_IDENTIFIER` are `com.stwoke.stwoke` (clean — not `com.example`). | Confirm `testyfishy` intends to keep `com.stwoke.stwoke` (or change to a domain `testyfishy` controls, e.g., `io.github.testyfishy.stwoke`) **before** first upload — IDs cannot be changed post-publication. |

---

## 2. Manifest, `Info.plist`, & Codebase Audit Results (Read-Only Verification)

### 2.1 Android (`android/app/src/main/AndroidManifest.xml` & `build.gradle.kts`)
- [x] **Zero dangerous permissions:** Release `AndroidManifest.xml` declares **0** `<uses-permission>` entries — **no** `INTERNET`, `CAMERA`, `RECORD_AUDIO`, `ACCESS_FINE_LOCATION`, `READ_CONTACTS`, `BODY_SENSORS`, or `ACTIVITY_RECOGNITION`.
- [x] **Debug/Profile manifests clean:** `android/app/src/debug/AndroidManifest.xml` and `profile/AndroidManifest.xml` declare `INTERNET` solely for Flutter dev/hot-reload and are stripped from release AABs.
- [x] **No `com.example` ID & SDK levels verified:** `applicationId = "com.stwoke.stwoke"`, `namespace = "com.stwoke.stwoke"`, `versionCode = 1`, `versionName = 1.0.0`, `minSdk = 24`, `compileSdk = 36`, `targetSdk = 36` (via Flutter Gradle plugin defaults — satisfies Google Play Android 15 / API 35+ target requirement).
- [x] **Zero tracking/network SDKs:** Verified `pubspec.lock` contains only Flutter/Dart core, `flutter_riverpod`, `sqflite`/`sqflite_common_ffi`, `path`/`path_provider`, `shared_preferences`, `uuid`, `intl`, `flutter_tts` (on-device offline OS TTS), and `material_ui` — zero HTTP clients, analytics, ads, crash reporters, or cloud AI SDKs.
- [x] **RESOLVED — `android:allowBackup="false"` & `android:fullBackupContent="false"`** set in `AndroidManifest.xml`. *(Optional: add API 31+ `android:dataExtractionRules` for belt-and-suspenders Android 12+ cloud-transfer exclusion.)*
- [x] **RESOLVED — `android:label="STWOKE"`** set in `AndroidManifest.xml`.
- [x] **CONFIGURED — Release signing wired in `android/app/build.gradle.kts`** to load gitignored `android/key.properties` automatically (`android/key.properties.example` included).
- [x] **RESOLVED — Replace default Flutter launcher icon** in `android/app/src/main/res/mipmap-*` with custom STWOKE brain icon (5 legacy `ic_launcher.png` + API 26+ adaptive `mipmap-anydpi-v26/ic_launcher.xml`, `values/ic_launcher_background.xml` `#0B1528`, and 5 safe-zone `ic_launcher_foreground.png`).

### 2.2 iOS (`ios/Runner/Info.plist`, `PrivacyInfo.xcprivacy`, & `project.pbxproj`)
- [x] **Zero privacy-sensitive usage descriptions needed/requested:** `Info.plist` declares **0** `NS*UsageDescription` keys (no camera, mic, location, contacts, HealthKit, or App Tracking Transparency).
- [x] **Clean deployment target & Bundle ID:** `IPHONEOS_DEPLOYMENT_TARGET = 15.0`, `PRODUCT_BUNDLE_IDENTIFIER = com.stwoke.stwoke`, `MARKETING_VERSION = 1.0`, `CURRENT_PROJECT_VERSION = $(FLUTTER_BUILD_NUMBER)` (`1.0.0+1` via `pubspec.yaml`).
- [x] **RESOLVED — `ITSAppUsesNonExemptEncryption = <false/>`** and **`CFBundleDisplayName = STWOKE`** are present in `ios/Runner/Info.plist`.
- [x] **RESOLVED (App Icon) — Replace default Flutter app icon** in `ios/Runner/Assets.xcassets/AppIcon.appiconset/` with custom STWOKE brain icon across all 15 unique RGB PNGs (19 `Contents.json` entries, zero alpha channel). *(Optional: customize `LaunchImage.imageset` if desired.)*
- [ ] **LINK `ios/Runner/PrivacyInfo.xcprivacy` in Xcode (`project.pbxproj`):** The file is already authored on disk with `NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []`, and `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`), **but must be added to the `Runner` target in Xcode** so it is copied into the `.ipa` bundle.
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
- [x] **RESOLVED — Original STWOKE Scene & Naming Plates (Zero Third-Party Copyright) — Guideline 5.2.1:**
  - *Resolution:* Both third-party copyrighted illustration plates (`scene_2025.png` and `naming_2025.png`) were permanently removed and replaced with owner-created original, non-validated STWOKE bedside line-art plates (`assets/nihss/scene_stwoke.png` and `assets/nihss/naming_stwoke.png`, built with AI assistance).
  - *Bundled Assets:* Original STWOKE scene/naming plates (`scene_stwoke.png`, `naming_stwoke.png`, zero third-party copyright) plus NIH/NINDS U.S. Government public-domain scale text, reading sentences (`assets/nihss/sentences_2025.png`), and 7-word dysarthria list (`assets/nihss/words_2025.png`). The 4-tab Bedside Stimuli viewer (`Scene`, `Naming`, `Sentences`, `Words`) displays each plate with plain factual attribution.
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
- [x] **RESOLVED — Original STWOKE NIHSS Scene & Naming Plates (Zero Third-Party Copyright):** Third-party copyrighted `scene_2025.png` and `naming_2025.png` were removed and replaced with owner-created original, non-validated STWOKE plates (`scene_stwoke.png`, `naming_stwoke.png`, created with AI assistance) alongside NIH/NINDS U.S. Government public-domain text, reading sentences (`sentences_2025.png`), and dysarthria words (`words_2025.png`) — zero third-party copyright issues under Google Play IP Policy.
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
> - **IP / Open Source (Guideline 5.2):** Published by the sole copyright owner (`testyfishy`); source code available at `https://github.com/testyfishy/STWOKE` under GNU GPLv3. STWOKE (software and custom illustrations) was built with AI assistance. Scene and object-naming plates (`scene_stwoke.png`, `naming_stwoke.png`) are owner-created, original, non-validated line art (zero third-party copyright); NIHSS scale text, reading sentences, and dysarthria words are U.S. Government public-domain NINDS materials.

---

## 7. Closed Testing Launch Runbook (Personal Developer Accounts) & GitHub Security Switches

### 7.1 Google Play Closed Testing (`.aab` — Personal Developer Account)
1. **Generate an upload keystore locally** *(never commit `*.jks` or `android/key.properties` — both are gitignored; back up the keystore and passwords in an encrypted password manager)*:
   ```bash
   keytool -genkey -v -keystore android/upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. **Create `android/key.properties`** by copying `android/key.properties.example` and filling in `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`.
3. **Build the signed release Android App Bundle (`.aab`)**:
   ```bash
   flutter build appbundle --release
   ```
   Output: `build/app/outputs/bundle/release/app-release.aab` (`applicationId = com.stwoke.stwoke`, `versionName = 1.0.0`, `versionCode = 1`, `minSdk = 24`, `compileSdk = 36`, `targetSdk = 36`).
4. **Google Play Console setup:** Create the app, enroll in **Google Play App Signing**, and complete all **App content** forms:
   - **Privacy policy URL:** `https://github.com/testyfishy/STWOKE/blob/main/PRIVACY_POLICY.md`
   - **Data safety:** *No data collected*, *No data shared*
   - **Health apps:** *Medical Reference and Education* + *Clinical Decision Support* (Non-Device CDS; do **not** select Medical Device)
   - **Target audience:** 18+ (Adults Only) · **Ads:** No · **IARC Content Rating:** complete questionnaire
5. **Upload to Closed Testing:** Go to **Testing → Closed testing**, upload `app-release.aab`, add tester emails, and submit for review. *(Personal Google Play accounts require at least **12 opted-in testers continuously for 14 days** before requesting Production access.)*

### 7.2 Apple TestFlight (`.ipa` — Personal Apple Developer Account, macOS Required)
1. **Sync dependencies on macOS:**
   ```bash
   flutter pub get && cd ios && pod install && cd ..
   ```
2. **Configure Xcode (`open ios/Runner.xcworkspace`):**
   - Select the **Runner** target → **Signing & Capabilities** → enable **Automatically manage signing** and select your personal Apple Developer **Team** (`DEVELOPMENT_TEAM`).
   - Add the existing `ios/Runner/PrivacyInfo.xcprivacy` file to the **Runner** target (**File → Add Files to "Runner"...** → check **Runner** target membership, and confirm it appears under **Build Phases → Copy Bundle Resources**).
   - Verify `PRODUCT_BUNDLE_IDENTIFIER = com.stwoke.stwoke`, `IPHONEOS_DEPLOYMENT_TARGET = 15.0`, `ITSAppUsesNonExemptEncryption = NO`, and version `1.0.0 (1)`.
3. **Archive & upload `.ipa`:** Run `flutter build ipa --release` (or Xcode **Product → Archive → Distribute App → App Store Connect**).
4. **App Store Connect setup:** Set **App Privacy** to **Data Not Collected**, enter the public **Privacy Policy URL**, declare **Not a Regulated Medical Device**, and paste Section 6 into **App Review / Beta App Review Notes**.
5. **Distribute on TestFlight:** Use **Internal Testing** (up to 100 App Store Connect users; no Beta App Review) for immediate device checks, and **External Testing** (up to 10,000 testers via invite link/email; requires one-time Beta App Review per major version).

### 7.3 Exact 4 GitHub Repository Settings Switches (`testyfishy/STWOKE`)
1. **Settings → Branches → Branch protection rules (or Rulesets) for `main`:** Restrict pushes/merges to `@testyfishy` only, disable force-pushes, and block branch deletion.
2. **Settings → Actions → General → Workflow permissions:** Set default `GITHUB_TOKEN` permissions to **Read repository contents and packages permissions** (minimal default; `.github/workflows/restrict-external-prs.yml` grants `pull-requests: write` strictly to its single job) and require approval for fork PR workflows from first-time contributors.
3. **Settings → Code security (Security & analysis):** Enable **Private vulnerability reporting** (activates the `SECURITY.md` Private Security Advisory link) and **Secret scanning + Push protection** (blocks accidental keystore/credential pushes).
4. **Settings → Moderation options → Interaction limits (and Blocked users):** Restrict repository interactions during spam/bot waves and block repeat spam/bot accounts.
