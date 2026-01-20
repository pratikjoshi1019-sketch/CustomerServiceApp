
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../screens/landing_screen.dart';
import '../screens/add_customer_screen.dart';
import '../screens/search_screen.dart';
import '../screens/service_schedule_screen.dart';
import '../screens/backup_screen.dart';
import '../screens/history_screen.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).primaryColorDark,
            ],
          ),
        ),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                color: Colors.transparent,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                   const Icon(
                    FontAwesomeIcons.circleUser,
                    size: 48,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Customer Manager',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Text(
                    'Manage your sales & services',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white70,
                        ),
                  ),
                ],
              ),
            ),
            _buildDrawerItem(
              context,
              icon: FontAwesomeIcons.house,
              title: 'Home',
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LandingScreen()),
              ),
            ),
            _buildDrawerItem(
              context,
              icon: FontAwesomeIcons.userPlus,
              title: 'Add Customer',
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
              ),
            ),
            _buildDrawerItem(
              context,
              icon: FontAwesomeIcons.magnifyingGlass,
              title: 'Search Data',
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              ),
            ),
            _buildDrawerItem(
              context,
              icon: FontAwesomeIcons.calendarCheck,
              title: 'Service Schedule',
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const ServiceScheduleScreen()),
              ),
            ),
            _buildDrawerItem(
              context,
              icon: FontAwesomeIcons.clockRotateLeft,
              title: 'History',
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              ),
            ),
             const Divider(color: Colors.white24),
            _buildDrawerItem(
              context,
              icon: FontAwesomeIcons.database,
              title: 'Backup & Restore',
              onTap: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const BackupScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem(BuildContext context, {required IconData icon, required String title, required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70, size: 20),
      title: Text(
        title,
        style: const TextStyle(color: Colors.white, fontSize: 16),
      ),
      onTap: onTap,
      hoverColor: Colors.white10,
    );
  }
}
