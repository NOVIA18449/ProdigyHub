import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();
  late final Animation<double> _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
  late final Animation<double> _scale = Tween<double>(begin: .82, end: 1).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.navy,
    body: Center(child: FadeTransition(opacity: _fade, child: ScaleTransition(scale: _scale, child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 92, height: 92, decoration: BoxDecoration(color: AppColors.gold, borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: .22), blurRadius: 35, spreadRadius: 4)]), child: const Icon(Icons.piano_rounded, size: 52, color: AppColors.navy)),
        const SizedBox(height: 26),
        const Text('PRODIGY HUB', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 2.2)),
        const SizedBox(height: 9),
        const Text('A place to grow through music.', style: TextStyle(color: Color(0xFFD5DCE7), fontSize: 14, letterSpacing: .4)),
        const SizedBox(height: 42),
        const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.gold)),
      ],
    )))),
  );
}
