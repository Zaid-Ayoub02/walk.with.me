class WalkVerificationService {
  const WalkVerificationService._();

  static bool canStartWithinAvailability({
    required DateTime now,
    required DateTime earliestStart,
    required DateTime latestFinish,
  }) {
    return !now.isBefore(earliestStart) && now.isBefore(latestFinish);
  }

  static String startIntegrityFlag() {
    return 'unverified_accepted';
  }

  static String completionIntegrityFlag({required int actualMinutes}) {
    return actualMinutes < 5
        ? 'obvious_abuse_under_5_min'
        : 'unverified_accepted';
  }
}
