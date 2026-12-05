// Shared reusable workspace widget.
part of '../content_screen.dart';

class AttendancePanel extends StatefulWidget {
  final AppRole role;
  final String course;
  final String instructorName;
  final String displayName;
  final String? authToken;

  const AttendancePanel({
    super.key,
    required this.role,
    required this.course,
    required this.instructorName,
    required this.displayName,
    this.authToken,
  });

  @override
  State<AttendancePanel> createState() => _AttendancePanelState();
}

class _AttendancePanelState extends State<AttendancePanel> {
  List<Map<String, dynamic>> _schedules = [];
  List<Map<String, dynamic>> _students = [];
  List<Map<String, dynamic>> _attendance = [];

  String? _selectedScheduleId;
  String? _selectedStudentId;
  String? _selectedStatus;
  DateTime? _sessionDate;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  bool get _isInstructor => widget.role == AppRole.instructor;
  bool get _isStudent => widget.role == AppRole.student;

  static const Map<String, int> _weekdayNumbers = {
    'monday': DateTime.monday,
    'tuesday': DateTime.tuesday,
    'wednesday': DateTime.wednesday,
    'thursday': DateTime.thursday,
    'friday': DateTime.friday,
    'saturday': DateTime.saturday,
    'sunday': DateTime.sunday,
  };

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  List<Map<String, dynamic>> _asMapList(dynamic value) {
    if (value is List) {
      return value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    if (value is Map && value['data'] is List) {
      return _asMapList(value['data']);
    }
    return [];
  }

  Future<void> _loadData() async {
    final token = widget.authToken;
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Token login tidak ditemukan. Silakan login kembali.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final futures = <Future<dynamic>>[
        ApiService.getAttendance(token: token),
      ];
      if (_isInstructor) {
        futures.add(ApiService.getCourseSchedules(token: token));
        futures.add(ApiService.getInstructorStudents(token: token));
      }

      final results = await Future.wait(futures);
      final attendance = _asMapList(results[0]);
      var schedules = <Map<String, dynamic>>[];
      var students = <Map<String, dynamic>>[];

      if (_isInstructor) {
        schedules = _asMapList(results[1]).where((item) {
          final active = item['is_active'];
          if (active == false || active == 0 || active == '0') return false;

          final instructor = item['instructor'];
          final instructorName = instructor is Map
              ? (instructor['name'] ?? '').toString().toLowerCase()
              : '';
          final course = item['course'];
          final courseName = course is Map
              ? (course['name'] ?? course['title'] ?? '').toString().toLowerCase()
              : '';

          if (instructorName.isNotEmpty) {
            return instructorName == widget.instructorName.toLowerCase();
          }
          return courseName == widget.course.toLowerCase();
        }).toList();
        students = _asMapList(results[2]);
      }

      if (!mounted) return;
      setState(() {
        _attendance = attendance;
        _schedules = schedules;
        _students = students;

        if (!_schedules.any(
            (item) => item['id']?.toString() == _selectedScheduleId)) {
          _selectedScheduleId =
              _schedules.isEmpty ? null : _schedules.first['id']?.toString();
        }
        if (!_students.any(
            (item) => item['id']?.toString() == _selectedStudentId)) {
          _selectedStudentId =
              _students.isEmpty ? null : _students.first['id']?.toString();
        }
        if (_sessionDate == null || !_isDateForSelectedSchedule(_sessionDate!)) {
          _sessionDate = _nextDateForSelectedSchedule();
        }
        _syncSelectedStatus();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Map<String, dynamic>? get _selectedSchedule {
    for (final item in _schedules) {
      if (item['id']?.toString() == _selectedScheduleId) return item;
    }
    return null;
  }

  Map<String, dynamic>? get _selectedStudent {
    for (final item in _students) {
      if (item['id']?.toString() == _selectedStudentId) return item;
    }
    return null;
  }

  int? get _selectedWeekday => _weekdayNumbers[
      (_selectedSchedule?['day_of_week'] ?? '').toString().toLowerCase()];

  DateTime? _nextDateForSelectedSchedule() {
    final weekday = _selectedWeekday;
    if (weekday == null) return null;
    final today = DateUtils.dateOnly(DateTime.now());
    final difference = (weekday - today.weekday + 7) % 7;
    return today.add(Duration(days: difference));
  }

  bool _isDateForSelectedSchedule(DateTime date) =>
      _selectedWeekday != null && date.weekday == _selectedWeekday;

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  String _formatDate(dynamic value) {
    if (value == null) return 'Tanggal tidak tersedia';
    final date = DateTime.tryParse(value.toString());
    if (date == null) return value.toString();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _timeLabel(dynamic value) {
    final time = value?.toString() ?? '';
    return time.length >= 5 ? time.substring(0, 5) : time;
  }

  String _weekdayLabel(dynamic value) {
    const days = {
      'monday': 'Senin', 'tuesday': 'Selasa', 'wednesday': 'Rabu',
      'thursday': 'Kamis', 'friday': 'Jumat', 'saturday': 'Sabtu',
      'sunday': 'Minggu'
    };
    final key = (value ?? '').toString().toLowerCase();
    return days[key] ?? key;
  }

  Map<String, dynamic>? _attendanceForSelection() {
    final scheduleId = _selectedScheduleId;
    final studentId = _selectedStudentId;
    final date = _sessionDate;
    if (scheduleId == null || studentId == null || date == null) return null;

    for (final item in _attendance) {
      final recordDate = item['session_date']?.toString();
      if (item['course_schedule_id']?.toString() == scheduleId &&
          item['student_id']?.toString() == studentId &&
          recordDate != null && recordDate.substring(0, 10) == _dateKey(date)) {
        return item;
      }
    }
    return null;
  }

  void _syncSelectedStatus() {
    _selectedStatus = _displayStatus(_attendanceForSelection()?['status']?.toString());
    if (_selectedStatus == 'Belum dicatat') _selectedStatus = null;
  }

  String _displayStatus(String? status) {
    switch (status) {
      case 'present': return 'Hadir';
      case 'late': return 'Terlambat';
      case 'absent': return 'Tidak hadir';
      case 'excused': return 'Izin';
      default: return 'Belum dicatat';
    }
  }

  String _apiStatus(String status) {
    switch (status) {
      case 'Hadir': return 'present';
      case 'Terlambat': return 'late';
      case 'Tidak hadir': return 'absent';
      case 'Izin': return 'excused';
      default: return '';
    }
  }

  Future<void> _chooseSessionDate() async {
    final weekday = _selectedWeekday;
    if (weekday == null) return;
    final initial = _sessionDate ?? _nextDateForSelectedSchedule()!;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      selectableDayPredicate: (date) => date.weekday == weekday,
      helpText: 'Pilih tanggal pertemuan ${_weekdayLabel(_selectedSchedule?['day_of_week'])}',
    );
    if (picked != null && mounted) {
      setState(() {
        _sessionDate = DateUtils.dateOnly(picked);
        _syncSelectedStatus();
      });
    }
  }

  Future<void> _saveAttendance() async {
    final token = widget.authToken;
    final schedule = _selectedSchedule;
    final student = _selectedStudent;
    final date = _sessionDate;

    if (token == null || token.isEmpty) {
      _showMessage('Sesi login tidak ditemukan. Silakan login kembali.');
      return;
    }
    if (schedule == null || student == null || date == null) {
      _showMessage('Pilih jadwal, siswa, dan tanggal pertemuan terlebih dahulu.');
      return;
    }
    if (!_isDateForSelectedSchedule(date)) {
      _showMessage('Tanggal tidak sesuai dengan hari jadwal rutin.');
      return;
    }
    if (_selectedStatus == null || _apiStatus(_selectedStatus!) == '') {
      _showMessage('Pilih status kehadiran terlebih dahulu.');
      return;
    }

    setState(() => _saving = true);
    try {
      await ApiService.saveAttendance(
        token: token,
        body: {
          'course_schedule_id': schedule['id'],
          'student_id': student['id'],
          'session_date': _dateKey(date),
          'status': _apiStatus(_selectedStatus!),
        },
      );
      await _loadData();
      if (!mounted) return;
      _showMessage('Kehadiran berhasil disimpan.');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan kehadiran: ${e.toString().replaceFirst('Exception: ', '')}');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: CircularProgressIndicator(),
        ),
      );
    }
    if (_error != null) {
      return AppCard(
        child: Column(
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 30),
            const SizedBox(height: 10),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }
    return _isInstructor ? _buildInstructorView(context) : _buildStudentParentView(context);
  }

  Widget _buildInstructorView(BuildContext context) {
    final schedule = _selectedSchedule;
    final student = _selectedStudent;
    final present = _attendance.where((item) => item['status'] == 'present').length;
    final late = _attendance.where((item) => item['status'] == 'late').length;
    final absent = _attendance.where((item) =>
        item['status'] == 'absent' || item['status'] == 'excused').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('PENCATATAN KELAS', style: TextStyle(color: AppColors.gold, fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Kursus ${widget.course}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(schedule == null ? 'Belum ada jadwal rutin aktif.' : '${_weekdayLabel(schedule['day_of_week'])} · ${_timeLabel(schedule['start_time'])}–${_timeLabel(schedule['end_time'])}', style: const TextStyle(color: Color(0xFFD5DCE7))),
              const SizedBox(height: 18),
              Wrap(spacing: 24, runSpacing: 12, children: [
                _darkMetric('$present', 'Hadir'),
                _darkMetric('$late', 'Terlambat'),
                _darkMetric('$absent', 'Izin/Absen'),
                _darkMetric('${_attendance.length}', 'Catatan tersimpan'),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text('Pilih jadwal rutin', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
            IconButton(tooltip: 'Muat ulang', onPressed: _loadData, icon: const Icon(Icons.refresh)),
          ],
        ),
        if (_schedules.isEmpty)
          const AppCard(child: Text('Belum ada jadwal rutin aktif untuk instructor ini.'))
        else
          AppCard(
            child: DropdownButtonFormField<String>(
              initialValue: _selectedScheduleId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Jadwal kursus', border: OutlineInputBorder()),
              items: _schedules.map((item) {
                final course = item['course'];
                final courseName = course is Map ? (course['name'] ?? widget.course).toString() : widget.course;
                final label = '$courseName · ${_weekdayLabel(item['day_of_week'])} · ${_timeLabel(item['start_time'])}';
                return DropdownMenuItem<String>(value: item['id']?.toString(), child: Text(label, overflow: TextOverflow.ellipsis));
              }).toList(),
              onChanged: (value) => setState(() {
                _selectedScheduleId = value;
                _sessionDate = _nextDateForSelectedSchedule();
                _syncSelectedStatus();
              }),
            ),
          ),
        const SizedBox(height: 18),
        Text('Pilih siswa', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (_students.isEmpty)
          const AppCard(child: Text('Belum ada siswa terdaftar pada kursus yang Anda ajar.'))
        else
          AppCard(
            child: DropdownButtonFormField<String>(
              initialValue: _selectedStudentId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Siswa', border: OutlineInputBorder()),
              items: _students.map((item) => DropdownMenuItem<String>(
                value: item['id']?.toString(),
                child: Text((item['name'] ?? 'Tanpa nama').toString(), overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: (value) => setState(() {
                _selectedStudentId = value;
                _syncSelectedStatus();
              }),
            ),
          ),
        const SizedBox(height: 18),
        Text('Tanggal pertemuan', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        AppCard(
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: schedule == null ? null : _chooseSessionDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(_sessionDate == null ? 'Pilih tanggal' : '${_formatDate(_dateKey(_sessionDate!))} · ${_weekdayLabel(schedule?['day_of_week'])}'),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('Status kehadiran', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (student != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppColors.infoBg,
                    child: Text((student['name']?.toString().isNotEmpty == true ? student['name'].toString()[0] : 'S').toUpperCase(), style: const TextStyle(color: AppColors.navy, fontWeight: FontWeight.w800)),
                  ),
                  title: Text(student['name']?.toString() ?? 'Siswa', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(student['email']?.toString() ?? ''),
                ),
              if (student != null) const Divider(),
              DropdownButtonFormField<String>(
                initialValue: _selectedStatus,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Status kehadiran', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'Hadir', child: Text('Hadir')),
                  DropdownMenuItem(value: 'Terlambat', child: Text('Terlambat')),
                  DropdownMenuItem(value: 'Izin', child: Text('Izin')),
                  DropdownMenuItem(value: 'Tidak hadir', child: Text('Tidak hadir')),
                ],
                onChanged: (value) => setState(() => _selectedStatus = value),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _saving || schedule == null || student == null || _sessionDate == null ? null : _saveAttendance,
                  icon: _saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Menyimpan...' : 'Simpan kehadiran'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Riwayat pencatatan', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (_attendance.isEmpty)
          const AppCard(child: Text('Belum ada riwayat kehadiran.'))
        else
          ..._attendance.map((item) {
            final studentData = item['student'];
            final studentName = studentData is Map ? (studentData['name'] ?? 'Siswa').toString() : 'Siswa';
            final courseSchedule = item['course_schedule'];
            final course = courseSchedule is Map ? courseSchedule['course'] : null;
            final courseName = course is Map ? (course['name'] ?? widget.course).toString() : widget.course;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: AppColors.infoBg, child: Icon(Icons.event_available, color: AppColors.navy)),
                  title: Text('$studentName · $courseName', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(_formatDate(item['session_date'])),
                  trailing: StatusBadge(_displayStatus(item['status']?.toString())),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildStudentParentView(BuildContext context) {
    final total = _attendance.length;
    final present = _attendance.where((item) => item['status'] == 'present').length;
    final excused = _attendance.where((item) => item['status'] == 'excused').length;
    final percentage = total == 0 ? 0.0 : present / total;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_isStudent ? 'Rekap kehadiranmu' : 'Rekap kehadiran ${widget.displayName}', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Kursus ${widget.course}'),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(child: _attendanceMetric('${(percentage * 100).toStringAsFixed(1)}%', 'Persentase hadir', AppColors.success)),
                const SizedBox(width: 12),
                Expanded(child: _attendanceMetric('$present / $total', 'Pertemuan hadir', AppColors.navy)),
                const SizedBox(width: 12),
                Expanded(child: _attendanceMetric('$excused', 'Izin', AppColors.warning)),
              ]),
              const SizedBox(height: 14),
              ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: percentage, minHeight: 9, color: AppColors.success, backgroundColor: AppColors.border)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Riwayat pertemuan', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            IconButton(tooltip: 'Muat ulang', onPressed: _loadData, icon: const Icon(Icons.refresh)),
          ],
        ),
        const SizedBox(height: 8),
        if (_attendance.isEmpty)
          const AppCard(child: Text('Belum ada riwayat kehadiran dari database.'))
        else
          ..._attendance.map((item) {
            final courseSchedule = item['course_schedule'];
            final course = courseSchedule is Map ? courseSchedule['course'] : null;
            final courseName = course is Map ? (course['name'] ?? widget.course).toString() : widget.course;
            final instructor = item['instructor'];
            final instructorName = instructor is Map ? (instructor['name'] ?? widget.instructorName).toString() : widget.instructorName;
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: AppCard(
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: AppColors.infoBg, child: Icon(Icons.event_available, color: AppColors.navy)),
                  title: Text('$courseName · $instructorName', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(_formatDate(item['session_date'])),
                  trailing: StatusBadge(_displayStatus(item['status']?.toString())),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _attendanceMetric(String value, String label, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: color)),
      Text(label, style: const TextStyle(fontSize: 11)),
    ],
  );

  Widget _darkMetric(String value, String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900)),
      Text(label, style: const TextStyle(color: Color(0xFFD5DCE7), fontSize: 11)),
    ],
  );
}
