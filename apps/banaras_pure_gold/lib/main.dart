import 'dart:async';

import 'package:flutter/material.dart';

import 'domain/plant_ledger.dart';
import 'services/plant_sync_service.dart';
import 'state/plant_store.dart';
import 'screens/owner_dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await PlantSyncService.initialize();
  } catch (error) {
    debugPrint('Plant services not connected: ' + error.toString());
  }
  runApp(const BanarasPlantApp());
}

class BanarasPlantApp extends StatefulWidget {
  const BanarasPlantApp({super.key});

  @override
  State<BanarasPlantApp> createState() => _BanarasPlantAppState();
}

class _BanarasPlantAppState extends State<BanarasPlantApp> {
  late final PlantStore store;

  @override
  void initState() {
    super.initState();
    store = PlantStore();
  }

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Banaras Pure Gold',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: C.canvas,
          colorScheme: ColorScheme.fromSeed(
            seedColor: C.maroon,
            brightness: Brightness.light,
            surface: C.surface,
          ),
          fontFamily: 'Roboto',
        ),
        home: AuthGate(store: store),
      );
}


class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.store});
  final PlantStore store;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  Future<Map<String, dynamic>?>? profileFuture;

  @override
  void initState() {
    super.initState();
    if (PlantSyncService.isConfigured &&
        PlantSyncService.currentUser != null) {
      profileFuture = PlantSyncService.loadCurrentProfile();
    }
  }

  void refreshAfterLogin() {
    setState(() {
      profileFuture = PlantSyncService.loadCurrentProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!PlantSyncService.isConfigured) {
      return PlantShell(store: widget.store);
    }
    if (PlantSyncService.currentUser == null) {
      return PhoneLoginPage(onAuthenticated: refreshAfterLogin);
    }
    profileFuture ??= PlantSyncService.loadCurrentProfile();
    return FutureBuilder<Map<String, dynamic>?>(
      future: profileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final profile = snapshot.data;
        final organizationId = profile?['organization_id']?.toString();
        if (snapshot.hasError || organizationId == null) {
          return const WorkspaceSetupPage();
        }
        return PlantShell(
          store: widget.store,
          organizationId: organizationId,
          role: profile?['role']?.toString() ?? 'sales_operator',
        );
      },
    );
  }
}

class PhoneLoginPage extends StatefulWidget {
  const PhoneLoginPage({super.key, required this.onAuthenticated});
  final VoidCallback onAuthenticated;

  @override
  State<PhoneLoginPage> createState() => _PhoneLoginPageState();
}

class _PhoneLoginPageState extends State<PhoneLoginPage> {
  final phone = TextEditingController();
  final otp = TextEditingController();
  bool waitingForOtp = false;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    phone.dispose();
    otp.dispose();
    super.dispose();
  }

  Future<void> sendOtp() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await PlantSyncService.requestPhoneOtp(phone.text.trim());
      if (mounted) setState(() => waitingForOtp = true);
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> verifyOtp() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await PlantSyncService.verifyPhoneOtp(
        phone: phone.text.trim(),
        token: otp.text.trim(),
      );
      widget.onAuthenticated();
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _Card(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: const BoxDecoration(
                        color: C.maroon,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.water_drop_rounded,
                        color: C.gold,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'BANARAS PURE GOLD',
                      style: TextStyle(
                        color: C.maroon,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Sign in to your plant workspace',
                      style: T.muted,
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Mobile number with country code',
                        hintText: '+91 9XXXXXXXXX',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (waitingForOtp) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: otp,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'SMS verification code',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: C.red, fontSize: 11),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: busy
                          ? null
                          : waitingForOtp
                              ? verifyOtp
                              : sendOtp,
                      child: busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              waitingForOtp ? 'Verify and sign in' : 'Send OTP',
                            ),
                    ),
                    const SizedBox(height: 12),
                    const _InfoNote(
                      text:
                          'Access is granted only to users already assigned to a Banaras Pure Gold organization by an owner or administrator.',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WorkspaceSetupPage extends StatelessWidget {
  const WorkspaceSetupPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: C.canvas,
        appBar: AppBar(title: const Text('Workspace access')),
        body: Padding(
          padding: const EdgeInsets.all(18),
          child: _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Organization profile not assigned',
                  style: T.cardTitle,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your mobile number is authenticated, but an owner must assign your user to the plant organization and set your role in Supabase before operational access is enabled.',
                  style: T.body,
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: PlantSyncService.signOut,
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      );
}

class PlantShell extends StatefulWidget {
  const PlantShell({
    super.key,
    required this.store,
    this.organizationId,
    this.role = 'owner',
  });
  final PlantStore store;
  final String? organizationId;
  final String role;

  @override
  State<PlantShell> createState() => _PlantShellState();
}

class _PlantShellState extends State<PlantShell> {
  int selected = 0;
  StreamSubscription<List<Map<String, dynamic>>>? saleSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? stockSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? paymentSubscription;

  @override
  void initState() {
    super.initState();
    final organizationId = widget.organizationId;
    if (organizationId != null && PlantSyncService.isConfigured) {
      connectWorkspace(organizationId);
    }
  }

  Future<void> connectWorkspace(String organizationId) async {
    widget.store.activateLiveMode();
    try {
      final products = await PlantSyncService.loadProducts(organizationId);
      widget.store.replaceRemoteProducts(products);
      final salesForAnalytics = await PlantSyncService.loadSalesWithLines(
        organizationId,
        days: 365,
      );
      widget.store.replaceRemoteAnalyticsSales(salesForAnalytics);
      var initialSaleSnapshot = true;
      saleSubscription = PlantSyncService
          .watchRecentSaleEvents(organizationId)
          .listen(
        (events) {
          for (final event in events) {
            final isNew = widget.store.applyRemoteSaleEvent(event);
            if (!initialSaleSnapshot && isNew && mounted) {
              final total = (event['total_paise'] as num?)?.toInt() ?? 0;
              final customer =
                  event['customer_name']?.toString() ?? 'Customer';
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 3),
                  content: Text(
                    'New sale · ' + customer + ' · ' + money(total),
                  ),
                ),
              );
            }
          }
          initialSaleSnapshot = false;
          PlantSyncService.loadProducts(organizationId).then(
            widget.store.replaceRemoteProducts,
          );
          refreshSalesAnalytics(organizationId);
          widget.store.setSyncStatus('Live · synced');
        },
        onError: (Object error) {
          widget.store.setSyncStatus('Offline · retrying');
          debugPrint('Realtime stream failed: ' + error.toString());
        },
      );
      stockSubscription = PlantSyncService
          .watchRecentStockMovements(organizationId)
          .listen(
        (movements) {
          for (final movement in movements) {
            widget.store.applyRemoteStockMovement(movement);
          }
          PlantSyncService.loadProducts(organizationId).then(
            widget.store.replaceRemoteProducts,
          );
        },
        onError: (Object error) {
          debugPrint('Stock event stream failed: ' + error.toString());
        },
      );
      paymentSubscription = PlantSyncService
          .watchRecentPaymentEvents(organizationId)
          .listen(
        (events) {
          for (final event in events) {
            widget.store.applyRemotePaymentEvent(event);
          }
        },
        onError: (Object error) {
          debugPrint('Payment event stream failed: ' + error.toString());
        },
      );
      await PlantSyncService.registerCurrentDevice(organizationId);
    } catch (error) {
      widget.store.markRemoteAnalyticsUnavailable();
      widget.store.setSyncStatus('Setup required');
      debugPrint('Plant workspace connection failed: ' + error.toString());
    }
  }

  Future<void> refreshSalesAnalytics(String organizationId) async {
    try {
      final records = await PlantSyncService.loadSalesWithLines(
        organizationId,
        days: 365,
      );
      if (mounted) widget.store.replaceRemoteAnalyticsSales(records);
    } catch (error) {
      debugPrint('Product sales analytics refresh failed: ' + error.toString());
    }
  }

  @override
  void dispose() {
    saleSubscription?.cancel();
    stockSubscription?.cancel();
    paymentSubscription?.cancel();
    super.dispose();
  }
  void open(String title) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ModulePage(
        title: title,
        store: widget.store,
        organizationId: widget.organizationId,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(store: widget.store, onOpen: open),
      SalesPage(store: widget.store, role: widget.role),
      ProductionPage(
        store: widget.store,
        organizationId: widget.organizationId,
      ),
      InventoryPage(store: widget.store),
      MorePage(store: widget.store, onOpen: open),
    ];
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: _BrandHeader(
          store: widget.store,
          onAlerts: () => open('Activity & alerts'),
          onProfile: () => open('Users & settings'),
        ),
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(index: selected, children: pages),
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        selectedIndex: selected,
        backgroundColor: C.surface,
        indicatorColor: C.goldSoft,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (value) => setState(() => selected = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'होम',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            selectedIcon: Icon(Icons.point_of_sale),
            label: 'बिक्री',
          ),
          NavigationDestination(
            icon: Icon(Icons.precision_manufacturing_outlined),
            selectedIcon: Icon(Icons.precision_manufacturing),
            label: 'उत्पादन',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'स्टॉक',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            selectedIcon: Icon(Icons.grid_view),
            label: 'मेनू',
          ),
        ],
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({
    required this.store,
    required this.onAlerts,
    required this.onProfile,
  });
  final PlantStore store;
  final VoidCallback onAlerts;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: store,
        builder: (context, _) => Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF073B28), Color(0xFF0D5638), Color(0xFF276F43)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(13, 7, 12, 7),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: const BoxDecoration(
                  color: Color(0xFFE1B83F),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.water_drop_rounded,
                  color: Color(0xFF073B28),
                  size: 25,
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BANARAS PURE GOLD',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Color(0xFFFFD65A),
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .15,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'शशि अर्जुन गोल्ड ऑयल कंपनी',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 1),
                    Text(
                      'परम्परा का स्वाद',
                      style: TextStyle(
                        color: Color(0xFFFFE7A1),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF174E32),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      color: store.syncStatus.startsWith('Live')
                          ? const Color(0xFF91E6A8)
                          : const Color(0xFFE1B83F),
                      size: 7,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      store.syncStatus.startsWith('Live') ? 'लाइव' : 'डेमो',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'सूचनाएँ और अलर्ट',
                onPressed: onAlerts,
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              InkWell(
                onTap: onProfile,
                borderRadius: BorderRadius.circular(20),
                child: const CircleAvatar(
                  radius: 17,
                  backgroundColor: Color(0xFFFFD34E),
                  child: Text(
                    'A',
                    style: TextStyle(
                      color: Color(0xFF073B28),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.store, required this.onOpen});
  final PlantStore store;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) =>
      OwnerDashboard(store: store, onOpen: onOpen);
}

class _RevenueHero extends StatelessWidget {
  const _RevenueHero({required this.store});
  final PlantStore store;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: C.maroon,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: C.maroon.withValues(alpha: .14),
              blurRadius: 16,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'TODAY’S SALES',
                    style: TextStyle(
                      color: C.gold,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                _DemoBadge(inverse: true),
              ],
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(
                money(store.todaySalesPaise),
                key: ValueKey(store.todaySalesPaise),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 31,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.5,
                ),
              ),
            ),
            const Text(
              'Sales value · sample history + this-device entries',
              style: TextStyle(color: Color(0xFFEBD8D0), fontSize: 10),
            ),
            const SizedBox(height: 17),
            Row(
              children: [
                _HeroMetric(
                  label: 'New bills',
                  value: store.sales.length.toString(),
                ),
                _HeroMetric(
                  label: 'Sale lines',
                  value: store.sales
                      .fold<int>(0, (sum, sale) => sum + sale.lines.length)
                      .toString(),
                ),
                const _HeroMetric(label: 'P&L', value: 'Pending'),
              ],
            ),
          ],
        ),
      );
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFFEBD8D0),
                fontSize: 10,
              ),
            ),
          ],
        ),
      );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.foot,
    required this.icon,
    required this.tone,
  });
  final String title, value, foot;
  final IconData icon;
  final Color tone;

  @override
  Widget build(BuildContext context) => _Card(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: T.muted)),
                Icon(icon, color: tone, size: 18),
              ],
            ),
            const SizedBox(height: 9),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: T.metric),
            ),
            const SizedBox(height: 4),
            Text(foot, style: T.caption),
          ],
        ),
      );
}

class SalesChartPainter extends CustomPainter {
  SalesChartPainter({
    required this.values,
    required this.color,
    required this.fillColor,
  });
  final List<int> values;
  final Color color, fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.isEmpty) return;
    final maxValue =
        values.fold<int>(1, (max, value) => value > max ? value : max);
    final grid = Paint()
      ..color = C.border
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = size.height - values[i] / maxValue * (size.height - 10) - 5;
      points.add(Offset(x, y));
    }
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      line.lineTo(points[i].dx, points[i].dy);
    }
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = fillColor);
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(points.last, 5, Paint()..color = color);
    canvas.drawCircle(points.last, 2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant SalesChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.color != color ||
      oldDelegate.fillColor != fillColor;
}

class SalesPage extends StatefulWidget {
  const SalesPage({
    super.key,
    required this.store,
    this.role = 'sales_operator',
  });
  final PlantStore store;
  final String role;

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  String category = 'All';
  static const categories = [
    'All',
    'Retail',
    'Bulk',
    'Wholesale',
    'Loose oil',
    'Khali',
  ];

  bool get canOverridePrice =>
      widget.role == 'owner' || widget.role == 'admin';

  String categoryLabel(String value) {
    switch (value) {
      case 'Retail':
        return 'पैक्ड तेल';
      case 'Bulk':
        return 'जार / टिन';
      case 'Wholesale':
        return 'कार्टन';
      case 'Loose oil':
        return 'खुला तेल';
      case 'Khali':
        return 'खली';
      default:
        return 'सभी';
    }
  }

  Future<void> editRate(Product product) async {
    if (!canOverridePrice) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('विशेष दर बदलने के लिए Owner/Admin approval चाहिए।'),
        ),
      );
      return;
    }
    final rate = TextEditingController(
      text: (widget.store.cartRateOf(product) / 100).toStringAsFixed(2),
    );
    final reason = TextEditingController(
      text: widget.store.cartRateReasonOf(product),
    );
    final result = await showDialog<(int, String)>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('इस बिल के लिए विशेष दर'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('मानक दर: ' + money(product.ratePaise) + ' / ' + product.unit),
            const SizedBox(height: 10),
            TextField(
              controller: rate,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'लागू दर (₹)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reason,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'दर कम करने का कारण',
                hintText: 'जैसे: नियमित दुकानदार / bulk order',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'मानक दर product master में नहीं बदलेगी। यह दर केवल इस cart/invoice पर लागू होगी और audit में सुरक्षित होगी।',
              style: T.caption,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('रद्द करें'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = double.tryParse(rate.text.trim());
              if (parsed == null || parsed <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('सही rate दर्ज करें।')),
                );
                return;
              }
              final paise = (parsed * 100).round();
              if (paise > product.ratePaise) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'लागू दर मानक दर ' + money(product.ratePaise) +
                          ' से अधिक नहीं हो सकती।',
                    ),
                  ),
                );
                return;
              }
              if (paise < product.ratePaise && reason.text.trim().length < 4) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('कारण लिखना जरूरी है।')),
                );
                return;
              }
              Navigator.pop(dialogContext, (paise, reason.text.trim()));
            },
            child: const Text('दर लागू करें'),
          ),
        ],
      ),
    );
    rate.dispose();
    reason.dispose();
    if (result == null || !mounted) return;
    try {
      widget.store.setCartRate(
        product,
        ratePaise: result.$1,
        reason: result.$2,
      );
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> checkout() async {
    final store = widget.store;
    if (store.cartTotalPaise <= 0) return;
    final customer = TextEditingController();
    final amount = TextEditingController(
      text: (store.cartTotalPaise / 100).toStringAsFixed(2),
    );
    String paymentMode = 'Cash';
    final result = await showDialog<(String, int)>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Confirm sale'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ग्राहक से लेने योग्य  ' + money(store.cartTotalPaise),
                style: T.cardTitle,
              ),
              const SizedBox(height: 5),
              Text(
                'मानक दर योग: ' + money(store.cartStandardTotalPaise),
                style: T.muted,
              ),
              Text(
                'इस बिल में दर अंतर: -' + money(store.cartRateDifferencePaise),
                style: const TextStyle(color: C.red, fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: customer,
                decoration: const InputDecoration(
                  labelText: 'Customer name (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'Cash', label: Text('नकद')),
                  ButtonSegment(value: 'Part', label: Text('आंशिक')),
                  ButtonSegment(value: 'Credit', label: Text('उधार')),
                ],
                selected: {paymentMode},
                onSelectionChanged: (value) => setDialogState(() {
                  paymentMode = value.first;
                  amount.text = paymentMode == 'Cash'
                      ? (store.cartTotalPaise / 100).toStringAsFixed(2)
                      : '0';
                }),
              ),
              if (paymentMode == 'Part') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: amount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'प्राप्त रकम (₹)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                widget.store.syncStatus.startsWith('Live')
                    ? 'Live workspace: bill, stock and payment will post to the shared ledger.'
                    : 'Demo mode: this bill is saved on this device only; connect the shared workspace for multi-device posting.',
                style: T.caption,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('रद्द करें'),
            ),
            FilledButton(
              onPressed: () {
                final received = paymentMode == 'Cash'
                    ? store.cartTotalPaise
                    : paymentMode == 'Credit'
                        ? 0
                        : ((double.tryParse(amount.text) ?? -1) * 100)
                            .round();
                if (received < 0 || received > store.cartTotalPaise) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('प्राप्त रकम सही दर्ज करें।'),
                    ),
                  );
                  return;
                }
                Navigator.pop(context, (customer.text, received));
              },
              child: const Text('बिल सेव करें'),
            ),
          ],
        ),
      ),
    );
    customer.dispose();
    amount.dispose();
    if (result == null || !mounted) return;
    try {
      String? remoteSaleId;
      if (PlantSyncService.isConfigured &&
          PlantSyncService.currentUser != null &&
          widget.store.syncStatus.startsWith('Live')) {
        final lines = store.cart.entries.map((entry) {
          final product = store.productById(entry.key);
          return {
            'product_sku': product.id,
            'quantity': entry.value,
            'unit_price_paise': store.cartRateOf(product),
            'price_override_reason': store.cartRateReasonOf(product),
          };
        }).toList();
        final response = await PlantSyncService.postSale(
          customerName: result.$1,
          receivedPaise: result.$2,
          lines: lines,
          idempotencyKey: 'mobile-' + DateTime.now().microsecondsSinceEpoch.toString(),
        );
        remoteSaleId = response['sale_id']?.toString();
        if (remoteSaleId == null) {
          throw StateError('The server did not return a sale ID.');
        }
      }
      final sale = store.completeSale(
        customer: result.$1,
        receivedPaise: result.$2,
        idOverride: remoteSaleId,
        source: remoteSaleId == null ? 'This device · demo' : 'Cloud workspace',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bill saved · ' + sale.id + ' · ' + money(sale.totalPaise),
          ),
        ),
      );
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('बिल सेव नहीं हुआ: ' + error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) {
          final saleableProducts = widget.store.products
              .where((product) => product.isSaleable)
              .toList();
          final products = category == 'All'
              ? saleableProducts
              : saleableProducts
                  .where((item) => item.category == category)
                  .toList();
          return Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('नई बिक्री / POS', style: T.pageTitle),
                          SizedBox(height: 3),
                          Text(
                            'फोटो देखकर सामान चुनें और quantity जोड़ें',
                            style: T.muted,
                          ),
                        ],
                      ),
                    ),
                    _DemoBadge(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: categories.map((item) {
                    final active = category == item;
                    return ChoiceChip(
                      label: Text(categoryLabel(item)),
                      selected: active,
                      onSelected: (_) => setState(() => category = item),
                      selectedColor: C.maroon,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : C.ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                      side: const BorderSide(color: C.border),
                      backgroundColor: C.surface,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 7),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  itemCount: products.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 9),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final quantity =
                        widget.store.cart[product.id] ?? 0.0;
                    void addQuantity(double amount) {
                      if (!widget.store.addToCart(product, quantity: amount)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Available stock limit reached'),
                          ),
                        );
                      }
                    }
                    return _ProductTile(
                      product: product,
                      quantity: quantity,
                      availableStock: widget.store.stockOf(product),
                      appliedRatePaise: widget.store.cartRateOf(product),
                      canOverrideRate: canOverridePrice,
                      onEditRate: () => editRate(product),
                      onAdd: () => addQuantity(1),
                      onAddQuarter: () => addQuantity(.25),
                      onAddHalf: () => addQuantity(.5),
                      onRemove: () => widget.store.removeFromCart(
                        product,
                        quantity: product.category == 'Loose oil' ? .25 : 1,
                      ),
                    );
                  },
                ),
              ),
              _CartBar(
                store: widget.store,
                onCheckout: checkout,
                onClear: widget.store.clearCart,
              ),
            ],
          );
        },
      );
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.product,
    required this.quantity,
    required this.availableStock,
    required this.appliedRatePaise,
    required this.canOverrideRate,
    required this.onEditRate,
    required this.onAdd,
    required this.onAddQuarter,
    required this.onAddHalf,
    required this.onRemove,
  });

  final Product product;
  final double quantity;
  final double availableStock;
  final int appliedRatePaise;
  final bool canOverrideRate;
  final VoidCallback onEditRate;
  final VoidCallback onAdd, onAddQuarter, onAddHalf, onRemove;

  IconData get icon {
    if (product.category == 'Khali') return Icons.grass;
    if (product.category == 'Loose oil') return Icons.water_drop_rounded;
    if (product.category == 'Wholesale') return Icons.inventory_2_rounded;
    if (product.category == 'Bulk') return Icons.inventory_2_outlined;
    return Icons.shopping_bag_outlined;
  }

  String get artwork {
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

  @override
  Widget build(BuildContext context) {
    final overridden = appliedRatePaise != product.ratePaise;
    return _Card(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 58,
            height: 62,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: C.goldSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Image.asset(
              artwork,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => Icon(
                icon,
                color: C.maroon,
                size: 29,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: T.cardTitle,
                ),
                const SizedBox(height: 3),
                if (overridden) ...[
                  Text(
                    'मानक ' + money(product.ratePaise),
                    style: const TextStyle(
                      color: C.muted,
                      fontSize: 10,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                  Text(
                    'लागू ' + money(appliedRatePaise) + ' / ' + product.unit,
                    style: const TextStyle(
                      color: C.green,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ] else
                  Text(
                    'दर ' + money(product.ratePaise) + ' / ' + product.unit,
                    style: T.bodyStrong,
                  ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Text(
                      'उपलब्ध ' + quantityText(availableStock) + ' ' + product.stockUnit,
                      style: T.caption,
                    ),
                    if (canOverrideRate)
                      IconButton(
                        tooltip: 'इस बिल की दर बदलें',
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                        padding: EdgeInsets.zero,
                        onPressed: onEditRate,
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: C.goldInk,
                          size: 16,
                        ),
                      ),
                  ],
                ),
                if (product.category == 'Loose oil') ...[
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 3,
                    children: [
                      ActionChip(
                        label: const Text('250 ml'),
                        onPressed: onAddQuarter,
                        visualDensity: VisualDensity.compact,
                        labelStyle: const TextStyle(fontSize: 9),
                        padding: EdgeInsets.zero,
                      ),
                      ActionChip(
                        label: const Text('500 ml'),
                        onPressed: onAddHalf,
                        visualDensity: VisualDensity.compact,
                        labelStyle: const TextStyle(fontSize: 9),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 5),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _QtyButton(
                    icon: Icons.remove,
                    onTap: quantity == 0 ? null : onRemove,
                  ),
                  SizedBox(
                    width: 29,
                    child: Text(
                      quantityText(quantity),
                      textAlign: TextAlign.center,
                      style: T.cardTitle,
                    ),
                  ),
                  _QtyButton(icon: Icons.add, onTap: onAdd),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                money((appliedRatePaise * quantity).round()),
                style: T.bodyStrong,
              ),
              const Text('इस item का total', style: T.caption),
            ],
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 30,
        height: 30,
        child: IconButton.filledTonal(
          onPressed: onTap,
          style: IconButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: C.goldSoft,
            foregroundColor: C.maroon,
            disabledBackgroundColor: C.panel,
            disabledForegroundColor: C.muted,
          ),
          icon: Icon(icon, size: 17),
        ),
      );
}

class _CartBar extends StatelessWidget {
  const _CartBar({
    required this.store,
    required this.onCheckout,
    required this.onClear,
  });
  final PlantStore store;
  final VoidCallback onCheckout, onClear;

  @override
  Widget build(BuildContext context) {
    final enabled = store.cart.isNotEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: const BoxDecoration(
        color: C.surface,
        border: Border(top: BorderSide(color: C.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x140D5638),
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      store.cart.length.toString() + ' product प्रकार',
                      style: T.muted,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      money(store.cartTotalPaise),
                      style: T.metric,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: enabled ? onClear : null,
                child: const Text('खाली करें'),
              ),
              const SizedBox(width: 4),
              FilledButton.icon(
                onPressed: enabled ? onCheckout : null,
                icon: const Icon(Icons.receipt_long_outlined, size: 17),
                label: const Text('बिल बनाएँ'),
                style: FilledButton.styleFrom(
                  backgroundColor: C.maroon,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(108, 46),
                ),
              ),
            ],
          ),
          if (store.cartRateDifferencePaise > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  const Icon(Icons.local_offer_outlined, color: C.red, size: 14),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'विशेष दर की कुल छूट: ' +
                          money(store.cartRateDifferencePaise),
                      style: const TextStyle(
                        color: C.red,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    'मानक कुल ' + money(store.cartStandardTotalPaise),
                    style: T.caption,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class ProductionPage extends StatefulWidget {
  const ProductionPage({
    super.key,
    required this.store,
    this.organizationId,
  });
  final PlantStore store;
  final String? organizationId;

  @override
  State<ProductionPage> createState() => _ProductionPageState();
}

class _ProductionPageState extends State<ProductionPage> {
  final seed = TextEditingController();
  final oilKg = TextEditingController();
  final oilLitres = TextEditingController();
  final khali = TextEditingController();
  final processLoss = TextEditingController();

  double number(TextEditingController controller) =>
      double.tryParse(controller.text.trim()) ?? 0;

  @override
  void dispose() {
    seed.dispose();
    oilKg.dispose();
    oilLitres.dispose();
    khali.dispose();
    processLoss.dispose();
    super.dispose();
  }

  Future<void> saveBatch() async {
    final seedKg = number(seed);
    final oilWeightKg = number(oilKg);
    final oilVolumeLitres = number(oilLitres);
    final khaliKg = number(khali);
    final lossKg = number(processLoss);
    try {
      // Validate locally before requesting a server transaction.
      widget.store.validateProductionEntry(
        seedKg: seedKg,
        oilKg: oilWeightKg,
        oilLitres: oilVolumeLitres,
        khaliKg: khaliKg,
        processLossKg: lossKg,
      );
      final live = widget.store.syncStatus.startsWith('Live');
      if (live) {
        final batchNumber =
            'BPG-PROD-' + DateTime.now().microsecondsSinceEpoch.toString();
        await PlantSyncService.postProductionBatch(
          batchNumber: batchNumber,
          seedInputKg: seedKg,
          oilOutputKg: oilWeightKg,
          oilOutputLitres: oilVolumeLitres,
          khaliOutputKg: khaliKg,
          processLossKg: lossKg,
        );
      }
      widget.store.recordProduction(
        seedKg: seedKg,
        oilKg: oilWeightKg,
        oilLitres: oilVolumeLitres,
        khaliKg: khaliKg,
        processLossKg: lossKg,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            live
                ? 'Production batch posted to plant workspace'
                : 'Production batch saved on this device · demo',
          ),
        ),
      );
      seed.clear();
      oilKg.clear();
      oilLitres.clear();
      khali.clear();
      processLoss.clear();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Batch was not saved: ' + error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Production register', style: T.pageTitle),
          const SizedBox(height: 4),
          const Text('Record one batch or shift at a time', style: T.muted),
          const SizedBox(height: 14),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('New production batch', style: T.cardTitle),
                const SizedBox(height: 12),
                _NumberField(controller: seed, label: 'Mustard seed input (kg)'),
                const SizedBox(height: 10),
                _NumberField(controller: oilKg, label: 'Oil output weight (kg)'),
                const SizedBox(height: 10),
                _NumberField(controller: oilLitres, label: 'Oil output volume (L)'),
                const SizedBox(height: 10),
                _NumberField(controller: khali, label: 'Khali output (kg)'),
                const SizedBox(height: 10),
                _NumberField(
                  controller: processLoss,
                  label: 'Process loss / residue (kg)',
                ),
                const SizedBox(height: 12),
                const _InfoNote(
                  text:
                      'Mass balance must reconcile: seed input = oil weight + khali weight + recorded process loss. Oil litres remain a separate measured volume; no kg-to-litre assumption is applied.',
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: saveBatch,
                    icon: const Icon(Icons.save_outlined),
                    label: const Text('Save batch'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AnimatedBuilder(
            animation: widget.store,
            builder: (context, _) => _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Recorded production outputs', style: T.cardTitle),
                  const SizedBox(height: 10),
                  _KeyValue(
                    label: 'Oil volume added',
                    value: quantityText(widget.store.oilStockLitres) + ' L',
                  ),
                  _KeyValue(
                    label: 'Khali weight added',
                    value: quantityText(widget.store.khaliStockKg) + ' kg',
                  ),
                ],
              ),
            ),
          ),
        ],
      );
}

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key, required this.store});
  final PlantStore store;

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  String filter = 'All';

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: widget.store,
        builder: (context, _) {
          final products = widget.store.products.where((product) {
            if (filter == 'All') return true;
            if (filter == 'Oil') return product.category != 'Khali';
            return product.category == 'Khali';
          }).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              const Text('Inventory control', style: T.pageTitle),
              const SizedBox(height: 4),
              const Text(
                'Packaging, finished oil and khali',
                style: T.muted,
              ),
              const SizedBox(height: 12),
              const _InfoNote(
                text:
                    'Stock formula: opening + inward + production − consumption − sales ± adjustments = closing',
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'All', label: Text('All')),
                  ButtonSegment(value: 'Oil', label: Text('Oil')),
                  ButtonSegment(value: 'Khali', label: Text('Khali')),
                ],
                selected: {filter},
                onSelectionChanged: (value) =>
                    setState(() => filter = value.first),
              ),
              const SizedBox(height: 12),
              ...products.map((product) {
                final current = widget.store.stockOf(product);
                final low = current <= product.reorderAt;
                final capacity =
                    product.openingStock == 0 ? 1 : product.openingStock;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(product.name, style: T.cardTitle),
                            ),
                            Text(
                              current.toString() + ' ' + product.stockUnit,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: low ? C.red : C.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            minHeight: 7,
                            value: (current / capacity).clamp(0, 1).toDouble(),
                            backgroundColor: C.panel,
                            color: low ? C.red : C.green,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Row(
                          children: [
                            Text(
                              low ? 'Reorder review' : 'Available',
                              style: TextStyle(
                                color: low ? C.red : C.green,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Reorder at ' +
                                  product.reorderAt.toString() +
                                  ' ' +
                                  product.stockUnit,
                              style: T.caption,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const _InfoNote(
                text:
                    'Opening quantities above are demo placeholders. Verify physical stock before business use.',
              ),
            ],
          );
        },
      );
}

class MorePage extends StatelessWidget {
  const MorePage({super.key, required this.store, required this.onOpen});
  final PlantStore store;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    const groups = <(String, List<(String, IconData, String)>)>[
      (
        'Business operations',
        [
          ('Purchases & suppliers', Icons.shopping_bag_outlined, 'Purchases'),
          ('Khali sales & buyers', Icons.grass, 'Khali management'),
          ('Customers & credit', Icons.groups_outlined, 'Customers & receivables'),
          ('Expenses & payroll', Icons.payments_outlined, 'Expenses & payments'),
          ('Rates & costing', Icons.price_change_outlined, 'Rates & costing'),
        ],
      ),
      (
        'Business intelligence',
        [
          ('Profit & loss', Icons.account_balance_outlined, 'Profit & loss'),
          ('Reports & analytics', Icons.query_stats_outlined, 'Reports & analytics'),
          ('Sales & collections', Icons.receipt_long_outlined, 'Sales register'),
          ('Daily tasks', Icons.task_alt_outlined, 'Tasks & reminders'),
          ('Rewards & QR', Icons.qr_code_2_outlined, 'Rewards & QR'),
        ],
      ),
      (
        'Administration',
        [
          ('Users & roles', Icons.manage_accounts_outlined, 'Users & settings'),
          ('Devices & live sync', Icons.devices_outlined, 'Devices & sync'),
          ('Backup & data import', Icons.backup_outlined, 'Backup & data import'),
          ('Audit & changes', Icons.history, 'Audit history'),
          ('Business profile', Icons.storefront_outlined, 'Business profile'),
        ],
      ),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        const Text('Business workspace', style: T.pageTitle),
        const SizedBox(height: 4),
        const Text('Every plant function in one place', style: T.muted),
        const SizedBox(height: 12),
        _Card(
          color: C.maroon,
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'BANARAS PURE GOLD',
                style: TextStyle(
                  color: C.gold,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 5),
              Text(
                'परम्परा का स्वाद',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              SizedBox(height: 8),
              Text(
                'Owner workspace · Demo mode',
                style: TextStyle(
                  color: Color(0xFFEBD8D0),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        for (final group in groups) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 12, 2, 8),
            child: Text(group.$1, style: T.sectionTitle),
          ),
          _Card(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
            child: Column(
              children: [
                for (var i = 0; i < group.$2.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: C.border),
                  _MenuRow(
                    icon: group.$2[i].$2,
                    title: group.$2[i].$1,
                    onTap: () => onOpen(group.$2[i].$3),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        AnimatedBuilder(
          animation: store,
          builder: (context, _) => _InfoNote(text: store.syncStatus),
        ),
      ],
    );
  }
}

class ModulePage extends StatelessWidget {
  const ModulePage({
    super.key,
    required this.title,
    required this.store,
    this.organizationId,
  });
  final String title;
  final PlantStore store;
  final String? organizationId;

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (title == 'Profit & loss') {
      content = const _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Profit & loss integrity', style: T.cardTitle),
            SizedBox(height: 8),
            Text(
              'Cash received is not profit. Final P&L requires consumed-seed valuation, packaging, conversion, labour, power, overheads and closing inventory valuation.',
              style: T.body,
            ),
            SizedBox(height: 12),
            _StatusPill(
              label: 'Provisional · costing not configured',
              tone: C.amber,
            ),
          ],
        ),
      );
    } else if (title == 'Customers & receivables') {
      content = ReceivablesPanel(
        store: store,
        organizationId: organizationId,
      );
    } else if (title == 'Expenses & payments') {
      content = _ExpenseForm(store: store, organizationId: organizationId);
    } else if (title == 'Devices & sync') {
      content = const _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Connected devices', style: T.cardTitle),
            SizedBox(height: 8),
            _StatusPill(
              label: 'Demo · local device only',
              tone: C.amber,
            ),
            SizedBox(height: 10),
            Text(
              'Instant cross-device alerts require a shared Supabase business workspace and Firebase Cloud Messaging. Live status will appear only after those services authenticate and connect.',
              style: T.body,
            ),
            SizedBox(height: 10),
            _KeyValue(label: 'Realtime event', value: 'sale.created'),
            _KeyValue(label: 'Foreground sync', value: 'Supabase Realtime'),
            _KeyValue(label: 'Background push', value: 'Firebase Cloud Messaging'),
          ],
        ),
      );
    } else if (title == 'Activity & alerts' || title == 'Audit history') {
      content = AnimatedBuilder(
        animation: store,
        builder: (context, _) => _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Latest activity', style: T.cardTitle),
              const SizedBox(height: 8),
              ...store.activity.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Text(item, style: T.body),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (title == 'Reports & analytics' || title == 'Sales register') {
      content = AnimatedBuilder(
        animation: store,
        builder: (context, _) => _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Business metrics', style: T.cardTitle),
              const SizedBox(height: 10),
              _KeyValue(
                label: 'Sales value',
                value: money(store.todaySalesPaise),
              ),
              _KeyValue(
                label: 'Received on this device',
                value: money(store.todayReceivedPaise),
              ),
              _KeyValue(
                label: 'Outstanding on this device',
                value: money(store.todayOutstandingPaise),
              ),
              const _KeyValue(
                label: 'Time views',
                value: 'Hourly · daily · weekly · monthly · 6 months · yearly',
              ),
            ],
          ),
        ),
      );
    } else if (title == 'Rates & costing') {
      content = const _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cost master', style: T.cardTitle),
            SizedBox(height: 8),
            Text(
              'Add effective-dated purchase and conversion costs before calculating profit. POS selling prices shown are sample values and require owner approval.',
              style: T.body,
            ),
            SizedBox(height: 10),
            _StatusPill(
              label: 'Cost rates not verified',
              tone: C.amber,
            ),
          ],
        ),
      );
    } else if (title == 'Khali management') {
      content = AnimatedBuilder(
        animation: store,
        builder: (context, _) => _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Khali ledger', style: T.cardTitle),
              const SizedBox(height: 8),
              const Text(
                'Khali is maintained as a separate output, stock balance and revenue stream. Never combine kilograms of khali with litres of oil.',
                style: T.body,
              ),
              const SizedBox(height: 12),
              _KeyValue(
                label: 'Recorded khali output',
                value: store.khaliStockKg.toString() + ' kg',
              ),
            ],
          ),
        ),
      );
    } else {
      content = _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: T.cardTitle),
            const SizedBox(height: 8),
            const Text(
              'This module will use the same audited transaction and stock-ledger rules as sales and production.',
              style: T.body,
            ),
            const SizedBox(height: 10),
            const _StatusPill(
              label: 'Workflow foundation',
              tone: C.green,
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontSize: 17)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          content,
          const SizedBox(height: 12),
          const _InfoNote(
            text:
                'Current workspace is a local demo. Do not enter operational records until authentication, database policies and backup are configured.',
          ),
        ],
      ),
    );
  }
}


class ReceivablesPanel extends StatefulWidget {
  const ReceivablesPanel({
    super.key,
    required this.store,
    this.organizationId,
  });

  final PlantStore store;
  final String? organizationId;

  @override
  State<ReceivablesPanel> createState() => _ReceivablesPanelState();
}

class _ReceivablesPanelState extends State<ReceivablesPanel> {
  bool loading = false;
  String? error;
  List<Map<String, dynamic>> invoices = [];

  bool get live =>
      widget.organizationId != null &&
      PlantSyncService.isConfigured &&
      widget.store.syncStatus.startsWith('Live');

  @override
  void initState() {
    super.initState();
    refresh();
  }

  Future<void> refresh() async {
    if (!live) {
      if (mounted) setState(() => invoices = []);
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final rows = await PlantSyncService.loadOutstandingSales(
        widget.organizationId!,
      );
      if (mounted) setState(() => invoices = rows);
    } catch (exception) {
      if (mounted) setState(() => error = exception.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> collect(Map<String, dynamic> invoice) async {
    final outstanding =
        (invoice['outstanding_paise'] as num?)?.toInt() ?? 0;
    final amount = TextEditingController(
      text: (outstanding / 100).toStringAsFixed(2),
    );
    final reference = TextEditingController();
    String mode = 'cash';
    final result = await showDialog<(int, String, String)>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Record collection'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                invoice['customer_name']?.toString() ?? 'Customer',
                style: T.cardTitle,
              ),
              const SizedBox(height: 4),
              Text(
                'Outstanding  ' + money(outstanding),
                style: T.muted,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount received (₹)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: mode,
                decoration: const InputDecoration(
                  labelText: 'Payment mode',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'upi', child: Text('UPI')),
                  DropdownMenuItem(value: 'bank', child: Text('Bank')),
                  DropdownMenuItem(value: 'cheque', child: Text('Cheque')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (value) {
                  if (value != null) setDialogState(() => mode = value);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reference,
                decoration: const InputDecoration(
                  labelText: 'Reference / note (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final rupees = double.tryParse(amount.text.trim());
                if (rupees == null ||
                    !rupees.isFinite ||
                    rupees <= 0 ||
                    (rupees * 100).round() > outstanding) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Enter a positive collection not above the balance',
                      ),
                    ),
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  ((rupees * 100).round(), mode, reference.text.trim()),
                );
              },
              child: const Text('Save receipt'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
    reference.dispose();
    if (result == null || !mounted) return;
    try {
      await PlantSyncService.recordSalePayment(
        saleId: invoice['id'].toString(),
        amountPaise: result.$1,
        paymentMode: result.$2,
        referenceNote: result.$3,
        idempotencyKey:
            'receipt-' + DateTime.now().microsecondsSinceEpoch.toString(),
      );
      await refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Collection receipt posted')),
      );
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Collection was not posted: ' + exception.toString()),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!live) {
      final localDues = widget.store.sales
          .where((sale) => sale.outstandingPaise > 0)
          .toList();
      return _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Customer receivables', style: T.cardTitle),
            const SizedBox(height: 8),
            const _StatusPill(
              label: 'DEMO · local invoices only',
              tone: C.amber,
            ),
            const SizedBox(height: 8),
            if (localDues.isEmpty)
              const Text(
                'No local demo credit invoices. Live customer balances appear after the organization workspace connects.',
                style: T.body,
              )
            else
              ...localDues.map(
                (sale) => _KeyValue(
                  label: sale.customer + ' · ' + sale.id,
                  value: money(sale.outstandingPaise),
                ),
              ),
          ],
        ),
      );
    }
    if (loading && invoices.isEmpty) {
      return const _Card(
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Customer receivables', style: T.cardTitle),
              ),
              IconButton(
                tooltip: 'Refresh receivables',
                onPressed: refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            invoices.isEmpty
                ? 'No outstanding invoices'
                : invoices.length.toString() + ' open invoices',
            style: T.muted,
          ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(error!, style: const TextStyle(color: C.red, fontSize: 10)),
          ],
          if (invoices.isEmpty && error == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'All invoices are collected. New credit sales will appear here.',
                style: T.body,
              ),
            ),
          ...invoices.map((invoice) {
            final outstanding =
                (invoice['outstanding_paise'] as num?)?.toInt() ?? 0;
            final total = (invoice['total_paise'] as num?)?.toInt() ?? 0;
            final received =
                (invoice['received_paise'] as num?)?.toInt() ?? 0;
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: C.canvas,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: C.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice['customer_name']?.toString() ?? 'Customer',
                      style: T.cardTitle,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      invoice['invoice_number']?.toString() ?? '',
                      style: T.caption,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _KeyValue(
                            label: 'Invoice',
                            value: money(total),
                          ),
                        ),
                        Expanded(
                          child: _KeyValue(
                            label: 'Received',
                            value: money(received),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Due  ' + money(outstanding),
                            style: const TextStyle(
                              color: C.red,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        FilledButton.tonal(
                          onPressed: () => collect(invoice),
                          child: const Text('Collect'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ExpenseForm extends StatefulWidget {
  const _ExpenseForm({required this.store, this.organizationId});
  final PlantStore store;
  final String? organizationId;

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  final amount = TextEditingController();
  final description = TextEditingController();

  @override
  void dispose() {
    amount.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final rupees = double.tryParse(amount.text.trim());
    final note = description.text.trim();
    if (rupees == null ||
        !rupees.isFinite ||
        rupees <= 0 ||
        note.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid amount and description'),
        ),
      );
      return;
    }
    final paise = (rupees * 100).round();
    try {
      final live = widget.store.syncStatus.startsWith('Live');
      if (live) {
        await PlantSyncService.recordExpense(
          category: 'general',
          description: note,
          amountPaise: paise,
          paidPaise: paise,
          incurredOn: DateTime.now().toIso8601String().substring(0, 10),
          idempotencyKey:
              'expense-' + DateTime.now().microsecondsSinceEpoch.toString(),
        );
      }
      widget.store.recordExpense(paise, note);
      amount.clear();
      description.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            live
                ? 'Expense posted to plant workspace'
                : 'Expense recorded on this device · demo',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Expense was not saved: ' + error.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) => _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Record expense', style: T.cardTitle),
            const SizedBox(height: 12),
            _NumberField(controller: amount, label: 'Amount (₹)'),
            const SizedBox(height: 10),
            TextField(
              controller: description,
              decoration: const InputDecoration(
                labelText: 'Expense description',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: save,
                child: const Text('Save expense'),
              ),
            ),
            const SizedBox(height: 8),
            AnimatedBuilder(
              animation: widget.store,
              builder: (context, _) => _KeyValue(
                label: 'Expenses recorded here',
                value: money(widget.store.expensesPaise),
              ),
            ),
          ],
        ),
      );
}

class _NumberField extends StatelessWidget {
  const _NumberField({required this.controller, required this.label});
  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.trailing,
    this.onTap,
  });
  final String title, trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(child: Text(title, style: T.sectionTitle)),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              minimumSize: const Size(0, 30),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              trailing,
              style: const TextStyle(
                color: C.maroon,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: _Card(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 13),
          child: Column(
            children: [
              Icon(icon, color: C.maroon, size: 21),
              const SizedBox(height: 7),
              Text(
                label,
                textAlign: TextAlign.center,
                style: T.bodyStrong,
              ),
            ],
          ),
        ),
      );
}

class _AlertLine extends StatelessWidget {
  const _AlertLine({
    required this.icon,
    required this.title,
    required this.detail,
    required this.tone,
  });
  final IconData icon;
  final String title, detail;
  final Color tone;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: tone),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: T.bodyStrong),
                const SizedBox(height: 3),
                Text(detail, style: T.muted),
              ],
            ),
          ),
        ],
      );
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: Icon(icon, color: C.maroon, size: 20),
          title: Text(title, style: T.bodyStrong),
          trailing: const Icon(Icons.chevron_right, color: C.muted),
          onTap: onTap,
        ),
      );
}

class _KeyValue extends StatelessWidget {
  const _KeyValue({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(label, style: T.muted)),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: T.bodyStrong,
              ),
            ),
          ],
        ),
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.tone});
  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: tone.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: tone,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: C.goldSoft.withValues(alpha: .38),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: C.border),
        ),
        child: Text(text, style: T.body),
      );
}

class _Card extends StatelessWidget {
  const _Card({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = C.surface,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: C.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A302820),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: child,
      );
}

class _DemoBadge extends StatelessWidget {
  const _DemoBadge({this.inverse = false});
  final bool inverse;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: inverse ? const Color(0xFF85434A) : C.goldSoft,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          'DEMO DATA',
          style: TextStyle(
            color: inverse ? Colors.white : C.maroon,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

String quantityText(double value) {
  if (value == value.roundToDouble()) {
    return value.toStringAsFixed(0);
  }
  var result = value.toStringAsFixed(3);
  while (result.endsWith('0')) {
    result = result.substring(0, result.length - 1);
  }
  if (result.endsWith('.')) {
    result = result.substring(0, result.length - 1);
  }
  return result;
}

String money(int paise) {
  final negative = paise < 0;
  final absolute = paise.abs();
  final rupees = absolute ~/ 100;
  final remainder = absolute % 100;
  final digits = rupees.toString();
  final buffer = StringBuffer();
  if (digits.length <= 3) {
    buffer.write(digits);
  } else {
    final firstGroupLength = (digits.length - 3).isEven ? 2 : 1;
    buffer.write(digits.substring(0, firstGroupLength));
    var index = firstGroupLength;
    while (digits.length - index > 3) {
      buffer.write(',');
      buffer.write(digits.substring(index, index + 2));
      index += 2;
    }
    buffer.write(',');
    buffer.write(digits.substring(index));
  }
  final sign = negative ? '-' : '';
  final fraction = remainder == 0
      ? ''
      : '.' + remainder.toString().padLeft(2, '0');
  return '₹' + sign + buffer.toString() + fraction;
}

abstract final class C {
  static const maroon = Color(0xFF0D5638);
  static const gold = Color(0xFFE6B52F);
  static const goldInk = Color(0xFF73520C);
  static const goldSoft = Color(0xFFF6E8BC);
  static const canvas = Color(0xFFFFF9EB);
  static const surface = Color(0xFFFFFEFB);
  static const panel = Color(0xFFF3EBD9);
  static const border = Color(0xFFE8DDC5);
  static const ink = Color(0xFF302820);
  static const muted = Color(0xFF81766A);
  static const green = Color(0xFF0D5638);
  static const red = Color(0xFFB34D4C);
  static const amber = Color(0xFF9A6A20);
}

abstract final class T {
  static const pageTitle = TextStyle(
    color: C.ink,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    letterSpacing: -.3,
  );
  static const sectionTitle = TextStyle(
    color: C.maroon,
    fontSize: 17,
    fontWeight: FontWeight.w800,
  );
  static const cardTitle = TextStyle(
    color: C.ink,
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );
  static const metric = TextStyle(
    color: C.ink,
    fontSize: 19,
    fontWeight: FontWeight.w800,
  );
  static const body = TextStyle(
    color: C.ink,
    fontSize: 13,
    height: 1.4,
  );
  static const bodyStrong = TextStyle(
    color: C.ink,
    fontSize: 11,
    fontWeight: FontWeight.w600,
  );
  static const muted = TextStyle(color: C.muted, fontSize: 12);
  static const caption = TextStyle(color: C.muted, fontSize: 10);
  static const chartLabel = TextStyle(color: C.muted, fontSize: 10);
}
