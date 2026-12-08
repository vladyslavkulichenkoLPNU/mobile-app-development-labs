import 'package:flutter_app/ui/widgets/home_drawer.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeTabCubit extends Cubit<HomeTab> {
  HomeTabCubit() : super(HomeTab.routines);

  void selectTab(HomeTab tab) {
    if (state != tab) {
      emit(tab);
    }
  }
}
