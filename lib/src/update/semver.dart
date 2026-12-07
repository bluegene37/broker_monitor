// Gene - Dec, 8, 2026: Minimal semver parser and comparator for release tag checks.
class Semver implements Comparable<Semver> {
  const Semver(this.major, this.minor, this.patch, {this.preRelease});

  final int major;
  final int minor;
  final int patch;
  final String? preRelease;

  static final RegExp _pattern = RegExp(
    r'^v?(\d+)\.(\d+)(?:\.(\d+))?(?:-([0-9A-Za-z.-]+))?(?:\+[0-9A-Za-z.-]+)?$',
  );

  /// Parses [input], returning null if it does not look like a semver string.
  static Semver? tryParse(String input) {
    final match = _pattern.firstMatch(input.trim());
    if (match == null) return null;
    return Semver(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3) ?? '0'),
      preRelease: match.group(4),
    );
  }

  /// Parses [input] or throws [FormatException].
  static Semver parse(String input) {
    final result = tryParse(input);
    if (result == null) {
      throw FormatException('Invalid semantic version: "$input"');
    }
    return result;
  }

  bool isNewerThan(Semver other) => compareTo(other) > 0;

  @override
  int compareTo(Semver other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    return _comparePreRelease(preRelease, other.preRelease);
  }

  static int _comparePreRelease(String? a, String? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;

    final aParts = a.split('.');
    final bParts = b.split('.');
    final len = aParts.length < bParts.length ? aParts.length : bParts.length;
    for (var i = 0; i < len; i++) {
      final aNum = int.tryParse(aParts[i]);
      final bNum = int.tryParse(bParts[i]);
      int cmp;
      if (aNum != null && bNum != null) {
        cmp = aNum.compareTo(bNum);
      } else if (aNum != null) {
        cmp = -1;
      } else if (bNum != null) {
        cmp = 1;
      } else {
        cmp = aParts[i].compareTo(bParts[i]);
      }
      if (cmp != 0) return cmp;
    }
    return aParts.length.compareTo(bParts.length);
  }

  @override
  String toString() =>
      '$major.$minor.$patch${preRelease == null ? '' : '-$preRelease'}';

  @override
  bool operator ==(Object other) => other is Semver && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch, preRelease);
}
