import 'dart:async';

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
          'sale_unit, stock_unit, reorder_threshold',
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
