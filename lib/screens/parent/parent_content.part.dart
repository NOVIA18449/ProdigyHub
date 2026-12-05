// Role-specific page methods extracted without changing their implementation.
part of '../shared/content_screen.dart';

extension ParentContentPages on ContentScreen {
  List<Widget> _parentDashboard(BuildContext context) {
    if (authToken == null || authToken!.isEmpty) {
      return [_sectionCard(context, 'Sesi tidak tersedia', 'Silakan login kembali untuk melihat data anak.')];
    }

    return [
      FutureBuilder<List<dynamic>>(
        future: Future.wait<dynamic>([
          ApiService.getDashboard(token: authToken!),
          ApiService.getParentChildren(token: authToken!),
          ApiService.getEvaluations(token: authToken!),
          ApiService.getAttendance(token: authToken!),
          ApiService.getInvoices(token: authToken!),
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppCard(child: Padding(
              padding: EdgeInsets.all(28),
              child: Center(child: CircularProgressIndicator()),
            ));
          }
          if (snapshot.hasError) {
            return _sectionCard(context, 'Dashboard gagal dimuat',
              snapshot.error.toString().replaceFirst('Exception: ', ''));
          }

          final result = snapshot.data ?? [];
          final dashboard = result.isNotEmpty && result[0] is Map
              ? Map<String, dynamic>.from(result[0] as Map) : <String, dynamic>{};
          final summary = dashboard['summary'] is Map
              ? Map<String, dynamic>.from(dashboard['summary'] as Map) : <String, dynamic>{};
          final children = _asRecords(result.length > 1 ? result[1] : null);
          final evaluations = _asRecords(result.length > 2 ? result[2] : null);
          final attendance = _asRecords(result.length > 3 ? result[3] : null);
          final invoices = _asRecords(result.length > 4 ? result[4] : null);
          final child = children.isNotEmpty ? children.first : <String, dynamic>{};
          final childName = (child['name'] ?? linkedStudentName ?? 'Anak').toString();
          final course = child['course'] is Map ? child['course']['name']?.toString() : _courseName;
          final present = attendance.where((e) => e['status'] == 'present').length;
          final late = attendance.where((e) => e['status'] == 'late').length;
          final attendanceRate = attendance.isEmpty ? null
              : ((present + late) / attendance.length * 100).round();
          final scores = evaluations.map((e) => double.tryParse(e['score']?.toString() ?? ''))
              .whereType<double>().toList();
          final average = scores.isEmpty ? null : scores.reduce((a, b) => a + b) / scores.length;
          final unpaid = invoices.where((e) => e['status']?.toString() != 'paid').length;
          final schedules = _asRecords(dashboard['upcoming_schedules']);
          final activities = <(String, String, IconData, Color)>[];
          for (final item in attendance.take(3)) {
            activities.add((
              '$childName: ${item['status'] == 'present' ? 'Hadir' : item['status'] == 'late' ? 'Terlambat' : item['status'] == 'absent' ? 'Tidak hadir' : 'Izin'}',
              (item['session_date'] ?? item['created_at'] ?? '-').toString(),
              Icons.fact_check_outlined,
              AppColors.success,
            ));
          }
          for (final item in evaluations.take(3)) {
            activities.add((
              'Evaluasi diperbarui: ${(item['title'] ?? 'Evaluasi').toString()}',
              (item['evaluated_at'] ?? '-').toString(),
              Icons.assessment_outlined,
              AppColors.info,
            ));
          }

          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _heroPanel(
              context,
              eyebrow: 'FAMILY LEARNING OVERVIEW',
              title: 'Pantau perjalanan musik\n$childName.',
              description: 'Informasi belajar anak diperbarui dari data Prodigy Hub.',
              icon: Icons.family_restroom_rounded,
              trailing: course ?? 'Profil anak',
            ),
            const SizedBox(height: 18),
            _childSummary(context),
            const SizedBox(height: 18),
            _sectionTitle(context, 'Ringkasan perkembangan'),
            _insightGrid(context, [
              ('Kehadiran', attendanceRate == null ? '—' : '$attendanceRate%', '${attendance.length} catatan presensi', Icons.fact_check_outlined, AppColors.success),
              ('Rata-rata nilai', average == null ? '—' : '${average.toStringAsFixed(1)}', '${evaluations.length} evaluasi', Icons.trending_up_rounded, AppColors.info),
              ('Jadwal aktif', (summary['upcoming_schedules'] ?? schedules.length).toString(), 'Jadwal kursus anak', Icons.calendar_month_outlined, AppColors.warning),
              ('Tagihan aktif', unpaid.toString(), 'Belum lunas', Icons.receipt_long_outlined, AppColors.navy),
            ]),
            const SizedBox(height: 22),
            _sectionTitle(context, 'Jadwal mendatang'),
            schedules.isEmpty
                ? _sectionCard(context, 'Belum ada jadwal', 'Jadwal anak akan muncul setelah tersedia di sistem.')
                : _parentScheduleCards(context, schedules),
            const SizedBox(height: 18),
            _sectionTitle(context, 'Aktivitas anak'),
            activities.isEmpty
                ? _sectionCard(context, 'Belum ada aktivitas', 'Aktivitas akan muncul setelah presensi atau evaluasi dicatat Instructor.')
                : _activityFeed(context, activities.take(5).toList()),
            const SizedBox(height: 18),
            _sectionTitle(context, 'Tagihan kursus'),
            _parentInvoicePreview(context, invoices),
          ]);
        },
      ),
    ];
  }

  List<Map<String, dynamic>> _asRecords(dynamic value) {
    final list = value is List ? value
        : value is Map && value['data'] is List ? value['data'] as List
        : <dynamic>[];
    return list.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Widget _parentScheduleCards(BuildContext context, List<Map<String, dynamic>> schedules) =>
      Column(children: schedules.take(4).map((item) {
        final course = item['course'] is Map ? item['course']['name']?.toString() : _courseName;
        final instructor = item['instructor'] is Map ? item['instructor']['name']?.toString() : _instructorName;
        return Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: AppCard(child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined, color: AppColors.navy),
            title: Text('$course · ${(item['day_of_week'] ?? '-').toString()}'),
            subtitle: Text('${item['start_time'] ?? '-'}–${item['end_time'] ?? '-'} · ${item['room'] ?? 'Ruang belum ditentukan'}\nInstructor: $instructor'),
          )),
        );
      }).toList());

  Widget _parentInvoicePreview(BuildContext context, List<Map<String, dynamic>> invoices) {
    final pending = invoices.where((item) => item['status']?.toString() != 'paid').toList();
    if (invoices.isEmpty) return _sectionCard(context, 'Belum ada tagihan', 'Tagihan anak akan tampil setelah diterbitkan.');
    final invoice = pending.isNotEmpty ? pending.first : invoices.first;
    return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text((invoice['invoice_number'] ?? 'Invoice').toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
        StatusBadge(invoice['status'] == 'paid' ? 'Lunas' : invoice['status'] == 'overdue' ? 'Terlambat' : 'Menunggu'),
      ]),
      const SizedBox(height: 8),
      Text(_formatRupiah((invoice['amount'] as num?)?.toInt() ?? int.tryParse('${invoice['amount']}') ?? 0),
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
      Text('Jatuh tempo: ${invoice['due_date'] ?? '-'}'),
    ]));
  }

  Widget _childSummary(BuildContext context) {
    if (authToken == null || authToken!.isEmpty) {
      return _sectionCard(context, 'Profil anak tidak tersedia', 'Silakan login kembali.');
    }
    return FutureBuilder<dynamic>(
      future: ApiService.getParentChildren(token: authToken!),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppCard(child: Padding(
            padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator())));
        }
        if (snapshot.hasError) {
          return _sectionCard(context, 'Profil anak gagal dimuat', snapshot.error.toString());
        }
        final children = _asRecords(snapshot.data);
        if (children.isEmpty) return _sectionCard(context, 'Belum ada anak terhubung', 'Hubungkan akun anak menggunakan kode penghubung dari akun Student.');
        final child = children.first;
        final course = child['course'] is Map ? child['course']['name']?.toString() : 'Belum memilih kursus';
        final instructor = child['instructor'] is Map ? child['instructor']['name']?.toString() : 'Belum ditentukan';
        return AppCard(child: Row(children: [
          const CircleAvatar(backgroundColor: AppColors.infoBg, child: Icon(Icons.person_outline, color: AppColors.navy)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text((child['name'] ?? 'Anak').toString(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 4),
            Text('$course · Instructor: $instructor', style: Theme.of(context).textTheme.bodySmall),
          ])),
          const StatusBadge('Terhubung'),
        ]));
      },
    );
  }


  Widget _parentProgress(BuildContext context) {
    if (authToken == null || authToken!.isEmpty) {
      return _sectionCard(context, 'Sesi tidak tersedia', 'Silakan login kembali untuk melihat perkembangan anak.');
    }
    return FutureBuilder<List<dynamic>>(
      future: Future.wait<dynamic>([
        ApiService.getEvaluations(token: authToken!),
        ApiService.getAttendance(token: authToken!),
        ApiService.getParentChildren(token: authToken!),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppCard(child: Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator())));
        }
        if (snapshot.hasError) {
          return _sectionCard(context, 'Perkembangan gagal dimuat', snapshot.error.toString().replaceFirst('Exception: ', ''));
        }
        final data = snapshot.data ?? [];
        final evaluations = _asRecords(data.isNotEmpty ? data[0] : null);
        final attendance = _asRecords(data.length > 1 ? data[1] : null);
        final children = _asRecords(data.length > 2 ? data[2] : null);
        final childName = children.isNotEmpty ? (children.first['name'] ?? 'Anak').toString() : (linkedStudentName ?? 'Anak');
        final course = children.isNotEmpty && children.first['course'] is Map
            ? children.first['course']['name']?.toString() ?? _courseName : _courseName;
        final scores = evaluations.map((item) => double.tryParse(item['score']?.toString() ?? '')).whereType<double>().toList();
        final average = scores.isEmpty ? null : scores.reduce((a, b) => a + b) / scores.length;
        final present = attendance.where((item) => item['status'] == 'present').length;
        final late = attendance.where((item) => item['status'] == 'late').length;
        final absent = attendance.where((item) => item['status'] == 'absent').length;
        final excused = attendance.where((item) => item['status'] == 'excused').length;
        final skill = evaluations.isNotEmpty ? evaluations.first['skill_level']?.toString() : null;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: double.infinity, padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.navy, AppColors.navySecondary]), borderRadius: BorderRadius.circular(16)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('CHILD LEARNING PROGRESS', style: TextStyle(color: AppColors.gold, letterSpacing: 1.3, fontSize: 10, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Text('$childName · $course · ${skill == null || skill.isEmpty ? 'Level belum ditentukan' : skill}', style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                const Text('Data perkembangan berdasarkan evaluasi dan presensi yang dicatat Instructor.', style: TextStyle(color: Color(0xFFD5DCE7), fontSize: 12)),
              ]),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _courseSummaryTile(context, Icons.assessment_outlined, average == null ? '—' : '${average.toStringAsFixed(1)}/100', 'Rata-rata nilai', '${evaluations.length} evaluasi')),
              const SizedBox(width: 8),
              Expanded(child: _courseSummaryTile(context, Icons.fact_check_outlined, '${attendance.length}', 'Presensi', '$present hadir · $late terlambat')),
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
          _sectionTitle(context, 'Riwayat evaluasi anak'),
          if (evaluations.isEmpty)
            _sectionCard(context, 'Belum ada evaluasi', 'Hasil evaluasi akan muncul setelah Instructor mencatat penilaian.')
          else
            ...evaluations.map((item) {
              final score = double.tryParse(item['score']?.toString() ?? '');
              final feedback = (item['feedback'] ?? '').toString();
              return Padding(padding: const EdgeInsets.only(bottom: 10), child: AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [Expanded(child: Text((item['title'] ?? 'Evaluasi').toString(), style: const TextStyle(fontWeight: FontWeight.w800))), Text(score == null ? 'Belum dinilai' : '${score.toStringAsFixed(1)}/100', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.navy))]),
                const SizedBox(height: 5),
                Text('Tanggal: ${item['evaluated_at'] ?? '-'}', style: Theme.of(context).textTheme.bodySmall),
                if (item['skill_level'] != null) Text('Level: ${item['skill_level']}'),
                if (feedback.isNotEmpty) ...[const Divider(height: 20), const Text('Catatan Instructor', style: TextStyle(fontWeight: FontWeight.w700)), Text(feedback)],
              ])));
            }),
        ]);
      },
    );
  }

  List<Widget> _childProfile(BuildContext context) => [
    if (authToken == null || authToken!.isEmpty)
      _sectionCard(context, 'Sesi tidak tersedia', 'Silakan login kembali.')
    else
      FutureBuilder<List<dynamic>>(
        future: Future.wait<dynamic>([
          ApiService.getParentChildren(token: authToken!),
          ApiService.getDashboard(token: authToken!),
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppCard(child: Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator())));
          }
          if (snapshot.hasError) return _sectionCard(context, 'Profil anak gagal dimuat', snapshot.error.toString());
          final data = snapshot.data ?? [];
          final children = _asRecords(data.isNotEmpty ? data[0] : null);
          final dashboard = data.length > 1 && data[1] is Map ? Map<String, dynamic>.from(data[1] as Map) : <String, dynamic>{};
          final schedules = _asRecords(dashboard['upcoming_schedules']);
          if (children.isEmpty) return _sectionCard(context, 'Anak belum terhubung', 'Gunakan kode penghubung dari akun Student untuk menghubungkan profil anak.');
          final child = children.first;
          final course = child['course'] is Map ? child['course']['name']?.toString() ?? 'Belum ada kursus' : 'Belum ada kursus';
          final instructor = child['instructor'] is Map ? child['instructor']['name']?.toString() ?? 'Belum ditentukan' : 'Belum ditentukan';
          final nextSchedule = schedules.isNotEmpty ? schedules.first : null;
          return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('PROFIL PEMBELAJAR', style: TextStyle(color: AppColors.warning, letterSpacing: 1.2, fontSize: 11, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text((child['name'] ?? 'Anak').toString(), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Chip(avatar: const Icon(Icons.music_note, size: 17), label: Text(course)),
              const Chip(label: Text('Terhubung')),
            ]),
            const Divider(height: 24),
            ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.email_outlined), title: const Text('Email'), subtitle: Text((child['email'] ?? 'Belum tersedia').toString())),
            ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.phone_outlined), title: const Text('Nomor telepon'), subtitle: Text((child['phone'] ?? 'Belum tersedia').toString())),
            ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.school_outlined), title: const Text('Kelas aktif'), subtitle: Text(course)),
            ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.person_outline), title: const Text('Instructor'), subtitle: Text(instructor)),
            ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.calendar_month_outlined), title: const Text('Jadwal berikutnya'), subtitle: Text(nextSchedule == null ? 'Belum ada jadwal' : '${nextSchedule['day_of_week'] ?? '-'} · ${nextSchedule['start_time'] ?? '-'}–${nextSchedule['end_time'] ?? '-'} · ${nextSchedule['room'] ?? '-'}')),
          ]));
        },
      ),
    const SizedBox(height: 14),
    ..._progress(context),
  ];




}
