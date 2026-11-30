import 'package:flutter/material.dart';

void main() => runApp(const BanarasPlantApp());

class BanarasPlantApp extends StatelessWidget {
  const BanarasPlantApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Banaras Pure Gold',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFFFF9E9),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF70232D),
            brightness: Brightness.light,
            surface: const Color(0xFFFFF9E9),
          ),
        ),
        home: const PlantShell(),
      );
}

class PlantShell extends StatefulWidget {
  const PlantShell({super.key});
  @override
  State<PlantShell> createState() => _PlantShellState();
}

class _PlantShellState extends State<PlantShell> {
  int selected = 0;
  static const pages = [OverviewPage(), ProductionPage(), SalesPage(), ReportsPage(), MorePage()];
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: KeyedSubtree(key: ValueKey(selected), child: pages[selected]),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          height: 68,
          selectedIndex: selected,
          backgroundColor: Colors.white,
          indicatorColor: const Color(0xFFF6E8B8),
          onDestinationSelected: (value) => setState(() => selected = value),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.factory_outlined), selectedIcon: Icon(Icons.factory), label: 'Production'),
            NavigationDestination(icon: Icon(Icons.point_of_sale_outlined), selectedIcon: Icon(Icons.point_of_sale), label: 'Sales'),
            NavigationDestination(icon: Icon(Icons.query_stats_outlined), selectedIcon: Icon(Icons.query_stats), label: 'Reports'),
            NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.grid_view), label: 'More'),
          ],
        ),
      );
}

class OverviewPage extends StatelessWidget {
  const OverviewPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: maroon, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.water_drop, color: gold)),
            const SizedBox(width: 10),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('BANARAS PURE GOLD', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: maroon, letterSpacing: .35)),
              Text('Plant Intelligence • Varanasi', style: smallText),
            ])),
            IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded)),
          ]),
          const SizedBox(height: 18),
          Row(children: [
            const Expanded(child: Text('Plant Overview', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: ink))),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: border)), child: const Row(children: [Icon(Icons.calendar_today, size: 13), SizedBox(width: 6), Text('Today', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600))])),
          ]),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [maroon, Color(0xFF8E3D37)], begin: Alignment.topLeft, end: Alignment.bottomRight), boxShadow: const [BoxShadow(color: Color(0x2270232D), blurRadius: 18, offset: Offset(0, 8))]),
            child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Text("TODAY'S BUSINESS", style: TextStyle(color: Color(0xFFFFE7A2), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1)), Spacer(), DemoPill()]),
              SizedBox(height: 8),
              Text('₹ 1,24,850', style: TextStyle(color: Colors.white, fontSize: 29, fontWeight: FontWeight.w700)),
              Text('Sales value • Sample data only', style: TextStyle(color: Color(0xFFF2DCD2), fontSize: 11)),
              SizedBox(height: 16),
              Row(children: [
                Expanded(child: SummaryMetric(label: 'Oil Produced', value: '1,420 L')),
                Expanded(child: SummaryMetric(label: 'Khali Produced', value: '860 kg')),
                Expanded(child: SummaryMetric(label: 'Expenses', value: '₹18,400')),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          const Row(children: [
            Expanded(child: MetricTile(title: 'Collections', value: '₹98,500', note: 'Cash + bank', icon: Icons.account_balance_wallet_outlined)),
            SizedBox(width: 10),
            Expanded(child: MetricTile(title: 'Khali Rate', value: '₹30/kg', note: 'Demo market rate', icon: Icons.grass)),
          ]),
          const SizedBox(height: 10),
          const Row(children: [
            Expanded(child: MetricTile(title: 'Seed Used', value: '4,260 kg', note: 'Production input', icon: Icons.grain)),
            SizedBox(width: 10),
            Expanded(child: MetricTile(title: 'Net Result', value: 'Provisional', note: 'Stock not reconciled', icon: Icons.insights)),
          ]),
          const SizedBox(height: 18),
          const SectionHeading(title: 'Production & Sales Trend', trailing: 'Last 7 days'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
            decoration: cardDecoration,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [LegendDot(color: maroon, label: 'Sales'), SizedBox(width: 14), LegendDot(color: gold, label: 'Production')]),
              const SizedBox(height: 10),
              SizedBox(height: 126, child: CustomPaint(painter: TrendPainter(), child: const SizedBox.expand())),
              const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('24 Nov', style: smallText), Text('26 Nov', style: smallText), Text('28 Nov', style: smallText), Text('30 Nov', style: smallText)]),
            ]),
          ),
          const SizedBox(height: 18),
          const SectionHeading(title: 'Quick Entries', trailing: 'Add records'),
          const SizedBox(height: 9),
          const Row(children: [
            Expanded(child: QuickAction(icon: Icons.add_shopping_cart, label: 'Record Sale')),
            SizedBox(width: 8),
            Expanded(child: QuickAction(icon: Icons.precision_manufacturing_outlined, label: 'Production')),
            SizedBox(width: 8),
            Expanded(child: QuickAction(icon: Icons.receipt_long_outlined, label: 'Add Expense')),
          ]),
          const SizedBox(height: 18),
          const SectionHeading(title: 'Plant Watch', trailing: 'Demo alerts'),
          const SizedBox(height: 8),
          const AlertRow(icon: Icons.inventory_2_outlined, title: 'Packaging stock needs review', detail: 'Enter actual opening and closing stock'),
          const AlertRow(icon: Icons.price_change_outlined, title: 'Khali rate in sample data', detail: '₹30/kg • not a live market feed'),
        ],
      );
}

class ProductionPage extends StatelessWidget {
  const ProductionPage({super.key});
  @override
  Widget build(BuildContext context) => const ModulePage(title: 'Production', subtitle: 'Batch, shift and yield records', icon: Icons.factory_outlined, metrics: [('Seed Input', '4,260 kg'), ('Oil Output', '1,420 L'), ('Khali Output', '860 kg')], actions: ['New production batch', 'Shift register', 'Yield configuration', 'Production history']);
}

class SalesPage extends StatelessWidget {
  const SalesPage({super.key});
  @override
  Widget build(BuildContext context) => const ModulePage(title: 'Sales & Dispatch', subtitle: 'Invoices, collections and outstanding', icon: Icons.point_of_sale_outlined, metrics: [('Sales Today', '₹1,24,850'), ('Collected', '₹98,500'), ('Outstanding', '₹26,350')], actions: ['Create invoice', '500 ml bottle', '1 L pouch', '5 L jar', 'Carton (10 × 1 L)', 'Loose oil', 'Sales register']);
}

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});
  @override
  Widget build(BuildContext context) => const ModulePage(title: 'Reports & Analytics', subtitle: 'Hourly to yearly business trends', icon: Icons.query_stats_outlined, metrics: [('Period', 'Last 30 days'), ('Sales Trend', '+8.4%'), ('Yield Trend', 'Demo')], actions: ['Hourly analysis', 'Daily report', 'Monthly comparison', 'Six-month analysis', 'Yearly summary', 'Profit & Loss', 'Export CSV']);
}

class MorePage extends StatelessWidget {
  const MorePage({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Plant Modules', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: ink)),
        const SizedBox(height: 4),
        const Text('Manage every part of plant operations', style: smallText),
        const SizedBox(height: 14),
        const ModuleGrid(),
      ]);
}

class ModulePage extends StatelessWidget {
  const ModulePage({super.key, required this.title, required this.subtitle, required this.icon, required this.metrics, required this.actions});
  final String title, subtitle;
  final IconData icon;
  final List<(String, String)> metrics;
  final List<String> actions;
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [Icon(icon, color: maroon), const SizedBox(width: 9), Expanded(child: Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: ink)))]),
        const SizedBox(height: 4),
        Text(subtitle, style: smallText),
        const SizedBox(height: 16),
        Row(children: [for (final metric in metrics) Expanded(child: Padding(padding: const EdgeInsets.only(right: 7), child: Container(padding: const EdgeInsets.all(10), decoration: cardDecoration, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(metric.$1, style: smallText), const SizedBox(height: 7), FittedBox(fit: BoxFit.scaleDown, child: Text(metric.$2, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: maroon)))]))))]),
        const SizedBox(height: 18),
        const DemoPill(),
        const SizedBox(height: 10),
        for (final action in actions)
          Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: const BorderSide(color: border)),
            child: ListTile(dense: true, leading: const Icon(Icons.article_outlined, color: Color(0xFF8E3D37)), title: Text(action, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)), trailing: const Icon(Icons.chevron_right, size: 18), onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$action workflow is in the next implementation stage.')))),
          ),
        const SizedBox(height: 8),
        const Text('Demo figures only. Connect verified plant records before business use.', style: smallText),
      ]);
}

class ModuleGrid extends StatelessWidget {
  const ModuleGrid({super.key});
  static const items = [
    ('Khali Management', Icons.grass), ('Market Rates', Icons.currency_rupee),
    ('Expenses', Icons.receipt_long), ('Profit & Loss', Icons.account_balance),
    ('Inventory', Icons.inventory_2), ('Staff & Payroll', Icons.groups_2),
    ('Reports', Icons.bar_chart), ('Settings', Icons.settings_outlined),
  ];
  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.42),
        itemBuilder: (context, index) => InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${items[index].$1} is planned for the next module pass.'))),
          child: Container(padding: const EdgeInsets.all(13), decoration: cardDecoration, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Icon(items[index].$2, color: const Color(0xFF8E3D37), size: 22), Text(items[index].$1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: ink)), const Icon(Icons.arrow_outward, size: 14, color: muted)])),
        ),
      );
}

class SummaryMetric extends StatelessWidget {
  const SummaryMetric({super.key, required this.label, required this.value});
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)), const SizedBox(height: 3), Text(label, style: const TextStyle(color: Color(0xFFF2DCD2), fontSize: 9))]);
}

class MetricTile extends StatelessWidget {
  const MetricTile({super.key, required this.title, required this.value, required this.note, required this.icon});
  final String title, value, note;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(12), decoration: cardDecoration, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(title, style: smallText)), Icon(icon, size: 17, color: const Color(0xFF8E3D37))]),
        const SizedBox(height: 8),
        FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: ink))),
        const SizedBox(height: 3),
        Text(note, style: const TextStyle(fontSize: 9, color: muted)),
      ]));
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, required this.title, required this.trailing});
  final String title, trailing;
  @override
  Widget build(BuildContext context) => Row(children: [Expanded(child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: ink))), Text(trailing, style: const TextStyle(fontSize: 10, color: maroon, fontWeight: FontWeight.w600))]);
}

class QuickAction extends StatelessWidget {
  const QuickAction({super.key, required this.icon, required this.label});
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 5), decoration: cardDecoration, child: Column(children: [Icon(icon, color: maroon, size: 20), const SizedBox(height: 6), Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600))]));
}

class AlertRow extends StatelessWidget {
  const AlertRow({super.key, required this.icon, required this.title, required this.detail});
  final IconData icon;
  final String title, detail;
  @override
  Widget build(BuildContext context) => Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12), decoration: cardDecoration, child: Row(children: [Icon(icon, color: const Color(0xFFB97921), size: 20), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)), const SizedBox(height: 3), Text(detail, style: smallText)]))]));
}

class DemoPill extends StatelessWidget {
  const DemoPill({super.key});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFFFE7A2), borderRadius: BorderRadius.circular(20)), child: const Text('DEMO DATA', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w800, color: maroon, letterSpacing: .7)));
}

class LegendDot extends StatelessWidget {
  const LegendDot({super.key, required this.color, required this.label});
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Row(children: [Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)), const SizedBox(width: 5), Text(label, style: smallText)]);
}

class TrendPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = const Color(0xFFEFE7D8)..strokeWidth = 1;
    for (var i = 0; i < 4; i++) { final y = size.height * i / 3; canvas.drawLine(Offset(0, y), Offset(size.width, y), grid); }
    void draw(List<double> values, Color color) {
      final path = Path();
      for (var i = 0; i < values.length; i++) {
        final point = Offset(size.width * i / (values.length - 1), size.height * (1 - values[i]));
        if (i == 0) { path.moveTo(point.dx, point.dy); } else { path.lineTo(point.dx, point.dy); }
      }
      canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2.7..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    }
    draw([.38, .48, .43, .68, .58, .78, .84], maroon);
    draw([.28, .35, .51, .42, .62, .57, .73], gold);
  }
  @override
  bool shouldRepaint(covariant TrendPainter oldDelegate) => false;
}

const maroon = Color(0xFF70232D);
const gold = Color(0xFFE6B52F);
const ink = Color(0xFF302820);
const muted = Color(0xFF81766A);
const border = Color(0xFFE9DFC7);
const smallText = TextStyle(fontSize: 10, color: muted);
const cardDecoration = BoxDecoration(color: Colors.white, borderRadius: BorderRadius.all(Radius.circular(17)), border: Border.fromBorderSide(BorderSide(color: border)));
