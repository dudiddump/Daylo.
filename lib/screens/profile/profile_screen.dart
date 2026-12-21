import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import '../shared/project_credit.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../services/user_service.dart';
import '../../services/auth_service.dart';
import 'edit_profile_screen.dart';
import 'account_settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  final Future<Uint8List?> avatarFuture;
  final VoidCallback? onAvatarChanged;
  const ProfileScreen({
    super.key,
    required this.profile,
    required this.avatarFuture,
    this.onAvatarChanged,
  });
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _busy = false;
  void message(String s) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  Future<void> editProfile() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      Uint8List? avatar;
      try {
        avatar = await widget.avatarFuture;
      } catch (_) {
        /* Allow editing metadata even if the photo fails to load. */
      }
      if (!mounted) return;
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) =>
              EditProfileScreen(profile: widget.profile, avatar: avatar),
        ),
      );
      if (!mounted) return;
      if (saved == true) {
        widget.onAvatarChanged?.call();
        message('Profile updated!');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> changeTheme(DayloTheme theme) async {
    if (_busy) return;
    final provider = context.read<ThemeProvider>();
    setState(() => _busy = true);
    try {
      await UserService().updateTheme(theme.name);
      await provider.changeTheme(theme);
    } catch (_) {
      if (mounted) message('Tema gagal disimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> logout() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('See you outside?'),
        content: const Text('Yakin mau log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await AuthService().logout();
    } catch (_) {
      if (mounted) message('Logout gagal.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget themeCard(DayloTheme theme, String title, List<Color> palette) {
    final colors = Theme.of(context).colorScheme;
    final current = context.watch<ThemeProvider>().currentTheme;
    final selected = current == theme;
    final cherry = current == DayloTheme.cherryCrush;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: _busy ? null : () => changeTheme(theme),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected && current != DayloTheme.monochrome ? colors.secondaryContainer : colors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: cherry
                  ? const Color(0xFFD84A73)
                  : selected
                  ? colors.primary
                  : colors.onSurface.withValues(alpha: 0.15),
              width: selected
                  ? 2
                  : cherry
                  ? 1.4
                  : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              ...palette.map(
                (color) => Container(
                  width: 15,
                  height: 15,
                  margin: const EdgeInsets.only(right: 5),
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colors.onSurface.withValues(alpha: 0.12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                color: colors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;
    final p = widget.profile;
    final name = (p['fullName'] ?? p['username'] ?? 'Main Character')
        .toString()
        .trim();
    final rawVibes = p['vibePreferences'];
    final vibes = rawVibes is List
        ? rawVibes.whereType<String>().toList()
        : <String>[];
    final pronouns = p['pronouns'];
    final generation = p['generation'];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 4,
            children: [
              Text(
                'ME / PROFILE',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  letterSpacing: 1,
                  color: colors.primary,
                ),
              ),
              Text(
                'Build ${ProjectCredit.release}',
                style: typography.labelSmall?.copyWith(color: colors.onSurface),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Main Character.', style: typography.headlineLarge),
          const SizedBox(height: 28),
          FutureBuilder<Uint8List?>(
            future: widget.avatarFuture,
            builder: (context, snapshot) {
              final image = snapshot.data;
              return Center(
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: colors.primary,
                  backgroundImage: image == null ? null : MemoryImage(image),
                  child: image == null
                      ? Text(
                          name.isEmpty
                              ? 'D'
                              : name.substring(0, 1).toUpperCase(),
                          style: GoogleFonts.sora(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            color: colors.onPrimary,
                          ),
                        )
                      : null,
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Text(
            name,
            textAlign: TextAlign.center,
            style: typography.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            '@${p['username'] ?? 'username'}',
            textAlign: TextAlign.center,
            style: typography.bodyMedium,
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (pronouns != null &&
                  pronouns != 'Prefer not to say' &&
                  pronouns.toString().isNotEmpty)
                Chip(label: Text(pronouns.toString())),
              if (generation != null) Chip(label: Text(generation.toString())),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: _busy ? null : editProfile,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit Profile'),
          ),
          const SizedBox(height: 30),
          Text('My Vibes', style: typography.headlineSmall),
          const SizedBox(height: 14),
          if (vibes.isEmpty) const Text('Belum pilih vibes.'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: vibes
                .map((v) => Chip(label: Text(dayloVibes[v] ?? v)))
                .toList(),
          ),
          const SizedBox(height: 30),
          Text('Pick Your Era', style: typography.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'Ganti aesthetic kapan aja.',
            style: typography.bodyMedium,
          ),
          const SizedBox(height: 18),
          themeCard(DayloTheme.monochrome, 'Monochrome', const [
            Color(0xFF171717),
            Color(0xFFFFFFFF),
            Color(0xFFF5F1E8),
          ]),
          themeCard(DayloTheme.cherryCrush, 'Cherry Crush', const [
            Color(0xFFD84A73),
            Color(0xFFFFC1D8),
            Color(0xFF9C244B),
          ]),
          themeCard(DayloTheme.afterHours, 'After Hours', const [
            Color(0xFF101626),
            Color(0xFF00BFFF),
            Color(0xFFFF5366),
          ]),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AccountSettingsScreen(),
                    ),
                  ),
            icon: const Icon(Icons.settings_outlined),
            label: const Text('Account Settings'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : logout,
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
          const SizedBox(height: 24),
          const ProjectCredit(),
        ],
      ),
    );
  }
}

