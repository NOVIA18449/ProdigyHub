import 'package:flutter/material.dart';
import '../models/app_role.dart';
import 'api_service.dart';

enum AuthPage { login, register, forgotPassword }

class AppState extends ChangeNotifier {
  AppRole? currentRole;
  AuthPage authPage = AuthPage.login;
  ThemeMode themeMode = ThemeMode.light;

  String currentName = 'Demo User';
  String currentEmail = '';
  String? currentUserId;
  String? currentCourse;
  String? currentInstructorName;
  String? currentInstructorEmail;
  String? linkedStudentName;
  String? myLinkCode;

  // Token autentikasi dari Laravel
  String? authToken;

  final List<Map<String, String>> registeredUsers = [];
  final Map<String, Map<String, String>> studentLinkCodes = {};

  // Data Instructor untuk kebutuhan pemetaan kursus
  static const instructors = <Map<String, String>>[
    {
      'name': 'Ms. Clara',
      'email': 'clara@prodigyhub.app',
      'course': 'Piano',
      'password': 'Clara123!',
    },
    {
      'name': 'Mr. Daniel',
      'email': 'daniel@prodigyhub.app',
      'course': 'Guitar',
      'password': 'Daniel123!',
    },
    {
      'name': 'Ms. Michelle',
      'email': 'michelle@prodigyhub.app',
      'course': 'Vocal',
      'password': 'Michelle123!',
    },
    {
      'name': 'Mr. Adrian',
      'email': 'adrian@prodigyhub.app',
      'course': 'Violin',
      'password': 'Adrian123!',
    },
    {
      'name': 'Mr. Kevin',
      'email': 'kevin@prodigyhub.app',
      'course': 'Drum',
      'password': 'Kevin123!',
    },
  ];

  final Map<AppRole, List<Map<String, String>>> notifications = {
    AppRole.instructor: [],
    AppRole.student: [
      {
        'title': 'Pengingat kelas',
        'detail': 'Kelas Anda dimulai hari ini.',
        'time': '10 menit lalu',
        'read': 'false',
      },
      {
        'title': 'Materi baru tersedia',
        'detail': 'Materi kursus Anda siap dipelajari.',
        'time': 'Kemarin',
        'read': 'true',
      },
    ],
    AppRole.parent: [
      {
        'title': 'Tagihan kursus',
        'detail': 'Tagihan anak Anda menunggu pembayaran.',
        'time': '1 jam lalu',
        'read': 'false',
      },
      {
        'title': 'Evaluasi anak diperbarui',
        'detail': 'Hasil evaluasi terbaru sudah tersedia.',
        'time': 'Kemarin',
        'read': 'true',
      },
    ],
  };

  void showLogin() {
    authPage = AuthPage.login;
    notifyListeners();
  }

  void showRegister() {
    authPage = AuthPage.register;
    notifyListeners();
  }

  void showForgotPassword() {
    authPage = AuthPage.forgotPassword;
    notifyListeners();
  }

  static Map<String, String>? instructorForCourse(String? course) {
    for (final instructor in instructors) {
      if (instructor['course'] == course) {
        return instructor;
      }
    }
    return null;
  }

  // Registrasi Student dan Parent langsung disimpan melalui Laravel API.
  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required AppRole role,
    int? courseId,
    String? parentLinkCode,
  }) async {
    if (role == AppRole.instructor) {
      throw Exception('Akun Instructor dibuat oleh pihak akademi.');
    }

    if (role == AppRole.student && courseId == null) {
      throw Exception('Pilih kursus terlebih dahulu.');
    }

    if (role == AppRole.parent &&
        (parentLinkCode == null || parentLinkCode.trim().isEmpty)) {
      throw Exception('Kode penghubung anak wajib diisi.');
    }

    final result = await ApiService.register(
      name: name,
      email: email,
      phone: phone,
      password: password,
      role: role.name,
      courseId: courseId,
      parentCode: parentLinkCode,
    );

    myLinkCode = result['parent_link_code']?.toString();
    return result;
  }

  // Login untuk semua role melalui Laravel Sanctum.
  Future<String?> authenticate({
    required String email,
    required String password,
  }) async {
    try {
      final result = await ApiService.login(
        email: email,
        password: password,
      );

      final user = Map<String, dynamic>.from(result['user'] as Map);
      final roleName = user['role']?.toString();
      final role = AppRole.values.firstWhere(
        (item) => item.name == roleName,
      );

      final course = user['course'] is Map
          ? Map<String, dynamic>.from(user['course'] as Map)
          : null;

      Map<String, dynamic>? linkedChild;
      final children = user['children'];

      if (role == AppRole.parent && children is List && children.isNotEmpty) {
        if (children.first is Map) {
          linkedChild = Map<String, dynamic>.from(children.first as Map);
        }
      }

      final effectiveCourse = role == AppRole.parent && linkedChild != null
          ? (linkedChild['course'] is Map
              ? Map<String, dynamic>.from(linkedChild['course'] as Map)
              : null)
          : course;

      final instructorData = role == AppRole.student
          ? user['instructor']
          : linkedChild?['instructor'];

      currentRole = role;
      currentUserId = user['id']?.toString();
      currentName = user['name']?.toString() ?? 'Pengguna';
      currentEmail = user['email']?.toString() ?? email;
      currentCourse = effectiveCourse?['name']?.toString();
      currentInstructorName = instructorData is Map
          ? instructorData['name']?.toString()
          : null;
      currentInstructorEmail = instructorData is Map
          ? instructorData['email']?.toString()
          : null;
      linkedStudentName = linkedChild?['name']?.toString();
      authToken = result['token']?.toString();
      myLinkCode = user['parent_link_code']?.toString();

      authPage = AuthPage.login;
      notifyListeners();

      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  int unreadCount(AppRole role) {
    return notifications[role]!
        .where((n) => n['read'] == 'false')
        .length;
  }

  void markNotificationRead(AppRole role, int index) {
    notifications[role]![index]['read'] = 'true';
    notifyListeners();
  }

  void markAllNotificationsRead(AppRole role) {
    for (final notification in notifications[role]!) {
      notification['read'] = 'true';
    }
    notifyListeners();
  }

  void logout() {
    currentRole = null;
    currentName = 'Demo User';
    currentUserId = null;
    currentEmail = '';
    currentCourse = null;
    currentInstructorName = null;
    currentInstructorEmail = null;
    authToken = null;
    myLinkCode = null;
    linkedStudentName = null;
    authPage = AuthPage.login;

    notifyListeners();
  }

  void toggleTheme() {
    themeMode =
        themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}
