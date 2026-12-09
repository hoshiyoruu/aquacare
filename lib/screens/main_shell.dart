import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../widgets/water_background.dart';
import 'farm_list_screen.dart';
import 'home_screen.dart';

/// Holds the bottom menu bar and switches between the 4 main tabs.
/// Use this instead of HomeScreen wherever you navigate after login:
///   MainShell(user: user)
class MainShell extends StatefulWidget {
  final User user;

  const MainShell({super.key, required this.user});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  late final List<Widget> _tabs = [
    HomeScreen(user: widget.user),
    // TODO: replace these placeholders with your real screens
    const _FarmTab(),
    const _PlaceholderScreen(title: 'AI Insight'),
    _SettingsPlaceholder(user: widget.user),
  ];

  static const List<_NavItem> _items = [
    _NavItem(label: 'Home', icon: Icons.home_outlined),
    _NavItem(label: 'Farm', icon: Icons.set_meal_outlined),
    _NavItem(label: 'AI Insight'), // no icon = custom AI sparkle
    _NavItem(label: 'Settings', icon: Icons.manage_accounts_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack keeps each tab's state (e.g. Home scroll position)
      body: IndexedStack(index: _currentIndex, children: _tabs),
      bottomNavigationBar: _BottomNavBar(
        items: _items,
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData? icon;

  const _NavItem({required this.label, this.icon});
}

class _BottomNavBar extends StatelessWidget {
  final List<_NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _BottomNavBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  // Colors matched to the water background / logo
  static const Color _selected = Color(0xFF1F4FD8);
  static const Color _unselected = Color(0xFF0F2A7A);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
        boxShadow: [
          BoxShadow(
            color: _unselected.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      // Material lets the tap ripple show on top of the white bar
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              children: [
                for (int i = 0; i < items.length; i++)
                  Expanded(child: _buildItem(i)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(int index) {
    final item = items[index];
    final isSelected = index == currentIndex;
    final color = isSelected ? _selected : _unselected;

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.label,
      child: InkWell(
        onTap: () => onTap(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              item.icon != null
                  ? Icon(item.icon, size: 28, color: color)
                  : _AiSparkleIcon(color: color),
              const SizedBox(height: 2),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              // Underline: grows in for the active tab
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 3,
                width: isSelected ? 28 : 0,
                decoration: BoxDecoration(
                  color: _selected,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "AI" with a sparkle at the top right, same height as the other icons.
class _AiSparkleIcon extends StatelessWidget {
  final Color color;

  const _AiSparkleIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 28,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            bottom: 0,
            child: Text(
              'AI',
              // Keeps the icon the same size if phone text size is enlarged
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 20,
                height: 1.1,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Icon(Icons.auto_awesome, size: 13, color: color),
          ),
        ],
      ),
    );
  }
}

/// Temporary screen shown for tabs that are not built yet.
class _PlaceholderScreen extends StatelessWidget {
  final String title;

  const _PlaceholderScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    return WaterBackground(
      child: SafeArea(
        child: Center(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F2A7A),
            ),
          ),
        ),
      ),
    );
  }
}

/// Temporary Settings screen: shows the signed-in user and a Logout button
/// (moved here from the old profile menu on the Home screen).
class _SettingsPlaceholder extends StatelessWidget {
  final User user;

  const _SettingsPlaceholder({required this.user});

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF0F2A7A);

    return WaterBackground(
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Settings',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: navy,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  user.displayName ?? user.email ?? '',
                  style: const TextStyle(fontSize: 16, color: navy),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => AuthService().signOut(),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The Farm tab has its own Navigator, so opening a farm's details keeps the
/// bottom menu bar visible and the back button returns to the farm list.
class _FarmTab extends StatelessWidget {
  const _FarmTab();

  @override
  Widget build(BuildContext context) {
    return Navigator(
      onGenerateRoute: (settings) => MaterialPageRoute(
        settings: settings,
        builder: (_) => const FarmListScreen(),
      ),
    );
  }
}