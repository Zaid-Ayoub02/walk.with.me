class WalkMessage {
  final String id;
  final String walkId;
  final String senderUserId;
  final String text;
  final DateTime createdAt;

  const WalkMessage({
    required this.id,
    required this.walkId,
    required this.senderUserId,
    required this.text,
    required this.createdAt,
  });
}
