
import 'package:flutter/material.dart';
import '../../core/app_state.dart';
import '../../core/theme/app_colors.dart';

class LoginScreen extends StatefulWidget {
  final AppState state;

  const LoginScreen({
    super.key,
    required this.state,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool obscurePassword = true;
  bool isLoading = false;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 720;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1080,
                  ),
                  child: compact
                      ? _form(context, width)
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _brandPanel(),
                            ),
                            const SizedBox(width: 28),
                            Expanded(
                              child: _form(context, width),
                            ),
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // BRAND PANEL
  Widget _brandPanel() {
    return Container(
      height: 570,
      padding: const EdgeInsets.all(42),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: AppColors.gold,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Center(
              child: Text(
                'P',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  color: AppColors.navy,
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'PRODIGY HUB',
            style: TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Where music learning\nfinds its rhythm.',
            style: TextStyle(
              color: AppColors.gold,
              fontSize: 25,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'One connected space for instructors, students, and families.',
            style: TextStyle(
              color: Color(0xFFD5DCE7),
              height: 1.6,
            ),
          ),

          const SizedBox(height: 40),

          const Icon(
            Icons.piano,
            size: 74,
            color: AppColors.gold,
          ),
        ],
      ),
    );
  }

  // LOGIN FORM
  Widget _form(BuildContext context, double width) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: 460,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'WELCOME BACK',
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(
                  color: AppColors.slate,
                  letterSpacing: 1.2,
                ),
          ),

          const SizedBox(height: 10),

          Text(
            'Sign in to your account',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Masuk ke ruang belajar Prodigy Hub menggunakan akun yang telah terdaftar.',
          ),

          const SizedBox(height: 24),

          const Text('EMAIL'),

          const SizedBox(height: 7),

          TextField(
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.mail_outline),
              hintText: 'nama@email.com',
            ),
          ),

          const SizedBox(height: 16),

          const Text('PASSWORD'),

          const SizedBox(height: 7),

          TextField(
            controller: passwordController,
            obscureText: obscurePassword,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () {
                  setState(() {
                    obscurePassword = !obscurePassword;
                  });
                },
              ),
            ),
          ),

          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: widget.state.showForgotPassword,
              child: const Text('Lupa password?'),
            ),
          ),

          const SizedBox(height: 8),

          const SizedBox(height: 6),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.infoBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Akun Instructor disediakan oleh akademi. Siswa dan orang tua dapat masuk menggunakan akun hasil pendaftaran.',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.navy,
              ),
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: isLoading ? null : _submitLogin,
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Masuk'),
            ),
          ),

          const SizedBox(height: 14),

          Center(
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Belum punya akun? '),
                TextButton(
                  onPressed: widget.state.showRegister,
                  child: const Text('Daftar sekarang'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 4),

          const Center(
            child: Text(
              'Satu akun untuk Instructor, siswa, dan orang tua.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: AppColors.slate,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // LOGIN MELALUI API
  Future<void> _submitLogin() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email dan password wajib diisi.'),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    final error = await widget.state.authenticate(
      email: email,
      password: password,
    );

    if (!mounted) return;

    setState(() {
      isLoading = false;
    });

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
        ),
      );
    }
  }
}
