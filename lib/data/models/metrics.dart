class Metrics {
  final DateTime memberSince;
  final double ceuGained;
  final int scheduledWalks;
  final int completedWalks;
  final int noShows;
  final int committedWalks;

  const Metrics({
    required this.memberSince,
    required this.ceuGained,
    required this.scheduledWalks,
    required this.completedWalks,
    required this.noShows,
    required this.committedWalks,
  });

  int get cancelledWalks => noShows;

  double get reliability {
    if (committedWalks == 0) return 0;
    return completedWalks / committedWalks;
  }

  double get actualParticipationRate => reliability;
}
