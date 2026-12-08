import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart';

typedef _ParsedHash = ({
  int iterations,
  List<int> saltBytes,
  String expected,
});

abstract final class PasswordHasher {
  static const int _saltBytes = 16;
  static const int _iterations = 100000;
  static const int _maxIterations = 500000;
  static const String _prefix = 'pbkdf2_sha256';

  static Future<String> hash(String password) {
    return Isolate.run(() => hashSync(password));
  }

  static String hashSync(String password) {
    final saltBytes = _generateSaltBytes();
    final salt = base64UrlEncode(saltBytes);
    final derived = _derivePbkdf2(password, saltBytes, _iterations);
    return '$_prefix\$$_iterations\$$salt\$$derived';
  }

  static Future<bool> verify(String password, String storedHash) async {
    final parsed = _parseStoredHash(storedHash);
    if (parsed == null) return false;
    return Isolate.run(() => _verifyParsed(password, parsed));
  }

  static bool verifySync(String password, String storedHash) {
    final parsed = _parseStoredHash(storedHash);
    if (parsed == null) return false;
    return _verifyParsed(password, parsed);
  }

  static _ParsedHash? _parseStoredHash(String storedHash) {
    final parts = storedHash.split(r'$');
    if (parts.length != 4 || parts[0] != _prefix) return null;
    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations <= 0 || iterations > _maxIterations) {
      return null;
    }
    final salt = parts[2];
    final expected = parts[3];
    if (salt.isEmpty || expected.isEmpty) return null;

    final List<int> saltBytes;
    try {
      saltBytes = base64Url.decode(base64Url.normalize(salt));
    } on FormatException {
      return null;
    }
    if (saltBytes.isEmpty) return null;

    return (
      iterations: iterations,
      saltBytes: saltBytes,
      expected: expected,
    );
  }

  static bool _verifyParsed(String password, _ParsedHash parsed) {
    final actual = _derivePbkdf2(
      password,
      parsed.saltBytes,
      parsed.iterations,
    );
    return _constantTimeEquals(actual, parsed.expected);
  }

  static List<int> _generateSaltBytes() {
    final random = Random.secure();
    return List<int>.generate(_saltBytes, (_) => random.nextInt(256));
  }

  static String _derivePbkdf2(
    String password,
    List<int> saltBytes,
    int iterations,
  ) {
    final hmac = Hmac(sha256, utf8.encode(password));
    var u = hmac.convert([...saltBytes, 0, 0, 0, 1]).bytes;
    final result = List<int>.of(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return base64UrlEncode(result);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
