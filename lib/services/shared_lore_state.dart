import 'package:cloud_firestore/cloud_firestore.dart';

/// Old plans have only a start timestamp. New plans lock completion until
/// the chosen end time. A group attendance proposal is immutable.
DateTime? sharedLoreEnd(Map<String, dynamic> plan) {
  final value = plan['endsAt'] ?? plan['scheduledAt'];
  return value is Timestamp ? value.toDate() : null;
}

bool sharedLoreEnded(Map<String, dynamic> plan, DateTime now) {
  final end = sharedLoreEnd(plan);
  return end != null && !now.isBefore(end);
}

List<String> sharedLoreMembers(Map<String, dynamic> plan) =>
    List<String>.from((plan['members'] as List?) ?? const []);

List<String> sharedLoreAttendees(Map<String, dynamic> plan) =>
    List<String>.from((plan['attendees'] as List?) ?? sharedLoreMembers(plan));

bool groupLoreComplete(Map<String, dynamic> plan) {
  final attendees = sharedLoreAttendees(plan);
  final done = (plan['done'] as List?) ?? const [];
  return attendees.length >= 2 && done.toSet().containsAll(attendees);
}

/// A proposal must include its author and anyone who already confirmed under
/// the legacy flow. Only accepted invitees can be proposed as attendees.
bool validAttendanceProposal(
  Map<String, dynamic> plan, String uid, List<String> selected,
) {
  final accepted = ((plan['accepted'] as List?) ?? const []).toSet();
  final members = sharedLoreMembers(plan).toSet();
  final done = ((plan['done'] as List?) ?? const []).toSet();
  final attendees = selected.toSet();
  return plan['attendees'] == null && attendees.length == selected.length &&
      attendees.length >= 2 && attendees.contains(uid) &&
      accepted.containsAll(attendees) && members.containsAll(attendees) &&
      attendees.containsAll(done);
}
