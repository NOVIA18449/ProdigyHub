// Role-specific page methods extracted without changing their implementation.
part of '../shared/content_screen.dart';

extension InstructorContentPages on ContentScreen {
List<Widget> _instructorDashboard(BuildContext context) {

  return [
    _heroPanel(
      context,
      eyebrow: 'INSTRUCTOR WORKSPACE · $_courseName',
      title: 'Kembangkan kemampuan\nsiswa yang Anda ajar.',
      description:
          'Pantau kelas, perkembangan, presensi, dan konsultasi khusus kursus $_courseName.',
      icon: Icons.graphic_eq_rounded,
      trailing: 'Kelas aktif',
    ),

    const SizedBox(height: 18),

    _sectionTitle(context, 'Ringkasan kelas $_courseName'),

    FutureBuilder<List<dynamic>>(
      future: authToken != null && authToken!.isNotEmpty
          ? Future.wait<dynamic>([
              ApiService.getCourseSchedules(token: authToken!),
              ApiService.getInstructorStudents(token: authToken!),
              ApiService.getEvaluations(token: authToken!),
            ])
          : null,
      builder: (context, snapshot) {
        String scheduleTime = '—';
        String scheduleCaption = 'Data jadwal belum tersedia';
        String studentCount = '—';
        String studentCaption = 'Data siswa belum tersedia';
        String averageScore = '—';
        int scoreCount = 0;

        if (snapshot.connectionState == ConnectionState.waiting) {
          scheduleCaption = 'Memuat jadwal dari database';
          studentCaption = 'Memuat data siswa';
        } else if (snapshot.hasError) {
          scheduleCaption = 'Gagal memuat jadwal';
          studentCaption = 'Gagal memuat data siswa';
        } else if (snapshot.hasData) {
          final schedulesData = snapshot.data![0];
          final studentsData = snapshot.data![1];
          final evaluationsData = snapshot.data![2] as List<dynamic>;
          final scores = evaluationsData
              .whereType<Map>()
              .map((item) => double.tryParse(item['score']?.toString() ?? ''))
              .whereType<double>()
              .toList();
          scoreCount = scores.length;
          averageScore = scores.isEmpty
              ? '—'
              : (scores.reduce((a, b) => a + b) / scores.length)
                  .toStringAsFixed(1);
          studentCount = studentsData.length.toString();
          studentCaption = studentsData.isEmpty
              ? 'Belum ada siswa terdaftar'
              : '${studentsData.length} siswa terdaftar';

          final schedules = schedulesData.where((item) {
            if (item is! Map || item['is_active'] == false) {
              return false;
            }

            final instructor = item['instructor'];
            final course = item['course'];

            final instructorEmail = instructor is Map
                ? (instructor['email'] ?? '').toString().toLowerCase()
                : '';

            final instructorName = instructor is Map
                ? (instructor['name'] ?? '').toString().toLowerCase()
                : '';

            // Utamakan email karena email adalah identitas akun yang unik.
            if (instructorEmail.isNotEmpty) {
              return instructorEmail == currentEmail.toLowerCase();
            }

            if (instructorName.isNotEmpty) {
              return instructorName == currentName.toLowerCase();
            }

            final courseName = course is Map
                ? (course['name'] ?? course['title'] ?? '').toString()
                : '';

            return courseName.toLowerCase() ==
                (currentCourse ?? '').toLowerCase();
          }).toList();

          if (schedules.isEmpty) {
            scheduleCaption = 'Belum ada jadwal aktif';
          } else {
            final schedule = schedules.first as Map;

            String timeLabel(dynamic value) {
              final time = value?.toString() ?? '';
              return time.length >= 5 ? time.substring(0, 5) : time;
            }

            final startTime = timeLabel(schedule['start_time']);
            final endTime = timeLabel(schedule['end_time']);
            scheduleTime = '$startTime–$endTime';

            final day = (schedule['day_of_week'] ?? '')
                .toString()
                .toLowerCase();

            const days = {
              'monday': 'Senin',
              'tuesday': 'Selasa',
              'wednesday': 'Rabu',
              'thursday': 'Kamis',
              'friday': 'Jumat',
              'saturday': 'Sabtu',
              'sunday': 'Minggu',
            };

            final dayName = days[day] ?? day;
            final room = (schedule['room'] ??
                    'Ruangan belum ditentukan')
                .toString();

            scheduleCaption = '$dayName · $room';
          }
        }

        return _insightGrid(context, [
          (
            'Siswa bimbingan',
            studentCount,
            studentCaption,
            Icons.groups_2_outlined,
            AppColors.info
          ),
          (
            'Jadwal mengajar',
            scheduleTime,
            scheduleCaption,
            Icons.calendar_month_outlined,
            AppColors.navy
          ),
          (
            'Rata-rata nilai',
            averageScore,
            scoreCount == 0 ? 'Belum ada nilai evaluasi' : 'Dari $scoreCount penilaian',
            Icons.trending_up,
            AppColors.success
          ),
          (
            'Tagihan belum lunas',
            '—',
            'Data pembayaran belum tersedia',
            Icons.account_balance_wallet_outlined,
            AppColors.warning
          ),
        ]);
      },
    ),

    const SizedBox(height: 22),

    _sectionTitle(context, 'Perkembangan siswa'),

    _instructorProgressSection(context),

    const SizedBox(height: 22),

    _sectionTitle(context, 'Jadwal mengajar'),

    _lessonList(context),

    const SizedBox(height: 10),

    _sectionTitle(context, 'Siswa yang perlu diperhatikan'),

    FutureBuilder<List<Map<String, dynamic>>>(
      future: authToken != null && authToken!.isNotEmpty
          ? _fetchInstructorProgressData()
          : Future.value(<Map<String, dynamic>>[]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppCard(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return _sectionCard(
            context,
            'Daftar siswa gagal dimuat',
            snapshot.error.toString().replaceFirst('Exception: ', ''),
          );
        }

        final records = snapshot.data ?? <Map<String, dynamic>>[];
        if (records.isEmpty) {
          return _sectionCard(
            context,
            'Belum ada siswa',
            'Siswa yang terdaftar pada kursus $_courseName akan muncul di sini.',
          );
        }

        return Column(
          children: records.take(3).map((record) {
            final student = record['student'] as Map<String, dynamic>;
            final evaluations =
                record['evaluations'] as List<Map<String, dynamic>>;
            final name = (student['name'] ?? 'Tanpa nama').toString();
            final courseData = student['course'];
            final courseName = courseData is Map
                ? (courseData['name'] ?? courseData['title'] ?? _courseName).toString()
                : _courseName;
            final hasScore = evaluations.isNotEmpty;
            final latestScore = hasScore
                ? double.tryParse(evaluations.first['score'].toString())
                : null;
            final subtitle = latestScore != null
                ? '$courseName · Nilai terakhir ${latestScore.toStringAsFixed(1)}/100'
                : '$courseName · Belum ada nilai evaluasi';

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppColors.infoBg,
                    child: Text(
                      name.isNotEmpty ? name.substring(0, 1).toUpperCase() : '?',
                    ),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(subtitle),
                  trailing: const StatusBadge('Aktif'),
                ),
              ),
            );
          }).toList(),
        );
      },
    ),
  ];
}

  Future<List<Map<String, dynamic>>> _fetchInstructorProgressData() async {
    final results = await Future.wait<dynamic>([
      ApiService.getEvaluations(token: authToken!),
      ApiService.getInstructorStudents(token: authToken!),
    ]);

    final rawEvaluations = results[0];
    final evaluations = (rawEvaluations is List
            ? rawEvaluations
            : rawEvaluations is Map && rawEvaluations['data'] is List
                ? rawEvaluations['data'] as List
                : <dynamic>[])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    final students = (results[1] is List ? results[1] as List : <dynamic>[])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    return students.map((student) {
      final studentId = student['id']?.toString();
      final studentEvaluations = evaluations.where((evaluation) =>
          evaluation['student_id']?.toString() == studentId &&
          double.tryParse(evaluation['score']?.toString() ?? '') != null)
        .toList();

      studentEvaluations.sort((a, b) {
        final dateA = DateTime.tryParse(a['evaluated_at']?.toString() ?? '') ??
            DateTime(1970);
        final dateB = DateTime.tryParse(b['evaluated_at']?.toString() ?? '') ??
            DateTime(1970);
        return dateB.compareTo(dateA);
      });

      return {
        'student': student,
        'evaluations': studentEvaluations,
      };
    }).toList();
  }

  Widget _instructorProgressSection(BuildContext context) {
    if (authToken == null || authToken!.isEmpty) {
      return _sectionCard(
        context,
        'Data evaluasi belum tersedia',
        'Silakan login kembali untuk memuat perkembangan siswa.',
      );
    }

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fetchInstructorProgressData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppCard(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return _sectionCard(
            context,
            'Perkembangan siswa gagal dimuat',
            snapshot.error.toString().replaceFirst('Exception: ', ''),
          );
        }

        final records = snapshot.data ?? [];
        if (records.isEmpty) {
          return _sectionCard(
            context,
            'Belum ada siswa',
            'Siswa yang terdaftar pada kursus $_courseName akan muncul di sini.',
          );
        }

        return Column(
          children: records.map((record) {
            final student = record['student'] as Map<String, dynamic>;
            final evaluations =
                record['evaluations'] as List<Map<String, dynamic>>;
            final studentName =
                (student['name'] ?? 'Tanpa nama').toString();

            if (evaluations.isEmpty) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.infoBg,
                      child: Icon(Icons.person_outline, color: AppColors.navy),
                    ),
                    title: Text(studentName,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Belum ada evaluasi dengan nilai'),
                  ),
                ),
              );
            }

            final latest = evaluations.first;
            final latestScore =
                double.parse(latest['score'].toString());
            final previousScore = evaluations.length > 1
                ? double.tryParse(evaluations[1]['score'].toString())
                : null;
            final change = previousScore == null
                ? null
                : latestScore - previousScore;
            final changeLabel = change == null
                ? 'Belum ada nilai pembanding'
                : '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)} poin dari evaluasi sebelumnya';

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const CircleAvatar(
                          backgroundColor: AppColors.infoBg,
                          child: Icon(Icons.person_outline,
                              color: AppColors.navy),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(studentName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text(
                                (latest['title'] ?? 'Evaluasi terakhir')
                                    .toString(),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${latestScore.toStringAsFixed(1)}/100',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(changeLabel,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: change == null
                                  ? AppColors.slate
                                  : change >= 0
                                      ? AppColors.success
                                      : AppColors.error,
                            )),
                    const SizedBox(height: 6),
                    Text(
                      'Evaluasi: ${latest['evaluated_at'] ?? '-'}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  List<Widget> _students(BuildContext context) {
  if (role != AppRole.instructor) {
    return _buildStudentList(context, _visibleStudents);
  }

  if (authToken == null || authToken!.isEmpty) {
    return [
      _sectionCard(
        context,
        'Sesi tidak tersedia',
        'Silakan login kembali untuk memuat daftar siswa.',
      ),
    ];
  }

  return [
    FutureBuilder<List<Student>>(
      future: _fetchInstructorStudents(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return _sectionCard(
            context,
            'Daftar siswa gagal dimuat',
            snapshot.error.toString().replaceFirst('Exception: ', ''),
          );
        }

        final students = snapshot.data ?? <Student>[];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: _buildStudentList(context, students),
        );
      },
    ),
  ];
}

  Future<List<Student>> _fetchInstructorStudents() async {
    final rawStudents = await ApiService.getInstructorStudents(
      token: authToken!,
    );

    return rawStudents.whereType<Map>().map((item) {
      final courseData = item['course'];
      final courseName = courseData is Map
          ? (courseData['name'] ?? courseData['title'] ?? _courseName).toString()
          : _courseName;

      return Student(
        id: (item['id'] ?? '').toString(),
        name: (item['name'] ?? 'Tanpa nama').toString(),
        course: '$courseName Beginner',
        instructor: _instructorName,
        status: 'Aktif',
        progress: 0,
      );
    }).toList();
  }

  List<Widget> _buildStudentList(
    BuildContext context,
    List<Student> students,
  ) {
    final filtered = students.where((s) =>
      '${s.name} ${s.id} ${s.course}'
          .toLowerCase()
          .contains(searchQuery.toLowerCase())
    ).toList();

    final average = filtered.isEmpty
        ? 0
        : (filtered.map((s) => s.progress).reduce((a, b) => a + b) /
                filtered.length)
            .round();

    return [
      _heroPanel(
        context,
        eyebrow: 'STUDENT MANAGEMENT · $_courseName',
        title: 'Kenali progres setiap\nsiswa bimbingan Anda.',
        description:
            'Kelola perkembangan, level keahlian, dan evaluasi siswa $_courseName dalam satu tempat.',
        icon: Icons.groups_2_rounded,
        trailing: '${students.length} siswa',
      ),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth > 850 ? 3 : 1;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: columns == 1 ? 4.6 : 2.25,
          children: [
            StatCard(
              title: 'Siswa bimbingan',
              value: '${students.length}',
              caption: 'Kursus $_courseName',
              icon: Icons.groups_2_outlined,
            ),
            StatCard(
              title: 'Siswa aktif',
              value: '${students.where((s) => s.status == 'Aktif').length}',
              caption: 'Status aktif',
              icon: Icons.verified_outlined,
            ),
            StatCard(
              title: 'Rata-rata progres',
              value: '$average%',
              caption: 'Perkembangan belajar',
              icon: Icons.trending_up_rounded,
            ),
          ],
        );
      }),
      const SizedBox(height: 18),
      Row(children: [
        Expanded(
          child: Text(
            'Daftar siswa $_courseName',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        StatusBadge('${filtered.length} siswa'),
      ]),
      const SizedBox(height: 10),
      SearchField(
        onChanged: onSearchChanged,
        hint: 'Cari nama atau ID siswa...',
      ),
      const SizedBox(height: 14),
      ...filtered.map((student) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: AppColors.infoBg,
                  child: Text(
                    student.name.isEmpty ? '?' : student.name.substring(0, 1),
                    style: const TextStyle(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      Text(
                        '${student.id} · ${student.course}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                StatusBadge(student.status),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                StatusBadge(
                  'Level ${MockData.studentLevels[student.id] ?? "Belum ditentukan"}',
                ),
                const Spacer(),
                Text(
                  '${student.progress}% progres',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ]),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: student.progress / 100,
                  minHeight: 9,
                  color: AppColors.gold,
                  backgroundColor: AppColors.border,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () => _changeStudentLevel(
                    context,
                    student.id,
                    student.name,
                  ),
                  icon: const Icon(Icons.trending_up_rounded, size: 17),
                  label: const Text('Perbarui level'),
                ),
              ),
            ],
          ),
        ),
      )),
      if (filtered.isEmpty)
        Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Text(
              students.isEmpty
                  ? 'Belum ada siswa terdaftar pada kursus $_courseName.'
                  : 'Belum ada siswa yang cocok dengan pencarian.',
            ),
          ),
        ),
    ];
  }

  Future<void> _changeStudentLevel(BuildContext context, String id, String name) async {
    final levels = ['Beginner','Elementary','Intermediate','Advanced','Professional','Master Class'];
    String selected = MockData.studentLevels[id] ?? 'Beginner';
    final reason = TextEditingController(text: MockData.levelReasons[id] ?? '');
    await showDialog<void>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
      title: Text('Perbarui level · $name'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(initialValue: selected, decoration: const InputDecoration(labelText: 'Level keahlian'), items: levels.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setDialog(() => selected = v ?? selected)),
        const SizedBox(height: 12), TextField(controller: reason, maxLines: 3, decoration: const InputDecoration(labelText: 'Alasan / catatan kenaikan level')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')), FilledButton(onPressed: () { MockData.studentLevels[id] = selected; MockData.levelReasons[id] = reason.text; Navigator.pop(ctx); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Level $name diperbarui menjadi $selected pada sesi demo.'))); }, child: const Text('Simpan level'))],
    )));
    reason.dispose();
  }

  List<Widget> _courses(BuildContext context) {
    final course = MockData.courses.firstWhere(
      (item) => item['name'] == _courseName,
      orElse: () => MockData.courses.first,
    );
    final studentCount = _visibleStudents.length;
    return [
      _heroPanel(
        context,
        eyebrow: 'COURSE OVERVIEW · $_courseName',
        title: 'Ruang mengajar\n$_courseName.',
        description: 'Ringkasan kursus yang menjadi tanggung jawab Anda, termasuk level, durasi, biaya, dan siswa bimbingan.',
        icon: Icons.piano_rounded,
        trailing: 'Instructor',
      ),
      const SizedBox(height: 16),
      AppCard(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 58, height: 58, decoration: BoxDecoration(
              color: AppColors.infoBg, borderRadius: BorderRadius.circular(17)),
              child: const Icon(Icons.piano_rounded, color: AppColors.navy, size: 30)),
            const SizedBox(width: 15),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_courseName, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
              Text('Instructor · $currentName', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.slate)),
            ])),
            const StatusBadge('Aktif'),
          ]),
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          Text('JENJANG PEMBELAJARAN', style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.warning, letterSpacing: 1.1, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(course['level']!, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            _courseInfoChip(Icons.schedule_rounded, 'Durasi ${course['duration']}'),
            _courseInfoChip(Icons.groups_2_outlined, '$studentCount siswa'),
            _courseInfoChip(Icons.payments_outlined, course['price']!),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      Text('Ringkasan pembelajaran', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth > 700;
        final children = [
          _courseSummaryTile(context, Icons.people_alt_outlined, '$studentCount', 'Siswa terdaftar', 'Siswa yang berada dalam bimbingan Anda'),
          _courseSummaryTile(context, Icons.trending_up_rounded,
            '${studentCount == 0 ? 0 : (_visibleStudents.map((s) => s.progress).reduce((a,b) => a+b) / studentCount).round()}%',
            'Rata-rata progres', 'Perkembangan belajar siswa'),
        ];
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: children[0]), if (wide) const SizedBox(width: 12), Expanded(child: children[1]),
        ]);
      }),
    ];
  }

  Widget _courseInfoChip(IconData icon, String label) => Chip(
    avatar: Icon(icon, size: 17, color: AppColors.navy),
    label: Text(label),
    backgroundColor: AppColors.infoBg,
    side: BorderSide.none,
  );



}
