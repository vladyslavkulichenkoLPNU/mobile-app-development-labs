import 'package:flutter_app/di/service_locator.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/routing/app_routes.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();

  final currentUser = await sl<IUserRepository>().getCurrentUser();

  runApp(SmartSyncApp(initialRoute: currentUser != null ? '/dashboard' : '/'));
}

class SmartSyncApp extends StatelessWidget {
  final String initialRoute;

  const SmartSyncApp({required this.initialRoute, super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Sync Hub',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      initialRoute: initialRoute,
      routes: buildAppRoutes(),
    );
  }
}
