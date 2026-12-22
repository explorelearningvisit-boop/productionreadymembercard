import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'penpot_token_bridge.dart';
import 'rive_studio_player.dart';
import 'studio_controller.dart';
import 'studio_motion_mesh_panel.dart';
import 'studio_open_directory.dart';
import 'studio_svg_lottie_hub.dart';

/// Unified **External Studios & Ecosystem Hub** integrating the ChatGPT
/// blueprint tools cleanly without bloating the core APK or hardcoding API keys:
/// - **Tokens**: `penpot-export` / W3C DTCG / Stitch JSON Import & Export
/// - **Rive `.riv`**: Live `rive_flutter` `0.14.11` animation viewer
/// - **Penpot**: Hosted/self-hosted Penpot workspace inside `webview_flutter`
/// - **Spline 3D**: Interactive 3D viewer URL inside `webview_flutter`
/// - **Stitch AI**: Safe external preview URL + Stitch JSON token importer
class ExternalEcosystemHubSheet extends StatefulWidget {
  const ExternalEcosystemHubSheet({super.key, required this.ctrl});

  final LayoutDebugController ctrl;

  @override
  State<ExternalEcosystemHubSheet> createState() =>
      _ExternalEcosystemHubSheetState();
}

class _ExternalEcosystemHubSheetState extends State<ExternalEcosystemHubSheet> {
  int _tab = 0; // 0=Tokens, 1=Rive, 2=Penpot, 3=Spline, 4=Stitch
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

  @override
  void initState() {
    super.initState();
    _jsonCtrl = TextEditingController(
      text: PenpotTokenBridge.exportToDtcgJson(
        widget.ctrl.effectiveDesignTheme,
      ),
    );
    _riveUrlCtrl = TextEditingController(
      text: 'https://cdn.rive.app/animations/vehicles.riv',
    );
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
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() {
        _tab = idx;
        _webCtrl = null;
        _activeWebUrl = null;
        _webError = null;
        _statusMsg = null;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF2563EB).withValues(alpha: 0.45)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: active ? const Color(0xFF7DD3FC) : Colors.white24,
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

  Widget _buildTokensTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _actionChip(
              key: const ValueKey('hub-tokens-export-btn'),
              label: 'Export Active Theme',
              color: const Color(0xFF0EA5E9),
              onTap: () {
                _jsonCtrl.text = PenpotTokenBridge.exportToDtcgJson(
                  widget.ctrl.effectiveDesignTheme,
                );
                _setStatus('Exported W3C DTCG / penpot-export JSON');
              },
            ),
            _actionChip(
              key: const ValueKey('hub-tokens-copy-btn'),
              label: 'Copy JSON',
              color: const Color(0xFF6366F1),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: _jsonCtrl.text));
                _setStatus('Copied JSON to clipboard');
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
          ],
        ),
        const SizedBox(height: 8),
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
              fillColor: const Color(0xFF071022),
              hintText: 'Paste Penpot / W3C DTCG / Stitch designTokens JSON...',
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
                  fillColor: const Color(0xFF071022),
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
        const SizedBox(height: 8),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF071022),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24),
            ),
            child: _activeRiveUrl == null || _activeRiveUrl!.isEmpty
                ? const Center(
                    child: Text(
                      'Powered by rive_flutter 0.14.11\nEnter a .riv URL & tap Load to preview interactively.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  )
                : RiveStudioPlayer(rivUrl: _activeRiveUrl!),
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
          style: const TextStyle(color: Color(0xFFBAE6FD), fontSize: 9.8),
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
                  fillColor: const Color(0xFF071022),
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
              color: const Color(0xFF071022),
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
                          color: Colors.white60,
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
          color: color.withValues(alpha: 0.28),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color),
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
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      backgroundColor: Colors.transparent,
      child: Container(
        key: const ValueKey('ecosystem-hub-dialog'),
        height: (screenH * 0.80).clamp(400.0, 680.0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xF00F2147), Color(0xF01E1B4B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFF7DD3FC), width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.hub_rounded,
                  color: Color(0xFF7DD3FC),
                  size: 16,
                ),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    'Creative & Dev Hub (Penpot · Rive · Spline · Stitch)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                InkWell(
                  key: const ValueKey('hub-close-btn'),
                  onTap: () => Navigator.of(context).pop(),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white70,
                    size: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _tabBtn(0, 'Tokens JSON', const ValueKey('hub-tab-tokens')),
                  const SizedBox(width: 5),
                  _tabBtn(1, 'SVG Vector', const ValueKey('hub-tab-svg')),
                  const SizedBox(width: 5),
                  _tabBtn(2, 'Lottie', const ValueKey('hub-tab-lottie')),
                  const SizedBox(width: 5),
                  _tabBtn(3, 'Motion', const ValueKey('hub-tab-motion')),
                  const SizedBox(width: 5),
                  _tabBtn(4, 'Mesh GPU', const ValueKey('hub-tab-mesh')),
                  const SizedBox(width: 5),
                  _tabBtn(5, 'Icons', const ValueKey('hub-tab-icons')),
                  const SizedBox(width: 5),
                  _tabBtn(6, 'Rive .riv', const ValueKey('hub-tab-rive')),
                  const SizedBox(width: 5),
                  _tabBtn(7, 'Penpot', const ValueKey('hub-tab-penpot')),
                  const SizedBox(width: 5),
                  _tabBtn(8, 'Spline 3D', const ValueKey('hub-tab-spline')),
                  const SizedBox(width: 5),
                  _tabBtn(9, 'AI & Repos', const ValueKey('hub-tab-stitch')),
                ],
              ),
            ),
            const SizedBox(height: 10),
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
                  subtitle: 'Connect cloud or self-hosted Penpot workspace (export tokens → paste in Tokens JSON tab).',
                  urlCtrl: _penpotUrlCtrl,
                  loadBtnKey: 'hub-penpot-open-btn',
                ),
                8 => _buildWebTab(
                  title: 'Spline 3D',
                  subtitle: 'Load interactive Spline 3D scenes & export transparent PNG/WebP cutouts into PhotoLab.',
                  urlCtrl: _splineUrlCtrl,
                  loadBtnKey: 'hub-spline-open-btn',
                ),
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
              const SizedBox(height: 6),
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
    );
  }
}
