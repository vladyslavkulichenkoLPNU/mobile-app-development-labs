import 'package:flutter_bloc/flutter_bloc.dart';

Future<List<S>> collectStates<S>(
  Cubit<S> cubit,
  Future<void> Function() act,
) async {
  final states = <S>[];
  final subscription = cubit.stream.listen(states.add);
  try {
    await act();
    await Future<void>.delayed(Duration.zero);
    return states;
  } finally {
    await subscription.cancel();
  }
}
