import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';

class FirestoreChatService {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseStorage get _storage => FirebaseStorage.instance;

  Stream<List<ChatRoom>> watchRooms(String userId) {
    return _firestore
        .collection('chat_rooms')
        .where('participantIds', arrayContains: userId)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ChatRoom.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<ChatMessage>> watchMessages(String roomId) {
    return _firestore
        .collection('chat_rooms')
        .doc(roomId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ChatMessage.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<ChatRoom> createRoom({
    required String title,
    required String creatorId,
    required bool isGroup,
  }) async {
    final docRef = _firestore.collection('chat_rooms').doc();
    final room = ChatRoom(
      id: docRef.id,
      title: title.trim(),
      isGroup: isGroup,
      participantIds: [creatorId],
      lastMessage: 'Room created — say hello!',
      lastMessageAt: DateTime.now(),
      isOnline: true,
    );
    await docRef.set(room.toMap());
    return room;
  }

  Future<void> sendMessage({
    required String roomId,
    required ChatMessage message,
  }) async {
    final roomRef = _firestore.collection('chat_rooms').doc(roomId);
    final msgRef = roomRef.collection('messages').doc();
    await _firestore.runTransaction((tx) async {
      tx.set(msgRef, message.toMap());
      tx.update(roomRef, {
        'lastMessage':
            message.type == MessageType.image ? '📷 Photo' : message.text,
        'lastMessageAt': Timestamp.fromDate(message.createdAt),
      });
    });
  }

  /// Works seamlessly on both Flutter Web (Chrome) and Android/iOS using bytes.
  Future<String> uploadImageBytes({
    required String roomId,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final safeName = '${DateTime.now().millisecondsSinceEpoch}_$fileName';
    final ref = _storage.ref().child('chat_media/$roomId/$safeName');
    final snapshot = await ref.putData(
      bytes,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    return snapshot.ref.getDownloadURL();
  }

  Future<void> markRoomMessagesRead({
    required String roomId,
    required String userId,
    required List<ChatMessage> unreadMessages,
  }) async {
    final batch = _firestore.batch();
    for (final msg in unreadMessages) {
      if (!msg.readBy.contains(userId)) {
        final ref = _firestore
            .collection('chat_rooms')
            .doc(roomId)
            .collection('messages')
            .doc(msg.id);
        batch.update(ref, {
          'readBy': FieldValue.arrayUnion([userId]),
        });
      }
    }
    await batch.commit();
  }
}
