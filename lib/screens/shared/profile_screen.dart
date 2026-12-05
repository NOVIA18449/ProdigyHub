import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../models/app_role.dart';
import '../../widgets/app_card.dart';

class ProfileScreen extends StatelessWidget {
  final AppState state;
  final AppRole role;
  const ProfileScreen({super.key, required this.state, required this.role});

  @override
  Widget build(BuildContext context) {
    final isInstructor = role == AppRole.instructor;
    final name = isInstructor ? 'Difa Munaf' : role == AppRole.student
        ? 'Alex Ananda' : 'Mrs. Ananda';
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Profil', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800)),
            const SizedBox(height: 18),
            AppCard(child: Row(children: [
              const CircleAvatar(radius: 34, backgroundColor: AppColors.infoBg,
                child: Icon(Icons.person, size: 34, color: AppColors.navy)),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(state.currentName.isNotEmpty ? state.currentName : name, style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800)),
                  Text(role.label),
                  Text(state.currentEmail),
                ])),
              const Icon(Icons.verified_user_outlined, color: AppColors.success),
            ])),
            const SizedBox(height: 14),
            AppCard(child: Column(children: [
              ListTile(
                leading: const Icon(Icons.dark_mode_outlined),
                title: const Text('Tampilan'),
                subtitle: Text(state.themeMode == ThemeMode.light
                    ? 'Mode terang' : 'Mode gelap'),
                trailing: Switch(
                  value: state.themeMode == ThemeMode.dark,
                  onChanged: (_) => state.toggleTheme(),
                ),
              ),
              const Divider(height: 1),
              if (role == AppRole.student && state.myLinkCode != null) ListTile(
                leading: const Icon(Icons.link),
                title: const Text('Kode penghubung Parent'),
                subtitle: SelectableText(state.myLinkCode!),
                trailing: IconButton(icon: const Icon(Icons.copy), onPressed: () { Clipboard.setData(ClipboardData(text: state.myLinkCode!)); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kode penghubung berhasil disalin.'))); }),
              ),
              if (role == AppRole.instructor && state.currentCourse != null) ListTile(
                leading: const Icon(Icons.music_note),
                title: const Text('Kursus yang diajar'),
                subtitle: Text(state.currentCourse!),
              ),
              if (role == AppRole.student && state.currentCourse != null) ListTile(
                leading: const Icon(Icons.music_note),
                title: const Text('Kursus terdaftar'),
                subtitle: Text(state.currentCourse!),
              ),
              if (role == AppRole.student && state.currentInstructorName != null) ListTile(
                leading: const Icon(Icons.school_outlined),
                title: const Text('Instructor'),
                subtitle: Text(state.currentInstructorName!),
              ),
              if (role == AppRole.parent && state.linkedStudentName != null) ListTile(
                leading: const Icon(Icons.child_care),
                title: const Text('Anak terhubung'),
                subtitle: Text(state.linkedStudentName!),
              ),
              if (role == AppRole.parent && state.currentCourse != null) ListTile(
                leading: const Icon(Icons.music_note),
                title: const Text('Kursus anak'),
                subtitle: Text(state.currentCourse!),
              ),
              const ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Tentang Prodigy Hub'),
                subtitle: Text('Frontend demo · Version 1.0.0'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.logout, color: AppColors.error),
                title: const Text('Logout'),
                textColor: AppColors.error,
                onTap: () => _confirmLogout(context),
              ),
            ])),
          ]),
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Prodigy Hub?'),
        content: const Text('Kamu akan kembali ke halaman login demo.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              state.logout();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
