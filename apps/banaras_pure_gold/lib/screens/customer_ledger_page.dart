import 'package:flutter/material.dart';

import '../services/plant_sync_service.dart';
import '../state/plant_store.dart';

class CustomerLedgerPage extends StatefulWidget {
  const CustomerLedgerPage({
    super.key,
    required this.store,
    this.organizationId,
    required this.role,
  });
  final PlantStore store;
  final String? organizationId;
  final String role;

  @override
  State<CustomerLedgerPage> createState() => _CustomerLedgerPageState();
}

class _CustomerLedgerPageState extends State<CustomerLedgerPage> {
  final search = TextEditingController();
  bool loading = false;
  String? error;
  List<Map<String, dynamic>> invoices = const [];

  bool get live => widget.organizationId != null &&
      PlantSyncService.isConfigured && widget.store.syncStatus.startsWith('Live');

  bool get canCollect => widget.role == 'owner' ||
      widget.role == 'admin' ||
      widget.role == 'accounts_operator';

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    if (!live) {
      if (mounted) setState(() {
        invoices = widget.store.sales.map((sale) => <String, dynamic>{
          'id': sale.id,
          'invoice_number': sale.id,
          'customer_name': sale.customer,
          'subtotal_paise': sale.totalPaise,
          'discount_paise': sale.discountPaise,
          'total_paise': sale.totalPaise,
          'received_paise': sale.receivedPaise,
          'outstanding_paise': sale.outstandingPaise,
          'payment_status': sale.outstandingPaise == 0 ? 'paid' : 'credit',
          'created_at': sale.createdAt.toIso8601String(),
        }).toList();
      });
      return;
    }
    setState(() { loading = true; error = null; });
    try {
      final rows = await PlantSyncService.loadCustomerLedger(widget.organizationId!);
      if (mounted) setState(() => invoices = rows);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  List<_CustomerSummary> get customers {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final invoice in invoices) {
      final name = (invoice['customer_name']?.toString() ?? 'Walk-in customer').trim();
      (grouped[name.isEmpty ? 'Walk-in customer' : name] ??= []).add(invoice);
    }
    final result = grouped.entries.map((entry) {
      final values = entry.value;
      return _CustomerSummary(
        name: entry.key,
        invoices: values,
        salesPaise: values.fold<int>(0, (sum, row) => sum + ((row['total_paise'] as num?)?.toInt() ?? 0)),
        receivedPaise: values.fold<int>(0, (sum, row) => sum + ((row['received_paise'] as num?)?.toInt() ?? 0)),
        duePaise: values.fold<int>(0, (sum, row) => sum + ((row['outstanding_paise'] as num?)?.toInt() ?? 0)),
      );
    }).toList()
      ..sort((a, b) => b.duePaise.compareTo(a.duePaise));
    final term = search.text.trim().toLowerCase();
    if (term.isEmpty) return result;
    return result.where((item) => item.name.toLowerCase().contains(term)).toList();
  }

  int get totalSales => invoices.fold<int>(0, (sum, row) => sum + ((row['total_paise'] as num?)?.toInt() ?? 0));
  int get totalReceived => invoices.fold<int>(0, (sum, row) => sum + ((row['received_paise'] as num?)?.toInt() ?? 0));
  int get totalDue => invoices.fold<int>(0, (sum, row) => sum + ((row['outstanding_paise'] as num?)?.toInt() ?? 0));

  Future<void> collect(Map<String, dynamic> invoice) async {
    if (!canCollect) return;
    final due = (invoice['outstanding_paise'] as num?)?.toInt() ?? 0;
    if (due <= 0) return;
    final amount = TextEditingController(text: (due / 100).toStringAsFixed(2));
    final note = TextEditingController();
    String mode = 'cash';
    final result = await showDialog<_Collection>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('ग्राहक से वसूली'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(invoice['customer_name']?.toString() ?? 'ग्राहक',
                style: const TextStyle(fontWeight: FontWeight.w900)),
              Text('बिल बाकी: ' + _money(due),
                style: const TextStyle(color: Color(0xFFB94E48), fontSize: 12)),
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'प्राप्त रकम (₹)'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: mode,
                decoration: const InputDecoration(labelText: 'भुगतान माध्यम'),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('नकद')),
                  DropdownMenuItem(value: 'upi', child: Text('UPI')),
                  DropdownMenuItem(value: 'bank', child: Text('बैंक')),
                  DropdownMenuItem(value: 'cheque', child: Text('चेक')),
                  DropdownMenuItem(value: 'other', child: Text('अन्य')),
                ],
                onChanged: (v) { if (v != null) setDialogState(() => mode = v); },
              ),
              TextField(controller: note,
                decoration: const InputDecoration(labelText: 'Reference / टिप्पणी')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द करें')),
            FilledButton(
              onPressed: () {
                final value = double.tryParse(amount.text.trim());
                if (value == null || !value.isFinite || value <= 0 ||
                    (value * 100).round() > due) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('रकम बाकी बकाया से अधिक नहीं हो सकती।')),
                  );
                  return;
                }
                Navigator.pop(dialogContext, _Collection(
                  amountPaise: (value * 100).round(),
                  mode: mode,
                  note: note.text.trim(),
                ));
              },
              child: const Text('वसूली सेव करें'),
            ),
          ],
        ),
      ),
    );
    amount.dispose(); note.dispose();
    if (result == null || !mounted) return;
    try {
      if (live) {
        await PlantSyncService.recordSalePayment(
          saleId: invoice['id'].toString(),
          amountPaise: result.amountPaise,
          paymentMode: result.mode,
          referenceNote: result.note,
          idempotencyKey: 'customer-receipt-' + DateTime.now().microsecondsSinceEpoch.toString(),
        );
      } else {
        widget.store.recordLocalCustomerPayment(
          saleId: invoice['id'].toString(),
          amountPaise: result.amountPaise,
        );
      }
      await refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ग्राहक भुगतान ledger में दर्ज हो गया।')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('वसूली सेव नहीं हुई: ' + e.toString())),
      );
    }
  }

  void openCustomer(_CustomerSummary customer) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => DraggableScrollableSheet(
        initialChildSize: .78,
        minChildSize: .55,
        maxChildSize: .94,
        builder: (context, controller) => Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          decoration: const BoxDecoration(
            color: Color(0xFFFFF9EB),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView(
            controller: controller,
            children: [
              Center(child: Container(width: 42, height: 4,
                decoration: BoxDecoration(color: const Color(0xFFE8DDC6), borderRadius: BorderRadius.circular(5)))),
              const SizedBox(height: 12),
              Text(customer.name, style: const TextStyle(
                color: Color(0xFF073B28), fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              _CustomerTotals(customer: customer),
              const SizedBox(height: 12),
              const Text('बिल और भुगतान इतिहास', style: TextStyle(
                color: Color(0xFF073B28), fontSize: 15, fontWeight: FontWeight.w900)),
              for (final invoice in customer.invoices)
                _InvoiceCard(
                  invoice: invoice,
                  canCollect: canCollect,
                  onCollect: () {
                    Navigator.pop(sheetContext);
                    collect(invoice);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final list = customers;
      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          Row(children: [
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ग्राहक और दुकानदार ledger', style: TextStyle(
                color: Color(0xFF073B28), fontSize: 21, fontWeight: FontWeight.w900)),
              Text('खरीद · वसूली · उधार · बिल इतिहास', style: TextStyle(
                color: Color(0xFF746E61), fontSize: 11)),
            ])),
            IconButton(onPressed: refresh, icon: const Icon(Icons.refresh_rounded)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _CustomerMetric(label: 'कुल बिक्री', value: totalSales, color: const Color(0xFF073B28))),
            const SizedBox(width: 6),
            Expanded(child: _CustomerMetric(label: 'वसूली', value: totalReceived, color: const Color(0xFF0D5638))),
            const SizedBox(width: 6),
            Expanded(child: _CustomerMetric(label: 'बकाया', value: totalDue, color: const Color(0xFFB94E48))),
          ]),
          const SizedBox(height: 10),
          TextField(
            controller: search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: 'ग्राहक या दुकान का नाम खोजें',
              suffixIcon: search.text.isEmpty ? null : IconButton(
                onPressed: () { search.clear(); setState(() {}); },
                icon: const Icon(Icons.close_rounded),
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE8DDC6))),
            ),
          ),
          if (error != null) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(error!, style: const TextStyle(color: Colors.red, fontSize: 11)),
          ),
          if (loading) const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: 8),
          if (list.isEmpty)
            const _CustomerEmpty(text: 'इस खोज में कोई ग्राहक या invoice नहीं मिला।')
          else
            for (final customer in list)
              _CustomerCard(
                customer: customer,
                onTap: () => openCustomer(customer),
              ),
          const SizedBox(height: 8),
          Text(live ? 'Cloud customer ledger · live' : 'Demo · इस डिवाइस के local invoices',
            style: const TextStyle(color: Color(0xFF746E61), fontSize: 10)),
        ],
      );
    },
  );
}

class _CustomerSummary {
  const _CustomerSummary({
    required this.name, required this.invoices,
    required this.salesPaise, required this.receivedPaise, required this.duePaise,
  });
  final String name;
  final List<Map<String, dynamic>> invoices;
  final int salesPaise, receivedPaise, duePaise;
}

class _Collection {
  const _Collection({required this.amountPaise, required this.mode, required this.note});
  final int amountPaise;
  final String mode, note;
}

class _CustomerMetric extends StatelessWidget {
  const _CustomerMetric({required this.label, required this.value, required this.color});
  final String label;
  final int value;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Color(0xFF746E61), fontSize: 10)),
      Text(_money(value), maxLines: 1, overflow: TextOverflow.ellipsis,
        style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w900)),
    ]),
  );
}

class _CustomerTotals extends StatelessWidget {
  const _CustomerTotals({required this.customer});
  final _CustomerSummary customer;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(13)),
    child: Column(children: [
      _CustomerTotalLine(label: 'कुल खरीद / बिल', value: _money(customer.salesPaise)),
      _CustomerTotalLine(label: 'प्राप्त भुगतान', value: _money(customer.receivedPaise), color: const Color(0xFF0D5638)),
      _CustomerTotalLine(label: 'बाकी उधार', value: _money(customer.duePaise), color: const Color(0xFFB94E48)),
    ]),
  );
}

class _CustomerTotalLine extends StatelessWidget {
  const _CustomerTotalLine({required this.label, required this.value, this.color});
  final String label, value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF746E61)))),
      Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: color ?? const Color(0xFF28251E))),
    ]),
  );
}

class _CustomerCard extends StatelessWidget {
  const _CustomerCard({required this.customer, required this.onTap});
  final _CustomerSummary customer;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        const CircleAvatar(backgroundColor: Color(0xFFF8EECF), child: Icon(Icons.storefront_rounded, color: Color(0xFF896414))),
        const SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(customer.name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
          Text(customer.invoices.length.toString() + ' बिल · बिक्री ' + _money(customer.salesPaise),
            style: const TextStyle(fontSize: 10, color: Color(0xFF746E61))),
          Text('वसूली ' + _money(customer.receivedPaise),
            style: const TextStyle(fontSize: 10, color: Color(0xFF0D5638))),
        ])),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(_money(customer.duePaise), style: TextStyle(
            fontSize: 14, fontWeight: FontWeight.w900,
            color: customer.duePaise > 0 ? const Color(0xFFB94E48) : const Color(0xFF0D5638))),
          const Text('बकाया', style: TextStyle(fontSize: 10, color: Color(0xFF746E61))),
        ]),
        const Icon(Icons.chevron_right_rounded, color: Color(0xFF746E61)),
      ]),
    ),
  );
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.invoice, required this.canCollect, required this.onCollect});
  final Map<String, dynamic> invoice;
  final bool canCollect;
  final VoidCallback onCollect;
  @override
  Widget build(BuildContext context) {
    final total = (invoice['total_paise'] as num?)?.toInt() ?? 0;
    final received = (invoice['received_paise'] as num?)?.toInt() ?? 0;
    final due = (invoice['outstanding_paise'] as num?)?.toInt() ?? 0;
    final date = DateTime.tryParse(invoice['created_at']?.toString() ?? '')?.toLocal();
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(invoice['invoice_number']?.toString() ?? invoice['id'].toString(),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900))),
          Text(date == null ? '' : date.toString().substring(0, 10),
            style: const TextStyle(fontSize: 10, color: Color(0xFF746E61))),
        ]),
        const SizedBox(height: 5),
        Row(children: [
          Expanded(child: _InvoiceAmount(label: 'बिल', amount: total)),
          Expanded(child: _InvoiceAmount(label: 'वसूली', amount: received, color: const Color(0xFF0D5638))),
          Expanded(child: _InvoiceAmount(label: 'बाकी', amount: due, color: const Color(0xFFB94E48))),
        ]),
        if (canCollect && due > 0) ...[
          const SizedBox(height: 6),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: onCollect,
            icon: const Icon(Icons.payments_outlined),
            label: const Text('इस बिल की वसूली करें'),
          )),
        ],
      ]),
    );
  }
}

class _InvoiceAmount extends StatelessWidget {
  const _InvoiceAmount({required this.label, required this.amount, this.color});
  final String label;
  final int amount;
  final Color? color;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF746E61))),
    Text(_money(amount), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: color ?? const Color(0xFF28251E))),
  ]);
}

class _CustomerEmpty extends StatelessWidget {
  const _CustomerEmpty({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(13)),
    child: Text(text, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF746E61), fontSize: 12)),
  );
}

String _money(int paise) {
  final whole = (paise / 100).round().abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    buffer.write(whole[i]);
    final remaining = whole.length - i - 1;
    if (remaining > 0 && (remaining == 3 || (remaining > 3 && (remaining - 3) % 2 == 0))) {
      buffer.write(',');
    }
  }
  return (paise < 0 ? '-₹' : '₹') + buffer.toString();
}
