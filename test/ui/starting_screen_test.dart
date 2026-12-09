import 'package:flashlight_control/flashlight_control.dart';
import 'package:flutter_app/logic/flashlight/flashlight_cubit.dart';
import 'package:flutter_app/ui/screens/starting_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/mocks.dart';

void main() {
  late MockFlashlightService mockFlashlightService;

  setUp(() {
    mockFlashlightService = MockFlashlightService();
    when(() => mockFlashlightService.turnOff()).thenAnswer((_) async {});
  });

  Future<void> pumpStartingScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<FlashlightCubit>(
          create: (_) =>
              FlashlightCubit(flashlightService: mockFlashlightService),
          child: const StartingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('StartingScreen Flashlight Easter Egg Tests', () {
    testWidgets('Long-pressing logo toggles flashlight and icon highlight', (
      WidgetTester tester,
    ) async {
      var isOn = false;
      when(() => mockFlashlightService.toggle()).thenAnswer((_) async {
        isOn = !isOn;
        return isOn;
      });

      await pumpStartingScreen(tester);

      final logoFinder = find.byKey(const ValueKey('starting_logo_easter_egg'));
      final iconFinder = find.byIcon(Icons.device_unknown);

      expect(tester.widget<Icon>(iconFinder).color, isNot(Colors.amber));

      await tester.longPress(logoFinder);
      await tester.pumpAndSettle();

      verify(() => mockFlashlightService.toggle()).called(1);
      expect(tester.widget<Icon>(iconFinder).color, Colors.amber);

      await tester.longPress(logoFinder);
      await tester.pumpAndSettle();

      verify(() => mockFlashlightService.toggle()).called(1);
      expect(tester.widget<Icon>(iconFinder).color, isNot(Colors.amber));
    });

    testWidgets(
      'Shows AlertDialog on unsupported platform and dismisses on OK',
      (WidgetTester tester) async {
        when(() => mockFlashlightService.toggle())
            .thenThrow(const FlashlightUnsupportedPlatformException());

        await pumpStartingScreen(tester);

        await tester.longPress(
          find.byKey(const ValueKey('starting_logo_easter_egg')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Flashlight Not Supported'), findsOneWidget);
        expect(
          find.text(
            'Hardware flashlight control is only supported on Android devices.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.widgetWithText(TextButton, 'OK'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
      },
    );

    testWidgets('Shows AlertDialog when flash hardware is unavailable', (
      WidgetTester tester,
    ) async {
      when(() => mockFlashlightService.toggle())
          .thenThrow(const FlashlightHardwareUnavailableException());

      await pumpStartingScreen(tester);

      await tester.longPress(
        find.byKey(const ValueKey('starting_logo_easter_egg')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Flashlight Unavailable'), findsOneWidget);
      expect(
        find.text('This device does not have an available camera flash.'),
        findsOneWidget,
      );
    });

    testWidgets('Turns off active flashlight when app pauses', (
      WidgetTester tester,
    ) async {
      when(() => mockFlashlightService.toggle()).thenAnswer((_) async => true);

      await pumpStartingScreen(tester);
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );

      await tester.longPress(
        find.byKey(const ValueKey('starting_logo_easter_egg')),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<Icon>(find.byIcon(Icons.device_unknown)).color,
        Colors.amber,
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      verify(() => mockFlashlightService.turnOff()).called(1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(
        tester.widget<Icon>(find.byIcon(Icons.device_unknown)).color,
        isNot(Colors.amber),
      );
    });
  });
}
