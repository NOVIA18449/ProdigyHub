import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

class ApiService {
  // Chrome/Windows local development. Override with --dart-define for other devices.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  static Map<String, String> _headers(String? token) => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null && token.isNotEmpty)
          'Authorization': 'Bearer $token',
      };

  static dynamic _decode(http.Response response) {
    if (response.body.isEmpty) return null;

    try {
      return jsonDecode(response.body);
    } catch (_) {
      throw Exception(
        'Respons server tidak valid (HTTP ${response.statusCode}).',
      );
    }
  }

  static dynamic _check(http.Response response) {
    final data = _decode(response);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    if (response.statusCode == 401) {
      throw Exception('Sesi login berakhir. Silakan login kembali.');
    }

    if (response.statusCode == 422 && data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) {
          throw Exception(first.first.toString());
        }
      }
    }

    final message = data is Map
        ? (data['message'] ?? 'Permintaan gagal.')
        : 'Permintaan gagal. Status: ${response.statusCode}';

    throw Exception(message.toString());
  }

  static Future<dynamic> getData(
    String endpoint, {
    String? token,
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl/$endpoint'),
      headers: _headers(token),
    );
    return _check(response);
  }

  static Future<dynamic> postData(
    String endpoint, {
    String? token,
    required Map<String, dynamic> body,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/$endpoint'),
      headers: _headers(token),
      body: jsonEncode(body),
    );
    return _check(response);
  }

  // Register Student / Parent. Instructor accounts are managed by the academy.
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
    int? courseId,
    String? parentCode,
  }) async {
    final body = <String, dynamic>{
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'phone': phone.trim(),
      'password': password,
      'role': role,
      if (role == 'student') 'course_id': courseId,
      if (role == 'parent') 'parent_code': parentCode?.trim().toUpperCase(),
    };

    final data = await postData('auth/register', body: body);

    if (data is! Map || data['user'] is! Map) {
      throw Exception('Format respons registrasi tidak sesuai.');
    }

    return Map<String, dynamic>.from(data);
  }

  // Login untuk semua role: Instructor, Student, dan Parent.
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final data = await postData(
      'auth/login',
      body: {
        'email': email.trim().toLowerCase(),
        'password': password,
      },
    );

    if (data is! Map || data['user'] is! Map) {
      throw Exception('Format respons login tidak sesuai.');
    }

    final user = Map<String, dynamic>.from(data['user']);
    final role = user['role']?.toString();

    if (!['instructor', 'student', 'parent'].contains(role)) {
      throw Exception('Role akun tidak dikenali.');
    }

    return {
      'token': data['token']?.toString(),
      'user': user,
    };
  }

  static Future<List<Map<String, dynamic>>> getCourses() async {
    final data = await getData('courses');

    final list = data is List
        ? data
        : (data is Map && data['data'] is List ? data['data'] as List : null);

    if (list == null) {
      throw Exception('Format daftar kursus dari server tidak sesuai.');
    }

    return list
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static Future<List<dynamic>> getCourseSchedules({
    required String token,
  }) async {
    final data = await getData('course-schedules', token: token);
    if (data is List) return data;
    if (data is Map && data['data'] is List) return data['data'];
    throw Exception('Format data jadwal tidak sesuai.');
  }

  static Future<List<dynamic>> getInstructorStudents({
    required String token,
  }) async {
    final data = await getData('instructor/students', token: token);
    if (data is List) return data;
    if (data is Map && data['data'] is List) return data['data'];
    throw Exception('Format data siswa dari server tidak sesuai.');
  }

  static Future<dynamic> getDashboard({required String token}) {
    return getData('dashboard', token: token);
  }

  static Future<dynamic> getSchedules({required String token}) {
    return getData('schedules', token: token);
  }

  static Future<dynamic> getAttendance({required String token}) {
    return getData('attendance', token: token);
  }

  static Future<dynamic> saveAttendance({
    required String token,
    required Map<String, dynamic> body,
  }) {
    return postData('attendance', token: token, body: body);
  }

  static Future<dynamic> getEvaluations({required String token}) {
    return getData('evaluations', token: token);
  }

  static Future<List<dynamic>> getChatMessages({
    required String token,
    required String studentId,
  }) async {
    final data = await getData('chats/$studentId', token: token);
    if (data is List) return data;
    if (data is Map && data['data'] is List) return data['data'] as List;
    throw Exception('Format pesan konsultasi dari server tidak sesuai.');
  }

  static Future<dynamic> sendChatMessage({
    required String token,
    required String studentId,
    required String body,
  }) {
    return postData(
      'chats/$studentId/messages',
      token: token,
      body: {'body': body},
    );
  }

  static Future<dynamic> saveEvaluation({
    required String token,
    required Map<String, dynamic> body,
  }) {
    return postData('evaluations', token: token, body: body);
  }

  static Future<dynamic> getInvoices({required String token}) {
    return getData('invoices', token: token);
  }

  static Future<dynamic> simulateInvoicePayment({
    required String token,
    required int invoiceId,
  }) {
    return postData(
      'invoices/$invoiceId/simulate-payment',
      token: token,
      body: const {},
    );
  }

  static Future<dynamic> getParentChildren({required String token}) {
    return getData('parents/children', token: token);
  }

  static Future<dynamic> linkParentChild({
    required String token,
    required String code,
  }) {
    return postData(
      'parents/link',
      token: token,
      body: {'code': code.trim().toUpperCase()},
    );
  }

  // Upload materi pembelajaran (khusus Instructor), mendukung Flutter Web.
  static Future<dynamic> uploadMaterial({
    required String token,
    required String title,
    String? description,
    required String status,
    required Uint8List fileBytes,
    required String fileName,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/materials'),
    );

    request.headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    });

    request.fields['title'] = title.trim();
    request.fields['status'] = status;

    if (description != null && description.trim().isNotEmpty) {
      request.fields['description'] = description.trim();
    }

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    return _check(response);
  }

  // Memperbarui judul, deskripsi, atau status publikasi materi.
  static Future<dynamic> updateMaterial({
    required String token,
    required int materialId,
    required Map<String, dynamic> body,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/materials/$materialId'),
      headers: _headers(token),
      body: jsonEncode(body),
    );
    return _check(response);
  }

  // Menghapus materi milik Instructor yang sedang login.
  static Future<void> deleteMaterial({
    required String token,
    required int materialId,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/materials/$materialId'),
      headers: _headers(token),
    );
    _check(response);
  }

  static Future<void> logout({required String token}) async {
    await postData('auth/logout', token: token, body: {});
  }
}
