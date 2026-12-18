import '../../core/theme/cherry_outline.dart';

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/canon_service.dart';
import '../../services/local_photo_service.dart';
import '../../services/geoapify_places_service.dart';
import '../shared/location_picker.dart';

class CompleteQuestScreen extends StatefulWidget {
  final String questId;
  final Map<String, dynamic> quest;

  const CompleteQuestScreen({
    super.key,
    required this.questId,
    required this.quest,
  });

  @override
  State<CompleteQuestScreen> createState() => _CompleteQuestScreenState();
}

class _CompleteQuestScreenState extends State<CompleteQuestScreen> {
  final CanonService _canonService = CanonService();

  final ImagePicker _imagePicker = ImagePicker();

  final _locationController = TextEditingController();

  final _storyController = TextEditingController();

  Uint8List? _photo;

  String? _selectedMood;
  DayloPlace? _selectedPlace;

  bool _isSaving = false;
  bool _isPicking = false;

  static const moods = [
    {'value': 'exhausted', 'emoji': '😫', 'label': 'Tired'},
    {'value': 'neutral', 'emoji': '😐', 'label': 'Meh'},
    {'value': 'good', 'emoji': '🙂', 'label': 'Good'},
    {'value': 'excited', 'emoji': '😆', 'label': 'Fun!'},
    {'value': 'amazing', 'emoji': '🥰', 'label': 'Loved it'},
  ];

  // DAYLO_PLANNED_LOCATION
  @override
  void initState() {
    super.initState();
    _locationController.text =
        widget.quest['plannedLocation']?.toString() ?? '';
  }

  @override
  void dispose() {
    _locationController.dispose();
    _storyController.dispose();

    super.dispose();
  }

  // SHOW MESSAGE

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // PICK PHOTO

  Future<void> pickPhoto(ImageSource source) async {
    if (_isSaving || _isPicking) return;

    setState(() {
      _isPicking = true;
    });

    try {
      final image = await _imagePicker.pickImage(
        source: source,

        maxWidth: 1000,
        maxHeight: 1000,

        imageQuality: 75,
      );

      if (image == null || !mounted) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      if (bytes.isEmpty) {
        showMessage('Foto tidak valid.');
        return;
      }

      if (bytes.length > LocalPhotoService.maxPhotoSize) {
        showMessage(
          'Ukuran foto maksimal 2 MB. '
          'Pilih foto yang lebih kecil ya.',
        );

        return;
      }

      // Validate that the file is a readable image.

      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 64);

      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }

      if (!mounted) return;

      setState(() {
        _photo = bytes;
      });
    } catch (e) {
      debugPrint('Photo picker error: $e');

      if (!mounted) return;

      showMessage('Gagal mengambil foto. Coba lagi ya.');
    } finally {
      if (mounted) {
        setState(() {
          _isPicking = false;
        });
      }
    }
  }

  // REMOVE SELECTED PHOTO

  void removePhoto() {
    if (_isSaving || _isPicking) return;

    setState(() {
      _photo = null;
    });
  }

  // SAVE CANON EVENT

  Future<void> submitCanon() async {
    if (_isSaving || _isPicking) return;

    if (_photo == null) {
      showMessage(
        'Tambahkan foto dulu sebelum '
        'menyelesaikan quest!',
      );

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      await _canonService.completeQuest(
        questId: widget.questId,

        photo: _photo!,

        location: _locationController.text.trim(),

        story: _storyController.text.trim(),

        mood: _selectedMood,
        selectedPlace: _selectedPlace,
      );

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('Complete quest error: $e');

      if (!mounted) return;

      showMessage(
        'Quest belum berhasil disimpan. '
        'Pastikan koneksi tersedia dan coba lagi.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // FIELD LABEL

  Widget buildLabel(String title) {
    final typography = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: Text(
        title,

        style: typography.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }

  // QUEST SUMMARY

  Widget buildQuestSummary() {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(18),

      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),

        borderRadius: BorderRadius.circular(20),
        border: dayloCherryBorder(context),
      ),

      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,

            decoration: BoxDecoration(
              color: colors.primary,

              borderRadius: BorderRadius.circular(14),
            ),

            child: Icon(Icons.flag_outlined, color: colors.onPrimary),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                Text(
                  'YOUR QUEST',

                  style: GoogleFonts.spaceMono(
                    fontSize: 10,
                    color: colors.primary,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  widget.quest['title']?.toString() ?? 'Untitled Quest',

                  style: typography.titleMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // PHOTO PREVIEW

  Widget buildPhotoPreview() {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    return Container(
      height: 230,

      decoration: BoxDecoration(
        color: colors.surface,

        borderRadius: BorderRadius.circular(22),

        border: dayloOutlinedCard(
          context,
          color: colors.primary.withValues(alpha: 0.2),
        ),
      ),

      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),

        child: _photo == null
            ? InkWell(
                onTap: _isPicking || _isSaving
                    ? null
                    : () => pickPhoto(ImageSource.gallery),

                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,

                  children: [
                    Icon(
                      Icons.add_a_photo_outlined,

                      size: 52,

                      color: colors.primary,
                    ),

                    const SizedBox(height: 18),

                    Text('Capture the moment', style: typography.titleMedium),

                    const SizedBox(height: 8),

                    Text('Add at least one photo', style: typography.bodySmall),

                    const SizedBox(height: 4),

                    Text('Maximum 2 MB', style: typography.bodySmall),
                  ],
                ),
              )
            : Stack(
                fit: StackFit.expand,

                children: [
                  Image.memory(
                    _photo!,
                    fit: BoxFit.cover,

                    errorBuilder: (_, error, stack) {
                      return const Center(
                        child: Text('Unable to display photo.'),
                      );
                    },
                  ),

                  Positioned(
                    top: 12,
                    right: 12,

                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),

                      child: IconButton(
                        tooltip: 'Remove photo',

                        onPressed: _isSaving || _isPicking ? null : removePhoto,

                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // PHOTO SOURCE BUTTONS

  Widget buildPhotoButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isSaving || _isPicking
                ? null
                : () => pickPhoto(ImageSource.camera),

            icon: const Icon(Icons.camera_alt_outlined, size: 20),

            label: const Text('Camera'),
          ),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isSaving || _isPicking
                ? null
                : () => pickPhoto(ImageSource.gallery),

            icon: const Icon(Icons.photo_library_outlined, size: 20),

            label: const Text('Gallery'),
          ),
        ),
      ],
    );
  }

  // MOOD CARD

  Widget buildMoodCard(Map<String, String> mood) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    final selected = _selectedMood == mood['value'];

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),

        onTap: _isSaving
            ? null
            : () {
                setState(() {
                  _selectedMood = selected ? null : mood['value'];
                });
              },

        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),

          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 3),

          decoration: BoxDecoration(
            color: selected
                ? colors.primary.withValues(alpha: 0.12)
                : colors.surface,

            borderRadius: BorderRadius.circular(14),

            border: dayloOutlinedCard(
              context,
              color: selected
                  ? colors.primary
                  : colors.onSurface.withValues(alpha: 0.08),

              width: selected ? 2 : 1,
            ),
          ),

          child: Column(
            children: [
              Text(mood['emoji']!, style: const TextStyle(fontSize: 26)),

              const SizedBox(height: 8),

              FittedBox(
                fit: BoxFit.scaleDown,

                child: Text(
                  mood['label']!,

                  style: typography.bodySmall?.copyWith(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // MOOD SELECTION

  Widget buildMoodSelection() {
    return Row(
      children: [
        for (int i = 0; i < moods.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),

          buildMoodCard(moods[i]),
        ],
      ],
    );
  }

  // MAIN SCREEN

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;

    return PopScope(
      canPop: !_isSaving,

      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Daylo.',

            style: GoogleFonts.sora(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -2,
              color: colors.primary,
            ),
          ),

          centerTitle: true,
        ),

        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),

              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,

                  children: [
                    // HEADER

                    Text(
                      'NEW MEMORY UNLOCKED',

                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: colors.primary,
                      ),
                    ),

                    const SizedBox(height: 12),

                    Text('Make it Canon.', style: typography.headlineLarge),

                    const SizedBox(height: 10),

                    Text(
                      'Some moments deserve '
                      'to be remembered.',

                      style: typography.bodyMedium,
                    ),

                    const SizedBox(height: 26),

                    // QUEST SUMMARY
                    buildQuestSummary(),

                    const SizedBox(height: 28),

                    // PHOTO
                    buildLabel('Capture the moment *'),

                    buildPhotoPreview(),

                    const SizedBox(height: 14),

                    buildPhotoButtons(),

                    if (_isPicking) ...[
                      const SizedBox(height: 14),

                      const LinearProgressIndicator(),
                    ],

                    const SizedBox(height: 28),

                    // LOCATION
                    buildLabel('Where did you go? (optional)'),

                    TextField(
                      controller: _locationController,
                      onChanged: (_) => setState(() => _selectedPlace = null),

                      enabled: !_isSaving,

                      maxLength: 100,

                      textCapitalization: TextCapitalization.words,

                      decoration: const InputDecoration(
                        hintText: 'Add a location',

                        prefixIcon: Icon(Icons.location_on_outlined),

                        counterText: '',
                      ),
                    ),

                    const SizedBox(height: 24),

                    OutlinedButton.icon(
                      onPressed: _isSaving ? null : () async {
                        final place = await Navigator.of(context).push<DayloPlace>(
                          MaterialPageRoute(builder: (_) => LocationPicker(initialQuery: _locationController.text)));
                        if (!mounted || place == null) return;
                        setState(() {
                          _selectedPlace = place;
                          _locationController.text = place.name;
                        });
                      },
                      icon: const Icon(Icons.map_outlined),
                      label: Text(_selectedPlace == null ? 'Choose place on map' : '✓ Map location selected'),
                    ),
                    if (_selectedPlace != null)
                      Text(_selectedPlace!.address, style: typography.bodySmall),
                    const SizedBox(height: 24),

                    // STORY
                    buildLabel('Tell your story (optional)'),

                    TextField(
                      controller: _storyController,

                      enabled: !_isSaving,

                      maxLines: 5,
                      maxLength: 500,

                      textCapitalization: TextCapitalization.sentences,

                      decoration: const InputDecoration(
                        hintText:
                            'How did it go? '
                            'Any memorable moments?',

                        alignLabelWithHint: true,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // MOOD
                    buildLabel('How was the vibe? (optional)'),

                    buildMoodSelection(),

                    const SizedBox(height: 28),

                    // PRIVATE CLOUD STORAGE INFO
                    Container(
                      padding: const EdgeInsets.all(14),

                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.06),

                        borderRadius: BorderRadius.circular(14),
                      ),

                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          Icon(
                            Icons.lock_outline,

                            color: colors.primary,

                            size: 20,
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: Text(
                              'Your photo syncs privately '
                              'across your devices. '
                              'Your memories are '
                              'private by default.',

                              style: typography.bodySmall?.copyWith(
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // SUBMIT BUTTON
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),

            child: ElevatedButton.icon(
              onPressed: _isSaving || _isPicking ? null : submitCanon,

              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,

                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),

              label: Text(
                _isSaving ? 'Saving your memory...' : 'Make it Canon!',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

