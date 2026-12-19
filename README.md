# Tally

An offline-only Flutter ledger for Cambodian shops. The app opens in Khmer. Tap **ខ្មែរ / English** on the welcome screen or change the language in Settings.

## Offline operation

Customers, entries, reports, QR validation, PDF generation and spreadsheet export run on the device. Tally has no backend, account login, analytics, automatic sync or bank connection. Confirm receipts manually.

Use **Backup & restore** to save a local copy. Choose on-device storage in the file picker. Any external destination is controlled by the phone and the user. Calling, opening Telegram and sharing are optional handoffs to other apps that may need connectivity.

Android release builds explicitly exclude Internet permission. Flutter debug and profile builds use it for development tooling.

## Setup

Built with Flutter 3.50.2 stable and Dart 3.14.2. Install the Android SDK for Android or Xcode with an iOS simulator for iOS. Use `flutter doctor` to check the local toolchain.

```sh
flutter pub get
flutter run
```

For fictional Khmer customers on a **new debug database**, run `flutter run --dart-define=DEMO=true`. The seed runs once when Drift creates the database. Use a separate emulator or simulator for demos. Existing ledgers keep their data.

## Daily use

- In Customers, tap **+ Customer** and enter a name. Phone and Telegram username are optional.
- Open a customer, tap **Credit** or **Payment**, enter a digit and save. The center plus button opens the same form with a customer picker.
- Credits default to seven days. Tap a selected due period to clear it. Use the calendar to choose a custom due date. The camera icon takes a receipt photo or attaches an image from the library. The note icon opens a text field.
- Tap a history entry to edit its amount, customer, type, currency, notes, due date or attachment. Saving retains the original transaction timestamp. Long-press a photo entry for a full-size preview.
- Use **Send reminder** on an outstanding account to preview the shop message and balances, then copy it or choose a sharing app. The last shared date tracks successful system share actions for messages and statements. It cannot confirm recipient delivery.
- Use the delete icon in History and **Undo** in the confirmation bar to reverse a deletion.
- Send statement opens a preview. **Share on Telegram** creates a PDF and opens the system share sheet. Choose Telegram and the recipient there. The preview and PDF include the configured KHQR for each currency with a positive balance.
- Set the shop name, preferred currency and reminder text in Settings. Enable a six-digit PIN before enabling biometric unlock. Auto-lock activates when the app enters the background.
- **Backup & restore** saves a local JSON file containing shop details, customer records, ledger history including soft deletions, reminder logs and attached photos. Restore replaces those records in a transaction after confirmation. PIN and biometric settings stay on the device. The JSON is unencrypted and contains private shop data. Store it in a private location.
- Settings exports the active ledger to XLSX. Reports exports the selected currency and date range. Use the arrows for past periods, tap the date label to return to the current period, and expand Transactions to open the corresponding customers. Excel stores the amount in major units and the currency in a separate column.

## Receive a KHQR payment

1. Open **Settings → Payment QR**. Pick a USD or KHR slot, then choose a clear photo or take one with the camera. Use a reusable bank-issued KHQR with no fixed amount or expiry.
2. Check the recipient and currency before saving. Tally checks the format and checksum offline and stores a clean QR image locally. Confirm the recipient with your bank. Tally cannot verify bank ownership or settlement.
3. Open a customer with an outstanding balance and choose **Receive payment**. Choose a currency if they owe both. Tap the code for fullscreen display.
4. After checking your bank, choose **Confirm receipt**. Enter the actual amount received for a partial payment, or keep the full balance. Confirm to create one payment in history. Opening the code, sharing the PDF and cancelling the dialog leave the balance unchanged.

QR images stay out of JSON backups. Restoring a backup clears the current payment destinations. Add the shop’s codes again before accepting payments.

## Architecture

- `lib/core` contains theme tokens, integer money formatting, get_it registrations and ARB translations. Flutter generates the localization classes from the two ARB files.
- `lib/shared_widgets` contains the gradient layout, navigation, cards, keypad and common form controls.
- `lib/data` contains the Drift SQLite schema, queries, repository, backup and workbook writer. Schema version 2 adds a local payment code table to the existing four tables and preserves existing records on upgrade. The repository reads and writes local SQLite data.
- `lib/features` groups the screens by task. LedgerCubit reloads a consistent snapshot after mutations. CustomersCubit holds search and filter state. GoRouter manages the tab shell, detail pages and editor. Secure storage holds lock settings and local_auth handles biometric verification.
- Assets bundle Fredoka, Nunito and Kantumruy Pro with their licenses. PDF generation uses Flutter text shaping to preserve Khmer clusters. Statement lines are rendered as images, so their text cannot be selected. Page numbering embeds Kantumruy Pro.

### Ledger rules

USD uses integer cents and KHR uses integer riel. Each currency has an independent credit total minus payments, excluding deleted entries. A customer is overdue if a credit due before local midnight has a positive outstanding balance in its currency. A customer’s overpayment never reduces another customer's amount owed.

Home shows monthly collections divided by monthly collections plus current outstanding debt in the shop’s default currency. Reports group the current day in four-hour intervals, the week from Monday and the month in seven-day intervals. Top overdue sorts by the default currency balance, breaking ties with the other currency. There is no exchange-rate conversion.

## Verification

```sh
flutter analyze
flutter test
flutter test integration_test/ledger_test.dart -d <simulator-id>
flutter build apk --debug
flutter build ios --simulator --debug
```

The simulator test runs a separate temporary ledger with fictional data. Run the app normally with `flutter run` after integration testing.

Tests cover integer amounts, due dates, Cubit state, SQLite delete and undo, backup rollback, photos, XLSX, a multi-page Khmer PDF, and both language flows at 390 × 844. Check biometric prompts, gallery permissions, file pickers, calls and Telegram sharing on physical devices with fictional data.

The interface follows the supplied written design. The Figma frames were inaccessible during implementation, so exact artwork, sample customers and pixel alignment still need comparison.
