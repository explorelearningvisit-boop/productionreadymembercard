import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import 'preference_memory_models.dart';

/// Offline-first personal preference memory store supporting confidence tracking,
/// evidence provenance, explicit owner corrections, and one-tap forget/delete.
class PreferenceMemoryStore extends ChangeNotifier {
  PreferenceMemoryStore._();
  static final PreferenceMemoryStore instance = PreferenceMemoryStore._();

  final Map<String, DesignPreferenceRecord> _records =
      <String, DesignPreferenceRecord>{};
  final List<String> _privacyRejections = <String>[];

  static const String defaultBridgeUrl = 'http://127.0.0.1:8765';
  bool bridgeSyncEnabled = true;

  List<DesignPreferenceRecord> get records {
    final list = _records.values.toList(growable: false);
    list.sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    return list;
  }

  List<String> get privacyRejections => List.unmodifiable(_privacyRejections);

  static bool get _isTestBinding {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains(
        'TestWidgetsFlutterBinding',
      );
    } catch (_) {
      return true;
    }
  }

  void resetForTest() {
    _records.clear();
    _privacyRejections.clear();
    notifyListeners();
  }

  List<DesignPreferenceRecord> byCategory(DesignPreferenceCategory category) =>
      records.where((r) => r.category == category).toList(growable: false);

  /// Records a design preference with mandatory privacy and approval gates.
  /// Rejects private browsing or unapproved image/session observations cleanly.
  ({bool saved, String reason, DesignPreferenceRecord? record})
  recordPreference({
    required DesignPreferenceCategory category,
    required String prefKey,
    required String valueSummary,
    required String evidenceRef,
    required String source,
    double confidence = 0.65,
    bool isPrivateBrowsing = false,
    bool approved = true,
  }) {
    if (isPrivateBrowsing || !approved) {
      final msg =
          'Privacy gate blocked storing "$prefKey" (private=$isPrivateBrowsing, approved=$approved)';
      _privacyRejections.insert(0, msg);
      if (_privacyRejections.length > 20) _privacyRejections.removeLast();
      notifyListeners();
      return (saved: false, reason: msg, record: null);
    }

    final cleanKey = prefKey.trim();
    if (cleanKey.isEmpty) {
      return (saved: false, reason: 'Empty preference key', record: null);
    }
    final compositeId = '${category.name}::$cleanKey';
    final existing = _records[compositeId];
    final now = DateTime.now().millisecondsSinceEpoch;
    if (existing != null) {
      existing.valueSummary = valueSummary.trim();
      existing.evidenceRef = evidenceRef.trim();
      existing.source = source.trim();
      existing.evidenceCount += 1;
      existing.confidence = ((existing.confidence + confidence) / 2.0 + 0.08)
          .clamp(0.0, 1.0);
      existing.updatedAtMs = now;
      notifyListeners();
      saveToFile();
      syncRecordToBridge(existing);
      return (
        saved: true,
        reason: 'Reinforced existing preference',
        record: existing,
      );
    }

    final created = DesignPreferenceRecord(
      id: compositeId,
      category: category,
      prefKey: cleanKey,
      valueSummary: valueSummary.trim(),
      confidence: confidence.clamp(0.0, 1.0),
      evidenceRef: evidenceRef.trim(),
      source: source.trim(),
      updatedAtMs: now,
    );
    _records[compositeId] = created;
    notifyListeners();
    saveToFile();
    syncRecordToBridge(created);
    return (saved: true, reason: 'Stored preference', record: created);
  }

  bool correctPreference(
    String id, {
    required String newValueSummary,
    double? newConfidence,
    String? evidenceRef,
  }) {
    final rec = _records[id];
    if (rec == null) return false;
    rec.valueSummary = newValueSummary.trim();
    if (newConfidence != null) {
      rec.confidence = newConfidence.clamp(0.0, 1.0);
    } else {
      rec.confidence = 0.95;
    }
    if (evidenceRef != null) rec.evidenceRef = evidenceRef;
    rec.correctedByOwner = true;
    rec.source = 'owner_correction';
    rec.updatedAtMs = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();
    saveToFile();
    syncRecordToBridge(rec);
    return true;
  }

  bool forgetPreference(String id) {
    final removed = _records.remove(id) != null;
    if (removed) {
      notifyListeners();
      saveToFile();
      forgetOnBridge(id);
    }
    return removed;
  }

  void clearCategory(DesignPreferenceCategory category) {
    _records.removeWhere((_, v) => v.category == category);
    notifyListeners();
    saveToFile();
  }

  void clearAll() {
    _records.clear();
    notifyListeners();
    saveToFile();
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'count': _records.length,
    'records': records.map((r) => r.toJson()).toList(growable: false),
  };

  Future<File?> _resolveFile([File? override]) async {
    if (override != null) return override;
    if (_isTestBinding) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File('${dir.path}/preference_memory.json');
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveToFile([File? override]) async {
    final file = await _resolveFile(override);
    if (file == null) return false;
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(toJson()));
    return true;
  }

  Future<bool> loadFromFile([File? override]) async {
    final file = await _resolveFile(override);
    if (file == null || !await file.exists()) return false;
    try {
      final raw = await file.readAsString();
      final m = jsonDecode(raw) as Map<String, dynamic>;
      _records.clear();
      for (final item in (m['records'] as List? ?? const []).whereType<Map>()) {
        final rec = DesignPreferenceRecord.fromJson(
          item.cast<String, dynamic>(),
        );
        if (rec.id.isNotEmpty) _records[rec.id] = rec;
      }
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Pushes a verified preference entry to Termux Bridge `:8765/ecosystem/preferences`.
  Future<bool> syncRecordToBridge(
    DesignPreferenceRecord rec, {
    String bridgeUrl = defaultBridgeUrl,
    bool bypassTestGuard = false,
  }) async {
    if (!bridgeSyncEnabled || (_isTestBinding && !bypassTestGuard)) {
      return false;
    }
    return _postBridgeJson(
      '$bridgeUrl/ecosystem/preferences',
      <String, dynamic>{
        'category': rec.category.name,
        'prefKey': rec.prefKey,
        'valueSummary': rec.valueSummary,
        'evidenceRef': rec.evidenceRef,
        'source': rec.source,
        'confidence': rec.confidence,
        'approved': true,
      },
    );
  }

  Future<bool> forgetOnBridge(
    String id, {
    String bridgeUrl = defaultBridgeUrl,
    bool bypassTestGuard = false,
  }) async {
    if (!bridgeSyncEnabled || (_isTestBinding && !bypassTestGuard)) {
      return false;
    }
    return _postBridgeJson(
      '$bridgeUrl/ecosystem/preferences',
      <String, dynamic>{'action': 'forget', 'id': id},
    );
  }

  /// Pulls SQLite preference records from Termux Bridge `:8765/ecosystem/preferences`
  /// and merges any new or fresher records without clobbering owner corrections.
  Future<int> pullFromBridge({
    String bridgeUrl = defaultBridgeUrl,
    bool bypassTestGuard = false,
  }) async {
    if (!bridgeSyncEnabled || (_isTestBinding && !bypassTestGuard)) return 0;
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 1400);
    try {
      final req = await client
          .getUrl(Uri.parse('$bridgeUrl/ecosystem/preferences'))
          .timeout(const Duration(seconds: 2));
      final resp = await req.close().timeout(const Duration(seconds: 2));
      if (resp.statusCode != 200) return 0;
      final body = await utf8.decodeStream(resp);
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return 0;
      final rawList = decoded['preferences'] as List? ?? const [];
      var merged = 0;
      for (final raw in rawList.whereType<Map>()) {
        final m = raw.cast<String, dynamic>();
        final catName = (m['category'] ?? 'visual').toString();
        final cat = DesignPreferenceCategory.values.firstWhere(
          (c) => c.name == catName,
          orElse: () => DesignPreferenceCategory.visual,
        );
        final prefKey = (m['pref_key'] ?? m['prefKey'] ?? '').toString().trim();
        if (prefKey.isEmpty) continue;
        final id = (m['id'] ?? '${cat.name}::$prefKey').toString();
        final existing = _records[id];
        if (existing != null && existing.correctedByOwner) continue;
        final updatedSec = (m['updated_at'] as num?)?.toDouble();
        final updatedMs =
            (m['updatedAtMs'] as num?)?.toInt() ??
            (updatedSec != null
                ? (updatedSec * 1000).round()
                : DateTime.now().millisecondsSinceEpoch);
        final rec = DesignPreferenceRecord(
          id: id,
          category: cat,
          prefKey: prefKey,
          valueSummary: (m['value_summary'] ?? m['valueSummary'] ?? '')
              .toString(),
          confidence: ((m['confidence'] as num?)?.toDouble() ?? 0.7).clamp(
            0.0,
            1.0,
          ),
          evidenceRef: (m['evidence_ref'] ?? m['evidenceRef'] ?? 'bridge')
              .toString(),
          source: (m['source'] ?? 'bridge').toString(),
          evidenceCount:
              (m['evidence_count'] ?? m['evidenceCount'] as num?)?.toInt() ?? 1,
          updatedAtMs: updatedMs,
          correctedByOwner:
              m['corrected_by_owner'] == 1 ||
              m['corrected_by_owner'] == true ||
              m['correctedByOwner'] == true,
        );
        if (existing == null || rec.updatedAtMs > existing.updatedAtMs) {
          _records[id] = rec;
          merged++;
        }
      }
      if (merged > 0) {
        notifyListeners();
        saveToFile();
      }
      return merged;
    } catch (_) {
      return 0;
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> _postBridgeJson(String url, Map<String, dynamic> payload) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 1200);
    try {
      final req = await client
          .postUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 2));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode(payload));
      final resp = await req.close().timeout(const Duration(seconds: 2));
      await resp.drain<void>();
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }
}
