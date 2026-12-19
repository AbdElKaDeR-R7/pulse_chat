import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageType { text, image, quote }

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final String? imageUrl;
  final MessageType type;
  final DateTime createdAt;
  final List<String> readBy;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.imageUrl,
    this.type = MessageType.text,
    required this.createdAt,
    this.readBy = const [],
  });

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) {
    final rawTime = map['createdAt'];
    DateTime parsedTime;
    if (rawTime is Timestamp) {
      parsedTime = rawTime.toDate();
    } else if (rawTime is String) {
      parsedTime = DateTime.tryParse(rawTime) ?? DateTime.now();
    } else {
      parsedTime = DateTime.now();
    }

    final rawType = (map['type'] as String?) ?? 'text';
    final messageType = MessageType.values.firstWhere(
      (t) => t.name == rawType,
      orElse: () => MessageType.text,
    );

    final rawReadBy = map['readBy'];
    final readByList = rawReadBy is List
        ? rawReadBy.map((e) => e.toString()).toList()
        : <String>[];

    return ChatMessage(
      id: id,
      senderId: (map['senderId'] as String?) ?? '',
      senderName: (map['senderName'] as String?) ?? 'Member',
      text: (map['text'] as String?) ?? '',
      imageUrl: map['imageUrl'] as String?,
      type: messageType,
      createdAt: parsedTime,
      readBy: readByList,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      'text': text,
      'imageUrl': imageUrl,
      'type': type.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'readBy': readBy,
    };
  }
}
