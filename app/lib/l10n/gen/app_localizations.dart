import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pcm.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pcm'),
  ];

  /// No description provided for @iAgreeTo.
  ///
  /// In en, this message translates to:
  /// **'I agree to the'**
  String get iAgreeTo;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @and.
  ///
  /// In en, this message translates to:
  /// **'and'**
  String get and;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @termsDraftNote.
  ///
  /// In en, this message translates to:
  /// **'Test version. This is a draft to be reviewed before a public launch.'**
  String get termsDraftNote;

  /// No description provided for @numberNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This number can\'t receive codes yet. While the app is being tested, each number has to be added in Twilio first.'**
  String get numberNotAllowed;

  /// No description provided for @methodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get methodCash;

  /// No description provided for @methodTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get methodTransfer;

  /// No description provided for @methodPos.
  ///
  /// In en, this message translates to:
  /// **'POS'**
  String get methodPos;

  /// No description provided for @methodMobileMoney.
  ///
  /// In en, this message translates to:
  /// **'Mobile money'**
  String get methodMobileMoney;

  /// No description provided for @paymentUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get paymentUnpaid;

  /// No description provided for @paymentPartlyPaid.
  ///
  /// In en, this message translates to:
  /// **'Partly paid'**
  String get paymentPartlyPaid;

  /// No description provided for @paymentPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paymentPaid;

  /// No description provided for @payment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment;

  /// No description provided for @recordPayment.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get recordPayment;

  /// No description provided for @amountReceived.
  ///
  /// In en, this message translates to:
  /// **'Amount received'**
  String get amountReceived;

  /// No description provided for @amountPaid.
  ///
  /// In en, this message translates to:
  /// **'Amount paid'**
  String get amountPaid;

  /// No description provided for @balanceDue.
  ///
  /// In en, this message translates to:
  /// **'Balance due'**
  String get balanceDue;

  /// No description provided for @balanceDueAmount.
  ///
  /// In en, this message translates to:
  /// **'Balance due: {amount}'**
  String balanceDueAmount(String amount);

  /// No description provided for @fullBalance.
  ///
  /// In en, this message translates to:
  /// **'Full balance · {amount}'**
  String fullBalance(String amount);

  /// No description provided for @paidWith.
  ///
  /// In en, this message translates to:
  /// **'Paid with'**
  String get paidWith;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @moreThanBalance.
  ///
  /// In en, this message translates to:
  /// **'That\'s more than the balance of {amount}'**
  String moreThanBalance(String amount);

  /// No description provided for @removePaymentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this {amount} payment?'**
  String removePaymentConfirm(String amount);

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @whoOwesYou.
  ///
  /// In en, this message translates to:
  /// **'Who owes you'**
  String get whoOwesYou;

  /// No description provided for @totalOwed.
  ///
  /// In en, this message translates to:
  /// **'{amount} owed in total'**
  String totalOwed(String amount);

  /// No description provided for @nobodyOwesYou.
  ///
  /// In en, this message translates to:
  /// **'Nobody owes you money right now. Well done!'**
  String get nobodyOwesYou;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @searchCustomers.
  ///
  /// In en, this message translates to:
  /// **'Search saved customers'**
  String get searchCustomers;

  /// No description provided for @removeCustomer.
  ///
  /// In en, this message translates to:
  /// **'Remove customer'**
  String get removeCustomer;

  /// No description provided for @walkInNote.
  ///
  /// In en, this message translates to:
  /// **'No customer added. This sale will show as a walk-in customer.'**
  String get walkInNote;

  /// No description provided for @invoiceUpdated.
  ///
  /// In en, this message translates to:
  /// **'Invoice updated'**
  String get invoiceUpdated;

  /// No description provided for @moreThanYesterday.
  ///
  /// In en, this message translates to:
  /// **'{amount} more than yesterday'**
  String moreThanYesterday(String amount);

  /// No description provided for @lessThanYesterday.
  ///
  /// In en, this message translates to:
  /// **'{amount} less than yesterday'**
  String lessThanYesterday(String amount);

  /// No description provided for @sameAsYesterday.
  ///
  /// In en, this message translates to:
  /// **'Same as yesterday'**
  String get sameAsYesterday;

  /// No description provided for @last7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get last7Days;

  /// No description provided for @unfinishedInvoice.
  ///
  /// In en, this message translates to:
  /// **'Unfinished invoice'**
  String get unfinishedInvoice;

  /// No description provided for @itemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemsCount(int count);

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @moreUnfinished.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String moreUnfinished(int count);

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @invoiceHeading.
  ///
  /// In en, this message translates to:
  /// **'INVOICE'**
  String get invoiceHeading;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @billTo.
  ///
  /// In en, this message translates to:
  /// **'Bill to'**
  String get billTo;

  /// No description provided for @walkInCustomerOnInvoice.
  ///
  /// In en, this message translates to:
  /// **'Walk-in customer'**
  String get walkInCustomerOnInvoice;

  /// No description provided for @thankYou.
  ///
  /// In en, this message translates to:
  /// **'Thank you for your business!'**
  String get thankYou;

  /// No description provided for @madeWith.
  ///
  /// In en, this message translates to:
  /// **'Made with VoiceInvoice'**
  String get madeWith;

  /// No description provided for @scanToCheck.
  ///
  /// In en, this message translates to:
  /// **'Scan to check this invoice'**
  String get scanToCheck;

  /// No description provided for @print.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get print;

  /// No description provided for @downloadPdf.
  ///
  /// In en, this message translates to:
  /// **'Download PDF'**
  String get downloadPdf;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @sendOnWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Send on WhatsApp'**
  String get sendOnWhatsApp;

  /// No description provided for @whatsAppMessage.
  ///
  /// In en, this message translates to:
  /// **'Hello {customer}, here is your invoice {number} from {business}. Total: {total}. Thank you!'**
  String whatsAppMessage(
    String customer,
    String number,
    String business,
    String total,
  );

  /// No description provided for @couldNotOpenWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open WhatsApp on this device'**
  String get couldNotOpenWhatsApp;

  /// No description provided for @customer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customer;

  /// No description provided for @items.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get items;

  /// No description provided for @editItem.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get editItem;

  /// No description provided for @itemName.
  ///
  /// In en, this message translates to:
  /// **'Item name'**
  String get itemName;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @noItemsYet.
  ///
  /// In en, this message translates to:
  /// **'No items yet. Tap a product below or add an item.'**
  String get noItemsYet;

  /// No description provided for @quickAdd.
  ///
  /// In en, this message translates to:
  /// **'Tap to add'**
  String get quickAdd;

  /// No description provided for @subtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get subtotal;

  /// No description provided for @generateInvoice.
  ///
  /// In en, this message translates to:
  /// **'Generate invoice'**
  String get generateInvoice;

  /// No description provided for @saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get saveChanges;

  /// No description provided for @statusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get statusDraft;

  /// No description provided for @statusGenerated.
  ///
  /// In en, this message translates to:
  /// **'Generated'**
  String get statusGenerated;

  /// No description provided for @statusShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get statusShared;

  /// No description provided for @statusArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get statusArchived;

  /// No description provided for @draftSavedAutomatically.
  ///
  /// In en, this message translates to:
  /// **'Draft · saved as you go'**
  String get draftSavedAutomatically;

  /// No description provided for @issuedOn.
  ///
  /// In en, this message translates to:
  /// **'Issued {date}'**
  String issuedOn(String date);

  /// No description provided for @invoiceReady.
  ///
  /// In en, this message translates to:
  /// **'Invoice {number} is ready'**
  String invoiceReady(String number);

  /// No description provided for @addAtLeastOneItem.
  ///
  /// In en, this message translates to:
  /// **'Add at least one item first'**
  String get addAtLeastOneItem;

  /// No description provided for @chooseCustomer.
  ///
  /// In en, this message translates to:
  /// **'Choose customer'**
  String get chooseCustomer;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @addNewCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add new customer'**
  String get addNewCustomer;

  /// No description provided for @lineTotal.
  ///
  /// In en, this message translates to:
  /// **'Line total'**
  String get lineTotal;

  /// No description provided for @quantityTimesPrice.
  ///
  /// In en, this message translates to:
  /// **'{quantity} × {price}'**
  String quantityTimesPrice(String quantity, String price);

  /// No description provided for @invalidQuantityPositive.
  ///
  /// In en, this message translates to:
  /// **'Enter a number bigger than 0'**
  String get invalidQuantityPositive;

  /// No description provided for @fromYourProducts.
  ///
  /// In en, this message translates to:
  /// **'From your products'**
  String get fromYourProducts;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @signOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sign out of VoiceInvoice on this device?'**
  String get signOutConfirm;

  /// No description provided for @signedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {account}'**
  String signedInAs(String account);

  /// No description provided for @selectOne.
  ///
  /// In en, this message translates to:
  /// **'Select one'**
  String get selectOne;

  /// No description provided for @invoiceCodeNote.
  ///
  /// In en, this message translates to:
  /// **'NB: Your invoices are numbered like {number}. The code comes from your business name and can\'t be changed.'**
  String invoiceCodeNote(String number);

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'VoiceInvoice'**
  String get appTitle;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Make invoices with your voice'**
  String get loginSubtitle;

  /// No description provided for @usePhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Use phone number'**
  String get usePhoneNumber;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @signInNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Sign-in is not connected yet. Add the Supabase keys to turn it on.'**
  String get signInNotConnected;

  /// No description provided for @signInFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in. Please try again.'**
  String get signInFailed;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Please try again.'**
  String get networkError;

  /// No description provided for @tooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Please wait a little and try again.'**
  String get tooManyAttempts;

  /// No description provided for @enterPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number'**
  String get enterPhoneTitle;

  /// No description provided for @enterPhoneSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We\'ll text you a code to confirm it\'s you.'**
  String get enterPhoneSubtitle;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @enterCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get enterCodeTitle;

  /// No description provided for @codeSentTo.
  ///
  /// In en, this message translates to:
  /// **'Sent to {phone}'**
  String codeSentTo(String phone);

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCode;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds}s'**
  String resendIn(int seconds);

  /// No description provided for @codeInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired'**
  String get codeInvalid;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @businessSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your business'**
  String get businessSetupTitle;

  /// No description provided for @businessSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Customers see this on every invoice.'**
  String get businessSetupSubtitle;

  /// No description provided for @verifiedAtSignIn.
  ///
  /// In en, this message translates to:
  /// **'Verified when you signed in'**
  String get verifiedAtSignIn;

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @createInvoice.
  ///
  /// In en, this message translates to:
  /// **'Create an invoice'**
  String get createInvoice;

  /// No description provided for @shortcuts.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get shortcuts;

  /// No description provided for @business.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get business;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @recentInvoices.
  ///
  /// In en, this message translates to:
  /// **'Recent invoices'**
  String get recentInvoices;

  /// No description provided for @noInvoicesYet.
  ///
  /// In en, this message translates to:
  /// **'Your invoices will show here.'**
  String get noInvoicesYet;

  /// No description provided for @businessProfile.
  ///
  /// In en, this message translates to:
  /// **'Business profile'**
  String get businessProfile;

  /// No description provided for @businessName.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get businessName;

  /// No description provided for @phoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneNumber;

  /// No description provided for @businessPhone.
  ///
  /// In en, this message translates to:
  /// **'Business phone number'**
  String get businessPhone;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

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

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'(optional)'**
  String get optional;

  /// No description provided for @moreDetails.
  ///
  /// In en, this message translates to:
  /// **'More shop details'**
  String get moreDetails;

  /// No description provided for @shopAddress.
  ///
  /// In en, this message translates to:
  /// **'Shop address'**
  String get shopAddress;

  /// No description provided for @businessType.
  ///
  /// In en, this message translates to:
  /// **'Business type'**
  String get businessType;

  /// No description provided for @businessTypeProvisions.
  ///
  /// In en, this message translates to:
  /// **'Provisions & foodstuff'**
  String get businessTypeProvisions;

  /// No description provided for @businessTypeFashion.
  ///
  /// In en, this message translates to:
  /// **'Fashion & clothing'**
  String get businessTypeFashion;

  /// No description provided for @businessTypeElectronics.
  ///
  /// In en, this message translates to:
  /// **'Phones & electronics'**
  String get businessTypeElectronics;

  /// No description provided for @businessTypeBeauty.
  ///
  /// In en, this message translates to:
  /// **'Beauty & cosmetics'**
  String get businessTypeBeauty;

  /// No description provided for @businessTypeBuilding.
  ///
  /// In en, this message translates to:
  /// **'Building materials'**
  String get businessTypeBuilding;

  /// No description provided for @businessTypeFood.
  ///
  /// In en, this message translates to:
  /// **'Food & drinks'**
  String get businessTypeFood;

  /// No description provided for @businessTypePharmacy.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy & health'**
  String get businessTypePharmacy;

  /// No description provided for @businessTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get businessTypeOther;

  /// No description provided for @storefrontPhoto.
  ///
  /// In en, this message translates to:
  /// **'Shop photo'**
  String get storefrontPhoto;

  /// No description provided for @storefrontPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Also used as your profile picture'**
  String get storefrontPhotoHint;

  /// No description provided for @certificatePhoto.
  ///
  /// In en, this message translates to:
  /// **'Certificate of ownership'**
  String get certificatePhoto;

  /// No description provided for @certificatePhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Used to verify your business'**
  String get certificatePhotoHint;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get changePhoto;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Please fill this'**
  String get fieldRequired;

  /// No description provided for @invalidPhone.
  ///
  /// In en, this message translates to:
  /// **'This phone number is not correct'**
  String get invalidPhone;

  /// No description provided for @invalidPrice.
  ///
  /// In en, this message translates to:
  /// **'Enter a correct price'**
  String get invalidPrice;

  /// No description provided for @invalidQuantity.
  ///
  /// In en, this message translates to:
  /// **'Enter a correct number'**
  String get invalidQuantity;

  /// No description provided for @todaySales.
  ///
  /// In en, this message translates to:
  /// **'Today\'s sales'**
  String get todaySales;

  /// No description provided for @outstandingDebts.
  ///
  /// In en, this message translates to:
  /// **'Money people owe you'**
  String get outstandingDebts;

  /// No description provided for @newInvoice.
  ///
  /// In en, this message translates to:
  /// **'New invoice'**
  String get newInvoice;

  /// No description provided for @customers.
  ///
  /// In en, this message translates to:
  /// **'Customers'**
  String get customers;

  /// No description provided for @products.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get products;

  /// No description provided for @addProduct.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get addProduct;

  /// No description provided for @editProduct.
  ///
  /// In en, this message translates to:
  /// **'Edit product'**
  String get editProduct;

  /// No description provided for @productName.
  ///
  /// In en, this message translates to:
  /// **'Product name'**
  String get productName;

  /// No description provided for @pricePerUnit.
  ///
  /// In en, this message translates to:
  /// **'Price per unit (₦)'**
  String get pricePerUnit;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @quantityInStock.
  ///
  /// In en, this message translates to:
  /// **'Quantity in stock'**
  String get quantityInStock;

  /// No description provided for @noProductsYet.
  ///
  /// In en, this message translates to:
  /// **'No products yet. Add the things you sell.'**
  String get noProductsYet;

  /// No description provided for @productExists.
  ///
  /// In en, this message translates to:
  /// **'{name} is already in your products'**
  String productExists(String name);

  /// No description provided for @perUnit.
  ///
  /// In en, this message translates to:
  /// **'per {unit}'**
  String perUnit(String unit);

  /// No description provided for @inStock.
  ///
  /// In en, this message translates to:
  /// **'{quantity} in stock'**
  String inStock(String quantity);

  /// No description provided for @addCustomer.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get addCustomer;

  /// No description provided for @editCustomer.
  ///
  /// In en, this message translates to:
  /// **'Edit customer'**
  String get editCustomer;

  /// No description provided for @customerName.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get customerName;

  /// No description provided for @referenceAuto.
  ///
  /// In en, this message translates to:
  /// **'A reference number is created automatically'**
  String get referenceAuto;

  /// No description provided for @referenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Reference: {reference}'**
  String referenceLabel(String reference);

  /// No description provided for @noCustomersYet.
  ///
  /// In en, this message translates to:
  /// **'No customers yet.'**
  String get noCustomersYet;

  /// No description provided for @walkInCustomer.
  ///
  /// In en, this message translates to:
  /// **'Walk-in Customer'**
  String get walkInCustomer;

  /// No description provided for @phoneBelongsTo.
  ///
  /// In en, this message translates to:
  /// **'This phone number belongs to {name}'**
  String phoneBelongsTo(String name);

  /// No description provided for @similarCustomer.
  ///
  /// In en, this message translates to:
  /// **'You already have a customer called {name}. Save anyway?'**
  String similarCustomer(String name);

  /// No description provided for @saveAnyway.
  ///
  /// In en, this message translates to:
  /// **'Save anyway'**
  String get saveAnyway;

  /// No description provided for @deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String deleteConfirm(String name);

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get somethingWentWrong;

  /// No description provided for @speak.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get speak;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @addItem.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItem;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @voiceNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'Voice needs internet. You can type instead.'**
  String get voiceNeedsInternet;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @syncUpToDate.
  ///
  /// In en, this message translates to:
  /// **'All changes backed up'**
  String get syncUpToDate;

  /// No description provided for @syncSyncing.
  ///
  /// In en, this message translates to:
  /// **'Backing up…'**
  String get syncSyncing;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change waiting to back up} other{{count} changes waiting to back up}}'**
  String syncPending(int count);

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline. Your changes are saved on this device.'**
  String get syncOffline;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup paused. It will try again.'**
  String get syncFailed;

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'A new version is ready'**
  String get updateReady;

  /// No description provided for @update.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get update;

  /// No description provided for @later.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get later;

  /// No description provided for @speakItems.
  ///
  /// In en, this message translates to:
  /// **'Speak items'**
  String get speakItems;

  /// No description provided for @voiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Say what you sold'**
  String get voiceTitle;

  /// No description provided for @voiceExample.
  ///
  /// In en, this message translates to:
  /// **'For example: “Two bags of rice for 40,000 and three tins of milk, 500 each”'**
  String get voiceExample;

  /// No description provided for @voiceTapToSpeak.
  ///
  /// In en, this message translates to:
  /// **'Tap the mic and speak'**
  String get voiceTapToSpeak;

  /// No description provided for @voiceListening.
  ///
  /// In en, this message translates to:
  /// **'Listening… tap to stop'**
  String get voiceListening;

  /// No description provided for @voiceHeard.
  ///
  /// In en, this message translates to:
  /// **'What I heard. You can correct it.'**
  String get voiceHeard;

  /// No description provided for @voiceTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Or type it here'**
  String get voiceTypeHint;

  /// No description provided for @voiceItemsFound.
  ///
  /// In en, this message translates to:
  /// **'Items found'**
  String get voiceItemsFound;

  /// No description provided for @voiceNoItems.
  ///
  /// In en, this message translates to:
  /// **'No items yet. Say how many, the item and the price.'**
  String get voiceNoItems;

  /// No description provided for @voiceCheckThis.
  ///
  /// In en, this message translates to:
  /// **'Check this'**
  String get voiceCheckThis;

  /// No description provided for @voiceAddPrice.
  ///
  /// In en, this message translates to:
  /// **'Add a price'**
  String get voiceAddPrice;

  /// No description provided for @voiceAddItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Add items} =1{Add 1 item} other{Add {count} items}}'**
  String voiceAddItems(int count);

  /// No description provided for @voiceItemsAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item added} other{{count} items added}}'**
  String voiceItemsAdded(int count);

  /// No description provided for @voiceUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Voice doesn’t work in this browser. Use Chrome, or type below.'**
  String get voiceUnsupported;

  /// No description provided for @voiceMicBlocked.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone for this site, then tap the mic again.'**
  String get voiceMicBlocked;

  /// No description provided for @voiceNoMic.
  ///
  /// In en, this message translates to:
  /// **'No microphone found.'**
  String get voiceNoMic;

  /// No description provided for @voiceNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'I didn’t hear anything. Tap the mic and try again.'**
  String get voiceNoSpeech;

  /// No description provided for @voiceError.
  ///
  /// In en, this message translates to:
  /// **'Voice stopped. Tap the mic to try again.'**
  String get voiceError;

  /// No description provided for @voiceCreateInvoice.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Create invoice} =1{Create invoice with 1 item} other{Create invoice with {count} items}}'**
  String voiceCreateInvoice(int count);

  /// No description provided for @signUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your account'**
  String get signUpTitle;

  /// No description provided for @signUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Make invoices with your voice. Free to try.'**
  String get signUpSubtitle;

  /// No description provided for @logInTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get logInTitle;

  /// No description provided for @logInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Log in to see your invoices.'**
  String get logInSubtitle;

  /// No description provided for @yourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get yourName;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get passwordHint;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get createAccount;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get logIn;

  /// No description provided for @orDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orDivider;

  /// No description provided for @haveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get haveAccount;

  /// No description provided for @newHere.
  ///
  /// In en, this message translates to:
  /// **'New here?'**
  String get newHere;

  /// No description provided for @createOne.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get createOne;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get invalidEmail;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Use at least 6 characters'**
  String get passwordTooShort;

  /// No description provided for @wrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Wrong email or password'**
  String get wrongPassword;

  /// No description provided for @emailTaken.
  ///
  /// In en, this message translates to:
  /// **'This email already has an account. Log in instead.'**
  String get emailTaken;

  /// No description provided for @checkEmail.
  ///
  /// In en, this message translates to:
  /// **'Check your email to confirm your account, then log in.'**
  String get checkEmail;

  /// No description provided for @voiceChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the list…'**
  String get voiceChecking;

  /// No description provided for @voiceCheckedByAi.
  ///
  /// In en, this message translates to:
  /// **'Checked by AI'**
  String get voiceCheckedByAi;

  /// No description provided for @byContinuing.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to the'**
  String get byContinuing;

  /// No description provided for @tourSpeakTitle.
  ///
  /// In en, this message translates to:
  /// **'Talk to make an invoice'**
  String get tourSpeakTitle;

  /// No description provided for @tourSpeakBody.
  ///
  /// In en, this message translates to:
  /// **'Tap Speak and say what you sold, like “two bags of rice for 40k”. The list fills in as you talk.'**
  String get tourSpeakBody;

  /// No description provided for @tourProductsTitle.
  ///
  /// In en, this message translates to:
  /// **'Save what you sell'**
  String get tourProductsTitle;

  /// No description provided for @tourProductsBody.
  ///
  /// In en, this message translates to:
  /// **'Add your products and prices once. Then voice and quick-add fill in the prices for you.'**
  String get tourProductsBody;

  /// No description provided for @tourOwedTitle.
  ///
  /// In en, this message translates to:
  /// **'See who owes you'**
  String get tourOwedTitle;

  /// No description provided for @tourOwedBody.
  ///
  /// In en, this message translates to:
  /// **'Tap here to see every customer who hasn’t paid in full.'**
  String get tourOwedBody;

  /// No description provided for @tourMenuTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings and tips'**
  String get tourMenuTitle;

  /// No description provided for @tourMenuBody.
  ///
  /// In en, this message translates to:
  /// **'Your business details, sign out, and these tips again are here.'**
  String get tourMenuBody;

  /// No description provided for @tourNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tourNext;

  /// No description provided for @tourSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tourSkip;

  /// No description provided for @tourDone.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get tourDone;

  /// No description provided for @tourStepOf.
  ///
  /// In en, this message translates to:
  /// **'Tip {step} of {count}'**
  String tourStepOf(int step, int count);

  /// No description provided for @showTipsAgain.
  ///
  /// In en, this message translates to:
  /// **'Show tips again'**
  String get showTipsAgain;

  /// No description provided for @voiceRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording'**
  String get voiceRecording;

  /// No description provided for @voiceHearingYou.
  ///
  /// In en, this message translates to:
  /// **'Hearing you…'**
  String get voiceHearingYou;

  /// No description provided for @voiceWaiting.
  ///
  /// In en, this message translates to:
  /// **'Speak now…'**
  String get voiceWaiting;

  /// No description provided for @voiceSilencePrompt.
  ///
  /// In en, this message translates to:
  /// **'Speak into the mic so we can make your list.'**
  String get voiceSilencePrompt;

  /// No description provided for @summaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your day so far'**
  String get summaryTitle;

  /// No description provided for @summaryNoSales.
  ///
  /// In en, this message translates to:
  /// **'No sales yet today.'**
  String get summaryNoSales;

  /// No description provided for @summarySold.
  ///
  /// In en, this message translates to:
  /// **'You sold {amount} today from {count, plural, =1{1 invoice} other{{count} invoices}}.'**
  String summarySold(String amount, int count);

  /// No description provided for @summarySameAsYesterday.
  ///
  /// In en, this message translates to:
  /// **'Same as yesterday.'**
  String get summarySameAsYesterday;

  /// No description provided for @summaryMoreThanYesterday.
  ///
  /// In en, this message translates to:
  /// **'That\'s {amount} more than yesterday.'**
  String summaryMoreThanYesterday(String amount);

  /// No description provided for @summaryLessThanYesterday.
  ///
  /// In en, this message translates to:
  /// **'That\'s {amount} less than yesterday.'**
  String summaryLessThanYesterday(String amount);

  /// No description provided for @summaryCameIn.
  ///
  /// In en, this message translates to:
  /// **'{amount} came in from customers today.'**
  String summaryCameIn(String amount);

  /// No description provided for @summaryOwedTotal.
  ///
  /// In en, this message translates to:
  /// **'Customers owe you {amount} in total.'**
  String summaryOwedTotal(String amount);

  /// No description provided for @summaryTopDebtor.
  ///
  /// In en, this message translates to:
  /// **'{name} owes the most: {amount}, {days, plural, =0{since today} =1{for 1 day} other{for {days} days}}.'**
  String summaryTopDebtor(String name, String amount, int days);

  /// No description provided for @summaryBestSeller.
  ///
  /// In en, this message translates to:
  /// **'Your best seller this week is {name} ({quantity}).'**
  String summaryBestSeller(String name, String quantity);

  /// No description provided for @summaryLowStock.
  ///
  /// In en, this message translates to:
  /// **'{name} is running low: {quantity} left.'**
  String summaryLowStock(String name, String quantity);

  /// No description provided for @summaryStartHint.
  ///
  /// In en, this message translates to:
  /// **'Tap Speak to make your first invoice of the day.'**
  String get summaryStartHint;

  /// No description provided for @summaryByAi.
  ///
  /// In en, this message translates to:
  /// **'Written by AI at {time}'**
  String summaryByAi(String time);

  /// No description provided for @summaryOnDevice.
  ///
  /// In en, this message translates to:
  /// **'From your records'**
  String get summaryOnDevice;

  /// No description provided for @summaryWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing a friendlier version…'**
  String get summaryWriting;

  /// No description provided for @summaryReadAloud.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get summaryReadAloud;

  /// No description provided for @summaryStopReading.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get summaryStopReading;

  /// No description provided for @summaryRefresh.
  ///
  /// In en, this message translates to:
  /// **'Write it again'**
  String get summaryRefresh;

  /// No description provided for @remind.
  ///
  /// In en, this message translates to:
  /// **'Remind'**
  String get remind;

  /// No description provided for @remindTitle.
  ///
  /// In en, this message translates to:
  /// **'Remind {name}'**
  String remindTitle(String name);

  /// No description provided for @overdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get overdue;

  /// No description provided for @owedFor.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{owed since today} =1{owed for 1 day} other{owed for {days} days}}'**
  String owedFor(int days);

  /// No description provided for @remindedAgo.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =0{Reminded today} =1{Reminded yesterday} other{Reminded {days} days ago}}'**
  String remindedAgo(int days);

  /// No description provided for @invoicesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 invoice} other{{count} invoices}}'**
  String invoicesCount(int count);

  /// No description provided for @reminderLanguage.
  ///
  /// In en, this message translates to:
  /// **'Message language'**
  String get reminderLanguage;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languagePidgin.
  ///
  /// In en, this message translates to:
  /// **'Pidgin'**
  String get languagePidgin;

  /// No description provided for @reminderMessageLabel.
  ///
  /// In en, this message translates to:
  /// **'Message (you can change it)'**
  String get reminderMessageLabel;

  /// No description provided for @addPaymentDetailsHint.
  ///
  /// In en, this message translates to:
  /// **'Add your bank details so reminders tell customers how to pay.'**
  String get addPaymentDetailsHint;

  /// No description provided for @addBankDetails.
  ///
  /// In en, this message translates to:
  /// **'Add bank details'**
  String get addBankDetails;

  /// No description provided for @reminderNoPhone.
  ///
  /// In en, this message translates to:
  /// **'No phone number saved for {name}. WhatsApp will ask who to send it to.'**
  String reminderNoPhone(String name);

  /// No description provided for @copyMessage.
  ///
  /// In en, this message translates to:
  /// **'Copy message'**
  String get copyMessage;

  /// No description provided for @messageCopied.
  ///
  /// In en, this message translates to:
  /// **'Message copied'**
  String get messageCopied;

  /// No description provided for @reminderOpened.
  ///
  /// In en, this message translates to:
  /// **'Reminder opened in WhatsApp'**
  String get reminderOpened;

  /// No description provided for @debtNudge.
  ///
  /// In en, this message translates to:
  /// **'{name} has owed you {amount} for {days} days.'**
  String debtNudge(String name, String amount, int days);

  /// No description provided for @reminderGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello {name}, this is {business}.'**
  String reminderGreeting(String name, String business);

  /// No description provided for @reminderOwe.
  ///
  /// In en, this message translates to:
  /// **'A friendly reminder that you still owe {amount} for {invoices}.'**
  String reminderOwe(String amount, String invoices);

  /// No description provided for @reminderOneInvoice.
  ///
  /// In en, this message translates to:
  /// **'invoice {number} ({date})'**
  String reminderOneInvoice(String number, String date);

  /// No description provided for @reminderManyInvoices.
  ///
  /// In en, this message translates to:
  /// **'{count} invoices ({numbers})'**
  String reminderManyInvoices(int count, String numbers);

  /// No description provided for @reminderPayBy.
  ///
  /// In en, this message translates to:
  /// **'You can pay by transfer to {bank} {account} ({accountName}).'**
  String reminderPayBy(String bank, String account, String accountName);

  /// No description provided for @reminderThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you!'**
  String get reminderThanks;

  /// No description provided for @howCustomersPay.
  ///
  /// In en, this message translates to:
  /// **'How customers pay you'**
  String get howCustomersPay;

  /// No description provided for @howCustomersPayHint.
  ///
  /// In en, this message translates to:
  /// **'Shown on payment reminders so customers know where to send money.'**
  String get howCustomersPayHint;

  /// No description provided for @bankName.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get bankName;

  /// No description provided for @accountNumber.
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get accountNumber;

  /// No description provided for @accountName.
  ///
  /// In en, this message translates to:
  /// **'Account name'**
  String get accountName;

  /// No description provided for @accountNumberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Account numbers have 10 digits'**
  String get accountNumberInvalid;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsUnread.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new notification} other{{count} new notifications}}'**
  String notificationsUnread(int count);

  /// No description provided for @dailySummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your day · {date}'**
  String dailySummaryTitle(String date);

  /// No description provided for @writtenByAiShort.
  ///
  /// In en, this message translates to:
  /// **'Written by AI'**
  String get writtenByAiShort;

  /// No description provided for @popUpOffer.
  ///
  /// In en, this message translates to:
  /// **'Get a pop-up at 7 pm with your summary while VoiceInvoice is open in your browser.'**
  String get popUpOffer;

  /// No description provided for @allowPopUps.
  ///
  /// In en, this message translates to:
  /// **'Allow pop-ups'**
  String get allowPopUps;

  /// No description provided for @tourBellTitle.
  ///
  /// In en, this message translates to:
  /// **'Your day, every evening'**
  String get tourBellTitle;

  /// No description provided for @tourBellBody.
  ///
  /// In en, this message translates to:
  /// **'At 7 pm a summary of your sales, payments and debts arrives here. Tap the bell any time to see today so far.'**
  String get tourBellBody;

  /// No description provided for @summaryDayNoSales.
  ///
  /// In en, this message translates to:
  /// **'No sales that day.'**
  String get summaryDayNoSales;

  /// No description provided for @summaryDaySold.
  ///
  /// In en, this message translates to:
  /// **'You sold {amount} from {count, plural, =1{1 invoice} other{{count} invoices}}.'**
  String summaryDaySold(String amount, int count);

  /// No description provided for @summaryDaySame.
  ///
  /// In en, this message translates to:
  /// **'Same as the day before.'**
  String get summaryDaySame;

  /// No description provided for @summaryDayMore.
  ///
  /// In en, this message translates to:
  /// **'That\'s {amount} more than the day before.'**
  String summaryDayMore(String amount);

  /// No description provided for @summaryDayLess.
  ///
  /// In en, this message translates to:
  /// **'That\'s {amount} less than the day before.'**
  String summaryDayLess(String amount);

  /// No description provided for @summaryDayCameIn.
  ///
  /// In en, this message translates to:
  /// **'{amount} came in from customers.'**
  String summaryDayCameIn(String amount);

  /// No description provided for @voiceTranscribing.
  ///
  /// In en, this message translates to:
  /// **'Writing down what you said…'**
  String get voiceTranscribing;

  /// No description provided for @voiceTranscribeOffline.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t reach the voice service. Check your internet, or type what you sold.'**
  String get voiceTranscribeOffline;

  /// No description provided for @voiceTranscribeBusy.
  ///
  /// In en, this message translates to:
  /// **'The voice service is busy. Try again in a minute, or type what you sold.'**
  String get voiceTranscribeBusy;

  /// No description provided for @voiceTranscribeFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t write that down. Tap the mic and try again, or type it.'**
  String get voiceTranscribeFailed;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get resetTitle;

  /// No description provided for @resetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your email. We’ll send you a link to choose a new password.'**
  String get resetSubtitle;

  /// No description provided for @sendLink.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get sendLink;

  /// No description provided for @resetSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a link to {email}. Open it on this phone, in this browser, to choose a new password.'**
  String resetSent(String email);

  /// No description provided for @checkSpam.
  ///
  /// In en, this message translates to:
  /// **'Can’t find it? Check your spam folder.'**
  String get checkSpam;

  /// No description provided for @backToLogIn.
  ///
  /// In en, this message translates to:
  /// **'Back to log in'**
  String get backToLogIn;

  /// No description provided for @newPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get newPasswordTitle;

  /// No description provided for @newPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You’ll use it with {email} to log in.'**
  String newPasswordSubtitle(String email);

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPasswordLabel;

  /// No description provided for @savePassword.
  ///
  /// In en, this message translates to:
  /// **'Save password'**
  String get savePassword;

  /// No description provided for @passwordSaved.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get passwordSaved;

  /// No description provided for @accountSection.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountSection;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @changeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get changeEmail;

  /// No description provided for @changeEmailSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We’ll send a link to the new email. Your email changes when you open it.'**
  String get changeEmailSubtitle;

  /// No description provided for @currentEmail.
  ///
  /// In en, this message translates to:
  /// **'Now: {email}'**
  String currentEmail(String email);

  /// No description provided for @newEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'New email'**
  String get newEmailLabel;

  /// No description provided for @emailChangeSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a link to {email}. Open it to finish changing your email.'**
  String emailChangeSent(String email);

  /// No description provided for @emailChangeBothNote.
  ///
  /// In en, this message translates to:
  /// **'You may also get an email at your current address asking you to approve the change.'**
  String get emailChangeBothNote;

  /// No description provided for @emailUnchanged.
  ///
  /// In en, this message translates to:
  /// **'This is already your email'**
  String get emailUnchanged;

  /// No description provided for @emailInUse.
  ///
  /// In en, this message translates to:
  /// **'Another account already uses this email.'**
  String get emailInUse;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccount;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t delete your account. Check your internet and try again.'**
  String get deleteAccountFailed;

  /// No description provided for @signOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get signOutTitle;

  /// No description provided for @signOutMessage.
  ///
  /// In en, this message translates to:
  /// **'You can log back in any time. Your records stay saved to your account.'**
  String get signOutMessage;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'You’ll lose everything in VoiceInvoice, for good. This can’t be undone, and we can’t get it back for you.'**
  String get deleteAccountMessage;

  /// No description provided for @deleteLosesProfile.
  ///
  /// In en, this message translates to:
  /// **'Your business profile and bank details'**
  String get deleteLosesProfile;

  /// No description provided for @deleteLosesInvoices.
  ///
  /// In en, this message translates to:
  /// **'Every invoice and receipt'**
  String get deleteLosesInvoices;

  /// No description provided for @deleteLosesCustomers.
  ///
  /// In en, this message translates to:
  /// **'Your customers and what they owe you'**
  String get deleteLosesCustomers;

  /// No description provided for @deleteLosesProducts.
  ///
  /// In en, this message translates to:
  /// **'Your products and stock'**
  String get deleteLosesProducts;

  /// No description provided for @deleteLosesPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments and daily reports'**
  String get deleteLosesPayments;

  /// No description provided for @deleteAcknowledge.
  ///
  /// In en, this message translates to:
  /// **'I understand I’ll lose everything'**
  String get deleteAcknowledge;

  /// No description provided for @deleteEverything.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get deleteEverything;

  /// No description provided for @deleteAccountHint.
  ///
  /// In en, this message translates to:
  /// **'Removes your business and all its records'**
  String get deleteAccountHint;

  /// No description provided for @loginSection.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get loginSection;

  /// No description provided for @editBusiness.
  ///
  /// In en, this message translates to:
  /// **'Edit business'**
  String get editBusiness;

  /// No description provided for @chooseBank.
  ///
  /// In en, this message translates to:
  /// **'Choose your bank'**
  String get chooseBank;

  /// No description provided for @chooseBankFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose the bank for this account'**
  String get chooseBankFirst;

  /// No description provided for @searchBanks.
  ///
  /// In en, this message translates to:
  /// **'Search banks'**
  String get searchBanks;

  /// No description provided for @useTypedBank.
  ///
  /// In en, this message translates to:
  /// **'Use “{bank}”'**
  String useTypedBank(String bank);

  /// No description provided for @accountNameNeeded.
  ///
  /// In en, this message translates to:
  /// **'Enter the name on the account'**
  String get accountNameNeeded;

  /// No description provided for @accountNameHint.
  ///
  /// In en, this message translates to:
  /// **'Type the name exactly as your bank shows it, so customers can check before they pay.'**
  String get accountNameHint;

  /// No description provided for @reportToday.
  ///
  /// In en, this message translates to:
  /// **'Today so far'**
  String get reportToday;

  /// No description provided for @reportYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get reportYesterday;

  /// No description provided for @dailyReport.
  ///
  /// In en, this message translates to:
  /// **'Daily report'**
  String get dailyReport;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @dailyReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily reports'**
  String get dailyReportsTitle;

  /// No description provided for @dailyReportsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A note for each day. Tap one to read it all.'**
  String get dailyReportsSubtitle;

  /// No description provided for @tapToAdd.
  ///
  /// In en, this message translates to:
  /// **'Tap to add'**
  String get tapToAdd;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @periodThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get periodThisWeek;

  /// No description provided for @periodLastWeek.
  ///
  /// In en, this message translates to:
  /// **'Last week'**
  String get periodLastWeek;

  /// No description provided for @periodThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get periodThisMonth;

  /// No description provided for @periodLastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get periodLastMonth;

  /// No description provided for @periodPickDates.
  ///
  /// In en, this message translates to:
  /// **'Pick dates'**
  String get periodPickDates;

  /// No description provided for @periodCustomName.
  ///
  /// In en, this message translates to:
  /// **'Picked dates'**
  String get periodCustomName;

  /// No description provided for @comparedSameDaysLastWeek.
  ///
  /// In en, this message translates to:
  /// **'the same days last week'**
  String get comparedSameDaysLastWeek;

  /// No description provided for @comparedWeekBefore.
  ///
  /// In en, this message translates to:
  /// **'the week before'**
  String get comparedWeekBefore;

  /// No description provided for @comparedSameDaysLastMonth.
  ///
  /// In en, this message translates to:
  /// **'the same days last month'**
  String get comparedSameDaysLastMonth;

  /// No description provided for @comparedMonthBefore.
  ///
  /// In en, this message translates to:
  /// **'the month before'**
  String get comparedMonthBefore;

  /// No description provided for @comparedDaysBefore.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{the day before} other{the {days} days before}}'**
  String comparedDaysBefore(int days);

  /// No description provided for @changeUp.
  ///
  /// In en, this message translates to:
  /// **'{percent}% up on {than}'**
  String changeUp(int percent, String than);

  /// No description provided for @changeDown.
  ///
  /// In en, this message translates to:
  /// **'{percent}% down on {than}'**
  String changeDown(int percent, String than);

  /// No description provided for @changeSame.
  ///
  /// In en, this message translates to:
  /// **'Same as {than}'**
  String changeSame(String than);

  /// No description provided for @changeNoneBefore.
  ///
  /// In en, this message translates to:
  /// **'No sales {than} to compare with'**
  String changeNoneBefore(String than);

  /// No description provided for @statSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get statSales;

  /// No description provided for @statInvoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get statInvoices;

  /// No description provided for @statAverage.
  ///
  /// In en, this message translates to:
  /// **'Average sale'**
  String get statAverage;

  /// No description provided for @statCollected.
  ///
  /// In en, this message translates to:
  /// **'Money collected'**
  String get statCollected;

  /// No description provided for @statUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Not yet paid'**
  String get statUnpaid;

  /// No description provided for @salesByDay.
  ///
  /// In en, this message translates to:
  /// **'Sales by day'**
  String get salesByDay;

  /// No description provided for @salesByWeek.
  ///
  /// In en, this message translates to:
  /// **'Sales by week'**
  String get salesByWeek;

  /// No description provided for @bestSellersTitle.
  ///
  /// In en, this message translates to:
  /// **'Best sellers'**
  String get bestSellersTitle;

  /// No description provided for @topCustomersTitle.
  ///
  /// In en, this message translates to:
  /// **'Top customers'**
  String get topCustomersTitle;

  /// No description provided for @lowStockTitle.
  ///
  /// In en, this message translates to:
  /// **'Running low'**
  String get lowStockTitle;

  /// No description provided for @invoicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get invoicesTitle;

  /// No description provided for @noSalesInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No sales in this period yet.'**
  String get noSalesInPeriod;

  /// No description provided for @customerOwes.
  ///
  /// In en, this message translates to:
  /// **'Owes {amount}'**
  String customerOwes(String amount);

  /// No description provided for @customerAllPaid.
  ///
  /// In en, this message translates to:
  /// **'All paid'**
  String get customerAllPaid;

  /// No description provided for @stockLeft.
  ///
  /// In en, this message translates to:
  /// **'{quantity} left'**
  String stockLeft(String quantity);

  /// No description provided for @soldQuantity.
  ///
  /// In en, this message translates to:
  /// **'{quantity} sold'**
  String soldQuantity(String quantity);

  /// No description provided for @weekOf.
  ///
  /// In en, this message translates to:
  /// **'Week of {date}'**
  String weekOf(String date);

  /// No description provided for @chartBar.
  ///
  /// In en, this message translates to:
  /// **'{date}: {amount}, {count, plural, =1{1 invoice} other{{count} invoices}}'**
  String chartBar(String date, String amount, int count);

  /// No description provided for @downloadReport.
  ///
  /// In en, this message translates to:
  /// **'Download report'**
  String get downloadReport;

  /// No description provided for @reportPdfOption.
  ///
  /// In en, this message translates to:
  /// **'PDF report'**
  String get reportPdfOption;

  /// No description provided for @downloadPdfHint.
  ///
  /// In en, this message translates to:
  /// **'To print, share on WhatsApp or keep'**
  String get downloadPdfHint;

  /// No description provided for @reportCsvOption.
  ///
  /// In en, this message translates to:
  /// **'Spreadsheet (CSV)'**
  String get reportCsvOption;

  /// No description provided for @downloadCsvHint.
  ///
  /// In en, this message translates to:
  /// **'Every invoice, for Excel or your accountant'**
  String get downloadCsvHint;

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t make the file. Try again.'**
  String get downloadFailed;

  /// No description provided for @reportPdfTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales report'**
  String get reportPdfTitle;

  /// No description provided for @reportMadeOn.
  ///
  /// In en, this message translates to:
  /// **'Made with VoiceInvoice on {date}'**
  String reportMadeOn(String date);

  /// No description provided for @colDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get colDate;

  /// No description provided for @colWeekOf.
  ///
  /// In en, this message translates to:
  /// **'Week of'**
  String get colWeekOf;

  /// No description provided for @colInvoice.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get colInvoice;

  /// No description provided for @colCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get colCustomer;

  /// No description provided for @colTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get colTotal;

  /// No description provided for @colBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get colBalance;

  /// No description provided for @colTotalNaira.
  ///
  /// In en, this message translates to:
  /// **'Total (NGN)'**
  String get colTotalNaira;

  /// No description provided for @colPaidNaira.
  ///
  /// In en, this message translates to:
  /// **'Paid (NGN)'**
  String get colPaidNaira;

  /// No description provided for @colBalanceNaira.
  ///
  /// In en, this message translates to:
  /// **'Balance (NGN)'**
  String get colBalanceNaira;

  /// No description provided for @colTotalRow.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get colTotalRow;

  /// No description provided for @colItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get colItem;

  /// No description provided for @colQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get colQuantity;

  /// No description provided for @colBought.
  ///
  /// In en, this message translates to:
  /// **'Bought'**
  String get colBought;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pcm'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pcm':
      return AppLocalizationsPcm();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
