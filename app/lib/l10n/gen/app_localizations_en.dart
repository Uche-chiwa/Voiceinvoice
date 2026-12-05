// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get iAgreeTo => 'I agree to the';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get and => 'and';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get termsDraftNote =>
      'Test version. This is a draft to be reviewed before a public launch.';

  @override
  String get numberNotAllowed =>
      'This number can\'t receive codes yet. While the app is being tested, each number has to be added in Twilio first.';

  @override
  String get methodCash => 'Cash';

  @override
  String get methodTransfer => 'Transfer';

  @override
  String get methodPos => 'POS';

  @override
  String get methodMobileMoney => 'Mobile money';

  @override
  String get paymentUnpaid => 'Unpaid';

  @override
  String get paymentPartlyPaid => 'Partly paid';

  @override
  String get paymentPaid => 'Paid';

  @override
  String get payment => 'Payment';

  @override
  String get recordPayment => 'Record payment';

  @override
  String get amountReceived => 'Amount received';

  @override
  String get amountPaid => 'Amount paid';

  @override
  String get balanceDue => 'Balance due';

  @override
  String balanceDueAmount(String amount) {
    return 'Balance due: $amount';
  }

  @override
  String fullBalance(String amount) {
    return 'Full balance · $amount';
  }

  @override
  String get paidWith => 'Paid with';

  @override
  String get note => 'Note';

  @override
  String moreThanBalance(String amount) {
    return 'That\'s more than the balance of $amount';
  }

  @override
  String removePaymentConfirm(String amount) {
    return 'Remove this $amount payment?';
  }

  @override
  String get remove => 'Remove';

  @override
  String get whoOwesYou => 'Who owes you';

  @override
  String totalOwed(String amount) {
    return '$amount owed in total';
  }

  @override
  String get nobodyOwesYou => 'Nobody owes you money right now. Well done!';

  @override
  String get edit => 'Edit';

  @override
  String get moreOptions => 'More options';

  @override
  String get searchCustomers => 'Search saved customers';

  @override
  String get removeCustomer => 'Remove customer';

  @override
  String get walkInNote =>
      'No customer added. This sale will show as a walk-in customer.';

  @override
  String get invoiceUpdated => 'Invoice updated';

  @override
  String moreThanYesterday(String amount) {
    return '$amount more than yesterday';
  }

  @override
  String lessThanYesterday(String amount) {
    return '$amount less than yesterday';
  }

  @override
  String get sameAsYesterday => 'Same as yesterday';

  @override
  String get last7Days => 'Last 7 days';

  @override
  String get unfinishedInvoice => 'Unfinished invoice';

  @override
  String itemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get continueLabel => 'Continue';

  @override
  String moreUnfinished(int count) {
    return '+$count more';
  }

  @override
  String get open => 'Open';

  @override
  String get invoiceHeading => 'INVOICE';

  @override
  String get date => 'Date';

  @override
  String get status => 'Status';

  @override
  String get billTo => 'Bill to';

  @override
  String get walkInCustomerOnInvoice => 'Walk-in customer';

  @override
  String get thankYou => 'Thank you for your business!';

  @override
  String get madeWith => 'Made with VoiceInvoice';

  @override
  String get scanToCheck => 'Scan to check this invoice';

  @override
  String get print => 'Print';

  @override
  String get downloadPdf => 'Download PDF';

  @override
  String get share => 'Share';

  @override
  String get sendOnWhatsApp => 'Send on WhatsApp';

  @override
  String whatsAppMessage(
    String customer,
    String number,
    String business,
    String total,
  ) {
    return 'Hello $customer, here is your invoice $number from $business. Total: $total. Thank you!';
  }

  @override
  String get couldNotOpenWhatsApp => 'Couldn\'t open WhatsApp on this device';

  @override
  String get customer => 'Customer';

  @override
  String get items => 'Items';

  @override
  String get editItem => 'Edit item';

  @override
  String get itemName => 'Item name';

  @override
  String get quantity => 'Quantity';

  @override
  String get noItemsYet => 'No items yet. Tap a product below or add an item.';

  @override
  String get quickAdd => 'Tap to add';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get generateInvoice => 'Generate invoice';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get statusDraft => 'Draft';

  @override
  String get statusGenerated => 'Generated';

  @override
  String get statusShared => 'Shared';

  @override
  String get statusArchived => 'Archived';

  @override
  String get draftSavedAutomatically => 'Draft · saved as you go';

  @override
  String issuedOn(String date) {
    return 'Issued $date';
  }

  @override
  String invoiceReady(String number) {
    return 'Invoice $number is ready';
  }

  @override
  String get addAtLeastOneItem => 'Add at least one item first';

  @override
  String get chooseCustomer => 'Choose customer';

  @override
  String get search => 'Search';

  @override
  String get addNewCustomer => 'Add new customer';

  @override
  String get lineTotal => 'Line total';

  @override
  String quantityTimesPrice(String quantity, String price) {
    return '$quantity × $price';
  }

  @override
  String get invalidQuantityPositive => 'Enter a number bigger than 0';

  @override
  String get fromYourProducts => 'From your products';

  @override
  String get settings => 'Settings';

  @override
  String get signOutConfirm => 'Sign out of VoiceInvoice on this device?';

  @override
  String signedInAs(String account) {
    return 'Signed in as $account';
  }

  @override
  String get selectOne => 'Select one';

  @override
  String invoiceCodeNote(String number) {
    return 'NB: Your invoices are numbered like $number. The code comes from your business name and can\'t be changed.';
  }

  @override
  String get appTitle => 'VoiceInvoice';

  @override
  String get loginTitle => 'Welcome';

  @override
  String get loginSubtitle => 'Make invoices with your voice';

  @override
  String get usePhoneNumber => 'Use phone number';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get signInNotConnected =>
      'Sign-in is not connected yet. Add the Supabase keys to turn it on.';

  @override
  String get signInFailed => 'Could not sign in. Please try again.';

  @override
  String get networkError => 'No internet connection. Please try again.';

  @override
  String get tooManyAttempts =>
      'Too many tries. Please wait a little and try again.';

  @override
  String get enterPhoneTitle => 'Enter your phone number';

  @override
  String get enterPhoneSubtitle =>
      'We\'ll text you a code to confirm it\'s you.';

  @override
  String get sendCode => 'Send code';

  @override
  String get enterCodeTitle => 'Enter the 6-digit code';

  @override
  String codeSentTo(String phone) {
    return 'Sent to $phone';
  }

  @override
  String get verify => 'Verify';

  @override
  String get resendCode => 'Resend code';

  @override
  String resendIn(int seconds) {
    return 'Resend code in ${seconds}s';
  }

  @override
  String get codeInvalid => 'That code is wrong or has expired';

  @override
  String get signOut => 'Sign out';

  @override
  String get businessSetupTitle => 'Set up your business';

  @override
  String get businessSetupSubtitle => 'Customers see this on every invoice.';

  @override
  String get verifiedAtSignIn => 'Verified when you signed in';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get createInvoice => 'Create an invoice';

  @override
  String get shortcuts => 'Shortcuts';

  @override
  String get business => 'Business';

  @override
  String get today => 'Today';

  @override
  String get recentInvoices => 'Recent invoices';

  @override
  String get noInvoicesYet => 'Your invoices will show here.';

  @override
  String get businessProfile => 'Business profile';

  @override
  String get businessName => 'Business name';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get businessPhone => 'Business phone number';

  @override
  String get change => 'Change';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get optional => '(optional)';

  @override
  String get moreDetails => 'More shop details';

  @override
  String get shopAddress => 'Shop address';

  @override
  String get businessType => 'Business type';

  @override
  String get businessTypeProvisions => 'Provisions & foodstuff';

  @override
  String get businessTypeFashion => 'Fashion & clothing';

  @override
  String get businessTypeElectronics => 'Phones & electronics';

  @override
  String get businessTypeBeauty => 'Beauty & cosmetics';

  @override
  String get businessTypeBuilding => 'Building materials';

  @override
  String get businessTypeFood => 'Food & drinks';

  @override
  String get businessTypePharmacy => 'Pharmacy & health';

  @override
  String get businessTypeOther => 'Other';

  @override
  String get storefrontPhoto => 'Shop photo';

  @override
  String get storefrontPhotoHint => 'Also used as your profile picture';

  @override
  String get certificatePhoto => 'Certificate of ownership';

  @override
  String get certificatePhotoHint => 'Used to verify your business';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get fieldRequired => 'Please fill this';

  @override
  String get invalidPhone => 'This phone number is not correct';

  @override
  String get invalidPrice => 'Enter a correct price';

  @override
  String get invalidQuantity => 'Enter a correct number';

  @override
  String get todaySales => 'Today\'s sales';

  @override
  String get outstandingDebts => 'Money people owe you';

  @override
  String get newInvoice => 'New invoice';

  @override
  String get customers => 'Customers';

  @override
  String get products => 'Products';

  @override
  String get addProduct => 'Add product';

  @override
  String get editProduct => 'Edit product';

  @override
  String get productName => 'Product name';

  @override
  String get pricePerUnit => 'Price per unit (₦)';

  @override
  String get unit => 'Unit';

  @override
  String get quantityInStock => 'Quantity in stock';

  @override
  String get noProductsYet => 'No products yet. Add the things you sell.';

  @override
  String productExists(String name) {
    return '$name is already in your products';
  }

  @override
  String perUnit(String unit) {
    return 'per $unit';
  }

  @override
  String inStock(String quantity) {
    return '$quantity in stock';
  }

  @override
  String get addCustomer => 'Add customer';

  @override
  String get editCustomer => 'Edit customer';

  @override
  String get customerName => 'Customer name';

  @override
  String get referenceAuto => 'A reference number is created automatically';

  @override
  String referenceLabel(String reference) {
    return 'Reference: $reference';
  }

  @override
  String get noCustomersYet => 'No customers yet.';

  @override
  String get walkInCustomer => 'Walk-in Customer';

  @override
  String phoneBelongsTo(String name) {
    return 'This phone number belongs to $name';
  }

  @override
  String similarCustomer(String name) {
    return 'You already have a customer called $name. Save anyway?';
  }

  @override
  String get saveAnyway => 'Save anyway';

  @override
  String deleteConfirm(String name) {
    return 'Delete $name?';
  }

  @override
  String get somethingWentWrong => 'Something went wrong. Please try again.';

  @override
  String get speak => 'Speak';

  @override
  String get done => 'Done';

  @override
  String get addItem => 'Add item';

  @override
  String get total => 'Total';

  @override
  String get voiceNeedsInternet =>
      'Voice needs internet. You can type instead.';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get syncUpToDate => 'All changes backed up';

  @override
  String get syncSyncing => 'Backing up…';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes waiting to back up',
      one: '1 change waiting to back up',
    );
    return '$_temp0';
  }

  @override
  String get syncOffline => 'Offline. Your changes are saved on this device.';

  @override
  String get syncFailed => 'Backup paused. It will try again.';

  @override
  String get updateReady => 'A new version is ready';

  @override
  String get update => 'Update';

  @override
  String get later => 'Later';

  @override
  String get speakItems => 'Speak items';

  @override
  String get voiceTitle => 'Say what you sold';

  @override
  String get voiceExample =>
      'For example: “Two bags of rice for 40,000 and three tins of milk, 500 each”';

  @override
  String get voiceTapToSpeak => 'Tap the mic and speak';

  @override
  String get voiceListening => 'Listening… tap to stop';

  @override
  String get voiceHeard => 'What I heard. You can correct it.';

  @override
  String get voiceTypeHint => 'Or type it here';

  @override
  String get voiceItemsFound => 'Items found';

  @override
  String get voiceNoItems =>
      'No items yet. Say how many, the item and the price.';

  @override
  String get voiceCheckThis => 'Check this';

  @override
  String get voiceAddPrice => 'Add a price';

  @override
  String voiceAddItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count items',
      one: 'Add 1 item',
      zero: 'Add items',
    );
    return '$_temp0';
  }

  @override
  String voiceItemsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items added',
      one: '1 item added',
    );
    return '$_temp0';
  }

  @override
  String get voiceUnsupported =>
      'Voice doesn’t work in this browser. Use Chrome, or type below.';

  @override
  String get voiceMicBlocked =>
      'Allow the microphone for this site, then tap the mic again.';

  @override
  String get voiceNoMic => 'No microphone found.';

  @override
  String get voiceNoSpeech =>
      'I didn’t hear anything. Tap the mic and try again.';

  @override
  String get voiceError => 'Voice stopped. Tap the mic to try again.';

  @override
  String voiceCreateInvoice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Create invoice with $count items',
      one: 'Create invoice with 1 item',
      zero: 'Create invoice',
    );
    return '$_temp0';
  }

  @override
  String get signUpTitle => 'Create your account';

  @override
  String get signUpSubtitle => 'Make invoices with your voice. Free to try.';

  @override
  String get logInTitle => 'Welcome back';

  @override
  String get logInSubtitle => 'Log in to see your invoices.';

  @override
  String get yourName => 'Your name';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'At least 6 characters';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get createAccount => 'Create account';

  @override
  String get logIn => 'Log in';

  @override
  String get orDivider => 'or';

  @override
  String get haveAccount => 'Already have an account?';

  @override
  String get newHere => 'New here?';

  @override
  String get createOne => 'Create an account';

  @override
  String get invalidEmail => 'Enter a valid email address';

  @override
  String get passwordTooShort => 'Use at least 6 characters';

  @override
  String get wrongPassword => 'Wrong email or password';

  @override
  String get emailTaken => 'This email already has an account. Log in instead.';

  @override
  String get checkEmail =>
      'Check your email to confirm your account, then log in.';

  @override
  String get voiceChecking => 'Checking the list…';

  @override
  String get voiceCheckedByAi => 'Checked by AI';

  @override
  String get byContinuing => 'By continuing, you agree to the';

  @override
  String get tourSpeakTitle => 'Talk to make an invoice';

  @override
  String get tourSpeakBody =>
      'Tap Speak and say what you sold, like “two bags of rice for 40k”. The list fills in as you talk.';

  @override
  String get tourProductsTitle => 'Save what you sell';

  @override
  String get tourProductsBody =>
      'Add your products and prices once. Then voice and quick-add fill in the prices for you.';

  @override
  String get tourOwedTitle => 'See who owes you';

  @override
  String get tourOwedBody =>
      'Tap here to see every customer who hasn’t paid in full.';

  @override
  String get tourMenuTitle => 'Settings and tips';

  @override
  String get tourMenuBody =>
      'Your business details, sign out, and these tips again are here.';

  @override
  String get tourNext => 'Next';

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourDone => 'Got it';

  @override
  String tourStepOf(int step, int count) {
    return 'Tip $step of $count';
  }

  @override
  String get showTipsAgain => 'Show tips again';

  @override
  String get voiceRecording => 'Recording';

  @override
  String get voiceHearingYou => 'Hearing you…';

  @override
  String get voiceWaiting => 'Speak now…';

  @override
  String get voiceSilencePrompt =>
      'Speak into the mic so we can make your list.';

  @override
  String get summaryTitle => 'Your day so far';

  @override
  String get summaryNoSales => 'No sales yet today.';

  @override
  String summarySold(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices',
      one: '1 invoice',
    );
    return 'You sold $amount today from $_temp0.';
  }

  @override
  String get summarySameAsYesterday => 'Same as yesterday.';

  @override
  String summaryMoreThanYesterday(String amount) {
    return 'That\'s $amount more than yesterday.';
  }

  @override
  String summaryLessThanYesterday(String amount) {
    return 'That\'s $amount less than yesterday.';
  }

  @override
  String summaryCameIn(String amount) {
    return '$amount came in from customers today.';
  }

  @override
  String summaryOwedTotal(String amount) {
    return 'Customers owe you $amount in total.';
  }

  @override
  String summaryTopDebtor(String name, String amount, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'for $days days',
      one: 'for 1 day',
      zero: 'since today',
    );
    return '$name owes the most: $amount, $_temp0.';
  }

  @override
  String summaryBestSeller(String name, String quantity) {
    return 'Your best seller this week is $name ($quantity).';
  }

  @override
  String summaryLowStock(String name, String quantity) {
    return '$name is running low: $quantity left.';
  }

  @override
  String get summaryStartHint =>
      'Tap Speak to make your first invoice of the day.';

  @override
  String summaryByAi(String time) {
    return 'Written by AI at $time';
  }

  @override
  String get summaryOnDevice => 'From your records';

  @override
  String get summaryWriting => 'Writing a friendlier version…';

  @override
  String get summaryReadAloud => 'Read aloud';

  @override
  String get summaryStopReading => 'Stop reading';

  @override
  String get summaryRefresh => 'Write it again';

  @override
  String get remind => 'Remind';

  @override
  String remindTitle(String name) {
    return 'Remind $name';
  }

  @override
  String get overdue => 'Overdue';

  @override
  String owedFor(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'owed for $days days',
      one: 'owed for 1 day',
      zero: 'owed since today',
    );
    return '$_temp0';
  }

  @override
  String remindedAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Reminded $days days ago',
      one: 'Reminded yesterday',
      zero: 'Reminded today',
    );
    return '$_temp0';
  }

  @override
  String invoicesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices',
      one: '1 invoice',
    );
    return '$_temp0';
  }

  @override
  String get reminderLanguage => 'Message language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languagePidgin => 'Pidgin';

  @override
  String get reminderMessageLabel => 'Message (you can change it)';

  @override
  String get addPaymentDetailsHint =>
      'Add your bank details so reminders tell customers how to pay.';

  @override
  String get addBankDetails => 'Add bank details';

  @override
  String reminderNoPhone(String name) {
    return 'No phone number saved for $name. WhatsApp will ask who to send it to.';
  }

  @override
  String get copyMessage => 'Copy message';

  @override
  String get messageCopied => 'Message copied';

  @override
  String get reminderOpened => 'Reminder opened in WhatsApp';

  @override
  String debtNudge(String name, String amount, int days) {
    return '$name has owed you $amount for $days days.';
  }

  @override
  String reminderGreeting(String name, String business) {
    return 'Hello $name, this is $business.';
  }

  @override
  String reminderOwe(String amount, String invoices) {
    return 'A friendly reminder that you still owe $amount for $invoices.';
  }

  @override
  String reminderOneInvoice(String number, String date) {
    return 'invoice $number ($date)';
  }

  @override
  String reminderManyInvoices(int count, String numbers) {
    return '$count invoices ($numbers)';
  }

  @override
  String reminderPayBy(String bank, String account, String accountName) {
    return 'You can pay by transfer to $bank $account ($accountName).';
  }

  @override
  String get reminderThanks => 'Thank you!';

  @override
  String get howCustomersPay => 'How customers pay you';

  @override
  String get howCustomersPayHint =>
      'Shown on payment reminders so customers know where to send money.';

  @override
  String get bankName => 'Bank';

  @override
  String get accountNumber => 'Account number';

  @override
  String get accountName => 'Account name';

  @override
  String get accountNumberInvalid => 'Account numbers have 10 digits';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String notificationsUnread(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new notifications',
      one: '1 new notification',
    );
    return '$_temp0';
  }

  @override
  String dailySummaryTitle(String date) {
    return 'Your day · $date';
  }

  @override
  String get writtenByAiShort => 'Written by AI';

  @override
  String get popUpOffer =>
      'Get a pop-up at 7 pm with your summary while VoiceInvoice is open in your browser.';

  @override
  String get allowPopUps => 'Allow pop-ups';

  @override
  String get tourBellTitle => 'Your day, every evening';

  @override
  String get tourBellBody =>
      'At 7 pm a summary of your sales, payments and debts arrives here. Tap the bell any time to see today so far.';

  @override
  String get summaryDayNoSales => 'No sales that day.';

  @override
  String summaryDaySold(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices',
      one: '1 invoice',
    );
    return 'You sold $amount from $_temp0.';
  }

  @override
  String get summaryDaySame => 'Same as the day before.';

  @override
  String summaryDayMore(String amount) {
    return 'That\'s $amount more than the day before.';
  }

  @override
  String summaryDayLess(String amount) {
    return 'That\'s $amount less than the day before.';
  }

  @override
  String summaryDayCameIn(String amount) {
    return '$amount came in from customers.';
  }

  @override
  String get voiceTranscribing => 'Writing down what you said…';

  @override
  String get voiceTranscribeOffline =>
      'Couldn’t reach the voice service. Check your internet, or type what you sold.';

  @override
  String get voiceTranscribeBusy =>
      'The voice service is busy. Try again in a minute, or type what you sold.';

  @override
  String get voiceTranscribeFailed =>
      'Couldn’t write that down. Tap the mic and try again, or type it.';

  @override
  String get forgotPassword => 'Forgot password?';

  @override
  String get resetTitle => 'Reset your password';

  @override
  String get resetSubtitle =>
      'Enter your email. We’ll send you a link to choose a new password.';

  @override
  String get sendLink => 'Send link';

  @override
  String resetSent(String email) {
    return 'We sent a link to $email. Open it on this phone, in this browser, to choose a new password.';
  }

  @override
  String get checkSpam => 'Can’t find it? Check your spam folder.';

  @override
  String get backToLogIn => 'Back to log in';

  @override
  String get newPasswordTitle => 'Choose a new password';

  @override
  String newPasswordSubtitle(String email) {
    return 'You’ll use it with $email to log in.';
  }

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get savePassword => 'Save password';

  @override
  String get passwordSaved => 'Password changed';

  @override
  String get accountSection => 'Account';

  @override
  String get changePassword => 'Change password';

  @override
  String get changeEmail => 'Change email';

  @override
  String get changeEmailSubtitle =>
      'We’ll send a link to the new email. Your email changes when you open it.';

  @override
  String currentEmail(String email) {
    return 'Now: $email';
  }

  @override
  String get newEmailLabel => 'New email';

  @override
  String emailChangeSent(String email) {
    return 'We sent a link to $email. Open it to finish changing your email.';
  }

  @override
  String get emailChangeBothNote =>
      'You may also get an email at your current address asking you to approve the change.';

  @override
  String get emailUnchanged => 'This is already your email';

  @override
  String get emailInUse => 'Another account already uses this email.';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteAccountFailed =>
      'Couldn’t delete your account. Check your internet and try again.';

  @override
  String get signOutTitle => 'Sign out?';

  @override
  String get signOutMessage =>
      'You can log back in any time. Your records stay saved to your account.';

  @override
  String get deleteAccountTitle => 'Delete your account?';

  @override
  String get deleteAccountMessage =>
      'You’ll lose everything in VoiceInvoice, for good. This can’t be undone, and we can’t get it back for you.';

  @override
  String get deleteLosesProfile => 'Your business profile and bank details';

  @override
  String get deleteLosesInvoices => 'Every invoice and receipt';

  @override
  String get deleteLosesCustomers => 'Your customers and what they owe you';

  @override
  String get deleteLosesProducts => 'Your products and stock';

  @override
  String get deleteLosesPayments => 'Payments and daily reports';

  @override
  String get deleteAcknowledge => 'I understand I’ll lose everything';

  @override
  String get deleteEverything => 'Delete everything';

  @override
  String get deleteAccountHint => 'Removes your business and all its records';

  @override
  String get loginSection => 'Login';

  @override
  String get editBusiness => 'Edit business';

  @override
  String get chooseBank => 'Choose your bank';

  @override
  String get chooseBankFirst => 'Choose the bank for this account';

  @override
  String get searchBanks => 'Search banks';

  @override
  String useTypedBank(String bank) {
    return 'Use “$bank”';
  }

  @override
  String get accountNameNeeded => 'Enter the name on the account';

  @override
  String get accountNameHint =>
      'Type the name exactly as your bank shows it, so customers can check before they pay.';

  @override
  String get reportToday => 'Today so far';

  @override
  String get reportYesterday => 'Yesterday';

  @override
  String get dailyReport => 'Daily report';

  @override
  String get close => 'Close';

  @override
  String get dailyReportsTitle => 'Daily reports';

  @override
  String get dailyReportsSubtitle =>
      'A note for each day. Tap one to read it all.';

  @override
  String get tapToAdd => 'Tap to add';

  @override
  String get reports => 'Reports';

  @override
  String get periodThisWeek => 'This week';

  @override
  String get periodLastWeek => 'Last week';

  @override
  String get periodThisMonth => 'This month';

  @override
  String get periodLastMonth => 'Last month';

  @override
  String get periodPickDates => 'Pick dates';

  @override
  String get periodCustomName => 'Picked dates';

  @override
  String get comparedSameDaysLastWeek => 'the same days last week';

  @override
  String get comparedWeekBefore => 'the week before';

  @override
  String get comparedSameDaysLastMonth => 'the same days last month';

  @override
  String get comparedMonthBefore => 'the month before';

  @override
  String comparedDaysBefore(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'the $days days before',
      one: 'the day before',
    );
    return '$_temp0';
  }

  @override
  String changeUp(int percent, String than) {
    return '$percent% up on $than';
  }

  @override
  String changeDown(int percent, String than) {
    return '$percent% down on $than';
  }

  @override
  String changeSame(String than) {
    return 'Same as $than';
  }

  @override
  String changeNoneBefore(String than) {
    return 'No sales $than to compare with';
  }

  @override
  String get statSales => 'Sales';

  @override
  String get statInvoices => 'Invoices';

  @override
  String get statAverage => 'Average sale';

  @override
  String get statCollected => 'Money collected';

  @override
  String get statUnpaid => 'Not yet paid';

  @override
  String get salesByDay => 'Sales by day';

  @override
  String get salesByWeek => 'Sales by week';

  @override
  String get bestSellersTitle => 'Best sellers';

  @override
  String get topCustomersTitle => 'Top customers';

  @override
  String get lowStockTitle => 'Running low';

  @override
  String get invoicesTitle => 'Invoices';

  @override
  String get noSalesInPeriod => 'No sales in this period yet.';

  @override
  String customerOwes(String amount) {
    return 'Owes $amount';
  }

  @override
  String get customerAllPaid => 'All paid';

  @override
  String stockLeft(String quantity) {
    return '$quantity left';
  }

  @override
  String soldQuantity(String quantity) {
    return '$quantity sold';
  }

  @override
  String weekOf(String date) {
    return 'Week of $date';
  }

  @override
  String chartBar(String date, String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices',
      one: '1 invoice',
    );
    return '$date: $amount, $_temp0';
  }

  @override
  String get downloadReport => 'Download report';

  @override
  String get reportPdfOption => 'PDF report';

  @override
  String get downloadPdfHint => 'To print, share on WhatsApp or keep';

  @override
  String get reportCsvOption => 'Spreadsheet (CSV)';

  @override
  String get downloadCsvHint => 'Every invoice, for Excel or your accountant';

  @override
  String get downloadFailed => 'Couldn’t make the file. Try again.';

  @override
  String get reportPdfTitle => 'Sales report';

  @override
  String reportMadeOn(String date) {
    return 'Made with VoiceInvoice on $date';
  }

  @override
  String get colDate => 'Date';

  @override
  String get colWeekOf => 'Week of';

  @override
  String get colInvoice => 'Invoice';

  @override
  String get colCustomer => 'Customer';

  @override
  String get colTotal => 'Total';

  @override
  String get colBalance => 'Balance';

  @override
  String get colTotalNaira => 'Total (NGN)';

  @override
  String get colPaidNaira => 'Paid (NGN)';

  @override
  String get colBalanceNaira => 'Balance (NGN)';

  @override
  String get colTotalRow => 'Total';

  @override
  String get colItem => 'Item';

  @override
  String get colQuantity => 'Quantity';

  @override
  String get colBought => 'Bought';
}
