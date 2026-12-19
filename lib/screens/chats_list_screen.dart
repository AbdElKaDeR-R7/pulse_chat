import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/chat_provider.dart';
import '../widgets/chat_tile.dart';
import '../widgets/empty_state_widget.dart';

class ChatsListScreen extends StatefulWidget {
  final ValueChanged<String> onOpenRoom;

  const ChatsListScreen({
    super.key,
    required this.onOpenRoom,
  });

  @override
  State<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends State<ChatsListScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showNewChatDialog() async {
    final titleCtrl = TextEditingController();
    bool isGroup = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('New Chat Room'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Room or contact name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Group chat'),
                value: isGroup,
                onChanged: (val) => setDialogState(() => isGroup = val),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && titleCtrl.text.trim().isNotEmpty && mounted) {
      await context.read<ChatProvider>().createRoom(
            title: titleCtrl.text.trim(),
            isGroup: isGroup,
          );
      if (!mounted) {
        titleCtrl.dispose();
        return;
      }
      final selected = context.read<ChatProvider>().selectedRoomId;
      if (selected != null) widget.onOpenRoom(selected);
    }
    titleCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final filtered = chat.rooms.where((room) {
      if (_query.isEmpty) return true;
      return room.title.toLowerCase().contains(_query) ||
          room.lastMessage.toLowerCase().contains(_query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Chats',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'New chat',
            onPressed: _showNewChatDialog,
            icon: const Icon(Icons.add_comment_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search chats or messages...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.clear),
                      )
                    : null,
                isDense: true,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? EmptyStateWidget(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'No chats found',
                    subtitle: _query.isEmpty
                        ? 'Create a new chat room to start messaging.'
                        : 'No conversations match "$_query".',
                  )
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 76),
                    itemBuilder: (context, index) {
                      final room = filtered[index];
                      return ChatTile(
                        room: room,
                        isSelected: chat.selectedRoomId == room.id,
                        onTap: () {
                          context.read<ChatProvider>().selectRoom(room.id);
                          widget.onOpenRoom(room.id);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New Chat',
        onPressed: _showNewChatDialog,
        child: const Icon(Icons.edit_outlined),
      ),
    );
  }
}
