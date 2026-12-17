import '../friends/friend_request_button.dart';
import '../../providers/theme_provider.dart';

import 'package:provider/provider.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/user_service.dart';
import '../../services/gamification_service.dart';
import '../profile/profile_screen.dart';
import '../explore/explore_screen.dart';
import '../quests/quests_screen.dart';
import '../vault/lore_vault_screen.dart';
import '../friends/cast_screen.dart';
import '../recap/day_recap_screen.dart';
import 'plot_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final UserService _userService = UserService();
  int _selectedIndex = 0;
  final Set<int> _visitedTabs = {0};
  // DAYLO_THEME_SYNC
  String? _syncedTheme;
  void _syncTheme(Map<String, dynamic> profile) {
    final raw = profile['theme']?.toString() ?? 'monochrome';
    if (_syncedTheme == raw) return;
    _syncedTheme = raw;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _syncedTheme != raw) return;
      final provider = context.read<ThemeProvider>();
      final target = DayloTheme.values.firstWhere(
        (v) => v.name == raw,
        orElse: () => DayloTheme.monochrome,
      );
      if (provider.currentTheme != target) {
        try {
          await provider.changeTheme(target);
        } catch (e) {
          debugPrint('Theme sync: $e');
        }
      }
    });
  }

  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _profileStream;
  late Future<Uint8List?> _avatarFuture;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _completedStream;
  Timer? _clock;
  int _day = GameStats.dayNumber(DateTime.now());

  @override
  void initState() {
    super.initState();
    _profileStream = _userService.getUserProfile();
    _avatarFuture = _userService.getProfilePicture();
    _completedStream = GamificationService().watchCompletedQuests();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      final nextDay = GameStats.dayNumber(DateTime.now());
      if (mounted && nextDay != _day) setState(() => _day = nextDay);
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  void refreshAvatar() {
    if (mounted) {
      setState(() => _avatarFuture = _userService.getProfilePicture());
    }
  }

  void changeTab(int index) => setState(() {
    _selectedIndex = index;
    _visitedTabs.add(index);
  });

  void openFriends({bool showPlans = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CastScreen(showPlans: showPlans)),
    );
  }

  Widget buildAvatar(Map<String, dynamic> profile) {
    final colors = Theme.of(context).colorScheme;
    final name = (profile['fullName'] ?? profile['username'] ?? 'Daylo')
        .toString()
        .trim();
    final initial = name.isEmpty ? 'D' : name.substring(0, 1).toUpperCase();
    return FutureBuilder<Uint8List?>(
      future: _avatarFuture,
      builder: (context, snapshot) {
        final image = snapshot.data;
        return GestureDetector(
          onTap: () => changeTab(4),
          child: CircleAvatar(
            radius: 19,
            backgroundColor: colors.primary,
            backgroundImage: image == null ? null : MemoryImage(image),
            child: image == null
                ? Text(
                    initial,
                    style: GoogleFonts.sora(
                      fontWeight: FontWeight.w700,
                      color: colors.onPrimary,
                    ),
                  )
                : null,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _profileStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(child: Text('Gagal memuat dashboard.')),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final profile = snapshot.data!.data() ?? <String, dynamic>{};
        _syncTheme(profile);
        final pages = <Widget>[
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _completedStream,
            builder: (context, completed) {
              final stats = completed.hasError || !completed.hasData
                  ? null
                  : GameStats.fromQuests(
                      completed.data!.docs.map((doc) => doc.data()),
                      DateTime.now(),
                    );
              return PlotScreen(
                profile: profile,
                onExplore: () => changeTab(1),
                onQuests: () => changeTab(2),
                onFriends: () => openFriends(showPlans: true),
                stats: stats,
                statsError: completed.hasError,
              );
            },
          ),
          ExploreScreen(profile: profile),
          QuestsScreen(profile: profile),
          const LoreVaultScreen(),
          ProfileScreen(
            profile: profile,
            avatarFuture: _avatarFuture,
            onAvatarChanged: refreshAvatar,
          ),
        ];
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            centerTitle: false,
            title: Text(
              'Daylo.',
              style: GoogleFonts.sora(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -2,
                color: colors.primary,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'DayRecap',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DayRecapScreen()),
                ),
                icon: const Icon(Icons.calendar_today_outlined),
              ),
              const FriendRequestButton(),
              Padding(
                padding: const EdgeInsets.only(left: 4, right: 18),
                child: buildAvatar(profile),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: IndexedStack(
                  index: _selectedIndex,
                  children: List<Widget>.generate(pages.length, (index) {
                    return _visitedTabs.contains(index)
                        ? TickerMode(enabled: index == _selectedIndex, child: pages[index])
                        : const SizedBox.shrink();
                  }),
                ),
              ),
            ),
          ),
          bottomNavigationBar: NavigationBar(
            height: 72,
            selectedIndex: _selectedIndex,
            backgroundColor: colors.surface,
            indicatorColor: colors.primary.withValues(alpha: 0.12),
            onDestinationSelected: changeTab,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'The Plot',
              ),
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore),
                label: 'Outside',
              ),
              NavigationDestination(
                icon: Icon(Icons.checklist_outlined),
                selectedIcon: Icon(Icons.checklist),
                label: 'Quests',
              ),
              NavigationDestination(
                icon: Icon(Icons.photo_library_outlined),
                selectedIcon: Icon(Icons.photo_library),
                label: 'LoreVault',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Me',
              ),
            ],
          ),
        );
      },
    );
  }
}

class FeaturePlaceholder extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool showBackButton;
  const FeaturePlaceholder({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    this.showBackButton = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;
    return Column(
      children: [
        if (showBackButton)
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
            ),
          ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 64, color: colors.primary),
                  const SizedBox(height: 24),
                  Text(
                    title,
                    style: typography.headlineLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    description,
                    style: typography.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Text('Coming soon.', style: typography.bodySmall),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
