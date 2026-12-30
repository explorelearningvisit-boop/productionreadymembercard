import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../multi_cursor_stage/agent_pool_ledger.dart';

/// Curved Dynamic-Notch Edge Dock (inspired by owner Image 1) displaying
/// circular provider quota rings (`76%`, `88%`, `92%`, `95%`), full untruncated
/// model badges on expand/tap, and account-specific neon ring colors.
class CurvedQuotaEdgeDock extends StatefulWidget {
  const CurvedQuotaEdgeDock({
    super.key,
    this.onOpenSettings,
    this.initialExpanded = false,
  });

  final VoidCallback? onOpenSettings;
  final bool initialExpanded;

  @override
  State<CurvedQuotaEdgeDock> createState() => _CurvedQuotaEdgeDockState();
}

class _CurvedQuotaEdgeDockState extends State<CurvedQuotaEdgeDock> {
  late bool _showLabels = widget.initialExpanded;
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final ledger = AgentPoolLedger.instance;
    return ListenableBuilder(
      listenable: ledger,
      builder: (_, _) {
        final shown = ledger.accounts
            .where((a) => a.provider != 'Local')
            .take(4)
            .toList();
        final activeAcc = shown.cast<AgentPoolAccount?>().firstWhere(
          (a) => a?.id == _selectedId,
          orElse: () => shown.isNotEmpty ? shown.first : null,
        );
        return Row(
          key: const ValueKey('curved-quota-edge-dock'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (_showLabels && activeAcc != null)
              Container(
                key: const ValueKey('curved-quota-label-pill'),
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xEC090D16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: activeAcc.accentColor.withValues(alpha: 0.78),
                    width: 1.2,
                  ),
                  boxShadow: const [
                    BoxShadow(color: Color(0x33000000), blurRadius: 10),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${activeAcc.provider} ${activeAcc.accountLabel} · ${activeAcc.modelName}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${(activeAcc.remainingPct * 100).round()}% left · ${activeAcc.formattedWindow} · ${activeAcc.effortLabel}',
                      style: TextStyle(
                        color: activeAcc.accentColor,
                        fontSize: 8.6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xF0080B12),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(22),
                  right: Radius.circular(18),
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 1.0,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 14,
                    offset: Offset(-2, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final acc in shown) ...[
                    InkWell(
                      key: ValueKey('edge-quota-ring-${acc.id}'),
                      onTap: () {
                        setState(() {
                          _selectedId = acc.id;
                          _showLabels = !_showLabels || _selectedId != acc.id;
                        });
                      },
                      onLongPress: () => ledger.toggleAccount(acc.id),
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 30,
                              height: 30,
                              child: CustomPaint(
                                painter: _QuotaArcRingPainter(
                                  progress: acc.enabled
                                      ? acc.remainingPct
                                      : 0.08,
                                  color: acc.enabled
                                      ? acc.accentColor
                                      : const Color(0xFF475569),
                                ),
                                child: Center(
                                  child: Icon(
                                    _iconForProvider(
                                      acc.provider,
                                      acc.modelName,
                                    ),
                                    size: 13,
                                    color: acc.enabled
                                        ? Colors.white
                                        : Colors.white38,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 1.5),
                            Text(
                              '${(acc.remainingPct * 100).round()}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8.0,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  InkWell(
                    key: const ValueKey('edge-quota-settings-btn'),
                    onTap:
                        widget.onOpenSettings ??
                        () => setState(() => _showLabels = !_showLabels),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: Color(0xFF151B28),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.settings_rounded,
                        size: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static IconData _iconForProvider(String provider, String model) {
    final p = provider.toLowerCase();
    final m = model.toLowerCase();
    if (m.contains('helium')) return Icons.bolt_rounded;
    if (p.contains('agy')) return Icons.auto_awesome_rounded;
    if (p.contains('opencode')) return Icons.hub_rounded;
    if (p.contains('openrouter')) return Icons.route_rounded;
    return Icons.memory_rounded;
  }
}

class _QuotaArcRingPainter extends CustomPainter {
  const _QuotaArcRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - 4) / 2;
    final bg = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    canvas.drawCircle(center, radius, bg);

    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.8;
    final sweep = 2 * math.pi * progress.clamp(0.02, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      fg,
    );
  }

  @override
  bool shouldRepaint(covariant _QuotaArcRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
