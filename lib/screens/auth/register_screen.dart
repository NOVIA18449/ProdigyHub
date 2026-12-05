import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/api_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/app_role.dart';

class RegisterScreen extends StatefulWidget {
  final AppState state;

  const RegisterScreen({super.key, required this.state});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  AppRole _role = AppRole.student;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = false;
  bool _isSubmitting = false;
  bool _isLoadingCourses = true;
  String? _courseLoadError;
  List<Map<String, dynamic>> _courses = [];
  int? _selectedCourseId;
  String _course = 'Piano';
  final _parentCodeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    try {
      final courses = await ApiService.getCourses();
      if (!mounted) return;

      setState(() {
        _courses = courses;
        if (_courses.isNotEmpty) {
          final preferred = _courses.where(
            (item) => item['name']?.toString() == _course,
          );
          final selected = preferred.isNotEmpty ? preferred.first : _courses.first;
          _selectedCourseId = int.tryParse(selected['id'].toString());
          _course = selected['name']?.toString() ?? _course;
        }
        _isLoadingCourses = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _courseLoadError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingCourses = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _parentCodeController.dispose();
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
                  ? _registerForm(context)
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: _brandPanel()),
                        const SizedBox(width: 28),
                        Expanded(child: _registerForm(context)),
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
              'Start your musical journey.',
              style: TextStyle(
                color: AppColors.gold,
                fontSize: 25,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 14),
            Text(
              'Create an account and stay connected with your music learning experience.',
              style: TextStyle(color: Color(0xFFD5DCE7), height: 1.6),
            ),
            SizedBox(height: 40),
            Icon(Icons.piano, size: 74, color: AppColors.gold),
          ],
        ),
      );

  Widget _registerForm(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CREATE ACCOUNT',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.slate,
                      letterSpacing: 1.2,
                    ),
              ),
              const SizedBox(height: 10),
              Text(
                'Buat akun Prodigy Hub',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              const Text('Daftar sebagai siswa atau orang tua.'),
              const SizedBox(height: 22),
              const Text('NAMA LENGKAP'),
              const SizedBox(height: 7),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.person_outline),
                  hintText: 'Masukkan nama lengkap',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nama wajib diisi'
                    : null,
              ),
              const SizedBox(height: 14),
              const Text('EMAIL'),
              const SizedBox(height: 7),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.mail_outline),
                  hintText: 'nama@email.com',
                ),
                validator: (value) {
                  final email = value?.trim() ?? '';
                  if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
                    return 'Masukkan email yang valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              const Text('NOMOR TELEPON'),
              const SizedBox(height: 7),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.phone_outlined),
                  hintText: '08xxxxxxxxxx',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Nomor telepon wajib diisi'
                    : null,
              ),
              const SizedBox(height: 14),
              const Text('DAFTAR SEBAGAI'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _roleOption(AppRole.student, Icons.school_outlined)),
                  const SizedBox(width: 10),
                  Expanded(child: _roleOption(AppRole.parent, Icons.family_restroom)),
                ],
              ),
              if (_role == AppRole.student) ...[
                const SizedBox(height: 14),
                const Text('PILIH KURSUS'),
                const SizedBox(height: 7),
                if (_isLoadingCourses)
                  const LinearProgressIndicator()
                else if (_courses.isEmpty)
                  Text(
                    _courseLoadError ?? 'Daftar kursus belum tersedia. Periksa koneksi server.',
                    style: const TextStyle(color: AppColors.error, fontSize: 12),
                  )
                else
                  DropdownButtonFormField<int>(
                    initialValue: _selectedCourseId,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.music_note),
                      hintText: 'Pilih instrumen',
                    ),
                    items: _courses.map((item) {
                      final id = int.tryParse(item['id'].toString());
                      return DropdownMenuItem<int>(
                        value: id,
                        child: Text(item['name']?.toString() ?? 'Kursus'),
                      );
                    }).where((item) => item.value != null).toList(),
                    onChanged: (id) {
                      final selected = _courses.firstWhere(
                        (item) => int.tryParse(item['id'].toString()) == id,
                      );
                      setState(() {
                        _selectedCourseId = id;
                        _course = selected['name']?.toString() ?? 'Piano';
                      });
                    },
                    validator: (value) =>
                        value == null ? 'Pilih kursus terlebih dahulu' : null,
                  ),
                const SizedBox(height: 7),
                Builder(builder: (context) {
                  final instructor = AppState.instructorForCourse(_course);
                  return Text(
                    instructor == null
                        ? 'Instructor akan mengikuti kursus yang dipilih.'
                        : 'Instructor kursus ini: ${instructor['name']}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.slate),
                  );
                }),
              ],
              if (_role == AppRole.parent) ...[
                const SizedBox(height: 14),
                const Text('KODE PENGHUBUNG ANAK'),
                const SizedBox(height: 7),
                TextFormField(
                  controller: _parentCodeController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.link), hintText: 'Contoh: PH-ADITYA-26'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Kode dari akun siswa wajib diisi' : null,
                ),
              ],
              const SizedBox(height: 14),
              const Text('PASSWORD'),
              const SizedBox(height: 7),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  ),
                ),
                validator: (value) => (value?.length ?? 0) < 8
                    ? 'Password minimal 8 karakter'
                    : null,
              ),
              const SizedBox(height: 14),
              const Text('KONFIRMASI PASSWORD'),
              const SizedBox(height: 7),
              TextFormField(
                controller: _confirmController,
                obscureText: _obscureConfirm,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_reset_outlined),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                    icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  ),
                ),
                validator: (value) => value != _passwordController.text
                    ? 'Konfirmasi password tidak sama'
                    : null,
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _acceptedTerms,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text(
                  'Saya menyetujui syarat dan ketentuan Prodigy Hub.',
                  style: TextStyle(fontSize: 12),
                ),
                onChanged: (value) => setState(() => _acceptedTerms = value ?? false),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Buat akun'),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Sudah punya akun? '),
                    TextButton(
                      onPressed: widget.state.showLogin,
                      child: const Text('Login'),
                    ),
                  ],
                ),
              ),
              const Center(
                child: Text(
                  'Data pendaftaran tersimpan pada akun Prodigy Hub.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: AppColors.slate),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _roleOption(AppRole role, IconData icon) {
    final selected = _role == role;
    return InkWell(
      onTap: () => setState(() => _role = role),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? AppColors.gold.withValues(alpha: .18) : null,
          border: Border.all(
            color: selected ? AppColors.gold : Theme.of(context).dividerColor,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.navy, size: 20),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                role.label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 4),
              const Icon(Icons.check_circle, color: AppColors.navy, size: 17),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Setujui syarat dan ketentuan terlebih dahulu.'),
        ),
      );
      return;
    }

    if (_role == AppRole.student && _selectedCourseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kursus terlebih dahulu.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final result = await widget.state.register(
        name: _nameController.text,
        email: _emailController.text,
        phone: _phoneController.text,
        password: _passwordController.text,
        role: _role,
        courseId: _role == AppRole.student ? _selectedCourseId : null,
        parentLinkCode: _role == AppRole.parent
            ? _parentCodeController.text
            : null,
      );

      if (!mounted) return;

      final linkCode = result['parent_link_code']?.toString();

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Pendaftaran berhasil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Akun berhasil dibuat dan sudah tersimpan di database Prodigy Hub.',
              ),
              if (linkCode != null && linkCode.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Kode penghubung orang tua:',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  linkCode,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Simpan dan bagikan kode ini kepada orang tua agar dapat menghubungkan akun.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Lanjut ke Login'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      widget.state.showLogin();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
