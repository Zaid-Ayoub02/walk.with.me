class AppConstants {
  static const String appName = 'Walk With Me';
  static const String campusMapAsset = 'assets/images/sosu_campus_map.png';
  static const String adminEmail = 'admin@walkwithme.edu';

  static const List<String> allowedDomains = [
    '.edu',
    'se.edu',
    'test.edu',
    '@gmail.com',
  ];

  static const List<String> genders = [
    'Male',
    'Female',
    'Other',
    'Prefer not to say',
  ];

  static const List<String> meetingPoints = [
    'Administration (A)',
    'Henry G. Bennett Library (LB)',
    'University Center (UC)',
    'Student Union (SU)',
    'Welcome Center (WC)',
    'Visual & Performing Arts Center (VPAC)',
  ];

  static const Map<String, String> meetingPointMapAssets = {
    'Administration (A)': campusMapAsset,
    'Henry G. Bennett Library (LB)': campusMapAsset,
    'University Center (UC)': campusMapAsset,
    'Student Union (SU)': campusMapAsset,
    'Welcome Center (WC)': campusMapAsset,
    'Visual & Performing Arts Center (VPAC)': campusMapAsset,
  };

  static String mapAssetForMeetingPoint(String meetingPoint) {
    return meetingPointMapAssets[meetingPoint] ?? campusMapAsset;
  }

  static const List<String> paces = [
    'Leisurely',
    'Moderate',
    'Brisk',
    'Fast',
  ];

  static const List<String> groupTypes = [
    'One to One',
    'Group',
  ];

  static const List<int> groupParticipantOptions = [
    3,
    4,
    5,
  ];

  static const List<String> goals = [
    'Stay Active & Healthy',
    'Social Connection / Community',
    'Meeting New Friends',
    'Fresh Air & Outdoors',
  ];

  static const String relationshipIntentQuestion =
      'If a meaningful connection develops, would you be open to a close or intimate relationship?';

  static const List<String> languages = [
    'American Sign Language (ASL)',
    'English',
    'Spanish',
    'Arabic',
    'Chinese',
    'French',
    'German',
    'Japanese',
    'Korean',
    'Other...',
  ];

  static const List<String> suggestedInterests = [
    'Wellness',
    'Study break',
    'Campus life',
    'Conversation',
    'Outdoors',
    'Fitness',
    'Accessibility',
  ];

  static const Map<String, List<String>> interestCategories = {
    'Entertainment': [
      'Movies',
      'TV Shows',
      'Anime',
      'Video Games',
      'Board Games',
      'Comics',
      'Podcasts',
      'Live Events',
      'Other...',
    ],
    'Food & Drinks': [
      'Coffee',
      'Tea',
      'Cooking',
      'Baking',
      'Healthy Eating',
      'Restaurants',
      'International Cuisine',
      'Other...',
    ],
    'Sports & Fitness': [
      'Walking',
      'Running',
      'Hiking',
      'Cycling',
      'Swimming',
      'Gym',
      'Weight Training',
      'Yoga',
      'Soccer',
      'Basketball',
      'Tennis',
      'Pickleball',
      'Other...',
    ],
    'Hobbies & Creativity': [
      'Photography',
      'Drawing',
      'Painting',
      'Music',
      'Singing',
      'Playing Instruments',
      'Crafts',
      'Gardening',
      'DIY Projects',
      'Collecting',
      'Other...',
    ],
    'Travel & Outdoors': [
      'Travel',
      'Camping',
      'Nature',
      'Bird Watching',
      'National Parks',
      'Road Trips',
      'Other...',
    ],
    'Learning': [
      'Reading',
      'Philosophy',
      'Psychology',
      'History',
      'Self-development',
      'Documentaries',
      'Online Courses',
      'Other...',
    ],
    'Academic & Professional Interests': [
      'Business',
      'Education',
      'Aviation',
      'Health & Nursing',
      'Occupational Safety',
      'Computer Science & Technology',
      'Engineering',
      'Mathematics',
      'Natural Sciences',
      'Social & Behavioral Sciences',
      'Psychology',
      'Criminal Justice',
      'Arts & Design',
      'Music & Performing Arts',
      'Communication & Media',
      'Agriculture & Environmental Studies',
      'Other...',
    ],
    'Technology': [
      'Artificial Intelligence',
      'Programming',
      'Cybersecurity',
      'Software Development',
      'Mobile Apps',
      'Robotics',
      'Data Science',
      'UX/UI',
      'Hardware',
      'Other...',
    ],
    'Career & Entrepreneurship': [
      'Entrepreneurship',
      'Leadership',
      'Startups',
      'Investing',
      'Marketing',
      'Project Management',
      'Career Development',
      'Networking',
      'Other...',
    ],
    'Community & Service': [
      'Student Organizations',
      'Volunteering',
      'Community Service',
      'Mentoring',
      'Other...',
    ],
    'Faith & Culture': [
      'Religion',
      'Spirituality',
      'Cultural Events',
      'World Cultures',
      'Traditions',
      'Other...',
    ],
  };

  static List<String> get interestOptions {
    return interestCategories.values.expand((items) => items).toSet().toList();
  }

  static const List<String> accessibilityOptions = [
    'I use a cane or walker.',
    'I use a wheelchair.',
    'I may need rest breaks during the walk.',
    'I am deaf or hearing impaired.',
    'I am blind or visually impaired.',
    'I have a speech impairment.',
    'Other...',
  ];

  static const List<String> relationshipIntentOptions = [
    'Yes',
    'No',
    'Prefer not to say',
  ];

  static const List<String> walkVisibilityAudiences = [
    'Everyone',
    'New People',
    'People I Walked With Before',
    'Favorites',
  ];

  static const List<int> durationOptions = [
    15,
    30,
    45,
    60,
    90,
    120,
  ];

  static const int walkRestWindowHours = 2;
  static const int walkExtensionMinutes = 15;
  static const int walkMaxDurationMinutes = 120;
  static const int walkExtensionApprovalCount = 2;
  static const int profileVisibilityCooldownHours = 2;

  static const List<String> positiveRatingTags = [
    'Respectful',
    'On time',
    'Good pace match',
    'Supportive',
    'Clear coordination',
  ];

  static const List<double> ratingMultipliers = [
    1.0,
    1.25,
    1.5,
  ];

  static const List<String> reportReasons = [
    'Unsafe behavior',
    'Did not follow community guide',
    'Harassment or pressure',
    'No-show or false start',
    'Other concern',
  ];
}
