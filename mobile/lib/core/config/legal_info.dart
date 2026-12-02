/// Facts the legal pages need that are not the same for every build.
abstract final class LegalInfo {
  /// Where people can ask about their data. Set it with `CONTACT_EMAIL` in the env json file
  /// (or `--dart-define=CONTACT_EMAIL=...`). The privacy page leaves the line out while it is empty.
  static const String contactEmail = String.fromEnvironment('CONTACT_EMAIL');
}
