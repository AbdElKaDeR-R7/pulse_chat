import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/chat_room_model.dart';

class ChatTile extends StatelessWidget {
  final ChatRoom room;
  final bool isSelected;
  final VoidCallback onTap;

  const ChatTile({
    super.key,
    required this.room,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final timeStr = DateFormat('HH:mm').format(room.lastMessageAt);

    return Material(
      color: isSelected
          ? scheme.primaryContainer.withOpacity(0.55)
          : Colors.transparent,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Stack(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: room.isGroup
                  ? scheme.secondaryContainer
                  : scheme.primaryContainer,
              child: Icon(
                room.isGroup ? Icons.groups_rounded : Icons.person_rounded,
                color: room.isGroup
                    ? scheme.onSecondaryContainer
                    : scheme.onPrimaryContainer,
              ),
            ),
            if (room.isOnline)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: scheme.surface, width: 2),
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          room.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          room.lastMessage,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              timeStr,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: room.unreadCount > 0
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
            ),
            if (room.unreadCount > 0) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${room.unreadCount}',
                  style: TextStyle(
                    color: scheme.onPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
