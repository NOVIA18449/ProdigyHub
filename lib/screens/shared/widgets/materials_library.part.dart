// Shared reusable workspace widget.
part of '../content_screen.dart';

class MaterialsLibrary extends StatefulWidget {
  final AppRole role;
  final String course;
  final String? authToken;

  const MaterialsLibrary({
    super.key,
    required this.role,
    required this.course,
    required this.authToken,
  });

  @override
  State<MaterialsLibrary> createState() => _MaterialsLibraryState();
}

class _MaterialsLibraryState extends State<MaterialsLibrary> {
  String _category = 'Semua';
  List<Map<String, String>> _items = [];
  bool _isLoading = false;
  bool _isUploading = false;
  String? _errorMessage;

  bool get _isInstructor => widget.role == AppRole.instructor;

  @override
  void initState() {
    super.initState();
    _loadMaterials();
  }

  Future<void> _loadMaterials() async {
    if (widget.authToken == null || widget.authToken!.isEmpty) {
      setState(() {
        _errorMessage = 'Sesi login tidak ditemukan. Silakan login kembali.';
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final response = await ApiService.getData(
        'materials',
        token: widget.authToken!,
      );

      dynamic rawList = response;
      if (response is Map) {
        rawList = response['data'] ?? response['materials'] ?? [];
      }

      if (rawList is! List) {
        throw Exception('Format data materi dari server tidak sesuai.');
      }

      final loadedItems = rawList.whereType<Map>().map((item) {
        final fileName = (item['original_name'] ?? '').toString();
        final extension = fileName.contains('.')
            ? fileName.split('.').last.toLowerCase()
            : '';
        final type = _typeFromExtension(extension);
        final status = item['status']?.toString() == 'published'
            ? 'Dipublikasikan'
            : 'Draft';

        return <String, String>{
          'id': (item['id'] ?? '').toString(),
          'title': (item['title'] ?? 'Tanpa judul').toString(),
          'description': (item['description'] ?? '').toString(),
          'type': type,
          'course': widget.course,
          'file': fileName,
          'status': status,
        };
      }).toList();

      if (!mounted) return;
      setState(() {
        _items = loadedItems;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  String _typeFromExtension(String extension) {
    if (['mp4'].contains(extension)) return 'Video';
    if (['mp3', 'wav'].contains(extension)) return 'Audio';
    if (['pdf', 'doc', 'docx', 'ppt', 'pptx'].contains(extension)) {
      return 'PDF';
    }
    if (['jpg', 'jpeg', 'png'].contains(extension)) return 'Gambar';
    return 'Materi';
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((material) {
      final categoryMatches =
          _category == 'Semua' || material['type'] == _category;
      final statusMatches = _isInstructor ||
          material['status'] == 'Dipublikasikan';
      return categoryMatches && statusMatches;
    }).toList();

    final publishedCount = _items
        .where((material) => material['status'] == 'Dipublikasikan')
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'LEARNING LIBRARY',
                      style: TextStyle(
                        color: AppColors.warning,
                        fontSize: 11,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      _isInstructor
                          ? 'Kelola sumber belajar akademi.'
                          : 'Materi untuk setiap langkah musikalmu.',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${filtered.length} materi ditampilkan · $publishedCount dipublikasikan',
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: AppColors.slate),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.library_music_rounded,
                size: 48,
                color: AppColors.navy,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_isInstructor)
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _isUploading ? null : _editMaterial,
              icon: const Icon(Icons.add),
              label: const Text('Upload materi'),
            ),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['Semua', 'Video', 'PDF', 'Audio', 'Gambar', 'Materi']
              .map(
                (category) => ChoiceChip(
                  label: Text(category),
                  selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 14),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(28),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(_errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _loadMaterials,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Coba lagi'),
                ),
              ],
            ),
          )
        else if (filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Belum ada materi pada kategori ini.')),
          )
        else
          ...filtered.map((material) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _showMaterialDetails(material),
                child: AppCard(
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 58,
                        decoration: BoxDecoration(
                          color: _typeColor(material['type']!)
                              .withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          _typeIcon(material['type']!),
                          color: _typeColor(material['type']!),
                          size: 27,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              material['title']!,
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              material['description']!.isEmpty
                                  ? material['file']!
                                  : material['description']!,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 7,
                              children: [
                                Text(
                                  material['type']!,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                                StatusBadge(material['status']!),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (_isInstructor)
                        PopupMenuButton<String>(
                          tooltip: 'Aksi materi',
                          onSelected: (action) {
                            if (action == 'edit') {
                              _editExistingMaterial(material);
                            } else if (action == 'toggle') {
                              _updateMaterialStatus(material);
                            } else if (action == 'delete') {
                              _deleteMaterial(material);
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.edit_outlined),
                                title: Text('Edit materi'),
                              ),
                            ),
                            PopupMenuItem(
                              value: 'toggle',
                              child: ListTile(
                                dense: true,
                                leading: Icon(
                                  material['status'] == 'Dipublikasikan'
                                      ? Icons.unpublished_outlined
                                      : Icons.publish_outlined,
                                ),
                                title: Text(
                                  material['status'] == 'Dipublikasikan'
                                      ? 'Jadikan Draft'
                                      : 'Publikasikan',
                                ),
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                dense: true,
                                leading: Icon(Icons.delete_outline, color: Colors.red),
                                title: Text('Hapus materi'),
                              ),
                            ),
                          ],
                        )
                      else
                        const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  void _showMaterialDetails(Map<String, String> material) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(material['title'] ?? 'Detail materi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Deskripsi: ${material['description']!.isEmpty ? '-' : material['description']}'),
            const SizedBox(height: 8),
            Text('File: ${material['file']!.isEmpty ? '-' : material['file']}'),
            const SizedBox(height: 8),
            Text('Jenis: ${material['type']}'),
            const SizedBox(height: 8),
            Text('Status: ${material['status']}'),
            const SizedBox(height: 12),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _updateMaterialStatus(Map<String, String> material) async {
    final id = int.tryParse(material['id'] ?? '');
    final token = widget.authToken;
    if (id == null || token == null || token.isEmpty) return;
    final currentlyPublished = material['status'] == 'Dipublikasikan';
    try {
      await ApiService.updateMaterial(
        token: token,
        materialId: id,
        body: {'status': currentlyPublished ? 'draft' : 'published'},
      );
      await _loadMaterials();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(currentlyPublished
            ? 'Materi dipindahkan ke Draft.'
            : 'Materi berhasil dipublikasikan.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengubah status: ${error.toString().replaceFirst('Exception: ', '')}')),
      );
    }
  }

  Future<void> _editExistingMaterial(Map<String, String> material) async {
    final id = int.tryParse(material['id'] ?? '');
    final token = widget.authToken;
    if (id == null || token == null || token.isEmpty) return;
    final titleController = TextEditingController(text: material['title'] ?? '');
    final descriptionController = TextEditingController(text: material['description'] ?? '');
    String status = material['status'] == 'Dipublikasikan' ? 'published' : 'draft';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Edit materi'),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Judul materi')),
              const SizedBox(height: 10),
              TextField(controller: descriptionController, maxLines: 3, decoration: const InputDecoration(labelText: 'Deskripsi')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: const [
                  DropdownMenuItem(value: 'draft', child: Text('Draft')),
                  DropdownMenuItem(value: 'published', child: Text('Dipublikasikan')),
                ],
                onChanged: (value) { if (value != null) setDialogState(() => status = value); },
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );
    if (confirmed == true && titleController.text.trim().isNotEmpty) {
      try {
        await ApiService.updateMaterial(
          token: token,
          materialId: id,
          body: {
            'title': titleController.text.trim(),
            'description': descriptionController.text.trim(),
            'status': status,
          },
        );
        await _loadMaterials();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Materi berhasil diperbarui.')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memperbarui materi: ${error.toString().replaceFirst('Exception: ', '')}')));
      }
    }
    titleController.dispose();
    descriptionController.dispose();
  }

  Future<void> _deleteMaterial(Map<String, String> material) async {
    final id = int.tryParse(material['id'] ?? '');
    final token = widget.authToken;
    if (id == null || token == null || token.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus materi?'),
        content: Text('Materi "${material['title']}" akan dihapus secara permanen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService.deleteMaterial(token: token, materialId: id);
      await _loadMaterials();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Materi berhasil dihapus.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus materi: ${error.toString().replaceFirst('Exception: ', '')}')));
    }
  }

  Future<void> _editMaterial() async {
    if (!_isInstructor) return;

    if (widget.authToken == null || widget.authToken!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi login tidak ditemukan.')),
      );
      return;
    }

    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    PlatformFile? selectedFile;
    String status = 'draft';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Upload materi baru'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Judul materi',
                      hintText: 'Masukkan judul materi',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi',
                      hintText: 'Deskripsi materi (opsional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration:
                        const InputDecoration(labelText: 'Status publikasi'),
                    items: const [
                      DropdownMenuItem(
                        value: 'draft',
                        child: Text('Draft'),
                      ),
                      DropdownMenuItem(
                        value: 'published',
                        child: Text('Dipublikasikan'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => status = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final result = await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: [
                          'pdf',
                          'doc',
                          'docx',
                          'ppt',
                          'pptx',
                          'jpg',
                          'jpeg',
                          'png',
                          'mp3',
                          'wav',
                          'mp4',
                        ],
                        withData: true,
                      );

                      if (result != null && result.files.isNotEmpty) {
                        setDialogState(
                          () => selectedFile = result.files.single,
                        );
                      }
                    },
                    icon: const Icon(Icons.attach_file),
                    label: Text(
                      selectedFile == null
                          ? 'Pilih file materi'
                          : selectedFile!.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Format: PDF, DOC, DOCX, PPT, PPTX, JPG, PNG, MP3, WAV, MP4. Maksimal 50 MB.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _isUploading
                  ? null
                  : () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: _isUploading
                  ? null
                  : () async {
                      if (titleController.text.trim().isEmpty ||
                          selectedFile == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Judul dan file materi wajib diisi.'),
                          ),
                        );
                        return;
                      }

                      if (selectedFile!.size > 50 * 1024 * 1024) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Ukuran file maksimal 50 MB.'),
                          ),
                        );
                        return;
                      }

                      final fileBytes = selectedFile!.bytes;
                      if (fileBytes == null || fileBytes.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'File tidak dapat dibaca. Silakan pilih ulang file.',
                            ),
                          ),
                        );
                        return;
                      }

                      setState(() => _isUploading = true);
                      setDialogState(() {});
                      try {
                        await ApiService.uploadMaterial(
                          token: widget.authToken!,
                          title: titleController.text.trim(),
                          description: descriptionController.text.trim(),
                          status: status,
                          fileBytes: fileBytes,
                          fileName: selectedFile!.name,
                        );

                        if (!mounted || !dialogContext.mounted) return;
                        Navigator.pop(dialogContext);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Materi berhasil diunggah.'),
                          ),
                        );
                        await _loadMaterials();
                      } catch (error) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Gagal mengunggah materi: ${error.toString().replaceFirst('Exception: ', '')}',
                            ),
                          ),
                        );
                      } finally {
                        if (mounted) {
                          setState(() => _isUploading = false);
                        }
                      }
                    },
              child: _isUploading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Upload'),
            ),
          ],
        ),
      ),
    );

    titleController.dispose();
    descriptionController.dispose();
  }

  Color _typeColor(String type) => switch (type) {
        'PDF' => AppColors.error,
        'Video' => AppColors.info,
        'Audio' => AppColors.success,
        'Gambar' => AppColors.warning,
        _ => AppColors.warning,
      };

  IconData _typeIcon(String type) => switch (type) {
        'PDF' => Icons.picture_as_pdf_outlined,
        'Video' => Icons.play_circle_outline,
        'Audio' => Icons.headphones_rounded,
        'Gambar' => Icons.image_outlined,
        _ => Icons.library_books_outlined,
      };
}
