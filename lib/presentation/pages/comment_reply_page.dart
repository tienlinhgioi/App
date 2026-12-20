import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../locator.dart';
import 'comment_page.dart';

/// Trang tra loi binh luan co ho tro sticker/emoji giong ban goc (`comment_reply_page.dart`).
class CommentReplyPage extends StatefulWidget {
  final int comicId;
  final int chapterId;
  final Map<String, dynamic> parentComment;

  const CommentReplyPage({
    super.key,
    required this.comicId,
    required this.parentComment,
    this.chapterId = 0,
  });

  @override
  State<CommentReplyPage> createState() => _CommentReplyPageState();
}

class _CommentReplyPageState extends State<CommentReplyPage> {
  final _userDs = sl<UserRemoteDataSource>();
  final _textController = TextEditingController();
  final _focusNode = FocusNode();

  List<Map<String, dynamic>> _replies = const [];
  List<dynamic> _emojis = const [];
  bool _loading = true;
  bool _sending = false;
  bool _showEmojiPicker = false;

  int get _parentId => int.tryParse('${widget.parentComment['id'] ?? 0}') ?? 0;

  @override
  void initState() {
    super.initState();
    _fetchReplies();
    _fetchEmojis();
    _focusNode.addListener(() {
      if (_focusNode.hasFocus && _showEmojiPicker) {
        setState(() => _showEmojiPicker = false);
      }
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _fetchEmojis() async {
    try {
      final list = await _userDs.getEmojis();
      if (!mounted) return;
      setState(() => _emojis = list);
    } catch (_) {}
  }

  Future<void> _fetchReplies() async {
    setState(() => _loading = _replies.isEmpty);
    try {
      final list = await _userDs.getCommentReplyList(
        comicId: widget.comicId,
        chapterId: widget.chapterId,
        commentId: _parentId,
      );
      if (!mounted) return;
      setState(() {
        _replies = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _sendReply({String? stickerImageUrl}) async {
    final text = stickerImageUrl != null
        ? '<img src="$stickerImageUrl" />'
        : _textController.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      final ok = await _userDs.addComment(
        comicId: widget.comicId,
        chapterId: widget.chapterId,
        content: text,
        parentId: _parentId,
        mentionId: _parentId,
      );
      if (!mounted) return;
      if (ok) {
        if (stickerImageUrl == null) _textController.clear();
        await _fetchReplies();
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final parent = widget.parentComment;
    return Scaffold(
      appBar: AppBar(title: const Text('Trả lời bình luận')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text((parent['name'] ?? 'Ẩn danh').toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                CommentRichContent(rawContent: (parent['content'] ?? '').toString()),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _replies.isEmpty
                    ? const Center(child: Text('Chưa có phản hồi nào'))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(24, 0, 12, 12),
                        itemCount: _replies.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final r = _replies[i];
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CommentAvatarWithFrame(
                                avatarUrl: (r['avatar'] ?? '').toString(),
                                frameUrl: (r['avatar_frame'] ?? '').toString(),
                                size: 34,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text((r['name'] ?? 'Ẩn danh').toString(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                      const SizedBox(height: 4),
                                      CommentRichContent(rawContent: (r['content'] ?? '').toString()),
                                      const SizedBox(height: 4),
                                      Text((r['time'] ?? '').toString(), style: const TextStyle(fontSize: 10.5, color: Colors.white54)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(_showEmojiPicker ? Icons.keyboard_alt_outlined : Icons.sentiment_satisfied_alt_outlined),
                    onPressed: () {
                      if (_showEmojiPicker) {
                        setState(() => _showEmojiPicker = false);
                        _focusNode.requestFocus();
                      } else {
                        _focusNode.unfocus();
                        setState(() => _showEmojiPicker = true);
                      }
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: _textController,
                      focusNode: _focusNode,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendReply(),
                      decoration: const InputDecoration(
                        hintText: 'Viết trả lời...',
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: _sending
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send_rounded),
                    onPressed: _sending ? null : () => _sendReply(),
                  ),
                ],
              ),
            ),
          ),
          if (_showEmojiPicker) _buildStickerGrid(),
        ],
      ),
    );
  }

  Widget _buildStickerGrid() {
    final urls = <String>[];
    for (final e in _emojis) {
      if (e is Map && (e['data'] is List || e['items'] is List)) {
        final items = (e['data'] ?? e['items']) as List;
        for (final sub in items) {
          final u = sub is Map ? (sub['image'] ?? sub['url'] ?? '').toString() : '';
          if (u.startsWith('http')) urls.add(u);
        }
      } else if (e is Map) {
        final u = (e['image'] ?? e['url'] ?? '').toString();
        if (u.startsWith('http')) urls.add(u);
      }
    }

    return Container(
      height: 210,
      color: Theme.of(context).scaffoldBackgroundColor,
      child: urls.isEmpty
          ? const Center(child: Text('Đang tải sticker...'))
          : GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: urls.length,
              itemBuilder: (context, i) => InkWell(
                onTap: () => _sendReply(stickerImageUrl: urls[i]),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: CachedNetworkImage(imageUrl: urls[i], fit: BoxFit.contain, memCacheWidth: 160),
                ),
              ),
            ),
    );
  }
}
