import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../canva_shell/canva_theme.dart';
import 'companion_observer_client.dart';

/// Embedded Opt-In Studio Companion Web Browser (`AndroidView` backed on Android,
/// safe interactive mock container in headless widget tests).
class CompanionBrowserSheet extends StatefulWidget {
  const CompanionBrowserSheet({super.key});

  @override
  State<CompanionBrowserSheet> createState() => _CompanionBrowserSheetState();
}

class _CompanionBrowserSheetState extends State<CompanionBrowserSheet> {
  static const _ctl = MethodChannel('bad_gym/companion_webview_ctl');
  final TextEditingController _urlCtrl = TextEditingController(
    text:
        'https://www.pinterest.com/search/pins/?q=mobile%20ui%20glassmorphism',
  );
  String _statusNote =
      'Authorized domains: Pinterest, Dribbble, Behance, Figma, Flutter.dev';

  @override
  void initState() {
    super.initState();
    CompanionObserverClient.instance.bindAlertChannel();
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _navigate(String url) async {
    _urlCtrl.text = url;
    try {
      await _ctl.invokeMethod<bool>('loadUrl', {'url': url});
      setState(() => _statusNote = 'Loaded: $url');
    } on MissingPluginException {
      setState(() => _statusNote = 'Queued preview URL: $url');
    } catch (e) {
      setState(() => _statusNote = 'Blocked URL outside domain allowlist');
    }
  }

  @override
  Widget build(BuildContext context) {
    final observer = CompanionObserverClient.instance;
    final isAndroidRuntime =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        !WidgetsBinding.instance.runtimeType.toString().contains(
          'TestWidgetsFlutterBinding',
        );

    return ListenableBuilder(
      listenable: observer,
      builder: (_, _) {
        return Container(
          key: const ValueKey('companion-browser-sheet'),
          height: 420,
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: CanvaStudioTokens.surfaceWhite,
            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.public_rounded,
                    size: 16,
                    color: CanvaStudioTokens.headerViolet,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Companion Design Browser (Opt-In)',
                      style: TextStyle(
                        color: CanvaStudioTokens.inkPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  CanvaMiniChip(
                    key: const ValueKey('browser-sheet-optin-btn'),
                    label: observer.optInEnabled ? 'Obs: ON' : 'Obs: OFF',
                    active: observer.optInEnabled,
                    onTap: () async {
                      final next = !observer.optInEnabled;
                      observer.setOptIn(next);
                      try {
                        await _ctl.invokeMethod('setOptIn', {'enabled': next});
                      } catch (_) {}
                    },
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  CanvaMiniChip(
                    label: 'Pinterest',
                    onTap: () => _navigate(
                      'https://www.pinterest.com/search/pins/?q=glassmorphism%20mobile%20card%20ui',
                    ),
                  ),
                  CanvaMiniChip(
                    label: 'Dribbble',
                    onTap: () =>
                        _navigate('https://dribbble.com/shots/popular/mobile'),
                  ),
                  CanvaMiniChip(
                    label: 'Flutter.dev',
                    onTap: () => _navigate('https://docs.flutter.dev/ui'),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                '$_statusNote · Logged events=${observer.history.length}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: CanvaStudioTokens.inkSecondary,
                  fontSize: 8.5,
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: isAndroidRuntime
                      ? AndroidView(
                          viewType: 'bad_gym/companion_webview',
                          creationParams: <String, dynamic>{
                            'url': _urlCtrl.text,
                            'optIn': observer.optInEnabled,
                          },
                          creationParamsCodec: const StandardMessageCodec(),
                        )
                      : Container(
                          color: CanvaStudioTokens.surfaceSoft,
                          alignment: Alignment.center,
                          child: Text(
                            'Companion WebView Ready (${_urlCtrl.text})',
                            style: const TextStyle(
                              color: CanvaStudioTokens.inkSecondary,
                              fontSize: 10,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
