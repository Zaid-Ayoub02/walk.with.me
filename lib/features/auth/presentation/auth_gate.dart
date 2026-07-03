import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/repositories/local_walk_repository.dart';
import '../../../shared/widgets/design_shell.dart';
import '../../admin/presentation/admin_dashboard_screen.dart';
import '../../home/presentation/home_screen.dart';
import '../../onboarding/presentation/community_guidelines_screen.dart';
import 'email_verification_screen.dart';
import 'login_screen.dart';
import 'profile_setup_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<LocalWalkRepository>();

    if (!repository.firebaseReady) {
      return _FirebaseSetupScreen(error: repository.startupError);
    }

    if (repository.booting) {
      return const _LoadingScreen();
    }

    if (!repository.signedIn) {
      return const LoginScreen();
    }

    if (repository.isAdmin) {
      return const AdminDashboardScreen();
    }

    // if (!repository.verified) {
    //   return const EmailVerificationScreen();
    // }

    if (!repository.communityGuidelinesAccepted) {
      return const CommunityGuidelinesScreen();
    }

    if (!repository.profileSetupComplete) {
      return const ProfileSetupScreen();
    }

    return const HomeScreen();
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Walk With Me',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Synchronizing your profile...',
              style: TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FirebaseSetupScreen extends StatelessWidget {
  final String? error;

  const _FirebaseSetupScreen({this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const ModernHeader(
              title: 'Firebase setup',
              subtitle: 'Configuration is required before using the app.',
            ),
            Transform.translate(
              offset: const Offset(0, -24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 34),
                child: SectionCard(
                  title: 'Setup Needed',
                  children: [
                    Center(
                      child: IconBadge(
                        icon: Icons.cloud_off_outlined,
                        color: AppColors.error,
                        backgroundColor: AppColors.error.withValues(alpha: .10),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Add your Firebase app values, then run the app again.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Configuration is incomplete.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
