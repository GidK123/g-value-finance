import 'package:flutter_test/flutter_test.dart';
import 'package:g_value_siti_finance/features/auth/data/login_identifier.dart';

void main() {
  group('isValidLoginIdentifier', () {
    test('accepts member IDs and Ghana phone formats', () {
      expect(isValidLoginIdentifier('GV-001'), isTrue);
      expect(isValidLoginIdentifier('0551234567'), isTrue);
      expect(isValidLoginIdentifier('+233551234567'), isTrue);
    });

    test('rejects malformed identifiers', () {
      expect(isValidLoginIdentifier('GV'), isFalse);
      expect(isValidLoginIdentifier('05'), isFalse);
      expect(isValidLoginIdentifier('GV_001'), isFalse);
    });
  });
}
