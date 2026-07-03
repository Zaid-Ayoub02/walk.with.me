import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/notification_permission_service.dart';
import '../../core/services/walk_verification_service.dart';
import '../models/app_config.dart';
import '../models/metrics.dart';
import '../models/user_profile.dart';
import '../models/walk.dart';
import '../models/walk_message.dart';
import '../models/walk_notification.dart';
import '../models/walk_status.dart';

class LocalWalkRepository extends ChangeNotifier {
  static String currentUserId = '';

  final bool _firebaseReady;
  final Object? _startupError;
  final FirebaseAuth? _auth;
  final FirebaseFirestore? _db;

  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _profilesSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _walksSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _notificationsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _messagesSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _blocksSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _ratingsReceivedSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _ratingsGivenSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _friendshipsSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _configSubscription;

  bool _booting = true;
  bool _signedIn = false;
  bool _verified = false;
  bool _profileSetupComplete = false;
  bool _notificationPopupsReady = false;
  String _email = '';
  String _phoneVerificationId = '';

  final Map<String, UserProfile> _profiles = {};
  final List<Walk> _walks = [];
  final List<WalkNotification> _notifications = [];
  final Map<String, List<WalkMessage>> _messages = {};
  final Set<String> _blockedUserIds = {};
  final List<_RatingRecord> _ratingsReceived = [];
  final Set<String> _ratingKeysGiven = {};
  final Map<String, _FriendshipRecord> _friendships = {};
  final Set<String> _blockedByUserIds = {};
  AppConfig _config = AppConfig.defaults;

  LocalWalkRepository({
    bool firebaseReady = true,
    Object? startupError,
  })  : _firebaseReady = firebaseReady,
        _startupError = startupError,
        _auth = firebaseReady ? FirebaseAuth.instance : null,
        _db = firebaseReady ? FirebaseFirestore.instance : null {
    if (!_firebaseReady) {
      _booting = false;
      return;
    }
    _listenToAuth();
  }

  bool get firebaseReady => _firebaseReady;
  String? get startupError => _startupError?.toString();
  bool get booting => _booting;
  bool get signedIn => _signedIn;
  bool get verified => _verified;
  bool get communityGuidelinesAccepted =>
      currentProfile?.communityGuidelinesAccepted ?? false;
  bool get profileSetupComplete => _profileSetupComplete;
  String get currentEmail => _email;
  bool get isAdmin => _email.toLowerCase() == AppConstants.adminEmail;
  UserProfile? get currentProfile => _profiles[currentUserId];
  AppConfig get config => _config;

  List<UserProfile> get profiles => List.unmodifiable(_profiles.values);

  List<UserProfile> get friendProfiles {
    final friends = _friendships.values
        .where((item) => item.status == 'accepted')
        .map((item) => item.otherUserId(currentUserId))
        .map((id) => _profiles[id])
        .whereType<UserProfile>()
        .where((profile) => !profile.profileHidden)
        .toList();
    friends.sort(
      (a, b) => a.publicDisplayName.compareTo(b.publicDisplayName),
    );
    return List.unmodifiable(friends);
  }

  List<UserProfile> get incomingFriendRequestProfiles {
    final requests = _friendships.values
        .where((item) =>
            item.status == 'pending' && item.recipientUserId == currentUserId)
        .map((item) => _profiles[item.requesterUserId])
        .whereType<UserProfile>()
        .where((profile) => !profile.profileHidden)
        .toList();
    requests.sort(
      (a, b) => a.publicDisplayName.compareTo(b.publicDisplayName),
    );
    return List.unmodifiable(requests);
  }

  List<UserProfile> get outgoingFriendRequestProfiles {
    final requests = _friendships.values
        .where((item) =>
            item.status == 'pending' && item.requesterUserId == currentUserId)
        .map((item) => _profiles[item.recipientUserId])
        .whereType<UserProfile>()
        .where((profile) => !profile.profileHidden)
        .toList();
    requests.sort(
      (a, b) => a.publicDisplayName.compareTo(b.publicDisplayName),
    );
    return List.unmodifiable(requests);
  }

  List<WalkNotification> get notifications {
    final visible = List<WalkNotification>.from(_notifications);
    visible.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return visible;
  }

  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead && !n.resolved).length;

  List<WalkNotification> get archivedNotifications {
    final archived = _notifications.where((item) => item.resolved).toList();
    archived.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return archived;
  }

  Metrics get metrics {
    final profile = currentProfile;
    final memberSince = profile?.memberSince ?? DateTime.now();
    final committed = _walks.where((walk) {
      return walk.includesUser(currentUserId) &&
          walk.status != WalkStatus.proposed &&
          walk.status != WalkStatus.open;
    }).length;
    final scheduled = _walks.where((walk) {
      return walk.includesUser(currentUserId) &&
          walk.status == WalkStatus.scheduled;
    }).length;
    final completed = _walks.where((walk) {
      return walk.includesUser(currentUserId) &&
          walk.status == WalkStatus.completed;
    }).length;
    final cancelled = _walks.where((walk) {
      return walk.includesUser(currentUserId) &&
          walk.status == WalkStatus.cancelled;
    }).length;
    final ceu = _walks.where((walk) {
      return walk.includesUser(currentUserId) &&
          walk.status == WalkStatus.completed;
    }).fold<double>(0, (sum, walk) {
      return sum + ceuForWalk(walk);
    });

    return Metrics(
      memberSince: memberSince,
      ceuGained: ceu,
      scheduledWalks: scheduled,
      completedWalks: completed,
      noShows: cancelled,
      committedWalks: committed,
    );
  }

  Future<void> createAccount({
    required String email,
    required String password,
  }) async {
    _ensureFirebase();
    final credentials = await _auth!.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _sendWelcomeNotification(credentials.user?.uid);
    await credentials.user?.sendEmailVerification();
    await credentials.user?.reload();
  }

  Future<void> sendPhoneVerification(String phoneNumber) async {
    _ensureFirebase();
    final completer = Completer<void>();
    await _auth!.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (credential) async {
        final credentials = await _auth!.signInWithCredential(credential);
        await _sendWelcomeNotificationForNewUser(credentials);
        if (!completer.isCompleted) completer.complete();
      },
      verificationFailed: (error) {
        if (!completer.isCompleted) completer.completeError(error);
      },
      codeSent: (verificationId, resendToken) {
        _phoneVerificationId = verificationId;
        notifyListeners();
        if (!completer.isCompleted) completer.complete();
      },
      codeAutoRetrievalTimeout: (verificationId) {
        _phoneVerificationId = verificationId;
        notifyListeners();
      },
    );
    return completer.future;
  }

  Future<void> confirmPhoneVerification(String smsCode) async {
    _ensureFirebase();
    if (_phoneVerificationId.isEmpty) {
      throw StateError('Send the verification code first.');
    }
    final credential = PhoneAuthProvider.credential(
      verificationId: _phoneVerificationId,
      smsCode: smsCode,
    );
    final credentials = await _auth!.signInWithCredential(credential);
    await _sendWelcomeNotificationForNewUser(credentials);
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    _ensureFirebase();
    await _auth!.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    await _auth!.currentUser?.reload();
  }

  Future<void> resetPassword(String email) async {
    _ensureFirebase();
    await _auth!.sendPasswordResetEmail(email: email);
  }

  Future<void> checkEmailVerification() async {
    _ensureFirebase();
    final user = _auth!.currentUser;
    await user?.reload();
    final refreshed = _auth!.currentUser;
    _verified = (refreshed?.emailVerified ?? false) ||
        (refreshed?.phoneNumber?.isNotEmpty ?? false);
    notifyListeners();
    if (!_verified) {
      throw StateError('Verification is not complete yet. Check your inbox and try again.');
    }
  }

  Future<void> resendVerificationEmail() async {
    _ensureFirebase();
    await _auth!.currentUser?.sendEmailVerification();
  }

  Future<void> acceptCommunityGuidelines() async {
    _ensureSignedIn();
    final setupComplete = currentProfile?.profileSetupComplete ?? false;
    final memberSince = currentProfile?.memberSince ?? DateTime.now();
    await _db!.collection('users').doc(currentUserId).set({
      'email': _email,
      'communityGuidelinesAccepted': true,
      'profileSetupComplete': setupComplete,
      'memberSince': Timestamp.fromDate(memberSince),
    }, SetOptions(merge: true));
  }

  Future<void> logout() async {
    _ensureFirebase();
    await _auth!.signOut();
  }

  Future<void> completeProfile({
    required String fullName,
    required String alias,
    required bool aliasVisible,
    DateTime? dateOfBirth,
    required AgeVisibility ageVisibility,
    required bool dateOfBirthVisible,
    required String gender,
    required bool genderVisible,
    required bool profileHidden,
    required List<String> interests,
    required bool interestsVisible,
    required List<String> languages,
    required bool languagesVisible,
    required List<String> walkingGoals,
    required bool walkingGoalsVisible,
    required List<String> accessibilityPreferences,
    required bool accessibilityVisible,
    required String relationshipIntent,
    required bool relationshipIntentVisible,
    required String profilePhotoUrl,
  }) async {
    _ensureSignedIn();
    if (fullName.trim().isEmpty) {
      throw StateError('Full Name is required.');
    }
    if (dateOfBirth == null) {
      throw StateError('Date of Birth is required.');
    }
    final now = currentProfile?.memberSince ?? DateTime.now();
    final profile = UserProfile(
      id: currentUserId,
      email: _email,
      fullName: fullName,
      fullNameVisible: false,
      alias: alias,
      aliasVisible: aliasVisible,
      dateOfBirth: dateOfBirth,
      ageVisibility: ageVisibility,
      dateOfBirthVisible: dateOfBirthVisible,
      gender: gender,
      genderVisible: genderVisible,
      profileHidden: profileHidden,
      interests: interests,
      interestsVisible: interestsVisible,
      languages: languages,
      languagesVisible: languagesVisible,
      walkingGoals: walkingGoals,
      walkingGoalsVisible: walkingGoalsVisible,
      accessibilityPreferences: accessibilityPreferences,
      accessibilityVisible: accessibilityVisible,
      relationshipIntent: relationshipIntent,
      relationshipIntentVisible: relationshipIntentVisible,
      profilePhotoUrl: profilePhotoUrl,
      communityGuidelinesAccepted: true,
      profileSetupComplete: true,
      memberSince: now,
    );
    await _db!.collection('users').doc(currentUserId).set(
          _profileToMap(profile),
          SetOptions(merge: true),
        );
  }

  Future<void> updateProfile(UserProfile profile) async {
    _ensureSignedIn();
    if (profile.id != currentUserId) return;
    final existing = currentProfile;
    if (existing == null) return;
    var nextProfile = profile.copyWith(
      fullName: existing.fullName,
      dateOfBirth: existing.dateOfBirth,
      fullNameVisible: false,
    );
    if (!existing.visibilitySettingsMatch(nextProfile)) {
      _assertVisibilityCooldown(existing.visibilityLastChangedAt);
      nextProfile = nextProfile.copyWith(
        visibilityLastChangedAt: DateTime.now(),
      );
    }
    await _db!.collection('users').doc(profile.id).set(
          _profileToMap(nextProfile),
          SetOptions(merge: true),
        );
  }

  List<Walk> scheduledWalks() {
    final result = _walks.where((walk) {
      return walk.includesUser(currentUserId) &&
              _isVisibleForCurrentUser(walk) &&
              (walk.status == WalkStatus.scheduled ||
                  walk.status == WalkStatus.active) ||
          walk.joinRequestIds.contains(currentUserId) &&
              walk.status == WalkStatus.open &&
              _isVisibleForCurrentUser(walk);
    }).toList();
    final now = DateTime.now();
    result.sort((a, b) {
      final aUpcoming = a.status == WalkStatus.active ||
          (a.status == WalkStatus.scheduled && !a.endTime.isBefore(now));
      final bUpcoming = b.status == WalkStatus.active ||
          (b.status == WalkStatus.scheduled && !b.endTime.isBefore(now));
      if (aUpcoming != bUpcoming) return aUpcoming ? -1 : 1;
      if (aUpcoming) return a.startTime.compareTo(b.startTime);
      return b.startTime.compareTo(a.startTime);
    });
    return result;
  }

  List<Walk> participationHistory() {
    final result = _walks.where((walk) {
      return walk.includesUser(currentUserId) &&
          _isVisibleForCurrentUser(walk) &&
          (walk.status == WalkStatus.scheduled ||
              walk.status == WalkStatus.active ||
              walk.status == WalkStatus.completed ||
              walk.status == WalkStatus.cancelled);
    }).toList();
    result.sort((a, b) => b.startTime.compareTo(a.startTime));
    return result;
  }

  List<Walk> openWalks({
    DateTime? date,
    int? earliestHour,
    int? earliestMinute,
    int? earliestFinishHour,
    int? earliestFinishMinute,
    int? durationMinutes,
    String? meetingPoint,
    String? pace,
    String? goal,
    String? interest,
  }) {
    final result = _walks.where((walk) {
      if (walk.status != WalkStatus.open) return false;
      if (walk.includesUser(currentUserId)) return false;
      if (walk.joinRequestIds.contains(currentUserId)) return false;
      if (!_creatorAvailable(walk)) return false;
      if (isBlocked(walk.creatorUserId)) return false;
      if (walk.participantIds.any(isBlocked)) return false;
      if (!_isVisibleForCurrentUser(walk)) return false;
      if (!_isAudienceVisibleForCurrentUser(walk)) return false;
      if (walk.participantIds.length >= walk.maxParticipants) return false;
      if (date != null) {
        final sameDate = walk.startTime.year == date.year &&
            walk.startTime.month == date.month &&
            walk.startTime.day == date.day;
        if (!sameDate) return false;
      }
      if (earliestHour != null && earliestMinute != null) {
        final selectedMinutes = earliestHour * 60 + earliestMinute;
        final walkMinutes = walk.startTime.hour * 60 + walk.startTime.minute;
        if (walkMinutes < selectedMinutes) return false;
      }
      if (earliestFinishHour != null && earliestFinishMinute != null) {
        final selectedMinutes =
            earliestFinishHour * 60 + earliestFinishMinute;
        final walkMinutes = walk.endTime.hour * 60 + walk.endTime.minute;
        if (walkMinutes < selectedMinutes) return false;
      }
      if (durationMinutes != null &&
          (durationMinutes < walk.acceptableDurationMin ||
              durationMinutes > walk.acceptableDurationMax)) {
        return false;
      }
      if (meetingPoint != null && walk.meetingPoint != meetingPoint) {
        return false;
      }
      if (pace != null && walk.pace != pace) return false;
      if (goal != null && !_walkMatchesGoal(walk, goal)) return false;
      if (interest != null && !_walkMatchesInterest(walk, interest)) {
        return false;
      }
      return true;
    }).toList();
    result.sort((a, b) => a.startTime.compareTo(b.startTime));
    return result;
  }

  List<Walk> proposedByCurrentUser() {
    final result = _walks.where((walk) {
      return walk.creatorUserId == currentUserId &&
          (walk.status == WalkStatus.proposed ||
              walk.status == WalkStatus.open);
    }).toList();
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Walk walkById(String walkId) {
    return _walks.firstWhere((walk) => walk.id == walkId);
  }

  Walk? maybeWalkById(String walkId) {
    for (final walk in _walks) {
      if (walk.id == walkId) return walk;
    }
    return null;
  }

  UserProfile? profileById(String userId) {
    return _profiles[userId];
  }

  bool isBlocked(String userId) {
    return _blockedUserIds.contains(userId) || _blockedByUserIds.contains(userId);
  }

  bool isFriend(String userId) {
    final record = _friendshipWith(userId);
    return record?.status == 'accepted';
  }

  bool hasSentArrivalNotice(String walkId) {
    final walk = maybeWalkById(walkId);
    return walk?.arrivedUserIds.contains(currentUserId) ?? false;
  }

  bool hasSentFriendRequestTo(String userId) {
    final record = _friendshipWith(userId);
    return record?.status == 'pending' &&
        record?.requesterUserId == currentUserId;
  }

  bool hasIncomingFriendRequestFrom(String userId) {
    final record = _friendshipWith(userId);
    return record?.status == 'pending' &&
        record?.recipientUserId == currentUserId;
  }

  List<Walk> friendsOpenWalks() {
    final friendIds = friendProfiles.map((profile) => profile.id).toSet();
    final result = _walks.where((walk) {
      if (walk.status != WalkStatus.open) return false;
      if (!friendIds.contains(walk.creatorUserId)) return false;
      if (walk.includesUser(currentUserId)) return false;
      if (walk.joinRequestIds.contains(currentUserId)) return false;
      if (!_creatorAvailable(walk)) return false;
      if (!_isVisibleForCurrentUser(walk)) return false;
      if (!_isAudienceVisibleForCurrentUser(walk)) return false;
      if (walk.participantIds.length >= walk.maxParticipants) return false;
      return true;
    }).toList();
    result.sort((a, b) => a.startTime.compareTo(b.startTime));
    return List.unmodifiable(result);
  }

  Future<void> sendFriendRequest(String userId) async {
    _ensureSignedIn();
    if (userId == currentUserId) return;
    if (isBlocked(userId)) {
      throw StateError('This user is unavailable.');
    }
    final profile = _profiles[userId];
    if (profile == null || profile.profileHidden) return;
    final existing = _friendshipWith(userId);
    if (existing?.status == 'accepted' || existing?.status == 'pending') {
      return;
    }

    final now = DateTime.now();
    final friendshipId = _friendshipId(currentUserId, userId);
    await _db!.collection('friendships').doc(friendshipId).set({
      'userIds': [currentUserId, userId],
      'requesterUserId': currentUserId,
      'recipientUserId': userId,
      'status': 'pending',
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    }, SetOptions(merge: true));

    await _addNotification(
      userId: userId,
      walkId: '',
      title: 'Friend request',
      body:
          '${currentProfile?.publicDisplayName ?? 'A walker'} wants to add you as a friend.',
      type: 'friend_request',
      actorUserId: currentUserId,
    );

    await _addNotification(
      userId: currentUserId,
      walkId: '',
      title: 'Friend request sent',
      body: 'Waiting for ${profile.publicDisplayName} to accept.',
      type: 'friend_request_sent',
    );
  }

  Future<void> acceptFriendRequest(String requesterUserId) async {
    _ensureSignedIn();
    final record = _friendshipWith(requesterUserId);
    if (record == null ||
        record.status != 'pending' ||
        record.recipientUserId != currentUserId) {
      return;
    }
    await _db!.collection('friendships').doc(record.id).update({
      'status': 'accepted',
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
    await _resolveFriendRequestNotifications(requesterUserId);
    await _addNotification(
      userId: requesterUserId,
      walkId: '',
      title: 'Friend request accepted',
      body:
          '${currentProfile?.publicDisplayName ?? 'A walker'} accepted your friend request.',
      type: 'friend_request_accepted',
      actorUserId: currentUserId,
    );
  }

  Future<void> rejectFriendRequest(String requesterUserId) async {
    _ensureSignedIn();
    final record = _friendshipWith(requesterUserId);
    if (record == null ||
        record.status != 'pending' ||
        record.recipientUserId != currentUserId) {
      return;
    }
    await _db!.collection('friendships').doc(record.id).update({
      'status': 'declined',
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
    await _resolveFriendRequestNotifications(requesterUserId);
  }

  Future<void> removeFriend(String userId) async {
    _ensureSignedIn();
    final record = _friendshipWith(userId);
    if (record == null) return;
    await _db!.collection('friendships').doc(record.id).delete();
  }

  Future<void> proposeWalk({
    required DateTime earliestStartTime,
    required DateTime latestFinishTime,
    required int preferredDurationMinutes,
    required int acceptableDurationMin,
    required int acceptableDurationMax,
    required String meetingPoint,
    required String groupType,
    required String pace,
    required String visibilityAudience,
    required int maxParticipants,
  }) async {
    _ensureSignedIn();
    _assertWalkDurationAvailable(
      earliestStartTime,
      latestFinishTime,
      preferredDurationMinutes: preferredDurationMinutes,
      acceptableDurationMin: acceptableDurationMin,
      acceptableDurationMax: acceptableDurationMax,
    );
    _assertNoOverlappingOpenProposal(
      earliestStartTime,
      latestFinishTime,
    );
    _assertRestWindowAvailable(
      earliestStartTime,
      action: 'create or join another walk',
    );
    final now = DateTime.now();
    final walkRef = _db!.collection('walks').doc();
    final normalizedGroupType =
        AppConstants.groupTypes.contains(groupType) ? groupType : 'One to One';
    final normalizedMaxParticipants =
        normalizedGroupType == 'Group'
            ? maxParticipants.clamp(3, 5).toInt()
            : 2;
    final walk = Walk(
      id: walkRef.id,
      title: 'Walk Proposal',
      startTime: earliestStartTime,
      endTime: latestFinishTime,
      durationMinutes: preferredDurationMinutes,
      acceptableDurationMin: acceptableDurationMin,
      acceptableDurationMax: acceptableDurationMax,
      meetingPoint: meetingPoint,
      groupType: normalizedGroupType,
      pace: pace,
      goals: const [],
      interests: const [],
      visibilityAudience: visibilityAudience,
      maxParticipants: normalizedMaxParticipants,
      mapAssetPath: AppConstants.mapAssetForMeetingPoint(meetingPoint),
      creatorUserId: currentUserId,
      participantIds: [currentUserId],
      joinRequestIds: const [],
      attendanceConfirmedIds: const [],
      extensionApprovalIds: const [],
      status: WalkStatus.open,
      hadCommitment: false,
      verificationLevel: 'future_verification_ready',
      createdAt: now,
      updatedAt: now,
    );
    await walkRef.set(_walkToMap(walk));
  }

  Future<void> editWalk(Walk updatedWalk) async {
    _ensureSignedIn();
    final existing = maybeWalkById(updatedWalk.id);
    if (existing == null ||
        !existing.canCreatorEdit ||
        existing.creatorUserId != currentUserId) {
      return;
    }
    _assertWalkDurationAvailable(
      updatedWalk.startTime,
      updatedWalk.endTime,
      preferredDurationMinutes: updatedWalk.durationMinutes,
      acceptableDurationMin: updatedWalk.acceptableDurationMin,
      acceptableDurationMax: updatedWalk.acceptableDurationMax,
    );
    _assertNoOverlappingOpenProposal(
      updatedWalk.startTime,
      updatedWalk.endTime,
      excludingWalkId: updatedWalk.id,
    );
    _assertRestWindowAvailable(
      updatedWalk.startTime,
      excludingWalkId: updatedWalk.id,
      action: 'move this walk',
    );
    final normalizedWalk = updatedWalk.copyWith(
      attendanceConfirmedIds:
          existing.status == WalkStatus.scheduled ? const [] : null,
      updatedAt: DateTime.now(),
    );
    await _db!.collection('walks').doc(updatedWalk.id).update(
          _walkToMap(normalizedWalk)..remove('createdAt'),
        );

    if (existing.status == WalkStatus.scheduled) {
      await _notifyParticipants(
        walk: normalizedWalk,
        title: 'Edit Walk',
        body:
            '${currentProfile?.publicDisplayName ?? 'The host'} updated ${normalizedWalk.title}.',
        type: 'walk_updated',
      );
    }
  }

  Future<void> deleteWalk(String walkId) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    if (!walk.canCreatorDelete || walk.creatorUserId != currentUserId) return;

    await _db!.collection('walks').doc(walkId).delete();
  }

  Future<void> requestToJoin(String walkId) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    if (walk.status != WalkStatus.open) return;
    if (walk.creatorUserId == currentUserId) return;
    if (walk.participantIds.contains(currentUserId)) return;
    if (walk.joinRequestIds.contains(currentUserId)) return;
    if (walk.participantIds.length >= walk.maxParticipants) {
      throw StateError('This walk is full.');
    }
    _assertRestWindowAvailable(
      walk.startTime,
      action: 'join another walk',
    );

    final now = DateTime.now();
    await _db!.collection('walks').doc(walkId).update({
      'joinRequestIds': FieldValue.arrayUnion([currentUserId]),
      'updatedAt': Timestamp.fromDate(now),
    });

    await _db!
        .collection('walk_join_requests')
        .doc('${walkId}_$currentUserId')
        .set({
      'walkId': walkId,
      'requesterUserId': currentUserId,
      'hostUserId': walk.creatorUserId,
      'status': 'pending',
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    }, SetOptions(merge: true));

    await _addNotification(
      userId: walk.creatorUserId,
      walkId: walkId,
      title: 'Join request',
      body:
          '${currentProfile?.publicDisplayName ?? 'A walker'} wants to join your walk.',
      type: 'join_request',
      actorUserId: currentUserId,
    );

    await _addNotification(
      userId: currentUserId,
      walkId: walkId,
      title: 'Join request sent',
      body: 'Waiting for the host to approve ${walk.displayTitle}.',
      type: 'join_request_sent',
    );
  }

  Future<void> cancelJoinRequest(String walkId) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    if (!walk.joinRequestIds.contains(currentUserId)) return;

    final now = DateTime.now();
    await _db!.collection('walks').doc(walkId).update({
      'joinRequestIds': FieldValue.arrayRemove([currentUserId]),
      'updatedAt': Timestamp.fromDate(now),
    });

    await _db!
        .collection('walk_join_requests')
        .doc('${walkId}_$currentUserId')
        .set({
      'walkId': walkId,
      'requesterUserId': currentUserId,
      'hostUserId': walk.creatorUserId,
      'status': 'cancelled',
      'updatedAt': Timestamp.fromDate(now),
    }, SetOptions(merge: true));

    await _resolveJoinRequestNotifications(walkId, currentUserId);
    await _addNotification(
      userId: walk.creatorUserId,
      walkId: walkId,
      title: 'Join request cancelled',
      body:
          '${currentProfile?.publicDisplayName ?? 'A walker'} cancelled their join request.',
      type: 'join_request_cancelled',
      actorUserId: currentUserId,
    );
  }

  Future<void> suggestWalkChange({
    required String walkId,
    required DateTime startTime,
    required DateTime endTime,
    required int durationMinutes,
    required String meetingPoint,
  }) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    if (walk.status != WalkStatus.open) return;
    if (walk.creatorUserId == currentUserId) return;
    if (walk.participantIds.contains(currentUserId)) return;

    _assertWalkDurationAvailable(
      startTime,
      endTime,
      preferredDurationMinutes: durationMinutes,
      acceptableDurationMin: durationMinutes,
      acceptableDurationMax: durationMinutes,
    );

    final now = DateTime.now();
    await _db!
        .collection('walk_change_suggestions')
        .doc('${walkId}_$currentUserId')
        .set({
      'walkId': walkId,
      'requesterUserId': currentUserId,
      'hostUserId': walk.creatorUserId,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'durationMinutes': durationMinutes,
      'meetingPoint': meetingPoint,
      'status': 'pending',
      'createdAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    }, SetOptions(merge: true));

    final timeFormat = DateFormat.jm();
    final oldTime =
        '${timeFormat.format(walk.startTime)} - ${timeFormat.format(walk.endTime)}';
    final newTime =
        '${timeFormat.format(startTime)} - ${timeFormat.format(endTime)}';

    var changes = '';
    if (walk.startTime != startTime || walk.endTime != endTime) {
      changes += 'Time: $oldTime -> $newTime';
    }
    if (walk.meetingPoint != meetingPoint) {
      if (changes.isNotEmpty) changes += '\n';
      changes += 'Point: ${walk.meetingPoint} -> $meetingPoint';
    }

    await _addNotification(
      userId: walk.creatorUserId,
      walkId: walkId,
      title: 'Proposed change',
      body:
          '${currentProfile?.publicDisplayName ?? 'A walker'} suggested changes:\n$changes',
      type: 'walk_change_suggestion',
      actorUserId: currentUserId,
    );

    await _addNotification(
      userId: currentUserId,
      walkId: walkId,
      title: 'Suggestion sent',
      body: 'The host can approve the change before you join.',
      type: 'walk_change_suggestion_sent',
    );
  }

  Future<void> approveWalkChangeSuggestion(String notificationId) async {
    _ensureSignedIn();
    final notification = _notifications.firstWhere(
      (item) => item.id == notificationId,
    );
    final requesterId = notification.actorUserId;
    if (requesterId == null) return;

    final walk = walkById(notification.walkId);
    if (walk.creatorUserId != currentUserId || walk.status != WalkStatus.open) {
      return;
    }

    final suggestionRef =
        _db!.collection('walk_change_suggestions').doc('${walk.id}_$requesterId');
    final suggestion = await suggestionRef.get();
    final data = suggestion.data();
    if (data == null || data['status'] == 'declined') return;

    final startTime = _date(data['startTime']);
    final endTime = _date(data['endTime']);
    final durationMinutes =
        (data['durationMinutes'] as num?)?.toInt() ?? walk.durationMinutes;
    final meetingPoint = data['meetingPoint'] as String? ?? walk.meetingPoint;
    _assertWalkDurationAvailable(
      startTime,
      endTime,
      preferredDurationMinutes: durationMinutes,
      acceptableDurationMin: durationMinutes,
      acceptableDurationMax: durationMinutes,
    );
    _assertNoOverlappingOpenProposal(
      startTime,
      endTime,
      excludingWalkId: walk.id,
    );
    _assertRestWindowAvailable(
      startTime,
      excludingWalkId: walk.id,
      action: 'move this walk',
    );

    await _db!.collection('walks').doc(walk.id).update({
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'durationMinutes': durationMinutes,
      'acceptableDurationMin': durationMinutes,
      'acceptableDurationMax': durationMinutes,
      'meetingPoint': meetingPoint,
      'mapAssetPath': AppConstants.mapAssetForMeetingPoint(meetingPoint),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });

    await suggestionRef.set({
      'status': 'accepted',
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    }, SetOptions(merge: true));

    await _db!.collection('notifications').doc(notificationId).update({
      'resolved': true,
    });

    await _addNotification(
      userId: requesterId,
      walkId: walk.id,
      title: 'Suggestion accepted',
      body: 'The proposal was updated. You can request to join now.',
      type: 'walk_change_suggestion_accepted',
    );
  }

  Future<void> rejectWalkChangeSuggestion(String notificationId) async {
    _ensureSignedIn();
    final notification = _notifications.firstWhere(
      (item) => item.id == notificationId,
    );
    final requesterId = notification.actorUserId;
    if (requesterId == null) return;

    final walk = walkById(notification.walkId);
    if (walk.creatorUserId != currentUserId) return;

    await _db!
        .collection('walk_change_suggestions')
        .doc('${walk.id}_$requesterId')
        .set({
      'status': 'declined',
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    }, SetOptions(merge: true));

    await _db!.collection('notifications').doc(notificationId).update({
      'resolved': true,
    });

    await _addNotification(
      userId: requesterId,
      walkId: walk.id,
      title: 'Suggestion declined',
      body: 'The host kept the current proposal details.',
      type: 'walk_change_suggestion_declined',
    );
  }

  Future<void> approveJoinRequest(String notificationId) async {
    _ensureSignedIn();
    final notification = _notifications.firstWhere(
      (item) => item.id == notificationId,
    );
    final requesterId = notification.actorUserId;
    if (requesterId == null) return;

    await approveJoinRequestFor(notification.walkId, requesterId);
  }

  Future<void> approveJoinRequestFor(
    String walkId,
    String requesterId,
  ) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    final canApprove =
        walk.status == WalkStatus.open || walk.status == WalkStatus.scheduled;
    if (walk.creatorUserId != currentUserId || !canApprove) {
      return;
    }
    if (walk.participantIds.length >= walk.maxParticipants) {
      await _resolveJoinRequestNotifications(walk.id, requesterId);
      await _db!
          .collection('walk_join_requests')
          .doc('${walk.id}_$requesterId')
          .set({
        'status': 'declined',
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      }, SetOptions(merge: true));
      await _addNotification(
        userId: requesterId,
        walkId: walk.id,
        title: 'Join request closed',
        body: '${walk.displayTitle} is full.',
        type: 'participation_rejected',
      );
      return;
    }

    final participants = {...walk.participantIds, requesterId}.toList();
    await _db!.collection('walks').doc(walk.id).update({
      'joinRequestIds': FieldValue.arrayRemove([requesterId]),
      'participantIds': participants,
      'status': WalkStatus.scheduled.name,
      'hadCommitment': true,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });

    await _resolveJoinRequestNotifications(walk.id, requesterId);

    await _db!
        .collection('walk_join_requests')
        .doc('${walk.id}_$requesterId')
        .set({
      'status': 'accepted',
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    }, SetOptions(merge: true));

    await _addNotification(
      userId: requesterId,
      walkId: walk.id,
      title: 'Participation approved',
      body: '${walk.displayTitle} moved to Scheduled Walks.',
      type: 'participation_confirmation',
    );
  }

  Future<void> rejectJoinRequest(String notificationId) async {
    _ensureSignedIn();
    final notification = _notifications.firstWhere(
      (item) => item.id == notificationId,
    );
    final requesterId = notification.actorUserId;
    if (requesterId == null) return;

    await rejectJoinRequestFor(notification.walkId, requesterId);
  }

  Future<void> rejectJoinRequestFor(
    String walkId,
    String requesterId,
  ) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    if (walk.creatorUserId != currentUserId) return;

    await _db!.collection('walks').doc(walk.id).update({
      'joinRequestIds': FieldValue.arrayRemove([requesterId]),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });

    await _resolveJoinRequestNotifications(walk.id, requesterId);

    await _db!
        .collection('walk_join_requests')
        .doc('${walk.id}_$requesterId')
        .set({
      'status': 'declined',
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    }, SetOptions(merge: true));

    await _addNotification(
      userId: requesterId,
      walkId: walk.id,
      title: 'Participation not approved',
      body: 'Your request to join ${walk.displayTitle} was not approved.',
      type: 'participation_rejected',
    );
  }

  Future<void> confirmAttendance(String walkId) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    if (walk.status != WalkStatus.scheduled) return;
    if (!walk.includesUser(currentUserId)) return;
    if (walk.attendanceConfirmedIds.contains(currentUserId)) return;
    await _db!.collection('walks').doc(walkId).update({
      'attendanceConfirmedIds': FieldValue.arrayUnion([currentUserId]),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });

    await _notifyParticipants(
      walk: walk,
      title: 'Confirm Attendance',
      body:
          '${currentProfile?.publicDisplayName ?? 'A participant'} confirmed attendance for ${walk.displayTitle}.',
      type: 'attendance_confirmation',
      excludeUserId: currentUserId,
    );
  }

  Future<void> cancelParticipation(String walkId) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    final hostCancellingCommittedOpen = walk.creatorUserId == currentUserId &&
        walk.status == WalkStatus.open &&
        walk.hasParticipantCommitment;
    if (walk.status != WalkStatus.scheduled && !hostCancellingCommittedOpen) {
      return;
    }
    if (!walk.includesUser(currentUserId)) return;
    final now = DateTime.now();

    if (walk.creatorUserId != currentUserId) {
      final participants = walk.participantIds
          .where((userId) => userId != currentUserId)
          .toList();
      final confirmations = walk.attendanceConfirmedIds
          .where((userId) => userId != currentUserId)
          .toList();
      final status =
          participants.length < 2 ? WalkStatus.open : WalkStatus.scheduled;

      await _db!.collection('walks').doc(walkId).update({
        'participantIds': participants,
        'attendanceConfirmedIds': confirmations,
        'status': status.name,
        'updatedAt': Timestamp.fromDate(now),
      });

      await _addNotification(
        userId: walk.creatorUserId,
        walkId: walkId,
        title: 'Participation cancelled',
        body:
            '${currentProfile?.publicDisplayName ?? 'A participant'} cancelled participation in ${walk.displayTitle}.',
        type: 'participant_cancelled',
        actorUserId: currentUserId,
      );
      return;
    }

    // Host is cancelling
    final otherParticipants =
        walk.participantIds.where((id) => id != currentUserId).toList();
    if (otherParticipants.isNotEmpty) {
      final newHostId = otherParticipants.first;
      await _db!.collection('walks').doc(walkId).update({
        'creatorUserId': newHostId,
        'participantIds': otherParticipants,
        'updatedAt': Timestamp.fromDate(now),
      });
      await _notifyParticipants(
        walk: walk,
        title: 'Host Transfer',
        body: 'The host left. ${profileById(newHostId)?.publicDisplayName ?? 'Another walker'} is now the host.',
        type: 'host_transfer',
        excludeUserId: currentUserId,
      );
      return;
    }

    await _db!.collection('walks').doc(walkId).update({
      'status': WalkStatus.cancelled.name,
      'cancelledAt': Timestamp.fromDate(now),
      'updatedAt': Timestamp.fromDate(now),
    });
    await _notifyParticipants(
      walk: walk,
      title: 'Cancel Walk',
      body: '${walk.displayTitle} was cancelled and kept in history.',
      type: 'cancellation',
    );
  }

  Future<void> suggestChange(String walkId) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    await _addNotification(
      userId: walk.creatorUserId,
      walkId: walkId,
      title: 'Suggest Change',
      body:
          '${currentProfile?.publicDisplayName ?? 'A participant'} suggested a time or meeting point change for ${walk.displayTitle}.',
      type: 'schedule_change',
      actorUserId: currentUserId,
    );
  }

  Future<void> coordinateMeetingPoint(String walkId) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    if (!walk.includesUser(currentUserId)) return;
    await _notifyParticipants(
      walk: walk,
      title: 'Coordinate Meeting Point',
      body:
          '${currentProfile?.publicDisplayName ?? 'A participant'} requested meeting point coordination for ${walk.displayTitle}.',
      type: 'meeting_point_coordination',
      excludeUserId: currentUserId,
    );
  }

  Future<void> sendArrivalNotice(String walkId) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    if (!walk.includesUser(currentUserId)) return;
    if (walk.arrivedUserIds.contains(currentUserId)) return;

    await _db!.collection('walks').doc(walkId).update({
      'arrivedUserIds': FieldValue.arrayUnion([currentUserId]),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });

    await _notifyParticipants(
      walk: walk,
      title: 'Arrival Notice',
      body:
          '${currentProfile?.publicDisplayName ?? 'A participant'} arrived at ${walk.meetingPoint}.',
      type: 'arrival_notice',
      excludeUserId: currentUserId,
    );
  }

  Future<void> startWalk(String walkId) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    final now = DateTime.now();
    if (walk.status != WalkStatus.scheduled) return;

    if (walk.creatorUserId != currentUserId) {
      throw StateError('Only the host can start the walk.');
    }

    if (walk.participantIds.length < 2) {
      throw StateError(
          'A walk needs the host and at least one joiner before it can start.');
    }

    final otherParticipants =
        walk.participantIds.where((id) => id != walk.creatorUserId);
    final allOthersConfirmed =
        otherParticipants.every((id) => walk.attendanceConfirmedIds.contains(id));

    if (!allOthersConfirmed) {
      throw StateError(
          'Wait for all participants to confirm attendance before starting.');
    }

    if (!WalkVerificationService.canStartWithinAvailability(
      now: now,
      earliestStart: walk.startTime,
      latestFinish: walk.endTime,
    )) {
      throw StateError(
          'Start is available only during the walk availability window.');
    }
    final maxEnd = now.add(
      const Duration(minutes: AppConstants.walkMaxDurationMinutes),
    );
    final activeEnd = walk.endTime.isAfter(maxEnd) ? maxEnd : walk.endTime;
    final activeDurationMinutes = activeEnd
        .difference(now)
        .inMinutes
        .clamp(0, AppConstants.walkMaxDurationMinutes)
        .toInt();

    await _db!.collection('walks').doc(walkId).update({
      'attendanceConfirmedIds':
          FieldValue.arrayUnion([currentUserId]),
      'status': WalkStatus.active.name,
      'startedAt': Timestamp.fromDate(now),
      'endTime': Timestamp.fromDate(activeEnd),
      'durationMinutes': activeDurationMinutes,
      'joinRequestIds': const <String>[],
      'extensionApprovalIds': const [],
      'integrityFlag': WalkVerificationService.startIntegrityFlag(),
      'updatedAt': Timestamp.fromDate(now),
    });

    await _closePendingJoinRequestsForStartedWalk(walk);

    await _notifyParticipants(
      walk: walk,
      title: 'Walk started',
      body: '${walk.displayTitle} is active now.',
      type: 'walk_started',
    );
  }

  Future<void> approveWalkExtension(String walkId) async {
    _ensureSignedIn();
    final walkRef = _db!.collection('walks').doc(walkId);
    await _db!.runTransaction((transaction) async {
      final snap = await transaction.get(walkRef);
      final data = snap.data() ?? const <String, dynamic>{};
      final status = data['status'] as String?;
      final participantIds = _strings(data['participantIds']);
      if (status != WalkStatus.active.name) {
        throw StateError('Only active walks can be extended.');
      }
      if (!participantIds.contains(currentUserId)) {
        throw StateError('Only walk participants can approve an extension.');
      }

      final startedAt = _nullableDate(data['startedAt']) ??
          _date(data['startTime']);
      final currentEnd = _date(data['endTime']);
      final maxEnd = startedAt.add(
        const Duration(minutes: AppConstants.walkMaxDurationMinutes),
      );
      if (!currentEnd.isBefore(maxEnd)) {
        throw StateError('This walk is already at the 2 hour limit.');
      }

      final approvals = _strings(data['extensionApprovalIds']).toSet()
        ..add(currentUserId);
      final requiredApprovals = participantIds.length <
              AppConstants.walkExtensionApprovalCount
          ? participantIds.length
          : AppConstants.walkExtensionApprovalCount;
      final now = DateTime.now();

      if (approvals.length >= requiredApprovals) {
        final requestedEnd = currentEnd.add(
          const Duration(minutes: AppConstants.walkExtensionMinutes),
        );
        final newEnd = requestedEnd.isAfter(maxEnd) ? maxEnd : requestedEnd;
        final durationMinutes = newEnd
            .difference(startedAt)
            .inMinutes
            .clamp(0, AppConstants.walkMaxDurationMinutes)
            .toInt();
        final acceptableMax =
            ((data['acceptableDurationMax'] as num?)?.toInt() ?? 0);
        transaction.update(walkRef, {
          'endTime': Timestamp.fromDate(newEnd),
          'durationMinutes': durationMinutes,
          'acceptableDurationMax':
              acceptableMax < durationMinutes ? durationMinutes : acceptableMax,
          'extensionApprovalIds': const <String>[],
          'updatedAt': Timestamp.fromDate(now),
        });
      } else {
        transaction.update(walkRef, {
          'extensionApprovalIds': approvals.toList(),
          'updatedAt': Timestamp.fromDate(now),
        });
      }
    });
  }

  Future<void> finishWalk(String walkId, {bool force = false}) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    if (walk.status != WalkStatus.active) return;
    if (!walk.includesUser(currentUserId) && !force) return;

    if (!force) {
      final approvals = walk.finishApprovedIds.toSet()..add(currentUserId);
      final requiredApprovals = walk.participantIds.length;

      if (approvals.length < requiredApprovals) {
        await _db!.collection('walks').doc(walkId).update({
          'finishApprovedIds': approvals.toList(),
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
        await _notifyParticipants(
          walk: walk,
          title: 'Finish Walk Request',
          body:
              '${currentProfile?.publicDisplayName ?? 'A participant'} wants to finish the walk.',
          type: 'finish_request',
          excludeUserId: currentUserId,
        );
        return;
      }
    }

    final now = DateTime.now();
    final actualMinutes = _actualWalkingTimeMin(walk, completedAt: now);
    final integrityFlag = WalkVerificationService.completionIntegrityFlag(
      actualMinutes: actualMinutes,
    );

    await _db!.collection('walks').doc(walkId).update({
      'status': WalkStatus.completed.name,
      'completedAt': Timestamp.fromDate(now),
      'integrityFlag': integrityFlag,
      'finishApprovedIds': const <String>[],
      'updatedAt': Timestamp.fromDate(now),
    });

    for (final userId in walk.participantIds) {
      await _db!.collection('cu_history').add({
        'userId': userId,
        'walkId': walkId,
        'status': 'completed',
        'creditedMinutes': actualMinutes,
        'integrityFlag': integrityFlag,
        'createdAt': Timestamp.fromDate(now),
      });
    }

    await _notifyParticipants(
      walk: walk,
      title: 'Walk completed',
      body:
          '${walk.displayTitle} was marked completed and the history was updated.',
      type: 'completion',
    );
  }

  Future<void> leaveWalk(String walkId) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    if (!walk.includesUser(currentUserId)) return;

    if (walk.status == WalkStatus.active) {
      if (walk.participantIds.length <= 2) {
        await finishWalk(walkId, force: true);
        return;
      }

      final otherParticipants =
          walk.participantIds.where((id) => id != currentUserId).toList();
      final updates = <String, dynamic>{
        'participantIds': otherParticipants,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      };
      if (walk.creatorUserId == currentUserId) {
        updates['creatorUserId'] = otherParticipants.first;
      }
      await _db!.collection('walks').doc(walkId).update(updates);
      return;
    }

    await _addNotification(
      userId: walk.creatorUserId,
      walkId: walkId,
      title: 'Leave Walk',
      body:
          '${currentProfile?.publicDisplayName ?? 'A participant'} left ${walk.displayTitle}.',
      type: 'leave_walk',
      actorUserId: currentUserId,
    );
  }

  List<WalkMessage> messagesForWalk(String walkId) {
    final messages = List<WalkMessage>.from(_messages[walkId] ?? const []);
    messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return List.unmodifiable(messages);
  }

  Future<void> addMessage(String walkId, String text) async {
    _ensureSignedIn();
    if (text.trim().isEmpty) return;
    final now = DateTime.now();
    await _db!.collection('walk_messages').add({
      'walkId': walkId,
      'senderUserId': currentUserId,
      'text': text.trim(),
      'createdAt': Timestamp.fromDate(now),
    });
  }

  Future<void> blockParticipant(String userId) async {
    _ensureSignedIn();
    if (userId == currentUserId) return;

    final friendshipId = _friendshipId(currentUserId, userId);
    await _db!.collection('friendships').doc(friendshipId).delete();

    await _db!.collection('blocks').doc('${currentUserId}_$userId').set({
      'blockerUserId': currentUserId,
      'blockedUserId': userId,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    });

    final sharedWalks = _walks.where((walk) {
      return (walk.status == WalkStatus.scheduled ||
              walk.status == WalkStatus.active) &&
          walk.includesUser(currentUserId) &&
          walk.includesUser(userId);
    }).toList();

    for (final walk in sharedWalks) {
      if (walk.participantIds.length <= 2) {
        await finishWalk(walk.id, force: true);
      } else {
        if (walk.creatorUserId == userId) {
          await _transferHostAndLeave(walk, userId);
        } else if (walk.creatorUserId == currentUserId) {
          final participants =
              walk.participantIds.where((id) => id != userId).toList();
          await _db!.collection('walks').doc(walk.id).update({
            'participantIds': participants,
            'updatedAt': Timestamp.fromDate(DateTime.now()),
          });
        }
      }
    }

    _blockedUserIds.add(userId);
    notifyListeners();
  }

  Future<void> _transferHostAndLeave(Walk walk, String leavingUserId) async {
    final otherParticipants =
        walk.participantIds.where((id) => id != leavingUserId).toList();
    if (otherParticipants.isEmpty) {
      await _db!.collection('walks').doc(walk.id).update({
        'status': WalkStatus.cancelled.name,
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      });
      return;
    }

    final newHostId = otherParticipants.first;
    await _db!.collection('walks').doc(walk.id).update({
      'creatorUserId': newHostId,
      'participantIds': otherParticipants,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> reportParticipant({
    required String walkId,
    required String userId,
    required String reason,
  }) async {
    _ensureSignedIn();
    if (userId == currentUserId) return;
    await _db!.collection('reports').add({
      'walkId': walkId,
      'reporterUserId': currentUserId,
      'reportedUserId': userId,
      'reason': reason,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> rateParticipant({
    required String walkId,
    required String ratedUserId,
    required List<String> tags,
  }) async {
    _ensureSignedIn();
    final walk = walkById(walkId);
    if (walk.status != WalkStatus.completed) return;
    if (ratedUserId == currentUserId) return;
    if (!walk.includesUser(currentUserId) || !walk.includesUser(ratedUserId)) {
      return;
    }
    final cleanTags = tags
        .where(AppConstants.positiveRatingTags.contains)
        .toSet()
        .toList();
    if (cleanTags.isEmpty) {
      throw StateError('Choose at least one positive rating.');
    }
    final multiplier = _ratingMultiplierForTags(cleanTags);
    final ratingId = '${walkId}_${currentUserId}_$ratedUserId';
    final ratingRef = _db!.collection('ratings').doc(ratingId);
    final existing = await ratingRef.get();

    await ratingRef.set({
      'walkId': walkId,
      'raterUserId': currentUserId,
      'ratedUserId': ratedUserId,
      'tags': cleanTags,
      'ratingMultiplier': multiplier,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    }, SetOptions(merge: true));

    final profileUpdate = <String, dynamic>{
      'positiveRatingTags': FieldValue.arrayUnion(cleanTags),
    };
    if (!existing.exists) {
      profileUpdate['positiveRatingCount'] = FieldValue.increment(1);
    }
    await _db!.collection('users').doc(ratedUserId).set(
          profileUpdate,
          SetOptions(merge: true),
        );
  }

  bool hasRated(String walkId, String ratedUserId) {
    return _ratingKeysGiven.contains('${walkId}_${currentUserId}_$ratedUserId');
  }

  Future<void> resolveNotification(String notificationId) async {
    _ensureSignedIn();
    await markNotificationAsRead(notificationId);
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    _ensureSignedIn();
    await _db!.collection('notifications').doc(notificationId).update({
      'isRead': true,
    });
  }

  double ceuForWalk(Walk walk) {
    if (walk.integrityFlag == 'obvious_abuse_under_5_min') return 0;
    final actualWalkingTimeMin = _actualWalkingTimeMin(walk);
    if (actualWalkingTimeMin < 5) return 0;
    final creditedWalkingTimeMin =
        actualWalkingTimeMin * _contextMultiplier(walk);
    final multiplier = _ratingMultiplierForWalk(walk.id);
    return (creditedWalkingTimeMin / 30) * multiplier;
  }

  void _listenToAuth() {
    _authSubscription = _auth!.authStateChanges().listen((user) async {
      await _cancelDataSubscriptions();
      currentUserId = user?.uid ?? '';
      _signedIn = user != null;
      _email = user?.email ?? '';
      _verified = (user?.emailVerified ?? false) ||
          (user?.phoneNumber?.isNotEmpty ?? false);
      _profileSetupComplete = false;
      _notificationPopupsReady = false;
      _phoneVerificationId = '';
      _profiles.clear();
      _walks.clear();
      _notifications.clear();
      _messages.clear();
      _blockedUserIds.clear();
      _ratingsReceived.clear();
      _ratingKeysGiven.clear();
      _friendships.clear();

      if (user != null) {
        _booting = true; // Keep booting true while loading data
        _listenToUserData(user.uid);
      } else {
        _booting = false;
      }
      notifyListeners();
    });
  }

  void _listenToUserData(String userId) {
    _configSubscription = _db!.collection('app_settings').doc('config').snapshots().listen((snap) {
      if (snap.exists) {
        _config = AppConfig.fromMap(snap.data()!);
        notifyListeners();
      } else {
        // Initialize defaults in Firestore if not present
        _db!.collection('app_settings').doc('config').set(AppConfig.defaults.toMap());
      }
    });

    _profilesSubscription = _db!.collection('users').snapshots().listen((snap) {
      _profiles
        ..clear()
        ..addEntries(
          snap.docs.map((doc) => MapEntry(doc.id, _profileFromDoc(doc))),
        );
      _profileSetupComplete =
          _profiles[userId]?.profileSetupComplete ?? false;
      _booting = false; // Data is ready
      notifyListeners();
    });
    });

    _walksSubscription = _db!.collection('walks').snapshots().listen((snap) {
      final oldWalks = List<Walk>.from(_walks);
      _walks
        ..clear()
        ..addAll(snap.docs.map(_walkFromDoc));

      for (final walk in _walks) {
        final now = DateTime.now();

        // Auto-close expired walks
        if (walk.status == WalkStatus.active && walk.endTime.isBefore(now)) {
          unawaited(finishWalk(walk.id, force: true));
          continue;
        }

        final oldWalk = oldWalks.cast<Walk?>().firstWhere(
              (w) => w?.id == walk.id,
              orElse: () => null,
            );
        if (oldWalk != null && walk.status == WalkStatus.active) {
          final remaining = walk.endTime.difference(now);
          final oldRemaining = oldWalk.endTime.difference(now);

          if (remaining.inMinutes <= 5 && oldRemaining.inMinutes > 5) {
            if (walk.includesUser(currentUserId)) {
              unawaited(
                NotificationPermissionService.showLocalNotification(
                  title: 'Walk Ending Soon',
                  body:
                      '${walk.displayTitle} ends in 5 minutes. You can now request an extension.',
                ),
              );
            }
          }
        }
      }
      notifyListeners();
    });

    _notificationsSubscription = _db!
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .listen((snap) {
      final addedNotifications = snap.docChanges
          .where((change) => change.type == DocumentChangeType.added)
          .map((change) => _notificationFromDoc(change.doc))
          .where((notification) => !notification.resolved)
          .toList();

      _notifications
        ..clear()
        ..addAll(snap.docs.map(_notificationFromDoc));

      if (_notificationPopupsReady) {
        for (final notification in addedNotifications) {
          unawaited(
            NotificationPermissionService.showLocalNotification(
              title: notification.title,
              body: notification.body,
            ),
          );
        }
      } else {
        _notificationPopupsReady = true;
      }

      notifyListeners();
    });

    _messagesSubscription =
        _db!.collection('walk_messages').snapshots().listen((snap) {
      _messages.clear();
      for (final doc in snap.docs) {
        final message = _messageFromDoc(doc);
        _messages.putIfAbsent(message.walkId, () => []).add(message);
      }
      notifyListeners();
    });

    _blocksSubscription = _db!
        .collection('blocks')
        .where('blockerUserId', isEqualTo: userId)
        .snapshots()
        .listen((snap) {
      _blockedUserIds
        ..clear()
        ..addAll(
          snap.docs
              .map((doc) => doc.data()['blockedUserId'])
              .whereType<String>(),
        );
      notifyListeners();
    });

    _db!
        .collection('blocks')
        .where('blockedUserId', isEqualTo: userId)
        .snapshots()
        .listen((snap) {
      _blockedByUserIds
        ..clear()
        ..addAll(
          snap.docs
              .map((doc) => doc.data()['blockerUserId'])
              .whereType<String>(),
        );
      notifyListeners();
    });

    _ratingsReceivedSubscription = _db!
        .collection('ratings')
        .where('ratedUserId', isEqualTo: userId)
        .snapshots()
        .listen((snap) {
      _ratingsReceived
        ..clear()
        ..addAll(snap.docs.map(_ratingFromDoc));
      notifyListeners();
    });

    _ratingsGivenSubscription = _db!
        .collection('ratings')
        .where('raterUserId', isEqualTo: userId)
        .snapshots()
        .listen((snap) {
      _ratingKeysGiven
        ..clear()
        ..addAll(snap.docs.map((doc) => doc.id));
      notifyListeners();
    });

    _friendshipsSubscription = _db!
        .collection('friendships')
        .where('userIds', arrayContains: userId)
        .snapshots()
        .listen((snap) {
      _friendships
        ..clear()
        ..addEntries(
          snap.docs.map((doc) => MapEntry(doc.id, _friendshipFromDoc(doc))),
        );
      notifyListeners();
    });
  }

  Future<void> _cancelDataSubscriptions() async {
    await _configSubscription?.cancel();
    await _profilesSubscription?.cancel();
    await _walksSubscription?.cancel();
    await _notificationsSubscription?.cancel();
    await _messagesSubscription?.cancel();
    await _blocksSubscription?.cancel();
    await _ratingsReceivedSubscription?.cancel();
    await _ratingsGivenSubscription?.cancel();
    await _friendshipsSubscription?.cancel();
    _profilesSubscription = null;
    _walksSubscription = null;
    _notificationsSubscription = null;
    _messagesSubscription = null;
    _blocksSubscription = null;
    _ratingsReceivedSubscription = null;
    _ratingsGivenSubscription = null;
    _friendshipsSubscription = null;
  }

  bool _isVisibleForCurrentUser(Walk walk) {
    if (isBlocked(walk.creatorUserId)) return false;
    return !walk.participantIds.any(isBlocked);
  }

  bool _creatorAvailable(Walk walk) {
    final creator = _profiles[walk.creatorUserId];
    return creator != null && !creator.profileHidden;
  }

  void _assertRestWindowAvailable(
    DateTime candidateStartTime, {
    String? excludingWalkId,
    required String action,
  }) {
    final conflict = _walks.any((walk) {
      if (walk.id == excludingWalkId) return false;
      if (!walk.includesUser(currentUserId)) return false;
      if (walk.status == WalkStatus.cancelled) return false;
      final gap = candidateStartTime.difference(walk.startTime).abs();
      return gap < Duration(hours: _config.walkRestWindowHours);
    });

    if (conflict) {
      throw StateError(
        'Please rest for ${_config.walkRestWindowHours} hours between walks before you $action.',
      );
    }
  }

  void _assertVisibilityCooldown(DateTime? lastChangedAt) {
    if (lastChangedAt == null) return;
    final availableAt = lastChangedAt.add(
      Duration(hours: _config.profileVisibilityCooldownHours),
    );
    if (!DateTime.now().isBefore(availableAt)) return;
    final hoursLeft =
        availableAt.difference(DateTime.now()).inHours.clamp(
              1,
              _config.profileVisibilityCooldownHours,
            );
    throw StateError(
      'Please wait $hoursLeft more hour${hoursLeft == 1 ? '' : 's'} before changing profile visibility again.',
    );
  }

  void _assertNoOverlappingOpenProposal(
    DateTime startTime,
    DateTime endTime, {
    String? excludingWalkId,
  }) {
    final conflict = _walks.any((walk) {
      if (walk.id == excludingWalkId) return false;
      if (walk.creatorUserId != currentUserId) return false;
      if (walk.status != WalkStatus.open &&
          walk.status != WalkStatus.proposed) {
        return false;
      }
      return startTime.isBefore(walk.endTime) &&
          endTime.isAfter(walk.startTime);
    });

    if (conflict) {
      throw StateError(
        'You already have an open proposal during this time. Edit or delete it before publishing another.',
      );
    }
  }

  void _assertWalkDurationAvailable(
    DateTime startTime,
    DateTime endTime, {
    required int preferredDurationMinutes,
    required int acceptableDurationMin,
    required int acceptableDurationMax,
  }) {
    if (!endTime.isAfter(startTime)) {
      throw StateError('Latest finish time must be after earliest start time.');
    }
    if (endTime.difference(startTime) >
        Duration(minutes: _config.walkMaxDurationMinutes)) {
      throw StateError('Walk time can be at most ${_config.walkMaxDurationMinutes} minutes.');
    }
    if (preferredDurationMinutes > _config.walkMaxDurationMinutes ||
        acceptableDurationMax > _config.walkMaxDurationMinutes) {
      throw StateError('Walk duration can be at most ${_config.walkMaxDurationMinutes} minutes.');
    }
    if (acceptableDurationMin > acceptableDurationMax) {
      throw StateError('Acceptable duration range is not valid.');
    }
  }

  bool _isAudienceVisibleForCurrentUser(Walk walk) {
    if (walk.creatorUserId == currentUserId) return true;
    switch (walk.visibilityAudience) {
      case 'Everyone':
        return true;
      case 'New People':
        return !_hasWalkedWith(walk.creatorUserId);
      case 'People I Walked With Before':
        return _hasWalkedWith(walk.creatorUserId);
      case 'Favorites':
        return isFriend(walk.creatorUserId);
      default:
        return true;
    }
  }

  bool _hasWalkedWith(String userId) {
    return _walks.any((walk) {
      return walk.status == WalkStatus.completed &&
          walk.includesUser(currentUserId) &&
          walk.includesUser(userId);
    });
  }

  _FriendshipRecord? _friendshipWith(String userId) {
    final id = _friendshipId(currentUserId, userId);
    return _friendships[id];
  }

  String _friendshipId(String firstUserId, String secondUserId) {
    final ids = [firstUserId, secondUserId]..sort();
    return '${ids.first}_${ids.last}';
  }

  Future<void> _resolveFriendRequestNotifications(String requesterUserId) async {
    final notifications = _notifications.where((notification) {
      return notification.type == 'friend_request' &&
          notification.actorUserId == requesterUserId &&
          !notification.resolved;
    }).toList();
    for (final notification in notifications) {
      await _db!.collection('notifications').doc(notification.id).update({
        'resolved': true,
      });
    }
  }

  Future<void> _resolveJoinRequestNotifications(
    String walkId,
    String requesterUserId,
  ) async {
    final notifications = _notifications.where((notification) {
      return notification.type == 'join_request' &&
          notification.walkId == walkId &&
          notification.actorUserId == requesterUserId &&
          !notification.resolved;
    }).toList();
    for (final notification in notifications) {
      await _db!.collection('notifications').doc(notification.id).update({
        'resolved': true,
      });
    }
  }

  Future<void> _closePendingJoinRequestsForStartedWalk(Walk walk) async {
    for (final requesterId in walk.joinRequestIds) {
      await _resolveJoinRequestNotifications(walk.id, requesterId);
      await _db!
          .collection('walk_join_requests')
          .doc('${walk.id}_$requesterId')
          .set({
        'status': 'closed',
        'updatedAt': Timestamp.fromDate(DateTime.now()),
      }, SetOptions(merge: true));
      await _addNotification(
        userId: requesterId,
        walkId: walk.id,
        title: 'Join request closed',
        body: '${walk.displayTitle} already started.',
        type: 'participation_rejected',
      );
    }
  }

  bool _walkMatchesInterest(Walk walk, String interest) {
    if (walk.interests.contains(interest)) return true;
    final creator = _profiles[walk.creatorUserId];
    return creator != null &&
        creator.interestsVisible &&
        creator.interests.contains(interest);
  }

  bool _walkMatchesGoal(Walk walk, String goal) {
    final creator = _profiles[walk.creatorUserId];
    return creator != null &&
        creator.walkingGoalsVisible &&
        creator.walkingGoals.contains(goal);
  }

  Future<void> _notifyParticipants({
    required Walk walk,
    required String title,
    required String body,
    required String type,
    String? excludeUserId,
  }) async {
    final recipients = walk.participantIds.toSet();
    if (excludeUserId != null) recipients.remove(excludeUserId);
    for (final userId in recipients) {
      await _addNotification(
        userId: userId,
        walkId: walk.id,
        title: title,
        body: body,
        type: type,
      );
    }
  }

  Future<void> _addNotification({
    required String userId,
    required String walkId,
    required String title,
    required String body,
    required String type,
    String? actorUserId,
  }) async {
    await _db!.collection('notifications').add({
      'userId': userId,
      'walkId': walkId,
      'title': title,
      'body': body,
      'type': type,
      'actorUserId': actorUserId,
      'resolved': false,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> _sendWelcomeNotification(String? userId) async {
    if (userId == null || userId.isEmpty) return;
    await _addNotification(
      userId: userId,
      walkId: '',
      title: 'Welcome to Walk With Me',
      body:
          'Your account is ready. Complete your profile, then propose or join a campus walk.',
      type: 'welcome',
    );
  }

  Future<void> _sendWelcomeNotificationForNewUser(
    UserCredential credentials,
  ) async {
    if (credentials.additionalUserInfo?.isNewUser ?? false) {
      await _sendWelcomeNotification(credentials.user?.uid);
    }
  }

  UserProfile _profileFromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final accessibilityPreferences = _strings(data['accessibilityPreferences'])
        .where((item) => item != 'None')
        .toList();
    return UserProfile(
      id: doc.id,
      email: data['email'] as String? ?? '',
      fullName: data['fullName'] as String? ?? '',
      fullNameVisible: false,
      alias: data['alias'] as String? ?? 'Walker',
      aliasVisible: data['aliasVisible'] as bool? ?? true,
      dateOfBirth: _nullableDate(data['dateOfBirth']),
      ageVisibility: _ageVisibility(data['ageVisibility'] as String?),
      dateOfBirthVisible: data['dateOfBirthVisible'] as bool? ?? false,
      gender: data['gender'] as String? ?? AppConstants.genders.last,
      genderVisible: data['genderVisible'] as bool? ?? false,
      profileHidden: data['profileHidden'] as bool? ?? false,
      interests: _strings(data['interests']),
      interestsVisible: data['interestsVisible'] as bool? ?? true,
      languages: _strings(data['languages']),
      languagesVisible: data['languagesVisible'] as bool? ?? true,
      walkingGoals: _strings(data['walkingGoals']).isEmpty
          ? _strings(data['conversationTopics'])
          : _strings(data['walkingGoals']),
      walkingGoalsVisible: data['walkingGoalsVisible'] as bool? ?? true,
      accessibilityPreferences: accessibilityPreferences,
      accessibilityVisible: accessibilityPreferences.isNotEmpty,
      relationshipIntent: data['relationshipIntent'] as String? ??
          AppConstants.relationshipIntentOptions.last,
      relationshipIntentVisible:
          data['relationshipIntentVisible'] as bool? ?? false,
      profilePhotoUrl: data['profilePhotoUrl'] as String? ?? '',
      positiveRatingTags: _strings(data['positiveRatingTags']),
      positiveRatingCount:
          (data['positiveRatingCount'] as num?)?.toInt() ?? 0,
      communityGuidelinesAccepted:
          data['communityGuidelinesAccepted'] as bool? ?? false,
      profileSetupComplete: data['profileSetupComplete'] as bool? ??
          ((data['alias'] as String?)?.isNotEmpty ?? false),
      memberSince: _date(data['memberSince']),
      visibilityLastChangedAt: _nullableDate(data['visibilityLastChangedAt']),
    );
  }

  Map<String, dynamic> _profileToMap(UserProfile profile) {
    return {
      'email': profile.email,
      'fullName': profile.fullName,
      'fullNameVisible': false,
      'alias': profile.alias,
      'aliasVisible': profile.aliasVisible,
      'dateOfBirth': profile.dateOfBirth == null
          ? null
          : Timestamp.fromDate(profile.dateOfBirth!),
      'ageVisibility': profile.ageVisibility.name,
      'dateOfBirthVisible': profile.dateOfBirthVisible,
      'gender': profile.gender,
      'genderVisible': profile.genderVisible,
      'profileHidden': profile.profileHidden,
      'interests': _customizedValues(profile.interests),
      'interestsVisible': profile.interestsVisible,
      'languages': _customizedValues(profile.languages),
      'languagesVisible': profile.languagesVisible,
      'walkingGoals': profile.walkingGoals,
      'walkingGoalsVisible': profile.walkingGoalsVisible,
      'accessibilityPreferences':
          _customizedValues(profile.accessibilityPreferences)
              .where((item) => item != 'None')
              .toList(),
      'accessibilityVisible': _customizedValues(profile.accessibilityPreferences)
          .where((item) => item != 'None')
          .isNotEmpty,
      'relationshipIntent': profile.relationshipIntent,
      'relationshipIntentVisible': profile.relationshipIntentVisible,
      'profilePhotoUrl': profile.profilePhotoUrl,
      'positiveRatingTags': profile.positiveRatingTags,
      'positiveRatingCount': profile.positiveRatingCount,
      'communityGuidelinesAccepted': profile.communityGuidelinesAccepted,
      'profileSetupComplete': profile.profileSetupComplete,
      'memberSince': Timestamp.fromDate(profile.memberSince),
      'visibilityLastChangedAt': profile.visibilityLastChangedAt == null
          ? null
          : Timestamp.fromDate(profile.visibilityLastChangedAt!),
    };
  }

  Walk _walkFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final meetingPoint =
        data['meetingPoint'] as String? ?? AppConstants.meetingPoints.first;
    final mapAssetPath = AppConstants.mapAssetForMeetingPoint(meetingPoint);
    final savedGroupType =
        data['groupType'] as String? ?? AppConstants.groupTypes.first;
    final groupType = savedGroupType == 'Small Group'
        ? 'Group'
        : AppConstants.groupTypes.contains(savedGroupType)
            ? savedGroupType
            : AppConstants.groupTypes.first;
    return Walk(
      id: doc.id,
      title: data['title'] as String? ?? 'Walk',
      startTime: _date(data['startTime']),
      endTime: _date(data['endTime']),
      durationMinutes: (data['durationMinutes'] as num?)?.toInt() ?? 30,
      acceptableDurationMin:
          (data['acceptableDurationMin'] as num?)?.toInt() ??
              (data['durationMinutes'] as num?)?.toInt() ??
              30,
      acceptableDurationMax:
          (data['acceptableDurationMax'] as num?)?.toInt() ??
              (data['durationMinutes'] as num?)?.toInt() ??
              30,
      meetingPoint: meetingPoint,
      groupType: groupType,
      pace: data['pace'] as String? ?? AppConstants.paces.first,
      goals: _strings(data['goals']),
      interests: _strings(data['interests']),
      visibilityAudience: data['visibilityAudience'] as String? ?? 'Everyone',
      maxParticipants: (data['maxParticipants'] as num?)?.toInt() ?? 2,
      mapAssetPath: mapAssetPath,
      creatorUserId: data['creatorUserId'] as String? ?? '',
      participantIds: _strings(data['participantIds']),
      joinRequestIds: _strings(data['joinRequestIds']),
      attendanceConfirmedIds: _strings(data['attendanceConfirmedIds']),
      arrivedUserIds: _strings(data['arrivedUserIds']),
      extensionApprovalIds: _strings(data['extensionApprovalIds']),
      finishApprovedIds: _strings(data['finishApprovedIds']),
      status: _status(data['status'] as String?),
      hadCommitment: data['hadCommitment'] as bool? ?? false,
      verificationLevel:
          data['verificationLevel'] as String? ?? 'future_verification_ready',
      integrityFlag: data['integrityFlag'] as String? ?? 'unverified_accepted',
      createdAt: _date(data['createdAt']),
      updatedAt: _date(data['updatedAt']),
      cancelledAt: _nullableDate(data['cancelledAt']),
      startedAt: _nullableDate(data['startedAt']),
      completedAt: _nullableDate(data['completedAt']),
    );
  }

  Map<String, dynamic> _walkToMap(Walk walk) {
    return {
      'title': walk.title,
      'startTime': Timestamp.fromDate(walk.startTime),
      'endTime': Timestamp.fromDate(walk.endTime),
      'durationMinutes': walk.durationMinutes,
      'acceptableDurationMin': walk.acceptableDurationMin,
      'acceptableDurationMax': walk.acceptableDurationMax,
      'meetingPoint': walk.meetingPoint,
      'groupType': walk.groupType,
      'pace': walk.pace,
      'goals': walk.goals,
      'interests': walk.interests,
      'visibilityAudience': walk.visibilityAudience,
      'maxParticipants': walk.maxParticipants,
      'mapAssetPath': walk.mapAssetPath,
      'creatorUserId': walk.creatorUserId,
      'participantIds': walk.participantIds,
      'joinRequestIds': walk.joinRequestIds,
      'attendanceConfirmedIds': walk.attendanceConfirmedIds,
      'arrivedUserIds': walk.arrivedUserIds,
      'extensionApprovalIds': walk.extensionApprovalIds,
      'finishApprovedIds': walk.finishApprovedIds,
      'status': walk.status.name,
      'hadCommitment': walk.hadCommitment,
      'verificationLevel': walk.verificationLevel,
      'integrityFlag': walk.integrityFlag,
      'createdAt': Timestamp.fromDate(walk.createdAt),
      'updatedAt': Timestamp.fromDate(walk.updatedAt),
      'cancelledAt':
          walk.cancelledAt == null ? null : Timestamp.fromDate(walk.cancelledAt!),
      'startedAt':
          walk.startedAt == null ? null : Timestamp.fromDate(walk.startedAt!),
      'completedAt': walk.completedAt == null
          ? null
          : Timestamp.fromDate(walk.completedAt!),
    };
  }

  WalkNotification _notificationFromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return WalkNotification(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      walkId: data['walkId'] as String? ?? '',
      title: data['title'] as String? ?? 'Notification',
      body: data['body'] as String? ?? '',
      type: data['type'] as String? ?? 'general',
      actorUserId: data['actorUserId'] as String?,
      resolved: data['resolved'] as bool? ?? false,
      isRead: data['isRead'] as bool? ?? false,
      createdAt: _date(data['createdAt']),
    );
  }

  WalkMessage _messageFromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return WalkMessage(
      id: doc.id,
      walkId: data['walkId'] as String? ?? '',
      senderUserId: data['senderUserId'] as String? ?? '',
      text: data['text'] as String? ?? '',
      createdAt: _date(data['createdAt']),
    );
  }

  _RatingRecord _ratingFromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return _RatingRecord(
      walkId: data['walkId'] as String? ?? '',
      ratingMultiplier: ((data['ratingMultiplier'] as num?)?.toDouble() ?? 1.0)
          .clamp(1.0, 1.5)
          .toDouble(),
    );
  }

  _FriendshipRecord _friendshipFromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return _FriendshipRecord(
      id: doc.id,
      userIds: _strings(data['userIds']),
      requesterUserId: data['requesterUserId'] as String? ?? '',
      recipientUserId: data['recipientUserId'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
    );
  }

  double _ratingMultiplierForWalk(String walkId) {
    var best = 1.0;
    for (final rating in _ratingsReceived) {
      if (rating.walkId == walkId && rating.ratingMultiplier > best) {
        best = rating.ratingMultiplier;
      }
    }
    return best;
  }

  double _ratingMultiplierForTags(List<String> tags) {
    if (tags.length >= 4) return 1.5;
    if (tags.length >= 2) return 1.25;
    return 1.0;
  }

  Future<void> updateAppConfig(AppConfig nextConfig) async {
    _ensureSignedIn();
    if (!isAdmin) return;
    await _db!.collection('app_settings').doc('config').set(nextConfig.toMap());
  }

  int _contextMultiplier(Walk walk) {
    final context = [
      walk.groupType,
      ...walk.goals,
      ...walk.interests,
    ].join(' ').toLowerCase();

    for (final entry in _config.contextMultipliers.entries) {
      if (context.contains(entry.key)) {
        return entry.value;
      }
    }
    return 1;
  }

  int _actualWalkingTimeMin(Walk walk, {DateTime? completedAt}) {
    final end = completedAt ?? walk.completedAt;
    if (walk.startedAt != null && end != null && end.isAfter(walk.startedAt!)) {
      return end.difference(walk.startedAt!).inMinutes;
    }
    return walk.durationMinutes;
  }

  WalkStatus _status(String? value) {
    return WalkStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => WalkStatus.open,
    );
  }

  AgeVisibility _ageVisibility(String? value) {
    return AgeVisibility.values.firstWhere(
      (visibility) => visibility.name == value,
      orElse: () => AgeVisibility.fiveYearRange,
    );
  }

  List<String> _strings(Object? value) {
    if (value is Iterable) {
      return value.map((item) => item.toString()).toList();
    }
    return const [];
  }

  List<String> _customizedValues(Iterable<String> values) {
    return values
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty && item != 'Other...')
        .toSet()
        .toList();
  }

  DateTime _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  DateTime? _nullableDate(Object? value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  void _ensureFirebase() {
    if (!_firebaseReady || _auth == null || _db == null) {
      throw StateError(
        'Firebase setup is incomplete.',
      );
    }
  }

  void _ensureSignedIn() {
    _ensureFirebase();
    if (currentUserId.isEmpty) {
      throw StateError('Sign in is required.');
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _cancelDataSubscriptions();
    super.dispose();
  }
}

class _RatingRecord {
  final String walkId;
  final double ratingMultiplier;

  const _RatingRecord({
    required this.walkId,
    required this.ratingMultiplier,
  });
}

class _FriendshipRecord {
  final String id;
  final List<String> userIds;
  final String requesterUserId;
  final String recipientUserId;
  final String status;

  const _FriendshipRecord({
    required this.id,
    required this.userIds,
    required this.requesterUserId,
    required this.recipientUserId,
    required this.status,
  });

  String otherUserId(String currentUserId) {
    return userIds.firstWhere(
      (id) => id != currentUserId,
      orElse: () => '',
    );
  }
}
