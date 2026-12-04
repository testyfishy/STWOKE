# STWOKE

Offline-first, zero-PHI acute stroke & NIHSS clinical decision support app (Flutter) for **healthcare professionals**.

- **Zero-PHI:** No patient identifiers; local SQLite storage with timestamp scrubbing.
- **Clinical Reference:** Serial NIHSS/PedNIHSS, rapid stroke-code timers, and 2026 AHA/ASA AIS & FDA TNKase clinical reference pathways. For qualified healthcare professionals only — verify against institutional protocols.
- **Development:** Built with AI assistance (app and original, non-validated NIHSS bedside line art).

## Run Locally

```bash
flutter pub get
flutter test
flutter run
```

## Contributing & Security

- **Issues only:** Pull requests are restricted to the repository owner (`@testyfishy`); external PRs are closed automatically. Please open an [Issue](https://github.com/testyfishy/STWOKE/issues/new/choose) for bugs, guideline feedback, or feature requests. See [CONTRIBUTING.md](CONTRIBUTING.md).
- **Private reports:** Report security, clinical-safety, or privacy issues privately via [SECURITY.md](SECURITY.md). Never post PHI or copyrighted PDFs.

## License

Licensed under the [GNU General Public License v3.0](LICENSE). Official App Store / Google Play releases are maintained by `@testyfishy`.
