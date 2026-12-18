import '../../services/social_service.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/onboarding_service.dart';
import '../../services/user_service.dart';

const dayloVibes = <String, String>{
  'nature': 'Nature & Outdoor',
  'food': 'Food & Culinary',
  'art': 'Art & Culture',
  'sports': 'Sports & Fitness',
  'wellness': 'Wellness & Relaxation',
  'creative': 'Creative & Hobby',
  'entertainment': 'Entertainment',
  'shopping': 'Shopping & Lifestyle',
  'travel': 'Travel & Exploration',
  'learning': 'Learning & Growth',
  'social': 'Social & Community',
  'photography': 'Photography',
};

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  final Uint8List? avatar;
  const EditProfileScreen({super.key, required this.profile, this.avatar});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _otherPronouns, _otherGender;
  late final Set<String> _vibes;
  DateTime? _birthday;
  String? _pronouns, _gender;
  Uint8List? _photo;
  bool _photoChanged = false, _saving = false, _picking = false;
  static const pronouns = [
    'She/her',
    'He/him',
    'They/them',
    'She/they',
    'He/they',
    'Other',
    'Prefer not to say',
  ];
  static const genders = [
    'Woman',
    'Man',
    'Non-binary',
    'Other',
    'Prefer not to say',
  ];
  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _name = TextEditingController(
      text: (p['fullName'] ?? p['username'] ?? '').toString(),
    );
    final oldP = p['pronouns'] as String?;
    final oldG = p['gender'] as String?;
    _pronouns = oldP == null || oldP.isEmpty
        ? null
        : pronouns.contains(oldP)
        ? oldP
        : 'Other';
    _gender = oldG == null || oldG.isEmpty
        ? null
        : genders.contains(oldG)
        ? oldG
        : 'Other';
    _otherPronouns = TextEditingController(
      text: _pronouns == 'Other' && oldP != 'Other' ? oldP : '',
    );
    _otherGender = TextEditingController(
      text: _gender == 'Other' && oldG != 'Other' ? oldG : '',
    );
    final dob = p['birthday'];
    _birthday = dob is String
        ? DateTime.tryParse(dob)
        : dob is Timestamp
        ? dob.toDate()
        : null;
    final now = DateTime.now();
    if (_birthday != null &&
        (_birthday!.isAfter(now) || _birthday!.isBefore(DateTime(1900)))) {
      _birthday = null;
    }
    final raw = p['vibePreferences'];
    _vibes = raw is List
        ? raw.whereType<String>().where(dayloVibes.containsKey).toSet()
        : <String>{};
    _photo = widget.avatar;
  }

  @override
  void dispose() {
    _name.dispose();
    _otherPronouns.dispose();
    _otherGender.dispose();
    super.dispose();
  }

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  String dateText(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  Future<void> pickBirthday() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthday ?? DateTime(now.year - 20, now.month, 1),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null && mounted) setState(() => _birthday = picked);
  }

  Future<void> pickPhoto() async {
    if (_picking || _saving) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 256,
        maxHeight: 256,
        imageQuality: 70,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty || bytes.length > 512 * 1024) {
        message('Pilih foto maksimal 512 KB.');
        return;
      }
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 64);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (mounted) {
        setState(() {
          _photo = bytes;
          _photoChanged = true;
        });
      }
    } catch (e) {
      debugPrint('Avatar picker: $e');
      if (mounted) message('Gagal membuka foto.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> save() async {
    if (_saving || _picking || !_form.currentState!.validate()) return;
    if (_vibes.isEmpty) {
      message('Pilih minimal satu vibe.');
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      message('Silakan login ulang.');
      return;
    }
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'fullName': _name.text.trim(),
        'birthday': _birthday == null ? null : dateText(_birthday!),
        'generation': OnboardingService().detectGeneration(_birthday),
        'pronouns': _pronouns == 'Other'
            ? _otherPronouns.text.trim()
            : _pronouns,
        'gender': _gender == 'Other' ? _otherGender.text.trim() : _gender,
        'vibePreferences': _vibes.toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (_photoChanged) {
        try {
          await UserService().setProfilePicture(_photo);
        } catch (e) {
          debugPrint('Avatar save: $e');
          if (mounted) {
            message(
              'Profil tersimpan, tetapi foto gagal disimpan. Coba simpan lagi.',
            );
          }
          return;
        }
      }
      try {
        await SocialService().refreshDiscoverableProfile();
      } catch (_) {
        if (mounted) {
          message('Profile saved, but public profile sync failed. Try again online.');
        }
        return;
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('Profile save: $e');
      if (mounted) message('Gagal menyimpan profil. Coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget label(String text) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 9),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
  Widget options(
    List<String> values,
    String? selected,
    ValueChanged<String?> change,
  ) => Wrap(
    spacing: 7,
    runSpacing: 7,
    children: values
        .map(
          (v) => ChoiceChip(
            label: Text(v),
            selected: selected == v,
            onSelected: _saving ? null : (on) => change(on ? v : null),
          ),
        )
        .toList(),
  );
  Widget customField(TextEditingController controller, String hint) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: TextFormField(
      controller: controller,
      enabled: !_saving,
      maxLength: 40,
      decoration: InputDecoration(hintText: hint, counterText: ''),
      validator: (v) =>
          v == null || v.trim().isEmpty ? 'Isi pilihan kamu.' : null,
    ),
  );
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Daylo.',
            style: GoogleFonts.sora(
              fontWeight: FontWeight.w800,
              letterSpacing: -2,
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'YOUR STORY, YOUR RULES',
                        style: GoogleFonts.spaceMono(
                          fontSize: 11,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Edit Profile.', style: typography.headlineLarge),
                      const SizedBox(height: 24),
                      Center(
                        child: CircleAvatar(
                          radius: 45,
                          backgroundColor: colors.primary,
                          backgroundImage: _photo == null
                              ? null
                              : MemoryImage(_photo!),
                          child: _photo == null
                              ? Icon(
                                  Icons.person_outline,
                                  size: 42,
                                  color: colors.onPrimary,
                                )
                              : null,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _saving || _picking ? null : pickPhoto,
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: Text(
                          _picking
                              ? 'Opening gallery...'
                              : 'Change profile picture',
                        ),
                      ),
                      if (_photo != null)
                        TextButton(
                          onPressed: _saving || _picking
                              ? null
                              : () => setState(() {
                                  _photo = null;
                                  _photoChanged = true;
                                }),
                          child: const Text('Remove photo'),
                        ),
                      label('Your name *'),
                      TextFormField(
                        controller: _name,
                        enabled: !_saving,
                        maxLength: 60,
                        decoration: const InputDecoration(
                          hintText: 'Your name',
                          counterText: '',
                        ),
                        validator: (v) => v == null || v.trim().length < 2
                            ? 'Minimal 2 karakter.'
                            : null,
                      ),
                      label('Username'),
                      TextFormField(
                        initialValue: '@${widget.profile['username'] ?? ''}',
                        readOnly: true,
                        decoration: const InputDecoration(
                          suffixIcon: Icon(Icons.lock_outline),
                        ),
                      ),
                      label('Email'),
                      TextFormField(
                        initialValue:
                            (widget.profile['email'] ??
                                    FirebaseAuth.instance.currentUser?.email ??
                                    '')
                                .toString(),
                        readOnly: true,
                        decoration: const InputDecoration(
                          suffixIcon: Icon(Icons.lock_outline),
                        ),
                      ),
                      label('Birthday (optional)'),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        onTap: _saving ? null : pickBirthday,
                        leading: const Icon(Icons.cake_outlined),
                        title: Text(
                          _birthday == null
                              ? 'Select birthday'
                              : dateText(_birthday!),
                        ),
                        trailing: _birthday == null
                            ? const Icon(Icons.calendar_month_outlined)
                            : IconButton(
                                onPressed: _saving
                                    ? null
                                    : () => setState(() => _birthday = null),
                                icon: const Icon(Icons.close),
                              ),
                      ),
                      label('Pronouns (optional)'),
                      options(
                        pronouns,
                        _pronouns,
                        (v) => setState(() => _pronouns = v),
                      ),
                      if (_pronouns == 'Other')
                        customField(_otherPronouns, 'Your pronouns'),
                      label('Gender (optional)'),
                      options(
                        genders,
                        _gender,
                        (v) => setState(() => _gender = v),
                      ),
                      if (_gender == 'Other')
                        customField(_otherGender, 'Your gender'),
                      label('My Vibes *'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: dayloVibes.entries
                            .map(
                              (e) => FilterChip(
                                label: Text(e.value),
                                selected: _vibes.contains(e.key),
                                onSelected: _saving
                                    ? null
                                    : (on) => setState(() {
                                        if (on) {
                                          _vibes.add(e.key);
                                        } else {
                                          _vibes.remove(e.key);
                                        }
                                      }),
                              ),
                            )
                            .toList(),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Birthday and gender remain private. Photos sync privately across your devices.',
                        style: typography.bodySmall,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _saving || _picking ? null : save,
                        child: Text(_saving ? 'Saving...' : 'Save Changes'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

