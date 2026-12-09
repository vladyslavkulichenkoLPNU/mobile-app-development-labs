import 'package:flutter_app/logic/flashlight/flashlight_cubit.dart';
import 'package:flutter_app/logic/flashlight/flashlight_state.dart';
import 'package:flutter_app/ui/widgets/centered_content.dart';
import 'package:flutter_app/ui/widgets/flashlight_alert_dialog.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

class StartingScreen extends StatefulWidget {
  const StartingScreen({super.key});

  @override
  State<StartingScreen> createState() => _StartingScreenState();
}

class _StartingScreenState extends State<StartingScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      context.read<FlashlightCubit>().handleBackgrounded();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: CenteredContent(
            child: BlocConsumer<FlashlightCubit, FlashlightState>(
              listenWhen: (previous, current) =>
                  current.alert != null && previous.alertId != current.alertId,
              listener: (context, state) {
                final alert = state.alert;
                if (alert != null) {
                  showFlashlightAlertDialog(context: context, alert: alert);
                }
              },
              builder: (context, state) {
                final logoColor = state.isOn
                    ? Colors.amber
                    : Theme.of(context).colorScheme.primary;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: GestureDetector(
                        key: const ValueKey('starting_logo_easter_egg'),
                        behavior: HitTestBehavior.opaque,
                        onLongPress: context.read<FlashlightCubit>().toggle,
                        child: Icon(
                          Icons.device_unknown,
                          size: 80,
                          color: logoColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Smart Sync Hub',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 40),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/login');
                      },
                      child: const Text(
                        'Login',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/register');
                      },
                      child: const Text(
                        'Register',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
