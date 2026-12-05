// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Nigerian Pidgin (`pcm`).
class AppLocalizationsPcm extends AppLocalizations {
  AppLocalizationsPcm([String locale = 'pcm']) : super(locale);

  @override
  String get iAgreeTo => 'I gree to the';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get and => 'and';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get termsDraftNote =>
      'Test version. Dem go check this draft well before the app go public.';

  @override
  String get numberNotAllowed =>
      'This number never fit collect code. As we still dey test the app, dem must add each number for Twilio first.';

  @override
  String get methodCash => 'Cash';

  @override
  String get methodTransfer => 'Transfer';

  @override
  String get methodPos => 'POS';

  @override
  String get methodMobileMoney => 'Mobile money';

  @override
  String get paymentUnpaid => 'Never pay';

  @override
  String get paymentPartlyPaid => 'Pay small';

  @override
  String get paymentPaid => 'Don pay';

  @override
  String get payment => 'Payment';

  @override
  String get recordPayment => 'Add payment';

  @override
  String get amountReceived => 'Money wey you collect';

  @override
  String get amountPaid => 'Wetin dem don pay';

  @override
  String get balanceDue => 'Wetin remain';

  @override
  String balanceDueAmount(String amount) {
    return 'Wetin remain: $amount';
  }

  @override
  String fullBalance(String amount) {
    return 'Everything · $amount';
  }

  @override
  String get paidWith => 'How dem pay';

  @override
  String get note => 'Note';

  @override
  String moreThanBalance(String amount) {
    return 'E pass wetin remain ($amount)';
  }

  @override
  String removePaymentConfirm(String amount) {
    return 'You wan remove this $amount payment?';
  }

  @override
  String get remove => 'Remove am';

  @override
  String get whoOwesYou => 'Who dey owe you';

  @override
  String totalOwed(String amount) {
    return '$amount total wey dem owe';
  }

  @override
  String get nobodyOwesYou => 'Nobody dey owe you now. Well done!';

  @override
  String get edit => 'Change am';

  @override
  String get moreOptions => 'Other things';

  @override
  String get searchCustomers => 'Find customer wey you don save';

  @override
  String get removeCustomer => 'Comot customer';

  @override
  String get walkInNote =>
      'You never add customer. E go show as waka-pass customer.';

  @override
  String get invoiceUpdated => 'Invoice don update';

  @override
  String moreThanYesterday(String amount) {
    return '$amount pass yesterday';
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
  String get unfinishedInvoice => 'Invoice wey never finish';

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
  String get open => 'Open am';

  @override
  String get invoiceHeading => 'INVOICE';

  @override
  String get date => 'Date';

  @override
  String get status => 'Status';

  @override
  String get billTo => 'For';

  @override
  String get walkInCustomerOnInvoice => 'Waka-pass customer';

  @override
  String get thankYou => 'Thank you for buying!';

  @override
  String get madeWith => 'Made with VoiceInvoice';

  @override
  String get scanToCheck => 'Scan am to check this invoice';

  @override
  String get print => 'Print';

  @override
  String get downloadPdf => 'Download PDF';

  @override
  String get share => 'Share';

  @override
  String get sendOnWhatsApp => 'Send am for WhatsApp';

  @override
  String whatsAppMessage(
    String customer,
    String number,
    String business,
    String total,
  ) {
    return 'Hello $customer, this na your invoice $number from $business. Total: $total. Thank you!';
  }

  @override
  String get couldNotOpenWhatsApp => 'WhatsApp no gree open for this phone';

  @override
  String get customer => 'Customer';

  @override
  String get items => 'Wetin dem buy';

  @override
  String get editItem => 'Change item';

  @override
  String get itemName => 'Item name';

  @override
  String get quantity => 'How many';

  @override
  String get noItemsYet =>
      'Nothing dey here yet. Tap one goods for down or add item.';

  @override
  String get quickAdd => 'Tap make e add';

  @override
  String get subtotal => 'Subtotal';

  @override
  String get generateInvoice => 'Make the invoice';

  @override
  String get saveChanges => 'Save the changes';

  @override
  String get statusDraft => 'Draft';

  @override
  String get statusGenerated => 'E don ready';

  @override
  String get statusShared => 'E don send';

  @override
  String get statusArchived => 'Kept away';

  @override
  String get draftSavedAutomatically => 'Draft · e dey save by itself';

  @override
  String issuedOn(String date) {
    return 'Made $date';
  }

  @override
  String invoiceReady(String number) {
    return 'Invoice $number don ready';
  }

  @override
  String get addAtLeastOneItem => 'Add at least one item first';

  @override
  String get chooseCustomer => 'Pick customer';

  @override
  String get search => 'Search';

  @override
  String get addNewCustomer => 'Add new customer';

  @override
  String get lineTotal => 'Total for this one';

  @override
  String quantityTimesPrice(String quantity, String price) {
    return '$quantity × $price';
  }

  @override
  String get invalidQuantityPositive => 'Put number wey pass 0';

  @override
  String get fromYourProducts => 'From wetin you dey sell';

  @override
  String get settings => 'Settings';

  @override
  String get signOutConfirm =>
      'You wan comot from VoiceInvoice for this phone?';

  @override
  String signedInAs(String account) {
    return 'You sign in as $account';
  }

  @override
  String get selectOne => 'Pick one';

  @override
  String invoiceCodeNote(String number) {
    return 'NB: Your invoice number go be like $number. The code come from your business name and you no fit change am.';
  }

  @override
  String get appTitle => 'VoiceInvoice';

  @override
  String get loginTitle => 'You don land';

  @override
  String get loginSubtitle => 'Use your voice make invoice';

  @override
  String get usePhoneNumber => 'Use phone number';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get signInNotConnected =>
      'Sign-in never connect. Add the Supabase keys make e work.';

  @override
  String get signInFailed => 'E no gree sign in. Abeg try again.';

  @override
  String get networkError => 'Network no dey. Abeg try again.';

  @override
  String get tooManyAttempts =>
      'You don try too many times. Wait small, then try again.';

  @override
  String get enterPhoneTitle => 'Put your phone number';

  @override
  String get enterPhoneSubtitle => 'We go text you code to confirm say na you.';

  @override
  String get sendCode => 'Send code';

  @override
  String get enterCodeTitle => 'Put the 6-number code';

  @override
  String codeSentTo(String phone) {
    return 'We send am go $phone';
  }

  @override
  String get verify => 'Confirm am';

  @override
  String get resendCode => 'Send code again';

  @override
  String resendIn(int seconds) {
    return 'Send code again after ${seconds}s';
  }

  @override
  String get codeInvalid => 'That code no correct or e don expire';

  @override
  String get signOut => 'Sign out';

  @override
  String get businessSetupTitle => 'Set up your business';

  @override
  String get businessSetupSubtitle =>
      'Customers go see this one for every invoice.';

  @override
  String get verifiedAtSignIn => 'We confirm am when you sign in';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get createInvoice => 'Make invoice';

  @override
  String get shortcuts => 'Quick links';

  @override
  String get business => 'Business';

  @override
  String get today => 'Today';

  @override
  String get recentInvoices => 'Latest invoices';

  @override
  String get noInvoicesYet => 'Your invoices go show here.';

  @override
  String get businessProfile => 'Your business details';

  @override
  String get businessName => 'Business name';

  @override
  String get phoneNumber => 'Phone number';

  @override
  String get businessPhone => 'Business phone number';

  @override
  String get change => 'Change am';

  @override
  String get save => 'Save am';

  @override
  String get cancel => 'Comot';

  @override
  String get delete => 'Delete am';

  @override
  String get optional => '(if you want)';

  @override
  String get moreDetails => 'Other details';

  @override
  String get shopAddress => 'Shop address';

  @override
  String get businessType => 'Wetin you dey sell';

  @override
  String get businessTypeProvisions => 'Provisions & foodstuff';

  @override
  String get businessTypeFashion => 'Cloth & fashion';

  @override
  String get businessTypeElectronics => 'Phone & electronics';

  @override
  String get businessTypeBeauty => 'Beauty & cosmetics';

  @override
  String get businessTypeBuilding => 'Building materials';

  @override
  String get businessTypeFood => 'Food & drinks';

  @override
  String get businessTypePharmacy => 'Chemist & health';

  @override
  String get businessTypeOther => 'Other one';

  @override
  String get storefrontPhoto => 'Picture of your shop';

  @override
  String get storefrontPhotoHint => 'E go also be your profile picture';

  @override
  String get certificatePhoto => 'Certificate say na your business';

  @override
  String get certificatePhotoHint => 'We go use am confirm your business';

  @override
  String get addPhoto => 'Add picture';

  @override
  String get changePhoto => 'Change picture';

  @override
  String get fieldRequired => 'Abeg fill this one';

  @override
  String get invalidPhone => 'This phone number no correct';

  @override
  String get invalidPrice => 'Put correct price';

  @override
  String get invalidQuantity => 'Put correct number';

  @override
  String get todaySales => 'Wetin you sell today';

  @override
  String get outstandingDebts => 'Money wey people owe you';

  @override
  String get newInvoice => 'New invoice';

  @override
  String get customers => 'Customers';

  @override
  String get products => 'Wetin you dey sell';

  @override
  String get addProduct => 'Add new goods';

  @override
  String get editProduct => 'Change goods';

  @override
  String get productName => 'Name of the goods';

  @override
  String get pricePerUnit => 'Price for one (₦)';

  @override
  String get unit => 'Unit';

  @override
  String get quantityInStock => 'How many remain';

  @override
  String get noProductsYet =>
      'You never add any goods. Add wetin you dey sell.';

  @override
  String productExists(String name) {
    return '$name dey your list already';
  }

  @override
  String perUnit(String unit) {
    return 'for one $unit';
  }

  @override
  String inStock(String quantity) {
    return '$quantity remain';
  }

  @override
  String get addCustomer => 'Add customer';

  @override
  String get editCustomer => 'Change customer';

  @override
  String get customerName => 'Customer name';

  @override
  String get referenceAuto => 'We go create reference number by ourself';

  @override
  String referenceLabel(String reference) {
    return 'Reference: $reference';
  }

  @override
  String get noCustomersYet => 'You never get customer.';

  @override
  String get walkInCustomer => 'Waka-pass customer';

  @override
  String phoneBelongsTo(String name) {
    return 'Na $name get this phone number';
  }

  @override
  String similarCustomer(String name) {
    return 'You get customer wey dem dey call $name already. Save am like that?';
  }

  @override
  String get saveAnyway => 'Save am like that';

  @override
  String deleteConfirm(String name) {
    return 'You wan delete $name?';
  }

  @override
  String get somethingWentWrong => 'Something no work. Abeg try again.';

  @override
  String get speak => 'Talk';

  @override
  String get done => 'E don finish';

  @override
  String get addItem => 'Add something';

  @override
  String get total => 'Total';

  @override
  String get voiceNeedsInternet =>
      'Voice need internet. You fit write am instead.';

  @override
  String get comingSoon => 'E dey come soon';

  @override
  String get syncUpToDate => 'Everything don save for online';

  @override
  String get syncSyncing => 'E dey save for online…';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes dey wait to save',
      one: '1 change dey wait to save',
    );
    return '$_temp0';
  }

  @override
  String get syncOffline =>
      'Network no dey. Your changes dey safe for this phone.';

  @override
  String get syncFailed => 'Saving don pause. E go try again.';

  @override
  String get updateReady => 'New version don land';

  @override
  String get update => 'Update am';

  @override
  String get later => 'Later';

  @override
  String get speakItems => 'Talk the things';

  @override
  String get voiceTitle => 'Talk wetin you sell';

  @override
  String get voiceExample =>
      'Like this: “Two bag rice na 40,000, three tin milk 500 one one”';

  @override
  String get voiceTapToSpeak => 'Press the mic come talk';

  @override
  String get voiceListening => 'I dey hear you… press am make I stop';

  @override
  String get voiceHeard => 'Wetin I hear. You fit correct am.';

  @override
  String get voiceTypeHint => 'Or write am here';

  @override
  String get voiceItemsFound => 'Things wey I see';

  @override
  String get voiceNoItems =>
      'Nothing yet. Talk how many, wetin, and the price.';

  @override
  String get voiceCheckThis => 'Check am';

  @override
  String get voiceAddPrice => 'Put price';

  @override
  String voiceAddItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count things',
      one: 'Add 1 thing',
      zero: 'Add am',
    );
    return '$_temp0';
  }

  @override
  String voiceItemsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things don enter',
      one: '1 thing don enter',
    );
    return '$_temp0';
  }

  @override
  String get voiceUnsupported =>
      'Voice no dey work for this browser. Use Chrome, or write am for down.';

  @override
  String get voiceMicBlocked =>
      'Allow microphone for this site, then press the mic again.';

  @override
  String get voiceNoMic => 'I no see microphone.';

  @override
  String get voiceNoSpeech => 'I no hear anything. Press the mic try again.';

  @override
  String get voiceError => 'Voice don stop. Press the mic try again.';

  @override
  String voiceCreateInvoice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Make invoice with $count things',
      one: 'Make invoice with 1 thing',
      zero: 'Make invoice',
    );
    return '$_temp0';
  }

  @override
  String get signUpTitle => 'Open your account';

  @override
  String get signUpSubtitle => 'Use your voice make invoice. E free to try.';

  @override
  String get logInTitle => 'Welcome back';

  @override
  String get logInSubtitle => 'Log in make you see your invoices.';

  @override
  String get yourName => 'Your name';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint => 'At least 6 letters or numbers';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get createAccount => 'Open account';

  @override
  String get logIn => 'Log in';

  @override
  String get orDivider => 'or';

  @override
  String get haveAccount => 'You don get account before?';

  @override
  String get newHere => 'You be new person?';

  @override
  String get createOne => 'Open account';

  @override
  String get invalidEmail => 'Put correct email';

  @override
  String get passwordTooShort => 'Use at least 6 letters or numbers';

  @override
  String get wrongPassword => 'Email or password no correct';

  @override
  String get emailTaken =>
      'This email don get account already. Log in instead.';

  @override
  String get checkEmail =>
      'Check your email make you confirm your account, then log in.';

  @override
  String get voiceChecking => 'I dey check the list…';

  @override
  String get voiceCheckedByAi => 'AI don check am';

  @override
  String get byContinuing => 'If you continue, you agree to the';

  @override
  String get tourSpeakTitle => 'Talk make invoice';

  @override
  String get tourSpeakBody =>
      'Press Talk come talk wetin you sell, like “two bag rice na 40k”. The list go fill as you dey talk.';

  @override
  String get tourProductsTitle => 'Save wetin you dey sell';

  @override
  String get tourProductsBody =>
      'Put your things and their price one time. Then voice and quick-add go fill price for you.';

  @override
  String get tourOwedTitle => 'See who dey owe you';

  @override
  String get tourOwedBody =>
      'Press here make you see all the customers wey never pay finish.';

  @override
  String get tourMenuTitle => 'Settings and tips';

  @override
  String get tourMenuBody =>
      'Your business details, sign out, and these tips again dey here.';

  @override
  String get tourNext => 'Next';

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourDone => 'I don understand';

  @override
  String tourStepOf(int step, int count) {
    return 'Tip $step of $count';
  }

  @override
  String get showTipsAgain => 'Show the tips again';

  @override
  String get voiceRecording => 'E dey record';

  @override
  String get voiceHearingYou => 'I dey hear you…';

  @override
  String get voiceWaiting => 'Talk now…';

  @override
  String get voiceSilencePrompt =>
      'Talk inside the mic make we fit write your list.';

  @override
  String get summaryTitle => 'How your day dey go';

  @override
  String get summaryNoSales => 'You never sell anything today.';

  @override
  String summarySold(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices',
      one: '1 invoice',
    );
    return 'You don sell $amount today for $_temp0.';
  }

  @override
  String get summarySameAsYesterday => 'Na the same as yesterday.';

  @override
  String summaryMoreThanYesterday(String amount) {
    return 'E pass yesterday by $amount.';
  }

  @override
  String summaryLessThanYesterday(String amount) {
    return 'E small pass yesterday by $amount.';
  }

  @override
  String summaryCameIn(String amount) {
    return 'Customers don pay $amount today.';
  }

  @override
  String summaryOwedTotal(String amount) {
    return 'Customers dey owe you $amount for everything.';
  }

  @override
  String summaryTopDebtor(String name, String amount, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'for $days days',
      one: 'for 1 day',
      zero: 'from today',
    );
    return '$name owe pass: $amount, $_temp0.';
  }

  @override
  String summaryBestSeller(String name, String quantity) {
    return 'Wetin sell pass this week na $name ($quantity).';
  }

  @override
  String summaryLowStock(String name, String quantity) {
    return '$name don dey finish: na $quantity remain.';
  }

  @override
  String get summaryStartHint =>
      'Press Talk make you do your first invoice today.';

  @override
  String summaryByAi(String time) {
    return 'AI write am by $time';
  }

  @override
  String get summaryOnDevice => 'From your records';

  @override
  String get summaryWriting => 'I dey write am better…';

  @override
  String get summaryReadAloud => 'Read am for me';

  @override
  String get summaryStopReading => 'Stop to read';

  @override
  String get summaryRefresh => 'Write am again';

  @override
  String get remind => 'Remind am';

  @override
  String remindTitle(String name) {
    return 'Remind $name';
  }

  @override
  String get overdue => 'E don pass time';

  @override
  String owedFor(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'don owe for $days days',
      one: 'don owe for 1 day',
      zero: 'dey owe from today',
    );
    return '$_temp0';
  }

  @override
  String remindedAgo(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'You remind am $days days ago',
      one: 'You remind am yesterday',
      zero: 'You remind am today',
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
  String get reminderMessageLabel => 'Message (you fit change am)';

  @override
  String get addPaymentDetailsHint =>
      'Put your bank details make reminders tell customers how to pay.';

  @override
  String get addBankDetails => 'Put bank details';

  @override
  String reminderNoPhone(String name) {
    return 'No phone number for $name. WhatsApp go ask who you wan send am to.';
  }

  @override
  String get copyMessage => 'Copy message';

  @override
  String get messageCopied => 'Message don copy';

  @override
  String get reminderOpened => 'Reminder don open for WhatsApp';

  @override
  String debtNudge(String name, String amount, int days) {
    return '$name don owe you $amount for $days days.';
  }

  @override
  String reminderGreeting(String name, String business) {
    return 'Good day $name, na $business dey talk.';
  }

  @override
  String reminderOwe(String amount, String invoices) {
    return 'Abeg remember say you still dey owe $amount for $invoices.';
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
    return 'You fit transfer am to $bank $account ($accountName).';
  }

  @override
  String get reminderThanks => 'Thank you o!';

  @override
  String get howCustomersPay => 'How customers dey pay you';

  @override
  String get howCustomersPayHint =>
      'E go show for payment reminders make customers know where to send money.';

  @override
  String get bankName => 'Bank';

  @override
  String get accountNumber => 'Account number';

  @override
  String get accountName => 'Account name';

  @override
  String get accountNumberInvalid => 'Account number na 10 numbers';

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
  String get writtenByAiShort => 'AI write am';

  @override
  String get popUpOffer =>
      'Make e show pop-up by 7 pm with your summary when VoiceInvoice dey open for your browser.';

  @override
  String get allowPopUps => 'Allow pop-ups';

  @override
  String get tourBellTitle => 'Your day, every evening';

  @override
  String get tourBellBody =>
      'By 7 pm, summary of wetin you sell, wetin dem pay and who dey owe go land here. Press the bell anytime make you see today own.';

  @override
  String get summaryDayNoSales => 'You no sell anything that day.';

  @override
  String summaryDaySold(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices',
      one: '1 invoice',
    );
    return 'You sell $amount for $_temp0.';
  }

  @override
  String get summaryDaySame => 'Na the same as the day before.';

  @override
  String summaryDayMore(String amount) {
    return 'E pass the day before by $amount.';
  }

  @override
  String summaryDayLess(String amount) {
    return 'E small pass the day before by $amount.';
  }

  @override
  String summaryDayCameIn(String amount) {
    return 'Customers pay $amount.';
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
