import 'package:flutter_app/logic/home_tab/home_tab.dart';
import 'package:flutter_app/logic/home_tab/home_tab_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/cubit_test_helper.dart';

void main() {
  late HomeTabCubit cubit;

  setUp(() {
    cubit = HomeTabCubit();
  });

  tearDown(() async {
    await cubit.close();
  });

  group('HomeTabCubit', () {
    test('initial state is HomeTab.routines', () {
      expect(cubit.state, HomeTab.routines);
    });

    test('emits new tab when switching tabs', () async {
      final states = await collectStates(cubit, () async {
        cubit.selectTab(HomeTab.monitoring);
        cubit.selectTab(HomeTab.routines);
      });

      expect(states, const [HomeTab.monitoring, HomeTab.routines]);
    });

    test('does not emit when selecting already active tab', () async {
      final states = await collectStates(cubit, () async {
        cubit.selectTab(HomeTab.routines);
      });

      expect(states, isEmpty);
    });
  });
}
