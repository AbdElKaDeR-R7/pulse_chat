import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/chat_room_model.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../services/firestore_chat_service.dart';

class ChatProvider extends ChangeNotifier {
  final FirestoreChatService _chatService;

  ChatProvider({FirestoreChatService? chatService})
      : _chatService = chatService ?? FirestoreChatService();

  bool _useDemoMode = true;
  String? _userId;
  String? _userName;

  List<ChatRoom> _rooms = [];
  String? _selectedRoomId;
  final Map<String, List<ChatMessage>> _demoMessages = {};
  List<ChatMessage> _activeMessages = [];
  bool _isUploadingMedia = false;
  String? _error;

  StreamSubscription<List<ChatRoom>>? _roomsSub;
  StreamSubscription<List<ChatMessage>>? _messagesSub;

  List<ChatRoom> get rooms => _rooms;
  String? get selectedRoomId => _selectedRoomId;
  List<ChatMessage> get activeMessages => _activeMessages;
  bool get isUploadingMedia => _isUploadingMedia;
  String? get error => _error;

  ChatRoom? get selectedRoom {
    if (_selectedRoomId == null) return null;
    for (final room in _rooms) {
      if (room.id == _selectedRoomId) return room;
    }
    return null;
  }

  void configure({
    required AppUser? user,
    required bool isDemoMode,
  }) {
    if (user == null) {
      _cleanupSubscriptions();
      _userId = null;
      _rooms = [];
      _selectedRoomId = null;
      _activeMessages = [];
      return;
    }

    if (_userId == user.id && _useDemoMode == isDemoMode) return;

    _cleanupSubscriptions();
    _userId = user.id;
    _userName = user.displayName;
    _useDemoMode = isDemoMode;

    if (isDemoMode) {
      _seedDemoData(user);
    } else {
      _roomsSub = _chatService.watchRooms(user.id).listen(
        (rooms) {
          _rooms = rooms;
          _error = null;
          notifyListeners();
        },
        onError: (e) {
          _error = 'Unable to sync chats from Firestore.';
          notifyListeners();
        },
      );
    }
    notifyListeners();
  }

  void selectRoom(String roomId) {
    _selectedRoomId = roomId;
    _error = null;

    if (_useDemoMode) {
      _activeMessages = List.from(_demoMessages[roomId] ?? const []);
      // Reset unread badge for demo room
      _rooms = _rooms
          .map((r) => r.id == roomId ? r.copyWith(unreadCount: 0) : r)
          .toList();
      notifyListeners();
      return;
    }

    _messagesSub?.cancel();
    _messagesSub = _chatService.watchMessages(roomId).listen(
      (messages) {
        _activeMessages = messages;
        notifyListeners();
        if (_userId != null) {
          final unread = messages
              .where(
                  (m) => m.senderId != _userId && !m.readBy.contains(_userId))
              .toList();
          if (unread.isNotEmpty) {
            _chatService.markRoomMessagesRead(
              roomId: roomId,
              userId: _userId!,
              unreadMessages: unread,
            );
          }
        }
      },
      onError: (_) {
        _error = 'Could not load messages. Please retry.';
        notifyListeners();
      },
    );
    notifyListeners();
  }

  Future<void> createRoom({
    required String title,
    bool isGroup = false,
  }) async {
    if (_userId == null || title.trim().isEmpty) return;
    if (_useDemoMode) {
      final id = 'room_${DateTime.now().millisecondsSinceEpoch}';
      final room = ChatRoom(
        id: id,
        title: title.trim(),
        isGroup: isGroup,
        participantIds: [_userId!],
        lastMessage: 'Room created — start chatting!',
        lastMessageAt: DateTime.now(),
        isOnline: true,
      );
      _rooms = [room, ..._rooms];
      _demoMessages[id] = [
        ChatMessage(
          id: 'welcome_$id',
          senderId: 'system',
          senderName: 'PulseChat',
          text:
              'Welcome to "${room.title}". Send a text, photo, or live quote!',
          createdAt: DateTime.now(),
          readBy: [_userId!],
        ),
      ];
      selectRoom(id);
      return;
    }

    final created = await _chatService.createRoom(
      title: title,
      creatorId: _userId!,
      isGroup: isGroup,
    );
    selectRoom(created.id);
  }

  Future<void> sendTextMessage({
    required String text,
    MessageType type = MessageType.text,
    String? roomIdOverride,
  }) async {
    final targetRoomId = roomIdOverride ?? _selectedRoomId;
    if (_userId == null || targetRoomId == null || text.trim().isEmpty) return;

    final message = ChatMessage(
      id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      senderId: _userId!,
      senderName: _userName ?? 'Me',
      text: text.trim(),
      type: type,
      createdAt: DateTime.now(),
      readBy: [_userId!],
    );

    if (_useDemoMode) {
      final list = _demoMessages.putIfAbsent(targetRoomId, () => []);
      list.add(message);
      _rooms = _rooms.map((r) {
        if (r.id == targetRoomId) {
          return r.copyWith(
            lastMessage: message.text,
            lastMessageAt: message.createdAt,
            unreadCount: 0,
          );
        }
        return r;
      }).toList()
        ..sort((a, b) => b.lastMessageAt.compareTo(a.lastMessageAt));

      if (_selectedRoomId == targetRoomId) {
        _activeMessages = List.from(list);
      }
      notifyListeners();
      return;
    }

    await _chatService.sendMessage(roomId: targetRoomId, message: message);
  }

  Future<void> sendImageMessage({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final roomId = _selectedRoomId;
    if (_userId == null || roomId == null) return;

    _isUploadingMedia = true;
    notifyListeners();
    try {
      String imageUrl;
      if (_useDemoMode) {
        // Store a placeholder indicator for local demo preview
        imageUrl = '';
      } else {
        imageUrl = await _chatService.uploadImageBytes(
          roomId: roomId,
          bytes: bytes,
          fileName: fileName,
        );
      }

      final message = ChatMessage(
        id: 'img_${DateTime.now().millisecondsSinceEpoch}',
        senderId: _userId!,
        senderName: _userName ?? 'Me',
        text: fileName,
        imageUrl: imageUrl.isEmpty ? null : imageUrl,
        type: MessageType.image,
        createdAt: DateTime.now(),
        readBy: [_userId!],
      );

      if (_useDemoMode) {
        final list = _demoMessages.putIfAbsent(roomId, () => []);
        list.add(message);
        _rooms = _rooms.map((r) {
          if (r.id == roomId) {
            return r.copyWith(
              lastMessage: '📷 Photo ($fileName)',
              lastMessageAt: message.createdAt,
            );
          }
          return r;
        }).toList();
        _activeMessages = List.from(list);
      } else {
        await _chatService.sendMessage(roomId: roomId, message: message);
      }
    } catch (_) {
      _error = 'Image upload failed. Please try again.';
    } finally {
      _isUploadingMedia = false;
      notifyListeners();
    }
  }

  void _seedDemoData(AppUser user) {
    final now = DateTime.now();
    _rooms = [
      ChatRoom(
        id: 'room_team',
        title: 'ANU Flutter Project Team',
        isGroup: true,
        participantIds: [user.id, 'u_omar', 'u_sara'],
        lastMessage: 'Try the Discover tab to share live API quotes!',
        lastMessageAt: now.subtract(const Duration(minutes: 4)),
        unreadCount: 1,
        isOnline: true,
      ),
      ChatRoom(
        id: 'room_omar',
        title: 'Omar Hassan',
        isGroup: false,
        participantIds: [user.id, 'u_omar'],
        lastMessage: 'Chrome split-screen layout looks super clean.',
        lastMessageAt: now.subtract(const Duration(minutes: 32)),
        unreadCount: 0,
        isOnline: true,
      ),
      ChatRoom(
        id: 'room_sara',
        title: 'Sara Mansour',
        isGroup: false,
        participantIds: [user.id, 'u_sara'],
        lastMessage: 'Let us test offline Retry handling next.',
        lastMessageAt: now.subtract(const Duration(hours: 2)),
        unreadCount: 2,
        isOnline: false,
      ),
    ];

    _demoMessages['room_team'] = [
      ChatMessage(
        id: 'm1',
        senderId: 'u_omar',
        senderName: 'Omar Hassan',
        text: 'Welcome to PulseChat! Running cleanly in Chrome Web.',
        createdAt: now.subtract(const Duration(minutes: 18)),
        readBy: [user.id, 'u_omar', 'u_sara'],
      ),
      ChatMessage(
        id: 'm2',
        senderId: user.id,
        senderName: user.displayName,
        text:
            'Awesome — Firebase Auth, Firestore, and Storage services are wired up too.',
        createdAt: now.subtract(const Duration(minutes: 11)),
        readBy: [user.id, 'u_omar', 'u_sara'],
      ),
      ChatMessage(
        id: 'm3',
        senderId: 'u_sara',
        senderName: 'Sara Mansour',
        text: 'Try the Discover tab to share live API quotes!',
        createdAt: now.subtract(const Duration(minutes: 4)),
        readBy: ['u_sara'],
      ),
    ];

    _demoMessages['room_omar'] = [
      ChatMessage(
        id: 'o1',
        senderId: 'u_omar',
        senderName: 'Omar Hassan',
        text: 'Chrome split-screen layout looks super clean.',
        createdAt: now.subtract(const Duration(minutes: 32)),
        readBy: [user.id, 'u_omar'],
      ),
    ];

    _demoMessages['room_sara'] = [
      ChatMessage(
        id: 's1',
        senderId: 'u_sara',
        senderName: 'Sara Mansour',
        text: 'Let us test offline Retry handling next.',
        createdAt: now.subtract(const Duration(hours: 2)),
        readBy: ['u_sara'],
      ),
    ];
  }

  void _cleanupSubscriptions() {
    _roomsSub?.cancel();
    _messagesSub?.cancel();
    _roomsSub = null;
    _messagesSub = null;
  }

  @override
  void dispose() {
    _cleanupSubscriptions();
    super.dispose();
  }
}
