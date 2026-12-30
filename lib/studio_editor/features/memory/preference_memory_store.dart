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
    return true;
  }

  bool forgetPreference(String id) {
    final removed = _records.remove(id) != null;
    if (removed) {
      notifyListeners();
      saveToFile();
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
}
