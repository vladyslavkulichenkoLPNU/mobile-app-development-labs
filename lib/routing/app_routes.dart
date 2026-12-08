import 'package:flutter_app/di/service_locator.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:flutter_app/logic/auth/auth_cubit.dart';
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

Map<String, WidgetBuilder> buildAppRoutes({
  required IUserRepository userRepository,
  required IRoutineRepository routineRepository,
  required IConnectivityService connectivityService,
  required IMqttService mqttService,
}) {
  return {
    '/': (_) => const StartingScreen(),
    '/login': (_) => _buildLoginRoute(userRepository, connectivityService),
    '/register': (_) => _buildRegisterRoute(userRepository),
    '/dashboard': (_) => _buildDashboardRoute(
      routineRepository,
      connectivityService,
      mqttService,
    ),
    '/profile': (_) => _buildProfileRoute(userRepository, mqttService),
  };
}

AuthCubit _createAuthCubit(BuildContext _) {
  return AuthCubit(
    userRepository: sl<IUserRepository>(),
    connectivityService: sl<IConnectivityService>(),
  );
}

Widget _buildLoginRoute(
  IUserRepository userRepository,
  IConnectivityService connectivityService,
) {
  return BlocProvider<AuthCubit>(
    create: _createAuthCubit,
    child: LoginScreen(
      authRepository: userRepository,
      connectivityService: connectivityService,
    ),
  );
}

Widget _buildRegisterRoute(IUserRepository userRepository) {
  return BlocProvider<AuthCubit>(
    create: _createAuthCubit,
    child: RegistrationScreen(authRepository: userRepository),
  );
}

Widget _buildDashboardRoute(
  IRoutineRepository routineRepository,
  IConnectivityService connectivityService,
  IMqttService mqttService,
) {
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
    child: HomeScreen(
      routineRepository: routineRepository,
      connectivityService: connectivityService,
      mqttService: mqttService,
    ),
  );
}

Widget _buildProfileRoute(
  IUserRepository userRepository,
  IMqttService mqttService,
) {
  return BlocProvider<ProfileCubit>(
    create: (_) => ProfileCubit(
      userRepository: sl<IUserRepository>(),
      mqttService: sl<IMqttService>(),
    )..loadProfile(),
    child: UserProfileScreen(
      authRepository: userRepository,
      mqttService: mqttService,
    ),
  );
}
