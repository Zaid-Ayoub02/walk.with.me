import '../constants/app_constants.dart';

class Validators {
  static String? requiredField(
      String? value,
      String field,
      ) {
    if (value == null || value.trim().isEmpty) {
      return '$field is required';
    }

    return null;
  }

  static String? email(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }

    bool allowed = false;

    for (final domain in AppConstants.allowedDomains) {
      if (value.toLowerCase().endsWith(domain)) {
        allowed = true;
      }
    }

    if (!allowed) {
      return 'Use an approved university email';
    }

    return null;
  }

  static String? password(String? value) {
    if (value == null || value.length < 6) {
      return 'Password must be at least 6 characters';
    }

    return null;
  }

  static const List<String> _badWords = [
    'abuse',
    'harass',
    'threaten',
    'hate',
    'offensive',
    'fuck',
    'shit',
    'bitch',
    'asshole',
    'dick',
    'pussy',
    'bastard',
    'slut',
    'whore',
  ];

  static bool containsBadWords(String text) {
    final lower = text.toLowerCase();
    // Check for exact word matches or substring matches for common slurs
    return _badWords.any((word) {
      final regExp = RegExp('\\b$word\\b', caseSensitive: false);
      return regExp.hasMatch(lower) || lower.contains(word);
    });
  }
}
