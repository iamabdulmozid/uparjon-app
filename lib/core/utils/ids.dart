import 'dart:math';

/// Random identifiers for client-generated keys.
abstract final class Ids {
  static final Random _random = Random.secure();

  /// A 32-character hex id, used for `Idempotency-Key` headers.
  static String newId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// A random (version 4) UUID, `xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx`.
  static String newUuid() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return asUuid(hex)!;
  }

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );
  static final _hex32 = RegExp(r'^[0-9a-f]{32}$', caseSensitive: false);

  /// [id] in UUID form: as it is when it already is one, dashed when it is
  /// 32 hex digits, null otherwise.
  static String? asUuid(String id) {
    if (_uuid.hasMatch(id)) return id;
    if (!_hex32.hasMatch(id)) return null;
    return '${id.substring(0, 8)}-${id.substring(8, 12)}-'
        '${id.substring(12, 16)}-${id.substring(16, 20)}-${id.substring(20)}';
  }
}
