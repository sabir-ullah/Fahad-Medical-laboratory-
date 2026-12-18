# Changelog

## 0.2.1 - 2026-12-18

- Fahad Medical Laboratory branding: name, address, phone, report signatures, logo and icons.
- Moved from `package:flutter/material.dart` to `package:material_ui`.
- Installer: the setup file is written to the `installer` folder and uses the Fahad icon.

## 0.2.0 — Daily laboratory workflow

The workstation now stores patients, orders, results, and bills in a local SQLite database and can print a report.

### Added
- Sign-in with a local account. The first launch creates username `admin` and password `admin123`. Remember-me keeps that session on this computer.
- New Order: type a patient name and a referring doctor. An exact name match is reused. A new name is registered when the visit is saved. Tests can be added from the search box (Enter) or the quick-code chips.
- Results entry with live high, low, and critical flags, preview, and print. A report prints only after every result is filled or the test is marked unable to perform.
- Patients and referring doctors, test catalog, pending samples, verification, reports, billing, analytics export, letterhead settings, password change, database backup, and an activity list.
- Starter catalog: CBC, ESR, LFT, RFT, lipid profile, glucose, HbA1c, calcium, TSH, urine, blood group, HBsAg, HCV, and Widal. Prices are in Rs.
- PDF laboratory report, specimen labels, and receipt.

### Decisions
- Approval before print is off by default, so a small lab can print after result entry. Settings can turn that requirement on.
- Printed reports follow the Fahad Medical Laboratory blank-report template: navy section bars, teal column headers (Investigation / Result / Unit / Reference Interval), patient box, remarks, three signature columns, and the address footer bar. Letterhead fields come from Settings. The black banner logo is not placed on the PDF.
- Patient and doctor matching is an exact name (ignoring capitals). The same name plus the same phone is the same patient.

### Windows package
- Installer: `dist\FahadMedicalLaboratory-Setup-0.2.0.exe`
- Portable zip: `dist\FahadMedicalLaboratory-0.2.0-windows.zip`

## 0.1.0 — Milestone 1: Project scaffold

Desktop shell for Fahad Medical Laboratory. The app launches offline, with no database yet.

### Added
- Feature-first folders under `lib/features/` and shared code under `lib/app/` and `lib/core/`.
- Material 3 light and dark themes seeded from logo teal `#0F766E`. Theme choice is stored with `shared_preferences` (interface state only).
- `go_router` shell: dark sidebar, top bar, and placeholder screens for Dashboard, Patients, New Order, Pending Samples, Results Entry, Verification, Reports, Billing, Analytics, and Settings.
- Keyboard shortcuts: Ctrl+K / Ctrl+F search, Ctrl+N new order, Ctrl+B sidebar, Ctrl+P reserved for print, Ctrl+/ shortcut help, Esc closes dialogs.
- Window title "Fahad Medical Laboratory". Preferred size 1360×860, shrunk to fit the monitor work area, minimum 1024×720 when the screen is large enough.
- Logo at `assets/branding/logo.svg` (vector, used in the UI) and `assets/branding/logo.png` (the delivered raster).

### Decisions
- Packages resolved on Flutter 3.44.4 / Dart 3.12.2: `flutter_riverpod` 3.4.3, `go_router` 18.0.1, `window_manager` 0.5.2, `flutter_svg` 2.3.0, `shared_preferences` 2.5.5.
- No `google_fonts`. That package downloads font files. The UI uses the desktop system font.
- `flutter_svg` pulls in `http` so it can load remote SVGs. This app only loads the bundled asset and does not call the network.
- Linux and macOS runners were not generated. This machine has the Windows desktop target, and Windows is the install target for now.
- The Windows `.ico` is still the Flutter default. The delivered logo is a wide banner, so a square installer icon waits for the packaging milestone.

### Not built yet
- Local database, login, patients, catalog, orders, results, verification, PDFs, billing, charts, settings persistence, backup, and audit log.

### Windows package
- Installer: `dist\FahadMedicalLaboratory-Setup-0.1.0.exe`
- Portable zip: `dist\FahadMedicalLaboratory-0.1.0-windows.zip`
- Unpacked release: `build\windows\x64\runner\Release\fahad_medical_lab.exe` (the DLLs in that folder must stay beside the exe)
