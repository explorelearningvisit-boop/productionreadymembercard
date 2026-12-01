import 'package:flutter/material.dart';

import '../domain/plant_ledger.dart';
import '../services/plant_sync_service.dart';
import '../state/plant_store.dart';

class InventoryManagementPage extends StatefulWidget {
  const InventoryManagementPage({super.key, required this.store, this.role = 'owner', this.organizationId});
  final PlantStore store;
  final String role;
  final String? organizationId;

  @override
  State<InventoryManagementPage> createState() => _InventoryManagementPageState();
}

class _InventoryManagementPageState extends State<InventoryManagementPage> {
  String filter = 'सभी';
  bool loading = false;
  List<Map<String, dynamic>> movements = const [];
  String? error;

  bool get live => widget.organizationId != null &&
      PlantSyncService.isConfigured && widget.store.syncStatus.startsWith('Live');
  bool get canCreateItem => widget.role == 'owner' || widget.role == 'admin';
  bool get canAdjust => widget.role == 'owner' || widget.role == 'admin' ||
      widget.role == 'store_operator' || widget.role == 'production_supervisor';

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    if (!live) {
      if (mounted) setState(() => movements = const []);
      return;
    }
    setState(() { loading = true; error = null; });
    try {
      final rows = await PlantSyncService.loadStockMovements(widget.organizationId!);
      if (mounted) setState(() => movements = rows);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  bool matches(Product p) {
    if (filter == 'सभी') return true;
    final c = p.category.toLowerCase();
    if (filter == 'तैयार माल') return p.isSaleable;
    if (filter == 'कच्चा माल') return c.contains('raw') || c.contains('seed') || c.contains('बीज');
    if (filter == 'पैकिंग') return c.contains('pack') || c.contains('container') || c.contains('empty') || c.contains('पैक');
    if (filter == 'खली') return c.contains('khali') || c.contains('उप-उत्पाद');
    return true;
  }

  Future<void> addItem() async {
    if (!canCreateItem) return;
    final sku = TextEditingController();
    final name = TextEditingController();
    final rate = TextEditingController(text: '0');
    final cost = TextEditingController();
    final saleUnit = TextEditingController(text: 'नग');
    final stockUnit = TextEditingController(text: 'नग');
    final opening = TextEditingController(text: '0');
    final reorder = TextEditingController(text: '0');
    String category = 'पैकिंग';
    bool saleable = false;

    final result = await showDialog<_NewItem>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('नया स्टॉक आइटम'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: sku, textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(labelText: 'SKU / आइटम कोड')),
                  TextField(controller: name, decoration: const InputDecoration(labelText: 'आइटम का नाम')),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: category,
                    decoration: const InputDecoration(labelText: 'श्रेणी'),
                    items: const [
                      DropdownMenuItem(value: 'तैयार माल', child: Text('तैयार माल')),
                      DropdownMenuItem(value: 'कच्चा माल', child: Text('कच्चा माल')),
                      DropdownMenuItem(value: 'पैकिंग', child: Text('पैकिंग')),
                      DropdownMenuItem(value: 'खली', child: Text('खली / उप-उत्पाद')),
                      DropdownMenuItem(value: 'अन्य', child: Text('अन्य')),
                    ],
                    onChanged: (v) { if (v != null) setDialogState(() => category = v); },
                  ),
                  TextField(controller: saleUnit, decoration: const InputDecoration(labelText: 'बिक्री इकाई (नग, kg, लीटर)')),
                  TextField(controller: stockUnit, decoration: const InputDecoration(labelText: 'स्टॉक इकाई (नग, kg, लीटर)')),
                  TextField(controller: rate, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'बिक्री दर (₹; बिक्री योग्य नहीं तो 0)')),
                  TextField(controller: cost, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'लागत (₹; वैकल्पिक)')),
                  TextField(controller: opening, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'शुरुआती भौतिक स्टॉक')),
                  TextField(controller: reorder, keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'कम स्टॉक अलर्ट सीमा')),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: saleable,
                    onChanged: (v) => setDialogState(() => saleable = v ?? false),
                    title: const Text('POS में बिक्री योग्य'),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  const Text('शुरुआती संख्या physical count देखकर ही भरें।',
                    style: TextStyle(fontSize: 11, color: Color(0xFF746E61))),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द करें')),
            FilledButton(
              onPressed: () {
                final r = double.tryParse(rate.text.trim());
                final c = cost.text.trim().isEmpty ? null : double.tryParse(cost.text.trim());
                final q = double.tryParse(opening.text.trim());
                final threshold = double.tryParse(reorder.text.trim());
                if (sku.text.trim().isEmpty || name.text.trim().isEmpty ||
                    saleUnit.text.trim().isEmpty || stockUnit.text.trim().isEmpty ||
                    r == null || !r.isFinite || r < 0 ||
                    (c != null && (!c.isFinite || c < 0)) ||
                    q == null || !q.isFinite || q < 0 ||
                    threshold == null || !threshold.isFinite || threshold < 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('सभी fields सही भरें।')),
                  );
                  return;
                }
                Navigator.pop(dialogContext, _NewItem(
                  sku: sku.text.trim().toUpperCase(),
                  name: name.text.trim(),
                  category: category,
                  ratePaise: (r * 100).round(),
                  costPaise: c == null ? null : (c * 100).round(),
                  saleUnit: saleUnit.text.trim(),
                  stockUnit: stockUnit.text.trim(),
                  opening: q,
                  reorder: threshold,
                  saleable: saleable,
                ));
              },
              child: const Text('सेव करें'),
            ),
          ],
        ),
      ),
    );
    sku.dispose(); name.dispose(); rate.dispose(); cost.dispose();
    saleUnit.dispose(); stockUnit.dispose(); opening.dispose(); reorder.dispose();
    if (result == null || !mounted) return;

    try {
      if (live) {
        await PlantSyncService.createInventoryProduct(
          sku: result.sku,
          name: result.name,
          category: result.category,
          sellingRatePaise: result.ratePaise,
          costBasisPaise: result.costPaise,
          saleUnit: result.saleUnit,
          stockUnit: result.stockUnit,
          openingQty: result.opening,
          reorderThreshold: result.reorder,
          isSaleable: result.saleable,
        );
        widget.store.replaceRemoteProducts(await PlantSyncService.loadProducts(widget.organizationId!));
      } else {
        widget.store.addLocalInventoryProduct(Product(
          id: result.sku, name: result.name, category: result.category,
          unit: result.saleUnit, ratePaise: result.ratePaise,
          openingStock: result.opening, stockUnit: result.stockUnit,
          isSaleable: result.saleable, costPaise: result.costPaise,
          reorderAt: result.reorder,
        ));
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.name + ' जोड़ दिया गया।')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('सेव नहीं हुआ: ' + e.toString())));
    }
  }

  Future<void> adjust(Product product) async {
    if (!canAdjust) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('स्टॉक बदलने की अनुमति आपके role में नहीं है।')),
      );
      return;
    }
    final quantity = TextEditingController();
    final reason = TextEditingController();
    String direction = 'add';
    final result = await showDialog<_Adjustment>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(product.name + ' · स्टॉक बदलें'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('उपलब्ध: ' + widget.store.stockOf(product).toStringAsFixed(3) + ' ' + product.stockUnit),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'add', label: Text('जोड़ें +')),
                  ButtonSegment(value: 'remove', label: Text('घटाएँ −')),
                ],
                selected: {direction},
                onSelectionChanged: (v) => setDialogState(() => direction = v.first),
              ),
              TextField(controller: quantity,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'मात्रा (' + product.stockUnit + ')')),
              TextField(controller: reason, minLines: 2, maxLines: 3,
                decoration: const InputDecoration(labelText: 'कारण / reference')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('रद्द करें')),
            FilledButton(
              onPressed: () {
                final q = double.tryParse(quantity.text.trim());
                if (q == null || !q.isFinite || q <= 0 || reason.text.trim().length < 4) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('सही मात्रा और कारण लिखें।')),
                  );
                  return;
                }
                Navigator.pop(dialogContext, _Adjustment(
                  delta: direction == 'add' ? q : -q,
                  reason: reason.text.trim(),
                ));
              },
              child: const Text('स्टॉक सेव करें'),
            ),
          ],
        ),
      ),
    );
    quantity.dispose(); reason.dispose();
    if (result == null || !mounted) return;
    try {
      if (live) {
        await PlantSyncService.adjustInventoryStock(
          productSku: product.id,
          quantityDelta: result.delta,
          reason: result.reason,
          idempotencyKey: 'stock-' + DateTime.now().microsecondsSinceEpoch.toString(),
        );
        widget.store.replaceRemoteProducts(await PlantSyncService.loadProducts(widget.organizationId!));
      } else {
        widget.store.applyLocalStockAdjustment(
          productId: product.id, quantityDelta: result.delta, reason: result.reason,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('स्टॉक मूवमेंट सेव हो गया।')));
      await refresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('स्टॉक नहीं बदला गया: ' + e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final items = widget.store.products.where(matches).toList();
      final low = items.where((p) => p.reorderAt > 0 && widget.store.stockOf(p) <= p.reorderAt).length;
      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          Row(children: [
            const Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('स्टॉक प्रबंधन', style: TextStyle(color: Color(0xFF073B28), fontSize: 22, fontWeight: FontWeight.w900)),
                Text('तैयार माल · कच्चा माल · पैकिंग · खली', style: TextStyle(color: Color(0xFF746E61), fontSize: 12)),
              ],
            )),
            IconButton(onPressed: refresh, icon: const Icon(Icons.refresh_rounded)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _Metric(label: 'कुल SKU', value: widget.store.products.length.toString(), color: const Color(0xFF0D5638), icon: Icons.inventory_2_rounded)),
            const SizedBox(width: 8),
            Expanded(child: _Metric(label: 'कम स्टॉक', value: low.toString(), color: const Color(0xFFB94E48), icon: Icons.warning_amber_rounded)),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final f in ['सभी', 'तैयार माल', 'कच्चा माल', 'पैकिंग', 'खली'])
              ChoiceChip(
                label: Text(f), selected: filter == f,
                onSelected: (_) => setState(() => filter = f),
                selectedColor: const Color(0xFF0D5638),
                labelStyle: TextStyle(color: filter == f ? Colors.white : const Color(0xFF073B28), fontWeight: FontWeight.w800, fontSize: 11),
              ),
          ]),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: addItem, icon: const Icon(Icons.add_box_outlined),
            label: const Text('नया स्टॉक आइटम जोड़ें'),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0D5638), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13)),
          ),
          const SizedBox(height: 12),
          for (final p in items)
            _ProductCard(product: p, quantity: widget.store.stockOf(p), onAdjust: canAdjust ? () => adjust(p) : null),
          const SizedBox(height: 16),
          Row(children: [
            const Expanded(child: Text('हाल की स्टॉक गतिविधि', style: TextStyle(color: Color(0xFF073B28), fontSize: 16, fontWeight: FontWeight.w900))),
            if (loading) const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2)),
          ]),
          if (error != null) Text(error!, style: const TextStyle(color: Colors.red, fontSize: 11)),
          if (!live) const Text('डेमो मोड · local गतिविधि', style: TextStyle(color: Color(0xFF746E61), fontSize: 11)),
          if (live && movements.isEmpty) const Text('कोई stock movement दर्ज नहीं है।', style: TextStyle(color: Color(0xFF746E61), fontSize: 11)),
          for (final m in movements.take(12))
            _MovementTile(movement: m, products: widget.store.products),
        ],
      );
    },
  );
}

class _NewItem {
  const _NewItem({required this.sku, required this.name, required this.category,
    required this.ratePaise, required this.costPaise, required this.saleUnit,
    required this.stockUnit, required this.opening, required this.reorder,
    required this.saleable});
  final String sku, name, category, saleUnit, stockUnit;
  final int ratePaise;
  final int? costPaise;
  final double opening, reorder;
  final bool saleable;
}

class _Adjustment {
  const _Adjustment({required this.delta, required this.reason});
  final double delta;
  final String reason;
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.color, required this.icon});
  final String label, value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      Icon(icon, color: color, size: 22),
      const SizedBox(width: 8),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Color(0xFF746E61), fontSize: 11)),
        Text(value, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w900)),
      ]),
    ]),
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.quantity, required this.onAdjust});
  final Product product;
  final double quantity;
  final VoidCallback? onAdjust;

  @override
  Widget build(BuildContext context) {
    final low = product.reorderAt > 0 && quantity <= product.reorderAt;
    final qty = quantity.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    final value = (product.id + ' ' + product.name).toLowerCase();
    String asset = '';
    if (value.contains('5l') || value.contains('5 litre')) asset = 'assets/images/product_5l_jar.png';
    else if (value.contains('1l') || value.contains('1 litre')) asset = 'assets/images/product_1l_pouch.png';
    else if (value.contains('500')) asset = 'assets/images/product_500ml_bottle.png';
    else if (value.contains('khali')) asset = 'assets/images/product_khali.png';
    else if (value.contains('loose')) asset = 'assets/images/product_loose_oil.png';
    else if (value.contains('seed') || value.contains('बीज')) asset = 'assets/images/product_mustard_seed_sack.png';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(15)),
      child: Row(children: [
        Container(
          width: 55, height: 55, padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: const Color(0xFFFFF3D0), borderRadius: BorderRadius.circular(12)),
          child: asset.isEmpty
              ? const Icon(Icons.inventory_2_rounded, color: Color(0xFF0D5638), size: 27)
              : Image.asset(asset, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_rounded)),
        ),
        const SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF28251E), fontSize: 13, fontWeight: FontWeight.w900)),
          Text(product.id + ' · ' + product.category, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF746E61), fontSize: 10)),
          Text(qty + ' ' + product.stockUnit, style: TextStyle(color: low ? const Color(0xFFB94E48) : const Color(0xFF0D5638), fontSize: 15, fontWeight: FontWeight.w900)),
        ])),
        if (onAdjust != null)
          IconButton.filledTonal(onPressed: onAdjust, tooltip: 'स्टॉक बढ़ाएँ या घटाएँ', icon: const Icon(Icons.tune_rounded)),
      ]),
    );
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.movement, required this.products});
  final Map<String, dynamic> movement;
  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    final sku = movement['product_sku']?.toString() ?? '';
    final found = products.where((p) => p.id == sku);
    final name = movement['product_name']?.toString() ??
        (found.isEmpty ? sku : found.first.name);
    final delta = (num.tryParse(movement['quantity_delta']?.toString() ?? '') ?? 0).toDouble();
    final when = DateTime.tryParse(movement['created_at']?.toString() ?? '')?.toLocal();
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(delta >= 0 ? Icons.add_circle_outline : Icons.remove_circle_outline, color: delta >= 0 ? const Color(0xFF0D5638) : const Color(0xFFB94E48)),
      title: Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
      subtitle: Text((movement['movement_type']?.toString() ?? '') + ' · ' + (movement['note']?.toString() ?? '') + (when == null ? '' : ' · ' + when.toString().substring(0, 16)), maxLines: 2, style: const TextStyle(fontSize: 10)),
      trailing: Text((delta > 0 ? '+' : '') + delta.toStringAsFixed(3) + ' ' + (movement['unit']?.toString() ?? ''), style: TextStyle(color: delta >= 0 ? const Color(0xFF0D5638) : const Color(0xFFB94E48), fontSize: 11, fontWeight: FontWeight.w900)),
    );
  }
}
