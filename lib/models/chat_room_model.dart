import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRoom {
  final String id;
  final String title;
  final bool isGroup;
  final List<String> participantIds;
  final String lastMessage;
  final DateTime lastMessageAt;
  final int unreadCount;
  final bool isOnline;

  const ChatRoom({
    required this.id,
    required this.title,
    this.isGroup = false,
    required this.participantIds,
    required this.lastMessage,
    required this.lastMessageAt,
    this.unreadCount = 0,
    this.isOnline = false,
  });

  factory ChatRoom.fromMap(String id, Map<String, dynamic> map) {
    final rawTime = map['lastMessageAt'];
    DateTime parsedTime;
    if (rawTime is Timestamp) {
      parsedTime = rawTime.toDate();
    } else if (rawTime is String) {
      parsedTime = DateTime.tryParse(rawTime) ?? DateTime.now();
    } else {
      parsedTime = DateTime.now();
    }

    final rawParticipants = map['participantIds'];
    final participants = rawParticipants is List
        ? rawParticipants.map((e) => e.toString()).toList()
        : <String>[];

    return ChatRoom(
      id: id,
      title: (map['title'] as String?) ?? 'Chat Room',
      isGroup: (map['isGroup'] as bool?) ?? false,
      participantIds: participants,
      lastMessage: (map['lastMessage'] as String?) ?? 'No messages yet',
      lastMessageAt: parsedTime,
      unreadCount: (map['unreadCount'] as int?) ?? 0,
      isOnline: (map['isOnline'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'isGroup': isGroup,
      'participantIds': participantIds,
      'lastMessage': lastMessage,
      'lastMessageAt': Timestamp.fromDate(lastMessageAt),
      'unreadCount': unreadCount,
      'isOnline': isOnline,
    };
  }

  ChatRoom copyWith({
    String? lastMessage,
    DateTime? lastMessageAt,
    int? unreadCount,
  }) {
    return ChatRoom(
      id: id,
      title: title,
      isGroup: isGroup,
      participantIds: participantIds,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      isOnline: isOnline,
    );
  }
}
