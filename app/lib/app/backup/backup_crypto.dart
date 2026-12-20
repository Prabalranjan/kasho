/// The encrypted backup file (ADR-0014): pure Dart, no I/O.
///
/// Layout, all integers big-endian:
///
/// | bytes | what |
/// |---|---|
/// | 8 | magic `KASHOBAK` |
/// | 1 | format version: 1 typed password ([backupFormatVersion]), 2 Password Manager secret ([backupFormatManagedKey]) |
/// | 1 | KDF id (1 = PBKDF2-HMAC-SHA256) |
/// | 4 | KDF iterations |
/// | 16 | random salt |
/// | 12 | random nonce |
/// | n | AES-256-GCM ciphertext |
/// | 16 | GCM tag |
/// | 32 | SHA-256 of every byte before it |
///
/// The first 42 bytes (the header) are the GCM associated data, so a changed
/// header never decrypts. The trailing SHA-256 is unkeyed: it tells a
/// damaged or cut-short file ([BackupError.damaged]) from a wrong
/// passphrase ([BackupError.wrongPassphrase]), which an intact file whose
/// tag fails must be.
library;

import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hash;
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';

/// Why a backup could not be read (ADR-0014). Nothing is ever changed when
/// one of these is thrown.
enum BackupError {
  /// The passphrase does not open this file.
  wrongPassphrase,

  /// The file is cut short, changed or not readable.
  damaged,

  /// Not a Kasho backup at all.
  notABackup,

  /// Made by a newer Kasho (file format or database schema): update first.
  newerVersion,
}

/// A backup that could not be made or read; [error] says why.
final class BackupException implements Exception {
  /// Creates the exception.
  const BackupException(this.error);

  /// What went wrong.
  final BackupError error;

  @override
  String toString() => 'BackupException(${error.name})';
}

/// Version of the file layout above for a backup made with a typed password.
const int backupFormatVersion = 1;

/// Same layout, but the passphrase is the random secret kept in Google
/// Password Manager (ADR-0015). The only difference is this header byte, so
/// restore knows where to look for the key.
const int backupFormatManagedKey = 2;

/// PBKDF2-HMAC-SHA256 rounds for new backups (OWASP 2023: at least
/// 210,000; phase-1e WP 1e-02).
const int backupKdfIterations = 210000;

/// Fewest rounds a file may claim; anything below is [BackupError.damaged].
const int minBackupKdfIterations = 1000;

/// Most rounds a file may claim, so a changed header can't hang the phone.
const int maxBackupKdfIterations = 10000000;

/// Shortest passphrase "Back up now" accepts.
const int minPassphraseLength = 8;

const _magic = [0x4B, 0x41, 0x53, 0x48, 0x4F, 0x42, 0x41, 0x4B]; // KASHOBAK
const _kdfPbkdf2Sha256 = 1;
const _saltBytes = 16;
const _nonceBytes = 12;
const _tagBytes = 16;
const _hashBytes = 32;
const _headerBytes = 8 + 1 + 1 + 4 + _saltBytes + _nonceBytes; // 42

/// Runs the key derivation; [Isolate.run] by default so the UI keeps
/// drawing. Tests may run it inline.
typedef KdfRunner = Future<List<int>> Function(
  Future<List<int>> Function() derive,
);

Future<List<int>> _inIsolate(Future<List<int>> Function() derive) =>
    Isolate.run(derive);

/// Seals and opens backup files (ADR-0014).
final class BackupCrypto {
  /// Creates the codec. [iterations] is for tests only (new files must use
  /// [backupKdfIterations]); [random] defaults to [Random.secure].
  BackupCrypto({
    this.iterations = backupKdfIterations,
    Random? random,
    KdfRunner? runKdf,
  }) : _random = random ?? Random.secure(),
       _runKdf = runKdf ?? _inIsolate;

  /// PBKDF2 rounds written into new files.
  final int iterations;

  final Random _random;
  final KdfRunner _runKdf;

  /// The format version of [file], or null when it isn't a Kasho backup.
  static int? versionOf(Uint8List file) {
    if (file.length < _magic.length + 1) return null;
    for (var i = 0; i < _magic.length; i++) {
      if (file[i] != _magic[i]) return null;
    }
    return file[8];
  }

  /// Encrypts [plaintext] under [passphrase] into a complete file;
  /// [managedKey] marks it version 2 ([backupFormatManagedKey]).
  Future<Uint8List> seal(
    List<int> plaintext,
    String passphrase, {
    bool managedKey = false,
  }) async {
    final salt = _bytes(_saltBytes);
    final nonce = _bytes(_nonceBytes);
    final header = BytesBuilder()
      ..add(_magic)
      ..addByte(managedKey ? backupFormatManagedKey : backupFormatVersion)
      ..addByte(_kdfPbkdf2Sha256)
      ..add(_uint32(iterations))
      ..add(salt)
      ..add(nonce);
    final head = header.toBytes();
    final key = await _deriveKey(passphrase, salt, iterations);
    final box = await DartAesGcm.with256bits().encrypt(
      plaintext,
      secretKey: SecretKey(key),
      nonce: nonce,
      aad: head,
    );
    final body = BytesBuilder(copy: false)
      ..add(head)
      ..add(box.cipherText)
      ..add(box.mac.bytes);
    final sealed = body.toBytes();
    return (BytesBuilder(copy: false)
          ..add(sealed)
          ..add(hash.sha256.convert(sealed).bytes))
        .toBytes();
  }

  /// Decrypts a file made by [seal]. Throws [BackupException].
  Future<Uint8List> open(Uint8List file, String passphrase) async {
    if (file.length < _magic.length) {
      throw const BackupException(BackupError.notABackup);
    }
    for (var i = 0; i < _magic.length; i++) {
      if (file[i] != _magic[i]) {
        throw const BackupException(BackupError.notABackup);
      }
    }
    if (file.length < _headerBytes + _tagBytes + _hashBytes) {
      throw const BackupException(BackupError.damaged);
    }
    final sealed = Uint8List.sublistView(file, 0, file.length - _hashBytes);
    final digest = hash.sha256.convert(sealed).bytes;
    final stored = Uint8List.sublistView(file, file.length - _hashBytes);
    if (!_equal(digest, stored)) {
      throw const BackupException(BackupError.damaged);
    }
    final version = file[8];
    if (version > backupFormatManagedKey) {
      throw const BackupException(BackupError.newerVersion);
    }
    if (version < 1 || file[9] != _kdfPbkdf2Sha256) {
      throw const BackupException(BackupError.damaged);
    }
    final rounds = ByteData.sublistView(file, 10, 14).getUint32(0);
    if (rounds < minBackupKdfIterations || rounds > maxBackupKdfIterations) {
      throw const BackupException(BackupError.damaged);
    }
    final salt = Uint8List.fromList(file.sublist(14, 14 + _saltBytes));
    final nonce = Uint8List.fromList(
      file.sublist(14 + _saltBytes, _headerBytes),
    );
    final head = Uint8List.sublistView(file, 0, _headerBytes);
    final cipherText = Uint8List.sublistView(
      sealed,
      _headerBytes,
      sealed.length - _tagBytes,
    );
    final tag = Uint8List.sublistView(sealed, sealed.length - _tagBytes);
    final key = await _deriveKey(passphrase, salt, rounds);
    try {
      final clear = await DartAesGcm.with256bits().decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(tag)),
        secretKey: SecretKey(key),
        aad: head,
      );
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      // The file is intact (its SHA-256 matched), so the key is wrong.
      throw const BackupException(BackupError.wrongPassphrase);
    }
  }

  Future<List<int>> _deriveKey(String passphrase, List<int> salt, int rounds) =>
      _runKdf(() => derivePbkdf2Sha256(passphrase, salt, rounds));

  Uint8List _bytes(int n) {
    final out = Uint8List(n);
    for (var i = 0; i < n; i++) {
      out[i] = _random.nextInt(256);
    }
    return out;
  }

  static List<int> _uint32(int v) =>
      (ByteData(4)..setUint32(0, v)).buffer.asUint8List();

  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

/// The 32-byte AES key for [passphrase]: PBKDF2-HMAC-SHA256 over its UTF-8
/// bytes with [salt] and [iterations] rounds (ADR-0014), in pure Dart so it
/// can run in [Isolate.run].
Future<List<int>> derivePbkdf2Sha256(
  String passphrase,
  List<int> salt,
  int iterations,
) async {
  final kdf = DartPbkdf2(
    macAlgorithm: const DartHmac(DartSha256()),
    iterations: iterations,
    bits: 256,
    // Its own isolate: no event loop to yield to.
    pauseFrequency: 1 << 30,
  );
  final key = await kdf.deriveKeyFromPassword(
    password: passphrase,
    nonce: salt,
  );
  return key.extractBytes();
}
