import 'package:flutter_test/flutter_test.dart';

import 'package:g_value_siti_finance/features/admin/data/member_id.dart';

void main() {
  test('normalizes and accepts GV-001', () {
    final memberId = normalizeMemberId(' gv-001 ');

    expect(memberId, 'GV-001');
    expect(isValidMemberId(memberId), isTrue);
    expect(
      memberIdMappingKey(memberId),
      'b0b1e5a94f05234d71055efe25acce818d35fba6ed54624aab9eab55a52df41a',
    );
  });

  test('rejects IDs outside the supported format', () {
    expect(isValidMemberId('A-'), isFalse);
    expect(isValidMemberId('bad id'), isFalse);
  });
}
