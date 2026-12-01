import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/plant_ledger.dart';

@pragma('vm:entry-point')
Future<void> plantFirebaseBackgroundHandler(RemoteMessage message) async {
  // The operating system presents notification payloads while the app is
  // backgrounded. This handler is intentionally side-effect free.
}

class PlantSyncService {
  PlantSyncService._();

  static const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const _firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _firebaseSenderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  static bool _supabaseReady = false;
  static bool _firebaseReady = false;
  static StreamSubscription<String>? _tokenRefreshSubscription;

  static bool get isConfigured => _supabaseReady;
  static bool get pushConfigured => _firebaseReady;
  static SupabaseClient get client {
    if (!_supabaseReady) {
      throw StateError('Supabase is not configured for this build.');
    }
    return Supabase.instance.client;
  }

  static User? get currentUser => _supabaseReady ? client.auth.currentUser : null;

  static Future<void> initialize() async {
    if (_supabaseUrl.trim().isNotEmpty &&
        _supabaseAnonKey.trim().isNotEmpty) {
      await Supabase.initialize(
        url: _supabaseUrl,
        anonKey: _supabaseAnonKey,
      );
      _supabaseReady = true;
    }

    final firebaseValuesPresent = _firebaseApiKey.isNotEmpty &&
        _firebaseAppId.isNotEmpty &&
        _firebaseSenderId.isNotEmpty &&
        _firebaseProjectId.isNotEmpty;

    if (firebaseValuesPresent) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: _firebaseApiKey,
          appId: _firebaseAppId,
          messagingSenderId: _firebaseSenderId,
          projectId: _firebaseProjectId,
        ),
      );
      FirebaseMessaging.onBackgroundMessage(
        plantFirebaseBackgroundHandler,
      );
      _firebaseReady = true;
    }
  }

  static Stream<AuthState> get authChanges =>
      client.auth.onAuthStateChange;

  static Future<void> requestPhoneOtp(String phone) async {
    await client.auth.signInWithOtp(phone: phone);
  }

  static Future<void> verifyPhoneOtp({
    required String phone,
    required String token,
  }) async {
    await client.auth.verifyOTP(
      phone: phone,
      token: token,
      type: OtpType.sms,
    );
  }

  static Future<Map<String, dynamic>?> loadCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;
    return client
        .from('profiles')
        .select('organization_id, display_name, role')
        .eq('id', user.id)
        .maybeSingle();
  }

  static Future<void> registerCurrentDevice(String organizationId) async {
    if (!_firebaseReady) return;
    final user = currentUser;
    if (user == null) return;

    await FirebaseMessaging.instance.requestPermission();
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.isEmpty) return;

    await client.from('devices').upsert(
      {
        'organization_id': organizationId,
        'user_id': user.id,
        'fcm_token': token,
        'platform': 'flutter',
        'last_seen_at': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'fcm_token',
    );

    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription =
        FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      try {
        await client.from('devices').upsert(
          {
            'organization_id': organizationId,
            'user_id': user.id,
            'fcm_token': newToken,
            'platform': 'flutter',
            'last_seen_at': DateTime.now().toUtc().toIso8601String(),
          },
          onConflict: 'fcm_token',
        );
      } catch (_) {
        // A transient network issue is recoverable on the next app launch.
      }
    });
  }

  static Future<List<Product>> loadProducts(
    String organizationId,
  ) async {
    final productRows = await client
        .from('products')
        .select(
          'id, sku, name, category, selling_rate_paise, cost_basis_paise, '
          'sale_unit, stock_unit, reorder_threshold, is_saleable',
        )
        .eq('organization_id', organizationId)
        .eq('is_active', true)
        .order('name');
    final balanceRows = await client
        .from('inventory_balances')
        .select('product_id, available_qty, unit')
        .eq('organization_id', organizationId);
    final balances = <String, Map<String, dynamic>>{};
    for (final row in balanceRows) {
      balances[row['product_id'].toString()] = row;
    }

    final result = <Product>[];
    for (final row in productRows) {
      final sku = row['sku'].toString();
      final balance = balances[row['id']?.toString()] ?? const <String, dynamic>{};
      final available = num.tryParse(balance['available_qty']?.toString() ?? '0') ?? 0;
      final cost = row['cost_basis_paise'];
      result.add(
        Product(
          id: sku,
          name: row['name'].toString(),
          category: row['category'].toString(),
          unit: row['sale_unit'].toString(),
          ratePaise: (row['selling_rate_paise'] as num).toInt(),
          openingStock: available.toDouble(),
          stockUnit: (balance['unit'] ?? row['stock_unit']).toString(),
          isSaleable: row['is_saleable'] as bool? ?? true,
          costPaise: cost == null ? null : (cost as num).toInt(),
          reorderAt: (num.tryParse(row['reorder_threshold'].toString()) ?? 0).toDouble(),
        ),
      );
    }
    if (result.isEmpty) {
      throw StateError('No active product catalogue is configured for this organization.');
    }
    return result;
  }

  static Future<List<MarketRateRecord>> loadMarketRateHistory(
    String organizationId, {
    int days = 30,
  }) async {
    final since = DateTime.now()
        .subtract(Duration(days: days))
        .toUtc()
        .toIso8601String();
    final rows = await client
        .from('market_rates')
        .select('material, rate_paise, unit, effective_at, source, is_verified')
        .eq('organization_id', organizationId)
        .gte('effective_at', since)
        .order('effective_at', ascending: false)
        .limit(500);
    return rows.map((raw) {
      final row = Map<String, dynamic>.from(raw);
      return MarketRateRecord(
        material: row['material']?.toString() ?? '',
        ratePaise: (row['rate_paise'] as num?)?.toInt() ?? 0,
        unit: row['unit']?.toString() ?? '',
        effectiveAt: DateTime.parse(row['effective_at'].toString()).toLocal(),
        source: row['source']?.toString() ?? 'owner_entry',
        isVerified: row['is_verified'] as bool? ?? false,
      );
    }).where((rate) => rate.material.isNotEmpty).toList(growable: false);
  }

  static Future<Map<String, dynamic>> createInventoryProduct({
    required String sku,
    required String name,
    required String category,
    required int sellingRatePaise,
    int? costBasisPaise,
    required String saleUnit,
    required String stockUnit,
    required double openingQty,
    required double reorderThreshold,
    required bool isSaleable,
  }) async {
    final response = await client.rpc(
      'create_inventory_product',
      params: {
        'p_sku': sku,
        'p_name': name,
        'p_category': category,
        'p_selling_rate_paise': sellingRatePaise,
        'p_cost_basis_paise': costBasisPaise,
        'p_sale_unit': saleUnit,
        'p_stock_unit': stockUnit,
        'p_opening_qty': openingQty,
        'p_reorder_threshold': reorderThreshold,
        'p_is_saleable': isSaleable,
      },
    );
    if (response is Map<String, dynamic>) return response;
    throw StateError('Unexpected response from create_inventory_product.');
  }

  static Future<Map<String, dynamic>> adjustInventoryStock({
    required String productSku,
    required double quantityDelta,
    required String reason,
    required String idempotencyKey,
  }) async {
    final response = await client.rpc(
      'adjust_inventory_stock',
      params: {
        'p_product_sku': productSku,
        'p_quantity_delta': quantityDelta,
        'p_reason': reason,
        'p_idempotency_key': idempotencyKey,
      },
    );
    if (response is Map<String, dynamic>) return response;
    throw StateError('Unexpected response from adjust_inventory_stock.');
  }

  static Future<List<Map<String, dynamic>>> loadStockMovements(
    String organizationId, {
    int limit = 100,
  }) async {
    final rows = await client
        .from('stock_movements')
        .select('id, product_id, movement_type, quantity_delta, unit, reference_type, note, created_at')
        .eq('organization_id', organizationId)
        .order('created_at', ascending: false)
        .limit(limit);
    final result = List<Map<String, dynamic>>.from(rows);
    final productIds = result
        .map((row) => row['product_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (productIds.isEmpty) return result;
    final products = await client
        .from('products')
        .select('id, sku, name')
        .eq('organization_id', organizationId)
        .inFilter('id', productIds);
    final productLookup = <String, Map<String, dynamic>>{
      for (final row in products)
        row['id'].toString(): Map<String, dynamic>.from(row),
    };
    for (final movement in result) {
      final product = productLookup[movement['product_id']?.toString()];
      movement['product_sku'] = product?['sku']?.toString() ?? '';
      movement['product_name'] = product?['name']?.toString() ?? 'Unknown item';
    }
    return result;
  }

  static Future<MarketRateRecord> createMarketRate({
    required String material,
    required int ratePaise,
    required String unit,
    required DateTime effectiveAt,
    required String source,
    required bool isVerified,
  }) async {
    final user = currentUser;
    if (user == null) throw StateError('Authentication required.');
    final row = await client
        .from('market_rates')
        .insert({
          'organization_id': (await loadCurrentProfile())?['organization_id'],
          'material': material,
          'rate_paise': ratePaise,
          'unit': unit,
          'effective_at': effectiveAt.toUtc().toIso8601String(),
          'source': source,
          'is_verified': isVerified,
          'created_by': user.id,
        })
        .select('material, rate_paise, unit, effective_at, source, is_verified')
        .single();
    return MarketRateRecord(
      material: row['material'].toString(),
      ratePaise: (row['rate_paise'] as num).toInt(),
      unit: row['unit'].toString(),
      effectiveAt: DateTime.parse(row['effective_at'].toString()).toLocal(),
      source: row['source'].toString(),
      isVerified: row['is_verified'] as bool? ?? false,
    );
  }

  static Future<List<Map<String, dynamic>>> loadSuppliers(
    String organizationId,
  ) async {
    final rows = await client
        .from('suppliers')
        .select('id, name, phone, address, gstin, is_active, created_at')
        .eq('organization_id', organizationId)
        .eq('is_active', true)
        .order('name');
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<Map<String, dynamic>> createSupplier({
    required String name,
    String phone = '',
    String address = '',
    String gstin = '',
  }) async {
    final response = await client.rpc(
      'create_supplier',
      params: {
        'p_name': name,
        'p_phone': phone,
        'p_address': address,
        'p_gstin': gstin,
      },
    );
    if (response is Map<String, dynamic>) return response;
    throw StateError('Unexpected response from create_supplier.');
  }

  static Future<List<Map<String, dynamic>>> loadPurchases(
    String organizationId,
  ) async {
    final rows = await client
        .from('purchases')
        .select(
          'id, supplier_id, supplier_invoice_no, purchase_date, subtotal_paise, '
          'discount_paise, total_paise, paid_paise, outstanding_paise, created_at',
        )
        .eq('organization_id', organizationId)
        .order('purchase_date', ascending: false)
        .limit(300);
    final result = List<Map<String, dynamic>>.from(rows);
    final supplierIds = result
        .map((row) => row['supplier_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (supplierIds.isEmpty) return result;
    final supplierRows = await client
        .from('suppliers')
        .select('id, name')
        .eq('organization_id', organizationId)
        .inFilter('id', supplierIds);
    final names = <String, String>{
      for (final row in supplierRows) row['id'].toString(): row['name'].toString(),
    };
    for (final purchase in result) {
      purchase['supplier_name'] = names[purchase['supplier_id']?.toString()] ?? 'Supplier';
    }
    return result;
  }

  static Future<Map<String, dynamic>> postPurchase({
    required String supplierId,
    required String supplierInvoiceNo,
    required DateTime purchaseDate,
    required int discountPaise,
    required int paidPaise,
    required List<Map<String, dynamic>> lines,
    required String idempotencyKey,
  }) async {
    final response = await client.rpc(
      'post_purchase',
      params: {
        'p_supplier_id': supplierId,
        'p_supplier_invoice_no': supplierInvoiceNo,
        'p_purchase_date': purchaseDate.toIso8601String().substring(0, 10),
        'p_discount_paise': discountPaise,
        'p_paid_paise': paidPaise,
        'p_lines': lines,
        'p_idempotency_key': idempotencyKey,
      },
    );
    if (response is Map<String, dynamic>) return response;
    throw StateError('Unexpected response from post_purchase.');
  }

  static Future<Map<String, dynamic>> recordSupplierPayment({
    required String purchaseId,
    required int amountPaise,
    required String paymentMode,
    required String referenceNote,
    required String idempotencyKey,
  }) async {
    final response = await client.rpc(
      'record_supplier_payment',
      params: {
        'p_purchase_id': purchaseId,
        'p_amount_paise': amountPaise,
        'p_payment_mode': paymentMode,
        'p_reference_note': referenceNote,
        'p_idempotency_key': idempotencyKey,
      },
    );
    if (response is Map<String, dynamic>) return response;
    throw StateError('Unexpected response from record_supplier_payment.');
  }

  static Future<List<SaleRecord>> loadSalesWithLines(
    String organizationId, {
    int days = 365,
  }) async {
    final since = DateTime.now()
        .subtract(Duration(days: days))
        .toUtc()
        .toIso8601String();
    late final List<dynamic> rows;
    var hasOverrideAuditColumns = false;
    var hasCostSnapshots = false;

    try {
      rows = await client
          .from('sales')
          .select(
            'id, customer_name, total_paise, discount_paise, received_paise, created_at, '
            'sale_lines(product_sku, product_name, quantity, unit, unit_price_paise, '
            'standard_unit_price_paise, price_override_reason, unit_cost_paise_at_sale)',
          )
          .eq('organization_id', organizationId)
          .gte('created_at', since)
          .order('created_at', ascending: false)
          .limit(5000);
      hasOverrideAuditColumns = true;
      hasCostSnapshots = true;
    } catch (costSchemaError) {
      try {
        rows = await client
            .from('sales')
            .select(
              'id, customer_name, total_paise, discount_paise, received_paise, created_at, '
              'sale_lines(product_sku, product_name, quantity, unit, unit_price_paise, '
              'standard_unit_price_paise, price_override_reason)',
            )
            .eq('organization_id', organizationId)
            .gte('created_at', since)
            .order('created_at', ascending: false)
            .limit(5000);
        hasOverrideAuditColumns = true;
        debugPrint('Sale-time cost snapshots are not installed yet: ' + costSchemaError.toString());
      } catch (auditSchemaError) {
        rows = await client
            .from('sales')
            .select(
              'id, customer_name, total_paise, discount_paise, received_paise, created_at, '
              'sale_lines(product_sku, product_name, quantity, unit, unit_price_paise)',
            )
            .eq('organization_id', organizationId)
            .gte('created_at', since)
            .order('created_at', ascending: false)
            .limit(5000);
        debugPrint('Price override audit and cost snapshots unavailable; using base sale lines: ' +
            auditSchemaError.toString());
      }
    }

    final result = <SaleRecord>[];
    for (final raw in rows) {
      final row = Map<String, dynamic>.from(raw);
      final rawLines = row['sale_lines'];
      if (rawLines is! List || rawLines.isEmpty) continue;
      final lines = <CartLine>[];
      for (final rawLine in rawLines) {
        final line = Map<String, dynamic>.from(rawLine as Map);
        final sku = line['product_sku']?.toString() ?? '';
        final name = line['product_name']?.toString() ?? sku;
        final unit = line['unit']?.toString() ?? 'unit';
        final rate = (line['unit_price_paise'] as num?)?.toInt() ?? 0;
        final quantity =
            (num.tryParse(line['quantity']?.toString() ?? '') ?? 0).toDouble();
        if (sku.isEmpty || quantity <= 0) continue;
        final costSnapshot = hasCostSnapshots
            ? (line['unit_cost_paise_at_sale'] as num?)?.toInt()
            : null;
        lines.add(
          CartLine(
            product: Product(
              id: sku,
              name: name,
              category: 'Other',
              unit: unit,
              ratePaise: rate,
              openingStock: 0,
              stockUnit: unit,
              costPaise: costSnapshot,
            ),
            quantity: quantity,
            unitRatePaise: rate,
            standardRatePaise: hasOverrideAuditColumns
                ? (line['standard_unit_price_paise'] as num?)?.toInt() ?? rate
                : rate,
            priceOverrideReason: hasOverrideAuditColumns
                ? line['price_override_reason']?.toString() ?? ''
                : '',
          ),
        );
      }
      if (lines.isEmpty) continue;
      final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '');
      if (createdAt == null) continue;
      result.add(
        SaleRecord(
          id: row['id'].toString(),
          createdAt: createdAt.toLocal(),
          lines: lines,
          customer: row['customer_name']?.toString() ?? 'Walk-in customer',
          totalPaise: (row['total_paise'] as num?)?.toInt() ?? 0,
          receivedPaise: (row['received_paise'] as num?)?.toInt() ?? 0,
          source: 'Cloud workspace',
          discountPaise: (row['discount_paise'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return result;
  }

  static Stream<List<Map<String, dynamic>>> watchRecentSaleEvents(
    String organizationId,
  ) {
    final since = DateTime.now()
        .subtract(const Duration(hours: 24))
        .toUtc()
        .toIso8601String();
    return client
        .from('sale_events')
        .stream(primaryKey: ['id'])
        .eq('organization_id', organizationId)
        .gte('created_at', since);
  }

  static Future<Map<String, dynamic>> postProductionBatch({
    required String batchNumber,
    required double seedInputKg,
    required double oilOutputKg,
    required double oilOutputLitres,
    required double khaliOutputKg,
    double processLossKg = 0,
    String notes = '',
  }) async {
    final response = await client.rpc(
      'post_production_batch',
      params: {
        'p_batch_number': batchNumber,
        'p_seed_sku': 'mustard-seed-raw',
        'p_oil_sku': 'bulk-oil-litre',
        'p_khali_sku': 'mustard-khali-kg',
        'p_seed_input_kg': seedInputKg,
        'p_oil_output_kg': oilOutputKg,
        'p_oil_output_litres': oilOutputLitres,
        'p_khali_output_kg': khaliOutputKg,
        'p_process_loss_kg': processLossKg,
        'p_notes': notes,
      },
    );
    if (response is Map<String, dynamic>) return response;
    throw StateError('Unexpected response from post_production_batch.');
  }

  static Future<Map<String, dynamic>> recordExpense({
    required String category,
    required String description,
    required int amountPaise,
    required int paidPaise,
    required String incurredOn,
    required String idempotencyKey,
  }) async {
    final response = await client.rpc(
      'record_expense',
      params: {
        'p_category': category,
        'p_description': description,
        'p_amount_paise': amountPaise,
        'p_paid_paise': paidPaise,
        'p_incurred_on': incurredOn,
        'p_idempotency_key': idempotencyKey,
      },
    );
    if (response is Map<String, dynamic>) return response;
    throw StateError('Unexpected response from record_expense.');
  }

  static Future<List<Map<String, dynamic>>> loadCustomerLedger(
    String organizationId, {
    int days = 3650,
  }) async {
    final since = DateTime.now()
        .subtract(Duration(days: days))
        .toUtc()
        .toIso8601String();
    final rows = await client
        .from('sales')
        .select(
          'id, invoice_number, customer_name, subtotal_paise, discount_paise, '
          'total_paise, received_paise, outstanding_paise, payment_status, created_at',
        )
        .eq('organization_id', organizationId)
        .gte('created_at', since)
        .order('created_at', ascending: false)
        .limit(5000);
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<List<Map<String, dynamic>>> loadOutstandingSales(
    String organizationId,
  ) async {
    final rows = await client
        .from('sales')
        .select(
          'id, invoice_number, customer_name, total_paise, '
          'received_paise, outstanding_paise, created_at',
        )
        .eq('organization_id', organizationId)
        .gt('outstanding_paise', 0)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  static Future<Map<String, dynamic>> recordSalePayment({
    required String saleId,
    required int amountPaise,
    required String paymentMode,
    required String referenceNote,
    required String idempotencyKey,
  }) async {
    final response = await client.rpc(
      'record_sale_payment',
      params: {
        'p_sale_id': saleId,
        'p_amount_paise': amountPaise,
        'p_payment_mode': paymentMode,
        'p_reference_note': referenceNote,
        'p_idempotency_key': idempotencyKey,
      },
    );
    if (response is Map<String, dynamic>) return response;
    throw StateError('Unexpected response from record_sale_payment.');
  }

  static Stream<List<Map<String, dynamic>>> watchRecentPaymentEvents(
    String organizationId,
  ) {
    final since = DateTime.now()
        .subtract(const Duration(hours: 24))
        .toUtc()
        .toIso8601String();
    return client
        .from('payment_events')
        .stream(primaryKey: ['id'])
        .eq('organization_id', organizationId)
        .gte('created_at', since);
  }

  static Stream<List<Map<String, dynamic>>> watchRecentStockMovements(
    String organizationId,
  ) {
    final since = DateTime.now()
        .subtract(const Duration(hours: 24))
        .toUtc()
        .toIso8601String();
    return client
        .from('stock_movements')
        .stream(primaryKey: ['id'])
        .eq('organization_id', organizationId)
        .gte('created_at', since);
  }

  static Future<Map<String, dynamic>> postSale({
    required String customerName,
    required int receivedPaise,
    required List<Map<String, dynamic>> lines,
    required String idempotencyKey,
  }) async {
    final response = await client.rpc(
      'post_sale',
      params: {
        'p_customer_name': customerName,
        'p_received_amount_paise': receivedPaise,
        'p_lines': lines,
        'p_idempotency_key': idempotencyKey,
      },
    );
    if (response is Map<String, dynamic>) return response;
    throw StateError('Unexpected response from post_sale.');
  }

  static Future<void> signOut() async {
    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = null;
    if (_supabaseReady) await client.auth.signOut();
  }
}
