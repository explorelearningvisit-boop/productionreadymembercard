import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'penpot_token_bridge.dart';
import 'rive_studio_player.dart';
import 'studio_controller.dart';
import 'studio_motion_mesh_panel.dart';
import 'studio_open_directory.dart';
import 'studio_svg_lottie_hub.dart';

/// Unified **Frosted-Glass Floating Design Studio Hub** integrating the
/// ChatGPT blueprint tools cleanly for non-technical users:
/// - **Real Frosted Glass Transparency** (`BackdropFilter` + live opacity slider)
/// - **Minimize (`—`)**, **Size Cycle (`□`: Compact / Half / Full)** & **Drag**
/// - **Raw Code / URL fields tucked behind clean toggles**
/// - **Visual 1-Tap Controls**: Tokens Swatches, 10 SVGs, 3 Offline Lotties,
///   6 Framer Motion presets, GPU Mesh Shaders, 32 Lucide Icons, Rive Samples,
///   Multi-Device Preview, Penpot, Spline 3D & Open AI/MCP Directory.
class ExternalEcosystemHubSheet extends StatefulWidget {
  const ExternalEcosystemHubSheet({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<ExternalEcosystemHubSheet> createState() =>
      _ExternalEcosystemHubSheetState();
}

class _ExternalEcosystemHubSheetState extends State<ExternalEcosystemHubSheet> {
  int _tab = 0;
  bool _minimized = false;
  int _sizeStep = 1; // 0=Compact(0.42), 1=Half(0.60), 2=Tall(0.84)
  double _glassOpacity = 0.78;
  double _dragOffsetY = 0;
  bool _showTokenCode = false;
  bool _showRiveUrl = false;
  int _selectedDeviceIdx = 0;

  late final TextEditingController _jsonCtrl;
  late final TextEditingController _riveUrlCtrl;
  late final TextEditingController _penpotUrlCtrl;
  late final TextEditingController _splineUrlCtrl;
  late final TextEditingController _stitchUrlCtrl;

  String? _statusMsg;
  bool _statusIsError = false;
  String? _activeRiveUrl;
  String? _activeWebUrl;
  WebViewController? _webCtrl;
  String? _webError;

  static const _riveSamples = <({String name, String url})>[
    (name: 'Vehicles', url: 'https://cdn.rive.app/animations/vehicles.riv'),
    (name: 'Runner', url: 'https://cdn.rive.app/animations/little_boy.riv'),
    (name: 'Loader', url: 'https://cdn.rive.app/animations/juice.riv'),
    (name: 'Knight', url: 'https://cdn.rive.app/animations/knight.riv'),
  ];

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
    _riveUrlCtrl = TextEditingController(text: _riveSamples.first.url);
    _penpotUrlCtrl = TextEditingController(text: 'https://design.penpot.app');
    _splineUrlCtrl = TextEditingController(text: 'https://app.spline.design');
    _stitchUrlCtrl = TextEditingController(
      text: 'https://stitch.withgoogle.com',
    );
  }

  @override
  void dispose() {
    _jsonCtrl.dispose();
    _riveUrlCtrl.dispose();
    _penpotUrlCtrl.dispose();
    _splineUrlCtrl.dispose();
    _stitchUrlCtrl.dispose();
    super.dispose();
  }

  void _setStatus(String msg, {bool isError = false}) {
    setState(() {
      _statusMsg = msg;
      _statusIsError = isError;
    });
  }

  void _openWebUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
      _setStatus('Enter a valid http(s):// URL', isError: true);
      return;
    }
    try {
      final vc = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..loadRequest(uri);
      setState(() {
        _webCtrl = vc;
        _activeWebUrl = trimmed;
        _webError = null;
        _statusMsg = 'Loaded $trimmed';
        _statusIsError = false;
      });
    } catch (e) {
      setState(() {
        _webCtrl = null;
        _activeWebUrl = trimmed;
        _webError = 'WebView unavailable in this environment ($e)';
      });
    }
  }

  Widget _tabBtn(int idx, String label, Key key) {
    final active = _tab == idx;
    return InkWell(
      key: key,
      borderRadius: BorderRadius.circular(9),
      onTap: () => setState(() {
        _tab = idx;
        _webCtrl = null;
        _activeWebUrl = null;
        _webError = null;
        _statusMsg = null;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF2563EB)
              : const Color(0xFF0F172A).withValues(alpha: 0.42),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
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
                          'Visual color tokens (tap "Code" only if you want raw Penpot / Stitch JSON).',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 9.5,
                          ),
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
                ],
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
                hintText:
                    'Paste Penpot / W3C DTCG / Stitch designTokens JSON...',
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

  Widget _buildRiveTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final sample in _riveSamples)
                Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: _actionChip(
                    key: ValueKey('rive-sample-${sample.name.toLowerCase()}'),
                    label: sample.name,
                    color: _activeRiveUrl == sample.url
                        ? const Color(0xFF7C3AED)
                        : const Color(0xFF334155),
                    onTap: () {
                      _riveUrlCtrl.text = sample.url;
                      setState(() => _activeRiveUrl = sample.url);
                      _setStatus('Loading ${sample.name} (.riv)...');
                    },
                  ),
                ),
              _actionChip(
                key: const ValueKey('hub-rive-toggle-url-btn'),
                label: _showRiveUrl ? 'Hide URL' : 'URL',
                color: const Color(0xFF0EA5E9),
                onTap: () => setState(() => _showRiveUrl = !_showRiveUrl),
              ),
            ],
          ),
        ),
        if (_showRiveUrl) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('hub-rive-url-input'),
                  controller: _riveUrlCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 10.5),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'https://.../animation.riv',
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: const Color(0xCC0F172A),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _actionChip(
                key: const ValueKey('hub-rive-load-btn'),
                label: 'Load',
                color: const Color(0xFF8B5CF6),
                onTap: () =>
                    setState(() => _activeRiveUrl = _riveUrlCtrl.text.trim()),
              ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xA80F172A),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white24),
            ),
            child: _activeRiveUrl == null || _activeRiveUrl!.isEmpty
                ? const Center(
                    child: Text(
                      'Tap any sample button above\n(Vehicles, Runner, Loader, Knight)\nto preview interactive Rive animation.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  )
                : RiveStudioPlayer(rivUrl: _activeRiveUrl!),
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

  Widget _buildWebTab({
    required String title,
    required String subtitle,
    required TextEditingController urlCtrl,
    required String loadBtnKey,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          subtitle,
          style: const TextStyle(color: Colors.white, fontSize: 9.8),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: urlCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 10.5),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xCC0F172A),
                  hintText: 'https://...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            _actionChip(
              key: ValueKey(loadBtnKey),
              label: 'Open',
              color: const Color(0xFF2563EB),
              onTap: () => _openWebUrl(urlCtrl.text),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xB80F172A),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24),
            ),
            child: _webCtrl != null
                ? WebViewWidget(controller: _webCtrl!)
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        _webError ??
                            '$title WebView ready.\nTap Open to launch your workspace URL safely (no API keys stored in APK).',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10.8,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
        if (_activeWebUrl != null && _webCtrl != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              _actionChip(
                label: 'Reload',
                color: const Color(0xFF0EA5E9),
                onTap: () => _webCtrl?.reload(),
              ),
              const SizedBox(width: 6),
              _actionChip(
                label: 'Close View',
                color: const Color(0xFF64748B),
                onTap: () => setState(() {
                  _webCtrl = null;
                  _activeWebUrl = null;
                }),
              ),
            ],
          ),
        ],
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
                        const Color(0xFF1E3A5F)
                            .withValues(alpha: _glassOpacity),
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
                              'Visual Studio Hub',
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
                              'Rive .riv',
                              const ValueKey('hub-tab-rive'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              10,
                              'Device',
                              const ValueKey('hub-tab-device'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              7,
                              'Penpot',
                              const ValueKey('hub-tab-penpot'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              8,
                              'Spline 3D',
                              const ValueKey('hub-tab-spline'),
                            ),
                            const SizedBox(width: 5),
                            _tabBtn(
                              9,
                              'AI & Repos',
                              const ValueKey('hub-tab-stitch'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: switch (_tab) {
                          0 => _buildTokensTab(),
                          1 => const StudioSvgPreviewPanel(),
                          2 => const StudioLottiePreviewPanel(),
                          3 => const StudioFramerMotionPlayground(),
                          4 => StudioMeshShaderPlayground(ctrl: widget.ctrl),
                          5 => const StudioLucideIconBrowser(),
                          6 => _buildRiveTab(),
                          7 => _buildWebTab(
                            title: 'Penpot',
                            subtitle: 'Cloud or self-hosted Penpot UI workspace (WebView).',
                            urlCtrl: _penpotUrlCtrl,
                            loadBtnKey: 'hub-penpot-open-btn',
                          ),
                          8 => _buildWebTab(
                            title: 'Spline 3D',
                            subtitle: 'Interactive Spline 3D scenes (export PNG/WebP to PhotoLab).',
                            urlCtrl: _splineUrlCtrl,
                            loadBtnKey: 'hub-spline-open-btn',
                          ),
                          10 => _buildDevicePreviewTab(),
                          _ => StudioOpenReposDirectory(
                            onOpenUrl: (url) {
                              _stitchUrlCtrl.text = url;
                              _penpotUrlCtrl.text = url;
                              setState(() => _tab = 7);
                              _openWebUrl(url);
                            },
                          ),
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
