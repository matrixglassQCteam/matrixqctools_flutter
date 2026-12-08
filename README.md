# QC Tools Flutter

An offline-first Flutter mobile companion to the QC Tools web app.

## Run

```sh
flutter pub get
flutter run
```

The app currently includes RG/CP, tempering, and DGU measurement forms.
Measurements are stored on-device in SQLite. Drafts are kept locally, and the
saved-record screen supports search, load, copy, delete, and QR sharing.

QR transfer uses the `matrix-qc-measurement` version 1 payload used by the web
app. Camera access is used only when scanning a measurement QR code.

The WTR screen is intentionally marked as coming soon because the current web
app does not yet define a water-testing form.
