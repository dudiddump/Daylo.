import '../friends/friend_request_button.dart';
import '../../providers/theme_provider.dart';

import 'package:provider/provider.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/user_service.dart';
import '../../services/social_service.dart';
import '../../services/offline_plan.dart';
import '../shared/offline_plan_picker.dart';
import '../../services/gamification_service.dart';
import '../../services/quest_service.dart';
import '../profile/profile_screen.dart';
import '../explore/explore_screen.dart';
import '../quests/quests_screen.dart';
import '../vault/lore_vault_screen.dart';
import 'plot_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final UserService _userService = UserService();
  int _selectedIndex = 0;
  int _questRequest = 0;
  bool _openShared = false;
  OfflinePlan _plan = const OfflinePlan();
  bool _planReady = false;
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
  String? _identityKey;
  Future<void> _identityWrites = Future.value();
  int _day = GameStats.dayNumber(DateTime.now());

  @override
  void initState() {
    super.initState();
    _profileStream = _userService.getUserProfile();
    _loadPlan();
    _avatarFuture = _userService.getProfilePicture();
    unawaited(_syncPublicProfile());
    _completedStream = GamificationService().watchCompletedQuests();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      final nextDay = GameStats.dayNumber(DateTime.now());
      if (mounted && (nextDay != _day || _identityKey == null)) {
        setState(() => _day = nextDay);
      }
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  void _syncIdentity(Map<String, dynamic> profile, GameStats stats) {
    final key = '${profile['username']}|${profile['fullName']}|${stats.level}|${stats.count}|${stats.points}|${stats.streak}|${stats.lastActiveDay}';
    if (_identityKey == key) return;
    _identityKey = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _identityKey != key) return;
      _identityWrites = _identityWrites.then((_) async {
        if (!mounted || _identityKey != key) return;
        try {
          await SocialService().syncCastIdentity(profile, stats);
        } catch (e) {
          if (_identityKey == key) _identityKey = null;
          debugPrint('Cast identity sync: ${e.runtimeType}');
        }
      });
    });
  }

  Future<void> _syncPublicProfile() async {
    try {
      await SocialService().refreshDiscoverableProfile();
    } catch (_) {
      // The private profile remains usable offline; retry at the next login.
    }
  }

  Future<void> _loadPlan() async {
    try {
      final plan = await OfflinePlan.load(_userService.uid);
      if (mounted) setState(() { _plan = plan; _planReady = true; });
    } catch (_) {
      if (mounted) setState(() => _planReady = true);
    }
  }

  Future<void> _editPlan() async {
    var draft = _plan;
    final result = await showModalBottomSheet<OfflinePlan>(
      context: context, isScrollControlled: true, useSafeArea: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, update) => Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Offline plan kamu', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 16),
            OfflinePlanPicker(plan: draft, onChanged: (plan) => update(() => draft = plan)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, draft), child: const Text('Save plan')),
          ],
        )),
      )),
    );
    if (result == null || !mounted) return;
    try {
      await result.save(_userService.uid);
      if (mounted) setState(() => _plan = result);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Plan gagal disimpan. Coba lagi.')),
        );
      }
    }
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

  void openQuestSection(bool shared) => setState(() {
    _openShared = shared;
    _questRequest++;
    _selectedIndex = 2;
    _visitedTabs.add(2);
  });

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
        if (!_planReady) return const Scaffold(body: Center(child: CircularProgressIndicator()));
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
              if (stats != null &&
                  !snapshot.data!.metadata.isFromCache && !snapshot.data!.metadata.hasPendingWrites &&
                  !completed.data!.metadata.isFromCache && !completed.data!.metadata.hasPendingWrites) {
                _syncIdentity(profile, stats);
              }
              return PlotScreen(
                profile: profile,
                onExplore: () => changeTab(1),
                onQuests: () => openQuestSection(false),
                onFriends: () => openQuestSection(true),
                stats: stats,
                plan: _plan,
                onEditPlan: _editPlan,
                weeklyCount: stats == null ? null : GameStats.weeklyCount(completed.data!.docs.map((doc) => doc.data()), DateTime.now()),
                statsError: completed.hasError,
                dailyCompleted: completed.data?.docs.any((q) => q.id == 'daily_${QuestService().todayKey}') ?? false,
              );
            },
          ),
          ExploreScreen(profile: profile, plan: _plan),
          QuestsScreen(profile: profile, plan: _plan, sectionRequest: _questRequest, openShared: _openShared),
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
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -2,
                color: colors.primary,
              ),
            ),
            actions: [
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
            height: 66,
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

