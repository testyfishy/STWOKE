# Privacy Policy — STWOKE

**Effective Date:** December 18, 2026  
**Developer / Maintainer:** `testyfishy` (Independent Open-Source Developer)  
**App Name:** STWOKE (Offline AHA/ASA & ACC/AHA Stroke Guideline Reference & NIHSS Educational Companion)  
**Source Repository:** https://github.com/testyfishy/STWOKE

---

## 1. Plain-English Summary

**STWOKE collects zero data, transmits zero data, and shares zero data.**

- **Zero Data Collected:** We do not collect, transmit, store on external servers, sell, or share any personal information, health information, device identifiers, location data, usage analytics, or crash reports.
- **100% Offline Local Storage:** Everything you enter in STWOKE stays strictly on your device in local storage. The release version of STWOKE does not even request network or internet permissions.
- **Zero PHI by Design:** STWOKE is an offline AHA/ASA & ACC/AHA stroke guideline reference and NIHSS educational companion for healthcare professionals and trainees — not a medical device, clinical service, diagnostic tool, or drug dosing calculator. It has no fields for patient names, medical record numbers (MRNs), dates of birth, or other Protected Health Information (PHI).

---

## 2. Information We Collect

**None.**

STWOKE does not create user accounts, does not require login or registration, and does not connect to any remote server or cloud backend. Specifically, STWOKE collects **no**:

- Contact information (name, email address, phone number)
- Health or medical records tied to an identifiable person
- Protected Health Information (PHI)
- Location data, camera, microphone, or contacts (and STWOKE never browses your photo library)
- Analytics, telemetry, advertising IDs, cookies, or third-party crash logs
- Inputs sent to third-party AI or cloud services

---

## 3. Data Stored Locally on Your Device

To function offline at the bedside, STWOKE stores only the following data **exclusively on your device**:

1. **App Preferences (`SharedPreferences` / iOS `UserDefaults`):**
   - Your Healthcare Professional (HCP) & Terms attestation status
   - Display and accessibility settings (theme, high-contrast mode, color-vision palette, text size, 24-hour clock, pediatric section toggle)
   - Local privacy timer preferences (Auto-Scrub hours and Auto-Purge days)
2. **De-Identified Local Case Packages (Local SQLite Database `stwoke_local_v1.db`):**
   - Sequential local case numbers (e.g., Case #1, #2 — no patient identifiers)
   - De-identified stroke workflow metrics (elapsed intervals, categorical time windows, clinical checkboxes, and serial NIHSS/PedNIHSS numerical scores)
3. **Optional User-Imported NIHSS Stimulus Images (`custom_nihss_plates/`):**
   - If you optionally choose to import your own licensed bedside stimulus images (e.g., action scene or naming sheet) via the operating system's standard file/photo picker (`file_picker`), STWOKE copies **only** the specific image file(s) you select into app-private local sandbox storage (`custom_nihss_plates/`) and stores the local file path in app preferences.
   - STWOKE never browses your photo library, never transmits imported images off your device, and allows you to delete or reset imported images at any time in **Settings & About**.

**Developer Access:** Because STWOKE has no servers, no backend, and no telemetry, the developer (`testyfishy`) has **zero access** to any data stored on your device.

---

## 4. Zero-PHI Protections & Local Data Controls

STWOKE includes built-in local privacy controls accessible in **Settings & About**:

- **No PHI Fields:** STWOKE intentionally omits fields for names, MRNs, dates of birth, phone numbers, or free-text patient notes. You must never enter PHI anywhere in the app.
- **Auto-Scrub Exact Timestamps:** Automatically converts exact clock timestamps into relative elapsed minutes and categorical windows after your selected interval (default: 24 hours; configurable to 12h, 24h, 48h, 72h, or manual).
- **Auto-Purge Archived Cases:** Optionally deletes archived local case packages automatically after 7, 14, or 30 days.
- **Instant Local Erasure:** You can permanently erase all local cases at any time using **Settings & About → Erase All Local Cases Now**, or by uninstalling the app from your device.

---

## 5. Device Permissions, Optional External Links & Third-Party SDKs

- **Zero Unnecessary Permissions:** Release builds of STWOKE request **no** internet, camera, microphone, location, contacts, Bluetooth, HealthKit, or sensor permissions. Optional custom NIHSS plate import uses the operating system's standard single-file picker without requesting broad photo-library access.
- **Optional External Reference Links:** STWOKE itself makes zero network requests and has no backend or telemetry. If you explicitly tap an external reference or support link (such as **"Open Official NINDS NIHSS PDF"** to `ninds.nih.gov` or repository/issue links to `github.com`), STWOKE hands that public URL to your device's system web browser, where your browser's own network connection and the external website's privacy policy apply.
- **Zero Third-Party Tracking SDKs:** STWOKE contains no advertising networks, analytics libraries, telemetry SDKs, social media SDKs, or cloud sync integrations.
- **Operating System Backups:** Depending on your device settings, your operating system (Apple iCloud Backup or Android Auto Backup) may include local app storage in device-level backups unless disabled by your device settings or app build configuration. Because STWOKE is designed for zero PHI, never enter patient-identifying information into the app, and manage device-level encryption and backups according to your institution's policies.

---

## 6. Intended Audience & Children's Privacy

STWOKE is intended strictly for **qualified healthcare professionals and clinical trainees** (18+ / licensed or supervised clinical personnel). It is not directed to patients or children under the age of 13 (or the applicable age of digital consent in your jurisdiction), and we knowingly collect no personal data from anyone of any age.

---

## 7. Data Retention & Deletion

Because all data lives strictly on your device and never leaves it:

- **Retention:** Data remains on your device only until scrubbed, auto-purged, manually deleted by you, or removed when you uninstall STWOKE.
- **Deletion:** You have full, immediate control to delete all stored case data inside the app (**Settings & About → Erase All Local Cases Now**) or remove all app data and preferences by uninstalling STWOKE.

---

## 8. Changes to This Privacy Policy

If STWOKE's privacy practices ever change, this Privacy Policy will be updated with a new Effective Date in the repository and in-app before any change takes effect.

---

## 9. Contact

If you have questions about this Privacy Policy or wish to report a privacy concern:

- **Private Security / Privacy Report:** https://github.com/testyfishy/STWOKE/security/advisories/new
- **Public Issues (no PHI):** https://github.com/testyfishy/STWOKE/issues
- **Maintainer Contact Email:** testyfishy@outlook.com
