import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/plant_ledger.dart';
import '../state/plant_store.dart';

class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({
    super.key,
    required this.store,
    required this.onOpen,
  });

  final PlantStore store;
  final ValueChanged<String> onOpen;

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  int selectedRange = 7;
  int selectedDay = 6;

  List<_ProductMetric> _productMetrics(PlantStore store) {
    final start = DateTime.now().subtract(Duration(days: selectedRange - 1));
    final map = <String, _ProductMetric>{};
    for (final product in store.products) {
      if (!product.isSaleable) continue;
      map[product.id] = _ProductMetric(product: product);
    }
    for (final sale in store.analyticsSales) {
      if (sale.createdAt.isBefore(DateTime(start.year, start.month, start.day))) {
        continue;
      }
      for (final line in sale.lines) {
        final metric = map[line.product.id];
        if (metric == null) continue;
        final invoiceGross = sale.lines.fold<int>(
          0,
          (sum, saleLine) => sum + saleLine.amountPaise,
        );
        final lineGross = line.amountPaise;
        final lineDiscount = invoiceGross == 0
            ? 0
            : (sale.discountPaise * lineGross / invoiceGross).round();
        final lineNet = math.max(0, lineGross - lineDiscount).toInt();
        final lineReceived = sale.totalPaise == 0
            ? 0
            : (sale.receivedPaise * lineNet / sale.totalPaise).round();
        metric.quantity += line.quantity;
        final lineCost = line.product.costPaise;
        if (lineCost == null) {
          metric.costKnown = false;
        } else {
          metric.costPaise += (lineCost * line.quantity).round();
        }
        metric.discountPaise += lineDiscount;
        metric.rateOverridePaise += line.rateDifferencePaise;
        metric.grossPaise += lineNet;
        metric.receivedPaise += lineReceived;
        metric.outstandingPaise += lineNet - lineReceived;
        metric.invoiceCount += 1;
      }
    }
    final values = map.values.toList()
      ..sort((a, b) => b.grossPaise.compareTo(a.grossPaise));
    return values;
  }

  List<_DayMetric> _dailyMetrics(PlantStore store) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(Duration(days: selectedRange - 1));
    final bucketDays = selectedRange <= 30
        ? 1
        : selectedRange <= 90
            ? 3
            : selectedRange <= 180
                ? 7
                : 30;
    final bucketCount = (selectedRange / bucketDays).ceil();
    final days = List<_DayMetric>.generate(
      bucketCount,
      (index) => _DayMetric(
        date: start.add(Duration(days: index * bucketDays)),
      ),
    );
    for (final sale in store.analyticsSales) {
      final saleDate = DateTime(
        sale.createdAt.year,
        sale.createdAt.month,
        sale.createdAt.day,
      );
      final offset = saleDate.difference(start).inDays;
      if (offset < 0 || offset >= selectedRange) continue;
      final bucket = offset ~/ bucketDays;
      final day = days[bucket];
      day.salesPaise += sale.totalPaise;
      day.receivedPaise += sale.receivedPaise;
      day.outstandingPaise += sale.outstandingPaise;
    }
    return days;
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) {
          final store = widget.store;
          final products = _productMetrics(store);
          final days = _dailyMetrics(store);
          final today = days.isEmpty ? null : days.last;
          final totalOutstanding = store.todayOutstandingPaise;
          final lowStock = store.products
              .where((product) =>
                  product.reorderAt > 0 &&
                  store.stockOf(product) <= product.reorderAt)
              .toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
            children: [
              _DashboardIntro(
                syncStatus: store.syncStatus,
                onRefresh: () => widget.onOpen('Devices & sync'),
              ),
              const SizedBox(height: 12),
              _PrimaryKpis(
                sales: store.todaySalesPaise,
                received: store.todayReceivedPaise,
                due: totalOutstanding,
                expenses: store.expensesPaise,
                onSales: () => widget.onOpen('Sales register'),
                onDue: () => widget.onOpen('Customers & receivables'),
                onExpense: () => widget.onOpen('Expenses & payments'),
              ),
              const SizedBox(height: 12),
              _SectionHeader(
                title: 'आज का हिसाब',
                subtitle: 'बिक्री, वसूली और बकाया अलग-अलग',
                onTap: () => widget.onOpen('Sales register'),
              ),
              const SizedBox(height: 8),
              _FinanceStrip(
                sales: store.todaySalesPaise,
                received: store.todayReceivedPaise,
                due: store.todayOutstandingPaise,
                discount: store.todayDiscountPaise,
                discountedBills: store.todayDiscountedInvoiceCount,
                onTap: () => widget.onOpen('Customers & receivables'),
              ),
              const SizedBox(height: 14),
              _SectionHeader(
                title: 'सबसे ज्यादा क्या बिका?',
                subtitle: 'फोटो पहले · फिर बिक्री और वसूली का vertical graph',
                trailing: 'विस्तार',
                onTap: () => widget.onOpen('Product sales analytics'),
              ),
              const SizedBox(height: 8),
              _ProductPerformancePanel(
                metrics: products,
                demo: !store.syncStatus.startsWith('Live'),
                onOpen: (metric) => _showProductDetail(metric),
              ),
              const SizedBox(height: 14),
              _SectionHeader(
                title: 'बिक्री · वसूली · बकाया',
                subtitle: 'हर दिन का कारोबार और उधार',
                trailing: 'पूरा रिपोर्ट',
                onTap: () => widget.onOpen('Reports & analytics'),
              ),
              const SizedBox(height: 8),
              _SalesTrendPanel(
                days: days,
                selectedRange: selectedRange,
                selectedIndex: selectedDay.clamp(0, days.length - 1).toInt(),
                onRangeChanged: (value) => setState(() {
                  selectedRange = value;
                  selectedDay = value - 1;
                }),
                onDaySelected: (index) => setState(() => selectedDay = index),
              ),
              const SizedBox(height: 14),
              _SectionHeader(
                title: 'उत्पादन और स्टॉक',
                subtitle: 'तेल, खली, तैयार माल और कच्चा माल अलग-अलग',
                trailing: 'सभी देखें',
                onTap: () => widget.onOpen('Inventory control'),
              ),
              const SizedBox(height: 8),
              _ProductionSummary(
                oilLitres: store.oilStockLitres,
                khaliKg: store.khaliStockKg,
                seedKg: store.seedStockKg.toDouble(),
                onTap: () => widget.onOpen('Production batch'),
              ),
              const SizedBox(height: 8),
              _InventoryPanel(
                store: store,
                lowStock: lowStock,
                onTap: () => widget.onOpen('Inventory control'),
              ),
              const SizedBox(height: 14),
              _SectionHeader(
                title: 'बाजार भाव और विक्रय दर',
                subtitle: 'खरीद का बाजार भाव और ग्राहक विक्रय दर अलग हैं',
                onTap: () => widget.onOpen('Rates & costing'),
              ),
              const SizedBox(height: 8),
              _RatesPanel(
                products: store.products,
                marketRates: store.marketRates,
                onTap: () => widget.onOpen('Rates & costing'),
              ),
              const SizedBox(height: 14),
              _SectionHeader(
                title: 'लाभ-हानि की स्थिति',
                subtitle: 'लागत सत्यापित होने पर ही असली profit/loss',
                onTap: () => widget.onOpen('Profit & loss'),
              ),
              const SizedBox(height: 8),
              _ProfitIntegrityPanel(
                salesPaise: store.todaySalesPaise,
                expensesPaise: store.expensesPaise,
                contributionPaise: store.todayContributionPaise,
                onTap: () => widget.onOpen('Profit & loss'),
              ),
              const SizedBox(height: 14),
              _SectionHeader(
                title: 'त्वरित कार्य',
                subtitle: 'एक tap में रोज के काम',
                trailing: 'सभी मेनू',
                onTap: () => widget.onOpen('All plant modules'),
              ),
              const SizedBox(height: 8),
              _QuickActions(onOpen: widget.onOpen),
              const SizedBox(height: 14),
              _PromotionBanner(onTap: () => widget.onOpen('Rewards & QR')),
              const SizedBox(height: 14),
              _AlertsPanel(
                lowStock: lowStock,
                syncStatus: store.syncStatus,
                onOpen: widget.onOpen,
              ),
              const SizedBox(height: 14),
              _ActivityPanel(
                activity: store.activity,
                onTap: () => widget.onOpen('Activity & alerts'),
              ),
              const SizedBox(height: 10),
              if (today != null)
                Text(
                  'यह अवधि: ' + _dateLabel(today.date) +
                      ' तक · इस डिवाइस पर दर्ज बिक्री के आधार पर',
                  style: const TextStyle(
                    color: _Bpg.muted,
                    fontSize: 11,
                  ),
                ),
            ],
          );
        },
      );

  void _showProductDetail(_ProductMetric metric) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ProductDetailSheet(
        metric: metric,
        rangeDays: selectedRange,
      ),
    );
  }
}

class _Bpg {
  static const green = Color(0xFF0D5638);
  static const greenDeep = Color(0xFF073B28);
  static const greenSoft = Color(0xFFE7F2E9);
  static const gold = Color(0xFFE1B83F);
  static const goldInk = Color(0xFF73520C);
  static const goldSoft = Color(0xFFFFF3D0);
  static const cream = Color(0xFFFFF9EB);
  static const surface = Color(0xFFFFFEFA);
  static const ink = Color(0xFF28251E);
  static const muted = Color(0xFF746E61);
  static const line = Color(0xFFE8DDC6);
  static const amber = Color(0xFFD99A1E);
  static const blue = Color(0xFF3184B8);
  static const red = Color(0xFFB94E48);
  static const purple = Color(0xFF7651A7);
  static const teal = Color(0xFF168B82);
}

class _DashboardIntro extends StatelessWidget {
  const _DashboardIntro({required this.syncStatus, required this.onRefresh});
  final String syncStatus;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final live = syncStatus.startsWith('Live');
    final now = DateTime.now();
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 1),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'प्लांट डैशबोर्ड',
                  style: TextStyle(
                    color: _Bpg.greenDeep,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'मुख्य प्लांट · वाराणसी',
                  style: TextStyle(
                    color: _Bpg.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _dateLabel(now),
                style: const TextStyle(
                  color: _Bpg.ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: live ? _Bpg.greenSoft : _Bpg.goldSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 7,
                      color: live ? _Bpg.green : _Bpg.amber,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      live ? 'लाइव सिंक' : 'डेमो डेटा',
                      style: TextStyle(
                        color: live ? _Bpg.greenDeep : _Bpg.goldInk,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 3),
                    InkWell(
                      onTap: onRefresh,
                      child: const Icon(
                        Icons.sync_rounded,
                        color: _Bpg.greenDeep,
                        size: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrimaryKpis extends StatelessWidget {
  const _PrimaryKpis({
    required this.sales,
    required this.received,
    required this.due,
    required this.expenses,
    required this.onSales,
    required this.onDue,
    required this.onExpense,
  });

  final int sales, received, due, expenses;
  final VoidCallback onSales, onDue, onExpense;

  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.72,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _KpiCard(
            title: 'आज की बिक्री',
            value: _money(sales),
            foot: 'पोस्ट हुए बिलों का कुल',
            icon: Icons.shopping_cart_rounded,
            colors: const [Color(0xFF0E7440), Color(0xFF08482F)],
            onTap: onSales,
          ),
          _KpiCard(
            title: 'आज की वसूली',
            value: _money(received),
            foot: 'नकद + UPI + बैंक',
            icon: Icons.account_balance_wallet_rounded,
            colors: const [Color(0xFFE7B83F), Color(0xFFB57A12)],
            darkText: true,
            onTap: onSales,
          ),
          _KpiCard(
            title: 'आज का उधार',
            value: _money(due),
            foot: 'बिल में बाकी रकम',
            icon: Icons.handshake_rounded,
            colors: const [Color(0xFF8B4CA8), Color(0xFF59317C)],
            onTap: onDue,
          ),
          _KpiCard(
            title: 'आज का खर्च',
            value: _money(expenses),
            foot: 'इस डिवाइस पर दर्ज',
            icon: Icons.receipt_long_rounded,
            colors: const [Color(0xFFB95B3D), Color(0xFF86362E)],
            onTap: onExpense,
          ),
        ],
      );
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.foot,
    required this.icon,
    required this.colors,
    required this.onTap,
    this.darkText = false,
  });

  final String title, value, foot;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;
  final bool darkText;

  @override
  Widget build(BuildContext context) {
    final foreground = darkText ? _Bpg.greenDeep : Colors.white;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Ink(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(17),
            boxShadow: [
              BoxShadow(
                color: colors.last.withValues(alpha: .16),
                blurRadius: 9,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: foreground, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                foot,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground.withValues(alpha: .86),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  final String title, subtitle;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _Bpg.greenDeep,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _Bpg.muted,
                    fontSize: 11,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null)
            TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                foregroundColor: _Bpg.green,
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                trailing!,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11),
              ),
            ),
        ],
      );
}

class _FinanceStrip extends StatelessWidget {
  const _FinanceStrip({
    required this.sales,
    required this.received,
    required this.due,
    required this.discount,
    required this.discountedBills,
    required this.onTap,
  });

  final int sales, received, due, discount, discountedBills;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: _Bpg.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(color: _Bpg.line),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _FinanceLine(
                  label: 'कुल बिक्री',
                  value: _money(sales),
                  color: _Bpg.ink,
                  icon: Icons.receipt_long_outlined,
                ),
                const Divider(height: 14, color: _Bpg.line),
                _FinanceLine(
                  label: 'प्राप्त भुगतान',
                  value: _money(received),
                  color: _Bpg.green,
                  icon: Icons.check_circle_outline_rounded,
                ),
                const Divider(height: 14, color: _Bpg.line),
                _FinanceLine(
                  label: 'बाकी उधार',
                  value: _money(due),
                  color: _Bpg.red,
                  icon: Icons.pending_actions_rounded,
                ),
                const Divider(height: 14, color: _Bpg.line),
                _FinanceLine(
                  label: 'दी गई छूट / negotiated rate',
                  value: _money(discount) + ' · ' + discountedBills.toString() + ' बिल',
                  color: _Bpg.amber,
                  icon: Icons.local_offer_outlined,
                ),
                const Divider(height: 14, color: _Bpg.line),
                const _FinanceLine(
                  label: 'रिटर्न / वापसी',
                  value: 'रजिस्टर बाकी',
                  color: _Bpg.muted,
                  icon: Icons.assignment_return_outlined,
                ),
              ],
            ),
          ),
        ),
      );
}

class _FinanceLine extends StatelessWidget {
  const _FinanceLine({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label, value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: _Bpg.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      );
}

class _ProductMetric {
  _ProductMetric({required this.product});

  final Product product;
  double quantity = 0;
  int grossPaise = 0;
  int discountPaise = 0;
  int rateOverridePaise = 0;
  int receivedPaise = 0;
  int outstandingPaise = 0;
  int costPaise = 0;
  bool costKnown = true;
  int invoiceCount = 0;

  int? get grossContributionPaise =>
      costKnown ? grossPaise - costPaise : null;
}

class _ProductPerformancePanel extends StatelessWidget {
  const _ProductPerformancePanel({
    required this.metrics,
    required this.demo,
    required this.onOpen,
  });

  final List<_ProductMetric> metrics;
  final bool demo;
  final ValueChanged<_ProductMetric> onOpen;

  @override
  Widget build(BuildContext context) {
    final totalSales = metrics.fold<int>(0, (sum, item) => sum + item.grossPaise);
    final best = metrics.isEmpty || metrics.first.grossPaise == 0
        ? null
        : metrics.first;
    final visible = metrics.take(6).toList();
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _Bpg.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _Bpg.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'SKU के हिसाब से बिक्री और बकाया',
                  style: TextStyle(
                    color: _Bpg.greenDeep,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (demo)
                const _SmallTag(label: 'डेमो / लोकल', color: _Bpg.amber),
            ],
          ),
          const SizedBox(height: 5),
          const Row(
            children: [
              _LegendDot(color: _Bpg.green, label: 'प्राप्त'),
              SizedBox(width: 12),
              _LegendDot(color: _Bpg.amber, label: 'उधार बाकी'),
            ],
          ),
          const SizedBox(height: 10),
          if (visible.isEmpty || totalSales == 0)
            const _EmptyAnalytics(
              icon: Icons.bar_chart_rounded,
              title: 'अभी product-wise बिक्री दर्ज नहीं',
              detail:
                  'बिल पोस्ट होते ही हर product की मात्रा, बिक्री, वसूली और बकाया यहाँ दिखेगा।',
            )
          else
            Column(
              children: [
                for (var i = 0; i < visible.length; i++) ...[
                  if (i > 0) const Divider(height: 15, color: _Bpg.line),
                  _ProductSalesCard(
                    metric: visible[i],
                    rank: i + 1,
                    isBest: identical(visible[i], best),
                    onTap: () => onOpen(visible[i]),
                  ),
                ],
              ],
            ),
          if (visible.isNotEmpty && totalSales > 0) ...[
            const SizedBox(height: 6),
            const Text(
              'बिल-स्तर के भुगतान को product value के अनुपात में बाँटा गया है; इसे allocated outstanding समझें।',
              style: TextStyle(color: _Bpg.muted, fontSize: 10, height: 1.3),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProductSalesCard extends StatelessWidget {
  const _ProductSalesCard({
    required this.metric,
    required this.rank,
    required this.isBest,
    required this.onTap,
  });

  final _ProductMetric metric;
  final int rank;
  final bool isBest;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = metric.product;
    return Material(
      color: const Color(0xFFFFFCF4),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _ProductImage(product: p, size: 62),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _Bpg.ink,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            if (isBest)
                              const _SmallTag(
                                label: 'सबसे ज्यादा',
                                color: _Bpg.green,
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'बिक्री: ' + _quantity(metric.quantity) + ' ' + p.unit,
                          style: const TextStyle(
                            color: _Bpg.greenDeep,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'शुद्ध बिक्री: ' + _money(metric.grossPaise),
                          style: const TextStyle(
                            color: _Bpg.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _VerticalCollectionBar(
                      received: metric.receivedPaise,
                      due: metric.outstandingPaise,
                      total: metric.grossPaise,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: Column(
                      children: [
                        _AmountRow(
                          label: 'प्राप्त',
                          value: _money(metric.receivedPaise),
                          color: _Bpg.green,
                        ),
                        const SizedBox(height: 4),
                        _AmountRow(
                          label: 'दर में कमी',
                          value: _money(metric.rateOverridePaise),
                          color: _Bpg.red,
                        ),
                        const SizedBox(height: 4),
                        _AmountRow(
                          label: 'बिल छूट',
                          value: _money(metric.discountPaise),
                          color: _Bpg.red,
                        ),
                        const SizedBox(height: 4),
                        _AmountRow(
                          label: 'बकाया',
                          value: _money(metric.outstandingPaise),
                          color: _Bpg.amber,
                        ),
                        const SizedBox(height: 4),
                        _AmountRow(
                          label: metric.grossContributionPaise == null
                              ? 'लागत'
                              : metric.grossContributionPaise! < 0
                                  ? 'सकल नुकसान'
                                  : 'सकल योगदान',
                          value: metric.grossContributionPaise == null
                              ? 'लागत लंबित'
                              : _money(metric.grossContributionPaise!),
                          color: metric.grossContributionPaise == null
                              ? _Bpg.muted
                              : metric.grossContributionPaise! < 0
                                  ? _Bpg.red
                                  : _Bpg.green,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: _Bpg.muted,
                    size: 21,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerticalCollectionBar extends StatelessWidget {
  const _VerticalCollectionBar({
    required this.received,
    required this.due,
    required this.total,
  });

  final int received, due, total;

  @override
  Widget build(BuildContext context) {
    final denominator = math.max(total, 1).toDouble();
    final greenHeight = 58.0 * received / denominator;
    final amberHeight = 58.0 * due / denominator;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: 30,
          height: 64,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0xFFF0EBDD),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: _Bpg.line),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (due > 0)
                Container(
                  height: math.max(3.0, amberHeight).toDouble(),
                  decoration: const BoxDecoration(
                    color: _Bpg.amber,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
              if (received > 0)
                Container(
                  height: math.max(3.0, greenHeight).toDouble(),
                  decoration: const BoxDecoration(
                    color: _Bpg.green,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 7),
        const Expanded(
          child: Text(
            'वर्टिकल भुगतान ग्राफ',
            style: TextStyle(
              color: _Bpg.muted,
              fontSize: 10,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: _Bpg.muted, fontSize: 11),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ],
      );
}

class _ProductDetailSheet extends StatelessWidget {
  const _ProductDetailSheet({
    required this.metric,
    required this.rangeDays,
  });

  final _ProductMetric metric;
  final int rangeDays;

  @override
  Widget build(BuildContext context) {
    final p = metric.product;
    return DraggableScrollableSheet(
      initialChildSize: .74,
      minChildSize: .52,
      maxChildSize: .94,
      builder: (context, controller) => Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
        decoration: const BoxDecoration(
          color: _Bpg.cream,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: ListView(
          controller: controller,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: _Bpg.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _ProductImage(product: p, size: 82),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name,
                        style: const TextStyle(
                          color: _Bpg.greenDeep,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'पिछले ' + rangeDays.toString() + ' दिन',
                        style: const TextStyle(color: _Bpg.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _DetailMetric(label: 'कुल मात्रा बिकी', value: _quantity(metric.quantity) + ' ' + p.unit),
            _DetailMetric(label: 'Negotiated rate difference', value: _money(metric.rateOverridePaise)),
            _DetailMetric(label: 'Invoice discount allocated', value: _money(metric.discountPaise)),
            _DetailMetric(label: 'शुद्ध बिक्री मूल्य', value: _money(metric.grossPaise)),
            _DetailMetric(label: 'प्राप्त भुगतान (allocated)', value: _money(metric.receivedPaise)),
            _DetailMetric(label: 'बकाया (allocated)', value: _money(metric.outstandingPaise)),
            _DetailMetric(label: 'बिल लाइन की संख्या', value: metric.invoiceCount.toString()),
            _DetailMetric(
              label: metric.grossContributionPaise == null
                  ? 'सकल योगदान'
                  : metric.grossContributionPaise! < 0
                      ? 'सकल नुकसान'
                      : 'सकल योगदान',
              value: metric.grossContributionPaise == null
                  ? 'लागत snapshot उपलब्ध नहीं'
                  : _money(metric.grossContributionPaise!),
            ),
            const SizedBox(height: 12),
            const _EmptyAnalytics(
              icon: Icons.receipt_long_outlined,
              title: 'वापसी / refund का SKU linkage अभी उपलब्ध नहीं',
              detail:
                  'Return ledger लागू होने पर original invoice और product के साथ मात्रा तथा refund यहाँ दिखेगा।',
            ),
            const SizedBox(height: 8),
            const _EmptyAnalytics(
              icon: Icons.account_balance_outlined,
              title: 'यह सकल product contribution है, अंतिम net profit नहीं',
              detail:
                  'अंतिम परिचालन लाभ के लिए plant overhead, बिजली, मजदूरी, पैकिंग और inventory valuation भी घटेंगे।',
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(color: _Bpg.muted, fontSize: 13),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                color: _Bpg.ink,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );
}

class _DayMetric {
  _DayMetric({required this.date});
  final DateTime date;
  int salesPaise = 0;
  int receivedPaise = 0;
  int outstandingPaise = 0;
}

class _SalesTrendPanel extends StatefulWidget {
  const _SalesTrendPanel({
    required this.days,
    required this.selectedRange,
    required this.selectedIndex,
    required this.onRangeChanged,
    required this.onDaySelected,
  });

  final List<_DayMetric> days;
  final int selectedRange, selectedIndex;
  final ValueChanged<int> onRangeChanged;
  final ValueChanged<int> onDaySelected;

  @override
  State<_SalesTrendPanel> createState() => _SalesTrendPanelState();
}

class _SalesTrendPanelState extends State<_SalesTrendPanel> {
  @override
  Widget build(BuildContext context) {
    final hasSales = widget.days.any((day) => day.salesPaise > 0);
    final selected = widget.days.isEmpty
        ? null
        : widget.days[widget.selectedIndex.clamp(0, widget.days.length - 1).toInt()];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _Bpg.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _Bpg.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final days in [7, 30, 90, 180, 365])
                ChoiceChip(
                  label: Text(_rangeLabel(days)),
                  selected: widget.selectedRange == days,
                  onSelected: (_) => widget.onRangeChanged(days),
                  visualDensity: VisualDensity.compact,
                  labelStyle: TextStyle(
                    color: widget.selectedRange == days
                        ? Colors.white
                        : _Bpg.greenDeep,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                  selectedColor: _Bpg.green,
                  backgroundColor: _Bpg.cream,
                  side: BorderSide(color: _Bpg.line),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (selected != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: _Bpg.greenSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _dateLabel(selected.date),
                      style: const TextStyle(
                        color: _Bpg.greenDeep,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    _money(selected.salesPaise),
                    style: const TextStyle(
                      color: _Bpg.greenDeep,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 9),
          SizedBox(
            height: 156,
            child: LayoutBuilder(
              builder: (context, constraints) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  final width = math.max(1.0, constraints.maxWidth);
                  final index = (details.localPosition.dx /
                          width *
                          widget.days.length)
                      .floor()
                      .clamp(0, widget.days.length - 1)
                      .toInt();
                  widget.onDaySelected(index);
                },
                child: CustomPaint(
                  painter: _SalesBarsPainter(
                    days: widget.days,
                    selectedIndex: widget.selectedIndex,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          if (!hasSales)
            const Text(
              'इस अवधि में दर्ज bill नहीं हैं; बिक्री आते ही graph भर जाएगा।',
              style: TextStyle(color: _Bpg.muted, fontSize: 11),
            ),
          const SizedBox(height: 6),
          const Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _LegendDot(color: _Bpg.green, label: 'कुल बिक्री'),
              _LegendDot(color: _Bpg.blue, label: 'वसूली'),
              _LegendDot(color: _Bpg.amber, label: 'बकाया'),
            ],
          ),
        ],
      ),
    );
  }
}

class _SalesBarsPainter extends CustomPainter {
  _SalesBarsPainter({
    required this.days,
    required this.selectedIndex,
  });

  final List<_DayMetric> days;
  final int selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (days.isEmpty || size.isEmpty) return;
    final maxValue = days.fold<int>(
      1,
      (max, day) => day.salesPaise > max ? day.salesPaise : max,
    );
    final left = 8.0;
    final top = 10.0;
    final bottom = 28.0;
    final plotHeight = size.height - top - bottom;
    final plotWidth = size.width - left * 2;
    final gridPaint = Paint()
      ..color = _Bpg.line
      ..strokeWidth = 1;
    for (var line = 0; line < 4; line++) {
      final y = top + plotHeight * line / 3;
      canvas.drawLine(Offset(left, y), Offset(size.width - left, y), gridPaint);
    }
    final slot = plotWidth / days.length;
    final barWidth = math.min(20.0, slot * .56).toDouble();
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );
    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      final x = left + slot * i + slot / 2;
      final salesHeight = plotHeight * day.salesPaise / maxValue;
      final receivedHeight = plotHeight * day.receivedPaise / maxValue;
      final dueHeight = plotHeight * day.outstandingPaise / maxValue;
      final barTop = top + plotHeight - salesHeight;
      final receivedTop = top + plotHeight - receivedHeight;
      final dueTop = top + plotHeight - dueHeight;
      final isSelected = i == selectedIndex;
      final rect = Rect.fromLTWH(
        x - barWidth / 2,
        barTop,
        barWidth,
        math.max(2, salesHeight).toDouble(),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        Paint()
          ..color = isSelected ? _Bpg.green : _Bpg.green.withValues(alpha: .76),
      );
      if (receivedHeight > 0) {
        canvas.drawRect(
          Rect.fromLTWH(
            x - barWidth / 2 + 2,
            receivedTop,
            barWidth / 2 - 2,
            math.max(2, receivedHeight).toDouble(),
          ),
          Paint()..color = _Bpg.blue,
        );
      }
      if (dueHeight > 0) {
        canvas.drawRect(
          Rect.fromLTWH(
            x,
            dueTop,
            barWidth / 2 - 2,
            math.max(2, dueHeight).toDouble(),
          ),
          Paint()..color = _Bpg.amber,
        );
      }
      if (isSelected) {
        canvas.drawCircle(
          Offset(x, barTop),
          4,
          Paint()
            ..color = _Bpg.gold
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      final dayLabel = days.length <= 30
          ? (i == 0 || i == days.length - 1 || i % math.max(1, days.length ~/ 6) == 0)
              ? day.date.day.toString()
              : ''
          : (i == 0 || i == days.length - 1 || i % math.max(1, days.length ~/ 6) == 0)
              ? _monthShort(day.date.month)
              : '';
      textPainter.text = TextSpan(
        text: dayLabel,
        style: const TextStyle(color: _Bpg.muted, fontSize: 9),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, size.height - 18),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SalesBarsPainter oldDelegate) =>
      oldDelegate.days != days || oldDelegate.selectedIndex != selectedIndex;
}

class _ProductionSummary extends StatelessWidget {
  const _ProductionSummary({
    required this.oilLitres,
    required this.khaliKg,
    required this.seedKg,
    required this.onTap,
  });

  final double oilLitres, khaliKg, seedKg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: _Bpg.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: _Bpg.line),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _ProductionLine(
                  icon: Icons.grain_rounded,
                  title: 'सरसों बीज दर्ज इनपुट',
                  amount: seedKg > 0 ? _quantity(seedKg) + ' kg' : 'अभी दर्ज नहीं',
                  color: _Bpg.amber,
                ),
                const Divider(height: 14, color: _Bpg.line),
                _ProductionLine(
                  icon: Icons.water_drop_rounded,
                  title: 'तेल उत्पादन / उपलब्ध bulk',
                  amount: oilLitres > 0 ? _quantity(oilLitres) + ' लीटर' : 'अभी दर्ज नहीं',
                  color: _Bpg.gold,
                ),
                const Divider(height: 14, color: _Bpg.line),
                _ProductionLine(
                  icon: Icons.grass_rounded,
                  title: 'खली उत्पादन / उपलब्ध',
                  amount: khaliKg > 0 ? _quantity(khaliKg) + ' kg' : 'अभी दर्ज नहीं',
                  color: _Bpg.green,
                ),
                const SizedBox(height: 6),
                const _SmallTag(
                  label: 'kg और litre अलग-अलग ledger में',
                  color: _Bpg.teal,
                ),
              ],
            ),
          ),
        ),
      );
}

class _ProductionLine extends StatelessWidget {
  const _ProductionLine({
    required this.icon,
    required this.title,
    required this.amount,
    required this.color,
  });

  final IconData icon;
  final String title, amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _Bpg.ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            amount,
            style: const TextStyle(
              color: _Bpg.greenDeep,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      );
}

class _InventoryPanel extends StatelessWidget {
  const _InventoryPanel({
    required this.store,
    required this.lowStock,
    required this.onTap,
  });

  final PlantStore store;
  final List<Product> lowStock;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _Bpg.surface,
        border: Border.all(color: _Bpg.line),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.inventory_2_rounded, color: _Bpg.green),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'तैयार माल · SKU अनुसार',
                  style: TextStyle(
                    color: _Bpg.greenDeep,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton(
                onPressed: onTap,
                child: const Text('पूरा स्टॉक'),
              ),
            ],
          ),
          for (final product in store.products.where((p) => p.isSaleable))
            _StockLine(
              product: product,
              quantity: store.stockOf(product),
              onTap: onTap,
            ),
          const Divider(color: _Bpg.line, height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'कच्चा माल / Packaging / बोरी',
                  style: TextStyle(
                    color: _Bpg.greenDeep,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const _SmallTag(label: 'अलग SKU जोड़ें', color: _Bpg.amber),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'सरसों बीज, खाली जार, खाली बोतल, पाउच, caps, labels, carton, भरी खली बोरी और खाली बोरी को अलग-अलग stock item के रूप में configure करें। इनके बिना संख्या अनुमान से नहीं दिखाई जाएगी।',
            style: TextStyle(color: _Bpg.muted, fontSize: 11, height: 1.35),
          ),
          if (lowStock.isNotEmpty) ...[
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0E6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: _Bpg.red),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      lowStock.length.toString() + ' SKU reorder level पर या उससे नीचे हैं',
                      style: const TextStyle(
                        color: _Bpg.red,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StockLine extends StatelessWidget {
  const _StockLine({
    required this.product,
    required this.quantity,
    required this.onTap,
  });

  final Product product;
  final double quantity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final threshold = product.reorderAt;
    final ratio = threshold <= 0 ? .6 : (quantity / (threshold * 2)).clamp(0.0, 1.0).toDouble();
    final low = threshold > 0 && quantity <= threshold;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            _ProductImage(product: product, size: 44),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _Bpg.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 6,
                      backgroundColor: const Color(0xFFEDE7D9),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        low ? _Bpg.red : _Bpg.green,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              _quantity(quantity) + ' ' + product.stockUnit,
              style: TextStyle(
                color: low ? _Bpg.red : _Bpg.greenDeep,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RatesPanel extends StatelessWidget {
  const _RatesPanel({
    required this.products,
    required this.marketRates,
    required this.onTap,
  });

  final List<Product> products;
  final List<MarketRateRecord> marketRates;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<MarketRateRecord>>{};
    for (final rate in marketRates) {
      (grouped[rate.material] ??= <MarketRateRecord>[]).add(rate);
    }
    final latestRates = grouped.values
        .map((items) => items..sort(
              (a, b) => b.effectiveAt.compareTo(a.effectiveAt),
            ))
        .toList(growable: false);
    final saleable = products.where((p) => p.isSaleable).toList();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _Bpg.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Bpg.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.price_change_rounded, color: _Bpg.amber),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'आज का बाजार भाव',
                  style: TextStyle(
                    color: _Bpg.greenDeep,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton(
                onPressed: onTap,
                child: const Text('भाव इतिहास'),
              ),
            ],
          ),
          if (latestRates.isEmpty)
            const _EmptyAnalytics(
              icon: Icons.query_stats_rounded,
              title: 'बाजार भाव अभी दर्ज नहीं',
              detail:
                  'सरसों बीज, खुला तेल और खली के आज तथा पिछले भाव Rate Register में दर्ज होने पर यहाँ तुलना और trend दिखेगा।',
            )
          else
            for (final rates in latestRates)
              _MarketRateLine(latest: rates.first, previous: rates.length > 1 ? rates[1] : null),
          const Divider(color: _Bpg.line, height: 18),
          const Text(
            'ग्राहक विक्रय दर · Product Master',
            style: TextStyle(
              color: _Bpg.greenDeep,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          for (final product in saleable)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      style: const TextStyle(
                        color: _Bpg.ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    _money(product.ratePaise) + ' / ' + product.unit,
                    style: const TextStyle(
                      color: _Bpg.greenDeep,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MarketRateLine extends StatelessWidget {
  const _MarketRateLine({required this.latest, required this.previous});

  final MarketRateRecord latest;
  final MarketRateRecord? previous;

  @override
  Widget build(BuildContext context) {
    final old = previous;
    final difference = old == null ? null : latest.ratePaise - old.ratePaise;
    final color = difference == null || difference == 0
        ? _Bpg.muted
        : difference > 0
            ? _Bpg.green
            : _Bpg.red;
    final latestLabel = latest.effectiveAt.day.toString().padLeft(2, '0') +
        '/' +
        latest.effectiveAt.month.toString().padLeft(2, '0');
    final previousLabel = old == null
        ? 'पिछली दर उपलब्ध नहीं'
        : _money(old.ratePaise) + ' · ' +
            old.effectiveAt.day.toString().padLeft(2, '0') +
            '/' +
            old.effectiveAt.month.toString().padLeft(2, '0');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.grain_rounded, color: _Bpg.amber, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  latest.material,
                  style: const TextStyle(
                    color: _Bpg.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'पिछली: ' + previousLabel,
                  style: const TextStyle(color: _Bpg.muted, fontSize: 10),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _money(latest.ratePaise) + ' / ' + latest.unit,
                style: const TextStyle(
                  color: _Bpg.greenDeep,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (difference != null)
                    Icon(
                      difference > 0
                          ? Icons.arrow_upward_rounded
                          : difference < 0
                              ? Icons.arrow_downward_rounded
                              : Icons.remove_rounded,
                      color: color,
                      size: 13,
                    ),
                  Text(
                    difference == null
                        ? latestLabel + (latest.isVerified ? ' · सत्यापित' : ' · अप्रमाणित')
                        : (difference > 0 ? '+' : '') +
                            _money(difference) +
                            ' बदलाव',
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfitIntegrityPanel extends StatelessWidget {
  const _ProfitIntegrityPanel({
    required this.salesPaise,
    required this.expensesPaise,
    required this.contributionPaise,
    required this.onTap,
  });

  final int salesPaise, expensesPaise;
  final int? contributionPaise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: _Bpg.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: _Bpg.line),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _FinanceLine(
                  label: 'शुद्ध बिक्री',
                  value: _money(salesPaise),
                  color: _Bpg.ink,
                  icon: Icons.point_of_sale_rounded,
                ),
                const Divider(color: _Bpg.line, height: 13),
                _FinanceLine(
                  label: 'दर्ज खर्च',
                  value: _money(expensesPaise),
                  color: _Bpg.red,
                  icon: Icons.receipt_long_rounded,
                ),
                const Divider(color: _Bpg.line, height: 13),
                _FinanceLine(
                  label: 'अनुमानित योगदान',
                  value: contributionPaise == null
                      ? 'लागत लंबित'
                      : _money(contributionPaise!),
                  color: _Bpg.green,
                  icon: Icons.trending_up_rounded,
                ),
                const SizedBox(height: 9),
                const _SmallTag(
                  label: 'अंतिम P&L के लिए cost & inventory valuation चाहिए',
                  color: _Bpg.amber,
                ),
              ],
            ),
          ),
        ),
      );
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onOpen});
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    const actions = <(String, IconData, Color, String)>[
      ('नई बिक्री', Icons.point_of_sale_rounded, _Bpg.green, 'Create sale'),
      ('उत्पादन', Icons.factory_rounded, _Bpg.amber, 'Production batch'),
      ('स्टॉक जोड़ें', Icons.add_box_rounded, _Bpg.blue, 'Stock inward'),
      ('स्टॉक घटाएँ', Icons.indeterminate_check_box_rounded, _Bpg.red, 'Stock adjustment'),
      ('ग्राहक वसूली', Icons.person_add_alt_1_rounded, _Bpg.purple, 'Customers & receivables'),
      ('खरीद', Icons.local_shipping_rounded, _Bpg.teal, 'Purchases'),
      ('खर्च दर्ज', Icons.receipt_long_rounded, _Bpg.amber, 'Expenses & payments'),
      ('रिपोर्ट', Icons.query_stats_rounded, _Bpg.green, 'Reports & analytics'),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: actions.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        childAspectRatio: .94,
        crossAxisSpacing: 7,
        mainAxisSpacing: 7,
      ),
      itemBuilder: (context, index) {
        final item = actions[index];
        return Material(
          color: _Bpg.surface,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: () => onOpen(item.$4),
            borderRadius: BorderRadius.circular(13),
            child: Container(
              padding: const EdgeInsets.fromLTRB(4, 9, 4, 7),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: _Bpg.line),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item.$2, color: item.$3, size: 25),
                  const SizedBox(height: 5),
                  Text(
                    item.$1,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: const TextStyle(
                      color: _Bpg.ink,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PromotionBanner extends StatelessWidget {
  const _PromotionBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 13, 12, 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0D4B31), Color(0xFF1A7244), Color(0xFFE8B93E)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: _Bpg.greenDeep.withValues(alpha: .18),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'विशेष ऑफर',
                        style: TextStyle(
                          color: _Bpg.gold,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        '1 लीटर पैकेट पर',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Text(
                        '₹10 तक की छूट',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Owner द्वारा नियंत्रित · validity और customer group सहित',
                        style: TextStyle(color: Colors.white70, fontSize: 9),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: SizedBox(
                    height: 108,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          left: 0,
                          bottom: 1,
                          child: _ProductImageAsset(
                            asset: 'assets/images/product_1l_pouch.png',
                            size: 90,
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: _ProductImageAsset(
                            asset: 'assets/images/product_5l_jar.png',
                            size: 98,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _AlertsPanel extends StatelessWidget {
  const _AlertsPanel({
    required this.lowStock,
    required this.syncStatus,
    required this.onOpen,
  });

  final List<Product> lowStock;
  final String syncStatus;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _Bpg.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Bpg.line),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active_rounded, color: _Bpg.red),
                const SizedBox(width: 7),
                const Expanded(
                  child: Text(
                    'महत्वपूर्ण अलर्ट',
                    style: TextStyle(
                      color: _Bpg.greenDeep,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => onOpen('Activity & alerts'),
                  child: const Text('सभी देखें'),
                ),
              ],
            ),
            if (lowStock.isEmpty)
              const _AlertRow(
                title: 'कोई SKU reorder सीमा से नीचे नहीं',
                detail: 'Threshold सही configure होने पर alert सक्रिय होगा',
                icon: Icons.check_circle_outline_rounded,
                color: _Bpg.green,
              )
            else
              for (final product in lowStock.take(4))
                _AlertRow(
                  title: product.name + ' का स्टॉक कम',
                  detail: 'उपलब्ध: ' +
                      _quantity(product.openingStock) +
                      ' ' +
                      product.stockUnit,
                  icon: Icons.warning_amber_rounded,
                  color: _Bpg.red,
                ),
            const Divider(color: _Bpg.line, height: 13),
            _AlertRow(
              title: syncStatus.startsWith('Live')
                  ? 'Workspace live connection'
                  : 'ऐप demo / local mode में है',
              detail: syncStatus,
              icon: Icons.sync_rounded,
              color: syncStatus.startsWith('Live') ? _Bpg.green : _Bpg.amber,
            ),
          ],
        ),
      );
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({
    required this.title,
    required this.detail,
    required this.icon,
    required this.color,
  });

  final String title, detail;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _Bpg.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: const TextStyle(
                      color: _Bpg.muted,
                      fontSize: 10,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _ActivityPanel extends StatelessWidget {
  const _ActivityPanel({required this.activity, required this.onTap});
  final List<String> activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _Bpg.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Bpg.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'आज की गतिविधि',
                    style: TextStyle(
                      color: _Bpg.greenDeep,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                TextButton(onPressed: onTap, child: const Text('पूरा देखें')),
              ],
            ),
            if (activity.isEmpty)
              const Text(
                'अभी कोई नई गतिविधि दर्ज नहीं।',
                style: TextStyle(color: _Bpg.muted, fontSize: 12),
              )
            else
              for (final item in activity.take(4))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.circle, size: 6, color: _Bpg.gold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          item,
                          style: const TextStyle(
                            color: _Bpg.ink,
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      );
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.product, required this.size});
  final Product product;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = _assetForProduct(product);
    return _ProductImageAsset(
      asset: asset,
      size: size,
      fallback: _fallbackIcon(product),
    );
  }
}

class _ProductImageAsset extends StatelessWidget {
  const _ProductImageAsset({
    required this.asset,
    required this.size,
    this.fallback = Icons.inventory_2_rounded,
  });

  final String asset;
  final double size;
  final IconData fallback;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => Container(
            decoration: BoxDecoration(
              color: _Bpg.goldSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(fallback, color: _Bpg.green, size: size * .5),
          ),
        ),
      );
}

String _assetForProduct(Product product) {
  final id = product.id.toLowerCase();
  final name = product.name.toLowerCase();
  if (id.contains('5l') || name.contains('5 litre') || name.contains('5 liter')) {
    return 'assets/images/product_5l_jar.png';
  }
  if (id.contains('1l') || name.contains('1 litre') || name.contains('1 liter')) {
    return 'assets/images/product_1l_pouch.png';
  }
  if (id.contains('500') || name.contains('500')) {
    return 'assets/images/product_500ml_bottle.png';
  }
  if (id.contains('khali') || name.contains('khali')) {
    return 'assets/images/product_khali.png';
  }
  if (id.contains('loose') || name.contains('loose')) {
    return 'assets/images/product_loose_oil.png';
  }
  return 'assets/images/product_mustard_seed_sack.png';
}

IconData _fallbackIcon(Product product) {
  final name = product.name.toLowerCase();
  if (name.contains('khali')) return Icons.grass_rounded;
  if (name.contains('oil') || name.contains('tel')) return Icons.water_drop_rounded;
  if (name.contains('seed') || name.contains('beej')) return Icons.grain_rounded;
  return Icons.inventory_2_rounded;
}

class _SmallTag extends StatelessWidget {
  const _SmallTag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.w900,
          ),
        ),
      );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(color: _Bpg.muted, fontSize: 10),
          ),
        ],
      );
}

class _EmptyAnalytics extends StatelessWidget {
  const _EmptyAnalytics({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title, detail;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFAEF),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _Bpg.line),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: _Bpg.amber, size: 21),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: _Bpg.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: const TextStyle(
                      color: _Bpg.muted,
                      fontSize: 10,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

String _dateLabel(DateTime date) {
  const months = [
    'जनवरी', 'फरवरी', 'मार्च', 'अप्रैल', 'मई', 'जून',
    'जुलाई', 'अगस्त', 'सितंबर', 'अक्टूबर', 'नवंबर', 'दिसंबर',
  ];
  const weekdays = [
    'सोमवार', 'मंगलवार', 'बुधवार', 'गुरुवार', 'शुक्रवार', 'शनिवार', 'रविवार',
  ];
  final weekday = weekdays[(date.weekday + 6) % 7];
  return date.day.toString() + ' ' + months[date.month - 1] + ' ' +
      date.year.toString() + ' · ' + weekday;
}

String _monthShort(int month) {
  const months = ['जन', 'फर', 'मार्च', 'अप्रै', 'मई', 'जून', 'जुल', 'अग', 'सित', 'अक्टू', 'नव', 'दिस'];
  return months[month - 1];
}

String _rangeLabel(int days) {
  if (days == 7) return '7 दिन';
  if (days == 30) return '30 दिन';
  if (days == 90) return '90 दिन';
  if (days == 180) return '6 माह';
  return '1 वर्ष';
}

String _quantity(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(2);
}

String _money(int paise) {
  final value = (paise / 100).round().abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < value.length; i++) {
    buffer.write(value[i]);
    final remaining = value.length - i - 1;
    if (remaining > 0 && (remaining == 3 || (remaining > 3 && (remaining - 3) % 2 == 0))) {
      buffer.write(',');
    }
  }
  return (paise < 0 ? '-₹' : '₹') + buffer.toString();
}
