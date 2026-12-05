import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_colors.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final AppState state;

  const ForgotPasswordScreen({super.key, required this.state});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 720;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: compact
                  ? _form(context)
                  : Row(
                      children: [
                        Expanded(child: _brandPanel()),
                        const SizedBox(width: 28),
                        Expanded(child: _form(context)),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _brandPanel() => Container(
        height: 570,
        padding: const EdgeInsets.all(42),
        decoration: BoxDecoration(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(24),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.gold,
              child: Text(
                'P',
                style: TextStyle(
                  color: AppColors.navy,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            SizedBox(height: 24),
            Text(
              'PRODIGY HUB',
              style: TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Your music journey, connected.',
              style: TextStyle(
                color: AppColors.gold,
                fontSize: 25,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 14),
            Text(
              'Recover access to your Prodigy Hub account.',
              style: TextStyle(color: Color(0xFFD5DCE7), height: 1.6),
            ),
            SizedBox(height: 40),
            Icon(Icons.piano, size: 74, color: AppColors.gold),
          ],
        ),
      );

  Widget _form(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ACCOUNT RECOVERY',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.slate,
                    letterSpacing: 1.2,
                  ),
            ),
            const SizedBox(height: 10),
            Text(
              'Lupa password?',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Masukkan email akun. Pada versi demo, instruksi reset hanya disimulasikan.',
            ),
            const SizedBox(height: 24),
            const Text('EMAIL'),
            const SizedBox(height: 7),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.mail_outline),
                hintText: 'nama@email.com',
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _sendReset,
                child: const Text('Kirim instruksi reset'),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed: widget.state.showLogin,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Kembali ke login'),
              ),
            ),
          ],
        ),
      );

  void _sendReset() {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan alamat email yang valid.')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Simulasi: instruksi reset untuk $email telah disiapkan.')),
    );
  }
}
