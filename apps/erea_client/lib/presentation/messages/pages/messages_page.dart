import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/theme/rea_colors.dart';
import '../../../core/theme/rea_text_styles.dart';

/// Page liste des conversations
class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  final _client = Supabase.instance.client;
  List<Map<String, dynamic>> _conversations = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return;

      // TODO: table conversations à créer dans Supabase
      // final data = await _client
      //   .from('conversations')
      //   .select('*, last_message:messages(content, created_at)')
      //   .or('client_id.eq.$userId,provider_id.eq.$userId')
      //   .order('updated_at', ascending: false);

      // Mock data en attendant
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) {
        setState(() {
          _conversations = [
            {
              'id': '1',
              'partner_name': 'Kevin Barber',
              'last_message': 'Je serai disponible à 10h',
              'last_time': DateTime.now().subtract(const Duration(minutes: 5)),
              'unread': 2,
            },
            {
              'id': '2',
              'partner_name': 'Marie Style',
              'last_message': 'Merci pour votre réservation !',
              'last_time': DateTime.now().subtract(const Duration(hours: 2)),
              'unread': 0,
            },
          ];
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.grey,
      appBar: AppBar(title: const Text('Messages')),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: ReaColors.yellow))
          : _conversations.isEmpty
              ? _EmptyMessages()
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _conversations.length,
                  itemBuilder: (context, i) {
                    final conv = _conversations[i];
                    return _ConversationTile(
                      conversation: conv,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatPage(
                            conversationId: conv['id'] as String,
                            partnerName: conv['partner_name'] as String,
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final Map<String, dynamic> conversation;
  final VoidCallback onTap;
  const _ConversationTile(
      {required this.conversation, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final unread = conversation['unread'] as int;
    final lastTime = conversation['last_time'] as DateTime;
    final diff = DateTime.now().difference(lastTime);
    final timeStr = diff.inMinutes < 60
        ? '${diff.inMinutes}min'
        : diff.inHours < 24
            ? '${diff.inHours}h'
            : '${diff.inDays}j';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: ReaColors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: ReaColors.dark,
          child: Text(
            (conversation['partner_name'] as String).isNotEmpty
                ? (conversation['partner_name'] as String)[0]
                : '?',
            style: ReaTextStyles.labelLarge
                .copyWith(color: ReaColors.white),
          ),
        ),
        title: Text(
          conversation['partner_name'] as String,
          style: ReaTextStyles.labelLarge,
        ),
        subtitle: Text(
          conversation['last_message'] as String,
          style: ReaTextStyles.bodySmall.copyWith(
            color: unread > 0
                ? ReaColors.black
                : const Color(0xFF9CA3AF),
            fontWeight:
                unread > 0 ? FontWeight.w600 : FontWeight.w400,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(timeStr, style: ReaTextStyles.caption),
            const SizedBox(height: 4),
            if (unread > 0)
              Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  color: ReaColors.yellow,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$unread',
                  style: ReaTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ReaColors.black,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyMessages extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('💬', style: TextStyle(fontSize: 56)),
          SizedBox(height: 16),
          Text('Aucun message', style: ReaTextStyles.bodyMedium),
        ],
      ),
    );
  }
}

// ── PAGE CHAT ─────────────────────────────────────────────────────────────────

class ChatPage extends StatefulWidget {
  final String conversationId;
  final String partnerName;
  const ChatPage(
      {super.key, required this.conversationId, required this.partnerName});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _client = Supabase.instance.client;
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<_Message> _messages = [];
  RealtimeChannel? _channel;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _subscribeToRealtime();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    // TODO: charger depuis Supabase
    // final data = await _client
    //   .from('messages')
    //   .select()
    //   .eq('conversation_id', widget.conversationId)
    //   .order('created_at', ascending: true);

    // Mock messages
    setState(() {
      _messages.addAll([
        _Message(
          content: 'Bonjour ! Je voudrais réserver une coupe pour demain.',
          isMe: true,
          time: DateTime.now().subtract(const Duration(minutes: 30)),
        ),
        _Message(
          content: 'Bonjour ! Bien sûr, je suis disponible à partir de 9h.',
          isMe: false,
          time: DateTime.now().subtract(const Duration(minutes: 28)),
        ),
        _Message(
          content: 'Je serai disponible à 10h',
          isMe: false,
          time: DateTime.now().subtract(const Duration(minutes: 5)),
        ),
      ]);
    });
    _scrollToBottom();
  }

  void _subscribeToRealtime() {
    // Supabase Realtime — écouter les nouveaux messages
    _channel = _client
        .channel('messages:${widget.conversationId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: widget.conversationId,
          ),
          callback: (payload) {
            final newMsg = payload.newRecord;
            final myId = _client.auth.currentUser?.id;
            setState(() {
              _messages.add(_Message(
                content: newMsg['content'] as String,
                isMe: newMsg['sender_id'] == myId,
                time: DateTime.parse(newMsg['created_at'] as String),
              ));
            });
            _scrollToBottom();
          },
        )
        .subscribe();
  }

  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _isSending) return;

    final myId = _client.auth.currentUser?.id;
    _msgCtrl.clear();

    setState(() {
      _isSending = true;
      _messages.add(_Message(
        content: text,
        isMe: true,
        time: DateTime.now(),
        isPending: true,
      ));
    });
    _scrollToBottom();

    try {
      // TODO: insérer via Supabase
      // await _client.from('messages').insert({
      //   'conversation_id': widget.conversationId,
      //   'sender_id': myId,
      //   'content': text,
      // });

      await Future.delayed(const Duration(milliseconds: 300));

      setState(() {
        _messages.last = _Message(
          content: text,
          isMe: true,
          time: DateTime.now(),
          isPending: false,
        );
        _isSending = false;
      });
    } catch (_) {
      setState(() => _isSending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReaColors.grey,
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: ReaColors.dark,
              child: Text(
                widget.partnerName.isNotEmpty
                    ? widget.partnerName[0]
                    : '?',
                style: ReaTextStyles.bodySmall
                    .copyWith(color: ReaColors.white),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.partnerName, style: ReaTextStyles.labelLarge),
                Row(
                  children: [
                    Container(
                      width: 8, height: 8,
                      decoration: const BoxDecoration(
                        color: ReaColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text('En ligne', style: ReaTextStyles.caption),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, i) => _MessageBubble(msg: _messages[i]),
            ),
          ),
          _InputBar(
            controller: _msgCtrl,
            onSend: _sendMessage,
            isSending: _isSending,
          ),
        ],
      ),
    );
  }
}

// ── BULLE DE MESSAGE ──────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final _Message msg;
  const _MessageBubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: msg.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        decoration: BoxDecoration(
          color: msg.isMe ? ReaColors.black : ReaColors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(msg.isMe ? 16 : 4),
            bottomRight: Radius.circular(msg.isMe ? 4 : 16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment:
              msg.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              msg.content,
              style: ReaTextStyles.bodySmall.copyWith(
                color: msg.isMe ? ReaColors.white : ReaColors.black,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${msg.time.hour.toString().padLeft(2, '0')}:${msg.time.minute.toString().padLeft(2, '0')}',
                  style: ReaTextStyles.caption.copyWith(
                    color: msg.isMe
                        ? Colors.white54
                        : const Color(0xFF9CA3AF),
                  ),
                ),
                if (msg.isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    msg.isPending
                        ? Icons.access_time_rounded
                        : Icons.done_all_rounded,
                    size: 12,
                    color: msg.isPending
                        ? Colors.white38
                        : ReaColors.yellow,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── BARRE D'ENVOI ─────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final bool isSending;
  const _InputBar({
    required this.controller,
    required this.onSend,
    required this.isSending,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 16, right: 8,
        bottom: MediaQuery.of(context).viewInsets.bottom + 12,
        top: 8,
      ),
      decoration: const BoxDecoration(
        color: ReaColors.white,
        boxShadow: [
          BoxShadow(color: Color(0x0F000000), blurRadius: 10, offset: Offset(0, -2)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: 4,
              minLines: 1,
              textCapitalization: TextCapitalization.sentences,
              style: ReaTextStyles.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Écrire un message...',
                hintStyle: ReaTextStyles.bodySmall
                    .copyWith(color: const Color(0xFF9CA3AF)),
                filled: true,
                fillColor: ReaColors.grey,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
              ),
              onSubmitted: (_) => onSend(),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: isSending ? null : onSend,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: isSending ? ReaColors.grey : ReaColors.yellow,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.send_rounded,
                color: isSending ? const Color(0xFF9CA3AF) : ReaColors.black,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── MODÈLE ────────────────────────────────────────────────────────────────────

class _Message {
  final String content;
  final bool isMe;
  final DateTime time;
  final bool isPending;

  const _Message({
    required this.content,
    required this.isMe,
    required this.time,
    this.isPending = false,
  });
}
