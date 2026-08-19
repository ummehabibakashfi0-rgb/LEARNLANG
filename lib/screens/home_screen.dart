import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat_model.dart';
import '../providers/chat_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/chat_list_tile.dart';
import '../widgets/error_state.dart';
import '../widgets/loading_indicator.dart';
import 'chat_screen.dart';
import 'language_select_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().loadChats();
    });
  }

  Future<void> _confirmDelete(ChatModel chat) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete conversation?'),
        content: Text(
          'This will permanently delete "${chat.title}" and all of its messages.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<ChatProvider>().deleteChat(chat.id);
    }
  }

  Future<void> _renameChat(ChatModel chat) async {
    final controller = TextEditingController(text: chat.title);
    final newTitle = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rename conversation'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(hintText: 'Conversation name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newTitle != null && newTitle.trim().isNotEmpty && mounted) {
      await context.read<ChatProvider>().renameChat(chat.id, newTitle.trim());
    }
  }

  Future<void> _startNewConversation() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LanguageSelectScreen()),
    );
    if (mounted) {
      context.read<ChatProvider>().loadChats();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 20,
        title: const _Wordmark(),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _startNewConversation,
        icon: const Icon(Icons.add),
        label: const Text('New Conversation'),
      ),
      body: Consumer<ChatProvider>(
        builder: (context, chatProvider, _) {
          return RefreshIndicator(
            onRefresh: chatProvider.loadChats,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: _HeroHeader(
                    hasConversations: chatProvider.chats.isNotEmpty,
                    conversationCount: chatProvider.chats.length,
                    onStart: _startNewConversation,
                  ),
                ),
                if (chatProvider.isLoading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: LoadingIndicator(),
                  )
                else if (chatProvider.error != null)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ErrorState(
                      message: chatProvider.error!,
                      onRetry: chatProvider.loadChats,
                    ),
                  )
                else if (chatProvider.chats.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyConversations(onStart: _startNewConversation),
                  )
                else ...[
                  const SliverPadding(
                    padding: EdgeInsets.fromLTRB(20, 24, 20, 8),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        'Your conversations',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.only(bottom: 100),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final chat = chatProvider.chats[index];
                        return ChatListTile(
                          chat: chat,
                          onTap: () {
                            chatProvider.selectChat(chat);
                            Navigator.of(context)
                                .push(
                                  MaterialPageRoute(
                                    builder: (_) => ChatScreen(chat: chat),
                                  ),
                                )
                                .then((_) => chatProvider.loadChats());
                          },
                          onRename: () => _renameChat(chat),
                          onDelete: () => _confirmDelete(chat),
                        );
                      }, childCount: chatProvider.chats.length),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9),
          ),
          child: const Text('🗣️', style: TextStyle(fontSize: 16)),
        ),
        const SizedBox(width: 10),
        RichText(
          text: const TextSpan(
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
            children: [
              TextSpan(text: 'Learn', style: TextStyle(color: Colors.white)),
              TextSpan(
                text: 'Lang',
                style: TextStyle(color: AppColors.coral),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.hasConversations,
    required this.conversationCount,
    required this.onStart,
  });

  final bool hasConversations;
  final int conversationCount;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topPadding + 72, 20, 28),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.heroGradient,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hasConversations ? 'Welcome back! 👋' : 'Hey there! 👋',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasConversations
                ? 'Ready to keep the streak going?'
                : 'Start your learning journey today',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasConversations
                ? 'Pick up where you left off, or start practicing a new language.'
                : 'Chat with your personal AI tutor in any of 10 languages — '
                      'get gentle corrections, English hints, and pronunciation '
                      'help with every reply.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.9),
              height: 1.4,
            ),
          ),
          if (!hasConversations) ...[
            const SizedBox(height: 18),
            const _GuidedSteps(),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: onStart,
                icon: const Icon(Icons.add_circle_outline),
                label: Text(
                  hasConversations ? 'Start a conversation' : "Let's begin",
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.accentDark,
                  elevation: 0,
                ),
              ),
              if (hasConversations) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$conversationCount active',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _GuidedSteps extends StatelessWidget {
  const _GuidedSteps();

  @override
  Widget build(BuildContext context) {
    const steps = [
      ('🌐', 'Pick a language'),
      ('💬', 'Start chatting'),
      ('🚀', 'Learn as you go'),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            if (i > 0)
              Icon(
                Icons.arrow_forward_rounded,
                size: 14,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            Expanded(
              child: Column(
                children: [
                  Text(steps[i].$1, style: const TextStyle(fontSize: 18)),
                  const SizedBox(height: 4),
                  Text(
                    steps[i].$2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyConversations extends StatelessWidget {
  const _EmptyConversations({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_bubble_outline,
                size: 40,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No conversations yet',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Start practicing a new language and your conversations '
              'will show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
