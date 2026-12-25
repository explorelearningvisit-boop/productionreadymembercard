import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'penpot_token_bridge.dart';
import 'studio_controller.dart';
import 'studio_motion_mesh_panel.dart';
import 'studio_open_directory.dart';
import 'studio_svg_lottie_hub.dart';
import 'studio_vector_path_studio.dart';
import 'studio_video_timeline_panel.dart';

/// Lightweight **100% Offline Frosted-Glass Floating Design Studio Hub**.
///
/// External API-key / login / bloated WebView & native Rive runtimes were
/// removed in `b200` (~25 MB APK reduction). Every tab here works offline
/// immediately with zero URLs or API keys:
/// 1. **Tokens** — visual color swatches + 1-tap theme apply (`Code` hidden)
/// 2. **Mesh GPU** — animated shader palettes applied live behind the glass
/// 3. **SVG Vector** — 10 crisp offline vector SVGs + tint + copy
/// 4. **Icons** — 32 searchable Lucide vector icons
/// 5. **Motion** — 6 live Framer-style `flutter_animate` presets + `Replay`
/// 6. **Lottie** — 3 offline built-in Lottie vector animations
/// 7. **Device** — multi-device responsive preview frame (`360dp`–`1280dp`)
class ExternalEcosystemHubSheet extends StatefulWidget {
  const ExternalEcosystemHubSheet({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<ExternalEcosystemHubSheet> createState() =>
      _ExternalEcosystemHubSheetState();
}

class _ExternalEcosystemHubSheetState extends State<ExternalEcosystemHubSheet> {
  int _tab =
      0; // 0=Tokens, 1=SVG, 2=Lottie, 3=Motion, 4=Mesh, 5=Icons, 6=Device
  bool _minimized = false;
  int _sizeStep = 1; // 0=Compact(0.42), 1=Half(0.60), 2=Tall(0.84)
  double _glassOpacity = 0.78;
  double _dragOffsetY = 0;
  bool _showTokenCode = false;
  int _selectedDeviceIdx = 0;

  late final TextEditingController _jsonCtrl;
  String? _statusMsg;
  bool _statusIsError = false;

  static const _deviceProfiles =
      <({String name, String size, String note, double ratio})>[
        (
          name: 'Mobile 360dp',
          size: '360 × 780',
          note: 'BAD GYM primary target width',
          ratio: 0.46,
        ),
        (
          name: 'Pro 393dp',
          size: '393 × 852',
          note: 'Xiaomi / Pixel standard phone',
          ratio: 0.46,
        ),
        (
          name: 'Large 430dp',
          size: '430 × 932',
          note: 'Large Android / Pro Max display',
          ratio: 0.46,
        ),
        (
          name: 'Tablet 768dp',
          size: '768 × 1024',
          note: 'Portrait tablet split workspace',
          ratio: 0.75,
        ),
        (
          name: 'Desktop 1024dp',
          size: '1024 × 640',
          note: 'Responsive web / ChromeOS view',
          ratio: 1.60,
        ),
        (
          name: 'Smart TV 1280dp',
          size: '1280 × 720',
          note: 'Gym lobby TV / D-pad dashboard',
          ratio: 1.78,
        ),
      ];

  @override
  void initState() {
    super.initState();
    _jsonCtrl = TextEditingController(
      text: PenpotTokenBridge.exportToDtcgJson(
        widget.ctrl.effectiveDesignTheme,
      ),
    );
  }

  @override
  void dispose() {
    _jsonCtrl.dispose();
    super.dispose();
  }

  void _setStatus(String msg, {bool isError = false}) {
    setState(() {
      _statusMsg = msg;
      _statusIsError = isError;
    });
  }

  Widget _tabBtn(int idx, String label, Key key) {
    final active = _tab == idx;
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(9),
      onTap: () => setState(() {
        _tab = idx;
        _statusMsg = null;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF2563EB)
              : const Color(0xFF0F172A).withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: active ? Colors.white : Colors.white38,
            width: active ? 1.1 : 0.8,
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _swatchCard(String label, int colorVal) {
    final c = Color(colorVal);
    final hex =
        '#${(colorVal & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0x880F172A),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white70),
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                hex,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 8.2,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTokensTab() {
    final t = widget.ctrl.effectiveDesignTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _actionChip(
              key: const ValueKey('hub-tokens-export-btn'),
              label: 'Sync Active Theme',
              color: const Color(0xFF0EA5E9),
              onTap: () {
                _jsonCtrl.text = PenpotTokenBridge.exportToDtcgJson(
                  widget.ctrl.effectiveDesignTheme,
                );
                _setStatus('Synced visual tokens from ${t.name}');
              },
            ),
            _actionChip(
              key: const ValueKey('hub-tokens-copy-btn'),
              label: 'Copy JSON',
              color: const Color(0xFF6366F1),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: _jsonCtrl.text));
                _setStatus('Copied theme tokens JSON');
              },
            ),
            _actionChip(
              key: const ValueKey('hub-tokens-import-btn'),
              label: 'Apply As ★ Theme',
              color: const Color(0xFF10B981),
              onTap: () {
                try {
                  final imported = PenpotTokenBridge.importFromJson(
                    _jsonCtrl.text,
                    baseTheme: widget.ctrl.effectiveDesignTheme,
                  );
                  widget.ctrl.editActiveTheme((_) => imported);
                  final saved = widget.ctrl.saveCustomTheme(
                    customName: imported.name,
                  );
                  _setStatus('Applied & saved ★ ${saved.name}');
                } catch (e) {
                  _setStatus('Invalid token JSON: $e', isError: true);
                }
              },
            ),
            _actionChip(
              key: const ValueKey('hub-tokens-toggle-code-btn'),
              label: _showTokenCode ? 'Hide Code' : 'Code',
              color: const Color(0xFF475569),
              onTap: () => setState(() => _showTokenCode = !_showTokenCode),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (!_showTokenCode)
          Expanded(
            child: SingleChildScrollView(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0x880F172A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active Theme: ${t.name}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      '100% offline visual tokens — no external API keys required.',
                      style: TextStyle(color: Colors.white70, fontSize: 9.5),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _swatchCard('Canvas Top', t.canvasTop),
                        _swatchCard('Canvas Bot', t.canvasBottom),
                        _swatchCard('Primary', t.accentPrimary),
                        _swatchCard('Secondary', t.accentSecondary),
                        _swatchCard('Surface', t.cardSurfaceTop),
                        _swatchCard('Badge', t.accentBadge),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Expanded(
            child: TextField(
              key: const ValueKey('hub-tokens-editor'),
              controller: _jsonCtrl,
              expands: true,
              maxLines: null,
              minLines: null,
              style: const TextStyle(
                color: Color(0xFFDBEAFE),
                fontSize: 10,
                fontFamily: 'monospace',
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xE0071022),
                hintText: 'Paste W3C DTCG / Design Tokens JSON...',
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Colors.white24),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDevicePreviewTab() {
    final dev = _deviceProfiles[_selectedDeviceIdx];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < _deviceProfiles.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: _actionChip(
                    key: ValueKey('device-preset-$i'),
                    label: _deviceProfiles[i].name,
                    color: _selectedDeviceIdx == i
                        ? const Color(0xFF2563EB)
                        : const Color(0xFF334155),
                    onTap: () => setState(() => _selectedDeviceIdx = i),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            key: const ValueKey('device-preview-stage'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0x880F172A),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white24),
            ),
            child: Center(
              child: AspectRatio(
                aspectRatio: dev.ratio.clamp(0.45, 1.85),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(widget.ctrl.effectiveDesignTheme.canvasTop),
                        Color(widget.ctrl.effectiveDesignTheme.canvasBottom),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: const [
                      BoxShadow(color: Colors.black38, blurRadius: 12),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        dev.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dev.size,
                        style: const TextStyle(
                          color: Color(0xFF2563EB),
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dev.note,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF334155),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w600,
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
  }

  Widget _actionChip({
    Key? key,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white38),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    if (_minimized) {
      return Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 72),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const ValueKey('hub-restore-pill'),
              borderRadius: BorderRadius.circular(24),
              onTap: () => setState(() => _minimized = false),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xCC1E293B),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: const Color(0xFF7DD3FC),
                        width: 1.2,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.hub_rounded,
                          color: Color(0xFF7DD3FC),
                          size: 16,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Studio Hub  ▲',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final heightFrac = switch (_sizeStep) {
      0 => 0.42,
      2 => 0.84,
      _ => 0.60,
    };
    final maxOffset = (screenH * 0.25).clamp(40.0, 180.0);

    return Align(
      alignment: Alignment.bottomCenter,
      child: Transform.translate(
        offset: Offset(0, _dragOffsetY.clamp(-maxOffset, maxOffset * 0.5)),
        child: Material(
          color: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  key: const ValueKey('ecosystem-hub-dialog'),
                  height: (screenH * heightFrac).clamp(300.0, 720.0),
                  padding: const EdgeInsets.fromLTRB(11, 6, 11, 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(
                          0xFF1E3A5F,
                        ).withValues(alpha: _glassOpacity),
                        const Color(0xFF312E81).withValues(
                          alpha: (_glassOpacity - 0.06).clamp(0.22, 0.96),
                        ),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.55),
                      width: 1.2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 18,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GestureDetector(
                        key: const ValueKey('hub-drag-handle'),
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragUpdate: (d) => setState(
                          () => _dragOffsetY = (_dragOffsetY + d.delta.dy)
                              .clamp(-maxOffset, maxOffset * 0.5),
                        ),
                        child: Center(
                          child: Container(
                            width: 42,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 6),
                            decoration: BoxDecoration(
                              color: Colors.white60,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.hub_rounded,
                            color: Color(0xFF7DD3FC),
                            size: 16,
                          ),
                          const SizedBox(width: 5),
                          const Expanded(
                            child: Text(
                              'Offline Studio Hub',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.opacity_rounded,
                            color: Colors.white70,
                            size: 13,
                          ),
                          SizedBox(
                            width: 64,
                            height: 20,
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 2,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 4.5,
                                ),
                              ),
                              child: Slider(
                                key: const ValueKey('hub-opacity-slider'),
                                value: _glassOpacity,
                                min: 0.28,
                                max: 0.96,
                                onChanged: (v) =>
                                    setState(() => _glassOpacity = v),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            key: const ValueKey('hub-minimize-btn'),
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => setState(() => _minimized = true),
                            child: const Padding(
                              padding: EdgeInsets.all(3),
                              child: Icon(
                                Icons.remove_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                          ),
                          InkWell(
                            key: const ValueKey('hub-resize-btn'),
                            borderRadius: BorderRadius.circular(6),
                            onTap: () =>
                                setState(() => _sizeStep = (_sizeStep + 1) % 3),
                            child: Padding(
                              padding: const EdgeInsets.all(3),
                              child: Icon(
                                _sizeStep == 2
                                    ? Icons.close_fullscreen_rounded
                                    : Icons.open_in_full_rounded,
                                color: Colors.white,
                                size: 15,
                              ),
                            ),
                          ),
                          InkWell(
                            key: const ValueKey('hub-close-btn'),
                            borderRadius: BorderRadius.circular(6),
                            onTap: () => Navigator.of(context).pop(),
                            child: const Padding(
                              padding: EdgeInsets.all(3),
                              child: Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _tabBtn(
                              0,
                              'Tokens',
                              const ValueKey('hub-tab-tokens'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              4,
                              'Mesh GPU',
                              const ValueKey('hub-tab-mesh'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              1,
                              'SVG Vector',
                              const ValueKey('hub-tab-svg'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              5,
                              'Icons',
                              const ValueKey('hub-tab-icons'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              3,
                              'Motion',
                              const ValueKey('hub-tab-motion'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              2,
                              'Lottie',
                              const ValueKey('hub-tab-lottie'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              6,
                              'Device',
                              const ValueKey('hub-tab-device'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              7,
                              'Pen Vector',
                              const ValueKey('hub-tab-pen-vector'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              8,
                              'Glass & FX',
                              const ValueKey('hub-tab-glass-fx'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              9,
                              'Rive .riv',
                              const ValueKey('hub-tab-rive'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              10,
                              'Timeline',
                              const ValueKey('hub-tab-timeline'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              11,
                              'AI Models',
                              const ValueKey('hub-tab-ai-models'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: switch (_tab) {
                          0 => _buildTokensTab(),
                          1 => StudioSvgPreviewPanel(ctrl: widget.ctrl),
                          2 => StudioLottiePreviewPanel(ctrl: widget.ctrl),
                          3 => StudioFramerMotionPlayground(ctrl: widget.ctrl),
                          4 => StudioMeshShaderPlayground(ctrl: widget.ctrl),
                          5 => const StudioLucideIconBrowser(),
                          7 => StudioVectorPathPanel(ctrl: widget.ctrl),
                          8 => StudioEffectsGlassNeumorphicPanel(
                            ctrl: widget.ctrl,
                          ),
                          9 => const StudioRivePanel(),
                          10 => StudioVideoTimelinePanel(ctrl: widget.ctrl),
                          11 => const StudioAiModelsManagerPanel(),
                          _ => _buildDevicePreviewTab(),
                        },
                      ),
                      if (_statusMsg != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          _statusMsg!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _statusIsError
                                ? const Color(0xFFFCA5A5)
                                : const Color(0xFF6EE7B7),
                            fontSize: 9.8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
