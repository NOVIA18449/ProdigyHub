import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../core/api_service.dart';
import '../../data/mock_data.dart';
import '../../models/app_role.dart';
import '../../models/student.dart';
import '../../widgets/app_card.dart';
import '../../widgets/search_field.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/stat_card.dart';

part '../instructor/instructor_content.part.dart';
part '../student/student_content.part.dart';
part '../parent/parent_content.part.dart';

part 'widgets/consultation_workspace.part.dart';
part 'widgets/evaluation_panel.part.dart';
part 'widgets/attendance_panel.part.dart';
part 'widgets/materials_library.part.dart';
part 'widgets/invoices_workspace.part.dart';



class ContentScreen extends StatelessWidget {
  final AppRole role;
  final String page;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final String? linkedStudentName;
  final String currentName;
  final String currentEmail;
  final String? currentUserId;
  final String? currentCourse;
  final String? currentInstructorName;
  final String? authToken;

  const ContentScreen({
    super.key,
    required this.role,
    required this.page,
    required this.searchQuery,
    required this.onSearchChanged,
    this.linkedStudentName,
    required this.currentName,
    required this.currentEmail,
    this.currentUserId,
    this.currentCourse,
    this.currentInstructorName,
    this.authToken,
  });

  String get _courseName => currentCourse ?? 'Piano';
  String get _instructorName => role == AppRole.instructor
      ? currentName
      : (currentInstructorName ?? (MockData.instructors.firstWhere(
          (i) => i['course'] == _courseName,
          orElse: () => MockData.instructors.first)['name']!));

  List<Student> get _visibleStudents {
    if (role == AppRole.instructor) {
      return [];
    }
    if (role == AppRole.student) {
      final ownRecord = MockData.students.where((student) => student.name == currentName).toList();
      return ownRecord.isNotEmpty ? ownRecord : [
        Student(id: 'LOCAL-STUDENT', name: currentName,
          course: '$_courseName Beginner', instructor: _instructorName,
          status: 'Aktif', progress: 75),
      ];
    }
    final childName = linkedStudentName ?? 'Nadia Putri';
    final childRecord = MockData.students.where((student) => student.name == childName).toList();
    return childRecord.isNotEmpty ? childRecord : [
      Student(id: 'LINKED-STUDENT', name: childName,
        course: '$_courseName Beginner', instructor: _instructorName,
        status: 'Aktif', progress: 75),
    ];
  }

  List get _visibleLessons {
    if (role == AppRole.instructor) {
      return [];
    }
    if (role == AppRole.student) {
      return MockData.lessons.where((lesson) =>
        lesson.instructor == _instructorName && lesson.title.startsWith(_courseName)).toList();
    }
    final childName = linkedStudentName ?? 'Nadia Putri';
    final childLessons = MockData.lessons.where((lesson) => lesson.student == childName).toList();
    return childLessons.isNotEmpty ? childLessons : MockData.lessons.where((lesson) =>
      lesson.instructor == _instructorName && lesson.title.startsWith(_courseName)).toList();
  }


  @override
  Widget build(BuildContext context) {
    final isInstructor = role == AppRole.instructor;
    final isParent = role == AppRole.parent;
    final title = page == 'Dashboard' ? _greeting() : page;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(_subtitle(), style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 22),
              if (page == 'Dashboard') ..._dashboard(context, isInstructor, isParent),
              if (page == 'Siswa') ..._students(context),
              if (page == 'Kursus') ..._courses(context),
              if (page == 'Jadwal') ..._schedule(context),
              if (page == 'Kehadiran') ..._attendance(context),
              if (page == 'Materi') ..._materials(context),
              if (page == 'Evaluasi') ..._evaluations(context),
              if (page == 'Pembayaran') ..._payments(context),
              if (page == 'Perkembangan') ..._progress(context),
              if (page == 'Ruang Konsultasi') ..._consultation(context),
              if (page == 'Profil Anak') ..._childProfile(context),
              if (![
                'Dashboard','Siswa','Kursus','Jadwal','Kehadiran','Materi',
                'Evaluasi','Pembayaran','Perkembangan','Ruang Konsultasi',
                'Profil Anak'
              ].contains(page)) ..._generic(context),
            ],
          ),
        ),
      ),
    );
  }

  String _greeting() {
    switch (role) {
      case AppRole.instructor: return 'Selamat datang, $currentName 👋';
      case AppRole.student: return 'Halo, $currentName! 👋';
      case AppRole.parent: return 'Halo, $currentName 👋';
    }
  }

  String _subtitle() {
    switch (role) {
      case AppRole.instructor: return 'Ringkasan kelas dan siswa kursus $_courseName yang Anda ajar.';
      case AppRole.student: return 'Pantau perjalanan belajar $_courseName bersama $_instructorName.';
      case AppRole.parent: return 'Pantau jadwal, pembayaran, dan perkembangan belajar anak.';
    }
  }


  List<Widget> _dashboard(BuildContext context, bool instructor, bool parent) {
    if (instructor) return _instructorDashboard(context);
    if (parent) return _parentDashboard(context);
    return _studentDashboard(context);
  }


  Widget _heroPanel(
    BuildContext context, {
    required String eyebrow,
    required String title,
    required String description,
    required IconData icon,
    required String trailing,
  }) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.navy, AppColors.navySecondary],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 520;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(eyebrow, style: const TextStyle(
                color: AppColors.gold, fontSize: 10, letterSpacing: 1.5,
                fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white, fontWeight: FontWeight.w800, height: 1.15)),
              const SizedBox(height: 10),
              Text(description, style: const TextStyle(
                color: Color(0xFFD5DCE7), height: 1.5)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.white.withValues(alpha: .16)),
                ),
                child: Text(trailing, style: const TextStyle(
                  color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          )),
          if (!compact) ...[
            const SizedBox(width: 16),
            Container(
              width: 104, height: 104,
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(28),
              ),
              child: Icon(icon, color: AppColors.gold, size: 54),
            ),
          ],
        ],
      );
    }),
  );

  Widget _insightGrid(BuildContext context, List<(String, String, String, IconData, Color)> items) =>
    LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth > 900 ? 4 : constraints.maxWidth > 520 ? 2 : 1;
      return GridView.count(
        crossAxisCount: columns,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: columns == 1 ? 3.2 : columns == 2 ? 1.75 : 1.45,
        children: items.map((item) => AppCard(
          child: Row(children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: item.$5.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(item.$4, color: item.$5, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.$1, style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(item.$2, style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800)),
                Text(item.$3, style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.slate), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            )),
          ]),
        )).toList(),
      );
    });

  Widget _activityFeed(BuildContext context, List<(String, String, IconData, Color)> items) =>
    AppCard(child: Column(children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const Divider(height: 20),
        Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: items[i].$4.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(items[i].$3, color: items[i].$4, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(items[i].$1, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            Text(items[i].$2, style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.slate)),
          ])),
        ]),
      ],
    ]));


  Widget _sectionTitle(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(
      fontWeight: FontWeight.w700)),
  );

  Widget _lessonList(BuildContext context) {
    if (role == AppRole.student) {
      if (authToken == null || authToken!.isEmpty) {
        return _sectionCard(context, 'Sesi tidak tersedia', 'Silakan login kembali untuk melihat jadwal.');
      }

      return FutureBuilder<dynamic>(
        future: ApiService.getDashboard(token: authToken!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return _sectionCard(context, 'Jadwal gagal dimuat',
              snapshot.error.toString().replaceFirst('Exception: ', ''));
          }
          final response = snapshot.data;
          if (response is! Map || response['role'] != 'student') {
            return _sectionCard(context, 'Data jadwal tidak tersedia',
              'Server tidak mengembalikan jadwal untuk akun Student.');
          }
          final raw = response['upcoming_schedules'];
          final schedules = raw is List
              ? raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
              : <Map<String, dynamic>>[];
          if (schedules.isEmpty) {
            return _sectionCard(context, 'Belum ada jadwal',
              'Jadwal kursus aktif akan muncul di sini setelah Instructor menambahkannya.');
          }
          String dayLabel(dynamic value) {
            const days = {
              'monday':'Senin','tuesday':'Selasa','wednesday':'Rabu',
              'thursday':'Kamis','friday':'Jumat','saturday':'Sabtu','sunday':'Minggu',
            };
            final key = (value ?? '').toString().toLowerCase();
            return days[key] ?? (value?.toString() ?? '-');
          }
          String timeLabel(dynamic value) {
            final text = (value ?? '').toString();
            return text.length >= 5 ? text.substring(0, 5) : (text.isEmpty ? '-' : text);
          }
          return Column(children: schedules.map((item) {
            final course = item['course'];
            final instructor = item['instructor'];
            final courseName = course is Map
                ? (course['name'] ?? _courseName).toString() : _courseName;
            final instructorName = instructor is Map
                ? (instructor['name'] ?? _instructorName).toString() : _instructorName;
            final start = timeLabel(item['start_time']);
            final end = timeLabel(item['end_time']);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(child: Row(children: [
                Container(
                  width: 66, height: 58,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(child: Text(start,
                    style: const TextStyle(fontWeight: FontWeight.w800))),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(courseName, style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text('${dayLabel(item['day_of_week'])} · $start - $end',
                      style: Theme.of(context).textTheme.bodySmall),
                    Text('Instructor: $instructorName · ${item['room'] ?? 'Ruangan belum ditentukan'}',
                      style: Theme.of(context).textTheme.bodySmall),
                  ],
                )),
                const StatusBadge('Aktif'),
              ])),
            );
          }).toList());
        },
      );
    }

    if (role != AppRole.instructor) {
      final lessons = _visibleLessons;
      if (lessons.isEmpty) {
        return _sectionCard(context, 'Belum ada jadwal', 'Jadwal akan muncul setelah tersedia.');
      }
      return Column(
        children: lessons.take(6).map((lesson) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(child: Row(children: [
            Container(
              width: 62, height: 54,
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(child: Text(lesson.time,
                style: const TextStyle(fontWeight: FontWeight.w800))),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lesson.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${lesson.student} · ${lesson.room}',
                  style: Theme.of(context).textTheme.bodySmall),
              ])),
            StatusBadge(lesson.status),
          ])),
        )).toList(),
      );
    }

    if (authToken == null || authToken!.isEmpty) {
      return _sectionCard(context, 'Sesi tidak tersedia', 'Silakan login kembali untuk memuat jadwal.');
    }

    return FutureBuilder<List<dynamic>>(
      future: ApiService.getCourseSchedules(token: authToken!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return _sectionCard(context, 'Jadwal gagal dimuat',
            'Periksa koneksi ke backend, lalu muat ulang halaman.');
        }

        final allSchedules = snapshot.data ?? [];
        final schedules = allSchedules.where((item) {
          if (item is! Map) return false;
          final instructor = item['instructor'];
          final course = item['course'];
          final instructorName = instructor is Map
              ? (instructor['name'] ?? '').toString()
              : '';
          final courseName = course is Map
              ? (course['name'] ?? course['title'] ?? '').toString()
              : '';
          if (instructorName.isNotEmpty) {
            return instructorName.toLowerCase() == currentName.toLowerCase();
          }
          return courseName.toLowerCase() == (currentCourse ?? '').toLowerCase();
        }).where((item) => item is Map && item['is_active'] != false).toList();

        if (schedules.isEmpty) {
          return _sectionCard(context, 'Belum ada jadwal',
            'Belum ada jadwal aktif untuk kursus $_courseName.');
        }

        String dayLabel(dynamic value) {
          final day = value.toString().toLowerCase();
          const days = {
            'monday': 'Senin', 'tuesday': 'Selasa', 'wednesday': 'Rabu',
            'thursday': 'Kamis', 'friday': 'Jumat', 'saturday': 'Sabtu',
            'sunday': 'Minggu', 'senin': 'Senin', 'selasa': 'Selasa',
            'rabu': 'Rabu', 'kamis': 'Kamis', 'jumat': 'Jumat',
            'sabtu': 'Sabtu', 'minggu': 'Minggu',
          };
          return days[day] ?? value.toString();
        }

        String timeLabel(dynamic value) {
          final text = value?.toString() ?? '';
          return text.length >= 5 ? text.substring(0, 5) : text;
        }

        return Column(
          children: schedules.take(6).map((raw) {
            final item = raw as Map;
            final course = item['course'];
            final courseName = course is Map
                ? (course['name'] ?? course['title'] ?? _courseName).toString()
                : _courseName;
            final startTime = timeLabel(item['start_time']);
            final endTime = timeLabel(item['end_time']);
            final day = dayLabel(item['day_of_week'] ?? '');
            final room = (item['room'] ?? 'Ruangan belum ditentukan').toString();

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(child: Row(children: [
                Container(
                  width: 62, height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(child: Text(startTime,
                    style: const TextStyle(fontWeight: FontWeight.w800))),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$courseName · $endTime',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('$day · $room',
                      style: Theme.of(context).textTheme.bodySmall),
                  ],
                )),
                const StatusBadge('Aktif'),
              ])),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _courseSummaryTile(BuildContext context, IconData icon, String value, String title, String subtitle) =>
    Padding(padding: const EdgeInsets.only(bottom: 10), child: AppCard(child: Row(children: [
      CircleAvatar(backgroundColor: AppColors.infoBg, child: Icon(icon, color: AppColors.navy)),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ])),
    ])));

  List<Widget> _schedule(BuildContext context) => [
    AppCard(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('KALENDER KELAS', style: TextStyle(color: AppColors.warning, fontWeight: FontWeight.w800, letterSpacing: 1.2, fontSize: 10)),
            Text('Jadwal mingguan', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 14),
        const SizedBox(height: 22),
        Text('Agenda kelas ditampilkan berdasarkan jadwal aktif dari database.',
          style: Theme.of(context).textTheme.bodySmall),
      ],
    )),
    const SizedBox(height: 16),
    Row(children: [const Icon(Icons.timeline_rounded, color: AppColors.navy), const SizedBox(width: 8), Text('Agenda kelas', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))]),
    const SizedBox(height: 12),
    _lessonList(context),
  ];

  List<Widget> _attendance(BuildContext context) => [
    AttendancePanel(role: role, course: _courseName, instructorName: _instructorName, displayName: linkedStudentName ?? currentName, authToken: authToken),
  ];


  List<Widget> _materials(BuildContext context) => [
    MaterialsLibrary(role: role, course: _courseName, authToken: authToken),
  ];

  List<Widget> _evaluations(BuildContext context) => [
    EvaluationPanel(
      role: role,
      authToken: authToken,
      currentName: currentName,
      linkedStudentName: linkedStudentName,
    ),
  ];



  List<Widget> _payments(BuildContext context) {
    if (role == AppRole.instructor || role == AppRole.parent) {
      return [_InvoicesWorkspace(
        role: role,
        token: authToken,
        courseName: _courseName,
        searchQuery: searchQuery,
      )];
    }
    return [
      _sectionCard(context, 'Pembayaran tidak tersedia',
        'Informasi pembayaran dikelola oleh orang tua melalui akun mereka.'),
    ];
  }


  String _formatRupiah(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      final remaining = digits.length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) buffer.write('.');
    }
    return 'Rp ${buffer.toString()}';
  }

  List<Widget> _progress(BuildContext context) {
    if (role == AppRole.student) {
      return [_studentProgress(context)];
    }
    if (role == AppRole.parent) {
      return [_parentProgress(context)];
    }
    return [
    AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.navy, AppColors.navySecondary]),
        borderRadius: BorderRadius.circular(16)), child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('MUSIC JOURNEY', style: TextStyle(color: AppColors.gold, letterSpacing: 1.3, fontSize: 10, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8), Text('$_courseName · ${MockData.studentLevels[_visibleStudents.isNotEmpty ? _visibleStudents.first.id : "ST-1024"] ?? "Beginner"}', style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 5), const Text('Konsisten berlatih untuk membuka level berikutnya.', style: TextStyle(color: Color(0xFFD5DCE7), fontSize: 12)),
          ])),
          const SizedBox(width: 82, height: 82, child: Stack(fit: StackFit.expand, children: [
            CircularProgressIndicator(value: .75, strokeWidth: 8, backgroundColor: Colors.white24, color: AppColors.gold),
            Center(child: Text('75%', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18))),
          ])),
        ])),
      const SizedBox(height: 16),
      const Wrap(spacing: 8, runSpacing: 8, children: [
        Chip(avatar: Icon(Icons.local_fire_department, color: AppColors.warning, size: 17), label: Text('4 sesi latihan minggu ini')),
        Chip(avatar: Icon(Icons.emoji_events_outlined, color: AppColors.warning, size: 17), label: Text('2 pencapaian')),
      ]),
      const SizedBox(height: 12),
      const Text('Kompetensi musik', style: TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      ...[('Teknik', .82), ('Ritme', .70), ('Akurasi nada', .76), ('Ekspresi musik', .68)].map((item) => Padding(
        padding: const EdgeInsets.only(bottom: 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(item.$1, style: const TextStyle(fontWeight: FontWeight.w600)), Text('${(item.$2 * 100).round()}%')]),
          const SizedBox(height: 6), ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: item.$2, minHeight: 9, color: AppColors.gold, backgroundColor: AppColors.border)),
        ]))),
      const Divider(height: 24),
      const Row(children: [Icon(Icons.flag_outlined, color: AppColors.warning), SizedBox(width: 8), Expanded(child: Text('Target berikutnya: kuasai transisi chord dan jaga tempo stabil.', style: TextStyle(fontWeight: FontWeight.w600))) ]),
    ])),
    ];
  }

  List<Widget> _consultation(BuildContext context) => [
    _ConsultationWorkspace(
      role: role,
      currentName: currentName,
      course: _courseName,
      instructorName: _instructorName,
      students: _visibleStudents.map((s) => s.name.toString()).toList(),
      authToken: authToken,
      studentId: currentUserId,
    ),
  ];


  List<Widget> _generic(BuildContext context) => [
    _sectionCard(context, page, 'Informasi $page akan ditampilkan di sini.'),
  ];

  Widget _sectionCard(BuildContext context, String title, String detail) => AppCard(
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Text(detail),
    ]),
  );

}



