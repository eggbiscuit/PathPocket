import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/platform_surfaces.dart';
import '../../../core/theme.dart';
import '../domain/message.dart';

class CitationFocus {
  const CitationFocus({required this.messageId, required this.citationId});
  final String messageId;
  final String citationId;
}

class CitationDrawerState {
  const CitationDrawerState({
    this.open = false,
    this.citations = const [],
    this.focus,
  });

  final bool open;
  final List<Citation> citations;
  final CitationFocus? focus;

  CitationDrawerState copyWith({
    bool? open,
    List<Citation>? citations,
    CitationFocus? focus,
    bool clearFocus = false,
  }) {
    return CitationDrawerState(
      open: open ?? this.open,
      citations: citations ?? this.citations,
      focus: clearFocus ? null : (focus ?? this.focus),
    );
  }
}

class CitationDrawerNotifier extends Notifier<CitationDrawerState> {
  @override
  CitationDrawerState build() => const CitationDrawerState();

  void openFor({
    required String messageId,
    required List<Citation> citations,
    required String citationId,
  }) {
    state = CitationDrawerState(
      open: true,
      citations: citations,
      focus: CitationFocus(messageId: messageId, citationId: citationId),
    );
  }

  void close() {
    state = state.copyWith(open: false, clearFocus: true);
  }
}

final citationDrawerProvider =
    NotifierProvider<CitationDrawerNotifier, CitationDrawerState>(
  CitationDrawerNotifier.new,
);

// ── Citation drawer host — Desktop side panel vs iOS Glass / Android M3 Sheet ─

class CitationDrawerHost extends ConsumerWidget {
  const CitationDrawerHost({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final drawerState = ref.watch(citationDrawerProvider);
    if (!drawerState.open) return child;

    final p = context.palette;
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final isIOS = isIOSPlatform(context);

    if (isWide) {
      return Row(
        children: [
          Expanded(child: child),
          Container(width: 1, color: p.divider),
          SizedBox(
            width: 356,
            child: _CitationPanel(
              citations: drawerState.citations,
              focusId: drawerState.focus?.citationId,
              isSheet: false,
              onClose: () =>
                  ref.read(citationDrawerProvider.notifier).close(),
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        child,
        Positioned.fill(
          child: GestureDetector(
            onTap: () => ref.read(citationDrawerProvider.notifier).close(),
            child: Container(
              color: Colors.black.withValues(alpha: isIOS ? 0.28 : 0.38),
            ),
          ),
        ),
        DraggableScrollableSheet(
          initialChildSize: 0.56,
          minChildSize: 0.25,
          maxChildSize: 0.86,
          builder: (_, ctrl) => _CitationPanel(
            citations: drawerState.citations,
            focusId: drawerState.focus?.citationId,
            scrollController: ctrl,
            isSheet: true,
            onClose: () => ref.read(citationDrawerProvider.notifier).close(),
          ),
        ),
      ],
    );
  }
}

class _CitationPanel extends StatelessWidget {
  const _CitationPanel({
    required this.citations,
    required this.focusId,
    required this.isSheet,
    required this.onClose,
    this.scrollController,
  });

  final List<Citation> citations;
  final String? focusId;
  final bool isSheet;
  final VoidCallback onClose;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isIOS = isIOSPlatform(context);
    final isAndroid = isAndroidPlatform(context);

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isSheet)
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Center(
              child: Container(
                width: isAndroid ? 32 : 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.textPrimary.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(18, isSheet ? 6 : 14, 10, 10),
          child: Row(
            children: [
              Text(
                '参考文献',
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 17.5,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${citations.length}',
                style: AppTextStyles.tabular(
                  context,
                  size: 13,
                  color: p.accent,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 19,
                  color: p.textSecondary,
                ),
                onPressed: onClose,
                tooltip: '关闭',
              ),
            ],
          ),
        ),
        if (!isAndroid || !isSheet) Divider(height: 1, color: p.divider),
        Expanded(
          child: ListView.separated(
            controller: scrollController,
            padding: EdgeInsets.fromLTRB(
              16,
              isAndroid && isSheet ? 6 : 12,
              16,
              24,
            ),
            itemCount: citations.length,
            separatorBuilder: (_, __) => isAndroid && isSheet
                ? const SizedBox(height: 10)
                : Divider(height: 20, color: p.divider),
            itemBuilder: (_, i) {
              final c = citations[i];
              final isFocused = c.id == focusId;
              return _CitationEntry(
                index: i + 1,
                citation: c,
                isFocused: isFocused,
                androidCard: isAndroid && isSheet,
              );
            },
          ),
        ),
      ],
    );

    if (isSheet && isIOS) {
      return LiquidGlassSurface(
        isSheet: true,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: Material(color: Colors.transparent, child: content),
      );
    }

    if (isSheet) {
      return Material(
        color: isAndroid ? p.m3ContainerLow : p.bgSurface,
        elevation: 8,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: content,
      );
    }

    return Material(
      color: p.bgSidebar.withValues(alpha: 0.65),
      child: content,
    );
  }
}

class _CitationEntry extends StatelessWidget {
  const _CitationEntry({
    required this.index,
    required this.citation,
    required this.isFocused,
    required this.androidCard,
  });

  final int index;
  final Citation citation;
  final bool isFocused;
  final bool androidCard;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: EdgeInsets.all(androidCard ? 14 : (isFocused ? 12 : 4)),
      decoration: BoxDecoration(
        color: isFocused
            ? p.accent.withValues(alpha: 0.08)
            : (androidCard ? p.bgSurface : Colors.transparent),
        borderRadius: BorderRadius.circular(androidCard ? 18 : AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '[$index]',
                style: AppTextStyles.tabular(
                  context,
                  size: 12.5,
                  color: p.accent,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
              if (citation.source != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    citation.source!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.tiny(context),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 5),
          Text(
            citation.title,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 15,
              height: 1.35,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.only(left: 11),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: isFocused ? p.accent : p.primary,
                  width: 2,
                ),
              ),
            ),
            child: Text(
              citation.snippet,
              style: GoogleFonts.dmSans(
                fontSize: 13,
                height: 1.56,
                color: p.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
