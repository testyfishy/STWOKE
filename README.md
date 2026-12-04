# STWOKE

Offline AHA/ASA stroke guideline reference and NIHSS educational companion (Flutter) for **healthcare professionals and trainees**.

STWOKE is **not a medical device, clinical service, diagnostic tool, or drug dosing calculator**. Zero PHI is collected; provided **AS-IS** under GNU GPLv3. Independent clinical judgment and institutional protocols always supersede.

## What's in v1.1

- **Stroke Decision Trees Hub (4 Verbatim-Verified AHA/ASA Pathways):**
  - **Antiplatelet Therapy (DAPT vs SAPT)** — interactive 2026 AHA/ASA AIS §4.8 Figure 4 flowchart.
  - **Anticoagulation Reinitiation** — 2026 AIS §4.9 (ELAN/OPTIMAS/TIMING), 2021 SecPrev, 2022 ICH §9.1.1 & §9.1.3, and 2024 PriPrev.
  - **Blood Pressure Goals** — 2026 AIS §4.3 & Table 7 (IVT/EVT/Permissive HTN), 2022 ICH §5.1, 2021 SecPrev §4.2 & ICAS §5.1.1, and 2024 PriPrev §4.6.
  - **Hyperlipidemia & Statin Therapy** — 2021 SecPrev §4.3 (SPARCL/TST/REDUCE-IT), 2022 ICH §9.1.4, and 2024 PriPrev §4.7.
- **Acute Stroke Reference & Bedside NIHSS Companion:** Serial NIHSS/PedNIHSS scoring & delta display, rapid stroke-code timers, ASPECTS 10-region map, and 2026 AHA/ASA AIS + FDA TNKase (Rev. 02/2025) reference pathways.
- **Zero-PHI & 100% Offline:** No patient identifiers, no network permissions in release builds, local SQLite storage with automatic timestamp scrubbing and optional auto-purge.
- **Development:** Built with AI assistance (app code, UI, and original, non-validated NIHSS bedside line art).

## Distribution

- **Android:** Signed release APKs published via [GitHub Releases](https://github.com/testyfishy/STWOKE/releases).
- **iOS:** Distributed via Apple **TestFlight** (maintained by `@testyfishy`).

## Run Locally

```bash
flutter pub get
flutter test
flutter run
```

## Legal, Contributing & Security

- **Terms & Privacy:** See [TERMS_OF_SERVICE.md](TERMS_OF_SERVICE.md) and [PRIVACY_POLICY.md](PRIVACY_POLICY.md) (full offline copies are bundled in-app).
- **Issues only:** Pull requests are restricted to the repository owner (`@testyfishy`); external PRs are closed automatically. Please open an [Issue](https://github.com/testyfishy/STWOKE/issues/new/choose) for bugs, guideline feedback, or feature requests. See [CONTRIBUTING.md](CONTRIBUTING.md).
- **Private reports:** Report security, clinical-safety, or privacy issues privately via [SECURITY.md](SECURITY.md). Never post PHI or copyrighted PDFs.

## License

Licensed under the [GNU General Public License v3.0](LICENSE), provided **AS-IS** without warranty. Official GitHub Releases (signed Android APK) and iOS TestFlight distributions are maintained by `@testyfishy`.
