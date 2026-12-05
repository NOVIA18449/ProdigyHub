// Shared reusable workspace widget.
part of '../content_screen.dart';

class _ConsultationWorkspace extends StatefulWidget {
  final AppRole role;
  final String currentName;
  final String course;
  final String instructorName;
  final List<String> students;
  final String? authToken;
  final String? studentId;

  const _ConsultationWorkspace({
    required this.role,
    required this.currentName,
    required this.course,
    required this.instructorName,
    required this.students,
    this.authToken,
    this.studentId,
  });

  @override
  State<_ConsultationWorkspace> createState() => _ConsultationWorkspaceState();
}

class _ConsultationWorkspaceState extends State<_ConsultationWorkspace> {
  final TextEditingController _messageController = TextEditingController();
  String? _selectedContact;
  final Map<String, List<Map<String, String>>> _messages = {};
  bool _loadingMessages = false;
  bool _sendingMessage = false;
  String? _chatError;

  final List<Map<String, dynamic>> _instructorStudents = [];
  bool _loadingContacts = false;
  String? _contactError;
  String? _selectedStudentId;

  List<String> get _contacts => widget.role == AppRole.instructor
      ? _instructorStudents.map((student) => student['name'].toString()).toList()
      : [widget.instructorName];

  @override
  void initState() {
    super.initState();
    if (widget.role == AppRole.instructor) {
      _loadInstructorStudents();
    } else if (widget.role == AppRole.student) {
      _selectedContact = widget.instructorName;
      _loadStudentMessages();
    } else {
      _selectedContact = widget.instructorName;
      _messages[widget.instructorName] = [
        {'sender': 'instructor', 'text': 'Halo! Saya ${widget.instructorName}, instructor ${widget.course}. Silakan kirim pertanyaanmu di sini.'},
      ];
    }
  }

  Future<void> _loadInstructorStudents() async {
    final token = widget.authToken;
    if (token == null || token.isEmpty) {
      if (mounted) setState(() => _contactError = 'Sesi login tidak ditemukan. Silakan login kembali.');
      return;
    }
    setState(() { _loadingContacts = true; _contactError = null; });
    try {
      final raw = await ApiService.getInstructorStudents(token: token);
      final students = raw.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).where((item) => item['id'] != null).toList();
      if (!mounted) return;
      setState(() {
        _instructorStudents
          ..clear()
          ..addAll(students);
        _loadingContacts = false;
        if (_instructorStudents.isNotEmpty) {
          final first = _instructorStudents.first;
          _selectedContact = first['name']?.toString();
          _selectedStudentId = first['id'].toString();
        }
      });
      if (_selectedStudentId != null) await _loadMessages(_selectedStudentId!);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _contactError = error.toString().replaceFirst('Exception: ', '');
        _loadingContacts = false;
      });
    }
  }

  Future<void> _selectInstructorStudent(String name) async {
    final student = _instructorStudents.firstWhere(
      (item) => item['name']?.toString() == name,
      orElse: () => <String, dynamic>{},
    );
    final id = student['id']?.toString();
    if (id == null) return;
    setState(() {
      _selectedContact = name;
      _selectedStudentId = id;
      _chatError = null;
    });
    await _loadMessages(id);
  }

  Future<void> _loadMessages(String studentId) async {
    final token = widget.authToken;
    if (token == null || token.isEmpty) {
      if (mounted) setState(() => _chatError = 'Sesi login tidak ditemukan. Silakan login kembali.');
      return;
    }
    setState(() { _loadingMessages = true; _chatError = null; });
    try {
      final raw = await ApiService.getChatMessages(token: token, studentId: studentId);
      final messages = raw.whereType<Map>().map((item) {
        final senderId = item['sender_id']?.toString();
        return <String, String>{
          'sender': senderId == widget.studentId
              ? (widget.role == AppRole.instructor ? 'instructor' : 'student')
              : (widget.role == AppRole.instructor ? 'student' : 'instructor'),
          'text': (item['body'] ?? '').toString(),
          'created_at': (item['created_at'] ?? '').toString(),
        };
      }).toList();
      if (!mounted) return;
      setState(() {
        _messages[_selectedContact ?? studentId] = messages;
        _loadingMessages = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _chatError = error.toString().replaceFirst('Exception: ', '');
        _loadingMessages = false;
      });
    }
  }

  Future<void> _loadStudentMessages() async {
    final studentId = widget.studentId;
    if (studentId == null || studentId.isEmpty) {
      if (mounted) setState(() => _chatError = 'Identitas Student tidak ditemukan. Silakan login kembali.');
      return;
    }
    await _loadMessages(studentId);
  }

  Future<void> _sendServerMessage() async {
    final text = _messageController.text.trim();
    final token = widget.authToken;
    final studentId = widget.role == AppRole.instructor ? _selectedStudentId : widget.studentId;
    if (text.isEmpty || _sendingMessage) return;
    if (token == null || token.isEmpty || studentId == null || studentId.isEmpty) {
      setState(() => _chatError = 'Sesi atau identitas percakapan tidak ditemukan.');
      return;
    }
    setState(() { _sendingMessage = true; _chatError = null; });
    try {
      await ApiService.sendChatMessage(token: token, studentId: studentId, body: text);
      _messageController.clear();
      await _loadMessages(studentId);
    } catch (error) {
      if (!mounted) return;
      setState(() => _chatError = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _sendingMessage = false);
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _send() {
    if (widget.role == AppRole.student || widget.role == AppRole.instructor) {
      _sendServerMessage();
      return;
    }
    final text = _messageController.text.trim();
    if (text.isEmpty || _selectedContact == null) return;
    setState(() {
      _messages.putIfAbsent(_selectedContact!, () => []).add({
        'sender': 'student',
        'text': text,
      });
      _messageController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final contacts = _contacts;
    final instructorView = widget.role == AppRole.instructor;
    return AppCard(
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: 650,
        child: contacts.isEmpty
            ? Center(child: Padding(
                padding: const EdgeInsets.all(28),
                child: _loadingContacts
                    ? const CircularProgressIndicator()
                    : Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(instructorView ? Icons.mark_chat_unread_outlined : Icons.school_outlined, size: 48, color: AppColors.slate),
                        const SizedBox(height: 12),
                        Text(_contactError ?? (instructorView ? 'Belum ada siswa pada kursus ini' : 'Instructor belum tersedia'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        Text(instructorView
                          ? 'Daftar siswa diambil dari akun yang terdaftar pada kursus Anda.'
                          : 'Instructor kursusmu akan muncul di sini setelah penugasan tersedia.',
                          textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
                        if (instructorView) TextButton(onPressed: _loadInstructorStudents, child: const Text('Muat ulang')),
                      ]),
              ))
            : LayoutBuilder(builder: (context, constraints) {
                final compact = constraints.maxWidth < 650;
                return Row(children: [
                  if (!compact)
                    SizedBox(
                      width: 285,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(instructorView ? 'PESAN MASUK' : 'INSTRUCTOR KURSUS',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.warning, letterSpacing: 1.1, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 5),
                          Text(instructorView ? 'Inbox siswa' : 'Konsultasi pembelajaran',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                          const SizedBox(height: 4),
                          Text(instructorView ? 'Pesan dari siswa yang Anda ajar' : 'Terhubung dengan pengajar ${widget.course}',
                            style: Theme.of(context).textTheme.bodySmall),
                        ])),
                        const Divider(height: 1),
                        Expanded(child: ListView(children: contacts.map((contact) {
                          final selected = _selectedContact == contact;
                          final contactMessages = _messages[contact] ?? [];
                          final last = contactMessages.isNotEmpty ? (contactMessages.last['text'] ?? 'Mulai percakapan') : 'Mulai percakapan';
                          return ListTile(
                            selected: selected,
                            selectedTileColor: AppColors.infoBg,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            leading: CircleAvatar(backgroundColor: AppColors.infoBg,
                              child: Icon(instructorView ? Icons.school_outlined : Icons.music_note, color: AppColors.navy)),
                            title: Text(contact, style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text(last, maxLines: 1, overflow: TextOverflow.ellipsis),
                            onTap: () => instructorView ? _selectInstructorStudent(contact) : setState(() => _selectedContact = contact),
                          );
                        }).toList())),
                      ]),
                    ),
                  if (!compact) const VerticalDivider(width: 1),
                  Expanded(child: Column(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                      child: Row(children: [
                        CircleAvatar(backgroundColor: AppColors.infoBg,
                          child: Icon(instructorView ? Icons.school_outlined : Icons.music_note, color: AppColors.navy)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_selectedContact ?? '', style: const TextStyle(fontWeight: FontWeight.w900)),
                          Text(instructorView ? 'Student · ${widget.course}' : 'Instructor · ${widget.course}',
                            style: Theme.of(context).textTheme.bodySmall),
                        ])),
                        if (widget.role == AppRole.student || widget.role == AppRole.instructor)
                          IconButton(
                            tooltip: 'Muat ulang pesan',
                            onPressed: _loadingMessages ? null : () => widget.role == AppRole.instructor
                                ? (_selectedStudentId == null ? _loadInstructorStudents() : _loadMessages(_selectedStudentId!))
                                : _loadStudentMessages(),
                            icon: const Icon(Icons.refresh_rounded),
                          ),
                        if (compact) PopupMenuButton<String>(
                          icon: const Icon(Icons.people_alt_outlined),
                          onSelected: (value) => setState(() => _selectedContact = value),
                          itemBuilder: (_) => contacts.map((c) => PopupMenuItem(value: c, child: Text(c))).toList(),
                        ),
                      ]),
                    ),
                    const Divider(height: 1),
                    if ((widget.role == AppRole.student || widget.role == AppRole.instructor) && _chatError != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(children: [
                          Expanded(child: Text(_chatError!, style: const TextStyle(color: AppColors.error, fontSize: 12))),
                          TextButton(onPressed: widget.role == AppRole.instructor
                            ? () => _selectedStudentId == null ? _loadInstructorStudents() : _loadMessages(_selectedStudentId!)
                            : _loadStudentMessages, child: const Text('Coba lagi')),
                        ]),
                      ),
                    Expanded(child: _loadingMessages && (widget.role == AppRole.student || widget.role == AppRole.instructor)
                      ? const Center(child: CircularProgressIndicator())
                      : ListView(
                      padding: const EdgeInsets.all(20),
                      children: (_messages[_selectedContact] ?? []).isEmpty
                          ? [const Padding(
                              padding: EdgeInsets.only(top: 24),
                              child: Center(child: Text('Belum ada pesan. Mulai konsultasi dengan mengirim pertanyaan kepada Instructor.')),
                            )]
                          : (_messages[_selectedContact] ?? []).map((message) {
                        final fromInstructor = message['sender'] == 'instructor';
                        final mine = instructorView ? fromInstructor : !fromInstructor;
                        return Align(
                          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 480),
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: mine ? AppColors.navy : AppColors.infoBg,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(17),
                                topRight: const Radius.circular(17),
                                bottomLeft: Radius.circular(mine ? 17 : 4),
                                bottomRight: Radius.circular(mine ? 4 : 17),
                              ),
                            ),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(mine ? (instructorView ? widget.currentName : 'Anda') : (instructorView ? _selectedContact! : widget.instructorName),
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800,
                                  color: mine ? AppColors.gold : AppColors.navy)),
                              const SizedBox(height: 4),
                              Text(message['text'] ?? '', style: TextStyle(color: mine ? Colors.white : AppColors.charcoal)),
                            ]),
                          ),
                        );
                      }).toList(),
                    )),
                    const Divider(height: 1),
                    Padding(padding: const EdgeInsets.all(12), child: Row(children: [
                      IconButton(
                        tooltip: 'Lampirkan rekaman atau materi',
                        onPressed: widget.role == AppRole.student ? null : () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Pengiriman lampiran belum diaktifkan.'))),
                        icon: const Icon(Icons.attach_file_rounded),
                      ),
                      Expanded(child: TextField(
                        controller: _messageController,
                        minLines: 1,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: instructorView ? 'Balas pesan siswa...' : 'Tulis pertanyaan untuk instructor...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onSubmitted: (_) => _send(),
                      )),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _sendingMessage ? null : _send,
                        icon: _sendingMessage
                            ? const SizedBox(width: 16, height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.send_rounded),
                      ),
                    ])),
                  ])),
                ]);
              }),
      ),
    );
  }
}
