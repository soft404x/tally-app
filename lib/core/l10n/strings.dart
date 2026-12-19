import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'strings_en.dart';
import 'strings_km.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of Strings
/// returned by `Strings.of(context)`.
///
/// Applications need to include `Strings.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/strings.dart';
///
/// return MaterialApp(
///   localizationsDelegates: Strings.localizationsDelegates,
///   supportedLocales: Strings.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the Strings.supportedLocales
/// property.
abstract class Strings {
  Strings(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static Strings of(BuildContext context) {
    return Localizations.of<Strings>(context, Strings)!;
  }

  static const LocalizationsDelegate<Strings> delegate = _StringsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('km'),
  ];

  /// No description provided for @app.
  ///
  /// In en, this message translates to:
  /// **'Tally'**
  String get app;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @customers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customers;

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Never forget who owes you.'**
  String get tagline;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get start;

  /// No description provided for @useBio.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint'**
  String get useBio;

  /// No description provided for @shop.
  ///
  /// In en, this message translates to:
  /// **'My shop'**
  String get shop;

  /// No description provided for @owed.
  ///
  /// In en, this message translates to:
  /// **'Total owed'**
  String get owed;

  /// No description provided for @collected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get collected;

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'collected this month'**
  String get monthly;

  /// No description provided for @todayPaid.
  ///
  /// In en, this message translates to:
  /// **'Collected today'**
  String get todayPaid;

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @reminders.
  ///
  /// In en, this message translates to:
  /// **'Gentle reminders'**
  String get reminders;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search name or phone'**
  String get search;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid up'**
  String get paid;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get open;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @telegram.
  ///
  /// In en, this message translates to:
  /// **'Telegram'**
  String get telegram;

  /// No description provided for @call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get call;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance due'**
  String get balance;

  /// No description provided for @credit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get credit;

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @due.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get due;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send statement'**
  String get send;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get add;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @seven.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get seven;

  /// No description provided for @thirty.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get thirty;

  /// No description provided for @photo.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photo;

  /// No description provided for @saveCredit.
  ///
  /// In en, this message translates to:
  /// **'Save credit'**
  String get saveCredit;

  /// No description provided for @savePayment.
  ///
  /// In en, this message translates to:
  /// **'Save payment'**
  String get savePayment;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @statement.
  ///
  /// In en, this message translates to:
  /// **'Statement'**
  String get statement;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share on Telegram'**
  String get share;

  /// No description provided for @pdf.
  ///
  /// In en, this message translates to:
  /// **'Save as PDF'**
  String get pdf;

  /// No description provided for @day.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get day;

  /// No description provided for @week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get week;

  /// No description provided for @month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get month;

  /// No description provided for @top.
  ///
  /// In en, this message translates to:
  /// **'Top overdue'**
  String get top;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @currencies.
  ///
  /// In en, this message translates to:
  /// **'Currencies'**
  String get currencies;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Reminder message'**
  String get message;

  /// No description provided for @reminder.
  ///
  /// In en, this message translates to:
  /// **'Please review your balance. Thank you!'**
  String get reminder;

  /// No description provided for @pin.
  ///
  /// In en, this message translates to:
  /// **'PIN lock'**
  String get pin;

  /// No description provided for @bio.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint'**
  String get bio;

  /// No description provided for @autoLock.
  ///
  /// In en, this message translates to:
  /// **'Auto-lock'**
  String get autoLock;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Backup & restore'**
  String get backupRestore;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Back up'**
  String get backup;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Replace ledger from backup'**
  String get restore;

  /// No description provided for @exportExcel.
  ///
  /// In en, this message translates to:
  /// **'Export to Excel'**
  String get exportExcel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted'**
  String get deleted;

  /// No description provided for @empty.
  ///
  /// In en, this message translates to:
  /// **'No records yet'**
  String get empty;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t complete this action. Please try again.'**
  String get error;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @invalid.
  ///
  /// In en, this message translates to:
  /// **'Check the entered value'**
  String get invalid;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Enter PIN'**
  String get unlock;

  /// No description provided for @newPin.
  ///
  /// In en, this message translates to:
  /// **'Set a 6-digit PIN'**
  String get newPin;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm PIN'**
  String get confirm;

  /// No description provided for @languages.
  ///
  /// In en, this message translates to:
  /// **'ខ្មែរ / English'**
  String get languages;

  /// No description provided for @success.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get success;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @khmer.
  ///
  /// In en, this message translates to:
  /// **'ខ្មែរ'**
  String get khmer;

  /// No description provided for @usd.
  ///
  /// In en, this message translates to:
  /// **'USD'**
  String get usd;

  /// No description provided for @khr.
  ///
  /// In en, this message translates to:
  /// **'KHR'**
  String get khr;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get remove;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @type.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get type;

  /// No description provided for @choose.
  ///
  /// In en, this message translates to:
  /// **'Choose a customer'**
  String get choose;

  /// No description provided for @enablePin.
  ///
  /// In en, this message translates to:
  /// **'Set a PIN first'**
  String get enablePin;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @erase.
  ///
  /// In en, this message translates to:
  /// **'Backspace'**
  String get erase;

  /// No description provided for @enableBio.
  ///
  /// In en, this message translates to:
  /// **'Enable fingerprint in Settings first'**
  String get enableBio;

  /// No description provided for @editEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get editEntry;

  /// No description provided for @customDate.
  ///
  /// In en, this message translates to:
  /// **'Choose due date'**
  String get customDate;

  /// No description provided for @clearDate.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get clearDate;

  /// No description provided for @remind.
  ///
  /// In en, this message translates to:
  /// **'Send reminder'**
  String get remind;

  /// No description provided for @lastShared.
  ///
  /// In en, this message translates to:
  /// **'Last shared'**
  String get lastShared;

  /// No description provided for @shareVia.
  ///
  /// In en, this message translates to:
  /// **'Share…'**
  String get shareVia;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @contact.
  ///
  /// In en, this message translates to:
  /// **'Add contact details'**
  String get contact;

  /// No description provided for @dialError.
  ///
  /// In en, this message translates to:
  /// **'Calling unavailable. Copy the number instead.'**
  String get dialError;

  /// No description provided for @missingBio.
  ///
  /// In en, this message translates to:
  /// **'Set up biometrics on this device or use your PIN.'**
  String get missingBio;

  /// No description provided for @wrongPin.
  ///
  /// In en, this message translates to:
  /// **'Incorrect PIN'**
  String get wrongPin;

  /// No description provided for @waitPin.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in 30 seconds.'**
  String get waitPin;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous period'**
  String get previous;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next period'**
  String get next;

  /// No description provided for @transactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactions;

  /// No description provided for @currentLate.
  ///
  /// In en, this message translates to:
  /// **'Currently overdue'**
  String get currentLate;

  /// No description provided for @photoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get photoRemove;

  /// No description provided for @choosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get choosePhoto;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @addFirst.
  ///
  /// In en, this message translates to:
  /// **'Add your first customer'**
  String get addFirst;

  /// No description provided for @invalidBackup.
  ///
  /// In en, this message translates to:
  /// **'Unable to restore this backup. Check the file and try again.'**
  String get invalidBackup;

  /// No description provided for @selectTelegram.
  ///
  /// In en, this message translates to:
  /// **'Choose Telegram in the share sheet to send the PDF.'**
  String get selectTelegram;

  /// No description provided for @paymentQr.
  ///
  /// In en, this message translates to:
  /// **'Payment QR'**
  String get paymentQr;

  /// No description provided for @receive.
  ///
  /// In en, this message translates to:
  /// **'Receive payment'**
  String get receive;

  /// No description provided for @qrSetup.
  ///
  /// In en, this message translates to:
  /// **'Use your bank’s reusable KHQR without a fixed amount. Check the displayed recipient before saving.'**
  String get qrSetup;

  /// No description provided for @qrInvalid.
  ///
  /// In en, this message translates to:
  /// **'This code failed KHQR validation.'**
  String get qrInvalid;

  /// No description provided for @qrUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t read the QR. Try a clear photo of one code.'**
  String get qrUnreadable;

  /// No description provided for @qrFixed.
  ///
  /// In en, this message translates to:
  /// **'Choose a reusable KHQR without a preset amount or expiry.'**
  String get qrFixed;

  /// No description provided for @qrMismatch.
  ///
  /// In en, this message translates to:
  /// **'This KHQR uses a different currency.'**
  String get qrMismatch;

  /// No description provided for @qrRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this payment QR?'**
  String get qrRemove;

  /// No description provided for @qrReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace QR'**
  String get qrReplace;

  /// No description provided for @qrAdd.
  ///
  /// In en, this message translates to:
  /// **'Add KHQR'**
  String get qrAdd;

  /// No description provided for @qrMissing.
  ///
  /// In en, this message translates to:
  /// **'Add a payment QR for this currency in Settings.'**
  String get qrMissing;

  /// No description provided for @qrCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the recipient in your banking app before using this QR.'**
  String get qrCheck;

  /// No description provided for @qrReminder.
  ///
  /// In en, this message translates to:
  /// **'Check your bank for the transfer before recording payment.'**
  String get qrReminder;

  /// No description provided for @confirmReceipt.
  ///
  /// In en, this message translates to:
  /// **'Confirm receipt'**
  String get confirmReceipt;

  /// No description provided for @amountReceived.
  ///
  /// In en, this message translates to:
  /// **'Amount received'**
  String get amountReceived;

  /// No description provided for @qrRestore.
  ///
  /// In en, this message translates to:
  /// **'Restoring clears local payment codes. Add your KHQR again after restoring.'**
  String get qrRestore;

  /// No description provided for @qrName.
  ///
  /// In en, this message translates to:
  /// **'KHQR'**
  String get qrName;
}

class _StringsDelegate extends LocalizationsDelegate<Strings> {
  const _StringsDelegate();

  @override
  Future<Strings> load(Locale locale) {
    return SynchronousFuture<Strings>(lookupStrings(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'km'].contains(locale.languageCode);

  @override
  bool shouldReload(_StringsDelegate old) => false;
}

Strings lookupStrings(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return StringsEn();
    case 'km':
      return StringsKm();
  }

  throw FlutterError(
    'Strings.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
