import 'package:dio/dio.dart';
import 'package:flutter_app/data/adapters/routine_adapter.dart';
import 'package:flutter_app/data/adapters/user_adapter.dart';
import 'package:flutter_app/data/network/dio_client_factory.dart';
import 'package:flutter_app/data/network/i_routine_api_client.dart';
import 'package:flutter_app/data/network/routine_api_client.dart';
import 'package:flutter_app/data/repositories/hive_routine_repository.dart';
import 'package:flutter_app/data/repositories/hive_theme_repository.dart';
import 'package:flutter_app/data/repositories/hive_user_repository.dart';
import 'package:flutter_app/data/repositories/i_routine_cache.dart';
import 'package:flutter_app/data/repositories/remote_routine_repository.dart';
import 'package:flutter_app/data/services/connectivity_service.dart';
import 'package:flutter_app/data/services/flashlight_service.dart';
import 'package:flutter_app/data/services/mqtt_service.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/models/user.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/domain/repositories/i_theme_repository.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/domain/services/i_flashlight_service.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

final GetIt sl = GetIt.instance;

Future<void> initDependencies() async {
  await Hive.initFlutter();

  final routineAdapter = RoutineAdapter();
  if (!Hive.isAdapterRegistered(routineAdapter.typeId)) {
    Hive.registerAdapter(routineAdapter);
  }
  final userAdapter = UserAdapter();
  if (!Hive.isAdapterRegistered(userAdapter.typeId)) {
    Hive.registerAdapter(userAdapter);
  }

  final routinesBox = await Hive.openBox<Routine>('routinesBox');
  final usersBox = await Hive.openBox<User>('usersBox');
  final settingsBox = await Hive.openBox<String>('settingsBox');

  sl
    ..registerLazySingleton<IThemeRepository>(
      () => HiveThemeRepository(settingsBox),
    )
    ..registerLazySingleton<IUserRepository>(() => HiveUserRepository(usersBox))
    ..registerLazySingleton<IConnectivityService>(
      ConnectivityService.new,
      dispose: (service) => service.dispose(),
    )
    ..registerLazySingleton<IFlashlightService>(FlashlightService.new)
    ..registerLazySingleton<Dio>(DioClientFactory.create)
    ..registerLazySingleton<IRoutineApiClient>(
      () => RoutineApiClient(sl<Dio>()),
    )
    ..registerLazySingleton<IRoutineCache>(
      () => HiveRoutineRepository(routinesBox),
    )
    ..registerLazySingleton<IRoutineRepository>(
      () => RemoteRoutineRepository(
        apiClient: sl<IRoutineApiClient>(),
        localCache: sl<IRoutineCache>(),
        connectivityService: sl<IConnectivityService>(),
      ),
    )
    ..registerLazySingleton<IMqttService>(
      MqttService.new,
      dispose: (service) => service.dispose(),
    );
}
