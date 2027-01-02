/// Build flavour, chosen at compile time:
///   flutter build apk --dart-define=APP_FLAVOR=manga   (综合漫画客户端)
///   flutter build apk --dart-define=APP_FLAVOR=god3rd  (全知全能的神 3rd)
/// Same Kazumi-style shell and content sources; the 3rd build adds the
/// built-in web-manga source and the God branding.
const String kAppFlavor =
    String.fromEnvironment('APP_FLAVOR', defaultValue: 'manga');

const bool kIsGod3rd = kAppFlavor == 'god3rd';

const String kAppTitle = kIsGod3rd ? '全知全能的神' : '综合漫画';
const String kAppVersionLabel = kIsGod3rd ? '3rd · 三位一体' : 'v0.2.0';
