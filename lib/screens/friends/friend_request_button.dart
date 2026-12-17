import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/social_service.dart';
import 'cast_screen.dart';

class FriendRequestButton extends StatefulWidget {
  const FriendRequestButton({super.key});
  @override
  State<FriendRequestButton> createState() => _FriendRequestButtonState();
}

class _FriendRequestButtonState extends State<FriendRequestButton> {
  final _social = SocialService();
  late final _stream = _social.watchFriends();
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snapshot) {
        final count =
            snapshot.data?.docs
                .where(
                  (d) =>
                      d.data()['receiver'] == _social.uid &&
                      d.data()['status'] == 'pending',
                )
                .length ??
            0;
        return IconButton(
          tooltip: count == 0 ? 'The Cast' : '$count new friend requests',
          onPressed: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const CastScreen())),
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.people_outline),
              if (count > 0)
                Positioned(
                  right: -8,
                  top: -7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    constraints: const BoxConstraints(minWidth: 17),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD84A73),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      count > 99 ? '99+' : '$count',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
