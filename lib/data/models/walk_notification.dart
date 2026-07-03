class WalkNotification {
  final String id;
  final String userId;
  final String walkId;
  final String title;
  final String body;
  final String type;
  final String? actorUserId;
  final bool resolved;
  final bool isRead;
  final DateTime createdAt;

  const WalkNotification({
    required this.id,
    required this.userId,
    required this.walkId,
    required this.title,
    required this.body,
    required this.type,
    this.actorUserId,
    required this.resolved,
    this.isRead = false,
    required this.createdAt,
  });

  WalkNotification resolve() {
    return WalkNotification(
      id: id,
      userId: userId,
      walkId: walkId,
      title: title,
      body: body,
      type: type,
      actorUserId: actorUserId,
      resolved: true,
      isRead: isRead,
      createdAt: createdAt,
    );
  }

  WalkNotification markRead() {
    return WalkNotification(
      id: id,
      userId: userId,
      walkId: walkId,
      title: title,
      body: body,
      type: type,
      actorUserId: actorUserId,
      resolved: resolved,
      isRead: true,
      createdAt: createdAt,
    );
  }
}
