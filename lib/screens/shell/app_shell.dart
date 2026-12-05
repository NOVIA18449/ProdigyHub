
import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../models/app_role.dart';
import '../shared/content_screen.dart';
import '../shared/profile_screen.dart';

class AppShell extends StatefulWidget {
  final AppState state;

  const AppShell({super.key, required this.state});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selectedIndex = 0;
  String searchQuery = '';

  List<_NavItem> get items {
    switch (widget.state.currentRole!) {
      case AppRole.instructor:
        return const [
          _NavItem('Dashboard', Icons.space_dashboard_outlined),
          _NavItem('Siswa', Icons.people_outline),
          _NavItem('Kursus', Icons.piano),
          _NavItem('Jadwal', Icons.calendar_month_outlined),
          _NavItem('Kehadiran', Icons.fact_check_outlined),
          _NavItem('Materi', Icons.menu_book_outlined),
          _NavItem('Evaluasi', Icons.assessment_outlined),
          _NavItem('Pembayaran', Icons.account_balance_wallet_outlined),
          _NavItem('Ruang Konsultasi', Icons.forum_outlined),
          _NavItem('Profil', Icons.person_outline),
        ];

      case AppRole.student:
        return const [
          _NavItem('Dashboard', Icons.home_outlined),
          _NavItem('Jadwal', Icons.calendar_month_outlined),
          _NavItem('Kehadiran', Icons.fact_check_outlined),
          _NavItem('Materi', Icons.menu_book_outlined),
          _NavItem('Evaluasi', Icons.assessment_outlined),
          _NavItem('Perkembangan', Icons.trending_up),
          _NavItem('Ruang Konsultasi', Icons.forum_outlined),
          _NavItem('Profil', Icons.person_outline),
        ];

      case AppRole.parent:
        return const [
          _NavItem('Dashboard', Icons.home_outlined),
          _NavItem('Profil Anak', Icons.child_care),
          _NavItem('Jadwal', Icons.calendar_month_outlined),
          _NavItem('Kehadiran', Icons.fact_check_outlined),
          _NavItem('Perkembangan', Icons.trending_up),
          _NavItem('Evaluasi', Icons.assessment_outlined),
          _NavItem('Pembayaran', Icons.account_balance_wallet_outlined),
          _NavItem('Profil', Icons.person_outline),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.state.currentRole!;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 1000;
    final tablet = width >= 650 && width < 1000;
    final safeIndex = selectedIndex.clamp(0, items.length - 1);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (!desktop)
              const Icon(Icons.graphic_eq, color: AppColors.gold),
            if (!desktop) const SizedBox(width: 8),
            const Text(
              'Prodigy Hub',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        actions: [
          _notificationButton(context, role),
          IconButton(
            tooltip: 'Ganti tema',
            onPressed: widget.state.toggleTheme,
            icon: Icon(
              widget.state.themeMode == ThemeMode.light
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
            ),
          ),
          if (desktop)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Center(
                child: Text(
                  '${role.label} · ${widget.state.currentName}',
                ),
              ),
            ),
        ],
      ),
      body: Row(
        children: [
          if (desktop || tablet)
            NavigationRail(
              extended: desktop,
              selectedIndex: safeIndex,
              onDestinationSelected: (i) {
                setState(() => selectedIndex = i);
              },
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: CircleAvatar(
                  backgroundColor: AppColors.gold,
                  foregroundColor: AppColors.navy,
                  child: Text(
                    role.label.substring(0, 1),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              destinations: items.map((item) {
                return NavigationRailDestination(
                  icon: Icon(item.icon),
                  selectedIcon: Icon(
                    item.icon,
                    color: AppColors.navy,
                  ),
                  label: Text(item.label),
                );
              }).toList(),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: safeIndex == items.length - 1
                  ? ProfileScreen(
                      key: ValueKey(items[safeIndex].label),
                      state: widget.state,
                      role: role,
                    )
                  : ContentScreen(
                      key: ValueKey('${role.name}-$safeIndex'),
                      role: role,
                      page: items[safeIndex].label,
                      searchQuery: searchQuery,
                      onSearchChanged: (value) {
                        setState(() => searchQuery = value);
                      },
                      linkedStudentName:
                          widget.state.linkedStudentName,
                      currentName: widget.state.currentName,
                      currentEmail: widget.state.currentEmail,
                      currentUserId: widget.state.currentUserId,
                      currentCourse: widget.state.currentCourse,
                      currentInstructorName:
                          widget.state.currentInstructorName,
                      authToken: widget.state.authToken,
                    ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: (!desktop && !tablet)
          ? NavigationBar(
              selectedIndex: safeIndex.clamp(0, 4),
              onDestinationSelected: (i) {
                setState(() => selectedIndex = i);
              },
              destinations: items.take(5).map((item) {
                return NavigationDestination(
                  icon: Icon(item.icon),
                  label: item.label,
                );
              }).toList(),
            )
          : null,
      drawer: (!desktop && !tablet)
          ? Drawer(
              child: SafeArea(
                child: ListView(
                  children: [
                    ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.graphic_eq),
                      ),
                      title: const Text('Prodigy Hub'),
                      subtitle: Text(role.label),
                    ),
                    const Divider(),
                    ...items.asMap().entries.map((entry) {
                      return ListTile(
                        selected: selectedIndex == entry.key,
                        leading: Icon(entry.value.icon),
                        title: Text(entry.value.label),
                        onTap: () {
                          setState(() {
                            selectedIndex = entry.key;
                          });
                          Navigator.pop(context);
                        },
                      );
                    }),
                    ListTile(
                      leading: const Icon(Icons.logout),
                      title: const Text('Logout'),
                      onTap: widget.state.logout,
                    ),
                  ],
                ),
              ),
            )
          : null,
      floatingActionButton: (!desktop && !tablet)
          ? Builder(
              builder: (context) => FloatingActionButton.small(
                tooltip: 'Menu lengkap',
                onPressed: () => Scaffold.of(context).openDrawer(),
                child: const Icon(Icons.menu),
              ),
            )
          : null,
    );
  }

  Widget _notificationButton(BuildContext context, AppRole role) {
    final count = widget.state.unreadCount(role);

    return PopupMenuButton<int>(
      tooltip: 'Notifikasi',
      onSelected: (index) {
        if (index == -1) {
          widget.state.markAllNotificationsRead(role);
        } else {
          widget.state.markNotificationRead(role, index);
        }
      },
      itemBuilder: (context) {
        final notices = widget.state.notifications[role]!;

        return [
          PopupMenuItem<int>(
            enabled: false,
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Notifikasi',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  '$count belum dibaca',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          ...notices.asMap().entries.map(
            (entry) => PopupMenuItem<int>(
              value: entry.key,
              child: SizedBox(
                width: 300,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      entry.value['read'] == 'false'
                          ? Icons.circle
                          : Icons.circle_outlined,
                      size: 9,
                      color: entry.value['read'] == 'false'
                          ? AppColors.gold
                          : AppColors.slate,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.value['title']!,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            entry.value['detail']!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            entry.value['time']!,
                            style:
                                Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const PopupMenuDivider(),
          const PopupMenuItem<int>(
            value: -1,
            child: Text('Tandai semua sudah dibaca'),
          ),
        ];
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.notifications_none),
            if (count > 0)
              Positioned(
                right: -5,
                top: -5,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final String label;
  final IconData icon;

  const _NavItem(this.label, this.icon);
}
