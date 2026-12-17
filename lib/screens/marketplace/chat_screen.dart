import 'package:flutter/material.dart';
import 'package:shop/constants.dart';
import 'package:shop/models/listing_model.dart';
import 'package:shop/route/route_constants.dart';
import 'package:shop/screens/auth/views/login_screen.dart';
import 'package:shop/services/local_database.dart';
import 'package:shop/services/supabase_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    this.listing,
    this.conversationId,
    this.listingId,
    this.name = 'البائع',
  });

  final ListingModel? listing;
  final String? conversationId;
  final String? listingId;
  final String name;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  List<Map<String, Object?>> _localMessages = [];
  List<Map<String, Object?>> _localConversations = [];
  List<Map<String, dynamic>> _conversations = [];
  Stream<List<Map<String, dynamic>>>? _messageStream;
  String? _conversationId;
  String? _error;
  bool _loaded = false;
  bool _sending = false;

  bool get _usesSupabase => SupabaseService.isConfigured;
  String get _chatName => widget.listing?.title ?? widget.name;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    if (!_usesSupabase) {
      if (widget.listing != null ||
          widget.conversationId != null ||
          widget.listingId != null) {
        await _loadLocalMessages();
      } else {
        await _loadLocalInbox();
      }
      return;
    }

    if (SupabaseService.currentUser == null) {
      if (mounted) setState(() => _loaded = true);
      return;
    }

    try {
      if (widget.listing != null) {
        _setConversation(
          await SupabaseService.createOrGetConversation(widget.listing!.id),
        );
      } else if (widget.conversationId != null) {
        _setConversation(widget.conversationId!);
      } else {
        _conversations = await SupabaseService.loadConversations();
      }
      _error = null;
    } catch (error) {
      _error = 'تعذر تحميل المحادثة. تحقق من اتصالك وحاول مجددًا.';
      debugPrint('Chat initialization failed: $error');
    } finally {
      if (mounted) setState(() => _loaded = true);
    }
  }

  void _setConversation(String id) {
    _conversationId = id;
    _messageStream = SupabaseService.watchMessages(id);
  }

  Future<void> _loadLocalMessages() async {
    try {
      final db = await LocalDatabase.instance.database;
      final localListingId = widget.listing?.id ?? widget.listingId;
      final rows = localListingId != null
          ? await db.query(
              'chats',
              where: 'listingId = ?',
              whereArgs: [localListingId],
              orderBy: 'id ASC',
            )
          : await db.query(
              'chats',
              where: 'name = ?',
              whereArgs: [_chatName],
              orderBy: 'id ASC',
            );
      if (!mounted) return;
      setState(() {
        _localMessages = rows;
        _loaded = true;
        _error = null;
      });
    } catch (error) {
      debugPrint('Local chat load failed: $error');
      if (mounted) {
        setState(() {
          _loaded = true;
          _error = 'تعذر تحميل المحادثة المحلية.';
        });
      }
    }
  }

  Future<void> _loadLocalInbox() async {
    try {
      final db = await LocalDatabase.instance.database;
      final rows = await db.rawQuery('''
        SELECT c.*
        FROM chats c
        INNER JOIN (
          SELECT COALESCE(listingId, name) AS chat_key, MAX(id) AS max_id
          FROM chats
          GROUP BY COALESCE(listingId, name)
        ) latest ON c.id = latest.max_id
        ORDER BY c.id DESC
      ''');
      if (!mounted) return;
      setState(() {
        _localConversations = rows;
        _loaded = true;
        _error = null;
      });
    } catch (error) {
      debugPrint('Local chat inbox load failed: $error');
      if (mounted) {
        setState(() {
          _loaded = true;
          _error = 'تعذر تحميل المحادثات المحلية.';
        });
      }
    }
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      if (_usesSupabase) {
        final conversationId = _conversationId;
        if (conversationId == null) {
          throw StateError('Conversation is not ready.');
        }
        await SupabaseService.sendChatMessage(conversationId, body);
      } else {
        final db = await LocalDatabase.instance.database;
        await db.insert('chats', {
          'name': _chatName,
          'listingId': widget.listing?.id ?? widget.listingId,
          'text': body,
          'sentByMe': 1,
          'createdAt': DateTime.now().toIso8601String(),
        });
        await _loadLocalMessages();
      }
      _controller.clear();
    } catch (error) {
      debugPrint('Chat send failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إرسال الرسالة. حاول مجددًا.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseService.currentUser;
    final title = widget.listing?.title ??
        (widget.conversationId == null &&
                widget.listingId == null &&
                (widget.listing == null)
            ? 'المحادثات'
            : widget.name);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: _usesSupabase && user == null
          ? _buildSignInPrompt()
          : widget.listing == null &&
                  widget.conversationId == null &&
                  !_usesSupabase
              ? _buildLocalInbox()
              : widget.listing == null &&
                      widget.conversationId == null &&
                      _usesSupabase
                  ? _buildInbox()
                  : _buildConversation(),
    );
  }

  Widget _buildLocalInbox() {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _buildError(_error!);
    if (_localConversations.isEmpty) {
      return RefreshIndicator(
        onRefresh: _initialize,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 180),
            Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.chat_bubble_outline,
                      size: 52, color: Color(0xFF8A9492)),
                  SizedBox(height: 12),
                  Text(
                    'لا توجد محادثات بعد',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'افتح إعلاناً واضغط «محادثة» لبدء التواصل.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _initialize,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _localConversations.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final conversation = _localConversations[index];
          final name = conversation['name'] as String? ?? 'المحادثة';
          final text = conversation['text'] as String? ?? '';
          final listingId = conversation['listingId'] as String?;
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFE8F3F1),
              foregroundColor: primaryColor,
              child: Text(
                name.isNotEmpty ? name.substring(0, 1) : 'م',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.chevron_left),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => ChatScreen(
                    listingId: listingId,
                    conversationId: listingId == null ? name : null,
                    name: name,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSignInPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 12),
            const Text(
              'سجّل الدخول لبدء المحادثة ومزامنتها مع حسابك.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => LoginScreen(
                    redirectRoute: chatScreenRoute,
                    redirectArguments: widget.listing,
                  ),
                ),
              ),
              child: const Text('تسجيل الدخول'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInbox() {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _buildError(_error!);
    if (_conversations.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'لا توجد محادثات بعد. افتح إعلاناً واضغط «محادثة» للتواصل مع صاحبه.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final currentUserId = SupabaseService.currentUser?.id;
    return RefreshIndicator(
      onRefresh: _initialize,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _conversations.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final conversation = _conversations[index];
          final listingData = conversation['listings'];
          final listingTitle = listingData is Map<String, dynamic>
              ? listingData['title'] as String? ?? 'إعلان'
              : 'إعلان';
          final isBuyer = conversation['buyer_id'] == currentUserId;
          return ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.chat_bubble_outline),
            ),
            title: Text(listingTitle),
            subtitle: Text(isBuyer ? 'أنت المشتري' : 'أنت البائع'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ChatScreen(
                  conversationId: conversation['id'] as String,
                  name: listingTitle,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildConversation() {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _buildError(_error!);

    return Column(
      children: [
        if (!_usesSupabase)
          Container(
            width: double.infinity,
            color: const Color(0xFFFFF3CD),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: const Text(
              'هذه محادثة تجريبية محفوظة على هذا الجهاز فقط.',
              textAlign: TextAlign.center,
            ),
          ),
        Expanded(
          child: _usesSupabase ? _buildRemoteMessages() : _buildLocalMessages(),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    maxLines: 4,
                    minLines: 1,
                    maxLength: 2000,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(hintText: 'اكتب رسالتك'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending || _controller.text.trim().isEmpty
                      ? null
                      : _send,
                  icon: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRemoteMessages() {
    final stream = _messageStream;
    if (stream == null) return _buildError('تعذر فتح تدفق الرسائل.');
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _buildError('تعذر تحميل الرسائل.');
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final messages = snapshot.data!;
        return _messageList(
          messages,
          (message) => message['sender_id'] == SupabaseService.currentUser?.id,
          (message) => message['body'] as String,
        );
      },
    );
  }

  Widget _buildLocalMessages() => _messageList(
        _localMessages,
        (message) => message['sentByMe'] == 1,
        (message) => message['text'] as String,
      );

  Widget _messageList(
    List<Map<String, dynamic>> messages,
    bool Function(Map<String, dynamic>) isMine,
    String Function(Map<String, dynamic>) bodyOf,
  ) {
    if (messages.isEmpty) {
      return const Center(child: Text('ابدأ المحادثة بإرسال رسالة.'));
    }
    final colorScheme = Theme.of(context).colorScheme;
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.all(16),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[messages.length - index - 1];
        final mine = isMine(message);
        final createdAt = message['created_at'] ?? message['createdAt'];
        final timeLabel = _formatMessageTime(createdAt);
        return Align(
          alignment: mine
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 300),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
            decoration: BoxDecoration(
              color: mine ? primaryColor : colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft:
                    mine ? const Radius.circular(16) : const Radius.circular(4),
                bottomRight:
                    mine ? const Radius.circular(4) : const Radius.circular(16),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  bodyOf(message),
                  textAlign: TextAlign.start,
                  style: TextStyle(
                    color: mine ? Colors.white : colorScheme.onSurface,
                    height: 1.45,
                  ),
                ),
                if (timeLabel.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    timeLabel,
                    style: TextStyle(
                      color: mine
                          ? const Color(0xCCFFFFFF)
                          : colorScheme.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatMessageTime(Object? value) {
    if (value == null) return '';
    final date = value is DateTime
        ? value
        : DateTime.tryParse(value.toString())?.toLocal();
    if (date == null) return '';
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Widget _buildError(String message) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    _loaded = false;
                    _error = null;
                  });
                  _initialize();
                },
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
}
