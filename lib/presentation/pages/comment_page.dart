import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../data/datasources/user_remote_datasource.dart';
import '../../locator.dart';
import 'comment_reply_page.dart';

/// Binh luan truyen co ho tro anh sticker/emoji (dong bo giao dien & API voi ban goc).
/// Co the dung nhu mot tab ke ben truyen (`embedded: true`) hoac mo thanh trang rieng.
class CommentPage extends StatefulWidget {
  final int comicId;
  final int chapterId;
  final String title;
  final bool embedded;

  const CommentPage({
    super.key,
    required this.comicId,
    this.chapterId = 0,
    this.title = 'Bình luận',
    this.embedded = false,
  });

  @override
  State<CommentPage> createState() => _CommentPageState();
}

class _CommentPageState extends State<CommentPage> {
  final _userDs = sl<UserRemoteDataSource>();
  final _textController = TextEditingController();
  final _focusNode = FocusNode();

  List<Map<String, dynamic>> _comments = const [];
  List<dynamic> _emojis = const [];
  bool _loading = true;
  bool _sending = false;
  bool _showEmojiPicker = false;
  int _selectedStickerPack = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchComments();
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
    } catch (_) {
      // Khong chan danh sach binh luan neu sticker tai loi
    }
  }

  Future<void> _fetchComments() async {
    setState(() {
      _loading = _comments.isEmpty;
      _error = null;
    });
    try {
      final list = await _userDs.getCommentList(
        comicId: widget.comicId,
        chapterId: widget.chapterId,
        page: 1,
      );
      if (!mounted) return;
      setState(() {
        _comments = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _toggleEmojiPicker() {
    if (_showEmojiPicker) {
      setState(() => _showEmojiPicker = false);
      _focusNode.requestFocus();
    } else {
      _focusNode.unfocus();
      setState(() => _showEmojiPicker = true);
    }
  }

  Future<void> _sendComment({String? stickerImageUrl}) async {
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
      );
      if (!mounted) return;
      if (ok) {
        if (stickerImageUrl == null) _textController.clear();
        await _fetchComments();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không gửi được bình luận. Vui lòng thử lại.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cần đăng nhập hoặc kiểm tra kết nối mạng.')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = Column(
      children: [
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null && _comments.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 10),
                          FilledButton(onPressed: _fetchComments, child: const Text('Thử lại')),
                        ],
                      ),
                    )
                  : _comments.isEmpty
                      ? const Center(child: Text('Chưa có bình luận nào. Hãy mở bát nhé!'))
                      : RefreshIndicator(
                          onRefresh: _fetchComments,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            itemCount: _comments.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, i) => _CommentItemCard(
                              item: _comments[i],
                              onReply: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => CommentReplyPage(
                                      comicId: widget.comicId,
                                      chapterId: widget.chapterId,
                                      parentComment: _comments[i],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
        ),
        _buildInputBar(),
        if (_showEmojiPicker) _buildEmojiPicker(),
      ],
    );

    if (widget.embedded) return body;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: body,
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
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
              icon: Icon(
                _showEmojiPicker ? Icons.keyboard_alt_outlined : Icons.sentiment_satisfied_alt_outlined,
                color: _showEmojiPicker ? Theme.of(context).colorScheme.primary : null,
              ),
              tooltip: 'Chọn sticker / emoji',
              onPressed: _toggleEmojiPicker,
            ),
            Expanded(
              child: TextField(
                controller: _textController,
                focusNode: _focusNode,
                minLines: 1,
                maxLines: 3,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendComment(),
                decoration: const InputDecoration(
                  hintText: 'Viết bình luận hoặc chọn sticker...',
                  border: InputBorder.none,
                  isDense: true,
                ),
              ),
            ),
            IconButton(
              icon: _sending
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send_rounded),
              color: Theme.of(context).colorScheme.primary,
              onPressed: _sending ? null : () => _sendComment(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmojiPicker() {
    final flatStickers = _extractStickerItems(_emojis, _selectedStickerPack);
    final hasPacks = _emojis.isNotEmpty &&
        _emojis.first is Map &&
        ((_emojis.first as Map).containsKey('data') || (_emojis.first as Map).containsKey('items'));

    return Container(
      height: 240,
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          if (hasPacks)
            SizedBox(
              height: 40,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _emojis.length,
                itemBuilder: (context, idx) {
                  final pack = _emojis[idx] as Map;
                  final name = (pack['name'] ?? 'Bộ ${idx + 1}').toString();
                  final selected = idx == _selectedStickerPack;
                  return TextButton(
                    onPressed: () => setState(() => _selectedStickerPack = idx),
                    child: Text(
                      name,
                      style: TextStyle(
                        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                        color: selected ? Theme.of(context).colorScheme.primary : Colors.white70,
                      ),
                    ),
                  );
                },
              ),
            ),
          Expanded(
            child: flatStickers.isEmpty
                ? const Center(child: Text('Đang tải sticker...'))
                : GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    itemCount: flatStickers.length,
                    itemBuilder: (context, i) {
                      final imgUrl = flatStickers[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => _sendComment(stickerImageUrl: imgUrl),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: CachedNetworkImage(
                            imageUrl: imgUrl,
                            fit: BoxFit.contain,
                            memCacheWidth: 160,
                            errorWidget: (_, __, ___) => const Icon(Icons.broken_image_outlined, size: 20),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  List<String> _extractStickerItems(List<dynamic> raw, int packIndex) {
    if (raw.isEmpty) return const [];
    final first = raw.first;
    // API that (nettruyen17s.com/api/app/comment/emojis): [{name, code, image, data: [{code, image}]}]
    if (first is Map && (first['data'] is List || first['items'] is List) && packIndex < raw.length) {
      final pack = raw[packIndex] as Map;
      final items = (pack['data'] ?? pack['items']) as List;
      return items
          .map((e) => e is Map ? (e['image'] ?? e['url'] ?? '').toString() : '')
          .where((s) => s.startsWith('http'))
          .toList();
    }
    // Truong hop API tra phang: [{image: "..."}]
    return raw
        .map((e) => e is Map ? (e['image'] ?? e['url'] ?? '').toString() : '')
        .where((s) => s.startsWith('http'))
        .toList();
  }
}

/// Card binh luan giu dung tham my ban goc: avatar + avatar_frame, name, level_text, chapter_name, content (chu + anh sticker), time, reply.
class _CommentItemCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onReply;

  const _CommentItemCard({
    required this.item,
    required this.onReply,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = (item['avatar'] ?? '').toString();
    final avatarFrame = (item['avatar_frame'] ?? '').toString();
    final name = (item['name'] ?? 'Ẩn danh').toString();
    final levelText = (item['level_text'] ?? '').toString();
    final chapterName = (item['chapter_name'] ?? '').toString();
    final content = (item['content'] ?? '').toString();
    final time = (item['time'] ?? '').toString();
    final isReply = item['isReply'] == true;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CommentAvatarWithFrame(avatarUrl: avatar, frameUrl: avatarFrame, size: 42),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                    if (levelText.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          levelText,
                          style: TextStyle(
                            fontSize: 10,
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    if (chapterName.isNotEmpty)
                      Text(
                        chapterName,
                        style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.primary),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                CommentRichContent(rawContent: content),
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (time.isNotEmpty)
                      Text(time, style: const TextStyle(fontSize: 11, color: Colors.white54)),
                    if (!isReply) ...[
                      const SizedBox(width: 14),
                      InkWell(
                        onTap: onReply,
                        child: const Text(
                          'Trả lời',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.lightBlueAccent),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class CommentAvatarWithFrame extends StatelessWidget {
  final String avatarUrl;
  final String frameUrl;
  final double size;

  const CommentAvatarWithFrame({
    super.key,
    required this.avatarUrl,
    required this.frameUrl,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 8,
      height: size + 8,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipOval(
            child: avatarUrl.startsWith('http')
                ? CachedNetworkImage(
                    imageUrl: avatarUrl,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    memCacheWidth: 120,
                    errorWidget: (_, __, ___) => _fallback(),
                  )
                : _fallback(),
          ),
          if (frameUrl.startsWith('http'))
            CachedNetworkImage(
              imageUrl: frameUrl,
              width: size + 8,
              height: size + 8,
              fit: BoxFit.contain,
              memCacheWidth: 140,
            ),
        ],
      ),
    );
  }

  Widget _fallback() => Container(
        width: size,
        height: size,
        color: Colors.white12,
        child: const Icon(Icons.person, size: 22, color: Colors.white70),
      );
}

/// Tach va render noi dung binh luan gom ca chu va the `<img src="...">` (anh sticker/emoji).
class CommentRichContent extends StatelessWidget {
  final String rawContent;
  const CommentRichContent({super.key, required this.rawContent});

  static final RegExp _imgRegex = RegExp(r'<img[^>]+src="([^"]+)"[^>]*>', caseSensitive: false);

  @override
  Widget build(BuildContext context) {
    final matches = _imgRegex.allMatches(rawContent).toList();
    if (matches.isEmpty) {
      return Text(rawContent, style: const TextStyle(fontSize: 13.5, height: 1.35));
    }

    final widgets = <Widget>[];
    int cursor = 0;
    for (final m in matches) {
      if (m.start > cursor) {
        final textPart = rawContent.substring(cursor, m.start).trim();
        if (textPart.isNotEmpty) {
          widgets.add(Text(textPart, style: const TextStyle(fontSize: 13.5, height: 1.35)));
        }
      }
      final imgUrl = m.group(1) ?? '';
      if (imgUrl.startsWith('http')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: CachedNetworkImage(
              imageUrl: imgUrl,
              width: 84,
              height: 84,
              fit: BoxFit.contain,
              memCacheWidth: 200,
              errorWidget: (_, __, ___) => const Icon(Icons.broken_image_outlined, size: 28),
            ),
          ),
        );
      }
      cursor = m.end;
    }

    if (cursor < rawContent.length) {
      final tail = rawContent.substring(cursor).trim();
      if (tail.isNotEmpty) {
        widgets.add(Text(tail, style: const TextStyle(fontSize: 13.5, height: 1.35)));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }
}
