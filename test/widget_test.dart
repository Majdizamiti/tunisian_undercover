import 'package:flutter_test/flutter_test.dart';
import 'package:game/data/app_state.dart';
import 'package:game/data/word_pack.dart';
import 'package:game/main.dart';
import 'package:game/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

AppState _createTestState() {
  return AppState(
    initialPacks: const [
      WordPack(
        id: 'food',
        name: 'الماكلة',
        mode: PackMode.simple,
        version: 1,
        entries: [
          WordEntry(
            civil: 'كسكسي',
            undercover: 'مقرونة',
            civilArabizi: 'couscous',
            undercoverArabizi: 'makrouna',
          ),
        ],
      ),
      WordPack(
        id: 'nightlife',
        name: 'السهريات والخروجات',
        mode: PackMode.adult,
        version: 1,
        entries: [
          WordEntry(
            civil: 'لاونج',
            undercover: 'كافي شانتان',
          ),
        ],
      ),
    ],
  );
}

void main() {
  testWidgets('Welcome screen renders RTL and navigates to Home', (tester) async {
    final state = _createTestState();
    addTearDown(state.dispose);

    await tester.pumpWidget(DerjaGameApp(appState: state));

    expect(find.text('شكون الدخيل؟'), findsWidgets);
    expect(find.text('دخول للعبة'), findsOneWidget);
    expect(find.text('جدول النقاط'), findsOneWidget);

    final direction = Directionality.of(
      tester.element(find.text('دخول للعبة')),
    );
    expect(direction, TextDirection.rtl);

    await tester.ensureVisible(find.text('دخول للعبة'));
    await tester.tap(find.text('دخول للعبة'));
    await tester.pumpAndSettle();

    expect(find.text('إلعب'), findsOneWidget);
    expect(find.text('كلماتي والحزم'), findsOneWidget);
    expect(find.text('+18 (مقفول)'), findsOneWidget);
    expect(state.adultModeOptedIn, isFalse);
  });

  testWidgets('+18 age gate requires both confirmations before opting in', (tester) async {
    final state = _createTestState();
    addTearDown(state.dispose);

    await tester.pumpWidget(DerjaGameApp(appState: state));

    await tester.ensureVisible(find.text('دخول للعبة'));
    await tester.tap(find.text('دخول للعبة'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('+18 (مقفول)'));
    await tester.tap(find.text('+18 (مقفول)'));
    await tester.pumpAndSettle();

    expect(find.text('محتوى الكبار (+18)'), findsOneWidget);

    final activateButton = find.widgetWithText(FilledButton, 'تفعيل وضع +18');
    expect(tester.widget<FilledButton>(activateButton).onPressed, isNull);

    await tester.tap(find.text('أؤكد أن عمري 18 سنة أو أكثر'));
    await tester.pump();
    expect(tester.widget<FilledButton>(activateButton).onPressed, isNull);

    final optInCheckbox = find.text('أرغب في تفعيل وضع "+18" اختيارياً');
    await tester.ensureVisible(optInCheckbox);
    await tester.tap(optInCheckbox);
    await tester.pump();
    expect(tester.widget<FilledButton>(activateButton).onPressed, isNotNull);

    await tester.ensureVisible(activateButton);
    await tester.tap(activateButton);
    await tester.pumpAndSettle();

    expect(state.adultModeOptedIn, isTrue);
    expect(state.selectedMode, PackMode.adult);
    await tester.scrollUntilVisible(
      find.text('+18 (مفعّل)'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('+18 (مفعّل)'), findsOneWidget);
  });

  testWidgets('Plays through Setup -> Reveal -> Discussion -> Vote tie flow', (tester) async {
    final state = _createTestState();
    addTearDown(state.dispose);

    await tester.pumpWidget(DerjaGameApp(appState: state));

    await tester.ensureVisible(find.text('دخول للعبة'));
    await tester.tap(find.text('دخول للعبة'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('إلعب'));
    await tester.pumpAndSettle();

    expect(find.text('إعداد الجولة'), findsOneWidget);

    // Add 4 players
    for (final name in ['أمين', 'سلمى', 'يوسف', 'مريم']) {
      await tester.enterText(find.byType(TextField), name);
      await tester.tap(find.byIcon(Icons.person_add_alt_1_rounded));
      await tester.pumpAndSettle();
    }

    final dealButton = find.text('وزّع الأدوار');
    await tester.ensureVisible(dealButton);
    await tester.tap(dealButton);
    await tester.pumpAndSettle();

    // 4 players pick their own mystery cards (4 cards shown)
    expect(find.text('اختار بطاقتك'), findsOneWidget);
    final pickOrder = [3, 1, 0, 2];
    for (var i = 0; i < 4; i++) {
      expect(find.text('اختار بطاقتك'), findsOneWidget);
      final cardFinder = find.byKey(ValueKey('mystery_card_${pickOrder[i]}'));
      expect(cardFinder, findsOneWidget);
      await tester.ensureVisible(cardFinder);
      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      // Player sees only their own revealed card and no other mystery card.
      expect(find.text('اكشف كلمتك بالسر'), findsOneWidget);
      for (var c = 0; c < 4; c++) {
        expect(find.byKey(ValueKey('mystery_card_$c')), findsNothing);
      }

      final nextText = i == 3 ? 'فهمت، ابدأ النقاش' : 'فهمت، خبّي البطاقة';
      final nextBtn = find.text(nextText);
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      // After closing, the claimed card is locked and no word is shown on the grid.
      if (i < 3) {
        expect(find.byKey(ValueKey('claimed_card_${pickOrder[i]}')), findsOneWidget);
        expect(find.byKey(ValueKey('mystery_card_${pickOrder[i]}')), findsNothing);
        expect(find.text('كسكسي'), findsNothing);
        expect(find.text('مقرونة'), findsNothing);
        expect(find.text('ما عندكش كلمة!'), findsNothing);
      }
    }

    expect(find.text('وقت النقاش'), findsOneWidget);
    expect(find.textContaining('الجولة 1'), findsOneWidget);

    final voteBtn = find.text('مرّ للتصويت');
    await tester.ensureVisible(voteBtn);
    await tester.tap(voteBtn);
    await tester.pumpAndSettle();

    expect(find.text('التصويت'), findsOneWidget);

    final tieBtn = find.text('تعادل (ما يخرج حتى حد)');
    await tester.ensureVisible(tieBtn);
    await tester.tap(tieBtn);
    await tester.pumpAndSettle();

    expect(find.text('وقت النقاش'), findsOneWidget);
    expect(find.textContaining('الجولة 2'), findsOneWidget);
    expect(find.textContaining('التصويت اللي فات طلع تعادل'), findsOneWidget);
  });

  testWidgets('Custom words dialog rejects duplicate built-in pairs', (tester) async {
    final state = _createTestState();
    addTearDown(state.dispose);

    await tester.pumpWidget(DerjaGameApp(appState: state));

    await tester.ensureVisible(find.text('دخول للعبة'));
    await tester.tap(find.text('دخول للعبة'));
    await tester.pumpAndSettle();

    final myWordsBtn = find.text('كلماتي والحزم');
    await tester.ensureVisible(myWordsBtn);
    await tester.tap(myWordsBtn);
    await tester.pumpAndSettle();

    final addBtn = find.text('زيد زوج');
    await tester.ensureVisible(addBtn);
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'مقرونة');
    await tester.enterText(fields.at(1), 'كسكسي');

    await tester.tap(find.text('حفظ'));
    await tester.pump();

    expect(find.text('الزوج هذا موجود بالعكس قبل.'), findsOneWidget);
  });

  testWidgets('6 players show 6 mystery cards and lock claimed cards without leaking words', (tester) async {
    final state = _createTestState();
    addTearDown(state.dispose);

    await tester.pumpWidget(DerjaGameApp(appState: state));

    await tester.ensureVisible(find.text('دخول للعبة'));
    await tester.tap(find.text('دخول للعبة'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('إلعب'));
    await tester.pumpAndSettle();

    for (final name in ['أمين', 'سلمى', 'يوسف', 'مريم', 'أحمد', 'نور']) {
      await tester.enterText(find.byType(TextField), name);
      await tester.tap(find.byIcon(Icons.person_add_alt_1_rounded));
      await tester.pumpAndSettle();
    }

    final dealButton = find.text('وزّع الأدوار');
    await tester.ensureVisible(dealButton);
    await tester.tap(dealButton);
    await tester.pumpAndSettle();

    // Verify exactly 6 face-down mystery cards are rendered.
    for (var i = 0; i < 6; i++) {
      expect(find.byKey(ValueKey('mystery_card_$i')), findsOneWidget);
    }

    // Player 1 picks card #5 (index 4).
    final firstPick = find.byKey(const ValueKey('mystery_card_4'));
    await tester.ensureVisible(firstPick);
    await tester.tap(firstPick);
    await tester.pumpAndSettle();

    expect(find.text('اكشف كلمتك بالسر'), findsOneWidget);
    expect(find.text('بطاقة أمين · رقم 5'), findsOneWidget);

    // Toggle hide temporarily works.
    await tester.tap(find.text('خبّي الكلمة مؤقتاً'));
    await tester.pumpAndSettle();
    expect(find.text('أظهر الكلمة'), findsOneWidget);
    expect(find.text('كسكسي'), findsNothing);
    expect(find.text('مقرونة'), findsNothing);

    // Finish Player 1's turn.
    await tester.tap(find.text('فهمت، خبّي البطاقة'));
    await tester.pumpAndSettle();

    // Card #5 is locked with Player 1 and tapping it does nothing.
    final lockedCard = find.byKey(const ValueKey('claimed_card_4'));
    expect(lockedCard, findsOneWidget);
    await tester.tap(lockedCard);
    await tester.pumpAndSettle();
    expect(find.text('اختار بطاقتك'), findsOneWidget);
    expect(find.text('سلمى'), findsOneWidget);
    expect(find.text('كسكسي'), findsNothing);
    expect(find.text('مقرونة'), findsNothing);
  });

  testWidgets('Dark mode toggle switches theme and scaffold colors', (tester) async {
    final state = _createTestState();
    addTearDown(state.dispose);

    await tester.pumpWidget(DerjaGameApp(appState: state));
    await tester.ensureVisible(find.text('دخول للعبة'));
    await tester.tap(find.text('دخول للعبة'));
    await tester.pumpAndSettle();

    expect(state.isDarkMode, isFalse);

    final lightScaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    final lightCtx = tester.element(find.byType(Scaffold).first);
    expect(lightCtx.sidi.isDark, isFalse);
    expect(lightScaffold.backgroundColor, isNull);
    expect(Theme.of(lightCtx).scaffoldBackgroundColor, SidiPalette.light.wall);

    await tester.tap(find.byIcon(Icons.dark_mode_rounded));
    await tester.pumpAndSettle();

    expect(state.isDarkMode, isTrue);
    final darkCtx = tester.element(find.byType(Scaffold).first);
    expect(darkCtx.sidi.isDark, isTrue);
    expect(Theme.of(darkCtx).scaffoldBackgroundColor, SidiPalette.dark.wall);

    await tester.tap(find.byIcon(Icons.light_mode_rounded));
    await tester.pumpAndSettle();
    expect(state.isDarkMode, isFalse);
  });

  testWidgets('Forgot word declares player publicly and reveals only that player card', (tester) async {
    final state = _createTestState();
    addTearDown(state.dispose);

    await tester.pumpWidget(DerjaGameApp(appState: state));

    await tester.ensureVisible(find.text('دخول للعبة'));
    await tester.tap(find.text('دخول للعبة'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('إلعب'));
    await tester.pumpAndSettle();

    for (final name in ['أمين', 'سلمى', 'يوسف', 'مريم']) {
      await tester.enterText(find.byType(TextField), name);
      await tester.tap(find.byIcon(Icons.person_add_alt_1_rounded));
      await tester.pumpAndSettle();
    }

    final dealButton = find.text('وزّع الأدوار');
    await tester.ensureVisible(dealButton);
    await tester.tap(dealButton);
    await tester.pumpAndSettle();

    for (var i = 0; i < 4; i++) {
      final cardFinder = find.byKey(ValueKey('mystery_card_$i'));
      await tester.ensureVisible(cardFinder);
      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      final nextBtn = find.text(i == 3 ? 'فهمت، ابدأ النقاش' : 'فهمت، خبّي البطاقة');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
    }

    expect(find.text('وقت النقاش'), findsOneWidget);

    final forgotBtn = find.text('نسيت كلمتي؟ (إعلان وفتح بطاقتي)');
    await tester.ensureVisible(forgotBtn);
    await tester.tap(forgotBtn);
    await tester.pumpAndSettle();

    // Declaration sheet appears; select 'سلمى'.
    expect(find.text('نسيت كلمتك؟'), findsOneWidget);
    final sheetSalma = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('سلمى'),
    );
    await tester.ensureVisible(sheetSalma);
    await tester.tap(sheetSalma);
    await tester.pumpAndSettle();

    // Hand-off gate declares Salma and keeps card face down until she taps.
    expect(find.text('مراجعة البطاقة'), findsOneWidget);
    expect(find.text('تم الإعلان للجميع إنو سلمى نسى كلمتو (1×)'), findsOneWidget);
    expect(find.text('بطاقة سلمى مقفولة'), findsOneWidget);
    expect(find.text('كسكسي'), findsNothing);
    expect(find.text('مقرونة'), findsNothing);

    // Reveal ONLY Salma's card.
    final revealBtn = find.text('أنا سلمى — أظهر بطاقتي');
    await tester.ensureVisible(revealBtn);
    await tester.tap(revealBtn);
    await tester.pumpAndSettle();

    final salma = state.activeGame!.players.firstWhere((p) => p.name == 'سلمى');
    expect(find.text(salma.word ?? 'ما عندكش كلمة!'), findsOneWidget);

    // Hide and return to DiscussionScreen with public declaration banner & badge.
    final doneBtn = find.text('فهمت، خبّي البطاقة');
    await tester.ensureVisible(doneBtn);
    await tester.tap(doneBtn);
    await tester.pumpAndSettle();

    expect(find.text('وقت النقاش'), findsOneWidget);
    expect(find.textContaining('سلمى أعلن إنّو نسى كلمتو وعاود شاف بطاقتو (1×).'), findsOneWidget);
    expect(find.text('عاود شاف كلمتو (1×)'), findsOneWidget);
    expect(find.text('كسكسي'), findsNothing);
    expect(find.text('مقرونة'), findsNothing);
  });

  testWidgets('Special roles can be toggled in setup and announce Goddess & Mr. Meme in discussion', (tester) async {
    final state = _createTestState();
    addTearDown(state.dispose);

    await tester.pumpWidget(DerjaGameApp(appState: state));

    await tester.ensureVisible(find.text('دخول للعبة'));
    await tester.tap(find.text('دخول للعبة'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('إلعب'));
    await tester.pumpAndSettle();

    // Add 5 players so Lovers (5+) is unlocked too.
    for (final name in ['أمين', 'سلمى', 'يوسف', 'مريم', 'أحمد']) {
      await tester.enterText(find.byType(TextField), name);
      await tester.tap(find.byIcon(Icons.person_add_alt_1_rounded));
      await tester.pumpAndSettle();
    }

    // Open Special Roles Page from Setup Screen
    final specialRolesCard = find.byKey(const ValueKey('open_special_roles_card'));
    await tester.ensureVisible(specialRolesCard);
    await tester.tap(specialRolesCard);
    await tester.pumpAndSettle();

    expect(find.text('الأدوار الخاصة'), findsOneWidget);

    // Enable Goddess of Justice & Mr. Meme.
    final goddessSwitch = find.byKey(const ValueKey('special_role_switch_goddessOfJustice'));
    await tester.ensureVisible(goddessSwitch);
    await tester.tap(goddessSwitch);
    await tester.pumpAndSettle();

    final mrMemeSwitch = find.byKey(const ValueKey('special_role_switch_mrMeme'));
    await tester.ensureVisible(mrMemeSwitch);
    await tester.tap(mrMemeSwitch);
    await tester.pumpAndSettle();

    // Confirm and pop back to SetupScreen
    final confirmBtn = find.text('تأكيد الأدوار المختارة');
    await tester.ensureVisible(confirmBtn);
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();

    final dealButton = find.text('وزّع الأدوار');
    await tester.ensureVisible(dealButton);
    await tester.tap(dealButton);
    await tester.pumpAndSettle();

    for (var i = 0; i < 5; i++) {
      final cardFinder = find.byKey(ValueKey('mystery_card_$i'));
      await tester.ensureVisible(cardFinder);
      await tester.tap(cardFinder);
      await tester.pumpAndSettle();

      final nextBtn = find.text(i == 4 ? 'فهمت، ابدأ النقاش' : 'فهمت، خبّي البطاقة');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
    }

    expect(find.text('وقت النقاش'), findsOneWidget);
    expect(find.textContaining('آلهة العدل:'), findsOneWidget);
    expect(find.textContaining('مستر ميم الجولة هذي:'), findsOneWidget);
    expect(find.text('إشارات فقط'), findsOneWidget);
  });
}
