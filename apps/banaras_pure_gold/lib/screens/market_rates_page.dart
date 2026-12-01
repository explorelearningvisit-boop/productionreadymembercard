import 'package:flutter/material.dart';

import '../domain/plant_ledger.dart';
import '../services/plant_sync_service.dart';
import '../state/plant_store.dart';

class MarketRatesPage extends StatefulWidget {
  const MarketRatesPage({super.key, required this.store, this.organizationId, required this.role});
  final PlantStore store;
  final String? organizationId;
  final String role;

  @override
  State<MarketRatesPage> createState() => _MarketRatesPageState();
}

class _MarketRatesPageState extends State<MarketRatesPage> {
  final material = TextEditingController(text: 'सरसों बीज');
  final rate = TextEditingController();
  String unit = 'क्विंटल';
  String source = 'owner_entry';
  bool verified = false;
  bool saving = false;
  String? error;

  bool get live => widget.organizationId != null &&
      PlantSyncService.isConfigured && widget.store.syncStatus.startsWith('Live');

  bool get canVerify => widget.role == 'owner' || widget.role == 'admin';

  @override
  void dispose() {
    material.dispose();
    rate.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final amount = double.tryParse(rate.text.trim());
    if (material.text.trim().isEmpty || amount == null || !amount.isFinite || amount < 0) {
      setState(() => error = 'सही material और rate दर्ज करें।');
      return;
    }
    setState(() { saving = true; error = null; });
    try {
      final record = MarketRateRecord(
        material: material.text.trim(),
        ratePaise: (amount * 100).round(),
        unit: unit,
        effectiveAt: DateTime.now(),
        source: source,
        isVerified: verified && canVerify,
      );
      if (live) {
        await PlantSyncService.createMarketRate(
          material: record.material,
          ratePaise: record.ratePaise,
          unit: record.unit,
          effectiveAt: record.effectiveAt,
          source: record.source,
          isVerified: record.isVerified,
        );
        final rows = await PlantSyncService.loadMarketRateHistory(widget.organizationId!);
        widget.store.replaceMarketRates(rows);
      } else {
        widget.store.addMarketRate(record);
      }
      rate.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('बाजार भाव सेव हो गया।')));
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final rates = [...widget.store.marketRates]
          ..sort((a, b) => b.effectiveAt.compareTo(a.effectiveAt));
        final latest = rates.where((r) => r.material == material.text.trim()).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
          children: [
            const Text('बाजार भाव रजिस्टर', style: TextStyle(
              color: Color(0xFF073B28), fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            const Text('आज का भाव · पिछली दर · बदलाव · तारीख सहित इतिहास',
              style: TextStyle(color: Color(0xFF746E61), fontSize: 12)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF0D5638), Color(0xFF276F43)]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(children: [
                Icon(Icons.grain_rounded, color: Color(0xFFFFD65A), size: 34),
                SizedBox(width: 11),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('बाजार भाव और विक्रय दर अलग रखें', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                  Text('बाजार खरीद / मंडी दर का record है; POS selling price Product Master से आता है।', style: TextStyle(color: Colors.white70, fontSize: 11)),
                ])),
              ]),
            ),
            const SizedBox(height: 14),
            const Text('नया बाजार भाव दर्ज करें', style: TextStyle(color: Color(0xFF073B28), fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            TextField(
              controller: material,
              decoration: const InputDecoration(labelText: 'माल / सामग्री', hintText: 'सरसों बीज, खुला तेल, खली'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: unit,
              decoration: const InputDecoration(labelText: 'दर की इकाई'),
              items: const [
                DropdownMenuItem(value: 'क्विंटल', child: Text('प्रति क्विंटल')),
                DropdownMenuItem(value: 'kg', child: Text('प्रति kg')),
                DropdownMenuItem(value: 'लीटर', child: Text('प्रति लीटर')),
                DropdownMenuItem(value: 'बोरी', child: Text('प्रति बोरी')),
              ],
              onChanged: (v) { if (v != null) setState(() => unit = v); },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: rate,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'आज का भाव (₹ / ' + unit + ')'),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: source,
              decoration: const InputDecoration(labelText: 'भाव का स्रोत'),
              items: const [
                DropdownMenuItem(value: 'owner_entry', child: Text('Owner entry')),
                DropdownMenuItem(value: 'mandi_quote', child: Text('मंडी भाव')),
                DropdownMenuItem(value: 'supplier_quote', child: Text('Supplier quote')),
                DropdownMenuItem(value: 'market_reference', child: Text('अन्य market reference')),
              ],
              onChanged: (v) { if (v != null) setState(() => source = v); },
            ),
            if (canVerify)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: verified,
                onChanged: (v) => setState(() => verified = v ?? false),
                title: const Text('इस भाव को सत्यापित मानें'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            if (error != null) Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(error!, style: const TextStyle(color: Colors.red, fontSize: 11)),
            ),
            FilledButton.icon(
              onPressed: saving ? null : save,
              icon: saving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_rounded),
              label: const Text('आज का भाव सेव करें'),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0D5638), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13)),
            ),
            const SizedBox(height: 18),
            const Text('भाव का इतिहास', style: TextStyle(color: Color(0xFF073B28), fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            if (rates.isEmpty)
              const Text('अभी बाजार भाव register नहीं हुआ है। कोई demo भाव नहीं दिखाया जा रहा।',
                style: TextStyle(color: Color(0xFF746E61), fontSize: 12))
            else
              for (var i = 0; i < rates.length; i++)
                _RateHistoryCard(rate: rates[i], previous: i + 1 < rates.length && rates[i + 1].material == rates[i].material ? rates[i + 1] : null),
            const SizedBox(height: 8),
            Text(live ? 'Cloud workspace · live register' : 'Local demo · device-only record',
              style: const TextStyle(color: Color(0xFF746E61), fontSize: 10)),
          ],
        );
      },
    );
  }
}

class _RateHistoryCard extends StatelessWidget {
  const _RateHistoryCard({required this.rate, required this.previous});
  final MarketRateRecord rate;
  final MarketRateRecord? previous;

  @override
  Widget build(BuildContext context) {
    final diff = previous == null ? null : rate.ratePaise - previous!.ratePaise;
    final color = diff == null || diff == 0
        ? const Color(0xFF746E61)
        : diff > 0 ? const Color(0xFF0D5638) : const Color(0xFFB94E48);
    final date = rate.effectiveAt.toLocal();
    final stamp = date.day.toString().padLeft(2, '0') + '/' +
        date.month.toString().padLeft(2, '0') + '/' + date.year.toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(13)),
      child: Row(children: [
        const Icon(Icons.query_stats_rounded, color: Color(0xFFD5A52C), size: 23),
        const SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(rate.material, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          Text(stamp + ' · ' + rate.source + (rate.isVerified ? ' · सत्यापित' : ' · अप्रमाणित'),
            style: const TextStyle(color: Color(0xFF746E61), fontSize: 10)),
          if (previous != null)
            Text('पिछली दर: ₹' + (previous!.ratePaise / 100).toStringAsFixed(2),
              style: const TextStyle(color: Color(0xFF746E61), fontSize: 10)),
        ])),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('₹' + (rate.ratePaise / 100).toStringAsFixed(2) + ' / ' + rate.unit,
            style: const TextStyle(color: Color(0xFF073B28), fontSize: 13, fontWeight: FontWeight.w900)),
          if (diff != null)
            Text((diff > 0 ? '+' : '') + '₹' + (diff / 100).toStringAsFixed(2),
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800)),
        ]),
      ]),
    );
  }
}
