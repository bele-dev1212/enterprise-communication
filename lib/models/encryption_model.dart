import 'package:cloud_firestore/cloud_firestore.dart';

// Model to hold encryption keys
class EncryptionKeys {
  final String publicKey;
  final String privateKey;
  final Map<String, String> userPublicKeys;
  final DateTime createdAt;

  EncryptionKeys({
    required this.publicKey,
    required this.privateKey,
    required this.userPublicKeys,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'publicKey': publicKey,
      'privateKey': privateKey,
      'userPublicKeys': userPublicKeys,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory EncryptionKeys.fromMap(Map<String, dynamic> map) {
    return EncryptionKeys(
      publicKey: map['publicKey'] ?? '',
      privateKey: map['privateKey'] ?? '',
      userPublicKeys: Map<String, String>.from(map['userPublicKeys'] ?? {}),
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}

// Model to represent an encrypted message
class EncryptedMessage {
  final String encryptedContent;
  final String encryptionKey;
  final String iv;
  final String algorithm;
  final String signature;

  EncryptedMessage({
    required this.encryptedContent,
    required this.encryptionKey,
    required this.iv,
    required this.algorithm,
    required this.signature,
  });

  Map<String, dynamic> toMap() {
    return {
      'encryptedContent': encryptedContent,
      'encryptionKey': encryptionKey,
      'iv': iv,
      'algorithm': algorithm,
      'signature': signature,
    };
  }

  factory EncryptedMessage.fromMap(Map<String, dynamic> map) {
    return EncryptedMessage(
      encryptedContent: map['encryptedContent'] ?? '',
      encryptionKey: map['encryptionKey'] ?? '',
      iv: map['iv'] ?? '',
      algorithm: map['algorithm'] ?? '',
      signature: map['signature'] ?? '',
    );
  }
}

// Assuming a Message class with the fields used here, define it accordingly or import from your models
class Message {
  final String senderId;
  final DateTime timestamp;
  final DateTime? expiresAt;
  final String content;
  final bool isExpired;

  Message({
    required this.senderId,
    required this.timestamp,
    this.expiresAt,
    required this.content,
    this.isExpired = false,
  });

  Message copyWith({String? content, bool? isExpired}) {
    return Message(
      senderId: senderId,
      timestamp: timestamp,
      expiresAt: expiresAt,
      content: content ?? this.content,
      isExpired: isExpired ?? this.isExpired,
    );
  }
}

// EncryptionService class as provided
class EncryptionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Generate encryption keys for a user
  Future<EncryptionKeys> generateUserKeys(String userId) async {
    // In a real implementation, use proper cryptographic libraries
    // For demo purposes, we're simulating key generation
    final publicKey = _generateRandomKey();
    final privateKey = _generateRandomKey();

    final keys = EncryptionKeys(
      publicKey: publicKey,
      privateKey: privateKey,
      userPublicKeys: {},
      createdAt: DateTime.now(),
    );

    // Store keys securely (in a real app, use secure storage)
    await _firestore
        .collection('userEncryptionKeys')
        .doc(userId)
        .set(keys.toMap());

    return keys;
  }

  // Encrypt message content
  Future<EncryptedMessage> encryptMessage({
    required String content,
    required String senderId,
    required List<String> recipientIds,
  }) async {
    // In real implementation, use AES encryption
    final encryptedContent = _simulateEncryption(content);
    final encryptionKey = _generateRandomKey();
    final iv = _generateRandomKey();

    return EncryptedMessage(
      encryptedContent: encryptedContent,
      encryptionKey: encryptionKey,
      iv: iv,
      algorithm: 'AES-256-GCM',
      signature: _generateSignature(content, senderId),
    );
  }

  // Decrypt message content
  Future<String> decryptMessage(EncryptedMessage encryptedMessage) async {
    // In real implementation, use proper decryption
    return _simulateDecryption(encryptedMessage.encryptedContent);
  }

  // Helper methods for demo (replace with actual crypto)
  String _generateRandomKey() {
    return List.generate(32, (i) => i).join('');
  }

  String _simulateEncryption(String content) {
    return 'encrypted_$content';
  }

  String _simulateDecryption(String encryptedContent) {
    return encryptedContent.replaceFirst('encrypted_', '');
  }

  String _generateSignature(String content, String senderId) {
    return 'signature_${content.length}_$senderId';
  }

  // Check if message can be recalled
  bool canRecallMessage(Message message, String userId) {
    if (message.senderId != userId) return false;

    final timeSinceSent = DateTime.now().difference(message.timestamp);
    return timeSinceSent.inMinutes <= 10; // 10-minute recall window
  }

  // Handle self-destructing messages
  Stream<Message> monitorMessageExpiry(Message message) {
    return Stream.periodic(const Duration(seconds: 1), (_) {
      if (message.expiresAt != null &&
          DateTime.now().isAfter(message.expiresAt!)) {
        return message.copyWith(
          content: '[This message has expired]',
          isExpired: true,
        );
      }
      return message;
    });
  }
}
