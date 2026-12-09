import 'package:flutter_app/logic/home_tab/home_tab.dart';
import 'package:material_ui/material_ui.dart';

class HomeDrawer extends StatelessWidget {
  final HomeTab selectedTab;
  final ValueChanged<HomeTab> onTabSelected;

  const HomeDrawer({
    required this.selectedTab,
    required this.onTabSelected,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return NavigationDrawer(
      selectedIndex: selectedTab.index,
      onDestinationSelected: (int index) {
        onTabSelected(HomeTab.values[index]);
        Navigator.pop(context);
      },
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 16, 16, 10),
          child: Row(
            children: [
              Icon(Icons.hub, color: primaryColor),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Smart Sync Hub',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        const NavigationDrawerDestination(
          icon: Icon(Icons.schedule_outlined),
          selectedIcon: Icon(Icons.schedule),
          label: Text('Routines'),
        ),
        const NavigationDrawerDestination(
          icon: Icon(Icons.sensors_outlined),
          selectedIcon: Icon(Icons.sensors),
          label: Text('Monitoring'),
        ),
      ],
    );
  }
}
