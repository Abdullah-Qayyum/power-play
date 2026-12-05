import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models/chat_model.dart';
import 'services/chat_service.dart';
import 'services/auth_service.dart';
import 'services/user_service.dart';
import 'models/user_model.dart' as app;
import 'chat_detail_screen.dart';
import 'utils/constants.dart';
import 'widgets/empty_state_widget.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final ChatService _chatService = ChatService();
  final AuthService _authService = AuthService();
  final UserService _userService = UserService();

  @override
  Widget build(BuildContext context) {
    final currentUser = _authService.currentFirebaseUser;

    if (currentUser == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: Text('Please login to chat', style: TextStyle(color: Colors.white))),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Messages', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: StreamBuilder<List<Chat>>(
        stream: _chatService.getChats(currentUser.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.chat_bubble_outline,
              title: 'No Messages Yet',
              message: 'Your conversations will appear here once you start chatting.',
            );
          }

          final chats = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chat = chats[index];
              final unreadCount = chat.unreadCount[currentUser.uid] ?? 0;
              final otherParticipantId = chat.participants.firstWhere((p) => p != currentUser.uid);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ChatDetailScreen(
                          chatId: chat.id,
                          otherParticipantId: otherParticipantId,
                          venueName: chat.venueName,
                        ),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: unreadCount > 0 ? AppColors.primary.withValues(alpha: 0.3) : AppColors.surfaceLight,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Venue Image
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            image: chat.venueImageUrl != null
                                ? DecorationImage(
                                    image: NetworkImage(chat.venueImageUrl!),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                            color: AppColors.surfaceLight,
                          ),
                          child: chat.venueImageUrl == null
                              ? const Icon(Icons.stadium, color: Colors.white24)
                              : null,
                        ),
                        const SizedBox(width: 16),
                        // Chat Info
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          chat.venueName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: Colors.white,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        FutureBuilder<app.User?>(
                                          future: _userService.getUserById(otherParticipantId),
                                          builder: (context, userSnapshot) {
                                            final name = userSnapshot.data?.name ?? 'Loading...';
                                            return Text(
                                              name,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    _formatTime(chat.lastMessageTime),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      chat.lastMessage.isEmpty ? 'Start a conversation' : chat.lastMessage,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: unreadCount > 0 ? Colors.white : AppColors.textSecondary,
                                        fontWeight: unreadCount > 0 ? FontWeight.bold : FontWeight.normal,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (unreadCount > 0)
                                    Container(
                                      margin: const EdgeInsets.only(left: 8),
                                      padding: const EdgeInsets.all(6),
                                      decoration: const BoxDecoration(
                                        color: AppColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        unreadCount.toString(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final chatDate = DateTime(time.year, time.month, time.day);

    if (chatDate == today) {
      return DateFormat.Hm().format(time);
    } else {
      return DateFormat('dd/MM').format(time);
    }
  }
}
