import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth/auth_gate.dart';

const String tiktakSupabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://srqiycfoiflhgovzzthc.supabase.co',
);
const String tiktakSupabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_EaNCoFPtF7Z7E26DgieoGw_GONuqfEX',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: tiktakSupabaseUrl,
    publishableKey: tiktakSupabasePublishableKey,
  );
  runApp(const TikTakApp());
}

const Color ink = Color(0xFF08090D);
const Color mint = Color(0xFFB9F5E5);

class TikTakApp extends StatelessWidget {
  const TikTakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TikTak',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: ink,
        colorScheme: ColorScheme.fromSeed(
          seedColor: mint,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const AuthGate(child: TikTakShell()),
    );
  }
}

class TikTakShell extends StatefulWidget {
  const TikTakShell({super.key});

  @override
  State<TikTakShell> createState() => _TikTakShellState();
}

class _TikTakShellState extends State<TikTakShell> {
  int tab = 0;
  bool autoScroll = false;
  bool autoNext = true;
  double blur = 18;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      autoScroll = prefs.getBool('autoScroll') ?? false;
      autoNext = prefs.getBool('autoNext') ?? true;
      blur = prefs.getDouble('glassBlur') ?? 18;
    });
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
    );
    await _loadPreferences();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      TikTakFeed(
        active: tab == 0,
        autoScroll: autoScroll,
        autoNext: autoNext,
        blur: blur,
      ),
      const DiscoverPage(),
      const CreatePage(),
      const SimplePage(
        title: 'Inbox',
        subtitle: 'Messages and notifications will appear here.',
        icon: Icons.chat,
      ),
      ProfilePage(blur: blur, onOpenSettings: _openSettings),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: tab, children: pages),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Glass(
          blur: blur,
          child: NavigationBar(
            backgroundColor: Colors.transparent,
            indicatorColor: mint.withValues(alpha: 0.18),
            elevation: 0,
            selectedIndex: tab,
            onDestinationSelected: (value) => setState(() => tab = value),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                label: 'Discover',
              ),
              NavigationDestination(
                icon: Icon(Icons.add_box_outlined),
                label: 'Create',
              ),
              NavigationDestination(
                icon: Icon(Icons.chat_bubble_outline),
                label: 'Inbox',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                label: 'Profile',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TikTakFeed extends StatefulWidget {
  const TikTakFeed({
    super.key,
    required this.active,
    required this.autoScroll,
    required this.autoNext,
    required this.blur,
  });

  final bool active;
  final bool autoScroll;
  final bool autoNext;
  final double blur;

  @override
  State<TikTakFeed> createState() => _TikTakFeedState();
}

class _TikTakFeedState extends State<TikTakFeed> {
  final PageController _controller = PageController();
  Timer? _timer;
  int _index = 0;
  bool _paused = false;
  final Set<int> _likedVideos = <int>{};
  final Set<int> _savedVideos = <int>{};

  @override
  void initState() {
    super.initState();
    _syncAutoScroll();
  }

  @override
  void didUpdateWidget(covariant TikTakFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active ||
        oldWidget.autoScroll != widget.autoScroll) {
      _syncAutoScroll();
    }
  }

  void _syncAutoScroll() {
    _timer?.cancel();
    if (!widget.active || !widget.autoScroll) return;

    _timer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (!mounted || _paused || !_controller.hasClients) return;
      if (_index >= 4) {
        _controller.jumpToPage(0);
      } else {
        _controller.nextPage(
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _toggleLike(int index) {
    setState(() {
      if (!_likedVideos.add(index)) _likedVideos.remove(index);
    });
  }

  void _toggleSave(int index) {
    setState(() {
      if (!_savedVideos.add(index)) _savedVideos.remove(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_savedVideos.contains(index) ? 'Video disimpan' : 'Dihapus dari tersimpan'),
        duration: const Duration(milliseconds: 900),
      ),
    );
  }

  void _showComments() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF111318),
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 18,
          right: 18,
          top: 8,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 18,
        ),
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.48,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Komentar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 18),
              const Expanded(
                child: Center(
                  child: Text('Belum ada komentar. Jadilah yang pertama.', style: TextStyle(color: Colors.white54)),
                ),
              ),
              Row(
                children: [
                  const Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Tulis komentar...',
                        filled: true,
                        fillColor: Color(0xFF20232B),
                        border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(22)), borderSide: BorderSide.none),
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Komentar akan aktif setelah akun dan backend tersedia.')),
                    ),
                    icon: const Icon(Icons.send_rounded, color: mint),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFeatureMessage(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature akan dihubungkan pada tahap berikutnya.')),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      controller: _controller,
      scrollDirection: Axis.vertical,
      itemCount: 5,
      onPageChanged: (value) => setState(() => _index = value),
      itemBuilder: (context, itemIndex) {
        return Stack(
          fit: StackFit.expand,
          children: [
            VideoTile(
              key: ValueKey<int>(itemIndex),
              index: itemIndex,
              active: widget.active && itemIndex == _index,
              autoNext: widget.autoNext,
              paused: _paused,
              onCompleted: () {
                if (!mounted || !widget.active || !widget.autoNext) return;
                if (_index < 4) {
                  _controller.nextPage(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                  );
                } else {
                  _controller.jumpToPage(0);
                }
              },
            ),
            Positioned(
              top: 54,
              left: 18,
              right: 18,
              child: Row(
                children: [
                  const Text('TikTak', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -0.7)),
                  const Spacer(),
                  Text('Following', style: TextStyle(color: Colors.white.withValues(alpha: 0.62), fontWeight: FontWeight.w600)),
                  const SizedBox(width: 18),
                  const Text('For You', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 14),
                  Icon(Icons.search_rounded, color: Colors.white.withValues(alpha: 0.92)),
                ],
              ),
            ),
            Positioned(
              top: 108,
              right: 16,
              child: Glass(
                blur: widget.blur,
                child: IconButton(
                  onPressed: () {
                    setState(() => _paused = !_paused);
                    _syncAutoScroll();
                  },
                  icon: Icon(
                    _paused ? Icons.play_arrow : Icons.pause,
                    color: mint,
                  ),
                ),
              ),
            ),
            if (widget.autoScroll)
              const Positioned(
                top: 112,
                left: 18,
                child: Glass(
                  blur: 14,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text(
                      'AUTO SCROLL',
                      style: TextStyle(fontSize: 10, letterSpacing: 1.1),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 14,
              bottom: 112,
              child: Column(
                children: [
                  FeedAction(
                    icon: _likedVideos.contains(itemIndex) ? Icons.favorite : Icons.favorite_border,
                    label: _likedVideos.contains(itemIndex) ? 'Liked' : 'Like',
                    onTap: () => _toggleLike(itemIndex),
                  ),
                  const SizedBox(height: 18),
                  FeedAction(
                    icon: Icons.mode_comment_outlined,
                    label: 'Comment',
                    onTap: _showComments,
                  ),
                  const SizedBox(height: 18),
                  FeedAction(
                    icon: _savedVideos.contains(itemIndex) ? Icons.bookmark : Icons.bookmark_border,
                    label: _savedVideos.contains(itemIndex) ? 'Saved' : 'Save',
                    onTap: () => _toggleSave(itemIndex),
                  ),
                  const SizedBox(height: 18),
                  FeedAction(
                    icon: Icons.download_outlined,
                    label: 'Download',
                    onTap: () => _showFeatureMessage('Download video'),
                  ),
                  const SizedBox(height: 18),
                  FeedAction(
                    icon: Icons.share_outlined,
                    label: 'Share',
                    onTap: () => _showFeatureMessage('Bagikan'),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 18,
              right: 82,
              bottom: 116,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '@creator_${itemIndex + 1}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Discover something worth sharing.'),
                  const SizedBox(height: 8),
                  const Text(
                    '♫ Original audio · TikTak',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 96,
              left: 18,
              child: Text(
                '${_index + 1} / 5',
                style: const TextStyle(color: Colors.white54, fontSize: 11),
              ),
            ),
          ],
        );
      },
    );
  }
}

class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});
  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}
class _DiscoverPageState extends State<DiscoverPage> {
  final TextEditingController _search = TextEditingController();
  String _category = 'For you';
  static const List<String> _categories = ['For you', 'Comedy', 'Gaming', 'Music', 'Food', 'Travel', 'Art', 'Sports'];
  static const List<Map<String, String>> _topics = [
    {'title': 'Quick laughs', 'tag': 'Comedy', 'creator': 'TikTak picks', 'symbol': '😂'},
    {'title': 'Game moments', 'tag': 'Gaming', 'creator': 'Community', 'symbol': '🎮'},
    {'title': 'Sounds to know', 'tag': 'Music', 'creator': 'TikTak picks', 'symbol': '♫'},
    {'title': 'Food around us', 'tag': 'Food', 'creator': 'Community', 'symbol': '🍜'},
    {'title': 'Places to explore', 'tag': 'Travel', 'creator': 'TikTak picks', 'symbol': '🌍'},
    {'title': 'Creative corner', 'tag': 'Art', 'creator': 'Community', 'symbol': '🎨'},
    {'title': 'Skill and sport', 'tag': 'Sports', 'creator': 'Community', 'symbol': '⚽'},
    {'title': 'More to discover', 'tag': 'For you', 'creator': 'TikTak picks', 'symbol': '✦'},
  ];
  @override
  void dispose() { _search.dispose(); super.dispose(); }
  void _openTopic(Map<String, String> topic) {
    showModalBottomSheet<void>(
      context: context, backgroundColor: const Color(0xFF14171D), showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(topic['symbol'] ?? '✦', style: const TextStyle(fontSize: 38)),
            const SizedBox(height: 12),
            Text(topic['title'] ?? 'Discover', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('${topic['tag']} · ${topic['creator']}', style: const TextStyle(color: Colors.white60)),
            const SizedBox(height: 14),
            const Text('Ini adalah kategori contoh. Konten kreator dan hasil pencarian langsung akan muncul setelah layanan feed TikTak terhubung.', style: TextStyle(color: Colors.white70, height: 1.45)),
          ]),
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final results = _topics.where((topic) {
      final categoryMatch = _category == 'For you' || topic['tag'] == _category || topic['tag'] == 'For you';
      final queryMatch = query.isEmpty || (topic['title'] ?? '').toLowerCase().contains(query) || (topic['tag'] ?? '').toLowerCase().contains(query);
      return categoryMatch && queryMatch;
    }).toList();
    return SafeArea(
      child: CustomScrollView(slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
          sliver: SliverToBoxAdapter(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Discover', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -1)),
              const SizedBox(height: 5),
              const Text('Temukan topik dan inspirasi baru.', style: TextStyle(color: Colors.white60)),
              const SizedBox(height: 18),
              TextField(
                controller: _search, onChanged: (_) => setState(() {}), textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Cari video atau topik',
                  prefixIcon: const Icon(Icons.search_rounded, color: mint),
                  suffixIcon: _search.text.isEmpty ? null : IconButton(onPressed: () { _search.clear(); setState(() {}); }, icon: const Icon(Icons.close_rounded)),
                  filled: true, fillColor: const Color(0xFF171B22),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(height: 38, child: ListView.separated(
                scrollDirection: Axis.horizontal, itemCount: _categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final value = _categories[index]; final selected = _category == value;
                  return ChoiceChip(
                    label: Text(value), selected: selected, onSelected: (_) => setState(() => _category = value),
                    selectedColor: mint, backgroundColor: const Color(0xFF1A1E26),
                    labelStyle: TextStyle(color: selected ? ink : Colors.white70, fontWeight: selected ? FontWeight.w800 : FontWeight.w600),
                    side: BorderSide(color: selected ? mint : Colors.white12), showCheckmark: false,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  );
                },
              )),
              const SizedBox(height: 22),
              Row(children: [
                const Text('Explore topics', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const Spacer(), Text('${results.length} topics', style: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 11)),
              ]),
              const SizedBox(height: 5),
              const Text('Pilihan kategori · konten contoh', style: TextStyle(color: Colors.white38, fontSize: 11)),
            ]),
          ),
        ),
        if (results.isEmpty)
          const SliverFillRemaining(hasScrollBody: false, child: Center(child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.search_off_rounded, size: 42, color: Colors.white38), SizedBox(height: 12),
              Text('Tidak ada topik yang cocok', style: TextStyle(fontWeight: FontWeight.w700)),
              SizedBox(height: 5), Text('Coba kata kunci atau kategori lain.', style: TextStyle(color: Colors.white54)),
            ]),
          )))
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 112),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.92),
              delegate: SliverChildBuilderDelegate((context, index) {
                final topic = results[index];
                final colors = <List<Color>>[
                  [const Color(0xFF294B48), const Color(0xFF172A32)],
                  [const Color(0xFF44365C), const Color(0xFF211D36)],
                  [const Color(0xFF5A3A35), const Color(0xFF2B2028)],
                  [const Color(0xFF40513A), const Color(0xFF202B26)],
                ];
                final palette = colors[index % colors.length];
                return Material(color: Colors.transparent, child: InkWell(
                  borderRadius: BorderRadius.circular(20), onTap: () => _openTopic(topic),
                  child: Ink(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: palette),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
                    ),
                    child: Stack(children: [
                      Positioned(top: 10, right: 12, child: Text(topic['symbol'] ?? '✦', style: const TextStyle(fontSize: 38))),
                      Positioned(left: 14, right: 12, bottom: 15, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text((topic['tag'] ?? '').toUpperCase(), style: const TextStyle(color: mint, fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 5),
                        Text(topic['title'] ?? '', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, height: 1.1)),
                        const SizedBox(height: 5), Text(topic['creator'] ?? '', style: const TextStyle(color: Colors.white60, fontSize: 10)),
                      ])),
                      const Positioned(top: 12, left: 12, child: Icon(Icons.north_east_rounded, size: 15, color: Colors.white60)),
                    ]),
                  ),
                ));
              }, childCount: results.length),
            ),
          ),
      ]),
    );
  }
}

class CreatePage extends StatefulWidget {
  const CreatePage({super.key});
  @override
  State<CreatePage> createState() => _CreatePageState();
}

class _CreatePageState extends State<CreatePage> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _caption = TextEditingController();
  VideoPlayerController? _preview;
  String? _videoPath;
  bool _busy = false;
  bool _draftSaved = false;
  bool _hasSavedDraft = false;

  @override
  void initState() {
    super.initState();
    _restoreDraft();
  }

  Future<void> _restoreDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('createDraftVideoPath');
    final caption = prefs.getString('createDraftCaption') ?? '';
    if (!mounted || path == null || !File(path).existsSync()) {
      if (path != null) {
        await prefs.remove('createDraftVideoPath');
        await prefs.remove('createDraftCaption');
      }
      return;
    }
    setState(() {
      _hasSavedDraft = true;
    });
    await _loadDraft(path, caption);
  }

  Future<void> _loadDraft(String path, String caption) async {
    if (!File(path).existsSync()) return;
    final old = _preview;
    _preview = null;
    await old?.dispose();
    final controller = VideoPlayerController.file(File(path));
    _preview = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      if (!mounted || _preview != controller) {
        await controller.dispose();
        return;
      }
      setState(() {
        _videoPath = path;
        _caption.text = caption;
        _draftSaved = true;
        _hasSavedDraft = true;
      });
      await controller.pause();
    } catch (_) {
      await controller.dispose();
      if (mounted) {
        setState(() {
          _preview = null;
          _videoPath = null;
          _hasSavedDraft = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Draft ditemukan, tetapi videonya tidak bisa dibuka.')),
        );
      }
    }
  }

  Future<void> _chooseVideo() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final picked = await _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 3));
      if (picked == null) return;
      final directory = await getApplicationDocumentsDirectory();
      final extension = picked.path.toLowerCase().endsWith('.mov') ? '.mov' : '.mp4';
      final target = File('${directory.path}/tiktak_draft_${DateTime.now().millisecondsSinceEpoch}$extension');
      await File(picked.path).copy(target.path);
      final old = _preview;
      _preview = null;
      await old?.dispose();
      final controller = VideoPlayerController.file(target);
      _preview = controller;
      await controller.initialize();
      await controller.setLooping(true);
      if (!mounted || _preview != controller) {
        await controller.dispose();
        return;
      }
      setState(() {
        _videoPath = target.path;
        _draftSaved = false;
        _hasSavedDraft = false;
      });
      await controller.play();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Video tidak bisa dibuka. Coba pilih file lain.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveDraft() async {
    if (_videoPath == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('createDraftVideoPath', _videoPath!);
    await prefs.setString('createDraftCaption', _caption.text.trim());
    if (!mounted) return;
    setState(() {
      _draftSaved = true;
      _hasSavedDraft = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Draft disimpan di perangkat ini. Belum dipublikasikan.')));
  }

  Future<void> _deleteDraft() async {
    final savedPath = _videoPath;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('createDraftVideoPath');
    await prefs.remove('createDraftCaption');
    final old = _preview;
    _preview = null;
    await old?.dispose();
    if (savedPath != null) {
      final file = File(savedPath);
      if (await file.exists()) await file.delete();
    }
    if (!mounted) return;
    setState(() {
      _videoPath = null;
      _caption.clear();
      _draftSaved = false;
      _hasSavedDraft = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Draft lokal dihapus.')));
  }

  void _publishUnavailable() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Publikasi akan aktif setelah akun, server upload, dan moderasi TikTak tersedia. Draft kamu tetap aman di perangkat.')));
  }

  @override
  void dispose() {
    _caption.dispose();
    _preview?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _preview;
    final ready = controller?.value.isInitialized == true;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 116),
        children: [
          const Text('Create', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: -1)),
          const SizedBox(height: 5),
          const Text('Pilih video, siapkan caption, lalu simpan sebagai draft.', style: TextStyle(color: Colors.white60)),
          if (_hasSavedDraft) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: mint.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(14), border: Border.all(color: mint.withValues(alpha: 0.25))),
              child: Row(children: [
                const Icon(Icons.drafts_outlined, color: mint),
                const SizedBox(width: 9),
                const Expanded(child: Text('Draft tersimpan di perangkat ini', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                TextButton(onPressed: _deleteDraft, child: const Text('Hapus', style: TextStyle(color: Colors.redAccent))),
              ]),
            ),
          ],
          const SizedBox(height: 20),
          GestureDetector(
            onTap: ready ? () {
              if (controller!.value.isPlaying) { controller.pause(); } else { controller.play(); }
              setState(() {});
            } : null,
            child: Container(
              height: 390,
              decoration: BoxDecoration(color: const Color(0xFF171B22), borderRadius: BorderRadius.circular(24), border: Border.all(color: Colors.white12)),
              clipBehavior: Clip.antiAlias,
              child: ready
                  ? Stack(fit: StackFit.expand, children: [
                      FittedBox(fit: BoxFit.cover, child: SizedBox(width: controller!.value.size.width, height: controller.value.size.height, child: VideoPlayer(controller))),
                      if (!controller.value.isPlaying) const Center(child: Icon(Icons.play_circle_outline, size: 68, color: Colors.white)),
                      Positioned(left: 12, right: 12, bottom: 12, child: VideoProgressIndicator(controller, allowScrubbing: true, colors: const VideoProgressColors(playedColor: mint, bufferedColor: Colors.white38, backgroundColor: Colors.white24))),
                    ])
                  : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(_busy ? Icons.hourglass_top_rounded : Icons.video_library_outlined, size: 52, color: mint),
                      const SizedBox(height: 14),
                      Text(_busy ? 'Menyiapkan video...' : 'Pilih video dari galeri', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                      const SizedBox(height: 6),
                      const Text('Preview vertikal akan muncul di sini', style: TextStyle(color: Colors.white54, fontSize: 12)),
                    ]),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _busy ? null : _chooseVideo,
            icon: const Icon(Icons.video_library_outlined),
            label: Text(_videoPath == null ? 'Pilih dari galeri' : 'Ganti video'),
            style: OutlinedButton.styleFrom(foregroundColor: mint, side: const BorderSide(color: Colors.white24), padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          ),
          const SizedBox(height: 16),
          const Text('CAPTION', style: TextStyle(fontSize: 11, color: Colors.white54, letterSpacing: 1.2, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          TextField(
            controller: _caption, maxLength: 2200, maxLines: 4,
            onChanged: (_) => setState(() => _draftSaved = false),
            decoration: InputDecoration(hintText: 'Ceritakan video kamu...', filled: true, fillColor: const Color(0xFF171B22), border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: OutlinedButton(
              onPressed: _videoPath == null ? null : _saveDraft,
              style: OutlinedButton.styleFrom(foregroundColor: mint, padding: const EdgeInsets.symmetric(vertical: 15), side: const BorderSide(color: Colors.white24), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: Text(_draftSaved ? 'Draft tersimpan' : 'Simpan draft'),
            )),
            const SizedBox(width: 10),
            Expanded(child: FilledButton(
              onPressed: _videoPath == null ? null : _publishUnavailable,
              style: FilledButton.styleFrom(backgroundColor: mint, foregroundColor: ink, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: const Text('Publish'),
            )),
          ]),
          const SizedBox(height: 12),
          const Text('Draft hanya tersimpan di perangkat ini. Publish belum aktif karena backend upload dan akun belum tersedia.', style: TextStyle(color: Colors.white38, fontSize: 11, height: 1.4)),
        ],
      ),
    );
  }
}

class VideoTile extends StatefulWidget {
  const VideoTile({
    super.key,
    required this.index,
    required this.active,
    required this.autoNext,
    required this.paused,
    required this.onCompleted,
  });

  final int index;
  final bool active;
  final bool autoNext;
  final bool paused;
  final VoidCallback onCompleted;

  @override
  State<VideoTile> createState() => _VideoTileState();
}

class _VideoTileState extends State<VideoTile> {
  static const List<String> _demoVideos = [
    'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4',
    'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyrides.mp4',
    'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
    'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerMeltdowns.mp4',
    'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerMobsterc.mp4',
  ];

  late final VideoPlayerController _video;
  bool _completionSent = false;

  @override
  void initState() {
    super.initState();
    _video = VideoPlayerController.networkUrl(Uri.parse(_demoVideos[widget.index]));
    _video.addListener(_onVideoChanged);
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _video.initialize();
      if (!mounted) return;
      setState(() {});
      if (widget.active) await _video.play();
    } catch (_) {
      if (mounted) setState(() {});
    }
  }

  void _onVideoChanged() {
    if (!mounted || !_video.value.isInitialized) return;
    final value = _video.value;
    if (value.hasError) {
      setState(() {});
      return;
    }
    final ended = value.duration > Duration.zero &&
        value.position >= value.duration &&
        !value.isPlaying;
    if (ended && !_completionSent) {
      _completionSent = true;
      if (widget.autoNext) widget.onCompleted();
    }
  }

  @override
  void didUpdateWidget(covariant VideoTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) {
      if (widget.active) {
        if (_video.value.isInitialized) _video.play();
      } else {
        _video.pause();
      }
    }
    if (oldWidget.autoNext != widget.autoNext && widget.autoNext) {
      _completionSent = false;
    }
    if (oldWidget.paused != widget.paused && _video.value.isInitialized) {
      if (widget.paused) {
        _video.pause();
      } else if (widget.active) {
        _video.play();
      }
    }
  }

  @override
  void dispose() {
    _video.removeListener(_onVideoChanged);
    _video.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_video.value.hasError) {
      return const ColoredBox(
        color: Color(0xFF151820),
        child: Center(
          child: Text(
            'Demo video tidak dapat dimuat. Periksa koneksi internet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }
    if (!_video.value.isInitialized) {
      return const ColoredBox(
        color: Color(0xFF151820),
        child: Center(
          child: CircularProgressIndicator(color: mint),
        ),
      );
    }
    return GestureDetector(
      onTap: () {
        if (_video.value.isPlaying) {
          _video.pause();
        } else if (widget.active) {
          _video.play();
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: _video.value.size.width,
              height: _video.value.size.height,
              child: VideoPlayer(_video),
            ),
          ),
          Positioned(
            left: 16,
            bottom: 88,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Text(
                  'DEMO CLIP · sample video',
                  style: TextStyle(fontSize: 10, letterSpacing: 0.8),
                ),
              ),
            ),
          ),
          if (!_video.value.isPlaying)
            const Center(
              child: Icon(Icons.play_circle_outline, size: 72, color: Colors.white70),
            ),
        ],
      ),
    );
  }
}

class FeedAction extends StatelessWidget {
  const FeedAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Glass(
          blur: 15,
          child: IconButton(
            onPressed: onTap,
            icon: Icon(icon, color: mint),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }
}

class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.blur = 18});

  final Widget child;
  final double blur;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.065),
            border: Border.all(color: Colors.white24),
            borderRadius: BorderRadius.circular(24),
          ),
          child: child,
        ),
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.blur,
    required this.onOpenSettings,
  });

  final double blur;
  final Future<void> Function() onOpenSettings;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ImagePicker _picker = ImagePicker();
  String? _bannerPath;
  String? _bannerType;
  VideoPlayerController? _bannerVideo;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadBanner();
  }

  Future<void> _loadBanner() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('profileBannerPath');
    final type = prefs.getString('profileBannerType');
    if (!mounted || path == null || !File(path).existsSync()) return;
    setState(() {
      _bannerPath = path;
      _bannerType = type;
    });
    if (type == 'video') await _setupBannerVideo(path);
  }

  Future<void> _setupBannerVideo(String path) async {
    final old = _bannerVideo;
    _bannerVideo = null;
    await old?.dispose();
    final controller = VideoPlayerController.file(File(path));
    _bannerVideo = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      if (!mounted || _bannerVideo != controller) {
        await controller.dispose();
        return;
      }
      setState(() {});
      await controller.play();
    } catch (_) {
      if (mounted && _bannerVideo == controller) {
        setState(() {
          _bannerVideo = null;
          _bannerPath = null;
          _bannerType = null;
        });
      }
      await controller.dispose();
    }
  }

  Future<void> _chooseBanner(bool video) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final XFile? picked = video
          ? await _picker.pickVideo(
              source: ImageSource.gallery,
              maxDuration: const Duration(seconds: 30),
            )
          : await _picker.pickImage(
              source: ImageSource.gallery,
              imageQuality: 90,
            );
      if (picked == null) return;

      final directory = await getApplicationDocumentsDirectory();
      final extension = video ? '.mp4' : '.jpg';
      final filename = 'profile_banner_' +
          DateTime.now().millisecondsSinceEpoch.toString() +
          extension;
      final target = File(directory.path + '/' + filename);
      await File(picked.path).copy(target.path);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('profileBannerPath', target.path);
      await prefs.setString('profileBannerType', video ? 'video' : 'image');

      if (!mounted) return;
      setState(() {
        _bannerPath = target.path;
        _bannerType = video ? 'video' : 'image';
      });
      if (video) {
        await _setupBannerVideo(target.path);
      } else {
        final old = _bannerVideo;
        _bannerVideo = null;
        await old?.dispose();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Banner gagal dipasang. Coba file lain.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removeBanner() async {
    final old = _bannerVideo;
    _bannerVideo = null;
    await old?.dispose();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('profileBannerPath');
    await prefs.remove('profileBannerType');
    if (!mounted) return;
    setState(() {
      _bannerPath = null;
      _bannerType = null;
    });
  }

  void _showBannerOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF171A20),
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.image_outlined, color: mint),
              title: const Text('Pilih foto banner'),
              onTap: () {
                Navigator.pop(sheetContext);
                _chooseBanner(false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.video_library_outlined, color: mint),
              title: const Text('Pilih video banner'),
              subtitle: const Text('Maksimal 30 detik · diputar tanpa suara'),
              onTap: () {
                Navigator.pop(sheetContext);
                _chooseBanner(true);
              },
            ),
            if (_bannerPath != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const Text('Hapus banner'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _removeBanner();
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _bannerContent() {
    if (_bannerType == 'video' && _bannerVideo?.value.isInitialized == true) {
      final controller = _bannerVideo!;
      return FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controller.value.size.width,
          height: controller.value.size.height,
          child: VideoPlayer(controller),
        ),
      );
    }
    if (_bannerType == 'image' && _bannerPath != null) {
      return Image.file(
        File(_bannerPath!),
        width: double.infinity,
        height: 170,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _defaultBanner(),
      );
    }
    return _defaultBanner();
  }

  Widget _defaultBanner() {
    return Container(
      height: 170,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF2C4D4A),
            Color(0xFF272C3A),
            Color(0xFF17171F),
          ],
        ),
      ),
      child: const Center(
        child: Icon(Icons.add_photo_alternate_outlined, size: 34, color: Colors.white54),
      ),
    );
  }

  @override
  void dispose() {
    _bannerVideo?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 110),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Profile',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              IconButton(
                onPressed: widget.onOpenSettings,
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 170,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _bannerContent(),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black.withValues(alpha: 0.38)],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Glass(
                      blur: widget.blur,
                      child: IconButton(
                        tooltip: 'Ganti banner',
                        onPressed: _busy ? null : _showBannerOptions,
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.edit_outlined, color: mint),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    bottom: 14,
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF1C2527),
                        border: Border.all(color: Colors.white70, width: 2),
                      ),
                      child: const Icon(Icons.person, size: 42, color: Colors.white70),
                    ),
                  ),
                  if (_bannerType == 'video')
                    const Positioned(
                      right: 14,
                      bottom: 14,
                      child: Icon(Icons.play_circle_outline, color: Colors.white70),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Center(
            child: Text(
              '@yourusername',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              '0 followers · 0 following',
              style: TextStyle(color: Colors.white60),
            ),
          ),
          const SizedBox(height: 20),
          Glass(
            blur: widget.blur,
            child: ListTile(
              leading: const Icon(Icons.tune, color: mint),
              title: const Text('Customize profile'),
              subtitle: const Text('Banner, avatar, and profile details'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showBannerOptions,
            ),
          ),
        ],
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool autoScroll = false;
  bool autoNext = true;
  double blur = 18;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      autoScroll = prefs.getBool('autoScroll') ?? false;
      autoNext = prefs.getBool('autoNext') ?? true;
      blur = prefs.getDouble('glassBlur') ?? 18;
    });
  }

  Future<void> _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'VIDEO FEED',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.3,
              color: Colors.white54,
              fontWeight: FontWeight.w700,
            ),
          ),
          SwitchListTile(
            title: const Text('Auto Next'),
            subtitle: const Text('Advance when a video finishes'),
            value: autoNext,
            onChanged: (value) {
              setState(() => autoNext = value);
              _saveBool('autoNext', value);
            },
          ),
          SwitchListTile(
            title: const Text('Auto Scroll'),
            subtitle: const Text('Move to the next item every 12 seconds'),
            value: autoScroll,
            onChanged: (value) {
              setState(() => autoScroll = value);
              _saveBool('autoScroll', value);
            },
          ),
          const Divider(height: 28),
          const Text(
            'LIQUID GLASS',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.3,
              color: Colors.white54,
              fontWeight: FontWeight.w700,
            ),
          ),
          ListTile(
            title: const Text('Blur intensity'),
            subtitle: Slider(
              value: blur,
              min: 0,
              max: 32,
              onChanged: (value) async {
                setState(() => blur = value);
                final prefs = await SharedPreferences.getInstance();
                await prefs.setDouble('glassBlur', value);
              },
            ),
            trailing: Text('${blur.round()}'),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text(
              'TikTak 0.1.0 · UI prototype',
              style: TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class SimplePage extends StatelessWidget {
  const SimplePage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 56, color: mint),
              const SizedBox(height: 18),
              Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
