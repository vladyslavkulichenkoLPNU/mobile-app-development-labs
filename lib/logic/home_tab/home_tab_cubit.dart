import 'package:flutter_app/logic/home_tab/home_tab.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeTabCubit extends Cubit<HomeTab> {
  HomeTabCubit() : super(HomeTab.routines);

  void selectTab(HomeTab tab) {
    if (state != tab) {
      emit(tab);
    }
  }
}
