import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'ref_51_catalog.dart';
import 'shade_catalog.dart';
import 'studio_controller.dart';
import 'studio_models.dart';
import 'studio_surface_fx_painters.dart';

/// Compact visual layered-thumbnail button placed directly in the main bottom
/// Studio Toolbar so all 9 visual kits are one tap away at all times.
class StudioRefKitsToolbarButton extends StatelessWidget {
  const StudioRefKitsToolbarButton({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  Widget build(BuildContext context) {
    final active = ctrl.refKitsPanelOpen;
    return InkWell(
      key: const ValueKey('toolbar-ref-kits-btn'),
      onTap: ctrl.toggleRefKitsPanel,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 28,
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: active
                ? const [Color(0xFF0E7490), Color(0xFF10B981)]
                : const [Color(0xFF1E293B), Color(0xFF0F172A)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? const Color(0xFF34D399) : Colors.white30,
            width: active ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 30,
              height: 18,
              child: Stack(
                children: [
                  for (var i = 0; i < 3; i++)
                    Positioned(
                      left: i * 6.0,
                      top: 0,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          width: 14,
                          height: 18,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: Colors.white70,
                              width: 0.7,
                            ),
                            color: Color(kOwnerRefKits9[i].accentHex),
                          ),
                          child: Image.asset(
                            kOwnerRefKits9[i].assetPath,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 5),
            Text(
              'Ref Kits',
              style: TextStyle(
                color: active ? Colors.white : const Color(0xFFE2E8F0),
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal scrollable strip displaying REAL reference thumbnail cards for
/// all 9 uploaded images. Rendered both inside `Box/BG` Inspector and at the
/// top of [StudioRefKitsDrawerPanel].
class StudioRefKitsVisualStrip extends StatelessWidget {
  const StudioRefKitsVisualStrip({
    super.key,
    required this.ctrl,
    this.compact = false,
  });

  final LayoutDebugController ctrl;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cardW = compact ? 74.0 : 84.0;
    final cardH = compact ? 84.0 : 98.0;
    final selectedIdx = ctrl.selectedRefKitIndex;
    return SizedBox(
      height: cardH,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: kOwnerRefKits9.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, idx) {
          final kit = kOwnerRefKits9[idx];
          final isSel =
              (ctrl.refKitsPanelOpen && selectedIdx == idx) ||
              ctrl.activeDesignThemeName == kit.themeName;
          return InkWell(
            key: ValueKey('ref-kit-card-$idx'),
            borderRadius: BorderRadius.circular(11),
            onTap: () => ctrl.selectRefKit(idx, openDrawer: true),
            child: Container(
              width: cardW,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: Color(kit.bgHex),
                border: Border.all(
                  color: isSel
                      ? const Color(0xFF38BDF8)
                      : Colors.white.withValues(alpha: 0.45),
                  width: isSel ? 2.0 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(
                      kit.accentHex,
                    ).withValues(alpha: isSel ? 0.55 : 0.22),
                    blurRadius: isSel ? 10 : 5,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9.5),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      kit.assetPath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(kit.bgHex), Color(kit.accentHex)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                    ),
                    // Top badge count pill
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.white30, width: 0.6),
                        ),
                        child: Text(
                          kit.badgeCount,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    // Bottom legible dark-glass title strip
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 4,
                        ),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x00000000), Color(0xD9090D16)],
                          ),
                        ),
                        child: Text(
                          kit.shortTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Interactive 9-Image Visual Sub-Studio Drawer opened directly from the Studio
/// Toolbar (`Ref Kits`) or any thumbnail card inside `Box/BG`.
class StudioRefKitsDrawerPanel extends StatefulWidget {
  const StudioRefKitsDrawerPanel({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<StudioRefKitsDrawerPanel> createState() =>
      _StudioRefKitsDrawerPanelState();
}

class _StudioRefKitsDrawerPanelState extends State<StudioRefKitsDrawerPanel> {
  static const List<(int, String, String)> _sectionTabs =
      <(int, String, String)>[
        (0, '9 Quick Kits', 'ref-tab-quick-9'),
        (1, '51 Boards', 'ref-tab-51-boards'),
        (2, '10 FX & Figma', 'ref-tab-graphic-fx'),
        (3, '18 Dividers', 'ref-tab-dividers-18'),
        (4, 'Palettes (40+)', 'ref-tab-palettes'),
      ];

  static const List<String> _board51Categories = <String>[
    'All (51)',
    'Glass & Liquid',
    'Patterns & Grid',
    'FX & Figma',
    'Palettes & Ribbons',
    'Dividers & Layout',
    'Neon & 3D Depth',
  ];

  // Top segmented studio section (0..4, default 0 keeps 9 Quick Kits intact)
  int _studioSection = 0;
  int _lastKnownRefKitIdx = 0;
  int _lastKnownInitialSection = 0;
  // Section 1 (51 Boards) active category filter
  String _board51Category = 'All (51)';
  // Section 3 (18 Dividers) state
  int _selectedDividerIdx = 1;
  int _dividerEdge = 0;
  double _dividerHeight = 28.0;
  int? _dividerColorHex = 0xFF6366F1;
  // Section 4 (Palettes 40+) target: 0=BG, 1=Gradient, 2=Border, 3=Glow
  int _paletteTargetMode = 0;

  // Tone target selector for Images 7/8/9: 0=BG, 1=Text, 2=Border, 3=MirrorGlow, 4=GradPair
  int _toneTarget = 0;
  // Image 2 Mosaic mode: true = Attached grid overlay, false = Individual Tile
  bool _mosaicAttached = true;
  // Active leaf variant index (remembered for + Add Leaf Card)
  int _selectedLeafIdx = 0;
  // Lock 1:1 square aspect ratio on Mosaic tile Width/Height sliders
  bool _lockMosaicSquare = true;
  // Cache latest applied ElementOverride so user can Copy Style with 1 tap
  ElementOverride _lastVarietyStyle = const ElementOverride();

  @override
  void initState() {
    super.initState();
    _lastKnownRefKitIdx = widget.ctrl.selectedRefKitIndex;
    _lastKnownInitialSection = widget.ctrl.refKitsInitialSection;
    _studioSection = widget.ctrl.refKitsInitialSection.clamp(0, 4);
  }

  @override
  void didUpdateWidget(covariant StudioRefKitsDrawerPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ctrl.refKitsInitialSection != _lastKnownInitialSection) {
      _lastKnownInitialSection = widget.ctrl.refKitsInitialSection;
      _studioSection = _lastKnownInitialSection.clamp(0, 4);
    }
    if (widget.ctrl.selectedRefKitIndex != _lastKnownRefKitIdx) {
      _lastKnownRefKitIdx = widget.ctrl.selectedRefKitIndex;
      if (widget.ctrl.refKitsInitialSection == 0) {
        _studioSection = 0;
      }
    }
  }

  List<String> get _activeTargets {
    final ctrl = widget.ctrl;
    return ctrl.multiMode && ctrl.multiSelectedIds.isNotEmpty
        ? ctrl.multiSelectedIds.toList()
        : <String>[ctrl.selectedId ?? 'Attend'];
  }

  void _applyAndRemember(
    ElementOverride Function(ElementOverride cur) buildPatch, {
    bool syncChildText = false,
  }) {
    final targetId = widget.ctrl.selectedId ?? 'Attend';
    final sample = buildPatch(widget.ctrl.overrideFor(targetId));
    setState(() => _lastVarietyStyle = sample);
    widget.ctrl.applyRefStyleToSelection(
      buildPatch,
      syncChildText: syncChildText,
    );
  }

  void _applyToneColor(int hex, {int? gradPartner, bool isDarkColor = false}) {
    final isTextTarget = _toneTarget == 1;
    final autoTextColor = isDarkColor
        ? 0xFFFFFFFF
        : (Color(hex).computeLuminance() > 0.54 ? 0xFF0F172A : 0xFFFFFFFF);
    _applyAndRemember((cur) {
      switch (_toneTarget) {
        case 1:
          return cur.copyWith(textColorValue: hex, clearTextGradient: true);
        case 2:
          return cur.copyWith(
            borderColorValue: hex,
            borderWidth: (cur.borderWidth ?? 0) > 0.5 ? cur.borderWidth : 1.6,
          );
        case 3:
          return cur.copyWith(
            shadowColorValue: (hex & 0x00FFFFFF) | 0x88000000,
            secondaryShadowColorValue: (hex & 0x00FFFFFF) | 0x88000000,
            shadowBlur: cur.shadowBlur > 2 ? cur.shadowBlur : 18.0,
          );
        case 4:
          return cur.copyWith(
            bgColorValue: hex,
            bgGradientValue: gradPartner ?? hex,
            clearBgGradientMid: true,
            borderColorValue: 0xEEFFFFFF,
            borderWidth: 1.5,
            shadowColorValue: (hex & 0x00FFFFFF) | 0x66000000,
            secondaryShadowColorValue: (hex & 0x00FFFFFF) | 0x66000000,
            shadowBlur: 18.0,
            bgStrength: 1.0,
            textColorValue: autoTextColor,
            clearTextGradient: true,
          );
        default:
          return cur.copyWith(
            bgColorValue: hex,
            clearBgGradient: gradPartner == null,
            bgGradientValue: gradPartner,
            clearBgGradientMid: true,
            borderColorValue: 0xEEFFFFFF,
            borderWidth: 1.4,
            bgStrength: 1.0,
            textColorValue: autoTextColor,
            clearTextGradient: true,
          );
      }
    }, syncChildText: isTextTarget || _toneTarget == 0 || _toneTarget == 4);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.ctrl;
    final targetLabel = ctrl.multiMode && ctrl.multiSelectedIds.isNotEmpty
        ? 'Multi (${ctrl.multiSelectedIds.length})'
        : (ctrl.selectedId ?? 'Attend (Default)');

    final inner = Padding(
      // Reserve bottom-right space so no swatch or button hides under
      // the floating panel resize handle.
      padding: const EdgeInsets.only(right: 20, bottom: 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionSwitcher(),
          const SizedBox(height: 8),
          if (_studioSection == 0)
            ..._buildSection0QuickKits9(ctrl, targetLabel)
          else if (_studioSection == 1)
            _buildSection1Boards51(ctrl, targetLabel)
          else if (_studioSection == 2)
            _buildSection2GraphicAndFigmaFx(ctrl, targetLabel)
          else if (_studioSection == 3)
            _buildSection3Dividers18(ctrl, targetLabel)
          else
            _buildSection4Palettes40Plus(ctrl, targetLabel),
          const SizedBox(height: 8),
          _buildLiveFxTuner(),
        ],
      ),
    );

    if (ctrl.panelSize != null || ctrl.panelMaximized) {
      return SingleChildScrollView(child: inner);
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 380),
      child: SingleChildScrollView(child: inner),
    );
  }

  Widget _buildSectionSwitcher() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xD80F172A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final tab in _sectionTabs)
            InkWell(
              key: ValueKey(tab.$3),
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _studioSection = tab.$1),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4.5,
                ),
                decoration: BoxDecoration(
                  color: _studioSection == tab.$1
                      ? const Color(0xFF0EA5E9).withValues(alpha: 0.36)
                      : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _studioSection == tab.$1
                        ? const Color(0xFF38BDF8)
                        : Colors.white24,
                    width: _studioSection == tab.$1 ? 1.2 : 0.8,
                  ),
                ),
                child: Text(
                  tab.$2,
                  style: TextStyle(
                    color: _studioSection == tab.$1
                        ? Colors.white
                        : const Color(0xFFCBD5E1),
                    fontSize: 9.2,
                    fontWeight: _studioSection == tab.$1
                        ? FontWeight.w800
                        : FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildSection0QuickKits9(
    LayoutDebugController ctrl,
    String targetLabel,
  ) {
    final idx = ctrl.selectedRefKitIndex;
    final kit = kOwnerRefKits9[idx];
    return <Widget>[
      StudioRefKitsVisualStrip(ctrl: ctrl),
      const SizedBox(height: 8),
      // Active Image Banner + Universal Action Bar (high-contrast dark glass card)
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xD80F172A),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Color(kit.accentHex).withValues(alpha: 0.78),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    width: 34,
                    height: 34,
                    child: Image.asset(
                      kit.assetPath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          ColoredBox(color: Color(kit.accentHex)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kit.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${kit.subtitle} · Target: $targetLabel',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFCBD5E1),
                          fontSize: 9.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _kitBtn(
                  key: const ValueKey('ref-kit-apply-theme-btn'),
                  label: 'Apply Full Theme',
                  color: Color(kit.accentHex),
                  onTap: () {
                    final theme = kAllBuiltinDesignThemes.firstWhere(
                      (t) => t.name == kit.themeName,
                      orElse: () => kAllBuiltinDesignThemes.first,
                    );
                    ctrl.applyDesignTheme(theme);
                  },
                ),
                _kitBtn(
                  key: const ValueKey('ref-kit-add-card-btn'),
                  label: '+ Add Card / Shape',
                  color: const Color(0xFF10B981),
                  onTap: () => ctrl.addRefKitStyledCard(
                    idx,
                    variantIndex: idx == 2 ? _selectedLeafIdx : 0,
                  ),
                ),
                _kitBtn(
                  key: const ValueKey('ref-kit-copy-style-btn'),
                  label: 'Copy Style',
                  color: const Color(0xFF8B5CF6),
                  onTap: () {
                    final hasSample = !_lastVarietyStyle.isDefault;
                    final styleToCopy = hasSample
                        ? _lastVarietyStyle
                        : ctrl.overrideFor(ctrl.selectedId ?? 'Attend');
                    ctrl.copyStyleOverride(styleToCopy);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Style copied — tap any element & Paste!',
                          ),
                          duration: Duration(milliseconds: 1400),
                        ),
                      );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      _buildKitSubStudio(idx),
      const SizedBox(height: 10),
      _buildLivingMotionBar(),
    ];
  }

  Widget _buildKitSubStudio(int idx) {
    switch (idx) {
      case 0:
        return _buildKit0LiquidGlass();
      case 1:
        return _buildKit1GreenMosaic();
      case 2:
        return _buildKit2LeafBanners();
      case 3:
        return _buildKit3CyanPattern();
      case 4:
        return _buildKit4RecenterDeck();
      case 5:
        return _buildKit5WaterDrop();
      case 6:
        return _buildKit6ToneMirror(
          title: 'Red Tone Mirror Capsules (Image 7)',
          palette: kRedTonePalette,
          gradPairs: const [0xFF990000, 0xFFFF4D4D],
        );
      case 7:
        return _buildKit7ThirtyBlueShades();
      case 8:
      default:
        return _buildKit6ToneMirror(
          title: 'Blue Tone Mirror Capsules (Image 9)',
          palette: kBlueTonePalette,
          gradPairs: const [0xFF001F3F, 0xFF66CCFF],
        );
    }
  }

  /// Image 1: Liquid Glass UI Kit — 6 visual surface cards with frosted bottom
  /// strip, Blur 4/12/24/32 rail, Highlight pills (6/10/14/16/20/24), & 3 Dials.
  Widget _buildKit0LiquidGlass() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('6 Glass Surface Recipes (Tap to apply)'),
        const SizedBox(height: 5),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 6,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (_, i) {
            final r = kLiquidGlassSurfaceRecipes[i];
            return InkWell(
              key: ValueKey('ref-liquid-surface-$i'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => _applyAndRemember(
                (cur) => cur.copyWith(
                  bgColorValue: r.topColor,
                  bgGradientValue: r.bottomColor,
                  clearBgGradientMid: true,
                  borderColorValue: r.borderColor,
                  borderWidth: 1.5,
                  shadowColorValue: r.shadowColor,
                  secondaryShadowColorValue: r.shadowColor,
                  shadowBlur: 20,
                  frostBlur: r.frostBlur,
                  rTL: 20,
                  rTR: 20,
                  rBR: 20,
                  rBL: 20,
                  bgStrength: 1.0,
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(r.topColor), Color(r.bottomColor)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.65),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(r.shadowColor),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.62),
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(11),
                        ),
                      ),
                      child: Text(
                        r.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF0F131A),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        _sectionTitle('Blur Scale & Edge Radius Controls'),
        const SizedBox(height: 4),
        Wrap(
          spacing: 5,
          runSpacing: 4,
          children: [
            for (final b in const [4.0, 12.0, 24.0, 32.0])
              _chipBtn(
                key: ValueKey('ref-liquid-blur-${b.round()}'),
                label: 'Blur ${b.round()}',
                onTap: () => _applyAndRemember(
                  (cur) => cur.copyWith(frostBlur: b, glassOpacity: 0.22),
                ),
              ),
            for (final r in const [6.0, 10.0, 14.0, 16.0, 20.0, 24.0])
              _chipBtn(
                label: 'R ${r.round()}',
                onTap: () => _applyAndRemember(
                  (cur) => cur.copyWith(
                    clearCornerRadii: true,
                    borderRadius: r,
                    shadowBlur: 18,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        _sectionTitle('Crystal Rotary Dials (Tap to apply or +Add)'),
        const SizedBox(height: 4),
        Row(
          children: [
            for (final d in const [
              ('16', 0xFF040F25, 0xFF2D425D, 0xFF38BDF8),
              ('12', 0xFF1754B1, 0xFF43A4E9, 0xFF7DD3FC),
              ('•', 0xFF993D0E, 0xFFECB678, 0xFFFFB284),
            ])
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: InkWell(
                  onTap: () => _applyAndRemember(
                    (cur) => cur.copyWith(
                      bgColorValue: d.$2,
                      bgGradientValue: d.$3,
                      borderColorValue: d.$4,
                      borderWidth: 2.2,
                      borderRadius: 99,
                      clearCornerRadii: true,
                      clearBgGradientMid: true,
                      shadowColorValue: d.$4,
                      shadowBlur: 18,
                      bgStrength: 1.0,
                      textColorValue: 0xFFFFFFFF,
                      clearTextGradient: true,
                    ),
                  ),
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [Color(d.$3), Color(d.$2)],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.72),
                        width: 2.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(d.$4).withValues(alpha: 0.55),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      d.$1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// Image 2: Interactive 5x5 Green Frosted Mosaic w/ W×H, Gap, Glow, Palette & Remove.
  Widget _buildKit1GreenMosaic() {
    final targetOv = widget.ctrl.overrideFor(
      widget.ctrl.selectedId ?? 'Attend',
    );
    final gapVal = targetOv.mosaicGap;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            _kitBtn(
              key: const ValueKey('mosaic-mode-toggle'),
              label: _mosaicAttached
                  ? 'Mode: Attached Square Grid'
                  : 'Mode: Individual Tile',
              color: const Color(0xFF16A34A),
              onTap: () => setState(() => _mosaicAttached = !_mosaicAttached),
            ),
            _chipBtn(
              key: const ValueKey('mosaic-toggle-overlay-btn'),
              label: targetOv.mosaicTiles ? '✓ Pattern ON' : 'Pattern OFF',
              onTap: () => _applyAndRemember(
                (cur) => cur.copyWith(
                  mosaicTiles: !cur.mosaicTiles,
                  mosaicPaletteIndex: cur.mosaicPaletteIndex == 0
                      ? 1
                      : cur.mosaicPaletteIndex,
                  frostBlur: cur.frostBlur > 0 ? cur.frostBlur : 14.0,
                ),
              ),
            ),
            _kitBtn(
              key: const ValueKey('ref-kit-remove-pattern-btn'),
              label: '✕ Remove Pattern',
              color: const Color(0xFFEF4444),
              onTap: () => _applyAndRemember(
                (cur) => cur.copyWith(
                  mosaicTiles: false,
                  clearMosaicTileW: true,
                  clearMosaicTileH: true,
                  mosaicPaletteIndex: 0,
                  frostBlur: 0.0,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _sectionTitle(
          '5x5 Frosted Matrix — ${_mosaicAttached ? "Square frosted bevels + glow" : "Single tile bevel"}',
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFFECFCE9),
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Color(0x333ED416),
                blurRadius: 16,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: kGreenMosaicTiles25.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              mainAxisSpacing: _mosaicAttached ? math.max(3.0, gapVal) : 5,
              crossAxisSpacing: _mosaicAttached ? math.max(3.0, gapVal) : 5,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (_, i) {
              final t = kGreenMosaicTiles25[i];
              return InkWell(
                key: ValueKey('mosaic-tile-$i'),
                onTap: () => _applyAndRemember(
                  (cur) => cur.copyWith(
                    bgColorValue: t.tlHex,
                    bgGradientMidValue: t.centerHex,
                    bgGradientValue: t.brHex,
                    borderColorValue: 0xCCFFFFFF,
                    borderWidth: 1.1,
                    frostBlur: 14,
                    glassOpacity: 0.14,
                    mosaicTiles: _mosaicAttached,
                    mosaicPaletteIndex: 1,
                    shadowColorValue: 0x663ED416,
                    shadowBlur: 16,
                    clearCornerRadii: true,
                    borderRadius: 16,
                    bgStrength: 0.92,
                    bgWash: false,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(t.tlHex),
                        Color(t.centerHex),
                        Color(t.brHex),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.52),
                      width: 0.8,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        _buildMosaicDimensionControls(defaultPaletteIndex: 1),
      ],
    );
  }

  /// Image 3: All 6 Leaf Vector Banners (Sky Blue .. Crimson Rose) with 26/2 asym
  /// outer glass sleeve, curved internal S-wave sheen & soft corner glints.
  Widget _buildKit2LeafBanners() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          '6 Vector Leaf Banners (Tap to apply outer glass + wave)',
        ),
        const SizedBox(height: 5),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: kLeafBannerVariants6.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 0.85,
          ),
          itemBuilder: (_, i) {
            final v = kLeafBannerVariants6[i];
            final isSel = _selectedLeafIdx == i;
            const leafRad = BorderRadius.only(
              topLeft: Radius.circular(22),
              topRight: Radius.circular(2),
              bottomRight: Radius.circular(22),
              bottomLeft: Radius.circular(2),
            );
            return InkWell(
              key: ValueKey('leaf-variant-$i'),
              borderRadius: leafRad,
              onTap: () {
                setState(() => _selectedLeafIdx = i);
                _applyAndRemember(
                  (cur) => cur.copyWith(
                    bgColorValue: v.topHex,
                    bgGradientMidValue: v.midHex,
                    bgGradientValue: v.botHex,
                    borderColorValue: 0xCCFFFFFF,
                    borderWidth: 1.2,
                    shadowColorValue: v.shadowHex,
                    secondaryShadowColorValue: v.shadowHex,
                    shadowBlur: 16,
                    frostBlur: 12,
                    glassOpacity: 0.14,
                    leafGlassFrame: true,
                    cornerFlares: true,
                    rTL: 26,
                    rTR: 2,
                    rBR: 26,
                    rBL: 2,
                    bgStrength: 0.94,
                    bgWash: false,
                    textColorValue: 0xFFFFFFFF,
                    clearTextGradient: true,
                  ),
                  syncChildText: true,
                );
              },
              child: Container(
                padding: const EdgeInsets.all(4.5),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.36),
                      Colors.white.withValues(alpha: 0.12),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: leafRad,
                  border: Border.all(
                    color: isSel
                        ? const Color(0xFF38BDF8)
                        : Colors.white.withValues(alpha: 0.78),
                    width: isSel ? 1.8 : 1.1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(18),
                    topRight: Radius.circular(2),
                    bottomRight: Radius.circular(18),
                    bottomLeft: Radius.circular(2),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(v.topHex),
                          Color(v.midHex),
                          Color(v.botHex),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: const _RefLeafCardGlossPainter(),
                          ),
                        ),
                        Positioned(
                          right: 6,
                          bottom: 6,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                v.name.split(' ').first.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  shadows: [
                                    Shadow(
                                      color: Color(0x88000000),
                                      blurRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                              const Text(
                                'banner',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w600,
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
            );
          },
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 5,
          runSpacing: 4,
          children: [
            _chipBtn(
              label: 'Toggle Outer Glass Sleeve',
              onTap: () => _applyAndRemember(
                (cur) => cur.copyWith(leafGlassFrame: !cur.leafGlassFrame),
              ),
            ),
            _chipBtn(
              label: 'Toggle Corner Flares ✨',
              onTap: () => _applyAndRemember(
                (cur) => cur.copyWith(cornerFlares: !cur.cornerFlares),
              ),
            ),
            _chipBtn(
              key: const ValueKey('ref-leaf-add-selected-btn'),
              label: '+ Add Leaf Card (Selected)',
              onTap: () => widget.ctrl.addRefKitStyledCard(
                2,
                variantIndex: _selectedLeafIdx,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Image 4: Frosted Glass Pattern (Cyan-Emerald Matrix + Tile W×H + Colors + Remove).
  Widget _buildKit3CyanPattern() {
    const cyanTiles = <(String, int, int, int)>[
      ('Sky Light', 0xFFE8FAFE, 0xFFB8E9FC, 0xFF8ECBF7),
      ('Cyan Glow', 0xFF8CEFF8, 0xFF74E9F3, 0xFF38D4EC),
      ('Aqua Teal', 0xFF60E6D8, 0xFF42D6B8, 0xFF22B89A),
      ('Emerald Core', 0xFF56DC94, 0xFF34C47C, 0xFF159A6E),
      ('Ghost Glass', 0xFFF4FAFD, 0xFFE0F2FE, 0xFFC7E9F7),
      ('Figma Pill', 0xFFF4F6F9, 0xFFE8EEF5, 0xFFD9E3EE),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(
          'Frosted Cyan Pattern Varieties (Tap to apply 5×5 + Glow)',
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final c in cyanTiles)
              InkWell(
                key: ValueKey('cyan-pattern-${c.$1}'),
                onTap: () => _applyAndRemember(
                  (cur) => cur.copyWith(
                    bgColorValue: c.$2,
                    bgGradientMidValue: c.$3,
                    bgGradientValue: c.$4,
                    borderColorValue: 0xCCFFFFFF,
                    borderWidth: 1.2,
                    frostBlur: 16,
                    glassOpacity: 0.14,
                    mosaicTiles: c.$1 != 'Figma Pill',
                    mosaicPaletteIndex: 2,
                    shadowColorValue: 0x552DD99A,
                    shadowBlur: 16,
                    borderRadius: c.$1 == 'Figma Pill' ? 99 : 14,
                    clearCornerRadii: true,
                    bgStrength: 0.92,
                    bgWash: false,
                    textColorValue: 0xFF0F172A,
                    clearTextGradient: true,
                  ),
                  syncChildText: true,
                ),
                child: Container(
                  width: 96,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(c.$2), Color(c.$3), Color(c.$4)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.1),
                  ),
                  child: Text(
                    c.$1,
                    style: const TextStyle(
                      color: Color(0xFF0F172A),
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        _buildMosaicDimensionControls(defaultPaletteIndex: 2),
        const SizedBox(height: 6),
        Wrap(
          spacing: 5,
          runSpacing: 4,
          children: [
            _chipBtn(
              label: 'Toggle Board Light Grid',
              onTap: () {
                final curGrid = widget.ctrl.effectiveDesignTheme.gridOpacity;
                widget.ctrl.editActiveTheme(
                  (th) => th.copyWith(gridOpacity: curGrid > 0.05 ? 0.0 : 0.24),
                );
              },
            ),
            _kitBtn(
              key: const ValueKey('cyan-add-card-btn'),
              label: '+ Add Cyan Mosaic Card',
              color: const Color(0xFF06B6D4),
              onTap: () => widget.ctrl.addRefKitStyledCard(3),
            ),
          ],
        ),
      ],
    );
  }

  /// Image 5: Recenter Soft Deck — 3 Stack Cards + Floating Tags + Deep Pine CTA.
  Widget _buildKit4RecenterDeck() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Recenter Stack Cards & Controls'),
        const SizedBox(height: 5),
        Row(
          children: [
            for (var i = 0; i < kRecenterDeckCards.length; i++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < 2 ? 6 : 0),
                  child: InkWell(
                    onTap: () {
                      final card = kRecenterDeckCards[i];
                      _applyAndRemember(
                        (cur) => cur.copyWith(
                          bgColorValue: card.stageTopHex,
                          bgGradientValue: card.stageBotHex,
                          clearBgGradientMid: true,
                          borderColorValue: card.frameHex,
                          borderWidth: 3.0,
                          borderRadius: 24,
                          clearCornerRadii: true,
                          shadowColorValue: 0x44153820,
                          shadowBlur: 20,
                          bgStrength: 1.0,
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Color(kRecenterDeckCards[i].frameHex),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          Container(
                            height: 44,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(kRecenterDeckCards[i].stageTopHex),
                                  Color(kRecenterDeckCards[i].stageBotHex),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: CircleAvatar(
                              radius: 10,
                              backgroundColor: Color(
                                kRecenterDeckCards[i].accentHex,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            kRecenterDeckCards[i].title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Color(kRecenterDeckCards[i].ctaBgHex),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Get started',
                                style: TextStyle(
                                  color: Color(0xFFEFFFF4),
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 5,
          runSpacing: 4,
          children: [
            _chipBtn(
              label: 'Apply #153820 Capsule CTA',
              onTap: () => _applyAndRemember(
                (cur) => cur.copyWith(
                  bgColorValue: 0xFF153820,
                  bgGradientValue: 0xFF102D1B,
                  clearBgGradientMid: true,
                  textColorValue: 0xFFEFFFF4,
                  clearTextGradient: true,
                  borderRadius: 99,
                  clearCornerRadii: true,
                  bgStrength: 1.0,
                ),
                syncChildText: true,
              ),
            ),
            _chipBtn(
              label: 'Active Now / Tag Pill',
              onTap: () => _applyAndRemember(
                (cur) => cur.copyWith(
                  bgColorValue: 0xFFEEFCED,
                  borderColorValue: 0xEEFFFFFF,
                  borderWidth: 1.2,
                  clearBgGradient: true,
                  clearBgGradientMid: true,
                  textColorValue: 0xFF233826,
                  clearTextGradient: true,
                  borderRadius: 99,
                  frostBlur: 12,
                  bgStrength: 1.0,
                ),
                syncChildText: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Image 6: Water-Drop Crystal Login — Acrylic Double-Rim Card, Avatar Bubble,
  /// Liquid-Gel Azure CTA Pill, & Organic Splashes/Dewdrops.
  Widget _buildKit5WaterDrop() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Water-Drop Crystal Primitives & Gel Controls'),
        const SizedBox(height: 5),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _chipBtn(
              label: 'Crystal Double-Rim Card',
              onTap: () => _applyAndRemember(
                (cur) => cur.copyWith(
                  bgColorValue: 0xD2EDF8FE,
                  bgGradientValue: 0xB8E9F4F8,
                  clearBgGradientMid: true,
                  borderColorValue: 0xFFFDFEFF,
                  borderWidth: 2.0,
                  frostBlur: 22,
                  borderRadius: 28,
                  clearCornerRadii: true,
                  shadowColorValue: 0x44649BCD,
                  shadowBlur: 24,
                  bgStrength: 1.0,
                  textColorValue: 0xFF0F172A,
                  clearTextGradient: true,
                ),
                syncChildText: true,
              ),
            ),
            _chipBtn(
              label: '3D Gel Login CTA Pill',
              onTap: () => _applyAndRemember(
                (cur) => cur.copyWith(
                  bgColorValue: 0xFF40B0FC,
                  bgGradientMidValue: 0xFF067EF6,
                  bgGradientValue: 0xFF003B80,
                  borderColorValue: 0xFFBADFF9,
                  borderWidth: 1.4,
                  textColorValue: 0xFFFFFFFF,
                  clearTextGradient: true,
                  borderRadius: 99,
                  clearCornerRadii: true,
                  shadowColorValue: 0x66067EF6,
                  shadowBlur: 18,
                  bgStrength: 1.0,
                ),
                syncChildText: true,
              ),
            ),
            _chipBtn(
              label: 'Protruding Avatar Orb',
              onTap: () => _applyAndRemember(
                (cur) => cur.copyWith(
                  bgColorValue: 0xFF7CBEEE,
                  bgGradientValue: 0xFF0362B6,
                  clearBgGradientMid: true,
                  borderColorValue: 0xCCFDFEFF,
                  borderWidth: 1.6,
                  borderRadius: 99,
                  clearCornerRadii: true,
                  shadowColorValue: 0x550362B6,
                  shadowBlur: 16,
                  bgStrength: 1.0,
                ),
              ),
            ),
            _chipBtn(
              label: 'Recessed Glass Input',
              onTap: () => _applyAndRemember(
                (cur) => cur.copyWith(
                  bgColorValue: 0xD9EBF5FE,
                  clearBgGradient: true,
                  clearBgGradientMid: true,
                  borderColorValue: 0xFFC6EBFD,
                  borderWidth: 1.2,
                  textColorValue: 0xFF1E3851,
                  clearTextGradient: true,
                  borderRadius: 12,
                  clearCornerRadii: true,
                  bgStrength: 1.0,
                ),
                syncChildText: true,
              ),
            ),
            _chipBtn(
              label: '+ Add Water Splash',
              onTap: () => widget.ctrl.addRefKitStyledCard(5),
            ),
          ],
        ),
      ],
    );
  }

  /// Images 7 & 9: Mirror-Reflected Vertical Capsule Decks (Red / Blue Tones).
  Widget _buildKit6ToneMirror({
    required String title,
    required List<PaletteToneSwatch> palette,
    required List<int> gradPairs,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildToneTargetSelector(showGradPair: true),
        const SizedBox(height: 6),
        _sectionTitle(title),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF6F7F9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 0; i < palette.length; i++)
                      Padding(
                        padding: EdgeInsets.only(
                          right: i < palette.length - 1 ? 6 : 0,
                        ),
                        child: InkWell(
                          key: ValueKey('tone-capsule-${palette[i].code}'),
                          onTap: () => _applyToneColor(
                            palette[i].hex,
                            gradPartner:
                                palette[mathMin(i + 1, palette.length - 1)].hex,
                            isDarkColor: !palette[i].darkText,
                          ),
                          child: Column(
                            children: [
                              // Tall rounded vertical capsule with 1.6dp white rim
                              Container(
                                width: 34,
                                height: 84,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Color(palette[i].hex),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.6,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(
                                        palette[i].hex,
                                      ).withValues(alpha: 0.4),
                                      blurRadius: 8,
                                      offset: const Offset(2, 4),
                                    ),
                                  ],
                                ),
                                child: RotatedBox(
                                  quarterTurns: 3,
                                  child: Text(
                                    '#${(palette[i].hex & 0xFFFFFF).toRadixString(16).toUpperCase().padLeft(6, '0')}',
                                    style: TextStyle(
                                      color: palette[i].darkText
                                          ? const Color(0xFF111111)
                                          : Colors.white,
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              // Matching circle swatch + soft mirror glow below
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: Color(palette[i].hex),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Color(
                                        palette[i].hex,
                                      ).withValues(alpha: 0.5),
                                      blurRadius: 8,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                width: 22,
                                height: 8,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(99),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(
                                        palette[i].hex,
                                      ).withValues(alpha: 0.38),
                                      Color(
                                        palette[i].hex,
                                      ).withValues(alpha: 0.0),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        _chipBtn(
          label: 'Apply Full Gradient Pair',
          onTap: () => _applyAndRemember(
            (cur) => cur.copyWith(
              bgColorValue: gradPairs[0],
              bgGradientValue: gradPairs[1],
              borderColorValue: 0xEEFFFFFF,
              borderWidth: 1.6,
              shadowColorValue: (gradPairs[1] & 0x00FFFFFF) | 0x77000000,
              secondaryShadowColorValue:
                  (gradPairs[1] & 0x00FFFFFF) | 0x77000000,
              shadowBlur: 18,
              bgStrength: 1.0,
            ),
          ),
        ),
      ],
    );
  }

  /// Image 8: ALL 30 Named Luxury Shades of Blue (`01 NAVY BLUE` .. `30 SLATE BLUE`).
  Widget _buildKit7ThirtyBlueShades() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildToneTargetSelector(showGradPair: false),
        const SizedBox(height: 6),
        _sectionTitle('30 Shades of Blue Luxury (01–30, Tap any)'),
        const SizedBox(height: 5),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: kThirtyShadesOfBlue.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 5,
            crossAxisSpacing: 5,
            childAspectRatio: 3.5,
          ),
          itemBuilder: (_, i) {
            final sw = kThirtyShadesOfBlue[i];
            final fg = sw.darkText ? const Color(0xFF0F172A) : Colors.white;
            return InkWell(
              key: ValueKey('blue-30-${sw.code}'),
              borderRadius: BorderRadius.circular(10),
              onTap: () => _applyToneColor(sw.hex, isDarkColor: !sw.darkText),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: Color(sw.hex),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.45),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        sw.code,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        sw.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: fg,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildToneTargetSelector({required bool showGradPair}) {
    final opts = <(int, String)>[
      (0, 'Apply: BG'),
      (1, 'Text'),
      (2, 'Border'),
      (3, 'MirrorGlow'),
      if (showGradPair) (4, 'Grad+Rim'),
    ];
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final o in opts)
          InkWell(
            onTap: () => setState(() => _toneTarget = o.$1),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
              decoration: BoxDecoration(
                color: _toneTarget == o.$1
                    ? const Color(0xFF38BDF8).withValues(alpha: 0.30)
                    : Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _toneTarget == o.$1
                      ? const Color(0xFF38BDF8)
                      : Colors.white24,
                ),
              ),
              child: Text(
                o.$2,
                style: TextStyle(
                  color: _toneTarget == o.$1 ? Colors.white : Colors.white70,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMosaicDimensionControls({required int defaultPaletteIndex}) {
    final targetId = widget.ctrl.selectedId ?? 'Attend';
    final ov = widget.ctrl.overrideFor(targetId);
    final tileW = (ov.mosaicTileW ?? 34.0).clamp(14.0, 84.0);
    final tileH = (ov.mosaicTileH ?? tileW).clamp(14.0, 84.0);
    final palettes = <(int, String, Color)>[
      (1, 'Lime 5x5', const Color(0xFF3ED416)),
      (2, 'Cyan Frost', const Color(0xFF2DD99A)),
      (3, '30 Blue', const Color(0xFF0F52BA)),
      (4, 'Red Mirror', const Color(0xFFFF0000)),
      (5, 'Aurora', const Color(0xFF7F5AF0)),
      (0, 'Mono Glass', const Color(0xFFE2E8F0)),
    ];
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xD40F172A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Square Mosaic Size, Gap, Color & Clear',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _chipBtn(
                key: const ValueKey('mosaic-lock-square-toggle'),
                label: _lockMosaicSquare ? '1:1 Square ✓' : 'Free W×H',
                onTap: () {
                  setState(() => _lockMosaicSquare = !_lockMosaicSquare);
                  if (_lockMosaicSquare) {
                    _applyAndRemember(
                      (cur) => cur.copyWith(
                        mosaicTiles: true,
                        mosaicTileW: tileW,
                        mosaicTileH: tileW,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final p in palettes)
                InkWell(
                  key: ValueKey('mosaic-palette-${p.$1}'),
                  borderRadius: BorderRadius.circular(7),
                  onTap: () => _applyAndRemember(
                    (cur) => cur.copyWith(
                      mosaicTiles: true,
                      mosaicPaletteIndex: p.$1,
                      frostBlur: cur.frostBlur > 0 ? cur.frostBlur : 14.0,
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (ov.mosaicTiles &&
                              (ov.mosaicPaletteIndex == p.$1 ||
                                  (ov.mosaicPaletteIndex == 0 &&
                                      p.$1 == defaultPaletteIndex)))
                          ? p.$3.withValues(alpha: 0.35)
                          : Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(
                        color: p.$3.withValues(alpha: 0.85),
                        width: 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: p.$3,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          p.$2,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          _miniSliderRow(
            label: _lockMosaicSquare ? 'Square' : 'Tile W',
            value: tileW,
            min: 14,
            max: 84,
            unit: 'dp',
            onChanged: (v) => _applyAndRemember(
              (cur) => cur.copyWith(
                mosaicTiles: true,
                mosaicPaletteIndex: cur.mosaicPaletteIndex == 0
                    ? defaultPaletteIndex
                    : cur.mosaicPaletteIndex,
                mosaicTileW: v,
                mosaicTileH: _lockMosaicSquare ? v : (cur.mosaicTileH ?? tileH),
              ),
            ),
          ),
          if (!_lockMosaicSquare)
            _miniSliderRow(
              label: 'Tile H',
              value: tileH,
              min: 14,
              max: 84,
              unit: 'dp',
              onChanged: (v) => _applyAndRemember(
                (cur) => cur.copyWith(
                  mosaicTiles: true,
                  mosaicTileW: cur.mosaicTileW ?? tileW,
                  mosaicTileH: v,
                ),
              ),
            ),
          _miniSliderRow(
            label: 'Gap',
            value: ov.mosaicGap.clamp(0, 16),
            min: 0,
            max: 16,
            unit: 'dp',
            onChanged: (v) => _applyAndRemember(
              (cur) => cur.copyWith(mosaicTiles: true, mosaicGap: v),
            ),
          ),
          _miniSliderRow(
            label: 'Radius',
            value: ov.mosaicCornerRadius.clamp(0, 24),
            min: 0,
            max: 24,
            unit: 'dp',
            onChanged: (v) => _applyAndRemember(
              (cur) => cur.copyWith(mosaicTiles: true, mosaicCornerRadius: v),
            ),
          ),
          _miniSliderRow(
            label: 'Glow',
            value: ov.mosaicGlow.clamp(0, 1.0),
            min: 0,
            max: 1.0,
            isPct: true,
            onChanged: (v) => _applyAndRemember(
              (cur) => cur.copyWith(mosaicTiles: true, mosaicGlow: v),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection1Boards51(
    LayoutDebugController ctrl,
    String targetLabel,
  ) {
    final boards = _board51Category == 'All (51)'
        ? kOwner51VisualBoards
        : kOwner51VisualBoards
              .where((b) => b.category == _board51Category)
              .toList();
    final activeIdx = ctrl.selectedBoard51Index.clamp(
      0,
      kOwner51VisualBoards.length - 1,
    );
    final activeBoard = kOwner51VisualBoards[activeIdx];
    final targets = _activeTargets;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final cat in _board51Categories)
              InkWell(
                key: ValueKey('ref-51-cat-$cat'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _board51Category = cat),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: _board51Category == cat
                        ? const Color(0xFF10B981).withValues(alpha: 0.34)
                        : const Color(0xC81E293B),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _board51Category == cat
                          ? const Color(0xFF34D399)
                          : Colors.white24,
                    ),
                  ),
                  child: Text(
                    cat,
                    style: TextStyle(
                      color: _board51Category == cat
                          ? Colors.white
                          : const Color(0xFFCBD5E1),
                      fontSize: 8.8,
                      fontWeight: _board51Category == cat
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 7),
        SizedBox(
          height: 94,
          child: ListView.separated(
            key: const ValueKey('ref-51-boards-list'),
            scrollDirection: Axis.horizontal,
            itemCount: boards.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final b = boards[i];
              final isSel = activeBoard.index == b.index;
              final badge = '#${b.index.toString().padLeft(2, '0')}';
              return InkWell(
                key: ValueKey('ref-51-board-${b.index}'),
                borderRadius: BorderRadius.circular(11),
                onTap: () => ctrl.selectBoard51(b.index - 1),
                child: Container(
                  width: 82,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(11),
                    color: Color(b.bgHex),
                    border: Border.all(
                      color: isSel
                          ? const Color(0xFF38BDF8)
                          : Colors.white.withValues(alpha: 0.42),
                      width: isSel ? 2.0 : 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(
                          b.accentHex,
                        ).withValues(alpha: isSel ? 0.50 : 0.20),
                        blurRadius: isSel ? 9 : 4,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9.5),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          b.assetPath,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(b.bgHex), Color(b.accentHex)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4.5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isSel
                                    ? const Color(0xFF38BDF8)
                                    : Colors.white30,
                                width: 0.6,
                              ),
                            ),
                            child: Text(
                              badge,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 7.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 4,
                            ),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x00000000), Color(0xE0090D16)],
                              ),
                            ),
                            child: Text(
                              b.shortTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xD80F172A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: Color(activeBoard.accentHex).withValues(alpha: 0.8),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Image.asset(
                        activeBoard.assetPath,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(activeBoard.bgHex),
                                Color(activeBoard.accentHex),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activeBoard.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${activeBoard.category} · ${activeBoard.subtitle} · Target: $targetLabel',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 8.8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (activeBoard.visualStory.trim().isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(
                  activeBoard.visualStory.trim(),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFE2E8F0),
                    fontSize: 9.0,
                    height: 1.25,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Wrap(
                spacing: 5,
                runSpacing: 4,
                children: [
                  _kitBtn(
                    key: const ValueKey('ref-51-apply-theme-btn'),
                    label: 'Apply Theme',
                    color: Color(activeBoard.accentHex),
                    onTap: () => ctrl.applyBoard51Action(
                      activeBoard,
                      scope: 'wholeApp',
                      targets: targets,
                    ),
                  ),
                  _kitBtn(
                    key: const ValueKey('ref-51-apply-menu-btn'),
                    label: 'Menu Style (${activeBoard.menuStyle})',
                    color: const Color(0xFFA855F7),
                    onTap: () => ctrl.applyMenuPresetStyleForBoard(activeBoard),
                  ),
                  _kitBtn(
                    key: const ValueKey('ref-51-apply-all-fx-btn'),
                    label: 'Apply All FX',
                    color: const Color(0xFF10B981),
                    onTap: () => ctrl.applyBoard51Action(
                      activeBoard,
                      scope: 'allFxCards',
                      targets: targets,
                    ),
                  ),
                  _kitBtn(
                    key: const ValueKey('ref-51-apply-sel-btn'),
                    label: 'Apply Sel',
                    color: const Color(0xFF0EA5E9),
                    onTap: () => ctrl.applyBoard51Action(
                      activeBoard,
                      scope: 'selected',
                      targets: targets,
                    ),
                  ),
                  _kitBtn(
                    key: const ValueKey('ref-51-apply-bg-btn'),
                    label: 'Canvas BG',
                    color: const Color(0xFF8B5CF6),
                    onTap: () => ctrl.applyBoard51Action(
                      activeBoard,
                      scope: 'canvasBg',
                      targets: targets,
                    ),
                  ),
                  _kitBtn(
                    key: const ValueKey('ref-51-apply-hover-btn'),
                    label: 'Hover FX',
                    color: const Color(0xFFF59E0B),
                    onTap: () => ctrl.applyBoard51Action(
                      activeBoard,
                      scope: 'hoverFx',
                      targets: targets,
                    ),
                  ),
                  _kitBtn(
                    key: const ValueKey('ref-51-delete-fx-btn'),
                    label: '✕ Delete FX',
                    color: const Color(0xFFEF4444),
                    onTap: () => ctrl.clearSpecificEffect(targets, 'allFx'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _sectionTitle(
                'Floating Shapes (${activeBoard.floatingShapes.length})',
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  _kitBtn(
                    key: const ValueKey('ref-51-spawn-all-btn'),
                    label: '+ Spawn All',
                    color: const Color(0xFF10B981),
                    onTap: () => ctrl.spawnAllBoardFloatingShapes(activeBoard),
                  ),
                  _kitBtn(
                    key: const ValueKey('ref-51-clear-shapes-btn'),
                    label: '✕ Clear Shapes',
                    color: const Color(0xFFEF4444),
                    onTap: ctrl.clearBoardFloatingShapes,
                  ),
                  for (var i = 0; i < activeBoard.floatingShapes.length; i++)
                    InkWell(
                      key: ValueKey('ref-51-shape-$i'),
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => ctrl.spawnBoardFloatingShape(
                        activeBoard,
                        activeBoard.floatingShapes[i],
                        index: i,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xD21E293B),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Color(
                              activeBoard.floatingShapes[i].fillHex,
                            ).withValues(alpha: 0.78),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: Color(
                                  activeBoard.floatingShapes[i].fillHex,
                                ),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                '${activeBoard.floatingShapes[i].label} '
                                '${activeBoard.floatingShapes[i].width.round()}×'
                                '${activeBoard.floatingShapes[i].height.round()}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8.8,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              _sectionTitle('Live Recolor'),
              const SizedBox(height: 4),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: _kitBtn(
                        key: const ValueKey('ref-51-recolor-original'),
                        label: 'Original',
                        color: const Color(0xFF64748B),
                        onTap: () => ctrl.recolorWithPreset(
                          targets,
                          BoardRecolorPreset.original,
                        ),
                      ),
                    ),
                    for (var i = 0; i < kBoardRecolorPresets10.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: InkWell(
                          key: ValueKey('ref-51-recolor-$i'),
                          borderRadius: BorderRadius.circular(999),
                          onTap: () => ctrl.recolorWithPreset(
                            targets,
                            kBoardRecolorPresets10[i],
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xD21E293B),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: kBoardRecolorPresets10[i].primaryColor
                                    .withValues(alpha: 0.72),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [
                                        kBoardRecolorPresets10[i].primaryColor,
                                        kBoardRecolorPresets10[i]
                                            .secondaryColor,
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  kBoardRecolorPresets10[i].label,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 8.8,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final act in const <(String, String, String)>[
                    ('✕ Pattern', 'pattern', 'ref-51-clear-pattern-btn'),
                    ('✕ Glass', 'glass', 'ref-51-clear-glass-btn'),
                    (
                      '✕ InnerShdw',
                      'innerShadow',
                      'ref-51-clear-inner-shadow-btn',
                    ),
                    ('✕ Glow', 'glow', 'ref-51-clear-glow-btn'),
                    ('✕ Bevel', 'bevel', 'ref-51-clear-bevel-btn'),
                    ('✕ Divider', 'divider', 'ref-51-clear-divider-btn'),
                    ('✕ Hover', 'hover', 'ref-51-clear-hover-btn'),
                  ])
                    _kitBtn(
                      key: ValueKey(act.$3),
                      label: act.$1,
                      color: const Color(0xFFF97316),
                      onTap: () => ctrl.clearSpecificEffect(targets, act.$2),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _sectionTitle(
          'Board #${activeBoard.index.toString().padLeft(2, '0')} Sub-Effects (${activeBoard.subEffects.length}) — Tap to apply',
        ),
        const SizedBox(height: 5),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemW = ((constraints.maxWidth - 6) / 2).clamp(100.0, 260.0);
            return Wrap(
              spacing: 6,
              runSpacing: 5,
              children: [
                for (var i = 0; i < activeBoard.subEffects.length; i++)
                  InkWell(
                    key: ValueKey('ref-51-subfx-${activeBoard.index}-$i'),
                    borderRadius: BorderRadius.circular(9),
                    onTap: () {
                      final se = activeBoard.subEffects[i];
                      _applyAndRemember(se.patch, syncChildText: se.syncText);
                    },
                    child: Container(
                      width: itemW,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xD21E293B),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: activeBoard.subEffects[i].swatch.withValues(
                            alpha: 0.72,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: activeBoard.subEffects[i].swatch,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white70,
                                width: 0.9,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              activeBoard.subEffects[i].label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8.8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildSection2GraphicAndFigmaFx(
    LayoutDebugController ctrl,
    String targetLabel,
  ) {
    final targets = _activeTargets;
    final curOv = ctrl.overrideFor(ctrl.selectedId ?? 'Attend');
    final clearActions = <(String, String, String)>[
      ('✕ Pattern', 'pattern', 'fx-clear-pattern-btn'),
      ('✕ Glass', 'glass', 'fx-clear-glass-btn'),
      ('✕ InnerShdw', 'innerShadow', 'fx-clear-inner-shadow-btn'),
      ('✕ Glow', 'glow', 'fx-clear-glow-btn'),
      ('✕ Bevel', 'bevel', 'fx-clear-bevel-btn'),
      ('✕ Gradient', 'gradient', 'fx-clear-gradient-btn'),
      ('✕ Divider', 'divider', 'fx-clear-divider-btn'),
      ('✕ All FX', 'allFx', 'fx-clear-all-btn'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xD80F172A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Granular Delete / Remove FX · Target: $targetLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.6,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final act in clearActions)
                    _kitBtn(
                      key: ValueKey(act.$3),
                      label: act.$1,
                      color: act.$2 == 'allFx'
                          ? const Color(0xFFEF4444)
                          : const Color(0xFFF97316),
                      onTap: () => ctrl.clearSpecificEffect(targets, act.$2),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _sectionTitle('6 Figma Effects Cheat Sheet (Board #28)'),
        const SizedBox(height: 5),
        _buildRecipeCardWrap(kFigmaEffects6Recipes, 'figma-fx-recipe'),
        const SizedBox(height: 8),
        _sectionTitle('10 Graphic Effects Recipes (Boards #30 & #32)'),
        const SizedBox(height: 5),
        _buildRecipeCardWrap(kGraphicEffects10Recipes, 'graphic-fx-recipe'),
        const SizedBox(height: 8),
        _sectionTitle('14 Surface Patterns (Tap to apply texture)'),
        const SizedBox(height: 5),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            for (var i = 0; i < kSurfacePatternAllNames.length; i++)
              InkWell(
                key: ValueKey('surface-pattern-chip-$i'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => _applyAndRemember(
                  (cur) => cur.copyWith(
                    surfacePatternType: i,
                    patternIntensity: i == 0
                        ? 0.75
                        : (cur.patternIntensity <= 0.05
                              ? 0.75
                              : cur.patternIntensity),
                    patternScale: cur.patternScale <= 0.1
                        ? 1.0
                        : cur.patternScale,
                    clearPatternAccentColor: i == 0,
                  ),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: curOv.surfacePatternType == i
                        ? const Color(0xFF0EA5E9).withValues(alpha: 0.34)
                        : const Color(0xC81E293B),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: curOv.surfacePatternType == i
                          ? const Color(0xFF38BDF8)
                          : Colors.white24,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (i > 0) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: ColoredBox(
                              color: const Color(0xFF0F172A),
                              child: CustomPaint(
                                painter: StudioPatternOverlayPainter(
                                  patternType: i,
                                  patternScale: 0.7,
                                  intensity: 0.9,
                                  accentColor: const Color(0xFF38BDF8),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        kSurfacePatternAllNames[i],
                        style: TextStyle(
                          color: curOv.surfacePatternType == i
                              ? Colors.white
                              : const Color(0xFFE2E8F0),
                          fontSize: 8.8,
                          fontWeight: curOv.surfacePatternType == i
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecipeCardWrap(
    List<EffectRecipeSpec> recipes,
    String keyPrefix,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemW = ((constraints.maxWidth - 6) / 2).clamp(100.0, 260.0);
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final r in recipes)
              InkWell(
                key: ValueKey('$keyPrefix-${r.code}'),
                borderRadius: BorderRadius.circular(10),
                onTap: () => _applyAndRemember(r.patch),
                child: Container(
                  width: itemW,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0xD80F172A),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: r.swatch.withValues(alpha: 0.72),
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              color: r.swatch,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: Colors.white70,
                                width: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              r.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9.2,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        r.specSummary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 8.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSection3Dividers18(
    LayoutDebugController ctrl,
    String targetLabel,
  ) {
    final targets = _activeTargets;
    final curOv = ctrl.overrideFor(ctrl.selectedId ?? 'Attend');
    final activeDivIdx = curOv.dividerShapeIndex > 0
        ? curOv.dividerShapeIndex
        : _selectedDividerIdx;
    final effectiveColorHex = curOv.dividerShapeIndex > 0
        ? curOv.dividerColorValue
        : _dividerColorHex;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xD80F172A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '18 Shape Dividers (Board #33) · Target: $targetLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 5,
                runSpacing: 4,
                children: [
                  _kitBtn(
                    key: const ValueKey('divider-edge-toggle-btn'),
                    label: _dividerEdge == 0 ? 'Edge: Bottom' : 'Edge: Top',
                    color: const Color(0xFF0EA5E9),
                    onTap: () {
                      final nextEdge = _dividerEdge == 0 ? 1 : 0;
                      setState(() => _dividerEdge = nextEdge);
                      if (curOv.dividerShapeIndex > 0) {
                        _applyAndRemember(
                          (cur) => cur.copyWith(dividerEdge: nextEdge),
                        );
                      }
                    },
                  ),
                  _kitBtn(
                    key: const ValueKey('divider-apply-edge-btn'),
                    label: 'Apply Edge to Card',
                    color: const Color(0xFF10B981),
                    onTap: () => _applyAndRemember(
                      (cur) => cur.copyWith(
                        dividerShapeIndex: _selectedDividerIdx,
                        dividerEdge: _dividerEdge,
                        dividerHeight: _dividerHeight,
                        dividerColorValue: _dividerColorHex,
                        clearDividerColor: _dividerColorHex == null,
                      ),
                    ),
                  ),
                  _kitBtn(
                    key: const ValueKey('divider-add-shape-btn'),
                    label: '+ Add Canvas Divider Shape',
                    color: const Color(0xFF8B5CF6),
                    onTap: () => ctrl.addDividerShape(
                      _selectedDividerIdx,
                      edge: _dividerEdge,
                      colorHex: _dividerColorHex,
                    ),
                  ),
                  _kitBtn(
                    key: const ValueKey('divider-remove-btn'),
                    label: '✕ Remove Divider',
                    color: const Color(0xFFEF4444),
                    onTap: () => ctrl.clearSpecificEffect(targets, 'divider'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Color / Carve Mode',
                style: TextStyle(
                  color: Color(0xFFCBD5E1),
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 5,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  InkWell(
                    key: const ValueKey('divider-carve-mode-btn'),
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      setState(() => _dividerColorHex = null);
                      if (curOv.dividerShapeIndex > 0) {
                        _applyAndRemember(
                          (cur) => cur.copyWith(clearDividerColor: true),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: effectiveColorHex == null
                            ? const Color(0xFF0EA5E9).withValues(alpha: 0.36)
                            : Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: effectiveColorHex == null
                              ? const Color(0xFF38BDF8)
                              : Colors.white24,
                          width: effectiveColorHex == null ? 1.3 : 0.9,
                        ),
                      ),
                      child: Text(
                        'Carve Edge (Clip)',
                        style: TextStyle(
                          color: effectiveColorHex == null
                              ? Colors.white
                              : const Color(0xFFCBD5E1),
                          fontSize: 8.6,
                          fontWeight: effectiveColorHex == null
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  for (final hex in const <int>[
                    0xFF6366F1,
                    0xFF0EA5E9,
                    0xFF10B981,
                    0xFFF43F5E,
                    0xFFF59E0B,
                    0xFFFFFFFF,
                  ])
                    InkWell(
                      key: ValueKey(
                        'divider-color-${hex.toRadixString(16).toUpperCase()}',
                      ),
                      borderRadius: BorderRadius.circular(99),
                      onTap: () {
                        setState(() => _dividerColorHex = hex);
                        if (curOv.dividerShapeIndex > 0) {
                          _applyAndRemember(
                            (cur) => cur.copyWith(dividerColorValue: hex),
                          );
                        }
                      },
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: Color(hex),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: effectiveColorHex == hex
                                ? const Color(0xFF38BDF8)
                                : Colors.white54,
                            width: effectiveColorHex == hex ? 2.2 : 1.0,
                          ),
                          boxShadow: effectiveColorHex == hex
                              ? [
                                  BoxShadow(
                                    color: Color(hex).withValues(alpha: 0.55),
                                    blurRadius: 6,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              _miniSliderRow(
                label: 'Height',
                labelWidth: 52,
                value: _dividerHeight.clamp(8.0, 56.0),
                min: 8.0,
                max: 56.0,
                unit: 'dp',
                onChanged: (v) {
                  setState(() => _dividerHeight = v);
                  if (curOv.dividerShapeIndex > 0) {
                    _applyAndRemember((cur) => cur.copyWith(dividerHeight: v));
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _sectionTitle('All 18 Shape Dividers (Tap to apply to card)'),
        const SizedBox(height: 5),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemW = ((constraints.maxWidth - 10) / 3).clamp(72.0, 160.0);
            return Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                for (var i = 0; i < kShapeDivider18Names.length; i++)
                  Builder(
                    builder: (_) {
                      final divIdx = i + 1;
                      final isSel = activeDivIdx == divIdx;
                      return InkWell(
                        key: ValueKey('divider-18-tile-$divIdx'),
                        borderRadius: BorderRadius.circular(9),
                        onTap: () {
                          setState(() => _selectedDividerIdx = divIdx);
                          _applyAndRemember(
                            (cur) => cur.copyWith(
                              dividerShapeIndex: divIdx,
                              dividerEdge: _dividerEdge,
                              dividerHeight: _dividerHeight,
                              dividerColorValue: _dividerColorHex,
                              clearDividerColor: _dividerColorHex == null,
                            ),
                          );
                        },
                        child: Container(
                          width: itemW,
                          padding: const EdgeInsets.all(4.5),
                          decoration: BoxDecoration(
                            color: const Color(0xD80F172A),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: isSel
                                  ? const Color(0xFF38BDF8)
                                  : Colors.white24,
                              width: isSel ? 1.5 : 0.9,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: SizedBox(
                                  width: double.infinity,
                                  height: 28,
                                  child: ColoredBox(
                                    color: const Color(0xFF090E1A),
                                    child: CustomPaint(
                                      painter: StudioSectionDividerPainter(
                                        dividerIndex: divIdx,
                                        edge: _dividerEdge,
                                        bandHeight: 20.0,
                                        color: isSel
                                            ? const Color(0xFF38BDF8)
                                            : const Color(0xFF818CF8),
                                        secondaryColor: isSel
                                            ? const Color(0xFF10B981)
                                            : const Color(0xFF38BDF8),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${divIdx.toString().padLeft(2, '0')} ${kShapeDivider18Names[i]}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isSel
                                      ? Colors.white
                                      : const Color(0xFFCBD5E1),
                                  fontSize: 8.0,
                                  fontWeight: isSel
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  void _applyPaletteSwatch(int hex, {int? gradEndHex}) {
    final autoTextColor = Color(hex).computeLuminance() > 0.54
        ? 0xFF0F172A
        : 0xFFFFFFFF;
    _applyAndRemember((cur) {
      switch (_paletteTargetMode) {
        case 1:
          final endHex =
              gradEndHex ??
              (Color.lerp(
                Color(hex),
                const Color(0xFF0F172A),
                0.35,
              )!.toARGB32());
          return cur.copyWith(
            bgColorValue: hex,
            bgGradientValue: endHex,
            clearBgGradientMid: true,
            bgGradientAngleDeg: 135.0,
            bgGradientType: 0,
            bgStrength: 0.94,
            bgWash: false,
            textColorValue: autoTextColor,
            clearTextGradient: true,
          );
        case 2:
          return cur.copyWith(
            borderColorValue: hex,
            borderWidth: (cur.borderWidth ?? 0) > 0.5 ? cur.borderWidth : 1.6,
          );
        case 3:
          return cur.copyWith(
            outerGlowBlur: 20.0,
            outerGlowColorValue: (hex & 0x00FFFFFF) | 0xBB000000,
            shadowBlur: 18.0,
            shadowColorValue: ((gradEndHex ?? hex) & 0x00FFFFFF) | 0x77000000,
          );
        default:
          return cur.copyWith(
            bgColorValue: hex,
            bgGradientValue: gradEndHex,
            clearBgGradient: gradEndHex == null,
            clearBgGradientMid: true,
            bgGradientAngleDeg: 135.0,
            bgGradientType: 0,
            bgStrength: 0.94,
            bgWash: false,
            textColorValue: autoTextColor,
            clearTextGradient: true,
          );
      }
    }, syncChildText: _paletteTargetMode <= 1);
  }

  Widget _buildSection4Palettes40Plus(
    LayoutDebugController ctrl,
    String targetLabel,
  ) {
    const targetModes = <(int, String, String)>[
      (0, 'Apply: BG', 'palette-target-bg'),
      (1, 'Gradient', 'palette-target-grad'),
      (2, 'Border', 'palette-target-border'),
      (3, 'Glow', 'palette-target-glow'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xD80F172A),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '40+ Luxury & Brand Palettes · Target: $targetLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (final m in targetModes)
                    InkWell(
                      key: ValueKey(m.$3),
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => _paletteTargetMode = m.$1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: _paletteTargetMode == m.$1
                              ? const Color(0xFF38BDF8).withValues(alpha: 0.34)
                              : Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: _paletteTargetMode == m.$1
                                ? const Color(0xFF38BDF8)
                                : Colors.white24,
                          ),
                        ),
                        child: Text(
                          m.$2,
                          style: TextStyle(
                            color: _paletteTargetMode == m.$1
                                ? Colors.white
                                : Colors.white70,
                            fontSize: 8.8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _sectionTitle('5 Luxury Gradient Hex Palettes (Board #27)'),
        const SizedBox(height: 5),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemW = ((constraints.maxWidth - 6) / 2).clamp(100.0, 260.0);
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < kGradientHexLuxury5.length; i++)
                  InkWell(
                    key: ValueKey('palette-lux-grad-$i'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _applyPaletteSwatch(
                      kGradientHexLuxury5[i].startHex,
                      gradEndHex: kGradientHexLuxury5[i].endHex,
                    ),
                    child: Container(
                      width: itemW,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xD80F172A),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 22,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  kGradientHexLuxury5[i].startColor,
                                  kGradientHexLuxury5[i].endColor,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Colors.white54,
                                width: 0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            kGradientHexLuxury5[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${kGradientHexLuxury5[i].startLabel} → ${kGradientHexLuxury5[i].endLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 7.8,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        _buildNamedShadeGroup(
          '10 Ice Cube Blue Shades (Board #39)',
          kIceCube10BlueShades,
          'palette-ice',
        ),
        const SizedBox(height: 8),
        _buildNamedShadeGroup(
          '10 Chrome Abstract Shades (Board #41)',
          kChrome10AbstractShades,
          'palette-chrome',
        ),
        const SizedBox(height: 8),
        _buildNamedShadeGroup(
          '10 Futuristic Blue Shades (Board #42)',
          kFuturisticBlue10Shades,
          'palette-future',
        ),
        const SizedBox(height: 8),
        for (var bIdx = 0; bIdx < kOrganicBrandPalettes.length; bIdx++) ...[
          _buildNamedShadeGroup(
            '${kOrganicBrandPalettes[bIdx].brand} · ${kOrganicBrandPalettes[bIdx].subtitle}',
            kOrganicBrandPalettes[bIdx].swatches,
            'palette-organic-$bIdx',
          ),
          if (bIdx < kOrganicBrandPalettes.length - 1)
            const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildNamedShadeGroup(
    String title,
    List<NamedHexShade> shades,
    String keyPrefix,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(title),
        const SizedBox(height: 5),
        LayoutBuilder(
          builder: (context, constraints) {
            final itemW = ((constraints.maxWidth - 6) / 2).clamp(100.0, 260.0);
            return Wrap(
              spacing: 6,
              runSpacing: 5,
              children: [
                for (final s in shades)
                  InkWell(
                    key: ValueKey('$keyPrefix-${s.index}'),
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => _applyPaletteSwatch(s.hexValue),
                    child: Container(
                      width: itemW,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xD80F172A),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: s.color.withValues(alpha: 0.72),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: s.color,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: Colors.white70,
                                width: 0.9,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 8.6,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  s.hexCode,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF94A3B8),
                                    fontSize: 7.6,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildLiveFxTuner() {
    final ctrl = widget.ctrl;
    final targetId = ctrl.selectedId ?? 'Attend';
    final ov = ctrl.overrideFor(targetId);
    final effectiveRadius = (ov.borderRadius ?? ov.rTL ?? 16.0).clamp(
      0.0,
      48.0,
    );
    return Container(
      key: const ValueKey('live-fx-tuner-card'),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xD80F172A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Live FX Tuner · $targetId',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _kitBtn(
                key: const ValueKey('live-fx-tuner-clear-btn'),
                label: '✕ Reset FX',
                color: const Color(0xFFEF4444),
                onTap: () => ctrl.clearSpecificEffect(_activeTargets, 'allFx'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _miniSliderRow(
            label: 'Intensity',
            labelWidth: 62,
            value: ov.patternIntensity.clamp(0.0, 1.0),
            min: 0.0,
            max: 1.0,
            isPct: true,
            onChanged: (v) =>
                _applyAndRemember((cur) => cur.copyWith(patternIntensity: v)),
          ),
          _miniSliderRow(
            label: 'Pattern W×H',
            labelWidth: 62,
            value: ov.patternScale.clamp(0.4, 2.5),
            min: 0.4,
            max: 2.5,
            formatValue: (v) => '${v.toStringAsFixed(1)}×',
            onChanged: (v) =>
                _applyAndRemember((cur) => cur.copyWith(patternScale: v)),
          ),
          _miniSliderRow(
            label: 'Glass Frost',
            labelWidth: 62,
            value: ov.frostBlur.clamp(0.0, 32.0),
            min: 0.0,
            max: 32.0,
            unit: 'dp',
            onChanged: (v) => _applyAndRemember(
              (cur) => cur.copyWith(
                frostBlur: v,
                glassOpacity: v > 0.5 ? cur.glassOpacity : 0.14,
              ),
            ),
          ),
          _miniSliderRow(
            label: 'Glass Sheen',
            labelWidth: 62,
            value: ov.glassDiagonalSheen.clamp(0.0, 1.0),
            min: 0.0,
            max: 1.0,
            isPct: true,
            onChanged: (v) =>
                _applyAndRemember((cur) => cur.copyWith(glassDiagonalSheen: v)),
          ),
          _miniSliderRow(
            label: 'Border W',
            labelWidth: 62,
            value: (ov.borderWidth ?? 0.0).clamp(0.0, 6.0),
            min: 0.0,
            max: 6.0,
            formatValue: (v) => '${v.toStringAsFixed(1)}dp',
            onChanged: (v) => _applyAndRemember(
              (cur) => cur.copyWith(
                borderWidth: v,
                borderColorValue: cur.borderColorValue ?? 0xCCFFFFFF,
              ),
            ),
          ),
          _miniSliderRow(
            label: 'Radius',
            labelWidth: 62,
            value: effectiveRadius,
            min: 0.0,
            max: 48.0,
            unit: 'dp',
            onChanged: (v) => _applyAndRemember(
              (cur) => cur.copyWith(clearCornerRadii: true, borderRadius: v),
            ),
          ),
          _miniSliderRow(
            label: 'Outer Glow',
            labelWidth: 62,
            value: ov.outerGlowBlur.clamp(0.0, 36.0),
            min: 0.0,
            max: 36.0,
            unit: 'dp',
            onChanged: (v) => _applyAndRemember(
              (cur) => cur.copyWith(
                outerGlowBlur: v,
                outerGlowColorValue: cur.outerGlowColorValue ?? 0xAA38BDF8,
              ),
            ),
          ),
          _miniSliderRow(
            label: 'Inner Shdw',
            labelWidth: 62,
            value: ov.innerShadowBlur.clamp(0.0, 32.0),
            min: 0.0,
            max: 32.0,
            unit: 'dp',
            onChanged: (v) => _applyAndRemember(
              (cur) => cur.copyWith(
                innerShadowBlur: v,
                innerShadowColorValue: cur.innerShadowColorValue ?? 0x550F172A,
              ),
            ),
          ),
          _miniSliderRow(
            label: 'Bevel 3D',
            labelWidth: 62,
            value: ov.bevelIntensity.clamp(0.0, 1.0),
            min: 0.0,
            max: 1.0,
            isPct: true,
            onChanged: (v) =>
                _applyAndRemember((cur) => cur.copyWith(bevelIntensity: v)),
          ),
          _miniSliderRow(
            label: 'RGB Rim',
            labelWidth: 62,
            value: ov.rainbowEdgeGlow.clamp(0.0, 1.0),
            min: 0.0,
            max: 1.0,
            isPct: true,
            onChanged: (v) =>
                _applyAndRemember((cur) => cur.copyWith(rainbowEdgeGlow: v)),
          ),
        ],
      ),
    );
  }

  Widget _miniSliderRow({
    required String label,
    required double value,
    required double min,
    required double max,
    double labelWidth = 44,
    String unit = '',
    bool isPct = false,
    String Function(double)? formatValue,
    required ValueChanged<double> onChanged,
  }) {
    final text = formatValue != null
        ? formatValue(value)
        : (isPct ? '${(value * 100).round()}%' : '${value.round()}$unit');
    return SizedBox(
      height: 22,
      child: Row(
        children: [
          SizedBox(
            width: labelWidth,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFFE2E8F0),
                fontSize: 8.8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final slider = SliderTheme(
                  data: const SliderThemeData(
                    trackHeight: 2.2,
                    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 5.5),
                    overlayShape: RoundSliderOverlayShape(overlayRadius: 10),
                  ),
                  child: Slider(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    value: value.clamp(min, max),
                    min: min,
                    max: max,
                    activeColor: const Color(0xFF34D399),
                    inactiveColor: Colors.white24,
                    onChanged: onChanged,
                  ),
                );
                if (constraints.maxWidth >= 164.0) {
                  return slider;
                }
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SizedBox(width: 164.0, height: 22, child: slider),
                );
              },
            ),
          ),
          SizedBox(
            width: 38,
            child: Text(
              text,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF7DD3FC),
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLivingMotionBar() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xD80F172A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Framer / Spline / CodePen Living FX & Motion',
            style: TextStyle(
              color: Colors.white,
              fontSize: 9.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              _kitBtn(
                key: const ValueKey('ref-motion-kpi-wave-btn'),
                label: 'KPI Wave',
                color: const Color(0xFF06B6D4),
                onTap: widget.ctrl.cascadeFramerKpiWave,
              ),
              _chipBtn(
                key: const ValueKey('ref-motion-float-btn'),
                label: 'Float 3D',
                onTap: () => _applyAndRemember(
                  (cur) => cur.copyWith(
                    animType: DebugAnimType.floatY,
                    animSpeed: 1.15,
                    motionCurveIndex: 2,
                    hoverLift: 6.0,
                    pressScale: 0.96,
                  ),
                ),
              ),
              _chipBtn(
                key: const ValueKey('ref-motion-spring-btn'),
                label: 'Spring Pop',
                onTap: () => _applyAndRemember(
                  (cur) => cur.copyWith(
                    animType: DebugAnimType.popScale,
                    animSpeed: 1.25,
                    motionCurveIndex: 2,
                    springDragEnabled: true,
                    springStiffness: 320,
                    springDamping: 18,
                  ),
                ),
              ),
              _chipBtn(
                key: const ValueKey('ref-motion-glow-btn'),
                label: 'Flare Pulse',
                onTap: () => _applyAndRemember(
                  (cur) => cur.copyWith(
                    animType: DebugAnimType.glow,
                    specularSheen: 0.65,
                    cornerFlares: true,
                  ),
                ),
              ),
              _chipBtn(
                key: const ValueKey('ref-motion-stop-btn'),
                label: 'Stop Motion',
                onTap: () => _applyAndRemember(
                  (cur) => cur.copyWith(
                    animType: DebugAnimType.none,
                    springDragEnabled: false,
                    hoverLift: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _sectionTitle(String text) => Text(
    text,
    style: const TextStyle(
      color: Color(0xFFE2E8F0),
      fontSize: 9.8,
      fontWeight: FontWeight.w800,
    ),
  );

  static Widget _kitBtn({
    Key? key,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) => InkWell(
    key: key,
    borderRadius: BorderRadius.circular(8),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
  );

  static Widget _chipBtn({
    Key? key,
    required String label,
    required VoidCallback onTap,
  }) => InkWell(
    key: key,
    borderRadius: BorderRadius.circular(8),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xC81E293B),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white38),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );

  int mathMin(int a, int b) => a < b ? a : b;
}

class _RefLeafCardGlossPainter extends CustomPainter {
  const _RefLeafCardGlossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gloss = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.45)
      ..quadraticBezierTo(
        size.width * 0.48,
        size.height * 0.34,
        0,
        size.height * 0.50,
      )
      ..close();
    canvas.drawPath(
      gloss,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.28),
            Colors.white.withValues(alpha: 0.06),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _RefLeafCardGlossPainter oldDelegate) => false;
}
