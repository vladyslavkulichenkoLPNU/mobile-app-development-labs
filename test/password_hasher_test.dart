import 'dart:convert';

import 'package:flutter_app/data/security/password_hasher.dart';
import 'package:flutter_test/flutter_test.dart';

String _hexToBase64Url(String hex) {
  final bytes = <int>[
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ];
  return base64UrlEncode(bytes);
}

void main() {
  group('PasswordHasher', () {
    test(
      'hash produces a non-plaintext pbkdf2_sha256 formatted string',
      () async {
        const password = 'secretPassword123';
        final hashed = await PasswordHasher.hash(password);

        expect(hashed, isNot(equals(password)));
        expect(hashed.startsWith(r'pbkdf2_sha256$100000$'), isTrue);
        expect(hashed.split(r'$'), hasLength(4));
      },
    );

    test('hash generates a unique salt on each call', () async {
      const password = 'secretPassword123';
      final first = await PasswordHasher.hash(password);
      final second = await PasswordHasher.hash(password);

      expect(first, isNot(equals(second)));
    });

    test(
      'verify and verifySync return true for matching password only',
      () async {
        const password = 'secretPassword123';
        final hashed = PasswordHasher.hashSync(password);

        expect(await PasswordHasher.verify(password, hashed), isTrue);
        expect(await PasswordHasher.verify('wrongPassword', hashed), isFalse);
        expect(PasswordHasher.verifySync(password, hashed), isTrue);
        expect(PasswordHasher.verifySync('wrongPassword', hashed), isFalse);
      },
    );

    test('matches official RFC 7914 PBKDF2-HMAC-SHA256 test vectors', () async {
      final saltB64 = base64UrlEncode(utf8.encode('salt'));
      final vectors = <int, String>{
        1: '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
        2: 'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
        4096:
            'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
      };

      for (final entry in vectors.entries) {
        final stored =
            'pbkdf2_sha256\$${entry.key}\$$saltB64\$'
            '${_hexToBase64Url(entry.value)}';
        expect(
          await PasswordHasher.verify('password', stored),
          isTrue,
          reason: 'Failed RFC vector for c=${entry.key}',
        );
      }
    });

    test('rejects malformed, out-of-bounds, or plaintext hashes', () async {
      final saltB64 = base64UrlEncode(utf8.encode('salt'));
      final cases = <String>[
        'password',
        r'sha256$10000$salt$hash',
        r'pbkdf2_sha256$0$salt$hash',
        r'pbkdf2_sha256$-5$salt$hash',
        'pbkdf2_sha256\$500001\$$saltB64\$hash',
        r'pbkdf2_sha256$bad$salt$hash',
        r'md5$10000$salt$hash',
        'pbkdf2_sha256\$100000\$\$hash',
        'pbkdf2_sha256\$100000\$$saltB64\$',
        r'pbkdf2_sha256$100000$!!!$hash',
      ];

      for (final stored in cases) {
        expect(
          await PasswordHasher.verify('password', stored),
          isFalse,
          reason: 'Expected "$stored" to fail verification',
        );
        expect(PasswordHasher.verifySync('password', stored), isFalse);
      }
    });
  });
}
