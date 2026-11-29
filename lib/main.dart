import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const TikTakApp());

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
      home: const TikTakShell(),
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
      const SimplePage(
        title: 'Discover',
        subtitle: 'Explore creators and videos worldwide.',
        icon: Icons.explore,
      ),
      const SimplePage(
        title: 'Create',
        subtitle: 'Record or select a video to create.',
        icon: Icons.add_a_photo,
      ),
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
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF29313B), Color(0xFF111217), ink],
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.play_circle_outline,
                  size: 76,
                  color: Colors.white54,
                ),
              ),
            ),
            Positioned(
              top: 58,
              left: 20,
              child: Text(
                'TikTak',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            Positioned(
              top: 60,
              right: 20,
              child: Icon(Icons.search, color: Colors.white.withValues(alpha: 0.9)),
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
                    icon: Icons.favorite_border,
                    label: 'Like',
                    onTap: () => _showFeatureMessage('Like'),
                  ),
                  const SizedBox(height: 18),
                  FeedAction(
                    icon: Icons.mode_comment_outlined,
                    label: 'Comment',
                    onTap: () => _showFeatureMessage('Komentar'),
                  ),
                  const SizedBox(height: 18),
                  FeedAction(
                    icon: Icons.bookmark_border,
                    label: 'Save',
                    onTap: () => _showFeatureMessage('Simpan'),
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
                  const Text('Your next favorite moment starts here ✨'),
                  const SizedBox(height: 8),
                  const Text(
                    '♫ Original sound · TikTak',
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

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.blur,
    required this.onOpenSettings,
  });

  final double blur;
  final Future<void> Function() onOpenSettings;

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
                onPressed: onOpenSettings,
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Container(
                  height: 150,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF2C4D4A),
                        Color(0xFF272C3A),
                        Color(0xFF17171F),
                      ],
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
                      border: Border.all(color: Colors.white54, width: 2),
                    ),
                    child: const Icon(Icons.person, size: 42, color: Colors.white70),
                  ),
                ),
              ],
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
            blur: blur,
            child: const ListTile(
              leading: Icon(Icons.tune, color: mint),
              title: Text('Customize profile'),
              subtitle: Text('Banner, avatar, and profile details'),
              trailing: Icon(Icons.chevron_right),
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
