import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/message_bubble.dart';

class ChatRoomScreen extends StatefulWidget {
  final bool showBackButton;
  final VoidCallback? onOpenDiscover;

  const ChatRoomScreen({
    super.key,
    this.showBackButton = true,
    this.onOpenDiscover,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _picker = ImagePicker();

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();
    await context.read<ChatProvider>().sendTextMessage(text: text);
    _scrollToBottom();
  }

  Future<void> _pickAndSendImage() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 80,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      await context.read<ChatProvider>().sendImageMessage(
            bytes: bytes,
            fileName: file.name,
          );
      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not attach image.')),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final auth = context.watch<AuthProvider>();
    final room = chat.selectedRoom;
    final scheme = Theme.of(context).colorScheme;

    if (room == null) {
      return const Scaffold(
        body: EmptyStateWidget(
          icon: Icons.forum_outlined,
          title: 'Select a conversation',
          subtitle:
              'Pick a chat on the left or create a new room to start messaging.',
        ),
      );
    }

    final messages = chat.activeMessages;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.showBackButton,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: scheme.primaryContainer,
              child: Icon(
                room.isGroup ? Icons.groups_rounded : Icons.person_rounded,
                size: 20,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    room.isGroup
                        ? '${room.participantIds.length} members'
                        : (room.isOnline ? 'Online' : 'Offline'),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: room.isOnline
                              ? Colors.green
                              : scheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (widget.onOpenDiscover != null)
            IconButton(
              tooltip: 'Browse live API quotes',
              onPressed: widget.onOpenDiscover,
              icon: const Icon(Icons.auto_awesome_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          if (chat.isUploadingMedia) const LinearProgressIndicator(),
          Expanded(
            child: messages.isEmpty
                ? const EmptyStateWidget(
                    icon: Icons.waving_hand_outlined,
                    title: 'No messages yet',
                    subtitle:
                        'Send a message, attach a photo, or share a live quote!',
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final msg = messages[index];
                      return MessageBubble(
                        message: msg,
                        isMine: msg.senderId == auth.currentUser?.id,
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(
                  top: BorderSide(color: scheme.outlineVariant, width: 0.6),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Attach image (Firebase Storage)',
                    onPressed: _pickAndSendImage,
                    icon: const Icon(Icons.image_outlined),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _msgCtrl,
                      onSubmitted: (_) => _send(),
                      textInputAction: TextInputAction.send,
                      decoration: InputDecoration(
                        hintText: 'Write a message...',
                        isDense: true,
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send',
                    onPressed: _send,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
