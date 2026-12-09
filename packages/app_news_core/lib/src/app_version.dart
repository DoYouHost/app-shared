/// A version as targeting sees it: major, minor, patch. A build suffix
/// (`+2036020`) and a pre-release tag (`-dev.3`) are ignored, so a dev build of
/// 1.0.0 reads the posts for 1.0.0 — unlike semver and bambuddy's own feed,
/// which put a beta below its release.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  /// `1.2.3`, `v1.2`, `1`, `1.0.0-dev.3+1200003`; `null` for anything else,
  /// including a fourth number.
  static AppVersion? tryParse(String raw) {
    final m = _shape.firstMatch(raw.trim());
    if (m == null) return null;
    int n(int group) => int.parse(m.group(group) ?? '0');
    return AppVersion(n(1), n(2), n(3));
  }

  static final _shape = RegExp(
    r'^v?(\d{1,9})(?:\.(\d{1,9}))?(?:\.(\d{1,9}))?(?:[-+][0-9A-Za-z.+-]*)?$',
  );

  final int major, minor, patch;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

/// Which app versions a post is for. Both bounds are inclusive and either may
/// be absent: `min` alone is "X and newer", `max` alone is "Y and older", both
/// is a range, and the same version in both is that one version.
class NewsTarget {
  const NewsTarget({this.min, this.max, this.malformed = false});

  factory NewsTarget.fromJson(Object? json) {
    if (json == null) return everyone;
    if (json is! Map) return const NewsTarget(malformed: true);
    var malformed = false;
    AppVersion? bound(String key) {
      final raw = json[key];
      if (raw == null || raw == '') return null;
      final parsed = raw is String ? AppVersion.tryParse(raw) : null;
      if (parsed == null) malformed = true;
      return parsed;
    }

    final min = bound('min_version'), max = bound('max_version');
    return NewsTarget(min: min, max: max, malformed: malformed);
  }

  static const everyone = NewsTarget();

  final AppVersion? min, max;

  /// A bound that is there but unreadable. Such a post is shown to nobody, the
  /// same call bambuddy's feed makes: guessing would show it to the wrong ones.
  final bool malformed;

  bool matches(AppVersion version) {
    if (malformed) return false;
    if (min != null && version.compareTo(min!) < 0) return false;
    if (max != null && version.compareTo(max!) > 0) return false;
    return true;
  }
}
