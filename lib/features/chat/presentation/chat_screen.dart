import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/breakpoints.dart';
import '../../../core/platform_surfaces.dart';
import '../../../core/theme.dart';
import '../../image_input/presentation/image_picker_bar.dart';
import '../domain/message.dart';
import 'chat_input_bar.dart';
import 'chat_provider.dart';
import 'message_bubble.dart';
import 'smart_scroll_controller.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with WidgetsBindingObserver {
  late final SmartScrollController _smartScroll;
  String? _lastErrorShown;
  int _prevMessageCount = 0;
  String _prevLastContent = '';
  double _keyboardInset = 0;

  @override
  void initState() {
    super.initState();
    _smartScroll = SmartScrollController();
    _smartScroll.addListener(() => setState(() {}));
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _smartScroll.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    // Read the real keyboard inset straight from the view. On some OEM ROMs
    // (e.g. MIUI) the inset doesn't propagate cleanly through Scaffold's
    // MediaQuery, so we drive the input-bar lift ourselves.
    final view = View.of(context);
    final inset = view.viewInsets.bottom / view.devicePixelRatio;
    if (inset != _keyboardInset) {
      setState(() => _keyboardInset = inset);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatProvider(widget.conversationId));
    final p = context.palette;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = Breakpoints.of(width) == Breakpoint.desktop;
    final isIOSMobile = isIOSPlatform(context) && !isDesktop;

    ref.listen(chatProvider(widget.conversationId), (prev, next) {
      final newCount = next.messages.length;
      final newContent =
          next.messages.isNotEmpty ? next.messages.last.content : '';
      if (newCount != _prevMessageCount || newContent != _prevLastContent) {
        _smartScroll.onNewContent();
        _prevMessageCount = newCount;
        _prevLastContent = newContent;
      }
      final err = next.errorMessage;
      if (err != null && err != _lastErrorShown) {
        _lastErrorShown = err;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              backgroundColor: p.error,
              content: Text(err),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md)),
            ));
        });
      } else if (err == null) {
        _lastErrorShown = null;
      }
    });

    final topInset = isIOSMobile ? MediaQuery.paddingOf(context).top + 68 : 14;
    final bottomReserve = (isIOSMobile ? 148.0 : 136.0) + _keyboardInset;

    return ImageDropTarget(
      onDropped: (img) => ref
          .read(chatProvider(widget.conversationId).notifier)
          .addPendingImage(img),
      child: Container(
        color: p.bgPage,
        child: Stack(
          children: [
            // ── Message stream (glides behind iOS Liquid Glass bars) ──
            Positioned.fill(
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                behavior: HitTestBehavior.translucent,
                child: _buildList(
                  state,
                  topPadding: topInset.toDouble(),
                  bottomPadding: bottomReserve,
                ),
              ),
            ),

            // ── Floating / docked composer lifted above keyboard ──────
            Positioned(
              left: 0,
              right: 0,
              bottom: _keyboardInset,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (state.isLoading) _buildThinkingBar(p),
                  ChatInputBar(
                    conversationId: widget.conversationId,
                    isLoading: state.isLoading,
                  ),
                ],
              ),
            ),

            // ── Jump-to-bottom FAB ───────────────────────────────────
            if (_smartScroll.showJumpFab)
              Positioned(
                right: 18,
                bottom: 132 + _keyboardInset,
                child: _JumpFab(onTap: _smartScroll.jumpToBottom),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(
    ChatState state, {
    required double topPadding,
    required double bottomPadding,
  }) {
    if (state.messages.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, topPadding, 24, bottomPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PathPocketBrandMark(
                size: 28,
                accentColor: context.palette.primary,
                highlightColor: context.palette.accent,
              ),
              const SizedBox(height: 12),
              Text(
                '描述病理形态、上传切片，开始循证分析',
                style: AppTextStyles.caption(context),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final streaming = state.isLoading;

    return ListView.builder(
      controller: _smartScroll.scrollController,
      padding: EdgeInsets.fromLTRB(0, topPadding, 0, bottomPadding),
      itemCount: state.messages.length,
      itemBuilder: (_, i) {
        final msg = state.messages[i];
        final isLastAssistant = !streaming &&
            i == state.messages.length - 1 &&
            msg.role == MessageRole.assistant;
        final showRegenerate = isLastAssistant ||
            (msg.role == MessageRole.assistant &&
                msg.status == MessageStatus.error &&
                !streaming);

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: MessageBubble(
              message: msg,
              conversationId: widget.conversationId,
              onStop: streaming && msg.role == MessageRole.assistant
                  ? () => ref
                      .read(chatProvider(widget.conversationId).notifier)
                      .stopGeneration()
                  : null,
              onRegenerate: showRegenerate
                  ? () => ref
                      .read(chatProvider(widget.conversationId).notifier)
                      .regenerate(msg.id)
                  : null,
            ),
          ),
        );
      },
    );
  }

  Widget _buildThinkingBar(AppPalette p) {
    final isAndroid = isAndroidPlatform(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: isAndroid
                  ? p.m3ContainerLow
                  : p.bgPage.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(isAndroid ? 16 : 0),
              border: isAndroid
                  ? null
                  : Border(left: BorderSide(color: p.primary, width: 2)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.6,
                    color: p.primary,
                  ),
                ),
                const SizedBox(width: 9),
                Text(
                  '正在检索循证文献与推理…',
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    color: p.textSecondary,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => ref
                      .read(chatProvider(widget.conversationId).notifier)
                      .stopGeneration(),
                  child: Text(
                    '停止',
                    style: GoogleFonts.dmSans(
                      fontSize: 12.5,
                      color: p.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Jump-to-bottom FAB — Liquid Glass on iOS, M3 Tonal on Android ─────────────

class _JumpFab extends StatelessWidget {
  const _JumpFab({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isIOS = isIOSPlatform(context);
    final isAndroid = isAndroidPlatform(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final icon = Icon(
      Icons.keyboard_arrow_down_rounded,
      size: 20,
      color: p.textPrimary,
    );

    if (isIOS) {
      return GestureDetector(
        onTap: onTap,
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(width: 38, height: 38, child: Center(child: icon)),
        ),
      );
    }

    return Material(
      color: isAndroid ? p.m3ContainerHigh : p.bgSurface,
      shape: CircleBorder(
        side: isAndroid ? BorderSide.none : BorderSide(color: p.divider),
      ),
      elevation: isAndroid ? 2 : (isDark ? 4 : 1.5),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(width: 40, height: 40, child: Center(child: icon)),
      ),
    );
  }
}
