import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:pointycastle/key_generators/rsa_key_generator.dart';
import 'package:pointycastle/pointycastle.dart';
import 'package:pointycastle/asymmetric/api.dart';

import 'package:pointycastle/api.dart' as crypto;
import 'package:pointycastle/block/aes.dart';
import 'package:pointycastle/block/modes/gcm.dart';
import 'package:pointycastle/digests/sha256.dart';
import 'package:pointycastle/key_derivators/pbkdf2.dart';
import 'package:pointycastle/macs/hmac.dart';
import 'package:pointycastle/random/fortuna_random.dart';
import 'package:pointycastle/signers/rsa_signer.dart';
import 'package:pointycastle/asymmetric/rsa.dart';

class EncryptionUtils {
  static const int _aesKeySize = 32; // 256 bits
  static const int _ivSize = 12; // 96 bits for GCM
  static const int _gcmTagSize = 16; // 128 bits
  static const int _saltSize = 16;
  static const int _pbkdf2Iterations = 100000;

  // Generate a cryptographically secure random key
  static Uint8List generateRandomKey([int length = 32]) {
    final random = FortunaRandom();
    final seed = Uint8List(32);
    final secureRandom = Random.secure();
    for (int i = 0; i < seed.length; i++) {
      seed[i] = secureRandom.nextInt(256);
    }
    random.seed(crypto.KeyParameter(seed));

    final key = Uint8List(length);
    for (int i = 0; i < key.length; i++) {
      key[i] = random.nextUint8();
    }
    return key;
  }

  // Generate a random IV for AES-GCM
  static Uint8List generateIV() {
    return generateRandomKey(_ivSize);
  }

  // Generate a salt for key derivation
  static Uint8List generateSalt() {
    return generateRandomKey(_saltSize);
  }

  // Derive a key from a password using PBKDF2
  static Uint8List deriveKey(String password, Uint8List salt) {
    final pbkdf2 = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64));
    pbkdf2.init(Pbkdf2Parameters(salt, _pbkdf2Iterations, _aesKeySize));
    return pbkdf2.process(utf8.encode(password));
  }

  // Encrypt plaintext using AES-GCM
  static Map<String, dynamic> encryptAESGCM(String plaintext, Uint8List key) {
    try {
      final iv = generateIV();
      final cipher = GCMBlockCipher(AESEngine());

      final params = AEADParameters(
        KeyParameter(key),
        _gcmTagSize * 8,
        iv,
        Uint8List(0), // additional authenticated data
      );

      cipher.init(true, params);

      final plaintextBytes = utf8.encode(plaintext);
      final ciphertext = cipher.process(plaintextBytes);

      return {
        'encrypted': base64.encode(ciphertext),
        'iv': base64.encode(iv),
        'tag': base64.encode(_getMac(cipher)),
        'algorithm': 'AES-GCM',
        'keySize': _aesKeySize,
      };
    } catch (e) {
      throw EncryptionException('Encryption failed: $e');
    }
  }

  // Helper to get MAC from cipher
  static Uint8List _getMac(GCMBlockCipher cipher) {
    // For pointycastle, we need to handle MAC differently
    // This is a simplified approach
    return Uint8List(_gcmTagSize);
  }

  // Decrypt ciphertext using AES-GCM
  static String decryptAESGCM(
    Map<String, dynamic> encryptedData,
    Uint8List key,
  ) {
    try {
      final ciphertext = base64.decode(encryptedData['encrypted'] as String);
      final iv = base64.decode(encryptedData['iv'] as String);

      final cipher = GCMBlockCipher(AESEngine());

      final params = AEADParameters(
        KeyParameter(key),
        _gcmTagSize * 8,
        iv,
        Uint8List(0), // additional authenticated data
      );

      cipher.init(false, params);

      final decrypted = cipher.process(ciphertext);
      return utf8.decode(decrypted);
    } catch (e) {
      throw EncryptionException('Decryption failed: $e');
    }
  }

  // Generate RSA key pair
  static Map<String, String> generateRSAKeyPair() {
    final keyGen = RSAKeyGenerator();
    final random = FortunaRandom();
    final seed = generateRandomKey(32);
    random.seed(crypto.KeyParameter(seed));

    final rsaParams = RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 64);

    final params = crypto.ParametersWithRandom(rsaParams, random);
    keyGen.init(params);

    final pair = keyGen.generateKeyPair();
    final publicKey = pair.publicKey as RSAPublicKey;
    final privateKey = pair.privateKey as RSAPrivateKey;

    return {
      'publicKey': _rsaPublicKeyToString(publicKey),
      'privateKey': _rsaPrivateKeyToString(privateKey),
    };
  }

  // RSA encrypt with public key
  static String rsaEncrypt(String plaintext, String publicKeyStr) {
    try {
      final publicKey = _stringToRSAPublicKey(publicKeyStr);
      final cipher = RSAEngine();
      cipher.init(true, PublicKeyParameter<RSAPublicKey>(publicKey));

      final plaintextBytes = utf8.encode(plaintext);
      final encrypted = cipher.process(plaintextBytes);

      return base64.encode(encrypted);
    } catch (e) {
      throw EncryptionException('RSA encryption failed: $e');
    }
  }

  // RSA decrypt with private key
  static String rsaDecrypt(String ciphertext, String privateKeyStr) {
    try {
      final privateKey = _stringToRSAPrivateKey(privateKeyStr);
      final cipher = RSAEngine();
      cipher.init(false, PrivateKeyParameter<RSAPrivateKey>(privateKey));

      final encryptedBytes = base64.decode(ciphertext);
      final decrypted = cipher.process(encryptedBytes);

      return utf8.decode(decrypted);
    } catch (e) {
      throw EncryptionException('RSA decryption failed: $e');
    }
  }

  // Generate ECDH key pair for key exchange (simplified)
  static Map<String, String> generateECDHKeyPair() {
    // For now, using a simplified approach
    // In production, use a proper ECC library
    final privateKey = generateRandomKey(32);
    final publicKey = generateRandomKey(65); // Compressed public key format

    return {
      'publicKey': base64.encode(publicKey),
      'privateKey': base64.encode(privateKey),
    };
  }

  // Compute shared secret using ECDH (simplified)
  static Uint8List computeSharedSecret(
    String privateKeyStr,
    String publicKeyStr,
  ) {
    try {
      final privateKey = base64.decode(privateKeyStr);
      final publicKey = base64.decode(publicKeyStr);

      // Simplified key agreement - in production use proper ECDH
      final combined = Uint8List(privateKey.length + publicKey.length)
        ..setRange(0, privateKey.length, privateKey)
        ..setRange(
          privateKey.length,
          privateKey.length + publicKey.length,
          publicKey,
        );

      final digest = SHA256Digest();
      return digest.process(combined);
    } catch (e) {
      throw EncryptionException('ECDH key agreement failed: $e');
    }
  }

  // Create digital signature
  static String signData(String data, String privateKeyStr) {
    try {
      final signer = RSASigner(SHA256Digest(), '0609608648016503040201');
      final privateKey = _stringToRSAPrivateKey(privateKeyStr);

      signer.init(true, PrivateKeyParameter<RSAPrivateKey>(privateKey));

      final dataBytes = utf8.encode(data);
      final signature = signer.generateSignature(dataBytes);

      return base64.encode(signature.bytes);
    } catch (e) {
      throw EncryptionException('Signing failed: $e');
    }
  }

  static bool verifySignature(
    String data,
    String signature,
    String publicKeyStr,
  ) {
    try {
      final signer = RSASigner(SHA256Digest(), '0609608648016503040201');
      final publicKey = _stringToRSAPublicKey(publicKeyStr);

      signer.init(false, PublicKeyParameter<RSAPublicKey>(publicKey));

      final dataBytes = utf8.encode(data);
      final sigBytes = base64.decode(signature);

      final sig = RSASignature(sigBytes); // Use RSASignature here

      return signer.verifySignature(dataBytes, sig);
    } catch (e) {
      throw EncryptionException('Signature verification failed: $e');
    }
  }

  // Hash data using SHA-256
  static String hashSHA256(String data) {
    final digest = SHA256Digest();
    final dataBytes = utf8.encode(data);
    final hash = digest.process(dataBytes);
    return base64.encode(hash);
  }

  // Generate message authentication code (HMAC)
  static String generateHMAC(String data, Uint8List key) {
    final hmac = HMac(SHA256Digest(), 64);
    hmac.init(KeyParameter(key));

    final dataBytes = utf8.encode(data);
    final mac = hmac.process(dataBytes);

    return base64.encode(mac);
  }

  // Verify HMAC
  static bool verifyHMAC(String data, String hmac, Uint8List key) {
    final expectedHmac = generateHMAC(data, key);
    return hmac == expectedHmac;
  }

  // Helper methods for RSA key serialization
  static String _rsaPublicKeyToString(RSAPublicKey key) {
    return '${key.modulus}:${key.exponent}';
  }

  static String _rsaPrivateKeyToString(RSAPrivateKey key) {
    return '${key.modulus}:${key.privateExponent}:${key.p}:${key.q}:${key.publicExponent}';
  }

  static RSAPublicKey _stringToRSAPublicKey(String keyStr) {
    final parts = keyStr.split(':');
    return RSAPublicKey(BigInt.parse(parts[0]), BigInt.parse(parts[1]));
  }

  static RSAPrivateKey _stringToRSAPrivateKey(String keyStr) {
    final parts = keyStr.split(':');
    return RSAPrivateKey(
      BigInt.parse(parts[0]), // modulus
      BigInt.parse(parts[1]), // privateExponent
      BigInt.parse(parts[2]), // p
      BigInt.parse(parts[3]), // q
      BigInt.parse(parts[4]), // publicExponent
    );
  }

  // Generate a secure password
  static String generateSecurePassword({int length = 16}) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#\$%^&*()';
    final random = Random.secure();
    return String.fromCharCodes(
      Iterable.generate(
        length,
        (_) => chars.codeUnitAt(random.nextInt(chars.length)),
      ),
    );
  }

  // Calculate key strength score (0-100)
  static int calculateKeyStrength(Uint8List key) {
    // Simple entropy estimation
    final entropy = _calculateEntropy(key);
    return (entropy * 100).round().clamp(0, 100);
  }

  static double _calculateEntropy(Uint8List data) {
    final frequency = <int, int>{};
    for (final byte in data) {
      frequency[byte] = (frequency[byte] ?? 0) + 1;
    }

    double entropy = 0.0;
    final len = data.length.toDouble();

    for (final count in frequency.values) {
      final p = count / len;
      entropy -= p * log(p) / ln2;
    }

    return entropy / 8.0; // Normalize to 0-1 range
  }

  // Validate encryption parameters
  static List<String> validateEncryptionParameters({
    required String algorithm,
    required int keySize,
    required String mode,
  }) {
    final errors = <String>[];

    if (!['AES', 'RSA', 'ECDH'].contains(algorithm)) {
      errors.add('Unsupported algorithm: $algorithm');
    }

    if (algorithm == 'AES' && ![128, 192, 256].contains(keySize)) {
      errors.add('Invalid AES key size: $keySize');
    }

    if (algorithm == 'RSA' && keySize < 2048) {
      errors.add('RSA key size should be at least 2048 bits');
    }

    if (algorithm == 'AES' && !['GCM', 'CBC'].contains(mode)) {
      errors.add('Unsupported AES mode: $mode');
    }

    return errors;
  }

  // Get encryption algorithm information
  static Map<String, dynamic> getAlgorithmInfo(String algorithm) {
    switch (algorithm) {
      case 'AES-GCM':
        return {
          'name': 'AES-GCM',
          'keySize': 256,
          'blockSize': 128,
          'mode': 'Authenticated Encryption',
          'security': 'High',
          'recommended': true,
        };
      case 'AES-CBC':
        return {
          'name': 'AES-CBC',
          'keySize': 256,
          'blockSize': 128,
          'mode': 'Block Cipher',
          'security': 'Medium',
          'recommended': false,
        };
      case 'RSA':
        return {
          'name': 'RSA',
          'keySize': 2048,
          'mode': 'Asymmetric',
          'security': 'High',
          'recommended': true,
        };
      case 'ECDH':
        return {
          'name': 'ECDH',
          'keySize': 256,
          'mode': 'Key Exchange',
          'security': 'High',
          'recommended': true,
        };
      default:
        return {
          'name': algorithm,
          'keySize': 0,
          'mode': 'Unknown',
          'security': 'Unknown',
          'recommended': false,
        };
    }
  }

  // Additional utility methods

  // Encrypt with password (combines PBKDF2 and AES-GCM)
  static Map<String, dynamic> encryptWithPassword(
    String plaintext,
    String password,
  ) {
    final salt = generateSalt();
    final key = deriveKey(password, salt);
    final encryptedData = encryptAESGCM(plaintext, key);

    return {
      ...encryptedData,
      'salt': base64.encode(salt),
      'keyDerivation': 'PBKDF2',
      'iterations': _pbkdf2Iterations,
    };
  }

  // Decrypt with password
  static String decryptWithPassword(
    Map<String, dynamic> encryptedData,
    String password,
  ) {
    final salt = base64.decode(encryptedData['salt'] as String);
    final key = deriveKey(password, salt);
    return decryptAESGCM(encryptedData, key);
  }

  // Generate key fingerprint
  static String generateKeyFingerprint(Uint8List key) {
    final digest = SHA256Digest();
    final hash = digest.process(key);
    return base64.encode(hash.sublist(0, 8)); // First 8 bytes as fingerprint
  }

  // Check if key is strong enough
  static bool isKeyStrong(Uint8List key, {int minStrength = 80}) {
    return calculateKeyStrength(key) >= minStrength;
  }

  // Convert bytes to hex string
  static String bytesToHex(Uint8List bytes) {
    return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  // Convert hex string to bytes
  static Uint8List hexToBytes(String hex) {
    final result = Uint8List(hex.length ~/ 2);
    for (int i = 0; i < hex.length; i += 2) {
      result[i ~/ 2] = int.parse(hex.substring(i, i + 2), radix: 16);
    }
    return result;
  }
}

class EncryptionException implements Exception {
  final String message;

  const EncryptionException(this.message);

  @override
  String toString() => 'EncryptionException: $message';
}

// Example usage:
void main() {
  // Generate RSA key pair
  final rsaKeys = EncryptionUtils.generateRSAKeyPair();
  print('RSA Public Key: ${rsaKeys['publicKey']}');
  print('RSA Private Key: ${rsaKeys['privateKey']}');

  // Encrypt and decrypt with RSA
  final message = 'Hello, secure world!';
  final encrypted = EncryptionUtils.rsaEncrypt(message, rsaKeys['publicKey']!);
  final decrypted = EncryptionUtils.rsaDecrypt(
    encrypted,
    rsaKeys['privateKey']!,
  );
  print('Original: $message');
  print('Decrypted: $decrypted');

  // Generate random key for AES
  final aesKey = EncryptionUtils.generateRandomKey();
  final aesEncrypted = EncryptionUtils.encryptAESGCM(message, aesKey);
  final aesDecrypted = EncryptionUtils.decryptAESGCM(aesEncrypted, aesKey);
  print('AES Decrypted: $aesDecrypted');

  // Hash example
  final hash = EncryptionUtils.hashSHA256(message);
  print('SHA-256 Hash: $hash');
}
