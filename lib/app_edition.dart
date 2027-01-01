/// Compile-time edition gate for separating the full Owner Developer Studio
/// APK (`grok/purple-neon-member-dashboard`) from the lightweight End-User
/// Member App APK (`user-member-app`).
///
/// Build the lightweight User Member Edition directly with:
/// `flutter build apk --release --dart-define=BADGYM_USER_EDITION=true -t lib/main_user.dart`
/// or build from the clean `user-member-app` branch.
const bool kIsUserEdition = bool.fromEnvironment(
  'BADGYM_USER_EDITION',
  defaultValue: false,
);

const String kAppVersion = '1.0.5+312';
const String kAppVersionBadge = '312 BADGYM';
const String kAppVersionShortBadge = 'v312';
