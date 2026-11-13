import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../ui.dart';
import 'report_page.dart';

// Format HH:mm pour les bulles de chat
String _formatTime(dynamic input) {
  if (input == null) return '';
  try {
    final dt = input is DateTime
        ? input
        : DateTime.parse(input.toString()).toLocal();
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  } catch (_) {
    return '';
  }
}

/// Page de chat temps réel entre client et prestataire pour une commande.
class OrderChatPage extends StatefulWidget {
  final String orderId;
  const OrderChatPage({super.key, required this.orderId});

  @override
  State<OrderChatPage> createState() => _OrderChatPageState();
}

class _OrderChatPageState extends State<OrderChatPage> {
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _messages = <Map<String, dynamic>>[];
  RealtimeChannel? _channel;
  bool _sending = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _subscribeRealtime();
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    try {
      final db = Supabase.instance.client;
      final rows = await db
          .from('order_messages')
          .select('id, order_id, sender_id, body, read_at, created_at')
          .eq('order_id', widget.orderId)
          .order('created_at', ascending: true)
          .then((r) => List<Map<String, dynamic>>.from(r as Iterable));

      if (!mounted) return;
      setState(() {
        _messages.clear();
        _messages.addAll(rows);
        _loading = false;
      });
      _scrollToBottom();
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _subscribeRealtime() {
    final db = Supabase.instance.client;
    _channel = db.channel('order_chat_${widget.orderId}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'order_messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'order_id',
          value: widget.orderId,
        ),
        callback: (payload) {
          final row = payload.newRecord;
          if (mounted) {
            // Éviter les doublons si on vient d'envoyer le message
            final alreadyHas = _messages.any((m) => m['id'] == row['id']);
            if (!alreadyHas) {
              setState(() => _messages.add(row));
              _scrollToBottom();
            }
          }
        },
      )
      ..subscribe();
  }

  Future<void> _sendMessage() async {
    final body = _textCtrl.text.trim();
    if (body.isEmpty || _sending) return;

    setState(() => _sending = true);
    _textCtrl.clear();

    try {
      final db = Supabase.instance.client;
      final me = db.auth.currentUser!.id;

      final row = await db
          .from('order_messages')
          .insert({'order_id': widget.orderId, 'sender_id': me, 'body': body})
          .select()
          .single()
          .then((r) => Map<String, dynamic>.from(r as Map));

      if (mounted) {
        setState(() {
          _messages.add(row);
          _sending = false;
        });
        _scrollToBottom();
      }
    } catch (_) {
      if (mounted) setState(() => _sending = false);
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final me = Supabase.instance.client.auth.currentUser?.id ?? '';

    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xFF141416)
          : const Color(0xFFF5F5F7),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E1E22) : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Messagerie'),
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
            Text(
              tr('Commande • ${widget.orderId.substring(0, 8).toUpperCase()}'),
              style: TextStyle(
                fontSize: 11,
                color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
              ),
            ),
          ],
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark ? ReaColors.white : ReaColors.black,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(
              Icons.more_vert,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
            color: isDark ? const Color(0xFF27272A) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (value) {
              if (value == 'report') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReportPage(orderId: widget.orderId),
                  ),
                );
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'report',
                child: Row(
                  children: [
                    const Icon(
                      Icons.flag_outlined,
                      size: 18,
                      color: Colors.red,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Signaler un problème',
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white : ReaColors.black,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
          ),
        ),
      ),
      body: Column(
        children: [
          // â”€â”€ Liste des messages â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: ReaColors.yellow,
                      strokeWidth: 2.5,
                    ),
                  )
                : _messages.isEmpty
                ? _EmptyChat(isDark: isDark)
                : ListView.separated(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    itemCount: _messages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, idx) {
                      final msg = _messages[idx];
                      final isMe = msg['sender_id'] == me;
                      final body = msg['body']?.toString() ?? '';
                      final time = _formatTime(msg['created_at']);

                      return _ChatBubble(
                        body: body,
                        time: time,
                        isMe: isMe,
                        isDark: isDark,
                      );
                    },
                  ),
          ),

          // â”€â”€ Barre de saisie â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _ChatInput(
            controller: _textCtrl,
            sending: _sending,
            isDark: isDark,
            onSend: _sendMessage,
          ),
        ],
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// Bulle de message
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _ChatBubble extends StatelessWidget {
  final String body;
  final String time;
  final bool isMe;
  final bool isDark;

  const _ChatBubble({
    required this.body,
    required this.time,
    required this.isMe,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isMe
                ? ReaColors.yellow
                : (isDark ? const Color(0xFF27272A) : Colors.white),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMe ? 16 : 4),
              bottomRight: Radius.circular(isMe ? 4 : 16),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
            border: isMe
                ? null
                : Border.all(
                    color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
                    width: 0.5,
                  ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                body,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  color: isMe
                      ? ReaColors.black
                      : (isDark ? ReaColors.white : ReaColors.black),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                time,
                style: TextStyle(
                  fontSize: 10,
                  color: isMe
                      ? ReaColors.black.withValues(alpha: 0.55)
                      : (isDark
                            ? const Color(0xFF6B7280)
                            : ReaColors.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// Barre de saisie
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _ChatInput extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final bool isDark;
  final VoidCallback onSend;

  const _ChatInput({
    required this.controller,
    required this.sending,
    required this.isDark,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        12,
        10,
        12,
        MediaQuery.of(context).padding.bottom + 10,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E22) : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF141416)
                    : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark ? ReaColors.darkBorder : ReaColors.greyBorder,
                ),
              ),
              child: TextField(
                controller: controller,
                maxLines: 4,
                minLines: 1,
                maxLength: 1000,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? ReaColors.white : ReaColors.black,
                ),
                decoration: InputDecoration(
                  hintText: tr('Écrivez un message...'),
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: isDark
                        ? const Color(0xFF6B7280)
                        : ReaColors.textMuted,
                  ),
                  border: InputBorder.none,
                  counterText: '',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: sending ? null : onSend,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: sending
                    ? ReaColors.yellow.withValues(alpha: 0.4)
                    : ReaColors.yellow,
                shape: BoxShape.circle,
              ),
              child: sending
                  ? const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: ReaColors.black,
                        ),
                      ),
                    )
                  : const Icon(
                      Icons.send_rounded,
                      color: ReaColors.black,
                      size: 20,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// Chat vide
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _EmptyChat extends StatelessWidget {
  final bool isDark;
  const _EmptyChat({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: ReaColors.yellow.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_outlined,
              size: 32,
              color: ReaColors.yellow,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            tr('Aucun message pour le moment'),
            style: TextStyle(
              fontFamily: 'Montserrat',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: isDark ? ReaColors.white : ReaColors.black,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr('Démarrez la conversation avec votre prestataire.'),
            style: TextStyle(
              fontSize: 13,
              color: isDark ? const Color(0xFF9CA3AF) : ReaColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
