import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/plant_ledger.dart';
import '../state/plant_store.dart';

class BusinessAnalyticsPage extends StatefulWidget {
  const BusinessAnalyticsPage({
    super.key,
    required this.store,
    this.profitMode = false,
  });
  final PlantStore store;
  final bool profitMode;

  @override
  State<BusinessAnalyticsPage> createState() => _BusinessAnalyticsPageState();
}

class _BusinessAnalyticsPageState extends State<BusinessAnalyticsPage> {
  int rangeDays = 7;

  List<SaleRecord> get selectedSales {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: rangeDays - 1));
    return widget.store.analyticsSales
        .where((sale) => !sale.createdAt.isBefore(start))
        .toList(growable: false);
  }

  List<_SkuReport> get skuReports {
    final map = <String, _SkuReport>{};
    for (final sale in selectedSales) {
      final invoiceGross = sale.lines.fold<int>(
        0,
        (sum, line) => sum + line.amountPaise,
      );
      for (final line in sale.lines) {
        final id = line.product.id;
        final report = map.putIfAbsent(
          id,
          () => _SkuReport(product: line.product),
        );
        final gross = line.amountPaise;
        final lineDiscount = invoiceGross == 0
            ? 0
            : (sale.discountPaise * gross / invoiceGross).round();
        final net = math.max(0, gross - lineDiscount).toInt();
        final received = sale.totalPaise <= 0
            ? 0
            : (sale.receivedPaise * net / sale.totalPaise).round();
        report.quantity += line.quantity;
        report.grossPaise += net;
        report.discountPaise += lineDiscount;
        report.receivedPaise += received;
        report.outstandingPaise += net - received;
        report.rateDifferencePaise += line.rateDifferencePaise;
        if (line.product.costPaise == null) {
          report.costKnown = false;
        } else {
          report.costPaise += (line.product.costPaise! * line.quantity).round();
        }
        report.invoiceLines++;
      }
    }
    final values = map.values.toList()
      ..sort((a, b) => b.grossPaise.compareTo(a.grossPaise));
    return values;
  }

  int get netSalesPaise => selectedSales.fold<int>(
    0,
    (sum, sale) => sum + sale.totalPaise,
  );
  int get discountPaise => selectedSales.fold<int>(
    0,
    (sum, sale) => sum + sale.discountPaise,
  );
  int get receivedPaise => selectedSales.fold<int>(
    0,
    (sum, sale) => sum + sale.receivedPaise,
  );
  int get outstandingPaise => selectedSales.fold<int>(
    0,
    (sum, sale) => sum + sale.outstandingPaise,
  );
  int get rateDifferencePaise => selectedSales.fold<int>(
    0,
    (sum, sale) => sum + sale.lines.fold<int>(
      0,
      (lineSum, line) => lineSum + line.rateDifferencePaise,
    ),
  );
  int? get grossContributionPaise {
    if (selectedSales.isEmpty) return null;
    var total = 0;
    for (final sale in selectedSales) {
      final contribution = sale.contributionPaise;
      if (contribution == null) return null;
      total += contribution;
    }
    return total;
  }

  Map<DateTime, int> get dailySales {
    final map = <DateTime, int>{};
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: rangeDays - 1));
    for (final sale in selectedSales) {
      final date = DateTime(sale.createdAt.year, sale.createdAt.month, sale.createdAt.day);
      map[date] = (map[date] ?? 0) + sale.totalPaise;
    }
    final result = <DateTime, int>{};
    for (var i = 0; i < rangeDays; i++) {
      final date = start.add(Duration(days: i));
      result[date] = map[date] ?? 0;
    }
    return result;
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.store,
    builder: (context, _) {
      final sales = selectedSales;
      final products = skuReports;
      final days = dailySales.entries.toList();
      final maxDay = days.fold<int>(1, (max, item) => item.value > max ? item.value : max);
      final totalCostKnown = products.isNotEmpty && products.every((item) => item.costKnown);
      final allContribution = grossContributionPaise;
      final invoiceCount = sales.length;
      return ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          Text(
            widget.profitMode ? 'लाभ-हानि विश्लेषण' : 'बिक्री और कारोबार रिपोर्ट',
            style: const TextStyle(color: Color(0xFF073B28), fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 3),
          const Text('बिल आधारित data · अवधि चुनें · हर आंकड़े का detail',
            style: TextStyle(color: Color(0xFF746E61), fontSize: 11)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final days in [7, 30, 90, 180, 365])
                ChoiceChip(
                  label: Text(_periodLabel(days)),
                  selected: rangeDays == days,
                  onSelected: (_) => setState(() => rangeDays = days),
                  selectedColor: const Color(0xFF0D5638),
                  labelStyle: TextStyle(
                    color: rangeDays == days ? Colors.white : const Color(0xFF073B28),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.75,
            children: [
              _ReportKpi(label: 'शुद्ध बिक्री', value: _money(netSalesPaise), icon: Icons.point_of_sale_rounded, color: const Color(0xFF0D5638)),
              _ReportKpi(label: 'प्राप्त वसूली', value: _money(receivedPaise), icon: Icons.account_balance_wallet_rounded, color: const Color(0xFF267E56)),
              _ReportKpi(label: 'बकाया उधार', value: _money(outstandingPaise), icon: Icons.pending_actions_rounded, color: const Color(0xFFB94E48)),
              _ReportKpi(label: 'कुल बिल', value: invoiceCount.toString(), icon: Icons.receipt_long_rounded, color: const Color(0xFF896414)),
            ],
          ),
          const SizedBox(height: 14),
          _ReportSection(
            title: 'बिक्री का रुझान',
            subtitle: 'दिनवार शुद्ध बिल राशि · चुनी हुई अवधि',
          ),
          const SizedBox(height: 8),
          _ReportCard(
            child: Column(
              children: [
                Row(children: [
                  const _ReportLegend(color: Color(0xFF0D5638), label: 'शुद्ध बिक्री'),
                  const SizedBox(width: 14),
                  const _ReportLegend(color: Color(0xFFD5A52C), label: 'बकाया की अलग गणना नीचे'),
                ]),
                const SizedBox(height: 12),
                for (final item in days.where((entry) =>
                    rangeDays <= 7 ||
                    entry.key.day == 1 ||
                    entry.key == days.first.key ||
                    entry.key == days.last.key ||
                    entry.key.weekday == DateTime.sunday))
                  _DailyBarRow(
                    date: item.key,
                    amountPaise: item.value,
                    maxPaise: maxDay,
                  ),
                if (days.isEmpty)
                  const _ReportEmpty(text: 'इस अवधि में कोई बिक्री नहीं मिली।'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _ReportSection(
            title: 'बिक्री की गुणवत्ता',
            subtitle: 'सिर्फ कारोबार नहीं — छूट और rate negotiation भी',
          ),
          const SizedBox(height: 8),
          _ReportCard(
            child: Column(children: [
              _ReportValueRow(label: 'शुद्ध बिक्री', value: _money(netSalesPaise)),
              _ReportValueRow(label: 'बिल पर दी गई छूट', value: _money(discountPaise), color: const Color(0xFFB94E48)),
              _ReportValueRow(label: 'Negotiated rate में कमी', value: _money(rateDifferencePaise), color: const Color(0xFFB94E48)),
              _ReportValueRow(label: 'औसत बिल राशि', value: invoiceCount == 0 ? '₹0' : _money((netSalesPaise / invoiceCount).round())),
              _ReportValueRow(label: 'बेचे गए SKU', value: products.length.toString()),
            ]),
          ),
          const SizedBox(height: 14),
          _ReportSection(
            title: 'सबसे ज्यादा बिकने वाले उत्पाद',
            subtitle: 'मात्रा और शुद्ध बिक्री मूल्य के अनुसार क्रम',
          ),
          const SizedBox(height: 8),
          _ReportCard(
            child: products.isEmpty
                ? const _ReportEmpty(text: 'अभी product-wise invoice lines उपलब्ध नहीं हैं।')
                : Column(children: [
                    for (var i = 0; i < products.length; i++)
                      _SkuReportTile(rank: i + 1, report: products[i]),
                  ]),
          ),
          const SizedBox(height: 14),
          _ReportSection(
            title: 'प्राप्त भुगतान बनाम बकाया',
            subtitle: 'Invoice-level भुगतान को product value के अनुपात में बांटा गया है',
          ),
          const SizedBox(height: 8),
          _ReportCard(
            child: Column(children: [
              _ReportValueRow(label: 'कुल शुद्ध बिल', value: _money(netSalesPaise)),
              _ReportValueRow(label: 'वसूली', value: _money(receivedPaise), color: const Color(0xFF0D5638)),
              _ReportValueRow(label: 'बकाया', value: _money(outstandingPaise), color: const Color(0xFFB94E48)),
              const SizedBox(height: 8),
              if (netSalesPaise > 0)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Row(children: [
                    if (receivedPaise > 0)
                      Expanded(
                        flex: math.max(1, receivedPaise.clamp(0, netSalesPaise).toInt()).toInt(),
                        child: Container(height: 12, color: const Color(0xFF0D5638)),
                      ),
                    if (outstandingPaise > 0)
                      Expanded(
                        flex: math.max(1, outstandingPaise).toInt(),
                        child: Container(height: 12, color: const Color(0xFFD5A52C)),
                      ),
                  ]),
                ),
              const SizedBox(height: 7),
              const Text('ग्राफ में हरा = प्राप्त, पीला = बिल पर बाकी। Actual payment mode split के लिए receipt source detail जरूरी है।',
                style: TextStyle(color: Color(0xFF746E61), fontSize: 10)),
            ]),
          ),
          const SizedBox(height: 14),
          _ReportSection(
            title: 'लाभ-हानि की स्थिति',
            subtitle: 'Sale-time cost snapshot से product gross contribution',
          ),
          const SizedBox(height: 8),
          _ReportCard(
            child: Column(children: [
              _ReportValueRow(label: 'शुद्ध बिक्री', value: _money(netSalesPaise)),
              _ReportValueRow(label: 'बिल छूट', value: _money(discountPaise), color: const Color(0xFFB94E48)),
              _ReportValueRow(
                label: 'बिके माल की लागत (COGS)',
                value: totalCostKnown ? _money(products.fold<int>(0, (sum, item) => sum + item.costPaise)) : 'लागत snapshot pending',
              ),
              _ReportValueRow(
                label: 'सकल योगदान / नुकसान',
                value: allContribution == null ? 'लागत उपलब्ध नहीं' : _money(allContribution),
                color: allContribution == null ? const Color(0xFF746E61) : allContribution < 0 ? const Color(0xFFB94E48) : const Color(0xFF0D5638),
              ),
              const Divider(),
              const _ReportEmpty(
                text: 'अंतिम Operating Profit / Net Profit अभी नहीं दिखाया जा सकता: बिजली, मजदूरी, पैकिंग, परिवहन, overhead allocation, returns और closing inventory valuation का verified ledger अभी पूरा नहीं है।',
              ),
            ]),
          ),
          const SizedBox(height: 10),
          Text(
            widget.store.syncStatus.startsWith('Live')
                ? 'Cloud workspace · organization-wide sales lines'
                : 'Demo/local · इसी डिवाइस पर दर्ज invoices',
            style: const TextStyle(color: Color(0xFF746E61), fontSize: 10),
          ),
        ],
      );
    },
  );
}

class _SkuReport {
  _SkuReport({required this.product});
  final Product product;
  double quantity = 0;
  int grossPaise = 0;
  int discountPaise = 0;
  int receivedPaise = 0;
  int outstandingPaise = 0;
  int rateDifferencePaise = 0;
  int costPaise = 0;
  bool costKnown = true;
  int invoiceLines = 0;
  int? get contribution => costKnown ? grossPaise - costPaise : null;
}

class _ReportSection extends StatelessWidget {
  const _ReportSection({required this.title, required this.subtitle});
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(color: Color(0xFF073B28), fontSize: 16, fontWeight: FontWeight.w900)),
    Text(subtitle, style: const TextStyle(color: Color(0xFF746E61), fontSize: 10)),
  ]);
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFFE8DDC6)), borderRadius: BorderRadius.circular(15)),
    child: child,
  );
}

class _ReportKpi extends StatelessWidget {
  const _ReportKpi({required this.label, required this.value, required this.icon, required this.color});
  final String label, value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(gradient: LinearGradient(colors: [color, color.withValues(alpha: .82)]), borderRadius: BorderRadius.circular(14)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, color: Colors.white, size: 17),
        const SizedBox(width: 6),
        Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800))),
      ]),
      const Spacer(),
      FittedBox(alignment: Alignment.centerLeft, child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900))),
    ]),
  );
}

class _ReportValueRow extends StatelessWidget {
  const _ReportValueRow({required this.label, required this.value, this.color});
  final String label, value;
  final Color? color;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      Expanded(child: Text(label, style: const TextStyle(color: Color(0xFF746E61), fontSize: 11))),
      Text(value, style: TextStyle(color: color ?? const Color(0xFF28251E), fontSize: 12, fontWeight: FontWeight.w900)),
    ]),
  );
}

class _ReportLegend extends StatelessWidget {
  const _ReportLegend({required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 5),
    Text(label, style: const TextStyle(color: Color(0xFF746E61), fontSize: 10)),
  ]);
}

class _DailyBarRow extends StatelessWidget {
  const _DailyBarRow({required this.date, required this.amountPaise, required this.maxPaise});
  final DateTime date;
  final int amountPaise, maxPaise;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      SizedBox(width: 48, child: Text(date.day.toString() + '/' + date.month.toString(), style: const TextStyle(color: Color(0xFF746E61), fontSize: 10))),
      Expanded(child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: LinearProgressIndicator(
          value: maxPaise <= 0 ? 0 : (amountPaise / maxPaise).clamp(0.0, 1.0).toDouble(),
          minHeight: 9,
          backgroundColor: const Color(0xFFEDE7D9),
          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0D5638)),
        ),
      )),
      const SizedBox(width: 8),
      SizedBox(width: 76, child: Text(_money(amountPaise), textAlign: TextAlign.end,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900))),
    ]),
  );
}

class _SkuReportTile extends StatelessWidget {
  const _SkuReportTile({required this.rank, required this.report});
  final int rank;
  final _SkuReport report;
  @override
  Widget build(BuildContext context) {
    final p = report.product;
    final value = (p.id + ' ' + p.name).toLowerCase();
    final asset = value.contains('5l') || value.contains('5 litre')
        ? 'assets/images/product_5l_jar.png'
        : value.contains('1l') || value.contains('1 litre')
            ? 'assets/images/product_1l_pouch.png'
            : value.contains('500')
                ? 'assets/images/product_500ml_bottle.png'
                : value.contains('khali')
                    ? 'assets/images/product_khali.png'
                    : value.contains('loose')
                        ? 'assets/images/product_loose_oil.png'
                        : 'assets/images/product_mustard_seed_sack.png';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(color: const Color(0xFFFFFCF4), borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        Text(rank.toString(), style: const TextStyle(color: Color(0xFFD5A52C), fontSize: 15, fontWeight: FontWeight.w900)),
        const SizedBox(width: 7),
        Image.asset(asset, width: 48, height: 48, fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined, color: Color(0xFF0D5638), size: 30)),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
          Text('बिका: ' + report.quantity.toStringAsFixed(2) + ' ' + p.unit,
            style: const TextStyle(fontSize: 10, color: Color(0xFF746E61))),
          Text('वसूली ' + _money(report.receivedPaise) + ' · बकाया ' + _money(report.outstandingPaise),
            style: const TextStyle(fontSize: 10, color: Color(0xFF0D5638))),
          Text(report.contribution == null ? 'लागत pending' : 'सकल योगदान ' + _money(report.contribution!),
            style: TextStyle(fontSize: 10, color: report.contribution == null ? const Color(0xFF746E61) : report.contribution! < 0 ? const Color(0xFFB94E48) : const Color(0xFF0D5638), fontWeight: FontWeight.w800)),
        ])),
        const SizedBox(width: 6),
        Text(_money(report.grossPaise), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
      ]),
    );
  }
}

class _ReportEmpty extends StatelessWidget {
  const _ReportEmpty({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFFFF9EB), borderRadius: BorderRadius.circular(11)),
    child: Text(text, style: const TextStyle(color: Color(0xFF746E61), fontSize: 11, height: 1.35)),
  );
}

String _periodLabel(int days) {
  if (days == 7) return '7 दिन';
  if (days == 30) return '30 दिन';
  if (days == 90) return '90 दिन';
  if (days == 180) return '6 महीने';
  return '1 वर्ष';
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
