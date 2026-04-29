import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../symptom_input/symptom_input_screen.dart';

const _kBg = Color(0xFF080C14);
const _kSurface = Color(0xFF0F1520);
const _kCard = Color(0xFF141C2A);
const _kBorder = Color(0xFF1E2D45);
const _kAccent = Color(0xFF4FC3F7);
const _kText = Color(0xFFE8F4FD);
const _kSubtext = Color(0xFF7B9BB8);

class AnatomyExplorerScreen extends StatefulWidget {
  const AnatomyExplorerScreen({super.key});
  @override
  State<AnatomyExplorerScreen> createState() => _AnatomyExplorerScreenState();
}

class _AnatomyExplorerScreenState extends State<AnatomyExplorerScreen> {
  // ── NULLABLE — never late, never crashes before async init ────────────────
  WebViewController? _wvc;
  bool _loading = true;
  String? _selectedPart;
  List<String> _selectedSymptoms = [];
  final _searchCtrl = TextEditingController();

  final Map<String, bool> _systems = {
    'skeleton': true,
    'organs': true,
    'muscles': true,
    'arteries': true,
    'veins': true,
  };

  final Map<String, Map<String, dynamic>> _systemMeta = {
    'skeleton': {
      'label': 'Skeletal',
      'color': const Color(0xFFD4C5A0),
      'icon': Icons.accessibility_new_rounded,
    },
    'organs': {
      'label': 'Organs',
      'color': const Color(0xFFF4A261),
      'icon': Icons.favorite_rounded,
    },
    'muscles': {
      'label': 'Muscles',
      'color': const Color(0xFFE05C5C),
      'icon': Icons.fitness_center_rounded,
    },
    'arteries': {
      'label': 'Arteries',
      'color': const Color(0xFFEE3333),
      'icon': Icons.water_drop_rounded,
    },
    'veins': {
      'label': 'Veins',
      'color': const Color(0xFF4A69BD),
      'icon': Icons.water_drop_outlined,
    },
  };

  @override
  void initState() {
    super.initState();
    // Synchronous init — build() can never see an uninitialized controller
    _wvc = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(_kBg)
      ..addJavaScriptChannel('AnatomyChannel', onMessageReceived: _onMsg)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
        ),
      );
    _loadHtml();
  }

  Future<void> _loadHtml() async {
    final html = await rootBundle.loadString('assets/web/anatomy_viewer.html');
    // Embed body.gif as base64 so WebView data URI can display it
    try {
      final gifBytes = await rootBundle.load('assets/svg/body.gif');
      final gifB64 = base64Encode(gifBytes.buffer.asUint8List());
      final gifUri = 'data:image/gif;base64,$gifB64';
      final patched = html.replaceAll('../svg/body.gif', gifUri);
      _wvc?.loadRequest(
        Uri.dataFromString(patched, mimeType: 'text/html', encoding: utf8),
      );
    } catch (_) {
      // gif not found — load HTML as-is with fallback SVG
      _wvc?.loadRequest(
        Uri.dataFromString(html, mimeType: 'text/html', encoding: utf8),
      );
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onMsg(JavaScriptMessage msg) {
    try {
      final data = jsonDecode(msg.message) as Map<String, dynamic>;
      final type = data['type'] as String?;
      if (type == 'select') {
        setState(() {
          _selectedPart = data['id'] as String?;
          _selectedSymptoms = List<String>.from(data['syms'] ?? []);
        });
      } else if (type == 'assess') {
        _goToAssessment(List<String>.from(data['syms'] ?? []));
      } else if (type == 'back') {
        Navigator.pop(context);
      }
    } catch (_) {}
  }

  void _goToAssessment(List<String> syms) {
    HapticFeedback.mediumImpact();
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, a, __) =>
            SymptomInputScreen(muscleIds: const {}, prefilledSymptoms: syms),
        transitionsBuilder: (_, anim, __, child) => SlideTransition(
          position: Tween(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    );
  }

  void _js(String code) => _wvc?.runJavaScript(code);
  void _toggleSystem(String id) {
    setState(() => _systems[id] = !(_systems[id] ?? true));
    _js("toggleSys('$id')");
  }

  void _setView(String v) => _js("setView('$v',null)");
  void _search(String q) => _js("searchPart('${q.replaceAll("'", "\\'")}')");

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Stack(
          children: [
            // Only render WebViewWidget once controller exists (always true after initState)
            if (_wvc != null) WebViewWidget(controller: _wvc!),

            // Loading overlay
            if (_loading)
              Container(
                color: _kBg,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 48,
                        height: 48,
                        child: CircularProgressIndicator(
                          color: _kAccent,
                          strokeWidth: 2.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Loading Anatomy Viewer',
                        style: TextStyle(
                          color: _kAccent,
                          fontSize: 14,
                          letterSpacing: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            if (!_loading) _topBar(),
            if (!_loading) _bottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _topBar() => Positioned(
    top: 0,
    left: 0,
    right: 0,
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_kBg, _kBg.withValues(alpha: 0.0)],
        ),
      ),
      child: Row(
        children: [
          _iconBtn(
            Icons.arrow_back_ios_new_rounded,
            () => Navigator.pop(context),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: _kCard.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kBorder),
              ),
              child: TextField(
                controller: _searchCtrl,
                style: const TextStyle(color: _kText, fontSize: 13),
                decoration: const InputDecoration(
                  hintText: 'Search body parts, symptoms...',
                  hintStyle: TextStyle(color: _kSubtext, fontSize: 13),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: _kSubtext,
                    size: 18,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
                onChanged: _search,
              ),
            ),
          ),
          const SizedBox(width: 8),
          _iconBtn(Icons.tune_rounded, _showSystemsSheet),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms),
  );

  Widget _iconBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: _kCard.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Icon(icon, color: _kSubtext, size: 18),
    ),
  );

  Widget _bottomBar() => Positioned(
    bottom: 0,
    left: 0,
    right: 0,
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [_kBg, _kBg.withValues(alpha: 0.0)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _viewRow(),
          const SizedBox(height: 8),
          if (_selectedPart != null) _selectedCard(),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms),
  );

  Widget _viewRow() {
    final views = [
      ('Front', 'front', Icons.face_rounded),
      ('Back', 'back', Icons.face_retouching_natural_rounded),
      ('Left', 'left', Icons.chevron_left_rounded),
      ('Right', 'right', Icons.chevron_right_rounded),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: views
            .map(
              (v) => GestureDetector(
                onTap: () => _setView(v.$2),
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _kCard.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _kBorder),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(v.$3, size: 13, color: _kAccent),
                      const SizedBox(width: 5),
                      Text(
                        v.$1,
                        style: const TextStyle(
                          color: _kText,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _selectedCard() {
    final name = _selectedPart!
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _kCard.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kAccent.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(color: _kAccent.withValues(alpha: 0.1), blurRadius: 16),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_rounded, color: _kAccent, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    color: _kText,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedPart = null;
                    _selectedSymptoms = [];
                  });
                  _js("closeCard()");
                },
                child: const Icon(
                  Icons.close_rounded,
                  color: _kSubtext,
                  size: 16,
                ),
              ),
            ],
          ),
          if (_selectedSymptoms.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 5,
              runSpacing: 4,
              children: _selectedSymptoms
                  .map(
                    (s) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _kAccent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _kAccent.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        s,
                        style: const TextStyle(color: _kAccent, fontSize: 11),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                onPressed: () => _goToAssessment(_selectedSymptoms),
                icon: const Icon(Icons.analytics_rounded, size: 16),
                label: const Text(
                  'Assess These Symptoms',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1565C0),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.2);
  }

  void _showSystemsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _kCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: _kBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Body Systems',
                style: TextStyle(
                  color: _kText,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 16),
              ..._systemMeta.entries.map((e) {
                final id = e.key;
                final meta = e.value;
                final on = _systems[id] ?? true;
                return GestureDetector(
                  onTap: () {
                    setS(() {});
                    _toggleSystem(id);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: on
                          ? (meta['color'] as Color).withValues(alpha: 0.08)
                          : _kSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: on
                            ? (meta['color'] as Color).withValues(alpha: 0.3)
                            : _kBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          meta['icon'] as IconData,
                          color: on ? meta['color'] as Color : _kSubtext,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            meta['label'] as String,
                            style: TextStyle(
                              color: on ? _kText : _kSubtext,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 44,
                          height: 24,
                          decoration: BoxDecoration(
                            color: on ? _kAccent : _kBorder,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: AnimatedAlign(
                            duration: const Duration(milliseconds: 200),
                            alignment: on
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              width: 18,
                              height: 18,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}
