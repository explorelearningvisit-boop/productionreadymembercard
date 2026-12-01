import 'package:banaras_pure_gold/domain/plant_ledger.dart';
import 'package:banaras_pure_gold/main.dart';
import 'package:banaras_pure_gold/state/plant_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Currency formatting', () {
    test('paise are never rounded away in display', () {
      expect(money(1005), '₹10.05');
      expect(money(1000001), '₹10,000.01');
      expect(money(15070800), '₹1,50,708');
      expect(money(123456789), '₹12,34,567.89');
      expect(money(20000), '₹200');
      expect(money(-505), '₹-5.05');
    });
  });

  group('Plant ledger calculations', () {
    const pouch = Product(
      id: 'p1',
      name: '1 Litre Pouch',
      category: 'Retail',
      unit: 'pouch',
      ratePaise: 20000,
      openingStock: 100,
      stockUnit: 'pouch',
      costPaise: 17400,
    );

    test('invoice totals use integer paise', () {
      const lines = [
        CartLine(product: pouch, quantity: 3),
      ];
      expect(PlantLedgerMath.invoiceTotal(lines), 60000);
      expect(PlantLedgerMath.contribution(lines), 7800);
      expect(PlantLedgerMath.marginPercent(lines), closeTo(13, 0.001));
    });

    test('profit is unknown when product cost has not been configured', () {
      const unknownCost = Product(
        id: 'unknown',
        name: 'Loose oil',
        category: 'Loose oil',
        unit: 'litre',
        ratePaise: 19600,
        openingStock: 10,
        stockUnit: 'litre',
      );
      expect(
        PlantLedgerMath.contribution([
          const CartLine(product: unknownCost, quantity: 1),
        ]),
        isNull,
      );
      expect(
        PlantLedgerMath.marginPercent([
          const CartLine(product: unknownCost, quantity: 1),
        ]),
        isNull,
      );
    });

    test('quarter-litre and half-litre oil quantities stay precise', () {
      const looseOil = Product(
        id: 'loose-oil',
        name: 'Loose mustard oil',
        category: 'Loose oil',
        unit: 'litre',
        ratePaise: 19600,
        openingStock: 10,
        stockUnit: 'litre',
        costPaise: 17000,
      );
      const quarterLitre = CartLine(product: looseOil, quantity: .25);
      const halfLitre = CartLine(product: looseOil, quantity: .5);

      expect(quarterLitre.amountPaise, 4900);
      expect(halfLitre.amountPaise, 9800);
      expect(PlantLedgerMath.invoiceTotal([quarterLitre, halfLitre]), 14700);
      expect(
        PlantLedgerMath.contribution([quarterLitre, halfLitre]),
        1950,
      );
    });

    test('partial payment leaves the correct receivable', () {
      expect(PlantLedgerMath.outstanding(20000, 7500), 12500);
      expect(
        () => PlantLedgerMath.outstanding(20000, 25000),
        throwsArgumentError,
      );
    });

    test('stock reconciliation includes every movement class', () {
      const equation = StockEquation(
        opening: 1200,
        inward: 500,
        production: 0,
        consumption: 60,
        sales: 340,
        adjustments: -5,
      );
      expect(PlantLedgerMath.stockClosing(equation), 1295);
    });

    test('production requires oil, khali and process loss to balance seed input', () {
      const batch = ProductionYield(
        seedInputKg: 100,
        oilOutputKg: 32.5,
        oilOutputLitres: 35,
        khaliOutputKg: 65,
        processLossKg: 2.5,
      );
      PlantLedgerMath.validateProduction(batch);
      expect(batch.materialLossKg, 2.5);
      expect(batch.materialLossPercent, closeTo(2.5, .0001));
    });

    test('production rejects output mass greater than input mass', () {
      expect(
        () => PlantLedgerMath.validateProduction(
          const ProductionYield(
            seedInputKg: 100,
            oilOutputKg: 40,
            oilOutputLitres: 43,
            khaliOutputKg: 65,
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Plant POS quantity and stock controls', () {
    test('loose oil quarter litres update cart with precise pricing', () {
      final store = PlantStore();
      final looseOil = store.productById('ploose');

      expect(store.addToCart(looseOil, quantity: .25), isTrue);
      expect(store.cartTotalPaise, 4900);
      expect(store.stockOf(looseOil), closeTo(120, 0.0001));

      expect(store.addToCart(looseOil, quantity: .5), isTrue);
      expect(store.cartTotalPaise, 14700);
      expect(store.cart['ploose'], closeTo(.75, 0.0001));
      store.dispose();
    });

    test('remote sale event is counted only once', () {
      final store = PlantStore();
      final event = <String, dynamic>{
        'id': 'event-1',
        'sale_id': 'sale-1',
        'customer_name': 'Walk-in',
        'total_paise': 10050,
        'received_paise': 10050,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      };
      expect(store.applyRemoteSaleEvent(event), isTrue);
      expect(store.applyRemoteSaleEvent(event), isFalse);
      expect(store.todaySalesPaise, greaterThanOrEqualTo(10050));
      store.dispose();
    });

    test('cart cannot exceed available stock', () {
      final store = PlantStore();
      final pouch = store.productById('p1l');
      expect(store.addToCart(pouch, quantity: 72), isTrue);
      expect(store.addToCart(pouch), isFalse);
      expect(store.cart['p1l'], 72);
      store.dispose();
    });
  });

  group('Inventory master and stock controls', () {
    test('new packaging items can be added and adjusted without negative stock', () {
      final store = PlantStore();
      const emptyJar = Product(
        id: 'EMPTY-5L-JAR',
        name: 'खाली 5 लीटर जार',
        category: 'पैकिंग',
        unit: 'नग',
        ratePaise: 0,
        openingStock: 10,
        stockUnit: 'नग',
        isSaleable: false,
        reorderAt: 2,
      );
      store.addLocalInventoryProduct(emptyJar);
      expect(store.stockOf(emptyJar), 10);
      store.applyLocalStockAdjustment(
        productId: emptyJar.id,
        quantityDelta: 5,
        reason: 'Physical inward count',
      );
      expect(store.stockOf(store.productById(emptyJar.id)), 15);
      store.applyLocalStockAdjustment(
        productId: emptyJar.id,
        quantityDelta: -3,
        reason: 'Damaged after inspection',
      );
      expect(store.stockOf(store.productById(emptyJar.id)), 12);
      expect(
        () => store.applyLocalStockAdjustment(
          productId: emptyJar.id,
          quantityDelta: -20,
          reason: 'Invalid negative stock',
        ),
        throwsArgumentError,
      );
      store.dispose();
    });

    test('market rate history can retain dated entries', () {
      final store = PlantStore();
      store.addMarketRate(MarketRateRecord(
        material: 'सरसों बीज',
        ratePaise: 700000,
        unit: 'क्विंटल',
        effectiveAt: DateTime(2026, 12, 1),
        source: 'owner_entry',
        isVerified: false,
      ));
      expect(store.marketRates, hasLength(1));
      expect(store.marketRates.single.ratePaise, 700000);
      store.dispose();
    });
  });

  group('Supplier and purchase ledger', () {
    test('purchase adds inventory and leaves a payable that can be paid later', () {
      final store = PlantStore();
      final supplier = store.addLocalSupplier(name: 'सरसों बीज सप्लायर');
      final purchase = store.addLocalPurchase(
        supplierId: supplier['id'].toString(),
        supplierName: supplier['name'].toString(),
        supplierInvoiceNo: 'SUP-001',
        purchaseDate: DateTime(2026, 12, 1),
        discountPaise: 0,
        paidPaise: 5000,
        lines: const [
          {
            'product_sku': 'p1l',
            'quantity': 10.0,
            'unit_cost_paise': 15000,
            'unit': 'pouch',
          },
        ],
      );
      expect(purchase['total_paise'], 150000);
      expect(purchase['outstanding_paise'], 145000);
      expect(store.stockOf(store.productById('p1l')), 82);
      store.recordLocalSupplierPayment(
        purchaseId: purchase['id'].toString(),
        amountPaise: 50000,
        mode: 'upi',
        reference: 'UPI-REF',
      );
      expect(store.localPurchases.single['outstanding_paise'], 95000);
      expect(store.localPurchases.single['paid_paise'], 55000);
      store.dispose();
    });
  });

  group('New business screens', () {
    testWidgets('customer ledger opens without inventing customer balances', (tester) async {
      final store = PlantStore();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CustomerLedgerPage(store: store, role: 'owner'),
        ),
      ));
      expect(find.text('ग्राहक और दुकानदार ledger'), findsOneWidget);
      expect(find.text('इस खोज में कोई ग्राहक या invoice नहीं मिला।'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      store.dispose();
    });

    testWidgets('analytics report uses empty state when no invoices exist', (tester) async {
      final store = PlantStore();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: BusinessAnalyticsPage(store: store)),
      ));
      expect(find.text('बिक्री और कारोबार रिपोर्ट'), findsOneWidget);
      expect(find.text('इस अवधि में कोई बिक्री नहीं मिली।'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      store.dispose();
    });

    testWidgets('production role does not see owner Home or sales tab', (tester) async {
      final store = PlantStore();
      await tester.pumpWidget(MaterialApp(
        home: PlantShell(store: store, role: 'production_supervisor'),
      ));
      expect(find.text('उत्पादन'), findsOneWidget);
      expect(find.text('स्टॉक'), findsOneWidget);
      expect(find.text('मेनू'), findsOneWidget);
      expect(find.text('होम'), findsNothing);
      expect(find.text('बिक्री'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      store.dispose();
    });
  });

  group('Plant app navigation', () {
    testWidgets('shows the new owner overview and honest demo state', (tester) async {
      await tester.pumpWidget(const BanarasPlantApp());
      expect(find.text('BANARAS PURE GOLD'), findsOneWidget);
      expect(find.textContaining('प्लांट डैशबोर्ड'), findsOneWidget);
      expect(find.text('डेमो'), findsWidgets);
    });

    testWidgets('bottom navigation opens POS, production and inventory', (tester) async {
      await tester.pumpWidget(const BanarasPlantApp());

      await tester.tap(find.text('बिक्री').last);
      await tester.pumpAndSettle();
      expect(find.text('नई बिक्री / POS'), findsOneWidget);
      expect(find.text('बिल बनाएँ'), findsOneWidget);

      await tester.tap(find.text('उत्पादन').last);
      await tester.pumpAndSettle();
      expect(find.text('Production register'), findsOneWidget);

      await tester.tap(find.text('स्टॉक').last);
      await tester.pumpAndSettle();
      expect(find.text('स्टॉक प्रबंधन'), findsOneWidget);

      await tester.tap(find.text('मेनू').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('खरीद और सप्लायर').last);
      await tester.pumpAndSettle();
      expect(find.text('सप्लायर और खरीद').last, findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('मेनू').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('बाजार भाव / लागत').last);
      await tester.pumpAndSettle();
      expect(find.text('बाजार भाव रजिस्टर'), findsOneWidget);
    });
  });
}
