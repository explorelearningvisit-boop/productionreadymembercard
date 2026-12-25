import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Curated tree-shake-safe **`lucide_icons_flutter 4.0.5`** vector icon catalog
/// (consistent 1.5–2px Figma/Framer-grade stroke icons).
const kStudioLucideIcons = <({String name, IconData icon})>[
  (name: 'sparkles', icon: LucideIcons.sparkles),
  (name: 'layers', icon: LucideIcons.layers),
  (name: 'palette', icon: LucideIcons.palette),
  (name: 'search', icon: LucideIcons.search),
  (name: 'wand', icon: LucideIcons.wand),
  (name: 'brush', icon: LucideIcons.brush),
  (name: 'crop', icon: LucideIcons.crop),
  (name: 'scissors', icon: LucideIcons.scissors),
  (name: 'image', icon: LucideIcons.image),
  (name: 'type', icon: LucideIcons.type),
  (name: 'box', icon: LucideIcons.box),
  (name: 'circle', icon: LucideIcons.circle),
  (name: 'square', icon: LucideIcons.square),
  (name: 'star', icon: LucideIcons.star),
  (name: 'heart', icon: LucideIcons.heart),
  (name: 'zap', icon: LucideIcons.zap),
  (name: 'crown', icon: LucideIcons.crown),
  (name: 'flame', icon: LucideIcons.flame),
  (name: 'trophy', icon: LucideIcons.trophy),
  (name: 'dumbbell', icon: LucideIcons.dumbbell),
  (name: 'activity', icon: LucideIcons.activity),
  (name: 'calendar', icon: LucideIcons.calendar),
  (name: 'wallet', icon: LucideIcons.wallet),
  (name: 'bell', icon: LucideIcons.bell),
  (name: 'shield', icon: LucideIcons.shield),
  (name: 'lock', icon: LucideIcons.lock),
  (name: 'settings', icon: LucideIcons.settings),
  (name: 'sun', icon: LucideIcons.sun),
  (name: 'moon', icon: LucideIcons.moon),
  (name: 'eye', icon: LucideIcons.eye),
  (name: 'download', icon: LucideIcons.download),
  (name: 'upload', icon: LucideIcons.upload),
];

/// Searchable **Lucide Vector Icon Browser** powered by `lucide_icons_flutter`.
class StudioLucideIconBrowser extends StatefulWidget {
  const StudioLucideIconBrowser({super.key});

  @override
  State<StudioLucideIconBrowser> createState() =>
      _StudioLucideIconBrowserState();
}

class _StudioLucideIconBrowserState extends State<StudioLucideIconBrowser> {
  String _query = '';
  String? _copied;

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? kStudioLucideIcons
        : kStudioLucideIcons
              .where((e) => e.name.toLowerCase().contains(q))
              .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('lucide-search-input'),
          onChanged: (v) => setState(() => _query = v),
          style: const TextStyle(color: Colors.white, fontSize: 10.5),
          decoration: InputDecoration(
            isDense: true,
            prefixIcon: const Icon(
              LucideIcons.search,
              color: Color(0xFF7DD3FC),
              size: 14,
            ),
            hintText: 'Search Lucide icons (sparkles, crown, flame...)',
            hintStyle: const TextStyle(color: Colors.white38, fontSize: 10),
            filled: true,
            fillColor: const Color(0xFF071022),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.05,
            ),
            itemCount: filtered.length,
            itemBuilder: (_, i) {
              final item = filtered[i];
              return InkWell(
                key: ValueKey('lucide-icon-${item.name}'),
                borderRadius: BorderRadius.circular(10),
                onTap: () async {
                  final code = 'LucideIcons.${item.name}';
                  await Clipboard.setData(ClipboardData(text: code));
                  if (mounted) setState(() => _copied = 'Copied $code');
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B142C),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(item.icon, color: const Color(0xFF7DD3FC), size: 20),
                      const SizedBox(height: 3),
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 8.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (_copied != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _copied!,
              style: const TextStyle(color: Color(0xFF6EE7B7), fontSize: 9.5),
            ),
          ),
      ],
    );
  }
}

/// Verified directory of **Open-Source Vector Art, Motion, Design, GenAI & MCP**
/// ecosystems — honestly distinguishing **built-in Android runtime** vs
/// **external web / self-hosted backend gateway** (zero hardcoded API keys).
class StudioOpenReposDirectory extends StatelessWidget {
  const StudioOpenReposDirectory({super.key, required this.onOpenUrl});

  final ValueChanged<String> onOpenUrl;

  static const _entries =
      <
        ({
          String category,
          String title,
          String badge,
          String url,
          String desc,
          Color color,
        })
      >[
        (
          category: 'Vector & Assets',
          title: 'unDraw Open Illustrations',
          badge: 'Free SVG',
          url: 'https://undraw.co/illustrations',
          desc:
              'Color-tunable MIT SVG illustrations — paste into SVG Vector tab.',
          color: Color(0xFF0EA5E9),
        ),
        (
          category: 'Vector & Assets',
          title: 'SVG Repo (500K+ Vectors)',
          badge: 'Open SVG',
          url: 'https://www.svgrepo.com',
          desc: 'Search free logos, icons & vector paths for Android UI.',
          color: Color(0xFF38BDF8),
        ),
        (
          category: 'Vector & Assets',
          title: 'LottieFiles Free Animations',
          badge: 'Lottie JSON',
          url: 'https://lottiefiles.com/free-animations',
          desc:
              'Copy any JSON URL into the Lottie tab for native mobile playback.',
          color: Color(0xFF10B981),
        ),
        (
          category: 'Vector & Assets',
          title: 'Rive Community (.riv)',
          badge: 'Rive 0.14',
          url: 'https://rive.app/community',
          desc: 'Interactive state-machine animations played by Rive .riv tab.',
          color: Color(0xFF8B5CF6),
        ),
        (
          category: 'UI/UX & 3D',
          title: 'Google Stitch AI',
          badge: 'Web / Tokens',
          url: 'https://stitch.withgoogle.com',
          desc:
              'Prompt-to-UI workspace; paste designTokens JSON in Tokens tab.',
          color: Color(0xFF6366F1),
        ),
        (
          category: 'UI/UX & 3D',
          title: 'Penpot Open-Source Figma',
          badge: 'MPL-2.0',
          url: 'https://design.penpot.app',
          desc: 'Self-hostable UI design; export DTCG JSON into Tokens tab.',
          color: Color(0xFFEC4899),
        ),
        (
          category: 'GenAI & Deep Thinking (Backend Gateway)',
          title: 'ComfyUI (Flux / SDXL / RMBG)',
          badge: 'Self-Hosted',
          url: 'https://github.com/comfyanonymous/ComfyUI',
          desc:
              'Desktop/GPU workflow server for open GenAI art (not inside APK).',
          color: Color(0xFFF59E0B),
        ),
        (
          category: 'GenAI & Deep Thinking (Backend Gateway)',
          title: 'Ollama (DeepSeek / Qwen / Llama)',
          badge: 'Local Server',
          url: 'https://github.com/ollama/ollama',
          desc: 'Open-weights reasoning LLMs run on your PC/cloud via API.',
          color: Color(0xFF14B8A6),
        ),
        (
          category: 'GenAI & Deep Thinking (Backend Gateway)',
          title: 'Model Context Protocol (MCP)',
          badge: 'Servers',
          url: 'https://github.com/modelcontextprotocol/servers',
          desc: 'Official MCP server ecosystem (connect via AntiGem bridge).',
          color: Color(0xFFA855F7),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      key: const ValueKey('open-repos-directory-list'),
      itemCount: _entries.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (_, i) {
        final e = _entries[i];
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF0B142C),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: e.color.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            e.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: e.color.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            e.badge,
                            style: TextStyle(
                              color: e.color,
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      e.desc,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 9.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                borderRadius: BorderRadius.circular(7),
                onTap: () => onOpenUrl(e.url),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: e.color.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: e.color),
                  ),
                  child: const Text(
                    'Open',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9.2,
                      fontWeight: FontWeight.w700,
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
