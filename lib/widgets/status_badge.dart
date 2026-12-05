import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  const StatusBadge(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final lower = label.toLowerCase();
    final Color foreground;
    final Color background;
    if (lower.contains('lunas') || lower.contains('selesai') ||
        lower.contains('aktif') || lower.contains('dikonfirmasi')) {
      foreground = AppColors.success;
      background = AppColors.successBg;
    } else if (lower.contains('terlambat') || lower.contains('menunggu')) {
      foreground = AppColors.warning;
      background = AppColors.warningBg;
    } else {
      foreground = AppColors.info;
      background = AppColors.infoBg;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(label, style: TextStyle(
        color: foreground, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}
