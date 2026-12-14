import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/breakpoints.dart';
import '../../../core/platform_surfaces.dart';
import '../../../core/theme.dart';
import '../../image_input/domain/pending_image.dart';
import '../../image_input/presentation/image_picker_bar.dart';
import '../../image_input/presentation/image_viewer_screen.dart';
import 'chat_provider.dart';
import 'voice_input_button.dart';

/// Unified dual-row composer pinned to the bottom of [ChatScreen].
///
/// Adapts surface treatment natively per platform:
/// - iOS: Translucent [LiquidGlassSurface] floating over a soft bottom fade
/// - Android: Borderless Material 3 Expressive `surfaceContainerHigh` pill
///   with a shape-morphing send button (circle → 14dp squircle when active)
/// - Desktop: Crisp alabaster card centered to the 740px editorial column
class ChatInputBar extends ConsumerStatefulWidget {
  const ChatInputBar({
    super.key,
    required this.conversationId,
    required this.isLoading,
  });

  final String conversationId;
  final bool isLoading;

  @override
  ConsumerState<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends ConsumerState<ChatInputBar> {
  final TextEditingController _input = TextEditingController();
  final FocusNode _inputFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _input.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _input.dispose();
    _inputFocus.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _input.text.trim();
    final pending = ref.read(chatProvider(widget.conversationId)).pendingImages;
    if (text.isEmpty && pending.isEmpty) return;
    _input.clear();
    ref.read(chatProvider(widget.conversationId).notifier).sendMessage(text);
    _inputFocus.requestFocus();
  }

  void _handleStop() {
    ref.read(chatProvider(widget.conversationId).notifier).stopGeneration();
  }

  Future<void> _showImagePicker(BuildContext context) async {
    final isIOS = isIOSPlatform(context);
    final p = context.palette;
    final result = await showModalBottomSheet<dynamic>(
      context: context,
      backgroundColor: isIOS ? Colors.transparent : p.m3ContainerLow,
      elevation: isIOS ? 0 : 2,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const ImagePickerSheet(),
    );
    if (result == null || !mounted) return;
    ref
        .read(chatProvider(widget.conversationId).notifier)
        .addPendingImage(result);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isLoading = widget.isLoading;
    final pendingImages = ref.watch(
      chatProvider(widget.conversationId).select((s) => s.pendingImages),
    );
    final hasText = _input.text.trim().isNotEmpty;
    final canSend = hasText || pendingImages.isNotEmpty;

    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = Breakpoints.of(width) == Breakpoint.desktop;
    final isIOS = isIOSPlatform(context);
    final isAndroid = isAndroidPlatform(context);

    final composerContent = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Row 1 (conditional): Pending pathology image attachments
        if (pendingImages.isNotEmpty)
          _PendingImageStrip(
            images: pendingImages,
            onRemove: (id) => ref
                .read(chatProvider(widget.conversationId).notifier)
                .removePendingImage(id),
            onTap: (img) => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ImageViewerScreen.fromBytes(bytes: img.bytes),
              ),
            ),
          ),

        // Row 2: Comfortable multi-line text input
        Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            pendingImages.isEmpty ? 12 : 4,
            16,
            4,
          ),
          child: TextField(
            controller: _input,
            focusNode: _inputFocus,
            enabled: !isLoading,
            minLines: 1,
            maxLines: 6,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _handleSend(),
            style: GoogleFonts.dmSans(
              fontSize: 15,
              height: 1.48,
              color: p.textPrimary,
            ),
            decoration: InputDecoration(
              isCollapsed: true,
              hintText: isLoading ? '正在生成循证回答…' : '向 PathPocket 提问，或上传病理切片…',
              hintStyle: GoogleFonts.dmSans(
                fontSize: 14.5,
                color: p.textTertiary,
              ),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
            ),
          ),
        ),

        // Row 3: Integrated bottom action bar (no harsh vertical dividers)
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 2, 10, 8),
          child: Row(
            children: [
              _AttachButton(
                enabled: !isLoading,
                showLabel: isDesktop,
                onTap: () => _showImagePicker(context),
              ),
              const Spacer(),
              if (!isLoading) VoiceInputButton(controller: _input),
              const SizedBox(width: 6),
              _SendOrStopButton(
                isLoading: isLoading,
                canSend: canSend,
                onSend: _handleSend,
                onStop: _handleStop,
              ),
            ],
          ),
        ),
      ],
    );

    Widget composerShell;
    if (isIOS) {
      composerShell = LiquidGlassSurface(
        borderRadius: BorderRadius.circular(AppRadius.composer),
        child: composerContent,
      );
    } else if (isAndroid) {
      composerShell = Container(
        decoration: BoxDecoration(
          color: p.m3ContainerHigh,
          borderRadius: BorderRadius.circular(28),
        ),
        child: composerContent,
      );
    } else {
      composerShell = Container(
        decoration: BoxDecoration(
          color: p.bgInput,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.divider),
          boxShadow: [
            BoxShadow(
              color: p.textPrimary.withValues(alpha: 0.045),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: composerContent,
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            p.bgPage,
            p.bgPage.withValues(alpha: isIOS ? 0.72 : 0.96),
            p.bgPage.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.72, 1.0],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                isDesktop ? 16 : 12,
                10,
                isDesktop ? 16 : 12,
                isDesktop ? 10 : 6,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  composerShell,
                  if (isDesktop)
                    Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Text(
                        'AI 生成内容仅供病理专业参考，不作为临床诊断依据',
                        style: AppTextStyles.tiny(context),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Attach button ─────────────────────────────────────────────────────────────

class _AttachButton extends StatelessWidget {
  const _AttachButton({
    required this.enabled,
    required this.showLabel,
    required this.onTap,
  });

  final bool enabled;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isIOS = isIOSPlatform(context);
    final isAndroid = isAndroidPlatform(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isAndroid) {
      return Tooltip(
        message: '附加图片',
        child: Material(
          color: p.m3ContainerHighest,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: enabled ? onTap : null,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(
                Icons.add_rounded,
                size: 21,
                color: enabled ? p.textPrimary : p.textTertiary,
              ),
            ),
          ),
        ),
      );
    }

    if (isIOS) {
      return Tooltip(
        message: '附加图片',
        child: GestureDetector(
          onTap: enabled ? onTap : null,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.10)
                  : Colors.white.withValues(alpha: 0.72),
              shape: BoxShape.circle,
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : Colors.white.withValues(alpha: 0.88),
              ),
            ),
            child: Icon(
              Icons.add_rounded,
              size: 19,
              color: enabled ? p.textPrimary : p.textTertiary,
            ),
          ),
        ),
      );
    }

    return Tooltip(
      message: '附加病理切片或图片',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_rounded,
                  size: 18,
                  color: enabled ? p.textSecondary : p.textTertiary,
                ),
                if (showLabel) ...[
                  const SizedBox(width: 4),
                  Text(
                    '切片 / 图片',
                    style: GoogleFonts.dmSans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: enabled ? p.textSecondary : p.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Send / Stop button with M3 Expressive shape morphing on Android ───────────

class _SendOrStopButton extends StatefulWidget {
  const _SendOrStopButton({
    required this.isLoading,
    required this.canSend,
    required this.onSend,
    required this.onStop,
  });

  final bool isLoading;
  final bool canSend;
  final VoidCallback onSend;
  final VoidCallback onStop;

  @override
  State<_SendOrStopButton> createState() => _SendOrStopButtonState();
}

class _SendOrStopButtonState extends State<_SendOrStopButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 95),
    );
    _scale = Tween(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isAndroid = isAndroidPlatform(context);
    final size = isAndroid ? 40.0 : 34.0;

    final active = widget.isLoading || widget.canSend;
    final bgColor = widget.isLoading
        ? p.textPrimary
        : widget.canSend
            ? (isAndroid ? p.primary : p.textPrimary)
            : (isAndroid
                ? p.m3ContainerHighest
                : p.divider.withValues(alpha: 0.75));
    final fgColor = active ? p.bgPage : p.textTertiary;

    // Signature Android Material 3 Expressive morph: circle → 14dp squircle
    final radius = isAndroid ? (active ? 14.0 : 999.0) : 999.0;

    return GestureDetector(
      onTapDown: active ? (_) => _ctrl.forward() : null,
      onTapUp: active
          ? (_) {
              _ctrl.reverse();
              if (widget.isLoading) {
                widget.onStop();
              } else {
                widget.onSend();
              }
            }
          : null,
      onTapCancel: () => _ctrl.reverse(),
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Icon(
            widget.isLoading ? Icons.stop_rounded : Icons.arrow_upward_rounded,
            color: fgColor,
            size: widget.isLoading ? 17 : 18,
          ),
        ),
      ),
    );
  }
}

// ── Pending image strip ───────────────────────────────────────────────────────

class _PendingImageStrip extends StatelessWidget {
  const _PendingImageStrip({
    required this.images,
    required this.onRemove,
    required this.onTap,
  });

  final List<PendingImage> images;
  final void Function(String id) onRemove;
  final void Function(PendingImage img) onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
        itemCount: images.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final img = images[i];
          return GestureDetector(
            onTap: () => onTap(img),
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.divider),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: Image.memory(
                      img.bytes,
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Positioned(
                  top: 3,
                  right: 3,
                  child: GestureDetector(
                    onTap: () => onRemove(img.id),
                    child: Container(
                      width: 19,
                      height: 19,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 12,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
