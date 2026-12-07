import 'package:broker_monitor/src/update/semver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Semver', () {
    test('parses tag prefixes, missing patch, pre-releases, and build numbers', () {
      expect(Semver.parse('v1.2.3'), const Semver(1, 2, 3));
      expect(Semver.parse('1.2.3+4'), const Semver(1, 2, 3));
      expect(Semver.parse('v2.5'), const Semver(2, 5, 0));
      expect(
        Semver.parse('1.0.0-beta.2+12'),
        const Semver(1, 0, 0, preRelease: 'beta.2'),
      );
      expect(Semver.tryParse('nightly'), isNull);
      expect(() => Semver.parse('not-a-version'), throwsFormatException);
    });

    test('orders versions and pre-releases according to semver precedence', () {
      expect(
        Semver.parse('1.0.1').isNewerThan(Semver.parse('1.0.0')),
        isTrue,
      );
      expect(
        Semver.parse('1.0.0+99').isNewerThan(Semver.parse('1.0.0+1')),
        isFalse,
      );
      expect(
        Semver.parse('1.0.0').isNewerThan(Semver.parse('1.0.0-beta.1')),
        isTrue,
      );
      expect(
        Semver.parse('1.0.0-alpha.beta').isNewerThan(Semver.parse('1.0.0-alpha.1')),
        isTrue,
      );
      expect(
        Semver.parse('1.0.0-rc.2').isNewerThan(Semver.parse('1.0.0-rc.1')),
        isTrue,
      );
    });
  });
}
