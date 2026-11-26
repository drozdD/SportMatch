class AppConstants {
  static const String appName = 'SportMatch';
  static const String defaultCity = 'Kraków';
  static const double defaultRadiusKm = 10.0;
  static const double krakowLat = 50.0647;
  static const double krakowLng = 19.9450;
  static const int defaultEventWindowDays = 7;
  static const int chatMessageLimit = 50;
  static const int maxMessageLength = 500;
  static const int ratingMin = 1;
  static const int ratingMax = 5;
  static const String appVersion = '1.0.0';

  /// Predefined sports: id (stored in Firestore) -> Polish label.
  /// Users may also store free-text sports; see sportLabel.
  /// Kept in Polish alphabetical order by hand (Dart's default sort misplaces ł, ś, ż); keep it so when adding.
  static const Map<String, String> sports = {
    'badminton': 'Badminton',
    'running': 'Bieganie',
    'boxing': 'Boks',
    'gymnastics': 'Gimnastyka',
    'golf': 'Golf',
    'ice_skating': 'Jazda na łyżwach',
    'yoga': 'Joga',
    'cycling': 'Kolarstwo',
    'basketball': 'Koszykówka',
    'padel': 'Padel',
    'football': 'Piłka nożna',
    'rugby': 'Rugby',
    'volleyball': 'Siatkówka',
    'gym': 'Siłownia',
    'squash': 'Squash',
    'dance': 'Taniec',
    'tennis': 'Tenis',
    'table_tennis': 'Tenis stołowy',
    'climbing': 'Wspinaczka',
  };

  static String sportLabel(String value) => sports[value] ?? value;
}