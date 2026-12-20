// WP 1e-02: the encrypted backup file (ADR-0014).

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hash;
import 'package:flutter_test/flutter_test.dart';
import 'package:kasho/app/backup/backup_crypto.dart';

/// Fast codec for tests: few rounds, KDF inline, seeded randomness.
BackupCrypto fastCrypto({int seed = 1}) => BackupCrypto(
  iterations: minBackupKdfIterations,
  random: Random(seed),
  runKdf: (derive) => derive(),
);

Matcher throwsBackup(BackupError error) =>
    throwsA(isA<BackupException>().having((e) => e.error, 'error', error));

/// [file] with its trailing SHA-256 recomputed, as a careful forger would.
Uint8List rehash(Uint8List file) {
  final body = file.sublist(0, file.length - 32);
  return Uint8List.fromList([...body, ...hash.sha256.convert(body).bytes]);
}

void main() {
  final plain = utf8.encode('{"kasho":"backup","x":"₹1,234.50"}');
  const pass = 'correct horse';

  test('new backups use at least 210,000 PBKDF2 rounds (OWASP)', () {
    expect(backupKdfIterations, greaterThanOrEqualTo(210000));
    expect(BackupCrypto().iterations, backupKdfIterations);
    expect(minPassphraseLength, 8);
  });

  test('PBKDF2-HMAC-SHA256 matches the RFC 7914 §11 test vector', () async {
    // P = "passwd", S = "salt", c = 1: the first 32 bytes of the vector.
    final key = await derivePbkdf2Sha256('passwd', utf8.encode('salt'), 1);
    expect(key, [
      0x55, 0xac, 0x04, 0x6e, 0x56, 0xe3, 0x08, 0x9f, //
      0xec, 0x16, 0x91, 0xc2, 0x25, 0x44, 0xb6, 0x05,
      0xf9, 0x41, 0x85, 0x21, 0x6d, 0xde, 0x04, 0x65,
      0xe6, 0x8b, 0x9d, 0x57, 0xc2, 0x0d, 0xac, 0xbc,
    ]);
  });

  test(
    'header: magic, version, KDF, rounds, 16-byte salt, 12-byte nonce',
    () async {
      final file = await fastCrypto().seal(plain, pass);
      expect(ascii.decode(file.sublist(0, 8)), 'KASHOBAK');
      expect(file[8], backupFormatVersion);
      expect(file[9], 1, reason: 'PBKDF2-HMAC-SHA256');
      expect(
        ByteData.sublistView(file, 10, 14).getUint32(0),
        minBackupKdfIterations,
      );
      // 42 header + ciphertext (same length as the plaintext) + 16 tag + 32.
      expect(file.length, 42 + plain.length + 16 + 32);
      expect(
        String.fromCharCodes(file).contains('backup'),
        isFalse,
        reason: 'the content is encrypted',
      );
    },
  );

  test('round trip gives the plaintext back', () async {
    final crypto = fastCrypto();
    final file = await crypto.seal(plain, pass);
    expect(await crypto.open(file, pass), plain);
  });

  test('salt and nonce are fresh for every file', () async {
    final crypto = BackupCrypto(
      iterations: minBackupKdfIterations,
      runKdf: (derive) => derive(),
    );
    final a = await crypto.seal(plain, pass);
    final b = await crypto.seal(plain, pass);
    expect(a.sublist(14, 42), isNot(b.sublist(14, 42)));
  });

  test('the default codec (210,000 rounds, own isolate) round-trips', () async {
    final crypto = BackupCrypto();
    final file = await crypto.seal(plain, pass);
    expect(ByteData.sublistView(file, 10, 14).getUint32(0), 210000);
    expect(await crypto.open(file, pass), plain);
  });

  test('a wrong passphrase is wrongPassphrase', () async {
    final crypto = fastCrypto();
    final file = await crypto.seal(plain, pass);
    expect(
      crypto.open(file, 'correct horsf'),
      throwsBackup(BackupError.wrongPassphrase),
    );
  });

  test('a file cut short is damaged', () async {
    final crypto = fastCrypto();
    final file = await crypto.seal(plain, pass);
    expect(
      crypto.open(file.sublist(0, file.length - 10), pass),
      throwsBackup(BackupError.damaged),
    );
    expect(
      crypto.open(file.sublist(0, 20), pass),
      throwsBackup(BackupError.damaged),
    );
  });

  test('one flipped byte anywhere is damaged', () async {
    final crypto = fastCrypto();
    final file = await crypto.seal(plain, pass);
    // Version, rounds, salt, nonce, ciphertext, tag and the hash itself.
    for (final at in [8, 12, 20, 35, 50, file.length - 40, file.length - 1]) {
      final bad = Uint8List.fromList(file)..[at] ^= 0x01;
      await expectLater(
        crypto.open(bad, pass),
        throwsBackup(BackupError.damaged),
        reason: 'byte $at',
      );
    }
  });

  test('a changed header is refused even with a matching hash', () async {
    final crypto = fastCrypto();
    final file = await crypto.seal(plain, pass);
    // Salt changed and the hash recomputed: the GCM tag (header is AAD)
    // fails, which on an intact-looking file reads as a wrong passphrase.
    final bad = Uint8List.fromList(file)..[20] ^= 0x01;
    expect(
      crypto.open(rehash(bad), pass),
      throwsBackup(BackupError.wrongPassphrase),
    );
  });

  test('anything else is notABackup', () async {
    final crypto = fastCrypto();
    expect(
      crypto.open(Uint8List.fromList(utf8.encode('date,time,type')), pass),
      throwsBackup(BackupError.notABackup),
    );
    expect(
      crypto.open(Uint8List(0), pass),
      throwsBackup(BackupError.notABackup),
    );
  });

  test('a newer file format is newerVersion', () async {
    final crypto = fastCrypto();
    final file = await crypto.seal(plain, pass);
    final newer = Uint8List.fromList(file)..[8] = backupFormatManagedKey + 1;
    expect(
      crypto.open(rehash(newer), pass),
      throwsBackup(BackupError.newerVersion),
    );
  });

  test('absurd round counts are damaged, never run', () async {
    final crypto = fastCrypto();
    final file = await crypto.seal(plain, pass);
    for (final rounds in [0, maxBackupKdfIterations + 1]) {
      final bad = Uint8List.fromList(file);
      ByteData.sublistView(bad, 10, 14).setUint32(0, rounds);
      await expectLater(
        crypto.open(rehash(bad), pass),
        throwsBackup(BackupError.damaged),
      );
    }
    final kdf = Uint8List.fromList(file)..[9] = 2;
    expect(crypto.open(rehash(kdf), pass), throwsBackup(BackupError.damaged));
  });
}
