import 'package:flutter_app/di/service_locator.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:flutter_app/ui/screens/home_screen.dart';
import 'package:flutter_app/ui/screens/login_screen.dart';
import 'package:flutter_app/ui/screens/registration_screen.dart';
import 'package:flutter_app/ui/screens/starting_screen.dart';
import 'package:flutter_app/ui/screens/user_profile_screen.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();

  final userRepository = sl<IUserRepository>();
  final currentUser = await userRepository.getCurrentUser();

  runApp(
    SmartSyncApp(
      userRepository: userRepository,
      routineRepository: sl<IRoutineRepository>(),
      connectivityService: sl<IConnectivityService>(),
      mqttService: sl<IMqttService>(),
      initialRoute: currentUser != null ? '/dashboard' : '/',
    ),
  );
}

class SmartSyncApp extends StatelessWidget {
  final IUserRepository userRepository;
  final IRoutineRepository routineRepository;
  final IConnectivityService connectivityService;
  final IMqttService mqttService;
  final String initialRoute;

  const SmartSyncApp({
    required this.userRepository,
    required this.routineRepository,
    required this.connectivityService,
    required this.mqttService,
    required this.initialRoute,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Sync Hub',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      initialRoute: initialRoute,
      routes: {
        '/': (context) => const StartingScreen(),
        '/login': (context) => LoginScreen(
          authRepository: userRepository,
          connectivityService: connectivityService,
        ),
        '/register': (context) =>
            RegistrationScreen(authRepository: userRepository),
        '/dashboard': (context) => HomeScreen(
          routineRepository: routineRepository,
          connectivityService: connectivityService,
          mqttService: mqttService,
        ),
        '/profile': (context) => UserProfileScreen(
          authRepository: userRepository,
          mqttService: mqttService,
        ),
      },
    );
  }
}
