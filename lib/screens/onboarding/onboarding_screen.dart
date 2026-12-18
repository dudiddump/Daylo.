import '../../core/theme/cherry_outline.dart';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';

import '../../providers/theme_provider.dart';
import '../../services/onboarding_service.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../../services/offline_plan.dart';
import '../shared/offline_plan_picker.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final OnboardingService _onboardingService = OnboardingService();

  final AuthService _authService = AuthService();

  final ImagePicker _imagePicker = ImagePicker();

  final _nameController = TextEditingController();
  final _customPronounsController = TextEditingController();
  final _customGenderController = TextEditingController();

  final _profileFormKey = GlobalKey<FormState>();

  int _step = 0;
  OfflinePlan _plan = const OfflinePlan();

  bool _isLoading = false;

  DateTime? _birthday;

  String? _pronouns;
  String? _gender;

  Uint8List? _profileImage;

  final Set<String> _selectedVibes = {};

  final List<String> _titles = [
    'Meet the Main Character.',
    'Pick Your Era.',
    'Vibe Check.',
    'Your offline era.',
  ];

  final List<String> _subtitles = [
    'Every good story starts with you.',
    'New era, new aesthetic. Which one is you?',
    'Tell us what makes you wanna go outside.',
    'Make a little room for life beyond the screen.',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _customPronounsController.dispose();
    _customGenderController.dispose();

    super.dispose();
  }

  // MESSAGE

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // PROFILE PICTURE

  Future<void> pickProfilePicture() async {
    if (_isLoading) return;

    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 70,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      if (bytes.length > 512 * 1024) {
        showMessage('Fotonya terlalu besar. Pilih foto lain ya.');

        return;
      }

      setState(() {
        _profileImage = bytes;
      });
    } catch (_) {
      if (!mounted) return;

      showMessage('Gagal mengambil foto.');
    }
  }

  Future<void> saveProfilePicture() async {
    if (_profileImage != null) {
      await UserService().setProfilePicture(_profileImage);
    }
  }

  // BIRTHDAY PICKER

  Future<void> pickBirthday() async {
    if (_isLoading) return;

    final now = DateTime.now();

    final selected = await showDatePicker(
      context: context,

      initialDate: _birthday ?? DateTime(now.year - 20, now.month, 1),

      firstDate: DateTime(1900),

      lastDate: now,

      helpText: "When's your birthday?",
    );

    if (selected == null || !mounted) return;

    setState(() {
      _birthday = selected;
    });
  }

  String formatBirthday(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} '
        '${months[date.month - 1]} '
        '${date.year}';
  }

  // NAVIGATION

  Future<void> nextStep() async {
    if (_isLoading) return;

    if (_step == 0) {
      final valid = _profileFormKey.currentState?.validate() ?? false;

      if (!valid) return;
    }

    if (_step == 2 && _selectedVibes.isEmpty) {
      showMessage('Pilih minimal satu vibe!');
      return;
    }

    FocusScope.of(context).unfocus();

    if (_step < 3) {
      setState(() {
        _step++;
      });

      return;
    }

    await finishOnboarding();
  }

  void previousStep() {
    if (_step > 0 && !_isLoading) {
      FocusScope.of(context).unfocus();

      setState(() {
        _step--;
      });
    }
  }

  // COMPLETE ONBOARDING

  Future<void> finishOnboarding() async {
    final selectedTheme = context.read<ThemeProvider>().currentTheme;

    final selectedPronouns = _pronouns == 'Other'
        ? _customPronounsController.text.trim()
        : _pronouns;

    final selectedGender = _gender == 'Other'
        ? _customGenderController.text.trim()
        : _gender;

    setState(() {
      _isLoading = true;
    });

    try {
      await saveProfilePicture();
      final user = _authService.currentUser;
      if (user == null) throw StateError('Sign in again.');
      await _plan.save(user.uid);

      await _onboardingService.completeOnboarding(
        fullName: _nameController.text.trim(),
        birthday: _birthday,
        pronouns: selectedPronouns,
        gender: selectedGender,
        theme: selectedTheme.name,
        vibes: _selectedVibes.toList(),
      );

      // AuthGate automatically opens HomeScreen
      // when onboardingCompleted becomes true.
    } catch (e) {
      debugPrint('Onboarding error: $e');

      if (!mounted) return;

      showMessage('Gagal menyimpan profil. Coba lagi ya.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // PROGRESS BAR

  Widget buildProgress() {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: List.generate(4, (index) {
        return Expanded(
          child: Container(
            height: 5,

            margin: EdgeInsets.only(right: index == 3 ? 0 : 6),

            decoration: BoxDecoration(
              color: index <= _step
                  ? colors.primary
                  : colors.onSurface.withValues(alpha: 0.12),

              borderRadius: BorderRadius.circular(20),
            ),
          ),
        );
      }),
    );
  }

  // FIELD LABEL

  Widget buildLabel(String label) {
    final typography = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),

      child: Text(
        label,

        style: typography.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  // PROFILE AVATAR

  Widget buildAvatar() {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: pickProfilePicture,

            child: Stack(
              children: [
                CircleAvatar(
                  radius: 48,

                  backgroundColor: colors.primary.withValues(alpha: 0.1),

                  backgroundImage: _profileImage == null
                      ? null
                      : MemoryImage(_profileImage!),

                  child: _profileImage == null
                      ? Icon(
                          Icons.person_outline,
                          size: 42,
                          color: colors.primary,
                        )
                      : null,
                ),

                Positioned(
                  right: 0,
                  bottom: 0,

                  child: Container(
                    width: 32,
                    height: 32,

                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,

                      border: Border.all(color: colors.surface, width: 2),
                    ),

                    child: Icon(
                      Icons.camera_alt_outlined,
                      size: 16,
                      color: colors.onPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Text('Add profile picture (optional)', style: typography.bodySmall),

          if (_profileImage != null)
            TextButton(
              onPressed: () {
                setState(() {
                  _profileImage = null;
                });
              },

              child: const Text('Remove photo'),
            ),
        ],
      ),
    );
  }

  // SELECTION CHIPS

  Widget buildChoices({
    required List<String> choices,
    required String? selected,
    required ValueChanged<String?> onChanged,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 8,
      runSpacing: 8,

      children: choices.map((choice) {
        final isSelected = selected == choice;

        return ChoiceChip(
          label: Text(choice),

          selected: isSelected,

          showCheckmark: false,

          backgroundColor: colors.surface,

          selectedColor: colors.primary,

          labelStyle: TextStyle(
            color: isSelected ? colors.onPrimary : colors.onSurface,

            fontWeight: FontWeight.w500,
          ),

          side: BorderSide(
            color: isSelected
                ? colors.primary
                : colors.onSurface.withValues(alpha: 0.15),
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),

          onSelected: _isLoading
              ? null
              : (value) {
                  onChanged(value ? choice : null);
                },
        );
      }).toList(),
    );
  }

  // STEP 1: MEET THE MAIN CHARACTER

  Widget buildProfileStep() {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    final username = _authService.currentUser?.displayName ?? 'username';

    final generation = _onboardingService.detectGeneration(_birthday);

    return Form(
      key: _profileFormKey,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,

        children: [
          buildAvatar(),

          const SizedBox(height: 28),

          // NAME
          buildLabel('Your name *'),

          TextFormField(
            controller: _nameController,

            textCapitalization: TextCapitalization.words,

            maxLength: 60,

            decoration: const InputDecoration(
              hintText: 'What should we call you?',
              prefixIcon: Icon(Icons.badge_outlined),
              counterText: '',
            ),

            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Nama kamu masih kosong nih.';
              }

              if (value.trim().length < 2) {
                return 'Minimal 2 karakter ya.';
              }

              return null;
            },
          ),

          const SizedBox(height: 22),

          // USERNAME
          buildLabel('Username'),

          Container(
            padding: const EdgeInsets.all(16),

            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
            ),

            child: Row(
              children: [
                Icon(Icons.alternate_email, size: 20, color: colors.primary),

                const SizedBox(width: 12),

                Expanded(child: Text(username, style: typography.bodyMedium)),

                const Icon(Icons.lock_outline, size: 16),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // BIRTHDAY
          buildLabel('Birthday (optional)'),

          InkWell(
            onTap: pickBirthday,

            borderRadius: BorderRadius.circular(16),

            child: Container(
              padding: const EdgeInsets.all(16),

              decoration: BoxDecoration(
                color: colors.surface,

                borderRadius: BorderRadius.circular(16),
              ),

              child: Row(
                children: [
                  Icon(Icons.cake_outlined, size: 20, color: colors.primary),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Text(
                      _birthday == null
                          ? "When's your birthday?"
                          : formatBirthday(_birthday!),

                      style: typography.bodyMedium,
                    ),
                  ),

                  if (_birthday != null)
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _birthday = null;
                        });
                      },

                      icon: const Icon(Icons.close, size: 18),
                    )
                  else
                    const Icon(Icons.calendar_month_outlined, size: 20),
                ],
              ),
            ),
          ),

          if (generation != null) ...[
            const SizedBox(height: 10),

            Align(
              alignment: Alignment.centerLeft,

              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),

                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.1),

                  borderRadius: BorderRadius.circular(30),
                ),

                child: Text(
                  '$generation energy!',
                  style: typography.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.primary,
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 24),

          // PRONOUNS
          buildLabel('Pronouns (optional)'),

          buildChoices(
            choices: const [
              'She/her',
              'He/him',
              'They/them',
              'She/they',
              'He/they',
              'Other',
              'Prefer not to say',
            ],

            selected: _pronouns,

            onChanged: (value) {
              setState(() {
                _pronouns = value;
              });
            },
          ),

          if (_pronouns == 'Other') ...[
            const SizedBox(height: 12),

            TextFormField(
              controller: _customPronounsController,

              maxLength: 40,

              decoration: const InputDecoration(
                hintText: 'Your pronouns',
                counterText: '',
              ),

              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Isi pronouns kamu ya.';
                }

                return null;
              },
            ),
          ],

          const SizedBox(height: 24),

          // GENDER
          buildLabel('Gender (optional)'),

          buildChoices(
            choices: const [
              'Woman',
              'Man',
              'Non-binary',
              'Other',
              'Prefer not to say',
            ],

            selected: _gender,

            onChanged: (value) {
              setState(() {
                _gender = value;
              });
            },
          ),

          if (_gender == 'Other') ...[
            const SizedBox(height: 12),

            TextFormField(
              controller: _customGenderController,

              maxLength: 40,

              decoration: const InputDecoration(
                hintText: 'Your gender',
                counterText: '',
              ),

              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Isi pilihan kamu ya.';
                }

                return null;
              },
            ),
          ],

          const SizedBox(height: 24),

          // PRIVACY INFORMATION
          Container(
            padding: const EdgeInsets.all(16),

            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.06),

              borderRadius: BorderRadius.circular(16),
            ),

            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Icon(Icons.shield_outlined, color: colors.primary, size: 22),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    'Your birthday and gender are '
                    'private. Optional details help '
                    'personalize your adventures. '
                    'You can skip them.',

                    style: typography.bodySmall?.copyWith(height: 1.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // THEME CARD

  Widget buildThemeCard({
    required DayloTheme theme,
    required String title,
    required String description,
    required List<Color> palette,
    required IconData icon,
  }) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    final provider = context.watch<ThemeProvider>();

    final isSelected = provider.currentTheme == theme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),

      child: InkWell(
        borderRadius: BorderRadius.circular(20),

        onTap: _isLoading
            ? null
            : () async {
                try {
                  await provider.changeTheme(theme);
                } catch (_) {
                  if (!mounted) return;

                  showMessage('Tema gagal disimpan.');
                }
              },

        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),

          padding: const EdgeInsets.all(18),

          decoration: BoxDecoration(
            color: colors.surface,

            borderRadius: BorderRadius.circular(20),

            border: dayloOutlinedCard(
              context,
              color: isSelected
                  ? colors.primary
                  : colors.onSurface.withValues(alpha: 0.15),

              width: isSelected ? 2 : 1,
            ),
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  Icon(icon, color: colors.primary, size: 26),

                  const SizedBox(width: 12),

                  Expanded(child: Text(title, style: typography.titleLarge)),

                  Icon(
                    isSelected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,

                    color: colors.primary,
                  ),
                ],
              ),

              const SizedBox(height: 8),

              Text(description, style: typography.bodySmall),

              const SizedBox(height: 16),

              ClipRRect(
                borderRadius: BorderRadius.circular(8),

                child: Row(
                  children: palette.map((color) {
                    return Expanded(child: Container(height: 30, color: color));
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // STEP 2: PICK YOUR ERA

  Widget buildThemeStep() {
    return Column(
      children: [
        buildThemeCard(
          theme: DayloTheme.monochrome,

          title: 'Monochrome',

          description: 'Clean, minimal, effortlessly cool.',

          icon: Icons.contrast,

          palette: const [
            Color(0xFF171717),
            Color(0xFFFFFFFF),
            Color(0xFFF5F1E8),
            Color(0xFFE2DBCF),
            Color(0xFFCFC8BE),
          ],
        ),

        buildThemeCard(
          theme: DayloTheme.cherryCrush,

          title: 'Cherry Crush',

          description: 'Sweet, bold, and a little extra.',

          icon: Icons.favorite_outline,

          palette: const [
            Color(0xFFD84A73),
            Color(0xFFFFC1D8),
            Color(0xFFF04B91),
            Color(0xFFFFE8F0),
            Color(0xFF9C244B),
          ],
        ),

        buildThemeCard(
          theme: DayloTheme.afterHours,

          title: 'After Hours',

          description: 'Dark mode with main character energy.',

          icon: Icons.dark_mode_outlined,

          palette: const [
            Color(0xFF08090D),
            Color(0xFF00BFFF),
            Color(0xFFA78BFA),
            Color(0xFF101626),
            Color(0xFFEAFBFF),
          ],
        ),
      ],
    );
  }

  // VIBE CARD

  Widget buildVibeCard({
    required String value,
    required String title,
    required IconData icon,
  }) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    final isSelected = _selectedVibes.contains(value);

    return InkWell(
      borderRadius: BorderRadius.circular(18),

      onTap: _isLoading
          ? null
          : () {
              setState(() {
                if (isSelected) {
                  _selectedVibes.remove(value);
                } else {
                  _selectedVibes.add(value);
                }
              });
            },

      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),

        padding: const EdgeInsets.all(10),

        decoration: BoxDecoration(
          color: isSelected
              ? colors.primary.withValues(alpha: 0.12)
              : colors.surface,

          borderRadius: BorderRadius.circular(18),

          border: dayloOutlinedCard(
            context,
            color: isSelected
                ? colors.primary
                : colors.onSurface.withValues(alpha: 0.15),

            width: isSelected ? 2 : 1,
          ),
        ),

        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,

              child: Icon(
                isSelected ? Icons.check_circle : Icons.radio_button_unchecked,

                color: colors.primary,
                size: 16,
              ),
            ),

            const Spacer(),

            Icon(icon, color: colors.primary, size: 28),

            const SizedBox(height: 8),

            Text(
              title,
              textAlign: TextAlign.center,

              style: typography.bodySmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),

            const Spacer(),
          ],
        ),
      ),
    );
  }

  // STEP 3: VIBE CHECK

  Widget buildVibeStep() {
    final typography = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(
          '${_selectedVibes.length} vibes selected',
          style: typography.bodyMedium,
        ),

        const SizedBox(height: 6),

        Text(
          'Pick at least one. You can change it later.',
          style: typography.bodySmall,
        ),

        const SizedBox(height: 18),

        LayoutBuilder(
          builder: (context, constraints) {
            return GridView.count(
              crossAxisCount: constraints.maxWidth >= 310 ? 3 : 2,

              crossAxisSpacing: 10,
              mainAxisSpacing: 10,

              mainAxisExtent: 132,

              shrinkWrap: true,

              physics: const NeverScrollableScrollPhysics(),

              children: [
                buildVibeCard(
                  value: 'nature',
                  title: 'Nature & Outdoor',
                  icon: Icons.park_outlined,
                ),

                buildVibeCard(
                  value: 'food',
                  title: 'Food & Culinary',
                  icon: Icons.restaurant_outlined,
                ),

                buildVibeCard(
                  value: 'art',
                  title: 'Art & Culture',
                  icon: Icons.palette_outlined,
                ),

                buildVibeCard(
                  value: 'sports',
                  title: 'Sports & Fitness',
                  icon: Icons.fitness_center,
                ),

                buildVibeCard(
                  value: 'wellness',
                  title: 'Wellness & Relaxation',
                  icon: Icons.spa_outlined,
                ),

                buildVibeCard(
                  value: 'creative',
                  title: 'Creative & Hobby',
                  icon: Icons.brush_outlined,
                ),

                buildVibeCard(
                  value: 'entertainment',
                  title: 'Entertainment',
                  icon: Icons.movie_outlined,
                ),

                buildVibeCard(
                  value: 'shopping',
                  title: 'Shopping & Lifestyle',
                  icon: Icons.shopping_bag_outlined,
                ),

                buildVibeCard(
                  value: 'travel',
                  title: 'Travel & Exploration',
                  icon: Icons.explore_outlined,
                ),

                buildVibeCard(
                  value: 'learning',
                  title: 'Learning & Growth',
                  icon: Icons.menu_book,
                ),

                buildVibeCard(
                  value: 'social',
                  title: 'Social & Community',
                  icon: Icons.people_outline,
                ),

                buildVibeCard(
                  value: 'photography',
                  title: 'Photography',
                  icon: Icons.camera_alt_outlined,
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  // CURRENT STEP

  Widget buildCurrentStep() {
    switch (_step) {
      case 0:
        return buildProfileStep();

      case 1:
        return buildThemeStep();

      case 2:
        return buildVibeStep();

      case 3:
        return OfflinePlanPicker(plan: _plan, onChanged: (plan) => setState(() => _plan = plan));

      default:
        return const SizedBox.shrink();
    }
  }

  // MAIN UI

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),

            child: Column(
              children: [
                // HEADER

                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),

                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: _step > 0 && !_isLoading
                                ? previousStep
                                : null,

                            icon: const Icon(Icons.arrow_back),
                          ),

                          const Spacer(),

                          Text(
                            'Daylo.',

                            style: GoogleFonts.sora(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -2,
                              color: colors.primary,
                            ),
                          ),

                          const Spacer(),

                          IconButton(
                            tooltip: 'Log out',

                            onPressed: _isLoading
                                ? null
                                : () async {
                                    try {
                                      await _authService.logout();
                                    } catch (_) {
                                      if (!mounted) {
                                        return;
                                      }

                                      showMessage('Logout gagal.');
                                    }
                                  },

                            icon: const Icon(Icons.logout),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      buildProgress(),
                    ],
                  ),
                ),

                // CONTENT
                Expanded(
                  child: SingleChildScrollView(
                    key: ValueKey(_step),

                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),

                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,

                      children: [
                        Text(
                          'STEP ${_step + 1} OF 4',

                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: colors.primary,
                            letterSpacing: 1,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          _titles[_step],

                          style: typography.headlineLarge?.copyWith(
                            height: 1.2,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          _subtitles[_step],

                          style: typography.bodyMedium?.copyWith(height: 1.6),
                        ),

                        const SizedBox(height: 28),

                        buildCurrentStep(),
                      ],
                    ),
                  ),
                ),

                // BOTTOM BUTTON
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),

                  child: ElevatedButton(
                    onPressed: _isLoading ? null : nextStep,

                    child: _isLoading
                        ? SizedBox(
                            width: 22,
                            height: 22,

                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colors.primary,
                            ),
                          )
                        : Text(_step == 3 ? 'Let my era begin!' : 'Next'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

