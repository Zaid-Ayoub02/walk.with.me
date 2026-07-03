class WalkParticipant {
  final String userId;
  final bool attendanceConfirmed;
  final bool blockedLocally;

  const WalkParticipant({
    required this.userId,
    this.attendanceConfirmed = false,
    this.blockedLocally = false,
  });
}
