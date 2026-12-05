import 'package:drift/drift.dart'
    show DatabaseConnection, Table, TableInfo, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_invoice/app.dart';
import 'package:voice_invoice/core/auth/auth_service.dart';
import 'package:voice_invoice/core/router/app_router.dart';
import 'package:voice_invoice/core/activity/activity_logger.dart';
import 'package:voice_invoice/core/database/app_database.dart';
import 'package:voice_invoice/core/money/money.dart';
import 'package:voice_invoice/core/sync/sync_engine.dart';
import 'package:voice_invoice/features/business/data/business_repository.dart';
import 'package:voice_invoice/features/notifications/data/daily_digest.dart';
import 'package:voice_invoice/features/notifications/data/notification_store.dart';
import 'package:voice_invoice/features/notifications/presentation/report_note.dart';
import 'package:voice_invoice/core/utils/dates.dart';
import 'package:voice_invoice/features/onboarding/data/tour_store.dart';
import 'package:voice_invoice/features/customers/data/customer_repository.dart';
import 'package:voice_invoice/features/invoices/data/invoice_repository.dart';
import 'package:voice_invoice/features/products/data/product_repository.dart';
import 'package:voice_invoice/features/summary/data/summary_ai.dart';
import 'package:voice_invoice/features/voice/data/speech_recognizer.dart';
import 'package:voice_invoice/features/voice/data/audio_recorder.dart';
import 'package:voice_invoice/features/voice/data/voice_ai.dart';
import 'package:voice_invoice/features/voice/data/voice_transcriber.dart';
import 'package:voice_invoice/features/voice/domain/voice_parse_result.dart';

import 'helpers/fake_auth_service.dart';
import 'helpers/fake_speech_recognizer.dart';
import 'helpers/fake_notification_store.dart';
import 'helpers/fake_summary_ai.dart';
import 'helpers/fake_tour_store.dart';
import 'helpers/fake_voice_ai.dart';
import 'helpers/fake_voice_service.dart';

/// Lets real async work (database queries) complete between frames.
/// `pumpAndSettle` alone can't: it runs in fake time, and the splash
/// spinner animates until the first query returns.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// closeStreamsSynchronously: otherwise drift's stream-cleanup timer keeps
/// the fake-time test zone from ever finishing.
AppDatabase memoryDatabase() => AppDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

Future<void> pumpApp(
  WidgetTester tester, {
  required AppDatabase db,
  required AuthService auth,
  SpeechRecognizer? speech,
  VoiceAi? voiceAi,
  TourStore? tours,
  SummaryAi? summaryAi,
  DateTime Function()? clock,
  AudioRecorder? recorder,
  VoiceTranscriber? transcriber,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        authServiceProvider.overrideWithValue(auth),
        splashMinimumProvider.overrideWithValue(Duration.zero),
        tourStoreProvider.overrideWithValue(tours ?? FakeTourStore()),
        summaryCacheProvider.overrideWithValue(FakeSummaryCache()),
        // Midday by default: the 7 pm summary hasn't been written yet.
        clockProvider.overrideWithValue(clock ?? _middayToday),
        notificationStoreProvider.overrideWithValue(FakeNotificationStore()),
        if (summaryAi != null) summaryAiProvider.overrideWithValue(summaryAi),
        if (speech != null) speechRecognizerProvider.overrideWithValue(speech),
        if (voiceAi != null) voiceAiProvider.overrideWithValue(voiceAi),
        if (recorder != null) audioRecorderProvider.overrideWithValue(recorder),
        if (transcriber != null)
          voiceTranscriberProvider.overrideWithValue(transcriber),
      ],
      child: const VoiceInvoiceApp(),
    ),
  );
  await settle(tester);
}

/// Scrolls [finder] into view, then taps it.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
}

DateTime _middayToday() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, 12);
}

/// What the user sees typed in [field] (not its label or hint).
String fieldValue(WidgetTester tester, Finder field) => tester
    .widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    )
    .controller
    .text;

/// Unmount first so stream queries are cancelled, then close the db and
/// flush drift's cleanup timer.
Future<void> tearDownApp(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(db.close);
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('email sign-up: two fields → setup → dashboard', (tester) async {
    final db = memoryDatabase();
    final auth = FakeAuthService();
    await pumpApp(tester, db: db, auth: auth);

    // Signed out: the splash hands over to Sign up.
    expect(find.text('Create your account'), findsOneWidget);
    final create = find.widgetWithText(FilledButton, 'Create account');
    // Two fields only: no name, no box to tick (the terms are a line of text).
    expect(find.byType(Checkbox), findsNothing);
    expect(find.textContaining('By continuing'), findsOneWidget);

    // Checks the fields before trying.
    await tester.enterText(find.byKey(const Key('authEmail')), 'nkechi@');
    await tester.enterText(find.byKey(const Key('authPassword')), '123');
    await tapVisible(tester, create);
    await settle(tester);
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Use at least 6 characters'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('authEmail')),
      'nkechi@example.com',
    );
    await tester.enterText(find.byKey(const Key('authPassword')), 'secret1');
    await tapVisible(tester, create);
    await settle(tester);

    // Setup: no phone from sign-in, so it's typed in.
    expect(find.text('Set up your business'), findsOneWidget);
    expect(find.text('Change'), findsNothing);
    await tester.enterText(
      find.byKey(const Key('businessName')),
      'Mama Nkechi Provisions',
    );
    await tester.enterText(
      find.byKey(const Key('businessPhone')),
      '08031234567',
    );
    await settle(tester);
    // The leading 0 is dropped (+234 is already shown).
    expect(
      fieldValue(tester, find.byKey(const Key('businessPhone'))),
      '803 123 4567',
    );
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text("Today's sales"), findsOneWidget);

    final business = (await tester.runAsync(
      () => db.select(db.businesses).getSingle(),
    ))!;
    expect(business.ownerId, 'email-nkechi@example.com');
    expect(business.phone, '+2348031234567');
    // The invoice code is derived from the name, even with no preview shown.
    expect(business.invoicePrefix, 'MNP');

    await tearDownApp(tester, db);
  });

  testWidgets('log in: link from sign up, wrong then right password', (
    tester,
  ) async {
    final db = memoryDatabase();
    final auth = FakeAuthService()..accounts['ada@example.com'] = 'secret1';
    await pumpApp(tester, db: db, auth: auth);

    await tapVisible(tester, find.widgetWithText(TextButton, 'Log in'));
    await settle(tester);
    expect(find.text('Welcome back'), findsOneWidget);
    // Logging in doesn't ask for the terms again.
    expect(find.byType(Checkbox), findsNothing);

    await tester.enterText(
      find.byKey(const Key('authEmail')),
      'ada@example.com',
    );
    await tester.enterText(find.byKey(const Key('authPassword')), 'wrong12');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
    await settle(tester);
    expect(find.text('Wrong email or password'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('authPassword')), 'secret1');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
    await settle(tester);
    expect(find.text('Set up your business'), findsOneWidget);

    await tearDownApp(tester, db);
  });

  testWidgets('Change lets the trader use a different business line', (
    tester,
  ) async {
    final db = memoryDatabase();
    final auth = FakeAuthService(
      signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
    );
    await pumpApp(tester, db: db, auth: auth);

    await tester.enterText(
      find.byKey(const Key('businessName')),
      'Bola Stores',
    );
    await tester.tap(find.text('Change'));
    await settle(tester);
    final businessPhone = find.byKey(const Key('businessPhone'));
    await tester.enterText(businessPhone, '09012345678');
    await settle(tester);
    expect(fieldValue(tester, businessPhone), '901 234 5678');

    await tester.tap(find.text('Save'));
    await settle(tester);
    final business = (await tester.runAsync(
      () => db.select(db.businesses).getSingle(),
    ))!;
    expect(business.phone, '+2349012345678');

    await tearDownApp(tester, db);
  });

  testWidgets('Google sign-up leaves the phone empty', (tester) async {
    final db = memoryDatabase();
    final auth = FakeAuthService();
    await pumpApp(tester, db: db, auth: auth);

    await tapVisible(tester, find.text('Continue with Google'));
    await settle(tester);
    expect(find.text('Set up your business'), findsOneWidget);
    expect(find.text('Change'), findsNothing);

    await tearDownApp(tester, db);
  });

  testWidgets('invoice: quick-add a product, generate, see it on home', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 1000 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = memoryDatabase();
    await tester.runAsync(() async {
      final sync = SyncEngine(db);
      final log = ActivityLogger(db, sync);
      final business = await BusinessRepository(db, sync, log).create(
        ownerId: 'u1',
        name: 'Mama Nkechi Provisions',
        phone: '+2348031234567',
        invoicePrefix: 'MNP',
      );
      await ProductRepository(db, sync, log).create(
        businessId: business.id,
        name: 'Rice',
        defaultPrice: Money.fromNaira(20000),
        unit: 'bag',
        stockQuantity: 30,
      );
    });
    final auth = FakeAuthService(
      signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
    );
    await pumpApp(tester, db: db, auth: auth);

    Future<double?> stock() async =>
        (await tester.runAsync(() => db.select(db.products).getSingle()))!
            .stockQuantity;

    await tester.tap(find.text('Create an invoice'));
    await settle(tester);
    // Adding a customer comes first; search finds saved ones.
    expect(find.text('Add customer'), findsOneWidget);
    expect(find.byTooltip('Search saved customers'), findsOneWidget);

    // Tap the product chip twice: one line, quantity 2.
    final chip = find.textContaining('Rice · ');
    await tester.tap(chip);
    await settle(tester);
    await tester.tap(chip);
    await settle(tester);
    expect(find.text('2 bag × ₦20,000'), findsOneWidget);

    // Generating goes straight to the receipt.
    await tester.tap(find.text('Generate invoice'));
    await settle(tester);
    final number = 'MNP-${DateTime.now().year}-0001';
    expect(find.text('Download PDF'), findsOneWidget);
    expect(find.text('Walk-in customer'), findsOneWidget);
    expect(find.text('₦40,000'), findsWidgets);
    expect(await stock(), 28);

    // Edit → Save only lights up after a change → back to the receipt.
    await tester.tap(find.text('Edit'));
    await settle(tester);
    final save = find.widgetWithText(FilledButton, 'Save');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.tap(find.textContaining('Rice · '));
    await settle(tester);
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    await tester.tap(save);
    await settle(tester);
    expect(find.text('Download PDF'), findsOneWidget);
    expect(find.text('₦60,000'), findsWidgets); // Updated receipt.
    expect(await stock(), 27); // Only the extra bag.

    // Payments: part-pay by transfer → Partly paid; overpaying is refused;
    // pay the rest → Paid.
    expect(find.text('Unpaid'), findsWidgets);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Record payment'));
    await settle(tester);
    final amount = find.byKey(const Key('paymentAmount'));
    expect(fieldValue(tester, amount), '60000'); // Starts at the balance.
    await tester.enterText(amount, '20000');
    await tester.tap(find.text('Transfer'));
    await tester.tap(find.widgetWithText(FilledButton, 'Record payment'));
    await settle(tester);
    expect(find.text('Partly paid'), findsWidgets);
    expect(find.text('₦40,000'), findsWidgets); // Balance due.

    await tester.tap(find.widgetWithText(OutlinedButton, 'Record payment'));
    await settle(tester);
    await tester.enterText(amount, '50000');
    await tester.tap(find.widgetWithText(FilledButton, 'Record payment'));
    await settle(tester);
    expect(find.textContaining('more than the balance'), findsOneWidget);
    await tester.tap(find.textContaining('Full balance'));
    await tester.tap(find.widgetWithText(FilledButton, 'Record payment'));
    await settle(tester);
    expect(find.text('Paid'), findsWidgets);
    expect(find.widgetWithText(OutlinedButton, 'Record payment'), findsNothing);

    // Home: the invoice is in history; tapping it opens the receipt.
    await tester.pageBack();
    await settle(tester);
    // The day summary sits above Recent invoices: scroll down to it.
    await tester.scrollUntilVisible(find.text(number), 300);
    expect(find.text(number), findsOneWidget);
    await tester.tap(find.text(number));
    await settle(tester);
    expect(find.text('Download PDF'), findsOneWidget);

    await tearDownApp(tester, db);
  });

  testWidgets('voice: Speak over home → items fill in → create the invoice', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = memoryDatabase();
    await tester.runAsync(() async {
      final sync = SyncEngine(db);
      final log = ActivityLogger(db, sync);
      final business = await BusinessRepository(db, sync, log).create(
        ownerId: 'u1',
        name: 'Mama Nkechi Provisions',
        phone: '+2348031234567',
        invoicePrefix: 'MNP',
      );
      await ProductRepository(db, sync, log).create(
        businessId: business.id,
        name: 'Rice',
        defaultPrice: Money.fromNaira(20000),
        unit: 'bag',
        stockQuantity: 30,
      );
    });
    final speech = FakeSpeechRecognizer();
    await pumpApp(
      tester,
      db: db,
      auth: FakeAuthService(
        signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
      ),
      speech: speech,
    );

    // Speak opens the voice sheet over the home screen, already listening.
    // No invoice exists until the list is turned into one.
    await tester.tap(find.text('Speak'));
    await settle(tester);
    expect(find.text('Say what you sold'), findsOneWidget);
    // Opening it doesn't record; tapping the mic does.
    expect(speech.isListening, isFalse);
    await tester.tap(find.bySemanticsLabel('Tap the mic and speak').first);
    await settle(tester);
    expect(speech.isListening, isTrue);
    // The recording bar: timer, and "Speak now…" until words arrive.
    expect(find.text('0:00'), findsOneWidget);
    expect(find.text('Speak now…'), findsOneWidget);
    // 20 s with nothing said: nudge to speak; words make it go away.
    const nudge = 'Speak into the mic so we can make your list.';
    expect(find.text(nudge), findsNothing);
    await tester.pump(const Duration(seconds: 21));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(nudge), findsOneWidget);
    Future<int> invoiceCount() async =>
        (await tester.runAsync(() => db.select(db.invoices).get()))!.length;
    expect(await invoiceCount(), 0);

    // Items appear while the trader is still talking.
    speech.hear('two bags of rice', isFinal: false);
    await settle(tester);
    expect(find.text('Hearing you…'), findsOneWidget);
    expect(find.text(nudge), findsNothing);
    expect(find.text('2 bag × ₦20,000'), findsOneWidget);
    speech.hear('two bags of rice and three tins of milk');
    await settle(tester);
    expect(find.text('Milk'), findsOneWidget);
    // Milk isn't a saved product and had no price: not ticked yet.
    expect(find.textContaining('Add a price'), findsOneWidget);
    expect(find.text('Create invoice with 1 item'), findsOneWidget);

    // Stop, then give milk a price.
    await tester.tap(find.bySemanticsLabel('Listening… tap to stop').first);
    await settle(tester);
    expect(speech.isListening, isFalse);
    await tester.tap(find.text('Milk'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('voiceItemPrice')), '500');
    await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
    await settle(tester);
    await tester.tap(find.text('Create invoice with 2 items'));
    await settle(tester);

    // The new invoice opens with the items, ready for a customer.
    expect(await invoiceCount(), 1);
    expect(find.text('New invoice'), findsOneWidget);
    expect(find.text('Add customer'), findsOneWidget);
    expect(find.text('₦41,500'), findsWidgets); // 2 × 20,000 + 3 × 500
    final items = (await tester.runAsync(
      () => db.select(db.invoiceItems).get(),
    ))!;
    expect(items.map((i) => i.source).toSet(), {ItemSource.voice});
    final rice = items.firstWhere((i) => i.description == 'Rice');
    expect(rice.productId, isNotNull);
    expect(rice.quantity, 2);

    // Typing works too (no microphone needed).
    await tester.tap(find.text('Speak items'));
    await settle(tester);
    speech.stop();
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('voiceText')),
      'one bag of rice',
    );
    await settle(tester);
    expect(find.text('Add 1 item'), findsOneWidget);
    await tester.tap(find.text('Add 1 item'));
    await settle(tester);
    expect(find.text('1 item added'), findsOneWidget);
    expect(await invoiceCount(), 1); // Added to the same invoice.

    await tearDownApp(tester, db);
  });

  testWidgets('voice: the AI checks the list once the trader stops', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = memoryDatabase();
    await tester.runAsync(() async {
      final sync = SyncEngine(db);
      final log = ActivityLogger(db, sync);
      final business = await BusinessRepository(db, sync, log).create(
        ownerId: 'u1',
        name: 'Mama Nkechi Provisions',
        phone: '+2348031234567',
        invoicePrefix: 'MNP',
      );
      await ProductRepository(db, sync, log).create(
        businessId: business.id,
        name: 'Rice',
        defaultPrice: Money.fromNaira(20000),
        unit: 'bag',
        stockQuantity: 30,
      );
    });
    final speech = FakeSpeechRecognizer();
    // The AI reads "Mama Gold" as the saved Rice and drops the chit-chat.
    final ai = FakeVoiceAi(
      (transcript, catalog) => [
        ParsedItem(
          name: catalog.single.name,
          quantity: 3,
          unit: 'bag',
          unitPrice: catalog.single.unitPrice,
          productId: catalog.single.id,
          confidence: 0.95,
        ),
      ],
    );
    await pumpApp(
      tester,
      db: db,
      auth: FakeAuthService(
        signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
      ),
      speech: speech,
      voiceAi: ai,
    );

    await tester.tap(find.text('Speak'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Tap the mic and speak').first);
    await settle(tester);
    speech.hear('okay so she wants three bags of mama gold, that is all');
    await settle(tester);
    // Not while listening.
    expect(ai.calls, isEmpty);

    speech.stop();
    await settle(tester);
    expect(ai.calls, [
      'okay so she wants three bags of mama gold, that is all',
    ]);
    expect(find.text('Checked by AI'), findsOneWidget);
    expect(find.text('3 bag × ₦20,000'), findsOneWidget);
    expect(find.text('Create invoice with 1 item'), findsOneWidget);

    await tester.tap(find.text('Create invoice with 1 item'));
    await settle(tester);
    final item = (await tester.runAsync(
      () => db.select(db.invoiceItems).getSingle(),
    ))!;
    expect(item.description, 'Rice');
    expect(item.quantity, 3);
    expect(item.productId, isNotNull);

    await tearDownApp(tester, db);
  });

  testWidgets('a token refresh keeps the trader on the home screen', (
    tester,
  ) async {
    final db = memoryDatabase();
    await tester.runAsync(
      () =>
          BusinessRepository(
            db,
            SyncEngine(db),
            ActivityLogger(db, SyncEngine(db)),
          ).create(
            ownerId: 'u1',
            name: 'Mama Nkechi Provisions',
            phone: '+2348031234567',
            invoicePrefix: 'MNP',
          ),
    );
    final auth = FakeAuthService(
      signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
    );
    await pumpApp(tester, db: db, auth: auth);
    expect(find.text("Today's sales"), findsOneWidget);

    // Supabase repeats the user; nothing should reload or flash.
    auth.refreshToken();
    await tester.pump();
    expect(find.text("Today's sales"), findsOneWidget);
    expect(find.text('VoiceInvoice'), findsNothing); // No splash.
    await settle(tester);
    expect(find.text("Today's sales"), findsOneWidget);

    await tearDownApp(tester, db);
  });

  testWidgets('first visit: the home tour plays once; Settings replays it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = memoryDatabase();
    await tester.runAsync(
      () =>
          BusinessRepository(
            db,
            SyncEngine(db),
            ActivityLogger(db, SyncEngine(db)),
          ).create(
            ownerId: 'u1',
            name: 'Mama Nkechi Provisions',
            phone: '+2348031234567',
            invoicePrefix: 'MNP',
          ),
    );
    final tours = FakeTourStore(seenByDefault: false);
    await pumpApp(
      tester,
      db: db,
      auth: FakeAuthService(
        signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
      ),
      tours: tours,
    );
    await tester.pump(const Duration(milliseconds: 700));
    await settle(tester);

    // Step 1 of 5 points at Speak.
    expect(find.text('Talk to make an invoice'), findsOneWidget);
    expect(find.bySemanticsLabel('Tip 1 of 5'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('Save what you sell'), findsOneWidget);
    // Tapping the dimmed page also moves on.
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    expect(find.text('See who owes you'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await settle(tester);
    expect(find.text('See who owes you'), findsNothing);
    expect(await tours.hasSeen('u1'), isTrue);

    // Settings → Show tips again plays it from the start.
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    await tester.tap(find.text('Show tips again'));
    await tester.pump(const Duration(milliseconds: 500));
    await settle(tester);
    expect(find.text('Talk to make an invoice'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Next'));
      await settle(tester);
    }
    expect(find.text('Settings and tips'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await settle(tester);
    expect(find.text('Settings and tips'), findsNothing);
    expect(find.text("Today's sales"), findsOneWidget);

    await tearDownApp(tester, db);
  });

  testWidgets('home: the day summary shows at once, then the AI rewords it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = memoryDatabase();
    await tester.runAsync(() async {
      final sync = SyncEngine(db);
      final log = ActivityLogger(db, sync);
      final business = await BusinessRepository(db, sync, log).create(
        ownerId: 'u1',
        name: 'Mama Nkechi Provisions',
        phone: '+2348031234567',
        invoicePrefix: 'MNP',
      );
      final rice = await ProductRepository(db, sync, log).create(
        businessId: business.id,
        name: 'Rice',
        defaultPrice: Money.fromNaira(20000),
        unit: 'bag',
        stockQuantity: 30,
      );
      final invoices = InvoiceRepository(db, sync, log);
      final draft = await invoices.startDraft(business.id);
      await invoices.addItem(
        draft.id,
        description: 'Rice',
        quantity: 2,
        unitPrice: Money.fromNaira(20000),
        unit: 'bag',
        productId: rice.id,
      );
      await invoices.generate(draft.id);
    });
    final ai = FakeSummaryAi('A good day: ₦40,000 in sales already.');
    await pumpApp(
      tester,
      db: db,
      auth: FakeAuthService(
        signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
      ),
      summaryAi: ai,
    );

    // The live summary lives behind the bell, as today's daily report.
    expect(find.text('Today so far'), findsNothing);
    await tester.tap(find.byTooltip('Notifications'));
    await settle(tester);
    expect(find.text('Daily reports'), findsOneWidget);

    // Written on the device first, straight away.
    expect(find.text('Today so far'), findsOneWidget);
    expect(
      find.textContaining('You sold ₦40,000 today from 1 invoice.'),
      findsOneWidget,
    );

    // Once the figures settle, the AI version (with its tip) replaces it.
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);
    expect(ai.calls, ['en']);
    expect(find.text('A good day: ₦40,000 in sales already.'), findsOneWidget);
    // The note opens as a sheet with the tip; × closes it.
    await tester.tap(find.text('Today so far'));
    await settle(tester);
    expect(find.byKey(const Key('reportSheet')), findsOneWidget);
    expect(find.text('Remind Ada Obi about the ₦40,000.'), findsOneWidget);
    expect(find.text('Written by AI at 3:04 pm'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    expect(find.byKey(const Key('reportSheet')), findsNothing);

    // Same figures: not asked again.
    await tester.pump(const Duration(minutes: 2));
    await settle(tester);
    expect(ai.calls, hasLength(1));

    await tearDownApp(tester, db);
  });

  testWidgets('reminders: home nudge → message → copied → reminded', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = memoryDatabase();
    await tester.runAsync(() async {
      final sync = SyncEngine(db);
      final log = ActivityLogger(db, sync);
      final business = await BusinessRepository(db, sync, log).create(
        ownerId: 'u1',
        name: 'Mama Nkechi Provisions',
        phone: '+2348031234567',
        invoicePrefix: 'MNP',
      );
      final ada = await CustomerRepository(db, sync, log).create(
        businessId: business.id,
        name: 'Ada Obi',
        phone: '+2348090000000',
      );
      final invoices = InvoiceRepository(db, sync, log);
      final draft = await invoices.startDraft(business.id);
      await invoices.setCustomer(draft.id, ada.id);
      await invoices.addItem(
        draft.id,
        description: 'Rice',
        quantity: 1,
        unitPrice: Money.fromNaira(20000),
      );
      await invoices.generate(draft.id);
      // Issued 9 days ago: overdue.
      await (db.update(db.invoices)..where((i) => i.id.equals(draft.id))).write(
        InvoicesCompanion(
          issuedAt: Value(
            DateTime.now().subtract(const Duration(days: 9)).toUtc(),
          ),
        ),
      );
    });
    await pumpApp(
      tester,
      db: db,
      auth: FakeAuthService(
        signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
      ),
    );

    // Home nudges about the overdue debt.
    const nudge = 'Ada Obi has owed you ₦20,000 for 9 days.';
    expect(find.text(nudge), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Remind'));
    await settle(tester);

    // A ready message, in English (no language switch).
    expect(find.text('Remind Ada Obi'), findsOneWidget);
    String message() =>
        fieldValue(tester, find.byKey(const Key('reminderMessage')));
    expect(message(), startsWith('Hello Ada, this is Mama Nkechi Provisions.'));
    expect(message(), contains('₦20,000'));
    // No bank details yet: a hint to add them.
    expect(find.text('Add bank details'), findsOneWidget);
    expect(find.text('Pidgin'), findsNothing);

    await tester.tap(find.text('Copy message'));
    await settle(tester);
    expect(find.text('Message copied'), findsOneWidget);
    // Reminded: no more nudge for now.
    expect(find.text(nudge), findsNothing);

    // Who owes you: per customer, overdue, reminded today.
    await tester.tap(find.text('Money people owe you'));
    await settle(tester);
    expect(find.text('Ada Obi'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('Reminded today'), findsOneWidget);
    expect(find.textContaining('owed for 9 days'), findsOneWidget);

    await tearDownApp(tester, db);
  });

  testWidgets('evening summaries: missed days fill in, the bell shows new', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime daysAgo(int n, int hour) =>
        DateTime(today.year, today.month, today.day - n, hour);
    final db = memoryDatabase();
    await tester.runAsync(() async {
      final sync = SyncEngine(db);
      final log = ActivityLogger(db, sync);
      final business = await BusinessRepository(db, sync, log).create(
        ownerId: 'u1',
        name: 'Mama Nkechi Provisions',
        phone: '+2348031234567',
        invoicePrefix: 'MNP',
      );
      // Signed up 4 days ago.
      await (db.update(db.businesses)..where((b) => b.id.equals(business.id)))
          .write(BusinessesCompanion(createdAt: Value(daysAgo(4, 9).toUtc())));
      final invoices = InvoiceRepository(db, sync, log);
      Future<void> sell(int naira, DateTime when) async {
        final draft = await invoices.startDraft(business.id);
        await invoices.addItem(
          draft.id,
          description: 'Rice',
          quantity: 1,
          unitPrice: Money.fromNaira(naira),
        );
        await invoices.generate(draft.id);
        await (db.update(db.invoices)..where((i) => i.id.equals(draft.id)))
            .write(InvoicesCompanion(issuedAt: Value(when.toUtc())));
      }

      await sell(20000, daysAgo(3, 10));
      await sell(25000, daysAgo(2, 11));
      // Nothing sold yesterday: no summary for it.
    });

    // 8 am: today's summary isn't due; the missed days are filled in.
    await pumpApp(
      tester,
      db: db,
      auth: FakeAuthService(
        signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
      ),
      clock: () => DateTime(today.year, today.month, today.day, 8),
    );
    await settle(tester);
    expect(find.byTooltip('2 new notifications'), findsOneWidget);

    await tester.tap(find.byTooltip('2 new notifications'));
    await settle(tester);
    expect(find.text('Daily reports'), findsOneWidget);
    // Today's note so far, then the two evening reports.
    expect(find.byType(ReportNote), findsNWidgets(3));
    expect(find.text('Today so far'), findsOneWidget);
    expect(find.text(formatWeekdayDate(daysAgo(2, 0))), findsOneWidget);
    // Day-neutral wording: these may be read the next morning.
    expect(
      find.textContaining('You sold ₦25,000 from 1 invoice.'),
      findsOneWidget,
    );
    expect(
      find.textContaining("That's ₦5,000 more than the day before."),
      findsOneWidget,
    );
    expect(
      find.textContaining('You sold ₦20,000 from 1 invoice.'),
      findsOneWidget,
    );

    // Opened: read, so the dot is gone back on home.
    await tester.pageBack();
    await settle(tester);
    expect(find.byTooltip('Notifications'), findsOneWidget);

    await tearDownApp(tester, db);
  });

  testWidgets('better voice: record → written down → items', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = memoryDatabase();
    await tester.runAsync(() async {
      final sync = SyncEngine(db);
      final log = ActivityLogger(db, sync);
      final business = await BusinessRepository(db, sync, log).create(
        ownerId: 'u1',
        name: 'Mama Nkechi Provisions',
        phone: '+2348031234567',
        invoicePrefix: 'MNP',
      );
      await ProductRepository(db, sync, log).create(
        businessId: business.id,
        name: 'Rice',
        defaultPrice: Money.fromNaira(20000),
        unit: 'bag',
        stockQuantity: 30,
      );
    });
    final recorder = FakeAudioRecorder();
    var offline = false;
    final transcriber = FakeVoiceTranscriber(
      (catalog) => offline
          ? const Transcription.failed(TranscribeFailure.offline)
          : heardOne(catalog, 'two bags of rice for 40k', quantity: 2),
    );
    await pumpApp(
      tester,
      db: db,
      auth: FakeAuthService(
        signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
      ),
      recorder: recorder,
      transcriber: transcriber,
    );

    await tester.tap(find.text('Speak'));
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Tap the mic and speak').first);
    await settle(tester);
    expect(recorder.recording, isTrue);

    // The ring follows the real microphone level.
    recorder.level(0.6);
    await settle(tester);
    expect(find.text('Hearing you…'), findsOneWidget);

    // Stop: the recording is written down, and the items come with it.
    await tester.tap(find.bySemanticsLabel('Listening… tap to stop').first);
    await settle(tester);
    expect(transcriber.heard.single.mimeType, 'audio/mp4');
    expect(
      fieldValue(tester, find.byKey(const Key('voiceText'))),
      'two bags of rice for 40k',
    );
    expect(find.text('2 bag × ₦20,000'), findsOneWidget);
    expect(find.text('Create invoice with 1 item'), findsOneWidget);

    // No internet: say so, keep what was heard.
    offline = true;
    await tester.tap(find.bySemanticsLabel('Tap the mic and speak').first);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel('Listening… tap to stop').first);
    await settle(tester);
    expect(
      find.textContaining('Couldn’t reach the voice service'),
      findsOneWidget,
    );
    expect(find.text('2 bag × ₦20,000'), findsOneWidget);

    await tearDownApp(tester, db);
  });

  group('account basics', () {
    const email = 'ada@example.com';
    const user = AuthUser(id: 'u1', email: email, hasPassword: true);

    Future<AppDatabase> withBusiness(WidgetTester tester) async {
      final db = memoryDatabase();
      await tester.runAsync(
        () =>
            BusinessRepository(
              db,
              SyncEngine(db),
              ActivityLogger(db, SyncEngine(db)),
            ).create(
              ownerId: 'u1',
              name: 'Ada Stores',
              phone: '+2348031234567',
              invoicePrefix: 'ADA',
            ),
      );
      return db;
    }

    testWidgets('forgot password: from log in, the email carries over', (
      tester,
    ) async {
      final db = memoryDatabase();
      final auth = FakeAuthService();
      await pumpApp(tester, db: db, auth: auth);
      expect(find.text('Forgot password?'), findsNothing); // Not on sign up.
      await tapVisible(tester, find.widgetWithText(TextButton, 'Log in'));
      await settle(tester);
      await tester.enterText(find.byKey(const Key('authEmail')), email);
      await tapVisible(tester, find.text('Forgot password?'));
      await settle(tester);

      expect(find.text('Reset your password'), findsOneWidget);
      expect(fieldValue(tester, find.byKey(const Key('resetEmail'))), email);
      await tester.tap(find.widgetWithText(FilledButton, 'Send link'));
      await settle(tester);
      expect(auth.resetEmails, [email]);
      expect(find.byKey(const Key('resetSent')), findsOneWidget);
      expect(find.textContaining('We sent a link to $email'), findsOneWidget);

      await tester.tap(find.text('Back to log in'));
      await settle(tester);
      expect(find.text('Welcome back'), findsOneWidget);
      await tearDownApp(tester, db);
    });

    testWidgets('reset link: choose a new password, then home', (tester) async {
      final db = await withBusiness(tester);
      final auth = FakeAuthService()..accounts[email] = 'old-pass';
      await pumpApp(tester, db: db, auth: auth);
      expect(find.text('Create your account'), findsOneWidget);

      // Opening the emailed link signs them in, straight to the new password.
      auth.openResetLink(user);
      await settle(tester);
      expect(find.text('Choose a new password'), findsOneWidget);
      // No way round it until it's saved.
      expect(find.byType(BackButton), findsNothing);

      await tester.enterText(find.byKey(const Key('newPassword')), '123');
      await tester.tap(find.widgetWithText(FilledButton, 'Save password'));
      await settle(tester);
      expect(find.text('Use at least 6 characters'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('newPassword')), 'new-pass');
      await tester.tap(find.widgetWithText(FilledButton, 'Save password'));
      await settle(tester);
      expect(auth.accounts[email], 'new-pass');
      expect(find.text('Password changed'), findsOneWidget);
      expect(find.text("Today's sales"), findsOneWidget);
      await tearDownApp(tester, db);
    });

    testWidgets('a page opened from the reset link asks first', (tester) async {
      final db = await withBusiness(tester);
      final auth = FakeAuthService(
        signedIn: user,
        openedFromPasswordReset: true,
      );
      await pumpApp(tester, db: db, auth: auth);
      expect(find.text('Choose a new password'), findsOneWidget);
      await tearDownApp(tester, db);
    });

    testWidgets('settings: change email and password', (tester) async {
      final db = await withBusiness(tester);
      final auth = FakeAuthService(signedIn: user)
        ..accounts[email] = 'old-pass'
        ..accounts['taken@example.com'] = 'x';
      await pumpApp(tester, db: db, auth: auth);
      await tester.tap(find.byTooltip('Settings'));
      await settle(tester);

      await tapVisible(tester, find.text('Change email'));
      await settle(tester);
      expect(find.text('Now: $email'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('newEmail')), email);
      await tester.tap(find.widgetWithText(FilledButton, 'Send link'));
      await settle(tester);
      expect(find.text('This is already your email'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('newEmail')),
        'taken@example.com',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Send link'));
      await settle(tester);
      expect(
        find.text('Another account already uses this email.'),
        findsOneWidget,
      );
      await tester.enterText(find.byKey(const Key('newEmail')), 'ada@new.ng');
      await tester.tap(find.widgetWithText(FilledButton, 'Send link'));
      await settle(tester);
      expect(auth.emailChanges, ['ada@new.ng']);
      expect(find.byKey(const Key('emailChangeSent')), findsOneWidget);
      await tester.tap(find.text('Done'));
      await settle(tester);

      await tapVisible(tester, find.text('Change password'));
      await settle(tester);
      expect(find.byType(BackButton), findsOneWidget);
      await tester.enterText(find.byKey(const Key('newPassword')), 'new-pass');
      await tester.tap(find.widgetWithText(FilledButton, 'Save password'));
      await settle(tester);
      expect(auth.newPasswords, ['new-pass']);
      expect(find.text('Show tips again'), findsOneWidget); // Back on Settings.
      await tearDownApp(tester, db);
    });

    testWidgets('Google accounts have no email or password to change', (
      tester,
    ) async {
      final db = await withBusiness(tester);
      final auth = FakeAuthService(
        signedIn: const AuthUser(id: 'u1', email: email),
      );
      await pumpApp(tester, db: db, auth: auth);
      await tester.tap(find.byTooltip('Settings'));
      await settle(tester);
      expect(find.text('Change email'), findsNothing);
      expect(find.text('Change password'), findsNothing);
      expect(find.byKey(const Key('deleteAccount')), findsOneWidget);
      await tearDownApp(tester, db);
    });

    testWidgets('delete account: confirm → gone online and on this device', (
      tester,
    ) async {
      final db = await withBusiness(tester);
      final auth = FakeAuthService(signedIn: user)..failDelete = true;
      await pumpApp(tester, db: db, auth: auth);
      await tester.tap(find.byTooltip('Settings'));
      await settle(tester);

      Future<void> deleteAndConfirm() async {
        await tapVisible(tester, find.byKey(const Key('deleteAccount')));
        await settle(tester);
        expect(find.textContaining('for good'), findsOneWidget);
        expect(find.text('Every invoice and receipt'), findsOneWidget);
        // Off until they tick that they understand.
        final confirm = find.byKey(const Key('confirmButton'));
        expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
        await tester.tap(find.byKey(const Key('confirmAcknowledge')));
        await tester.pump();
        expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
        await tester.tap(confirm);
        await settle(tester);
      }

      Future<int> rows(Future<List<Object?>> Function() query) async =>
          (await tester.runAsync(query))!.length;

      // No internet: nothing is lost, and they're told.
      await deleteAndConfirm();
      expect(
        find.text(
          'Couldn’t delete your account. Check your internet and try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Show tips again'), findsOneWidget);
      expect(await rows(db.select(db.businesses).get), 1);

      // Let the message fade so it no longer covers the button.
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      auth.failDelete = false;
      await deleteAndConfirm();
      expect(auth.deleted, ['u1']);
      expect(find.text('Create your account'), findsOneWidget);
      expect(await rows(db.select(db.businesses).get), 0);
      expect(await rows(db.select(db.syncOutbox).get), 0);
      await tearDownApp(tester, db);
    });
  });

  testWidgets('profile: read-only until the pencil; bank picked from a list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = memoryDatabase();
    await tester.runAsync(
      () =>
          BusinessRepository(
            db,
            SyncEngine(db),
            ActivityLogger(db, SyncEngine(db)),
          ).create(
            ownerId: 'u1',
            name: 'Mama Nkechi Provisions',
            phone: '+2348031234567',
            invoicePrefix: 'MNP',
          ),
    );
    await pumpApp(
      tester,
      db: db,
      auth: FakeAuthService(
        signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
      ),
    );
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    await tester.tap(find.text('Business profile'));
    await settle(tester);

    // Shown, not editable.
    expect(find.text('Mama Nkechi Provisions'), findsOneWidget);
    // Empty details invite a tap, in small text under the field's name.
    expect(find.text('Tap to add'), findsNWidgets(7));
    expect(find.byType(TextField), findsNothing);
    // How customers pay comes before the other shop details.
    final pay = tester.getTopLeft(find.text('How customers pay you')).dy;
    final more = tester.getTopLeft(find.text('More shop details')).dy;
    expect(pay, lessThan(more));

    await tester.tap(find.byTooltip('Edit business'));
    await settle(tester);
    expect(find.text('Edit business'), findsOneWidget);
    final payField = tester.getTopLeft(find.byKey(const Key('bankName'))).dy;
    final address = tester.getTopLeft(find.text('Shop address')).dy;
    expect(payField, lessThan(address));

    // An account number needs its bank and name.
    await tester.enterText(
      find.byKey(const Key('accountNumber')),
      '0123456789',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(find.text('Choose the bank for this account'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('bankName')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('bankSearch')), 'monie');
    await tester.pump();
    await tester.tap(find.text('Moniepoint'));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('accountName')),
      'Nkechi Okafor',
    );
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);

    // Back on the profile, showing the saved details.
    expect(find.text('Moniepoint'), findsOneWidget);
    expect(find.text('0123456789'), findsOneWidget);
    expect(find.text('Nkechi Okafor'), findsOneWidget);
    await tearDownApp(tester, db);
  });

  testWidgets('reports: home shortcut → this week → last week → download', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = memoryDatabase();
    await tester.runAsync(() async {
      final sync = SyncEngine(db);
      final log = ActivityLogger(db, sync);
      final business = await BusinessRepository(db, sync, log).create(
        ownerId: 'u1',
        name: 'Mama Nkechi Provisions',
        phone: '+2348031234567',
        invoicePrefix: 'MNP',
      );
      final invoices = InvoiceRepository(db, sync, log);
      final draft = await invoices.startDraft(business.id);
      await invoices.addItem(
        draft.id,
        description: 'Rice',
        quantity: 2,
        unitPrice: Money.fromNaira(20000),
        unit: 'bag',
      );
      await invoices.generate(draft.id);
    });
    await pumpApp(
      tester,
      db: db,
      auth: FakeAuthService(
        signedIn: const AuthUser(id: 'u1', phone: '+2348031234567'),
      ),
    );

    await tester.tap(find.text('Reports'));
    await settle(tester);
    expect(find.text('This week'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('reportSales'))).data,
      '₦40,000',
    );
    expect(find.text('Best sellers'), findsOneWidget);
    expect(find.text('2 bag sold'), findsOneWidget);

    await tester.tap(find.text('Last week'));
    await settle(tester);
    expect(
      tester.widget<Text>(find.byKey(const Key('reportSales'))).data,
      '₦0',
    );
    expect(find.text('No sales in this period yet.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('downloadReport')));
    await settle(tester);
    expect(find.text('PDF report'), findsOneWidget);
    expect(find.text('Spreadsheet (CSV)'), findsOneWidget);
    await tearDownApp(tester, db);
  });
}
