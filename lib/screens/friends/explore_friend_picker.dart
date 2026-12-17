import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/social_service.dart';
import 'cast_screen.dart';

// Selections are planning notes in the user's own quest, not invitations.
class ExploreFriendPicker extends StatefulWidget {
  const ExploreFriendPicker({
    super.key,
    required this.capacity,
    required this.selected,
    required this.onChanged,
  });
  final int capacity;
  final Map<String, String> selected;
  final ValueChanged<Map<String, String>> onChanged;
  @override
  State<ExploreFriendPicker> createState() => _ExploreFriendPickerState();
}

class _ExploreFriendPickerState extends State<ExploreFriendPicker> {
  final _social = SocialService();
  late final _friends = _social.watchFriends();
  final _profiles = <String, Stream<DocumentSnapshot<Map<String, dynamic>>>>{};
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.primary.withValues(alpha: .75),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Bring your cast',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.selected.length}/${widget.capacity} friends selected. Optional; you can also go with people outside DAYLO.',
          ),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _friends,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Unable to load friends.');
              }
              if (!snapshot.hasData) {
                return const LinearProgressIndicator();
              }
              final accepted = snapshot.data!.docs
                  .where((d) => d.data()['status'] == 'accepted')
                  .toList();
              if (accepted.isEmpty) {
                return const Text('Your cast is still empty.');
              }
              return Column(
                children: [for (final doc in accepted) _friend(doc.data())],
              );
            },
          ),
          TextButton.icon(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const CastScreen())),
            icon: const Icon(Icons.person_add_outlined),
            label: const Text('Find friends in The Cast'),
          ),
          const Text(
            'Friends are saved to your private quest. This does not send invitations.',
          ),
        ],
      ),
    );
  }

  Widget _friend(Map<String, dynamic> link) {
    final id =
        (link['sender'] == _social.uid ? link['receiver'] : link['sender'])
            .toString();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _profiles.putIfAbsent(id, () => _social.watchPerson(id)),
      builder: (context, snapshot) {
        if (snapshot.hasError || !snapshot.hasData) {
          return const SizedBox.shrink();
        }
        final profile = snapshot.data!.data();
        if (profile == null) {
          return const SizedBox.shrink();
        }
        final username = profile['username']?.toString() ?? '';
        final name = profile['name']?.toString() ?? username;
        final selected = widget.selected.containsKey(id);
        return CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(name),
          subtitle: Text('@$username'),
          value: selected,
          onChanged: !selected && widget.selected.length >= widget.capacity
              ? null
              : (value) {
                  final next = Map<String, String>.of(widget.selected);
                  if (value == true) {
                    next[id] = username;
                  } else {
                    next.remove(id);
                  }
                  widget.onChanged(next);
                },
        );
      },
    );
  }
}
