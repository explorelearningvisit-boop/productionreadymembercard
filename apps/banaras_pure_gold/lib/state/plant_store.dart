import 'dart:math';

import 'package:flutter/foundation.dart';

import '../domain/plant_ledger.dart';

class PlantStore extends ChangeNotifier {
  PlantStore() {
    _hourlySales = List<int>.filled(24, 0);
  }

  List<Product> products = const [
    Product(id: 'p500', name: '500 ml Bottle', category: 'Retail', unit: 'bottle', ratePaise: 11000, openingStock: 48, stockUnit: 'bottle', reorderAt: 12),
    Product(id: 'p1l', name: '1 Litre Pouch', category: 'Retail', unit: 'pouch', ratePaise: 20000, openingStock: 72, stockUnit: 'pouch', reorderAt: 20),
    Product(id: 'p5l', name: '5 Litre Jar', category: 'Bulk', unit: 'jar', ratePaise: 102000, openingStock: 18, stockUnit: 'jar', reorderAt: 6),
    Product(id: 'ptin', name: '15 Litre Tin', category: 'Bulk', unit: 'tin', ratePaise: 290000, openingStock: 9, stockUnit: 'tin', reorderAt: 3),
    Product(id: 'pcarton', name: 'Carton · 10 × 1 L', category: 'Wholesale', unit: 'carton', ratePaise: 200000, openingStock: 8, stockUnit: 'carton', reorderAt: 2),
    Product(id: 'ploose', name: 'Loose Mustard Oil', category: 'Loose oil', unit: 'litre', ratePaise: 19600, openingStock: 120, stockUnit: 'litre', reorderAt: 25),
    Product(id: 'pkhali', name: 'Mustard Khali', category: 'Khali', unit: 'kg', ratePaise: 3000, openingStock: 420, stockUnit: 'kg', reorderAt: 60),
  ];

  final Map<String, double> _cart = {};
  final Map<String, int> _cartRates = {};
  final Map<String, String> _cartRateReasons = {};
  final List<SaleRecord> _sales = [];
  final List<SaleRecord> _remoteAnalyticsSales = [];
  List<MarketRateRecord> marketRates = const [];
  final List<Map<String, dynamic>> _localSuppliers = [];
  final List<Map<String, dynamic>> _localPurchases = [];
  bool _hasRemoteAnalytics = false;
  final Set<String> _seenRemoteEventIds = {};
  final Set<String> _seenStockMovementIds = {};
  final Set<String> _seenPaymentEventIds = {};
  final Set<String> _remoteCountedSaleIds = {};
  int _remoteSalesPaise = 0;
  int _remoteReceivedPaise = 0;
  int _remoteOutstandingPaise = 0;
  final List<String> _activity = [
    'Plant workspace opened in demo mode',
    'Opening inventory awaiting physical verification',
    'Cost master requires owner review',
  ];
  late final List<int> _hourlySales;
  int _sequence = 1;
  int expensesPaise = 0;
  int seedStockKg = 0;
  double oilStockLitres = 0;
  double khaliStockKg = 0;
  String syncStatus = 'Demo · this device only';

  Map<String, double> get cart => Map.unmodifiable(_cart);
  List<SaleRecord> get sales => List.unmodifiable(_sales);
  List<SaleRecord> get analyticsSales => List.unmodifiable(
        _hasRemoteAnalytics ? _remoteAnalyticsSales : _sales,
      );
  List<String> get activity => List.unmodifiable(_activity);
  List<Map<String, dynamic>> get localSuppliers =>
      _localSuppliers.map((item) => Map<String, dynamic>.unmodifiable(item)).toList();
  List<Map<String, dynamic>> get localPurchases =>
      _localPurchases.map((item) => Map<String, dynamic>.unmodifiable(item)).toList();
  List<int> get hourlySales => List.unmodifiable(_hourlySales);

  double get cartUnits => _cart.values.fold(0.0, (sum, value) => sum + value);

  int cartRateOf(Product product) =>
      _cartRates[product.id] ?? product.ratePaise;

  String cartRateReasonOf(Product product) =>
      _cartRateReasons[product.id] ?? '';

  int get cartStandardTotalPaise => _cart.entries.fold<int>(0, (sum, entry) {
        final product = productById(entry.key);
        return sum + (product.ratePaise * entry.value).round();
      });

  int get cartRateDifferencePaise => _cart.entries.fold<int>(0, (sum, entry) {
        final product = productById(entry.key);
        final difference = product.ratePaise - cartRateOf(product);
        return sum + (difference <= 0 ? 0 : (difference * entry.value).round());
      });

  int get cartTotalPaise => _cart.entries.fold<int>(0, (sum, entry) {
        final product = productById(entry.key);
        return sum + (cartRateOf(product) * entry.value).round();
      });

  void setCartRate(
    Product product, {
    required int ratePaise,
    required String reason,
  }) {
    if (ratePaise <= 0) {
      throw ArgumentError('Applied rate must be greater than zero.');
    }
    if (ratePaise > product.ratePaise) {
      throw ArgumentError('Applied rate cannot exceed the standard rate.');
    }
    if (ratePaise < product.ratePaise && reason.trim().length < 4) {
      throw ArgumentError('A reason is required for a rate override.');
    }
    if (ratePaise == product.ratePaise) {
      _cartRates.remove(product.id);
      _cartRateReasons.remove(product.id);
    } else {
      _cartRates[product.id] = ratePaise;
      _cartRateReasons[product.id] = reason.trim();
    }
    notifyListeners();
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  int get todaySalesPaise => _remoteSalesPaise + _sales
      .where((sale) => _isToday(sale.createdAt))
      .fold(0, (sum, sale) => sum + sale.totalPaise);

  int get todayReceivedPaise => _remoteReceivedPaise + _sales
      .where((sale) => _isToday(sale.createdAt))
      .fold(0, (sum, sale) => sum + sale.receivedPaise);

  int get todayOutstandingPaise => _remoteOutstandingPaise + _sales
      .where((sale) => _isToday(sale.createdAt))
      .fold(0, (sum, sale) => sum + sale.outstandingPaise);

  int get todayDiscountPaise {
    final now = DateTime.now();
    final todaysSales = analyticsSales.where((sale) =>
        sale.createdAt.year == now.year &&
        sale.createdAt.month == now.month &&
        sale.createdAt.day == now.day);
    return todaysSales.fold<int>(0, (sum, sale) {
      final rateDifferences = sale.lines.fold<int>(
        0,
        (lineSum, line) => lineSum + line.rateDifferencePaise,
      );
      return sum + sale.discountPaise + rateDifferences;
    });
  }

  int get todayDiscountedInvoiceCount {
    final now = DateTime.now();
    return analyticsSales.where((sale) =>
        sale.createdAt.year == now.year &&
        sale.createdAt.month == now.month &&
        sale.createdAt.day == now.day &&
        (sale.discountPaise > 0 ||
            sale.lines.any((line) => line.rateDifferencePaise > 0))).length;
  }

  int? get todayContributionPaise {
    final todaySales = analyticsSales.where((sale) => _isToday(sale.createdAt));
    var total = 0;
    var found = false;
    for (final sale in todaySales) {
      found = true;
      final contribution = sale.contributionPaise;
      if (contribution == null) return null;
      total += contribution;
    }
    return found ? total : null;
  }

  Product productById(String id) => products.firstWhere((item) => item.id == id);

  Map<String, dynamic> addLocalSupplier({
    required String name,
    String phone = '',
    String address = '',
    String gstin = '',
  }) {
    if (name.trim().length < 2) {
      throw ArgumentError('Supplier name is required.');
    }
    final supplier = <String, dynamic>{
      'id': 'DEMO-SUP-' + _sequence.toString(),
      'name': name.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
      'gstin': gstin.trim(),
      'is_active': true,
    };
    _sequence++;
    _localSuppliers.insert(0, supplier);
    _activity.insert(0, 'नया सप्लायर · ' + name.trim());
    notifyListeners();
    return Map<String, dynamic>.from(supplier);
  }

  Map<String, dynamic> addLocalPurchase({
    required String supplierId,
    required String supplierName,
    required String supplierInvoiceNo,
    required DateTime purchaseDate,
    required int discountPaise,
    required int paidPaise,
    required List<Map<String, dynamic>> lines,
  }) {
    if (lines.isEmpty || discountPaise < 0 || paidPaise < 0) {
      throw ArgumentError('Purchase details are invalid.');
    }
    var subtotal = 0;
    for (final line in lines) {
      final quantity = (line['quantity'] as num).toDouble();
      final unitCost = (line['unit_cost_paise'] as num).toInt();
      if (!quantity.isFinite || quantity <= 0 || unitCost < 0) {
        throw ArgumentError('Purchase line quantity or cost is invalid.');
      }
      subtotal += (quantity * unitCost).round();
    }
    final total = subtotal - discountPaise;
    if (total <= 0 || paidPaise > total) {
      throw ArgumentError('Purchase amount/paid amount is invalid.');
    }
    final purchaseId = 'DEMO-PUR-' + DateTime.now().microsecondsSinceEpoch.toString();
    for (final line in lines) {
      final sku = line['product_sku'].toString();
      final quantity = (line['quantity'] as num).toDouble();
      applyLocalStockAdjustment(
        productId: sku,
        quantityDelta: quantity,
        reason: 'Purchase inward · ' + supplierName + ' · ' + supplierInvoiceNo,
      );
    }
    final purchase = <String, dynamic>{
      'id': purchaseId,
      'supplier_id': supplierId,
      'supplier_name': supplierName,
      'supplier_invoice_no': supplierInvoiceNo,
      'purchase_date': purchaseDate.toIso8601String(),
      'subtotal_paise': subtotal,
      'discount_paise': discountPaise,
      'total_paise': total,
      'paid_paise': paidPaise,
      'outstanding_paise': total - paidPaise,
      'lines': lines.map((line) => Map<String, dynamic>.from(line)).toList(),
    };
    _localPurchases.insert(0, purchase);
    _activity.insert(
      0,
      'खरीद दर्ज · ' + supplierName + ' · ₹' + (total / 100).toStringAsFixed(2),
    );
    notifyListeners();
    return Map<String, dynamic>.from(purchase);
  }

  void recordLocalCustomerPayment({
    required String saleId,
    required int amountPaise,
  }) {
    final index = _sales.indexWhere((sale) => sale.id == saleId);
    if (index < 0) throw ArgumentError('Customer invoice not found.');
    final sale = _sales[index];
    if (amountPaise <= 0 || amountPaise > sale.outstandingPaise) {
      throw ArgumentError('Collection must be within the invoice balance.');
    }
    _sales[index] = SaleRecord(
      id: sale.id,
      createdAt: sale.createdAt,
      lines: sale.lines,
      customer: sale.customer,
      totalPaise: sale.totalPaise,
      receivedPaise: sale.receivedPaise + amountPaise,
      source: sale.source,
      discountPaise: sale.discountPaise,
    );
    _activity.insert(
      0,
      'ग्राहक वसूली · ' + sale.customer +
          ' · ₹' + (amountPaise / 100).toStringAsFixed(2),
    );
    notifyListeners();
  }

  void recordLocalSupplierPayment({
    required String purchaseId,
    required int amountPaise,
    required String mode,
    String reference = '',
  }) {
    final index = _localPurchases.indexWhere((purchase) => purchase['id'] == purchaseId);
    if (index < 0) throw ArgumentError('Purchase invoice not found.');
    final purchase = _localPurchases[index];
    final due = (purchase['outstanding_paise'] as num).toInt();
    if (amountPaise <= 0 || amountPaise > due) {
      throw ArgumentError('Supplier payment must be within the outstanding amount.');
    }
    final updated = Map<String, dynamic>.from(purchase);
    updated['paid_paise'] = (purchase['paid_paise'] as num).toInt() + amountPaise;
    updated['outstanding_paise'] = due - amountPaise;
    updated['last_payment_mode'] = mode;
    updated['last_payment_reference'] = reference;
    _localPurchases[index] = updated;
    _activity.insert(
      0,
      'सप्लायर भुगतान · ' + purchase['supplier_name'].toString() +
          ' · ₹' + (amountPaise / 100).toStringAsFixed(2),
    );
    notifyListeners();
  }

  void addMarketRate(MarketRateRecord record) {
    marketRates = List.unmodifiable([record, ...marketRates]);
    notifyListeners();
  }

  void addLocalInventoryProduct(Product product) {
    if (products.any((item) => item.id.toUpperCase() == product.id.toUpperCase())) {
      throw ArgumentError('यह SKU पहले से मौजूद है।');
    }
    products = List.unmodifiable([...products, product]);
    _activity.insert(0, 'नया stock item · ' + product.name + ' · ' + product.id);
    notifyListeners();
  }

  void applyLocalStockAdjustment({
    required String productId,
    required double quantityDelta,
    required String reason,
  }) {
    if (!quantityDelta.isFinite || quantityDelta == 0) {
      throw ArgumentError('Stock quantity शून्य नहीं हो सकती।');
    }
    final product = productById(productId);
    final current = stockOf(product);
    if (current + quantityDelta < -0.000001) {
      throw ArgumentError('उपलब्ध stock से अधिक घटाया नहीं जा सकता।');
    }
    products = List.unmodifiable(products.map((item) {
      if (item.id != productId) return item;
      return Product(
        id: item.id,
        name: item.name,
        category: item.category,
        unit: item.unit,
        ratePaise: item.ratePaise,
        openingStock: item.openingStock + quantityDelta,
        stockUnit: item.stockUnit,
        isSaleable: item.isSaleable,
        costPaise: item.costPaise,
        reorderAt: item.reorderAt,
      );
    }));
    _activity.insert(
      0,
      'Stock adjustment · ' + product.name + ' · ' +
          (quantityDelta > 0 ? '+' : '') + quantityDelta.toStringAsFixed(3) +
          ' ' + product.stockUnit + ' · ' + reason,
    );
    notifyListeners();
  }

  void replaceMarketRates(List<MarketRateRecord> records) {
    marketRates = List.unmodifiable(records);
    notifyListeners();
  }

  void replaceRemoteAnalyticsSales(List<SaleRecord> records) {
    _remoteAnalyticsSales
      ..clear()
      ..addAll(records);
    _hasRemoteAnalytics = true;
    notifyListeners();
  }

  void markRemoteAnalyticsUnavailable() {
    _hasRemoteAnalytics = false;
    notifyListeners();
  }

  void activateLiveMode() {
    _remoteSalesPaise = 0;
    _remoteReceivedPaise = 0;
    _remoteOutstandingPaise = 0;
    _hourlySales.fillRange(0, _hourlySales.length, 0);
    _hasRemoteAnalytics = false;
    syncStatus = 'Connecting…';
    notifyListeners();
  }

  void replaceRemoteProducts(List<Product> nextProducts) {
    if (nextProducts.isEmpty) return;
    products = List.unmodifiable(nextProducts);
    notifyListeners();
  }

  double stockOf(Product product) {
    final sold = _sales.fold(0.0, (sum, sale) {
      return sum +
          sale.lines
              .where((line) => line.product.id == product.id && sale.source != 'Cloud workspace')
              .fold(0.0, (lineSum, line) => lineSum + line.quantity);
    });
    return max(0.0, product.openingStock - sold).toDouble();
  }

  bool addToCart(Product product, {double quantity = 1}) {
    if (!quantity.isFinite || quantity <= 0) return false;
    final selected = _cart[product.id] ?? 0.0;
    if (selected + quantity > stockOf(product) + 0.000001) return false;
    _cart[product.id] = double.parse((selected + quantity).toStringAsFixed(3));
    notifyListeners();
    return true;
  }

  void removeFromCart(Product product, {double quantity = 1}) {
    final current = _cart[product.id] ?? 0.0;
    if (current <= quantity + 0.000001) {
      _cart.remove(product.id);
      _cartRates.remove(product.id);
      _cartRateReasons.remove(product.id);
    } else {
      _cart[product.id] = double.parse((current - quantity).toStringAsFixed(3));
    }
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    _cartRates.clear();
    _cartRateReasons.clear();
    notifyListeners();
  }

  SaleRecord completeSale({
    required String customer,
    required int receivedPaise,
    String? idOverride,
    String source = 'This device',
  }) {
    final lines = _cart.entries
        .map((entry) => CartLine(
              product: productById(entry.key),
              quantity: entry.value,
              unitRatePaise: cartRateOf(productById(entry.key)),
              standardRatePaise: productById(entry.key).ratePaise,
              priceOverrideReason: cartRateReasonOf(productById(entry.key)),
            ))
        .toList(growable: false);
    final total = PlantLedgerMath.invoiceTotal(lines);
    PlantLedgerMath.validateSale(
      invoicePaise: total,
      receivedPaise: receivedPaise,
    );
    final now = DateTime.now();
    final sale = SaleRecord(
      id: idOverride ?? ('BPG-' + now.microsecondsSinceEpoch.toString() + '-' + _sequence.toString()),
      createdAt: now,
      lines: lines,
      customer: customer.trim().isEmpty ? 'Walk-in customer' : customer.trim(),
      totalPaise: total,
      receivedPaise: receivedPaise,
      source: source,
    );
    _sequence++;
    _sales.insert(0, sale);
    if (_hasRemoteAnalytics && source == 'Cloud workspace') {
      _remoteAnalyticsSales.insert(0, sale);
    }
    if (source == 'Cloud workspace' &&
        _remoteCountedSaleIds.remove(sale.id)) {
      _remoteSalesPaise = max(0, _remoteSalesPaise - total).toInt();
      _remoteReceivedPaise = max(0, _remoteReceivedPaise - receivedPaise).toInt();
      _remoteOutstandingPaise = max(
        0,
        _remoteOutstandingPaise - sale.outstandingPaise,
      );
      _hourlySales[now.hour] = max(0, _hourlySales[now.hour] - total).toInt();
    }
    if (source == 'Cloud workspace') {
      products = products.map((product) {
        final sold = lines
            .where((line) => line.product.id == product.id)
            .fold<double>(0, (sum, line) => sum + line.quantity);
        if (sold == 0) return product;
        return Product(
          id: product.id,
          name: product.name,
          category: product.category,
          unit: product.unit,
          ratePaise: product.ratePaise,
          openingStock: max(0.0, product.openingStock - sold).toDouble(),
          stockUnit: product.stockUnit,
          isSaleable: product.isSaleable,
          costPaise: product.costPaise,
          reorderAt: product.reorderAt,
        );
      }).toList(growable: false);
    }
    _hourlySales[now.hour] += total;
    _cart.clear();
    _cartRates.clear();
    _cartRateReasons.clear();
    _activity.insert(
      0,
      'Sale ' + sale.id + ' · ₹' + (total / 100).toStringAsFixed(2),
    );
    notifyListeners();
    return sale;
  }

  void setSyncStatus(String value) {
    syncStatus = value;
    notifyListeners();
  }

  bool applyRemoteSaleEvent(Map<String, dynamic> event) {
    final eventId = event['id']?.toString();
    final saleId = event['sale_id']?.toString();
    if (eventId == null || saleId == null || _seenRemoteEventIds.contains(eventId)) {
      return false;
    }
    _seenRemoteEventIds.add(eventId);
    if (_sales.any((sale) => sale.id == saleId)) return false;

    final total = (event['total_paise'] as num?)?.toInt() ?? 0;
    final received = (event['received_paise'] as num?)?.toInt() ?? 0;
    final createdAt = DateTime.tryParse(event['created_at']?.toString() ?? '');
    if (createdAt != null) {
      final localTime = createdAt.toLocal();
      final now = DateTime.now();
      if (localTime.year == now.year &&
          localTime.month == now.month &&
          localTime.day == now.day) {
        if (_remoteCountedSaleIds.add(saleId)) {
          _remoteSalesPaise += total;
          _remoteReceivedPaise += received;
          _remoteOutstandingPaise += total - received;
          _hourlySales[localTime.hour] += total;
        }
      }
    }
    final customer = event['customer_name']?.toString() ?? 'Customer';
    _activity.insert(
      0,
      'Another device · ' + customer + ' · ₹' + (total / 100).toStringAsFixed(2),
    );
    notifyListeners();
    return true;
  }

  void applyRemotePaymentEvent(Map<String, dynamic> event) {
    final eventId = event['id']?.toString();
    if (eventId == null || !_seenPaymentEventIds.add(eventId)) return;
    final amount = (event['amount_paise'] as num?)?.toInt() ?? 0;
    final createdAt = DateTime.tryParse(event['created_at']?.toString() ?? '');
    if (createdAt != null) {
      final local = createdAt.toLocal();
      final now = DateTime.now();
      if (local.year == now.year &&
          local.month == now.month &&
          local.day == now.day) {
        _remoteReceivedPaise += amount;
      }
    }
    _activity.insert(
      0,
      'Customer collection · ₹' + (amount / 100).toStringAsFixed(2),
    );
    notifyListeners();
  }

  void applyRemoteStockMovement(Map<String, dynamic> movement) {
    final movementId = movement['id']?.toString();
    if (movementId == null || !_seenStockMovementIds.add(movementId)) return;
    final type = movement['movement_type']?.toString() ?? 'stock';
    if (type == 'sale_out') return;
    final note = movement['note']?.toString() ?? 'Stock updated';
    final quantity = movement['quantity_delta']?.toString() ?? '';
    final unit = movement['unit']?.toString() ?? '';
    _activity.insert(0, 'Stock movement · ' + note + ' · ' + quantity + ' ' + unit);
    notifyListeners();
  }

  void recordExpense(int amountPaise, String description) {
    if (amountPaise <= 0) {
      throw ArgumentError('Expense must be greater than zero.');
    }
    expensesPaise += amountPaise;
    _activity.insert(0, 'Expense recorded · $description');
    notifyListeners();
  }

  void validateProductionEntry({
    required double seedKg,
    required double oilKg,
    required double oilLitres,
    required double khaliKg,
    double processLossKg = 0,
  }) {
    PlantLedgerMath.validateProduction(
      ProductionYield(
        seedInputKg: seedKg,
        oilOutputKg: oilKg,
        oilOutputLitres: oilLitres,
        khaliOutputKg: khaliKg,
        processLossKg: processLossKg,
      ),
    );
  }

  void recordProduction({
    required double seedKg,
    required double oilKg,
    required double oilLitres,
    required double khaliKg,
    double processLossKg = 0,
  }) {
    final batch = ProductionYield(
      seedInputKg: seedKg,
      oilOutputKg: oilKg,
      oilOutputLitres: oilLitres,
      khaliOutputKg: khaliKg,
      processLossKg: processLossKg,
    );
    PlantLedgerMath.validateProduction(batch);
    _activity.insert(
      0,
      'Production batch · ' + seedKg.toStringAsFixed(0) +
          ' kg seed · loss ' + processLossKg.toStringAsFixed(2) + ' kg',
    );
    oilStockLitres += oilLitres;
    khaliStockKg += khaliKg;
    notifyListeners();
  }
}
