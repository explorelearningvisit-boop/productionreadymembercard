import 'package:flutter/material.dart';

import '../../studio_controller.dart';
import 'canva_theme.dart';
import 'studio_chrome_geometry.dart';

/// Focused Canva-style slim Translucent Liquid Glass bottom slider tray
/// (`~132dp` tall) letting users tweak **Fill, Border, Radius, Liquid Blur,
/// Opacity, and Text FX** without covering the upper dashboard cards.
class CanvaFocusedToolTray extends StatefulWidget {
  const CanvaFocusedToolTray({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<CanvaFocusedToolTray> createState() => _CanvaFocusedToolTrayState();
}

class _CanvaFocusedToolTrayState extends State<CanvaFocusedToolTray> {
  final GlobalKey _trayKey = GlobalKey();
  int _tab = 0; // 0=Fill/Color, 1=Shape/Glass, 2=FX
  double _dragDx = 0.0;
  double _dragDy = 0.0;

  static const _quickColors = <int>[
    0xFF00C4CC,
    0xFF7D2AE8,
    0xFF22C55E,
    0xFFEF4444,
    0xFFF59E0B,
    0xFF0F172A,
    0xFFFFFFFF,
  ];

  void _onHeaderDrag(
    DragUpdateDetails d,
    Size size,
    double bottomPad,
    double trayWidth,
  ) {
    setState(() {
      final maxLeft = (size.width - trayWidth - 4.0).clamp(4.0, size.width);
      final maxBottom = (size.height - 150.0).clamp(12.0, size.height);
      _dragDx = (_dragDx + d.delta.dx).clamp(4.0 - 8.0, maxLeft - 8.0);
      _dragDy = (_dragDy + d.delta.dy).clamp(
        bottomPad - maxBottom,
        bottomPad - 12.0,
      );
    });
  }

  void _resetDrag() {
    setState(() {
      _dragDx = 0.0;
      _dragDy = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final id = ctrl.selectedId;
    if (!ctrl.enabled || !ctrl.focusedToolTrayOpen || id == null) {
      ctrl.reportShellRect('CanvaFocusedTray', null);
      return const SizedBox.shrink();
    }
    StudioChromeGeometry.scheduleReportRect(ctrl, 'CanvaFocusedTray', _trayKey);
    final ov = ctrl.overrideFor(id);
    final bottomPad = StudioChromeGeometry.focusedTrayBottom(ctrl);
    final rightPad = ctrl.canvaRailCollapsed ? 38.0 : 64.0;

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          if (size.width < 16 || size.height < 16) {
            return const SizedBox.shrink();
          }
          final trayWidth = (size.width - 8.0 - rightPad).clamp(
            180.0,
            size.width - 16.0,
          );
          final maxLeft = (size.width - trayWidth - 4.0).clamp(4.0, size.width);
          final leftPos = (8.0 + _dragDx).clamp(4.0, maxLeft);
          final maxBottom = (size.height - 150.0).clamp(12.0, size.height);
          final bottomPos = (bottomPad - _dragDy).clamp(12.0, maxBottom);

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: leftPos,
                bottom: bottomPos,
                width: trayWidth,
                child: AnimatedOpacity(
                  opacity: ctrl.toolBarPeek ? 0.28 : 1.0,
                  duration: const Duration(milliseconds: 140),
                  child: Material(
                    key: const ValueKey('canva-focused-tray'),
                    color: Colors.transparent,
                    child: KeyedSubtree(
                      key: _trayKey,
                      child: CanvaLiquidGlassSurface(
                        borderRadius: 16,
                        blurSigma: 18,
                        padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GestureDetector(
                              key: const ValueKey('canva-focused-tray-drag'),
                              behavior: HitTestBehavior.opaque,
                              onPanUpdate: (d) =>
                                  _onHeaderDrag(d, size, bottomPad, trayWidth),
                              onDoubleTap: _resetDrag,
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.drag_indicator_rounded,
                                    size: 13,
                                    color: CanvaStudioTokens.inkMuted,
                                  ),
                                  const SizedBox(width: 2),
                                  Expanded(
                                    child: SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      physics: const BouncingScrollPhysics(),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            id.replaceFirst('Shape:', '⬡ '),
                                            style: const TextStyle(
                                              color:
                                                  CanvaStudioTokens.inkPrimary,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          for (final item in const [
                                            (0, 'Fill'),
                                            (1, 'Glass·R'),
                                            (2, 'TextFX'),
                                          ])
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                right: 4,
                                              ),
                                              child: CanvaMiniChip(
                                                label: item.$2,
                                                active: _tab == item.$1,
                                                onTap: () => setState(
                                                  () => _tab = item.$1,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  InkWell(
                                    key: const ValueKey(
                                      'canva-focused-tray-peek',
                                    ),
                                    onTap: ctrl.toggleToolBarPeek,
                                    borderRadius: BorderRadius.circular(10),
                                    child: Padding(
                                      padding: const EdgeInsets.all(2),
                                      child: Icon(
                                        ctrl.toolBarPeek
                                            ? Icons.visibility_off_rounded
                                            : Icons.visibility_rounded,
                                        size: 15,
                                        color: ctrl.toolBarPeek
                                            ? CanvaStudioTokens.headerViolet
                                            : CanvaStudioTokens.inkSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  InkWell(
                                    key: const ValueKey(
                                      'canva-focused-tray-close',
                                    ),
                                    onTap: ctrl.toggleFocusedToolTray,
                                    borderRadius: BorderRadius.circular(10),
                                    child: const Padding(
                                      padding: EdgeInsets.all(2),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: CanvaStudioTokens.inkSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            if (_tab == 0)
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    CanvaMiniChip(
                                      label: 'Clear',
                                      active: ov.bgColorValue == 0x00000000,
                                      onTap: () => ctrl.updateElement(
                                        id,
                                        ov.copyWith(bgColorValue: 0x00000000),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    for (final hex in _quickColors)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 5,
                                        ),
                                        child: GestureDetector(
                                          onTap: () => ctrl.updateElement(
                                            id,
                                            ov.copyWith(
                                              bgColorValue: hex,
                                              bgWash: true,
                                            ),
                                          ),
                                          child: Container(
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              color: Color(hex),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: ov.bgColorValue == hex
                                                    ? CanvaStudioTokens
                                                          .selectionViolet
                                                    : CanvaStudioTokens
                                                          .borderSubtle,
                                                width: ov.bgColorValue == hex
                                                    ? 2.2
                                                    : 1.0,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              )
                            else if (_tab == 1)
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _CompactGlassSlider(
                                    label:
                                        'R:${(ov.borderRadius ?? 14).round()} [0-40]',
                                    value: (ov.borderRadius ?? 14).clamp(0, 40),
                                    max: 40,
                                    onChanged: (v) => ctrl.updateElement(
                                      id,
                                      ov.copyWith(borderRadius: v),
                                    ),
                                  ),
                                  _CompactGlassSlider(
                                    label:
                                        'Frost:${ov.frostBlur.round()} [0-28]',
                                    value: ov.frostBlur.clamp(0, 28),
                                    max: 28,
                                    onChanged: (v) => ctrl.updateElement(
                                      id,
                                      ov.copyWith(frostBlur: v),
                                    ),
                                  ),
                                  _CompactGlassSlider(
                                    label:
                                        'Alpha:${(ov.opacity * 100).round()}%',
                                    value: (ov.opacity * 100).clamp(10, 100),
                                    max: 100,
                                    onChanged: (v) => ctrl.updateElement(
                                      id,
                                      ov.copyWith(
                                        opacity: (v / 100).clamp(0.10, 1.0),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            else
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (final fx in const [
                                      (0, 'None'),
                                      (1, 'Shadow'),
                                      (2, 'Lift'),
                                      (3, 'Hollow'),
                                      (4, 'Splice'),
                                      (5, 'Echo'),
                                      (6, 'Glitch'),
                                      (7, 'Neon'),
                                    ])
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 4,
                                        ),
                                        child: CanvaMiniChip(
                                          label: fx.$2,
                                          active: ov.textFxStyle == fx.$1,
                                          onTap: () => ctrl.updateElement(
                                            id,
                                            ov.copyWith(textFxStyle: fx.$1),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CompactGlassSlider extends StatelessWidget {
  const _CompactGlassSlider({
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: CanvaStudioTokens.inkPrimary,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2.5,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: value,
                min: 0,
                max: max,
                activeColor: CanvaStudioTokens.headerViolet,
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
