import 'package:flutter/material.dart';

import '../domain/plant_ledger.dart';
import '../services/plant_sync_service.dart';
import '../state/plant_store.dart';

class SupplierPurchasePage extends StatefulWidget {
  const SupplierPurchasePage({
    super.key,
    required this.store,
    this.organizationId,
    required this.role,
  });

  final PlantStore store;
  final String? organizationId;
  final String role;

  @override
  State<SupplierPurchasePage> createState() => _SupplierPurchasePageState();
}

class _SupplierPurchasePageState extends State<SupplierPurchasePage> {
  int tab = 0;
  bool loading = false;
  String? error;
  List<Map<String, dynamic>> suppliers = [];
  List<Map<String, dynamic>> purchases = [];
  final List<_PurchaseLineDraft> draftLines = [];
  String? selectedSupplierId;
  final invoiceNumber = TextEditingController();
  final discount = TextEditingController(text: '0');
  final paid = TextEditingController(text: '0');
  Product? selectedProduct;
  final quantity = TextEditingController();
  final unitCost = TextEditingController();

  bool get live => widget.organizationId != null &&
      PlantSyncService.isConfigured &&
      widget.store.syncStatus.startsWith('Live');

  bool get canEdit => widget.role == 'owner' ||
      widget.role == 'admin' ||
      widget.role == 'accounts_operator' ||
      widget.role == 'store_operator';

  bool get canPay => widget.role == 'owner' ||
      widget.role == 'admin' ||
      widget.role == 'accounts_operator';

  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    invoiceNumber.dispose();
    discount.dispose();
    paid.dispose();
    quantity.dispose();
    unitCost.dispose();
    super.dispose();
  }

  Future<void> refresh() async {
    if (!live) {
      if (mounted) {
        setState(() {
          suppliers = widget.store.localSuppliers;
          purchases = widget.store.localPurchases;
          error = null;
        });
      }
      return;
    }
    setState(() { loading = true; error = null; });
    try {
      final values = await Future.wait([
        PlantSyncService.loadSuppliers(widget.organizationId!),
        PlantSyncService.loadPurchases(widget.organizationId!),
      ]);
      if (!mounted) return;
      setState(() {
        suppliers = values[0];
        purchases = values[1];
        if (selectedSupplierId != null &&
            !suppliers.any((item) => item['id'].toString() == selectedSupplierId)) {
          selectedSupplierId = null;
        }
      });
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  int get draftSubtotalPaise => draftLines.fold<int>(
    0,
    (sum, line) => sum + line.amountPaise,
  );

  int get draftDiscountPaise =>
      ((double.tryParse(discount.text.trim()) ?? 0) * 100).round();

  int get draftTotalPaise => draftSubtotalPaise - draftDiscountPaise;

  int get draftPaidPaise =>
      ((double.tryParse(paid.text.trim()) ?? 0) * 100).round();

  int get totalSupplierDuePaise => purchases.fold<int>(
    0,
    (sum, purchase) =>
        sum + ((purchase['outstanding_paise'] as num?)?.toInt() ?? 0),
  );

  Future<void> addSupplier() async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final address = TextEditingController();
    final gstin = TextEditingController();
    final result = await showDialog<_SupplierDraft>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('नया सप्लायर जोड़ें'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'सप्लायर / फर्म का नाम')),
              TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'मोबाइल नंबर')),
              TextField(controller: address, minLines: 2, maxLines: 3, decoration: const InputDecoration(labelText: 'पता')),
              TextField(controller: gstin, decoration: const InputDecoration(labelText: 'GSTIN (वैकल्पिक)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द करें')),
          FilledButton(
            onPressed: () {
              if (name.text.trim().length < 2) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('सप्लायर का नाम लिखें।')),
                );
                return;
              }
              Navigator.pop(dialogContext, _SupplierDraft(
                name: name.text.trim(),
                phone: phone.text.trim(),
                address: address.text.trim(),
                gstin: gstin.text.trim(),
              ));
            },
            child: const Text('सप्लायर सेव करें'),
          ),
        ],
      ),
    );
    name.dispose(); phone.dispose(); address.dispose(); gstin.dispose();
    if (result == null || !mounted) return;
    try {
      Map<String, dynamic> created;
      if (live) {
        created = await PlantSyncService.createSupplier(
          name: result.name,
          phone: result.phone,
          address: result.address,
          gstin: result.gstin,
        );
        await refresh();
      } else {
        created = widget.store.addLocalSupplier(
          name: result.name,
          phone: result.phone,
          address: result.address,
          gstin: result.gstin,
        );
        await refresh();
      }
      if (!mounted) return;
      setState(() {
        selectedSupplierId = created['supplier_id']?.toString() ??
            created['id']?.toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.name + ' सप्लायर में जोड़ दिया गया।')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('सप्लायर सेव नहीं हुआ: ' + e.toString())),
      );
    }
  }

  void addDraftLine() {
    final product = selectedProduct;
    final qty = double.tryParse(quantity.text.trim());
    final cost = double.tryParse(unitCost.text.trim());
    if (product == null || qty == null || !qty.isFinite || qty <= 0 ||
        cost == null || !cost.isFinite || cost < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('आइटम, मात्रा और खरीद दर सही भरें।')),
      );
      return;
    }
    if (product.stockUnit != product.unit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            product.name + ' की stock unit और purchase unit अलग हैं। अलग SKU/assembly unit बनाएं।',
          ),
        ),
      );
      return;
    }
    setState(() {
      draftLines.add(_PurchaseLineDraft(
        product: product,
        quantity: qty,
        unitCostPaise: (cost * 100).round(),
      ));
      selectedProduct = null;
      quantity.clear();
      unitCost.clear();
    });
  }

  Future<void> postPurchase() async {
    if (!canEdit) return;
    if (selectedSupplierId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('पहले सप्लायर चुनें।')),
      );
      return;
    }
    if (draftLines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('कम से कम एक purchase item जोड़ें।')),
      );
      return;
    }
    final discountPaise = draftDiscountPaise;
    final paidPaise = draftPaidPaise;
    if (discountPaise < 0 || discountPaise > draftSubtotalPaise ||
        paidPaise < 0 || paidPaise > draftTotalPaise || draftTotalPaise <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('छूट और भुगतान कुल खरीद रकम के भीतर रखें।')),
      );
      return;
    }
    final supplier = suppliers.firstWhere(
      (item) => item['id'].toString() == selectedSupplierId,
    );
    setState(() { loading = true; error = null; });
    try {
      final lines = draftLines.map((line) => {
        'product_sku': line.product.id,
        'quantity': line.quantity,
        'unit_cost_paise': line.unitCostPaise,
        'unit': line.product.stockUnit,
      }).toList(growable: false);
      if (live) {
        await PlantSyncService.postPurchase(
          supplierId: selectedSupplierId!,
          supplierInvoiceNo: invoiceNumber.text.trim(),
          purchaseDate: DateTime.now(),
          discountPaise: discountPaise,
          paidPaise: paidPaise,
          lines: lines,
          idempotencyKey: 'purchase-' + DateTime.now().microsecondsSinceEpoch.toString(),
        );
        widget.store.replaceRemoteProducts(
          await PlantSyncService.loadProducts(widget.organizationId!),
        );
      } else {
        widget.store.addLocalPurchase(
          supplierId: selectedSupplierId!,
          supplierName: supplier['name'].toString(),
          supplierInvoiceNo: invoiceNumber.text.trim(),
          purchaseDate: DateTime.now(),
          discountPaise: discountPaise,
          paidPaise: paidPaise,
          lines: lines,
        );
      }
      if (!mounted) return;
      setState(() {
        draftLines.clear();
        invoiceNumber.clear();
        discount.text = '0';
        paid.text = '0';
        tab = 1;
      });
      await refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('खरीद दर्ज · स्टॉक inward और सप्लायर बकाया अपडेट हुआ।')),
      );
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> paySupplier(Map<String, dynamic> purchase) async {
    if (!canPay) return;
    final due = (purchase['outstanding_paise'] as num?)?.toInt() ?? 0;
    final amount = TextEditingController(text: (due / 100).toStringAsFixed(2));
    final reference = TextEditingController();
    String mode = 'cash';
    final result = await showDialog<_SupplierPaymentDraft>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('सप्लायर भुगतान दर्ज करें'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(purchase['supplier_name']?.toString() ?? 'सप्लायर'),
              Text('बाकी: ' + _money(due), style: const TextStyle(color: Color(0xFFB94E48), fontWeight: FontWeight.w800)),
              TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'भुगतान राशि (₹)')),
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
              TextField(controller: reference, decoration: const InputDecoration(labelText: 'Reference / टिप्पणी')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द करें')),
            FilledButton(
              onPressed: () {
                final parsed = double.tryParse(amount.text.trim());
                if (parsed == null || !parsed.isFinite || parsed <= 0 ||
                    (parsed * 100).round() > due) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('भुगतान राशि बकाया से अधिक नहीं हो सकती।')),
                  );
                  return;
                }
                Navigator.pop(dialogContext, _SupplierPaymentDraft(
                  amountPaise: (parsed * 100).round(),
                  mode: mode,
                  reference: reference.text.trim(),
                ));
              },
              child: const Text('भुगतान सेव करें'),
            ),
          ],
        ),
      ),
    );
    amount.dispose(); reference.dispose();
    if (result == null || !mounted) return;
    try {
      if (live) {
        await PlantSyncService.recordSupplierPayment(
          purchaseId: purchase['id'].toString(),
          amountPaise: result.amountPaise,
          paymentMode: result.mode,
          referenceNote: result.reference,
          idempotencyKey: 'supplier-payment-' + DateTime.now().microsecondsSinceEpoch.toString(),
        );
      } else {
        widget.store.recordLocalSupplierPayment(
          purchaseId: purchase['id'].toString(),
          amountPaise: result.amountPaise,
          mode: result.mode,
          reference: result.reference,
        );
      }
      await refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('भुगतान सेव नहीं हुआ: ' + e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final currentSuppliers = live ? suppliers : widget.store.localSuppliers;
      final currentPurchases = live ? purchases : widget.store.localPurchases;
      final payable = currentPurchases.fold<int>(
        0,
        (sum, item) => sum + ((item['outstanding_paise'] as num?)?.toInt() ?? 0),
      );
      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('सप्लायर और खरीद', style: TextStyle(
                      color: Color(0xFF073B28), fontSize: 22, fontWeight: FontWeight.w900)),
                    Text('Purchase · Inward Stock · Payables', style: TextStyle(
                      color: Color(0xFF746E61), fontSize: 11)),
                  ],
                ),
              ),
              IconButton(onPressed: refresh, icon: const Icon(Icons.refresh_rounded)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _PurchaseMetric(
                label: 'सप्लायर',
                value: currentSuppliers.length.toString(),
                icon: Icons.local_shipping_outlined,
                color: const Color(0xFF0D5638),
              )),
              const SizedBox(width: 8),
              Expanded(child: _PurchaseMetric(
                label: 'कुल देना है',
                value: _money(payable),
                icon: Icons.account_balance_wallet_outlined,
                color: const Color(0xFFB94E48),
              )),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 0, label: Text('सप्लायर')),
              ButtonSegment(value: 1, label: Text('खरीद / बकाया')),
              ButtonSegment(value: 2, label: Text('नई खरीद')),
            ],
            selected: {tab},
            onSelectionChanged: (v) => setState(() => tab = v.first),
          ),
          const SizedBox(height: 12),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(error!, style: const TextStyle(color: Colors.red, fontSize: 11)),
            ),
          if (loading)
            const LinearProgressIndicator(minHeight: 2),
          if (tab == 0) ...[
            if (canEdit)
              FilledButton.icon(
                onPressed: addSupplier,
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: const Text('नया सप्लायर जोड़ें'),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0D5638), foregroundColor: Colors.white),
              ),
            if (currentSuppliers.isEmpty)
              const _PurchaseEmpty(text: 'अभी कोई सप्लायर दर्ज नहीं है।'),
            for (final supplier in currentSuppliers)
              _SupplierCard(supplier: supplier),
          ],
          if (tab == 1) ...[
            if (currentPurchases.isEmpty)
              const _PurchaseEmpty(text: 'अभी कोई purchase invoice दर्ज नहीं है।'),
            for (final purchase in currentPurchases)
              _PurchaseCard(
                purchase: purchase,
                onPay: (canPay && ((purchase['outstanding_paise'] as num?)?.toInt() ?? 0) > 0)
                    ? () => paySupplier(purchase)
                    : null,
              ),
          ],
          if (tab == 2) ...[
            if (!canEdit)
              const _PurchaseEmpty(text: 'आपके role को purchase entry की अनुमति नहीं है।'),
            if (canEdit) ...[
              if (currentSuppliers.isEmpty)
                const _PurchaseEmpty(text: 'पहले Supplier tab में सप्लायर जोड़ें।')
              else ...[
                DropdownButtonFormField<String>(
                  value: selectedSupplierId,
                  decoration: const InputDecoration(labelText: 'सप्लायर चुनें'),
                  items: currentSuppliers.map((item) => DropdownMenuItem(
                    value: item['id'].toString(),
                    child: Text(item['name'].toString(), overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (v) => setState(() => selectedSupplierId = v),
                ),
                TextField(
                  controller: invoiceNumber,
                  decoration: const InputDecoration(labelText: 'Supplier Invoice No. (वैकल्पिक)'),
                ),
                const SizedBox(height: 12),
                const Text('खरीदी गई सामग्री', style: TextStyle(
                  color: Color(0xFF073B28), fontSize: 15, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                DropdownButtonFormField<Product>(
                  value: selectedProduct,
                  decoration: const InputDecoration(labelText: 'Product / Stock SKU'),
                  items: widget.store.products.map((product) => DropdownMenuItem(
                    value: product,
                    child: Text(product.name + ' · ' + product.stockUnit,
                      overflow: TextOverflow.ellipsis),
                  )).toList(),
                  onChanged: (v) => setState(() => selectedProduct = v),
                ),
                Row(
                  children: [
                    Expanded(child: TextField(
                      controller: quantity,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'मात्रा'),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(
                      controller: unitCost,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'खरीद दर ₹ / unit'),
                    )),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: addDraftLine,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('आइटम खरीद में जोड़ें'),
                ),
                for (var i = 0; i < draftLines.length; i++)
                  _DraftPurchaseLine(
                    line: draftLines[i],
                    onRemove: () => setState(() => draftLines.removeAt(i)),
                  ),
                const Divider(height: 22),
                TextField(
                  controller: discount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Purchase discount (₹)'),
                  onChanged: (_) => setState(() {}),
                ),
                TextField(
                  controller: paid,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'आज कितना भुगतान किया (₹)'),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                _PurchaseSummary(
                  subtotal: draftSubtotalPaise,
                  discount: draftDiscountPaise,
                  paid: draftPaidPaise,
                  due: draftTotalPaise - draftPaidPaise,
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: loading ? null : postPurchase,
                  icon: const Icon(Icons.inventory_2_rounded),
                  label: const Text('खरीद पोस्ट करें और स्टॉक बढ़ाएँ'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0D5638),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              ],
            ],
          ],
          const SizedBox(height: 10),
          Text(
            live ? 'Cloud purchase ledger · live workspace' : 'Demo · इस डिवाइस का local purchase record',
            style: const TextStyle(color: Color(0xFF746E61), fontSize: 10),
          ),
        ],
      );
    },
  );
}

class _SupplierDraft {
  const _SupplierDraft({required this.name, required this.phone, required this.address, required this.gstin});
  final String name, phone, address, gstin;
}

class _SupplierPaymentDraft {
  const _SupplierPaymentDraft({required this.amountPaise, required this.mode, required this.reference});
  final int amountPaise;
  final String mode, reference;
}

class _PurchaseLineDraft {
  const _PurchaseLineDraft({required this.product, required this.quantity, required this.unitCostPaise});
  final Product product;
  final double quantity;
  final int unitCostPaise;
  int get amountPaise => (quantity * unitCostPaise).round();
}

class _PurchaseMetric extends StatelessWidget {
  const _PurchaseMetric({required this.label, required this.value, required this.icon, required this.color});
  final String label, value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      Icon(icon, color: color, size: 22),
      const SizedBox(width: 8),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Color(0xFF746E61), fontSize: 11)),
        Text(value, style: TextStyle(color: color, fontSize: 17, fontWeight: FontWeight.w900), overflow: TextOverflow.ellipsis),
      ])),
    ]),
  );
}

class _SupplierCard extends StatelessWidget {
  const _SupplierCard({required this.supplier});
  final Map<String, dynamic> supplier;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      const CircleAvatar(backgroundColor: Color(0xFFE7F2E9), child: Icon(Icons.local_shipping_outlined, color: Color(0xFF0D5638))),
      const SizedBox(width: 9),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(supplier['name']?.toString() ?? 'Supplier', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
        Text(supplier['phone']?.toString() ?? '', style: const TextStyle(color: Color(0xFF746E61), fontSize: 11)),
        if ((supplier['address']?.toString() ?? '').isNotEmpty)
          Text(supplier['address'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF746E61), fontSize: 10)),
        if ((supplier['gstin']?.toString() ?? '').isNotEmpty)
          Text('GSTIN ' + supplier['gstin'].toString(), style: const TextStyle(color: Color(0xFF746E61), fontSize: 10)),
      ])),
    ]),
  );
}

class _PurchaseCard extends StatelessWidget {
  const _PurchaseCard({required this.purchase, required this.onPay});
  final Map<String, dynamic> purchase;
  final VoidCallback? onPay;

  @override
  Widget build(BuildContext context) {
    final total = (purchase['total_paise'] as num?)?.toInt() ?? 0;
    final paid = (purchase['paid_paise'] as num?)?.toInt() ?? 0;
    final due = (purchase['outstanding_paise'] as num?)?.toInt() ?? 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(purchase['supplier_name']?.toString() ?? 'Supplier', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
        Text(
          (purchase['supplier_invoice_no']?.toString().isNotEmpty == true
              ? 'Invoice ' + purchase['supplier_invoice_no'].toString()
              : 'Invoice / local record') +
              ' · ' + (purchase['purchase_date']?.toString() ?? '').split('T').first,
          style: const TextStyle(color: Color(0xFF746E61), fontSize: 10),
        ),
        const SizedBox(height: 7),
        Row(children: [
          Expanded(child: _PurchaseAmount(label: 'कुल खरीद', value: total, color: const Color(0xFF28251E))),
          Expanded(child: _PurchaseAmount(label: 'दिया', value: paid, color: const Color(0xFF0D5638))),
          Expanded(child: _PurchaseAmount(label: 'बाकी', value: due, color: const Color(0xFFB94E48))),
        ]),
        if (onPay != null) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onPay,
              icon: const Icon(Icons.payments_outlined),
              label: const Text('सप्लायर को भुगतान करें'),
            ),
          ),
        ],
      ]),
    );
  }
}

class _PurchaseAmount extends StatelessWidget {
  const _PurchaseAmount({required this.label, required this.value, required this.color});
  final String label;
  final int value;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF746E61))),
    Text(_money(value), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: color)),
  ]);
}

class _DraftPurchaseLine extends StatelessWidget {
  const _DraftPurchaseLine({required this.line, required this.onRemove});
  final _PurchaseLineDraft line;
  final VoidCallback onRemove;
  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.inventory_2_outlined, color: Color(0xFF0D5638)),
    title: Text(line.product.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
    subtitle: Text(line.quantity.toStringAsFixed(3) + ' ' + line.product.stockUnit + ' × ' + _money(line.unitCostPaise)),
    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(_money(line.amountPaise), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
      IconButton(onPressed: onRemove, icon: const Icon(Icons.close_rounded, size: 18)),
    ]),
  );
}

class _PurchaseSummary extends StatelessWidget {
  const _PurchaseSummary({required this.subtotal, required this.discount, required this.paid, required this.due});
  final int subtotal, discount, paid, due;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFF5F2E8), borderRadius: BorderRadius.circular(12)),
    child: Column(children: [
      _PurchaseAmount(label: 'Subtotal', value: subtotal, color: const Color(0xFF28251E)),
      _PurchaseAmount(label: 'छूट', value: discount, color: const Color(0xFFB94E48)),
      _PurchaseAmount(label: 'आज दिया', value: paid, color: const Color(0xFF0D5638)),
      const Divider(),
      _PurchaseAmount(label: 'Supplier payable', value: due, color: const Color(0xFFB94E48)),
    ]),
  );
}

class _PurchaseEmpty extends StatelessWidget {
  const _PurchaseEmpty({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(14)),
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
