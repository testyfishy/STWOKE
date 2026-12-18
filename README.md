# STWOKE

Offline AHA/ASA & ACC/AHA stroke guideline reference and NIHSS educational companion (Flutter) for **healthcare professionals and trainees**.

STWOKE is an **independent educational reference** — **not affiliated with or endorsed by** the AHA/ASA, ACC, NIH/NINDS, or U.S. FDA, and **not a medical device, clinical service, diagnostic tool, or drug dosing calculator**. Zero PHI is collected; provided **AS-IS** under GNU GPLv3. Independent clinical judgment and institutional protocols always supersede.

## What's in v1.3.0

- **iPhone Dual-Screen, Foldable & Split-View Adaptive Optimization:**
  - Hinge- and fold-aware 2-pane layouts (`>= 640dp`) with a live Code Stroke cockpit (Clock / NIHSS & BATHE on the left synced in real time with the 2026 AIS Decision Tree on the right), Master–Detail Flowsheets Hub (left topic rail + live right-pane flowsheet), Dual-Screen Examiner–Patient Bedside Stimuli mode, and hinge-safe dialogs.
  - Upgraded bedside ergonomics: `>= 44pt` touch targets on acute gates and flowsheet filter chips, WCAG AA/AAA light/dark & color-blind contrast hardening, and System Dynamic Type composition.
- **Stroke Flowsheets Hub (5 Offline AHA/ASA & ACC/AHA Reference Pathways):**
  - **Antiplatelet Therapy (DAPT vs SAPT)** — interactive 2026 AHA/ASA AIS §4.8 Figure 4 acute flowchart plus secondary prevention & structural pathways (AF+OAC harm §4.8.11, severe ICAS 90-d DAPT & PTAS harm, Carotid CEA ≤2 wk / no <48 h CEA, PFO closure, Dissection, IV agents, and 2024 PriPrev §8).
  - **Anticoagulation Reinitiation** — 2026 AIS §4.8.11 & §4.9 (ELAN/OPTIMAS/TIMING), cryptogenic AFib screening (CRYSTAL-AF/EMBRACE), valvular/LVT/LVAD/cancer/APS/dissection/thrombophilia (2021 SecPrev), 2022 ICH §9.1.1 & §9.1.3, and 2024 PriPrev.
  - **Blood Pressure Goals** — 2026 AIS §4.3 & Table 7 (IVT/EVT/Permissive HTN + Tables 5–6 sICH/angioedema readiness), 2025 AHA/ACC High Blood Pressure (Acute ICH §5.3.9.1 COR 2a A 130 to <140 × ≥7 d; chronic <130/80 & <120 nuance with acute/ICAS carve-outs; PREVENT), 2022 ICH §5.1, 2021 SecPrev §4.2 & ICAS §5.1.1, and 2024 PriPrev §4.6.
  - **Hyperlipidemia & Dyslipidemia Therapy** — 2026 ACC/AHA/Multisociety Dyslipidemia (Very High-Risk ASCVD LDL-C <55 mg/dL & non-HDL-C <85 vs <70; flexible ezetimibe/PCSK9 mAb/bempedoic acid/inclisiran; universal Lp(a); ApoB; PREVENT-ASCVD), 2021 SecPrev §4.3 & §5.1.1–§5.1.3, 2022 ICH §9.1.4, and 2024 PriPrev §4.7.
  - **Diabetes & Glycemic Targets** — 2026 AIS §4.5 & §4.6.1 (<60 rescue, 140–180, SHINE 80–130 COR 3: No Benefit), 2022 ICH §5.3.5 (QASC/NICE-SUGAR), 2021 SecPrev §4.4 (HbA1c ≤7%, GLP-1 RA/SGLT2i, IRIS pioglitazone), and 2024 PriPrev §4.5 (GLP-1 RA COR 1 A, HbA1c ≤6.5% COR 3: No Benefit).
- **Acute Stroke Reference & Bedside NIHSS Companion:** Serial NIHSS/PedNIHSS scoring & delta display across 6 bedside languages, rapid stroke-code timers, ASPECTS 10-region map, mandatory pre-IVT/EVT safety prerequisite gates, and all 6 authoritative guidelines (`2026 AIS`, `2026 Dyslipidemia`, `2025 HTN`, `2024 PriPrev`, `2022 ICH`, `2021 SecPrev`) + FDA TNKase USPI (Rev. 02/2025).
- **Zero-PHI & 100% Offline:** No patient identifiers, no network permissions in release builds, local SQLite storage with automatic timestamp scrubbing and optional auto-purge, plus optional local-only custom NIHSS plate import stored strictly in the app sandbox.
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
