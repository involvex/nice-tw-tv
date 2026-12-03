/// Compile-time flags for store / CI builds.
///
/// IzzyOnDroid rejects APKs over 30 MB. Store releases pass
/// `--dart-define=NICE_TV_EMBED_ONLY=true` and Gradle `-PstoreEmbedOnly=true`
/// so libmpv (media_kit) is omitted and only the Twitch embed player ships.
class BuildFlags {
  BuildFlags._();

  static const embedOnly = bool.fromEnvironment(
    'NICE_TV_EMBED_ONLY',
    defaultValue: false,
  );
}
