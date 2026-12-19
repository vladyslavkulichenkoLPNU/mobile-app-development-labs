import 'package:flutter_app/di/service_locator.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/domain/services/i_flashlight_service.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:flutter_app/logic/auth/auth_cubit.dart';
import 'package:flutter_app/logic/flashlight/flashlight_cubit.dart';
import 'package:flutter_app/logic/home_tab/home_tab_cubit.dart';
import 'package:flutter_app/logic/monitoring/monitoring_cubit.dart';
import 'package:flutter_app/logic/profile/profile_cubit.dart';
import 'package:flutter_app/logic/routines/routines_cubit.dart';
import 'package:flutter_app/ui/screens/home_screen.dart';
import 'package:flutter_app/ui/screens/login_screen.dart';
import 'package:flutter_app/ui/screens/registration_screen.dart';
import 'package:flutter_app/ui/screens/starting_screen.dart';
import 'package:flutter_app/ui/screens/user_profile_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

Map<String, WidgetBuilder> buildAppRoutes() {
  return {
    '/': _buildStartingRoute,
    '/login': _buildLoginRoute,
    '/register': _buildRegisterRoute,
    '/dashboard': _buildDashboardRoute,
    '/profile': _buildProfileRoute,
  };
}

Widget _buildStartingRoute(BuildContext _) {
  return BlocProvider<FlashlightCubit>(
    create: (_) => FlashlightCubit(flashlightService: sl<IFlashlightService>()),
    child: const StartingScreen(),
  );
}

AuthCubit _createAuthCubit(BuildContext _) {
  return AuthCubit(
    userRepository: sl<IUserRepository>(),
    connectivityService: sl<IConnectivityService>(),
  );
}

Widget _buildLoginRoute(BuildContext _) {
  return const BlocProvider<AuthCubit>(
    create: _createAuthCubit,
    child: LoginScreen(),
  );
}

Widget _buildRegisterRoute(BuildContext _) {
  return const BlocProvider<AuthCubit>(
    create: _createAuthCubit,
    child: RegistrationScreen(),
  );
}

Widget _buildDashboardRoute(BuildContext _) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<RoutinesCubit>(
        create: (_) =>
            RoutinesCubit(routineRepository: sl<IRoutineRepository>())
              ..loadRoutines(),
      ),
      BlocProvider<MonitoringCubit>(
        create: (_) => MonitoringCubit(
          connectivityService: sl<IConnectivityService>(),
          mqttService: sl<IMqttService>(),
        )..init(),
      ),
      BlocProvider<HomeTabCubit>(create: (_) => HomeTabCubit()),
    ],
    child: const HomeScreen(),
  );
}

Widget _buildProfileRoute(BuildContext _) {
  return BlocProvider<ProfileCubit>(
    create: (_) => ProfileCubit(
      userRepository: sl<IUserRepository>(),
      routineRepository: sl<IRoutineRepository>(),
      mqttService: sl<IMqttService>(),
    )..loadProfile(),
    child: const UserProfileScreen(),
  );
}
