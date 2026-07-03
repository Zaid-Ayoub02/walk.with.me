import 'package:flutter/material.dart';

import '../../features/find_walk/presentation/find_walk_screen.dart';
import '../../features/community_guide/presentation/community_guide_screen.dart';
import '../../features/friends/presentation/friends_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/metrics/presentation/metrics_dashboard_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/propose_walk/presentation/propose_walk_screen.dart';
import '../../features/scheduled_walks/presentation/scheduled_walks_screen.dart';
import '../../features/walk_details/presentation/walk_details_screen.dart';

class AppRouter {
  static const home = '/';
  static const scheduledWalks = '/scheduled-walks';
  static const findWalk = '/find-a-walk';
  static const proposeWalk = '/propose-a-walk';
  static const notifications = '/notifications';
  static const friends = '/friends';
  static const profileMetrics = '/profile-and-metrics';
  static const metrics = '/metrics';
  static const walkDetails = '/walk-details';
  static const communityGuide = '/community-guide';

  static Route<dynamic> generate(RouteSettings settings) {
    switch (settings.name) {
      case home:
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case scheduledWalks:
        return MaterialPageRoute(builder: (_) => const ScheduledWalksScreen());
      case findWalk:
        return MaterialPageRoute(builder: (_) => const FindWalkScreen());
      case proposeWalk:
        return MaterialPageRoute(builder: (_) => const ProposeWalkScreen());
      case notifications:
        return MaterialPageRoute(builder: (_) => const NotificationsScreen());
      case friends:
        return MaterialPageRoute(builder: (_) => const FriendsScreen());
      case metrics:
        return MaterialPageRoute(
          builder: (_) => const MetricsDashboardScreen(),
        );
      case communityGuide:
        return MaterialPageRoute(builder: (_) => const CommunityGuideScreen());
      case profileMetrics:
        return MaterialPageRoute(builder: (_) => const ProfileScreen());
      case walkDetails:
        final walkId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => WalkDetailsScreen(walkId: walkId),
        );
      default:
        return MaterialPageRoute(builder: (_) => const HomeScreen());
    }
  }
}
