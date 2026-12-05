// Shared reusable workspace widget.
part of '../content_screen.dart';

class _InvoicesWorkspace extends StatefulWidget {
  final AppRole role;
  final String? token;
  final String courseName;
  final String searchQuery;

  const _InvoicesWorkspace({
    required this.role,
    required this.token,
    required this.courseName,
    required this.searchQuery,
  });

  @override
  State<_InvoicesWorkspace> createState() => _InvoicesWorkspaceState();
}

class _InvoicesWorkspaceState extends State<_InvoicesWorkspace> {
  late Future<List<Map<String, dynamic>>> _future;
  bool _paying = false;

  bool get _isParent => widget.role == AppRole.parent;

  @override
  void initState() {
    super.initState();
    _future = _loadInvoices();
  }

  Future<List<Map<String, dynamic>>> _loadInvoices() async {
    final token = widget.token;
    if (token == null || token.isEmpty) {
      throw Exception('Sesi login tidak tersedia. Silakan login kembali.');
    }
    final response = await ApiService.getInvoices(token: token);
    final list = response is List
        ? response
        : response is Map && response['data'] is List
            ? response['data'] as List
            : <dynamic>[];
    return list
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> _refresh() async {
    setState(() => _future = _loadInvoices());
    await _future;
  }

  int _asInt(dynamic value) => value is num
      ? value.toInt()
      : int.tryParse(value?.toString() ?? '') ?? 0;

  String _rupiah(dynamic value) {
    final digits = _asInt(value).toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      buffer.write(digits[i]);
      final remaining = digits.length - i - 1;
      if (remaining > 0 && remaining % 3 == 0) buffer.write('.');
    }
    return 'Rp ${buffer.toString()}';
  }

  String _status(dynamic value) => switch (value?.toString()) {
        'paid' => 'Lunas',
        'overdue' => 'Terlambat',
        _ => 'Menunggu',
      };

  String _date(dynamic value) {
    if (value == null) return '-';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  Future<void> _pay(Map<String, dynamic> invoice) async {
    final id = _asInt(invoice['id']);
    if (id <= 0 || widget.token == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi pembayaran'),
        content: Text(
          'Lanjutkan simulasi pembayaran ${invoice['invoice_number'] ?? 'invoice'} sebesar ${_rupiah(invoice['amount'])}?\n\nIni adalah pembayaran simulasi, bukan transaksi uang sungguhan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _paying = true);
    try {
      await ApiService.simulateInvoicePayment(
        token: widget.token!,
        invoiceId: id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pembayaran simulasi berhasil. Status invoice diperbarui.')),
      );
      await _refresh();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pembayaran gagal: ${error.toString().replaceFirst('Exception: ', '')}')),
      );
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AppCard(child: Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: CircularProgressIndicator()),
          ));
        }
        if (snapshot.hasError) {
          return AppCard(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Data pembayaran gagal dimuat', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(snapshot.error.toString().replaceFirst('Exception: ', '')),
              const SizedBox(height: 10),
              Align(alignment: Alignment.centerRight,
                child: TextButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Coba lagi'))),
            ],
          ));
        }

        final invoices = snapshot.data ?? [];
        final filtered = invoices.where((invoice) {
          final student = invoice['student'] is Map
              ? (invoice['student']['name'] ?? '').toString() : '';
          final query = '${invoice['invoice_number'] ?? ''} $student ${invoice['period'] ?? ''} ${invoice['status'] ?? ''}'.toLowerCase();
          return query.contains(widget.searchQuery.toLowerCase());
        }).toList();
        final pending = invoices.where((item) => item['status']?.toString() != 'paid').toList();
        final paid = invoices.where((item) => item['status']?.toString() == 'paid').toList();
        final total = invoices.fold<int>(0, (sum, item) => sum + _asInt(item['amount']));
        final paidTotal = paid.fold<int>(0, (sum, item) => sum + _asInt(item['amount']));
        final title = _isParent ? 'Pembayaran anak' : 'Pembayaran kursus ${widget.courseName}';

        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppColors.navy, AppColors.navySecondary]),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_isParent ? 'FAMILY BILLING' : 'FINANCE & BILLING',
                style: const TextStyle(color: AppColors.gold, fontSize: 10, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(_isParent
                  ? 'Tagihan dan riwayat pembayaran anak yang terhubung.'
                  : 'Daftar invoice siswa pada kursus yang Anda ajar.',
                style: const TextStyle(color: Color(0xFFD5DCE7))),
              const SizedBox(height: 14),
              Text('${invoices.length} invoice · ${pending.length} belum lunas',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, constraints) {
            final columns = constraints.maxWidth > 650 ? 3 : 1;
            return GridView.count(
              crossAxisCount: columns,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: columns == 1 ? 4.0 : 1.65,
              children: [
                _stat(context, 'Total tagihan', _rupiah(total), Icons.receipt_long_outlined),
                _stat(context, 'Sudah dibayar', _rupiah(paidTotal), Icons.check_circle_outline),
                _stat(context, 'Belum lunas', '${pending.length} invoice', Icons.schedule_outlined),
              ],
            );
          }),
          const SizedBox(height: 18),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Daftar invoice', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            IconButton(onPressed: _refresh, tooltip: 'Muat ulang', icon: const Icon(Icons.refresh)),
          ]),
          if (filtered.isEmpty)
            const AppCard(child: Text('Belum ada data invoice yang sesuai.'))
          else
            ...filtered.map((invoice) {
              final student = invoice['student'] is Map
                  ? (invoice['student']['name'] ?? 'Siswa').toString() : 'Siswa';
              final course = invoice['course'] is Map
                  ? (invoice['course']['name'] ?? widget.courseName).toString() : widget.courseName;
              final status = _status(invoice['status']);
              final payments = invoice['payments'] is List
                  ? (invoice['payments'] as List).whereType<Map>().toList() : <Map>[];
              return Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text((invoice['invoice_number'] ?? 'Invoice').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w800))),
                    StatusBadge(status),
                  ]),
                  const SizedBox(height: 10),
                  if (!_isParent) Text(student, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('$course · ${invoice['period'] ?? '-'}', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  Text(_rupiah(invoice['amount']), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text('Jatuh tempo: ${_date(invoice['due_date'])}', style: Theme.of(context).textTheme.bodySmall),
                  if (invoice['paid_at'] != null) Text('Dibayar: ${_date(invoice['paid_at'])}', style: Theme.of(context).textTheme.bodySmall),
                  if (_isParent && status != 'Lunas') ...[
                    const SizedBox(height: 12),
                    SizedBox(width: double.infinity, child: FilledButton.icon(
                      onPressed: _paying ? null : () => _pay(invoice),
                      icon: _paying ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.lock_outline),
                      label: const Text('Bayar tagihan (simulasi)'),
                    )),
                  ],
                  if (payments.isNotEmpty) ...[
                    const Divider(height: 22),
                    const Text('Riwayat transaksi', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    ...payments.map((payment) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('${payment['method'] ?? 'Pembayaran'} · ${_rupiah(payment['amount'])} · ${_date(payment['paid_at'])}'),
                    )),
                  ],
                ])),
              );
            }),
          const SizedBox(height: 8),
          AppCard(child: Text(_isParent
              ? 'Catatan: tombol pembayaran saat ini menjalankan simulasi di backend. Ini belum memproses uang sungguhan melalui payment gateway.'
              : 'Data invoice berasal dari akun Parent dan diperbarui di sini setelah Parent menyelesaikan pembayaran simulasi.',
            style: Theme.of(context).textTheme.bodySmall)),
        ]);
      },
    );
  }

  Widget _stat(BuildContext context, String label, String value, IconData icon) => AppCard(
    child: Row(children: [
      Icon(icon, color: AppColors.navy, size: 24),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
      ])),
    ]),
  );
}
