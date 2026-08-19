import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/chat_model.dart';
import '../models/language_model.dart';
import '../providers/chat_provider.dart';
import '../providers/message_provider.dart';
import '../widgets/chat_input_bar.dart';
import '../widgets/loading_indicator.dart';
import '../widgets/message_bubble.dart';
import '../theme/app_colors.dart';

const _starterPrompts = <String>[
  'Say hello and introduce yourself',
  'Ask how someone is doing',
  'Order food at a restaurant',
  'Ask for directions',
];

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.chat});

  final ChatModel chat;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  late ChatModel _chat;

  @override
  void initState() {
    super.initState();
    _chat = widget.chat;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final provider = context.read<MessageProvider>();
      provider.clear();
      await provider.loadMessages(_chat.id);
      _scrollToBottom();
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send(String text) async {
    final chatProvider = context.read<ChatProvider>();
    await context.read<MessageProvider>().sendMessage(
      _chat.id,
      text,
      _chat.language,
      chatProvider: chatProvider,
    );
    _scrollToBottom();
    final renamed = chatProvider.chats.where((c) => c.id == _chat.id);
    if (renamed.isNotEmpty && mounted) {
      setState(() => _chat = renamed.first);
    }
  }

  Future<void> _retry() async {
    final chatProvider = context.read<ChatProvider>();
    await context.read<MessageProvider>().retryLastMessage(chatProvider);
    _scrollToBottom();
  }

  Future<void> _renameChat() async {
    final controller = TextEditingController(text: _chat.title);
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

    if (newTitle == null || newTitle.trim().isEmpty || !mounted) return;
    final chatProvider = context.read<ChatProvider>();
    await chatProvider.renameChat(_chat.id, newTitle.trim());
    if (mounted) {
      setState(() => _chat = _chat.copyWith(title: newTitle.trim()));
    }
  }

  Future<void> _deleteChat() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete conversation?'),
        content: Text(
          'This will permanently delete "${_chat.title}" and all of its messages.',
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
      await context.read<ChatProvider>().deleteChat(_chat.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = LanguageModel.byDisplayName(_chat.language);
    final flag = language?.flagEmoji ?? '🌐';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(flag, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _chat.title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(_chat.language, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'rename') _renameChat();
              if (value == 'delete') _deleteChat();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'rename',
                child: ListTile(
                  leading: Icon(Icons.edit_outlined),
                  title: Text('Rename'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  leading: Icon(Icons.delete_outline, color: AppColors.error),
                  title: Text(
                    'Delete',
                    style: TextStyle(color: AppColors.error),
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: Consumer<MessageProvider>(
        builder: (context, messageProvider, _) {
          return Column(
            children: [
              Expanded(child: _buildBody(messageProvider)),
              if (messageProvider.error != null && messageProvider.canRetry)
                _ErrorBanner(message: messageProvider.error!, onRetry: _retry),
              ChatInputBar(onSend: _send, isSending: messageProvider.isSending),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(MessageProvider messageProvider) {
    if (messageProvider.isLoading) {
      return const LoadingIndicator();
    }
    if (messageProvider.messages.isEmpty && !messageProvider.isSending) {
      final language = LanguageModel.byDisplayName(_chat.language);
      return _GuidedStart(language: language, onPromptTap: _send);
    }

    final itemCount =
        messageProvider.messages.length + (messageProvider.isSending ? 1 : 0);

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index >= messageProvider.messages.length) {
          return const TypingBubble();
        }
        return MessageBubble(message: messageProvider.messages[index]);
      },
    );
  }
}

class _GuidedStart extends StatelessWidget {
  const _GuidedStart({required this.language, required this.onPromptTap});

  final LanguageModel? language;
  final ValueChanged<String> onPromptTap;

  @override
  Widget build(BuildContext context) {
    final name = language?.displayName ?? 'this language';
    final flag = language?.flagEmoji ?? '🌐';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
      child: Column(
        children: [
          Text(flag, style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text(
            'Ready to practice $name?',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Type a message below, or tap a suggestion to get started.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: _starterPrompts
                .map(
                  (prompt) => ActionChip(
                    label: Text(prompt),
                    backgroundColor: AppColors.accent.withValues(alpha: 0.1),
                    labelStyle: const TextStyle(
                      color: AppColors.accentDark,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide.none,
                    onPressed: () => onPromptTap(prompt),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
