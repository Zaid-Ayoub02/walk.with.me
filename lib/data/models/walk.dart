import 'package:intl/intl.dart';

import 'walk_status.dart';

class Walk {
  final String id;
  final String title;
  final DateTime startTime;
  final DateTime endTime;
  final int durationMinutes;
  final int acceptableDurationMin;
  final int acceptableDurationMax;
  final String meetingPoint;
  final String groupType;
  final String pace;
  final List<String> goals;
  final List<String> interests;
  final String visibilityAudience;
  final int maxParticipants;
  final String mapAssetPath;
  final String creatorUserId;
  final List<String> participantIds;
  final List<String> joinRequestIds;
  final List<String> attendanceConfirmedIds;
  final List<String> arrivedUserIds;
  final List<String> extensionApprovalIds;
  final List<String> finishApprovedIds;
  final WalkStatus status;
  final bool hadCommitment;
  final String verificationLevel;
  final String integrityFlag;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? cancelledAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  const Walk({
    required this.id,
    required this.title,
    required this.startTime,
    required this.endTime,
    required this.durationMinutes,
    required this.acceptableDurationMin,
    required this.acceptableDurationMax,
    required this.meetingPoint,
    required this.groupType,
    required this.pace,
    required this.goals,
    required this.interests,
    required this.visibilityAudience,
    required this.maxParticipants,
    required this.mapAssetPath,
    required this.creatorUserId,
    required this.participantIds,
    required this.joinRequestIds,
    required this.attendanceConfirmedIds,
    this.arrivedUserIds = const [],
    this.extensionApprovalIds = const [],
    this.finishApprovedIds = const [],
    required this.status,
    this.hadCommitment = false,
    required this.verificationLevel,
    this.integrityFlag = 'unverified_accepted',
    required this.createdAt,
    required this.updatedAt,
    this.cancelledAt,
    this.startedAt,
    this.completedAt,
  });

  String get primaryGoal => goals.isEmpty ? 'Walk' : goals.first;

  String get displayTitle {
    if (status == WalkStatus.proposed || status == WalkStatus.open) {
      return 'Walk Proposal';
    }
    return 'Scheduled Walk';
  }

  String get availabilityLabel {
    final date = DateFormat.yMMMd().format(startTime);
    final start = DateFormat.jm().format(startTime);
    final finish = DateFormat.jm().format(endTime);
    return '$date, $start-$finish';
  }

  String get durationLabel {
    if (acceptableDurationMin == acceptableDurationMax) {
      return '$durationMinutes minutes';
    }
    return '$durationMinutes minutes preferred, $acceptableDurationMin-$acceptableDurationMax minutes acceptable';
  }

  bool get hasParticipantCommitment =>
      hadCommitment ||
      participantIds.where((id) => id != creatorUserId).isNotEmpty;

  bool get canCreatorEdit =>
      (status == WalkStatus.proposed || status == WalkStatus.open) &&
      !hasParticipantCommitment;

  bool get canCreatorDelete =>
      (status == WalkStatus.proposed || status == WalkStatus.open) &&
      !hasParticipantCommitment;

  bool get isCommitted =>
      status == WalkStatus.scheduled ||
      status == WalkStatus.active ||
      status == WalkStatus.completed ||
      status == WalkStatus.cancelled;

  bool includesUser(String userId) {
    return creatorUserId == userId || participantIds.contains(userId);
  }

  Walk copyWith({
    String? title,
    DateTime? startTime,
    DateTime? endTime,
    int? durationMinutes,
    int? acceptableDurationMin,
    int? acceptableDurationMax,
    String? meetingPoint,
    String? groupType,
    String? pace,
    List<String>? goals,
    List<String>? interests,
    String? visibilityAudience,
    int? maxParticipants,
    String? mapAssetPath,
    List<String>? participantIds,
    List<String>? joinRequestIds,
    List<String>? attendanceConfirmedIds,
    List<String>? arrivedUserIds,
    List<String>? extensionApprovalIds,
    List<String>? finishApprovedIds,
    WalkStatus? status,
    bool? hadCommitment,
    String? verificationLevel,
    String? integrityFlag,
    DateTime? updatedAt,
    DateTime? cancelledAt,
    DateTime? startedAt,
    DateTime? completedAt,
  }) {
    return Walk(
      id: id,
      title: title ?? this.title,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      acceptableDurationMin:
          acceptableDurationMin ?? this.acceptableDurationMin,
      acceptableDurationMax:
          acceptableDurationMax ?? this.acceptableDurationMax,
      meetingPoint: meetingPoint ?? this.meetingPoint,
      groupType: groupType ?? this.groupType,
      pace: pace ?? this.pace,
      goals: goals ?? this.goals,
      interests: interests ?? this.interests,
      visibilityAudience: visibilityAudience ?? this.visibilityAudience,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      mapAssetPath: mapAssetPath ?? this.mapAssetPath,
      creatorUserId: creatorUserId,
      participantIds: participantIds ?? this.participantIds,
      joinRequestIds: joinRequestIds ?? this.joinRequestIds,
      attendanceConfirmedIds:
          attendanceConfirmedIds ?? this.attendanceConfirmedIds,
      arrivedUserIds: arrivedUserIds ?? this.arrivedUserIds,
      extensionApprovalIds: extensionApprovalIds ?? this.extensionApprovalIds,
      finishApprovedIds: finishApprovedIds ?? this.finishApprovedIds,
      status: status ?? this.status,
      hadCommitment: hadCommitment ?? this.hadCommitment,
      verificationLevel: verificationLevel ?? this.verificationLevel,
      integrityFlag: integrityFlag ?? this.integrityFlag,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      cancelledAt: cancelledAt ?? this.cancelledAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
