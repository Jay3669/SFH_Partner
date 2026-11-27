import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/auth_provider.dart';
import '../dashboard/dashboard_screen.dart';
import '../common/module_screen.dart';
import '../profile/profile_screen.dart';

class RoleShell extends StatefulWidget {
  const RoleShell({super.key});

  @override
  State<RoleShell> createState() => _RoleShellState();
}

class _RoleShellState extends State<RoleShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final session = auth.session;
    if (session == null) return const SizedBox.shrink();
    final role = session.role;
    if (role != 'manager' && role != 'employee' && role != 'cashier') {
      return const Scaffold(
        body: Center(child: Text('Unsupported role for this application')),
      );
    }

    final isManager = role == 'manager';
    final destinations = <Widget>[
      const DashboardScreen(),
      if (session.hasPermission('production:pos:read') ||
          session.hasPermission('production:pos:checkout'))
        const ModuleScreen(title: 'Billing', module: Module.billing),
      if (session.hasPermission('customers:read'))
        const ModuleScreen(title: 'Customers', module: Module.customers),
      if (isManager && session.hasPermission('menu:read'))
        const ModuleScreen(title: 'Menu', module: Module.menu),
      if (isManager && session.hasPermission('inventory:read'))
        const ModuleScreen(title: 'Inventory', module: Module.inventory),
      if (session.hasPermission('production:read') ||
          session.hasPermission('production:preview') ||
          session.hasPermission('production:create'))
        const ModuleScreen(title: 'Production', module: Module.production),
      if (isManager && session.hasPermission('production:reports:read'))
        const ModuleScreen(title: 'Reports', module: Module.reports),
      if (session.hasPermission('notifications:read'))
        const ModuleScreen(
          title: 'Notifications',
          module: Module.notifications,
        ),
      const ProfileScreen(),
    ];

    final labels = <String>[
      'Home',
      if (session.hasPermission('production:pos:read') ||
          session.hasPermission('production:pos:checkout'))
        'Billing',
      if (session.hasPermission('customers:read')) 'Customers',
      if (isManager && session.hasPermission('menu:read')) 'Menu',
      if (isManager && session.hasPermission('inventory:read')) 'Inventory',
      if (session.hasPermission('production:read') ||
          session.hasPermission('production:preview') ||
          session.hasPermission('production:create'))
        'Production',
      if (isManager && session.hasPermission('production:reports:read'))
        'Reports',
      if (session.hasPermission('notifications:read')) 'Notifications',
      'Profile',
    ];
    if (_index >= destinations.length) _index = 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(labels[_index]),
        actions: [
          IconButton(
            tooltip: 'Refresh profile',
            onPressed: () async {
              try {
                await auth.refreshCurrentUser();
              } catch (_) {}
            },
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      body: destinations[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          if (session.hasPermission('production:pos:read') ||
              session.hasPermission('production:pos:checkout'))
            const NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              label: 'Billing',
            ),
          if (session.hasPermission('customers:read'))
            const NavigationDestination(
              icon: Icon(Icons.people_outline),
              label: 'Customers',
            ),
          if (isManager && session.hasPermission('menu:read'))
            const NavigationDestination(
              icon: Icon(Icons.restaurant_menu),
              label: 'Menu',
            ),
          if (isManager && session.hasPermission('inventory:read'))
            const NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              label: 'Inventory',
            ),
          if (session.hasPermission('production:read') ||
              session.hasPermission('production:preview') ||
              session.hasPermission('production:create'))
            const NavigationDestination(
              icon: Icon(Icons.soup_kitchen_outlined),
              label: 'Production',
            ),
          if (isManager && session.hasPermission('production:reports:read'))
            const NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              label: 'Reports',
            ),
          if (session.hasPermission('notifications:read'))
            const NavigationDestination(
              icon: Icon(Icons.notifications_outlined),
              label: 'Alerts',
            ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
