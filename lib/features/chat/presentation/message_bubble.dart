import 'package:flutter/material.dart' hide Feedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/breakpoints.dart';
import '../../../core/platform_surfaces.dart';
import '../../../core/theme.dart';
import '../../image_input/presentation/image_viewer_screen.dart';
import '../domain/message.dart';
import 'citation_drawer.dart';
import 'message_content.dart';

class MessageBubble extends ConsumerWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.conversationId,
    this.onRegenerate,
    this.onStop,
  });

  final Message message;
  final String conversationId;
  final VoidCallback? onRegenerate;
  final VoidCallback? onStop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUser = message.role == MessageRole.user;
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = Breakpoints.of(width) == Breakpoint.mobile;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isUser ? (isMobile ? 40 : 88) : (isMobile ? 16 : 20),
        isUser ? 10 : 8,
        isUser ? (isMobile ? 16 : 20) : (isMobile ? 16 : 20),
        isUser ? 6 : 14,
      ),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          isUser
              ? _UserBubble(message: message)
              : _AiBubble(
                  message: message,
                  conversationId: conversationId,
                  onStop: onStop,
                  onRegenerate: onRegenerate,
                  ref: ref,
                ),
          const SizedBox(height: 4),
          _Timestamp(message: message),
        ],
      ),
    );
  }
}

// ── User bubble — warm quiet neutral + clickable slide thumbnails ─────────────

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.message});
  final Message message;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isAndroid = isAndroidPlatform(context);

    final radius = isAndroid
        ? const BorderRadius.only(
            topLeft: Radius.circular(22),
            topRight: Radius.circular(22),
            bottomLeft: Radius.circular(22),
            bottomRight: Radius.circular(6),
          )
        : BorderRadius.circular(AppRadius.bubble);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
      decoration: BoxDecoration(
        color: isAndroid ? p.m3Container : p.userBubble,
        borderRadius: radius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (message.images.isNotEmpty) ...[
            _ImageRow(
              images: message.images,
              largeSingle: message.images.length == 1,
              onTap: (img) => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ImageViewerScreen.fromUri(uri: img.uri),
                ),
              ),
            ),
            if (message.content.isNotEmpty) const SizedBox(height: 9),
          ],
          if (message.content.isNotEmpty)
            Text(
              message.content,
              style: GoogleFonts.dmSans(
                fontSize: 15,
                height: 1.56,
                color: p.userBubbleText,
              ),
            ),
        ],
      ),
    );
  }
}

// ── AI synthesis — unboxed editorial monograph flow ───────────────────────────

class _AiBubble extends StatelessWidget {
  const _AiBubble({
    required this.message,
    required this.conversationId,
    required this.ref,
    this.onStop,
    this.onRegenerate,
  });

  final Message message;
  final String conversationId;
  final WidgetRef ref;
  final VoidCallback? onStop;
  final VoidCallback? onRegenerate;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isStreaming = message.status == MessageStatus.streaming;
    final isInterrupted = message.wasInterrupted;
    final isAndroid = isAndroidPlatform(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (message.images.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ImageRow(
              images: message.images,
              largeSingle: false,
              onTap: (img) => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ImageViewerScreen.fromUri(uri: img.uri),
                ),
              ),
            ),
          ),
        message.content.isEmpty && isStreaming
            ? const StreamingIndicator()
            : MarkdownContent(
                content: message.content,
                citations: message.citations,
                isStreaming: isStreaming,
                onCitationTap: (tag) => _openCitation(ref, tag),
              ),
        if (isInterrupted)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              message.status == MessageStatus.stopped ? '已停止生成' : '生成失败',
              style: AppTextStyles.tiny(context).copyWith(color: p.error),
            ),
          ),
        if (!isStreaming) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: p.divider)),
            ),
            child: Row(
              children: [
                if (message.citations.isNotEmpty) ...[
                  if (isAndroid)
                    Material(
                      color: p.m3ContainerLow,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: () => _openFirstCitation(ref),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '参考文献',
                                style: GoogleFonts.dmSans(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: p.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${message.citations.length}',
                                style: AppTextStyles.tabular(
                                  context,
                                  size: 12.5,
                                  color: p.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: () => _openFirstCitation(ref),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '参考文献',
                            style: GoogleFonts.dmSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: p.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${message.citations.length}',
                            style: AppTextStyles.tabular(
                              context,
                              size: 12.5,
                              color: p.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                const Spacer(),
                MessageActionRow(
                  message: message,
                  conversationId: conversationId,
                  ref: ref,
                  onRegenerate: onRegenerate,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _openFirstCitation(WidgetRef ref) {
    if (message.citations.isEmpty) return;
    ref.read(citationDrawerProvider.notifier).openFor(
          messageId: message.id,
          citations: message.citations,
          citationId: message.citations.first.id,
        );
  }

  void _openCitation(WidgetRef ref, String tagContent) {
    if (message.citations.isEmpty) return;
    final index = int.tryParse(tagContent);
    final citation =
        index != null && index > 0 && index <= message.citations.length
            ? message.citations[index - 1]
            : message.citations.first;
    ref.read(citationDrawerProvider.notifier).openFor(
          messageId: message.id,
          citations: message.citations,
          citationId: citation.id,
        );
  }
}

// ── Timestamp ─────────────────────────────────────────────────────────────────

class _Timestamp extends StatelessWidget {
  const _Timestamp({required this.message});
  final Message message;

  @override
  Widget build(BuildContext context) {
    final local = message.timestamp.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return Text(
      '$hh:$mm',
      style: AppTextStyles.tabular(
        context,
        size: 11.5,
        color: context.palette.textTertiary,
      ),
    );
  }
}

// ── Image row ─────────────────────────────────────────────────────────────────

class _ImageRow extends StatelessWidget {
  const _ImageRow({
    required this.images,
    required this.largeSingle,
    required this.onTap,
  });

  final List<ImageAttachment> images;
  final bool largeSingle;
  final void Function(ImageAttachment) onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: images.map((img) => _thumb(context, img)).toList(),
    );
  }

  Widget _thumb(BuildContext context, ImageAttachment img) {
    final p = context.palette;
    final w = largeSingle ? 184.0 : 92.0;
    final h = largeSingle ? 116.0 : 92.0;

    final Widget image = img.uri.startsWith('data:')
        ? Image.memory(
            Uri.parse(img.uri.replaceFirst(
                    'data:', 'data:application/octet-stream;'))
                .data!
                .contentAsBytes(),
            width: w,
            height: h,
            fit: BoxFit.cover,
          )
        : Image.network(img.uri, width: w, height: h, fit: BoxFit.cover);

    return GestureDetector(
      onTap: () => onTap(img),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.divider),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Stack(
            children: [
              image,
              Positioned(
                right: 6,
                bottom: 6,
                child: AdaptiveDarkOverlayPill(
                  padding: const EdgeInsets.all(4),
                  child: const Icon(
                    Icons.open_in_full_rounded,
                    size: 11,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
