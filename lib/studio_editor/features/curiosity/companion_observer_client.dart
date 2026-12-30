import 'package:flutter/foundation.dart';

import '../../../services/ai_alert_service.dart';
import '../memory/preference_memory_models.dart';
import '../memory/preference_memory_store.dart';
import '../orchestrator/ecosystem_event_bus.dart';
import 'curiosity_engine.dart';

enum ObservationKind {
  accidentalClick,
  uncertain,
  intentionalSelection,
  repeatedPreference,
  explicitlyApproved,
}

class CompanionObservation {
  const CompanionObservation({
    required this.id,
    required this.domain,
    required this.itemTitle,
    required this.dwellMs,
    required this.kind,
    required this.approved,
    required this.styleTags,
    required this.timestampMs,
  });

  final String id;
  final String domain;
  final String itemTitle;
  final int dwellMs;
  final ObservationKind kind;
  final bool approved;
  final List<String> styleTags;
  final int timestampMs;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'domain': domain,
    'itemTitle': itemTitle,
    'dwellMs': dwellMs,
    'kind': kind.name,
    'approved': approved,
    'styleTags': styleTags,
    'timestampMs': timestampMs,
  };
}

/// Strictly opt-in companion browser observer limited to Studio-controlled and
/// supported design inspiration domains (Living AI Ecosystem Part 2).
class CompanionObserverClient extends ChangeNotifier {
  CompanionObserverClient._();
  static final CompanionObserverClient instance = CompanionObserverClient._();

  static const Set<String> supportedDomains = <String>{
    'pinterest.com',
    'dribbble.com',
    'behance.net',
    'figma.com',
    'flutter.dev',
    'pub.dev',
    'material.io',
    'studio_internal',
  };

  bool _optInEnabled = false;
  bool _channelBound = false;
  final List<CompanionObservation> _history = <CompanionObservation>[];
  final Map<String, int> _tagRepeats = <String, int>{};
  int _ignoredAccidentalCount = 0;
  int _blockedPrivacyCount = 0;

  bool get optInEnabled => _optInEnabled;
  bool get isChannelBound => _channelBound;
  List<CompanionObservation> get history => List.unmodifiable(_history);
  int get ignoredAccidentalCount => _ignoredAccidentalCount;
  int get blockedPrivacyCount => _blockedPrivacyCount;

  /// Binds native Android Companion WebView events arriving via `bad_gym/asset_picker`.
  void bindAlertChannel() {
    if (_channelBound) return;
    _channelBound = true;
    AiAlertService.instance.onCompanionBrowserEvent = (raw) {
      final domain = (raw['domain'] ?? '').toString();
      final title = (raw['itemTitle'] ?? '').toString();
      final dwell = (raw['dwellMs'] as num?)?.toInt() ?? 0;
      final approved = raw['userApprovedDownload'] == true;
      final tags = (raw['styleTags'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(growable: false);
      recordBrowserEvent(
        domain: domain,
        itemTitle: title,
        dwellMs: dwell,
        userApprovedDownload: approved,
        styleTags: tags,
      );
    };
  }

  void resetForTest() {
    _optInEnabled = false;
    _history.clear();
    _tagRepeats.clear();
    _ignoredAccidentalCount = 0;
    _blockedPrivacyCount = 0;
    notifyListeners();
  }

  void setOptIn(bool enabled) {
    if (_optInEnabled == enabled) return;
    _optInEnabled = enabled;
    notifyListeners();
  }

  static bool isSupportedDomain(String domain) {
    final clean = domain.trim().toLowerCase();
    return supportedDomains.any((d) => clean == d || clean.endsWith('.$d'));
  }

  /// Processes an explicit supported-browser or Pinterest session interaction.
  /// Never observes when opted-out, private-browsing, or on unsupported sites.
  CompanionObservation? recordBrowserEvent({
    required String domain,
    required String itemTitle,
    required int dwellMs,
    bool userApprovedDownload = false,
    bool isPrivateBrowsing = false,
    List<String> styleTags = const <String>[],
  }) {
    if (!_optInEnabled || isPrivateBrowsing || !isSupportedDomain(domain)) {
      _blockedPrivacyCount++;
      notifyListeners();
      return null;
    }

    var repeated = false;
    for (final tag in styleTags) {
      final t = tag.trim().toLowerCase();
      if (t.isEmpty) continue;
      if (dwellMs >= 4000 || userApprovedDownload) {
        final next = (_tagRepeats[t] ?? 0) + 1;
        _tagRepeats[t] = next;
        if (next >= 2) repeated = true;
      }
    }

    final ObservationKind kind;
    if (userApprovedDownload) {
      kind = ObservationKind.explicitlyApproved;
    } else if (dwellMs < 1800 && !repeated) {
      kind = ObservationKind.accidentalClick;
      _ignoredAccidentalCount++;
    } else if (repeated) {
      kind = ObservationKind.repeatedPreference;
    } else if (dwellMs >= 4500) {
      kind = ObservationKind.intentionalSelection;
    } else {
      kind = ObservationKind.uncertain;
    }

    final ev = CompanionObservation(
      id: 'obs_${DateTime.now().millisecondsSinceEpoch}_${_history.length + 1}',
      domain: domain.trim().toLowerCase(),
      itemTitle: itemTitle.trim(),
      dwellMs: dwellMs,
      kind: kind,
      approved: userApprovedDownload,
      styleTags: styleTags,
      timestampMs: DateTime.now().millisecondsSinceEpoch,
    );
    _history.insert(0, ev);
    if (_history.length > 40) _history.removeLast();

    // Accidental/uncertain clicks NEVER pollute preference memory or wake agents
    if (kind == ObservationKind.accidentalClick ||
        kind == ObservationKind.uncertain) {
      notifyListeners();
      return ev;
    }

    EcosystemEventBus.instance.publish(
      kind == ObservationKind.repeatedPreference
          ? EcosystemEventType.repeatedPattern
          : EcosystemEventType.browserNavigation,
      source: 'companion:$domain',
      targetId: itemTitle,
      summary: '${kind.name}: $itemTitle (${dwellMs}ms)',
    );

    if (userApprovedDownload) {
      PreferenceMemoryStore.instance.recordPreference(
        category: DesignPreferenceCategory.approvedReference,
        prefKey: itemTitle,
        valueSummary: styleTags.isEmpty
            ? 'Approved reference from $domain'
            : 'Tags: ${styleTags.join(", ")}',
        evidenceRef: '$domain#${ev.id}',
        source: 'pinterest_approved',
        confidence: 0.85,
        approved: true,
      );
    }

    if (kind == ObservationKind.repeatedPreference && styleTags.isNotEmpty) {
      final primaryTag = styleTags.first;
      CuriosityEngine.instance.considerPattern(
        dedupeKey: 'pattern_$primaryTag',
        question:
            'Aap baar-baar "$primaryTag" style choose kar rahe hain — kya isko aapka default UI style banayein?',
        category: _categoryForTag(primaryTag),
        prefKey: primaryTag,
        prefValue: 'Preferred $primaryTag surface/accent',
        score: 0.78,
        evidenceSummary: 'Repeated across $domain ($itemTitle)',
        originAgent: 'CuriosityBot',
        discussion: [
          AgentDiscussionNote(
            fromAgent: 'ObserverBot',
            toAgent: 'StyleBot',
            note:
                'Saw repeated "$primaryTag" selection on $domain ($itemTitle)',
            timestampMs: ev.timestampMs,
          ),
        ],
      );
    }

    notifyListeners();
    return ev;
  }

  static DesignPreferenceCategory _categoryForTag(String tag) {
    final l = tag.toLowerCase();
    if (l.contains('glass') || l.contains('frost')) {
      return DesignPreferenceCategory.glassMaterial;
    }
    if (l.contains('border') || l.contains('radius')) {
      return DesignPreferenceCategory.borderRadius;
    }
    if (l.contains('font') || l.contains('type')) {
      return DesignPreferenceCategory.typography;
    }
    if (l.contains('color') || l.contains('lime') || l.contains('neon')) {
      return DesignPreferenceCategory.colour;
    }
    return DesignPreferenceCategory.visual;
  }
}
