// Role-specific page methods extracted without changing their implementation.
part of '../shared/content_screen.dart';

extension StudentContentPages on ContentScreen {
  List<Widget> _studentDashboard(BuildContext context) => [
    _heroPanel(
      context,
      eyebrow: 'YOUR LEARNING SPACE',
      title: 'Terus berlatih,\nnaikkan level musikmu.',
      description: 'Satu langkah kecil setiap hari membawamu lebih dekat ke target belajar.',
      icon: Icons.headphones_rounded,
      trailing: _courseName,
    ),
    const SizedBox(height: 18),
    _sectionTitle(context, 'Perjalanan belajarmu'),
    if (authToken == null || authToken!.isEmpty)
      _sectionCard(context, 'Data dashboard tidak tersedia', 'Silakan login kembali untuk memuat data akun.' )
    else
      FutureBuilder<List<dynamic>>(
        future: Future.wait<dynamic>([
          ApiService.getDashboard(token: authToken!),
          ApiService.getAttendance(token: authToken!),
          ApiService.getEvaluations(token: authToken!),
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return _sectionCard(context, 'Dashboard gagal dimuat',
              snapshot.error?.toString().replaceFirst('Exception: ', '') ?? 'Tidak ada data dari server.');
          }

          final dashboard = snapshot.data![0];
          final attendanceRaw = snapshot.data![1];
          final evaluationsRaw = snapshot.data![2];
          final summary = dashboard is Map && dashboard['summary'] is Map
              ? Map<String, dynamic>.from(dashboard['summary'])
              : <String, dynamic>{};
          final attendance = attendanceRaw is List
              ? attendanceRaw.whereType<Map>().toList() : <Map>[];
          final evaluations = evaluationsRaw is List
              ? evaluationsRaw.whereType<Map>().toList() : <Map>[];
          final attended = attendance.where((item) =>
            ['present', 'late'].contains(item['status']?.toString().toLowerCase())).length;
          final attendanceRate = attendance.isEmpty ? null : attended / attendance.length * 100;
          final scores = evaluations.map((item) =>
            double.tryParse(item['score']?.toString() ?? '')).whereType<double>().toList();
          final averageScore = scores.isEmpty ? null :
            scores.reduce((a, b) => a + b) / scores.length;
          final schedulesRaw = dashboard is Map ? dashboard['upcoming_schedules'] : null;
          final schedules = schedulesRaw is List
              ? schedulesRaw.whereType<Map>().toList() : <Map>[];
          final nextSchedule = schedules.isEmpty ? null : schedules.first;
          String timeLabel(dynamic value) {
            final text = (value ?? '').toString();
            return text.length >= 5 ? text.substring(0, 5) : (text.isEmpty ? '-' : text);
          }
          String dayLabel(dynamic value) {
            const days = {'monday':'Senin','tuesday':'Selasa','wednesday':'Rabu',
              'thursday':'Kamis','friday':'Jumat','saturday':'Sabtu','sunday':'Minggu'};
            final key = (value ?? '').toString().toLowerCase();
            return days[key] ?? (value?.toString() ?? '-');
          }
          final nextTime = nextSchedule == null ? '—' : timeLabel(nextSchedule['start_time']);
          final nextDay = nextSchedule == null ? 'Belum ada jadwal' : dayLabel(nextSchedule['day_of_week']);
          final course = nextSchedule?['course'];
          final nextCourse = course is Map ? (course['name'] ?? _courseName).toString() : _courseName;
          final activities = <(String, String, IconData, Color)>[];
          for (final item in evaluations.take(3)) {
            activities.add((
              'Evaluasi ${item['title'] ?? 'Kursus'} diperbarui',
              (item['evaluated_at'] ?? 'Tanggal tidak tersedia').toString(),
              Icons.assessment_outlined,
              AppColors.info,
            ));
          }
          for (final item in attendance.take(3)) {
            activities.add((
              'Presensi: ${item['status'] ?? 'tercatat'}',
              (item['session_date'] ?? 'Tanggal tidak tersedia').toString(),
              Icons.fact_check_outlined,
              AppColors.success,
            ));
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _insightGrid(context, [
              ('Kehadiran', attendanceRate == null ? '—' : '${attendanceRate.toStringAsFixed(0)}%',
                attendance.isEmpty ? 'Belum ada catatan presensi' : '$attended dari ${attendance.length} presensi',
                Icons.fact_check_outlined, AppColors.success),
              ('Rata-rata evaluasi', averageScore == null ? '—' : '${averageScore.toStringAsFixed(1)}',
                '${scores.length} penilaian tercatat', Icons.trending_up_rounded, AppColors.info),
              ('Kelas berikutnya', nextTime, '$nextDay · $nextCourse',
                Icons.calendar_today_outlined, AppColors.navy),
              ('Total jadwal aktif', (summary['schedules'] ?? 0).toString(),
                'Jadwal kursus terdaftar', Icons.event_available_outlined, AppColors.warning),
            ]),
            const SizedBox(height: 22),
            _sectionTitle(context, 'Jadwal berikutnya'),
            _lessonList(context),
            const SizedBox(height: 10),
            _sectionTitle(context, 'Perkembangan kemampuan'),
            ..._progress(context),
            const SizedBox(height: 10),
            _sectionTitle(context, 'Aktivitas belajarmu'),
            activities.isEmpty
                ? _sectionCard(context, 'Belum ada aktivitas', 'Aktivitas presensi dan evaluasi akan tampil setelah tercatat di sistem.')
                : _activityFeed(context, activities.take(5).toList()),
          ]);
        },
      ),
  ];

  Widget _studentProgress(BuildContext context) {
    if (authToken == null || authToken!.isEmpty) {
      return _sectionCard(context, 'Sesi tidak tersedia', 'Silakan login kembali untuk melihat perkembangan.');
    }
    return FutureBuilder<List<dynamic>>(
      future: Future.wait<dynamic>([
        ApiService.getEvaluations(token: authToken!),
        ApiService.getAttendance(token: authToken!),
      ]).then((results) => results),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppCard(child: Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: CircularProgressIndicator()),
          ));
        }
        if (snapshot.hasError) {
          return _sectionCard(context, 'Perkembangan gagal dimuat',
            snapshot.error.toString().replaceFirst('Exception: ', ''));
        }
        final results = snapshot.data ?? [];
        List<Map<String, dynamic>> parse(dynamic value) {
          final list = value is List ? value
              : value is Map && value['data'] is List ? value['data'] as List
              : <dynamic>[];
          return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        }
        final evaluations = parse(results.isNotEmpty ? results[0] : null);
        final attendance = parse(results.length > 1 ? results[1] : null);
        final scores = evaluations.map((e) => double.tryParse(e['score']?.toString() ?? ''))
            .whereType<double>().toList();
        final average = scores.isEmpty ? null : scores.reduce((a,b) => a+b) / scores.length;
        final present = attendance.where((e) => e['status'] == 'present').length;
        final late = attendance.where((e) => e['status'] == 'late').length;
        final excused = attendance.where((e) => e['status'] == 'excused').length;
        final absent = attendance.where((e) => e['status'] == 'absent').length;
        final skill = evaluations.isNotEmpty ? evaluations.first['skill_level']?.toString() : null;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.navy, AppColors.navySecondary]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('LEARNING PROGRESS', style: TextStyle(
                  color: AppColors.gold, letterSpacing: 1.3, fontSize: 10, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text('$_courseName · ${skill == null || skill.isEmpty ? 'Level belum ditentukan' : skill}',
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                const Text('Ringkasan berdasarkan evaluasi dan catatan kehadiran dari Instructor.',
                  style: TextStyle(color: Color(0xFFD5DCE7), fontSize: 12, height: 1.45)),
              ]),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _courseSummaryTile(context, Icons.assessment_outlined,
                average == null ? '—' : '${average.toStringAsFixed(1)}/100', 'Rata-rata nilai', '${evaluations.length} evaluasi tercatat')),
              const SizedBox(width: 8),
              Expanded(child: _courseSummaryTile(context, Icons.fact_check_outlined,
                '${attendance.length}', 'Kehadiran', '$present hadir · $late terlambat')),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Chip(label: Text('Hadir: $present')),
              Chip(label: Text('Terlambat: $late')),
              Chip(label: Text('Izin: $excused')),
              Chip(label: Text('Tidak hadir: $absent')),
            ]),
          ])),
          const SizedBox(height: 16),
          _sectionTitle(context, 'Riwayat evaluasi'),
          if (evaluations.isEmpty)
            _sectionCard(context, 'Belum ada evaluasi', 'Hasil penilaian Instructor akan muncul di sini setelah evaluasi diberikan.')
          else
            ...evaluations.map((item) {
              final score = double.tryParse(item['score']?.toString() ?? '');
              final title = (item['title'] ?? 'Evaluasi pembelajaran').toString();
              final feedback = (item['feedback'] ?? '').toString();
              final date = item['evaluated_at']?.toString() ?? '-';
              return Padding(padding: const EdgeInsets.only(bottom: 10), child: AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800))),
                    Text(score == null ? 'Belum dinilai' : '${score.toStringAsFixed(1)}/100',
                      style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.navy)),
                  ]),
                  const SizedBox(height: 5),
                  Text('Tanggal evaluasi: $date', style: Theme.of(context).textTheme.bodySmall),
                  if (item['skill_level'] != null) ...[
                    const SizedBox(height: 5),
                    Text('Level: ${item['skill_level']}'),
                  ],
                  if (feedback.isNotEmpty) ...[
                    const Divider(height: 20),
                    const Text('Catatan Instructor', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(feedback),
                  ],
                ]),
              ));
            }),
        ]);
      },
    );
  }
}
