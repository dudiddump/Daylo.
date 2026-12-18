import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/replace_canon_photo_service.dart';
import '../../services/local_photo_service.dart';

class ReplaceCanonPhotoButton extends StatefulWidget {
  final String canonId;
  const ReplaceCanonPhotoButton({super.key, required this.canonId});
  @override
  State<ReplaceCanonPhotoButton> createState() =>
      _ReplaceCanonPhotoButtonState();
}

class _ReplaceCanonPhotoButtonState extends State<ReplaceCanonPhotoButton> {
  bool _busy = false;
  Future<void> _replace() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        maxHeight: 1000,
        imageQuality: 75,
      );
      if (image == null || !mounted) return;
      final bytes = await image.readAsBytes();
      if (bytes.isEmpty || bytes.length > LocalPhotoService.maxPhotoSize) {
        throw StateError('Choose a photo under 2 MB.');
      }
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 64);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Replace this photo?'),
          content: const Text(
            'The new photo syncs privately across your devices. The quest and reward are unchanged.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Replace'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      await ReplaceCanonPhotoService().replace(widget.canonId, bytes);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Photo replaced!')));
      }
    } catch (e) {
      debugPrint('Photo replacement: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not replace photo. Check size and connection.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: _busy ? null : _replace,
    icon: const Icon(Icons.photo_library_outlined),
    label: Text(_busy ? 'Replacing...' : 'Replace photo'),
  );
}
