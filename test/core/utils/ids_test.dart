import 'package:flutter_test/flutter_test.dart';
import 'package:uparjon/core/utils/ids.dart';

void main() {
  final uuidShape = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
  );

  test('a new UUID is a version 4 UUID', () {
    for (var i = 0; i < 50; i++) {
      expect(Ids.newUuid(), matches(uuidShape));
    }
  });

  test('an old 32-digit device id keeps its digits, written as a UUID', () {
    expect(
      Ids.asUuid('0123456789abcdef0123456789abcdef'),
      '01234567-89ab-cdef-0123-456789abcdef',
    );
  });

  test('a UUID stays as it is, anything else is not one', () {
    const uuid = '09e2a420-9573-4a96-9805-d001c55a639e';
    expect(Ids.asUuid(uuid), uuid);
    expect(Ids.asUuid('android-device-1'), isNull);
  });
}
