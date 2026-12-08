import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Global controller for the Figma-style visual layout inspector & live tuner.
class LayoutDebugController extends ChangeNotifier {
  LayoutDebugController._();
  static final LayoutDebugController instance = LayoutDebugController._();

  bool _enabled = false;
  bool _showGrid = true;
  bool _showBounds = true;
  bool _panelExpanded = false;

  double _fontScale = 1.0;
  double _borderWidthDelta = 0.0;
  double _radiusDelta = 0.0;
  double _graphicScale = 1.0;
  double _graphicOffsetX = 0.0;
  double _graphicOffsetY = 0.0;
  double _animSpeed = 1.0;
  double _topStripHeightDelta = 0.0;
  double _railWidthDelta = 0.0;

  bool get enabled => _enabled;
  bool get showGrid => _showGrid;
  bool get showBounds => _showBounds;
  bool get panelExpanded => _panelExpanded;

  double get fontScale => _enabled ? _fontScale : 1.0;
  double get borderWidthDelta => _enabled ? _borderWidthDelta : 0.0;
  double get radiusDelta => _enabled ? _radiusDelta : 0.0;
  double get graphicScale => _enabled ? _graphicScale : 1.0;
  double get graphicOffsetX => _enabled ? _graphicOffsetX : 0.0;
  double get graphicOffsetY => _enabled ? _graphicOffsetY : 0.0;
  double get animSpeed => _enabled ? _animSpeed : 1.0;
  double get topStripHeightDelta => _enabled ? _topStripHeightDelta : 0.0;
  double get railWidthDelta => _enabled ? _railWidthDelta : 0.0;

  void toggleEnabled() {
    _enabled = !_enabled;
    if (!_enabled) _panelExpanded = false;
    notifyListeners();
  }

  void toggleGrid() {
    _showGrid = !_showGrid;
    notifyListeners();
  }

  void toggleBounds() {
    _showBounds = !_showBounds;
    notifyListeners();
  }

  void togglePanel() {
    _panelExpanded = !_panelExpanded;
    notifyListeners();
  }

  void update({
    double? fontScale,
    double? borderWidthDelta,
    double? radiusDelta,
    double? graphicScale,
    double? graphicOffsetX,
    double? graphicOffsetY,
    double? animSpeed,
    double? topStripHeightDelta,
    double? railWidthDelta,
  }) {
    if (fontScale != null) _fontScale = fontScale;
    if (borderWidthDelta != null) _borderWidthDelta = borderWidthDelta;
    if (radiusDelta != null) _radiusDelta = radiusDelta;
    if (graphicScale != null) _graphicScale = graphicScale;
    if (graphicOffsetX != null) _graphicOffsetX = graphicOffsetX;
    if (graphicOffsetY != null) _graphicOffsetY = graphicOffsetY;
    if (animSpeed != null) _animSpeed = animSpeed;
    if (topStripHeightDelta != null) _topStripHeightDelta = topStripHeightDelta;
    if (railWidthDelta != null) _railWidthDelta = railWidthDelta;
    notifyListeners();
  }

  void resetAll() {
    _fontScale = 1.0;
    _borderWidthDelta = 0.0;
    _radiusDelta = 0.0;
    _graphicScale = 1.0;
    _graphicOffsetX = 0.0;
    _graphicOffsetY = 0.0;
    _animSpeed = 1.0;
    _topStripHeightDelta = 0.0;
    _railWidthDelta = 0.0;
    notifyListeners();
  }

  String exportJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'fontScale': double.parse(_fontScale.toStringAsFixed(2)),
      'borderWidthDelta': double.parse(_borderWidthDelta.toStringAsFixed(1)),
      'radiusDelta': double.parse(_radiusDelta.toStringAsFixed(1)),
      'graphicScale': double.parse(_graphicScale.toStringAsFixed(2)),
      'graphicOffsetX': double.parse(_graphicOffsetX.toStringAsFixed(1)),
      'graphicOffsetY': double.parse(_graphicOffsetY.toStringAsFixed(1)),
      'animSpeed': double.parse(_animSpeed.toStringAsFixed(2)),
      'topStripHeightDelta': double.parse(
        _topStripHeightDelta.toStringAsFixed(1),
      ),
      'railWidthDelta': double.parse(_railWidthDelta.toStringAsFixed(1)),
    });
  }
}

/// Wraps a widget to display its live rendered W×H, radius, and font info
/// when [LayoutDebugController.instance.enabled] is true.
class DebugBoundsTag extends StatefulWidget {
  const DebugBoundsTag({
    super.key,
    required this.label,
    required this.child,
    this.radius,
    this.fontSize,
    this.color = const Color(0xFFEF4444),
  });

  final String label;
  final Widget child;
  final double? radius;
  final double? fontSize;
  final Color color;

  @override
  State<DebugBoundsTag> createState() => _DebugBoundsTagState();
}

class _DebugBoundsTagState extends State<DebugBoundsTag> {
  final GlobalKey _key = GlobalKey();
  Size? _size;

  void _measure() {
    if (!mounted) return;
    final ctx = _key.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final newSize = box.size;
      if (_size != newSize) {
        setState(() => _size = newSize);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        if (!ctrl.enabled || !ctrl.showBounds) {
          return widget.child;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
        final sizeText = _size == null
            ? '...'
            : '${_size!.width.toStringAsFixed(0)}×${_size!.height.toStringAsFixed(0)}';
        final extra = <String>[
          if (widget.radius != null)
            'R${(widget.radius! + ctrl.radiusDelta).clamp(0, 40).toStringAsFixed(0)}',
          if (widget.fontSize != null)
            'F${(widget.fontSize! * ctrl.fontScale).toStringAsFixed(1)}',
        ].join(' ');
        final tag = extra.isEmpty
            ? '${widget.label} $sizeText'
            : '${widget.label} $sizeText $extra';

        return Stack(
          clipBehavior: Clip.none,
          children: [
            KeyedSubtree(key: _key, child: widget.child),
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: widget.color.withValues(alpha: 0.75),
                      width: 1.0,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: widget.color.withValues(alpha: 0.88),
                    borderRadius: const BorderRadius.only(
                      bottomRight: Radius.circular(4),
                    ),
                  ),
                  child: Text(
                    tag,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                      letterSpacing: 0.1,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Paints Figma-style faded vertical columns and 16dp horizontal/vertical grid lines.
class FigmaGridOverlay extends StatelessWidget {
  const FigmaGridOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        if (!ctrl.enabled || !ctrl.showGrid) {
          return const SizedBox.shrink();
        }
        return const IgnorePointer(
          child: CustomPaint(
            painter: _FigmaGridPainter(),
            child: SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _FigmaGridPainter extends CustomPainter {
  const _FigmaGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // 4-column Figma-style tinted bands
    const margin = 12.0;
    const gutter = 8.0;
    const cols = 4;
    final usableWidth = (size.width - margin * 2 - gutter * (cols - 1)).clamp(
      0.0,
      double.infinity,
    );
    final colWidth = usableWidth / cols;
    final bandPaint = Paint()
      ..color = const Color(0xFFEF4444).withValues(alpha: 0.06)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < cols; i++) {
      final left = margin + i * (colWidth + gutter);
      canvas.drawRect(Rect.fromLTWH(left, 0, colWidth, size.height), bandPaint);
    }

    // 16dp horizontal & vertical faded grid lines
    final linePaint = Paint()
      ..color = const Color(0xFF3B82F6).withValues(alpha: 0.16)
      ..strokeWidth = 0.6;
    const step = 16.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Floating compact toggle pill + expandable live tuning panel.
class DebugInspectorOverlay extends StatelessWidget {
  const DebugInspectorOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = LayoutDebugController.instance;
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        return Stack(
          children: [
            const FigmaGridOverlay(),
            if (ctrl.enabled && ctrl.panelExpanded)
              Positioned(
                left: 8,
                right: 8,
                bottom: 46,
                child: _TuningPanel(ctrl: ctrl),
              ),
            Positioned(
              right: 8,
              bottom: 8,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (ctrl.enabled) ...[
                    _MiniPill(
                      label: ctrl.showGrid ? 'Grid:ON' : 'Grid:OFF',
                      active: ctrl.showGrid,
                      onTap: ctrl.toggleGrid,
                    ),
                    const SizedBox(width: 4),
                    _MiniPill(
                      label: ctrl.showBounds ? 'Box:ON' : 'Box:OFF',
                      active: ctrl.showBounds,
                      onTap: ctrl.toggleBounds,
                    ),
                    const SizedBox(width: 4),
                    _MiniPill(
                      label: ctrl.panelExpanded ? 'Hide' : 'Tune',
                      active: ctrl.panelExpanded,
                      onTap: ctrl.togglePanel,
                    ),
                    const SizedBox(width: 4),
                  ],
                  _MiniPill(
                    label: ctrl.enabled ? 'DBG:ON' : 'DBG',
                    active: ctrl.enabled,
                    onTap: ctrl.toggleEnabled,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFF0F172A).withValues(alpha: 0.92)
                : const Color(0xFF0F172A).withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? const Color(0xFF22C55E) : Colors.white54,
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _TuningPanel extends StatelessWidget {
  const _TuningPanel({required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF0F172A).withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(14),
      elevation: 8,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF334155)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Text(
                  'Live Layout Tuner',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: ctrl.exportJson()));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Debug values copied to clipboard'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF38BDF8),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 26),
                  ),
                  child: const Text('Copy', style: TextStyle(fontSize: 11)),
                ),
                TextButton(
                  onPressed: ctrl.resetAll,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFF87171),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 26),
                  ),
                  child: const Text('Reset', style: TextStyle(fontSize: 11)),
                ),
              ],
            ),
            _SliderRow(
              label: 'Font',
              valueText: '${ctrl.fontScale.toStringAsFixed(2)}x',
              value: ctrl.fontScale,
              min: 0.80,
              max: 1.30,
              onChanged: (v) => ctrl.update(fontScale: v),
            ),
            _SliderRow(
              label: 'Strip H',
              valueText: '${ctrl.topStripHeightDelta.toStringAsFixed(0)}dp',
              value: ctrl.topStripHeightDelta,
              min: -10,
              max: 24,
              onChanged: (v) => ctrl.update(topStripHeightDelta: v),
            ),
            _SliderRow(
              label: 'Rail W',
              valueText: '${ctrl.railWidthDelta.toStringAsFixed(0)}dp',
              value: ctrl.railWidthDelta,
              min: -12,
              max: 24,
              onChanged: (v) => ctrl.update(railWidthDelta: v),
            ),
            _SliderRow(
              label: 'Graphic',
              valueText: '${ctrl.graphicScale.toStringAsFixed(2)}x',
              value: ctrl.graphicScale,
              min: 0.70,
              max: 1.50,
              onChanged: (v) => ctrl.update(graphicScale: v),
            ),
            _SliderRow(
              label: 'Gfx X',
              valueText: '${ctrl.graphicOffsetX.toStringAsFixed(0)}dp',
              value: ctrl.graphicOffsetX,
              min: -20,
              max: 20,
              onChanged: (v) => ctrl.update(graphicOffsetX: v),
            ),
            _SliderRow(
              label: 'Gfx Y',
              valueText: '${ctrl.graphicOffsetY.toStringAsFixed(0)}dp',
              value: ctrl.graphicOffsetY,
              min: -20,
              max: 20,
              onChanged: (v) => ctrl.update(graphicOffsetY: v),
            ),
            _SliderRow(
              label: 'Anim',
              valueText: '${ctrl.animSpeed.toStringAsFixed(2)}x',
              value: ctrl.animSpeed,
              min: 0.25,
              max: 3.00,
              onChanged: (v) => ctrl.update(animSpeed: v),
            ),
            _SliderRow(
              label: 'Radius',
              valueText: '${ctrl.radiusDelta.toStringAsFixed(0)}dp',
              value: ctrl.radiusDelta,
              min: -8,
              max: 12,
              onChanged: (v) => ctrl.update(radiusDelta: v),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Row(
        children: [
          SizedBox(
            width: 50,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 10),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                activeColor: const Color(0xFF22C55E),
                inactiveColor: Colors.white24,
                onChanged: onChanged,
              ),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              valueText,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF38BDF8),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
