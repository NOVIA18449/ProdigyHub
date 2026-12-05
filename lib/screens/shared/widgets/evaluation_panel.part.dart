// Shared reusable workspace widget.
part of '../content_screen.dart';

class EvaluationPanel extends StatefulWidget {
  final AppRole role;
  final String? authToken;
  final String currentName;
  final String? linkedStudentName;

  const EvaluationPanel({
    super.key,
    required this.role,
    required this.authToken,
    required this.currentName,
    this.linkedStudentName,
  });

  @override
  State<EvaluationPanel> createState() => _EvaluationPanelState();
}

class _EvaluationPanelState extends State<EvaluationPanel> {
  bool _loading = true;
  final bool _saving = false;
  String? _error;
  List<Map<String, dynamic>> _evaluations = [];
  List<Map<String, dynamic>> _students = [];

  bool get _isInstructor => widget.role == AppRole.instructor;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  List<dynamic> _asList(dynamic response) {
    if (response is List) return response;
    if (response is Map && response['data'] is List) {
      return response['data'] as List;
    }
    return [];
  }

  Future<void> _loadData() async {
    if (widget.authToken == null || widget.authToken!.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Token login tidak tersedia. Silakan login kembali.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        ApiService.getEvaluations(token: widget.authToken!),
        if (_isInstructor)
          ApiService.getInstructorStudents(token: widget.authToken!),
      ]);
      final evaluations = _asList(results[0])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      final students = _isInstructor
          ? _asList(results[1])
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
          : <Map<String, dynamic>>[];

      if (!mounted) return;
      setState(() {
        _evaluations = evaluations;
        _students = students;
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

  String _studentName(dynamic id) {
    final student = _students.where((item) =>
      item['id'].toString() == id.toString()).toList();
    if (student.isNotEmpty) return (student.first['name'] ?? 'Tanpa nama').toString();
    if (widget.role == AppRole.student) return widget.currentName;
   if (widget.role == AppRole.parent &&
    widget.linkedStudentName != null &&
    widget.linkedStudentName!.isNotEmpty) {
  return widget.linkedStudentName!;
}
    return 'Siswa #$id';
  }

  String _dateLabel(dynamic value) {
    if (value == null || value.toString().isEmpty) return '-';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  Future<void> _showCreateForm() async {
    if (_students.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belum ada siswa yang tersedia untuk dinilai.'),
        ),
      );
      return;
    }

    final titleController = TextEditingController();
    final feedbackController = TextEditingController();
    int? studentId = int.tryParse(_students.first['id'].toString());
    double score = 80;
    bool dialogSaving = false;
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: !dialogSaving,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Beri penilaian siswa'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: studentId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Pilih siswa'),
                      items: _students.map((student) {
                        final id = int.tryParse(student['id'].toString());
                        return DropdownMenuItem<int>(
                          value: id,
                          child: Text(
                            (student['name'] ?? 'Tanpa nama').toString(),
                          ),
                        );
                      }).where((item) => item.value != null).toList(),
                      onChanged: dialogSaving
                          ? null
                          : (value) => setDialogState(() => studentId = value),
                      validator: (value) => value == null
                          ? 'Pilih siswa terlebih dahulu.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: titleController,
                      enabled: !dialogSaving,
                      decoration: const InputDecoration(
                        labelText: 'Topik evaluasi',
                        hintText: 'Contoh: Rhythm & Tempo',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Topik evaluasi wajib diisi.'
                              : null,
                    ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Nilai: ${score.round()}/100',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Slider(
                      value: score,
                      min: 0,
                      max: 100,
                      divisions: 20,
                      activeColor: AppColors.gold,
                      onChanged: dialogSaving
                          ? null
                          : (value) =>
                              setDialogState(() => score = value),
                    ),
                    TextField(
                      controller: feedbackController,
                      enabled: !dialogSaving,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Feedback Instructor',
                        hintText:
                            'Tuliskan kekuatan dan hal yang perlu ditingkatkan...',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: dialogSaving
                  ? null
                  : () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: dialogSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate() ||
                          studentId == null) {
                        return;
                      }

                      setDialogState(() => dialogSaving = true);

                      try {
                        final now = DateTime.now();
                        final date =
                            '${now.year.toString().padLeft(4, '0')}-'
                            '${now.month.toString().padLeft(2, '0')}-'
                            '${now.day.toString().padLeft(2, '0')}';

                        await ApiService.saveEvaluation(
                          token: widget.authToken!,
                          body: {
                            'student_id': studentId,
                            'title': titleController.text.trim(),
                            'score': score.round(),
                            'feedback': feedbackController.text.trim(),
                            'evaluated_at': date,
                          },
                        );

                        if (!dialogContext.mounted) return;
                        Navigator.of(dialogContext).pop(true);
                      } catch (e) {
                        if (!dialogContext.mounted) return;
                        setDialogState(() => dialogSaving = false);
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Gagal menyimpan evaluasi: '
                              '${e.toString().replaceFirst('Exception: ', '')}',
                            ),
                          ),
                        );
                      }
                    },
              child: dialogSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan evaluasi'),
            ),
          ],
        ),
      ),
    );

    titleController.dispose();
    feedbackController.dispose();

    // Muat ulang data setelah dialog benar-benar selesai ditutup.
    if (saved == true && mounted) {
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Evaluasi berhasil disimpan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scores = _evaluations
        .map((item) => double.tryParse(item['score']?.toString() ?? ''))
        .whereType<double>()
        .toList();
    final average = scores.isEmpty
        ? '—'
        : (scores.reduce((a, b) => a + b) / scores.length).toStringAsFixed(1);
    final latest = _evaluations.isEmpty
        ? '—'
        : _dateLabel(_evaluations.first['evaluated_at']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isInstructor ? 'Pusat evaluasi siswa' :
                        widget.role == AppRole.parent ? 'Laporan perkembangan anak' : 'Hasil evaluasimu',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (_isInstructor)
                    FilledButton.icon(
                      onPressed: _saving ? null : _showCreateForm,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Beri penilaian'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _isInstructor
                    ? 'Tinjau hasil penilaian dan berikan umpan balik pembelajaran.'
                    : 'Lihat hasil penilaian, catatan pengajar, dan area yang perlu ditingkatkan.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _metric(_evaluations.length.toString(), 'Evaluasi tersedia', AppColors.navy)),
                  const SizedBox(width: 12),
                  Expanded(child: _metric(average, 'Rata-rata nilai', AppColors.success)),
                  const SizedBox(width: 12),
                  Expanded(child: _metric(latest, 'Terakhir dinilai', AppColors.warning)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_loading)
          const Center(child: Padding(
            padding: EdgeInsets.all(28),
            child: CircularProgressIndicator(),
          ))
        else if (_error != null)
          AppCard(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Data evaluasi gagal dimuat', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(_error!, style: Theme.of(context).textTheme.bodySmall),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _loadData,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ),
            ],
          ))
        else if (_evaluations.isEmpty)
          AppCard(child: Column(
            children: [
              const Icon(Icons.assignment_outlined, size: 34, color: AppColors.slate),
              const SizedBox(height: 8),
              const Text('Belum ada data evaluasi', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                _isInstructor ? 'Evaluasi yang Anda buat akan muncul di sini.' : 'Hasil evaluasi belum tersedia.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ))
        else
          ..._evaluations.map((item) => Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: AppColors.warningBg,
                        child: Icon(Icons.workspace_premium_outlined, color: AppColors.warning),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text((item['title'] ?? 'Evaluasi').toString(),
                              style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text(
                              '${_studentName(item['student_id'])} · ${_dateLabel(item['evaluated_at'])}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (item['score'] != null)
                        StatusBadge('${item['score']}/100'),
                    ],
                  ),
                  if ((item['feedback'] ?? '').toString().trim().isNotEmpty) ...[
                    const SizedBox(height: 13),
                    const Text('Catatan instructor', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(item['feedback'].toString(), style: Theme.of(context).textTheme.bodySmall),
                  ],
                  if ((item['skill_level'] ?? '').toString().trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Tingkat kemampuan: ${item['skill_level']}',
                      style: Theme.of(context).textTheme.bodySmall),
                  ],
                ],
              ),
            ),
          )),
      ],
    );
  }

  Widget _metric(String value, String label, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
      Text(label, style: const TextStyle(fontSize: 10)),
    ],
  );
}
