import 'package:cloud_firestore/cloud_firestore.dart';

class AppConfig {
  final List<String> meetingPoints;
  final List<String> paces;
  final List<String> genders;
  final List<String> allowedDomains;
  final int walkRestWindowHours;
  final int walkMaxDurationMinutes;
  final int walkExtensionMinutes;
  final int walkExtensionApprovalCount;
  final int profileVisibilityCooldownHours;
  final Map<String, int> contextMultipliers;
  final List<double> ratingMultipliers;

  AppConfig({
    required this.meetingPoints,
    required this.paces,
    required this.genders,
    required this.allowedDomains,
    required this.walkRestWindowHours,
    required this.walkMaxDurationMinutes,
    required this.walkExtensionMinutes,
    required this.walkExtensionApprovalCount,
    required this.profileVisibilityCooldownHours,
    required this.contextMultipliers,
    required this.ratingMultipliers,
  });

  factory AppConfig.fromMap(Map<String, dynamic> data) {
    return AppConfig(
      meetingPoints: List<String>.from(data['meetingPoints'] ?? []),
      paces: List<String>.from(data['paces'] ?? []),
      genders: List<String>.from(data['genders'] ?? []),
      allowedDomains: List<String>.from(data['allowedDomains'] ?? []),
      walkRestWindowHours: data['walkRestWindowHours'] ?? 2,
      walkMaxDurationMinutes: data['walkMaxDurationMinutes'] ?? 120,
      walkExtensionMinutes: data['walkExtensionMinutes'] ?? 15,
      walkExtensionApprovalCount: data['walkExtensionApprovalCount'] ?? 2,
      profileVisibilityCooldownHours: data['profileVisibilityCooldownHours'] ?? 2,
      contextMultipliers: Map<String, int>.from(data['contextMultipliers'] ?? {}),
      ratingMultipliers: List<double>.from((data['ratingMultipliers'] ?? []).map((e) => e.toDouble())),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'meetingPoints': meetingPoints,
      'paces': paces,
      'genders': genders,
      'allowedDomains': allowedDomains,
      'walkRestWindowHours': walkRestWindowHours,
      'walkMaxDurationMinutes': walkMaxDurationMinutes,
      'walkExtensionMinutes': walkExtensionMinutes,
      'walkExtensionApprovalCount': walkExtensionApprovalCount,
      'profileVisibilityCooldownHours': profileVisibilityCooldownHours,
      'contextMultipliers': contextMultipliers,
      'ratingMultipliers': ratingMultipliers,
    };
  }

  static AppConfig get defaults => AppConfig(
    meetingPoints: [
      'Administration (A)',
      'Henry G. Bennett Library (LB)',
      'University Center (UC)',
      'Student Union (SU)',
      'Welcome Center (WC)',
      'Visual & Performing Arts Center (VPAC)',
    ],
    paces: ['Leisurely', 'Moderate', 'Brisk', 'Fast'],
    genders: ['Male', 'Female', 'Other', 'Prefer not to say'],
    allowedDomains: ['.edu', 'se.edu', 'test.edu', '@gmail.com'],
    walkRestWindowHours: 2,
    walkMaxDurationMinutes: 120,
    walkExtensionMinutes: 15,
    walkExtensionApprovalCount: 2,
    profileVisibilityCooldownHours: 2,
    contextMultipliers: {
      'inclusive support': 2,
      'coaching': 2,
      'consultation': 2,
      'peer': 1,
    },
    ratingMultipliers: [1.0, 1.25, 1.5],
  );
}
