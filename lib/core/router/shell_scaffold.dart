import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../features/auth/presentation/auth_provider.dart';
import '../../features/chat/presentation/chat_provider.dart';
import '../../features/chat/presentation/chat_screen.dart';
import '../../features/chat/presentation/citation_drawer.dart';
import '../../features/conversations/data/conversation_repository.dart';
import '../../features/conversations/domain/conversation.dart';
import '../../features/conversations/presentation/conversations_list.dart';
import '../../features/conversations/presentation/conversations_provider.dart';
import '../breakpoints.dart';
import '../platform_surfaces.dart';
import '../theme.dart';

class ShellScaffold extends ConsumerWidget {
  const ShellScaffold({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversationId = ref.watch(selectedConversationProvider);
    final width = MediaQuery.sizeOf(context).width;
    final bp = Breakpoints.of(width);

    if (bp == Breakpoint.desktop) {
      return _DesktopScaffold(conversationId: conversationId);
    }
    return _MobileScaffold(conversationId: conversationId);
  }
}

// ── Desktop Layout — collapsible & resizable monograph sidebar ────────────────

class _DesktopScaffold extends ConsumerStatefulWidget {
  const _DesktopScaffold({required this.conversationId});
  final String? conversationId;

  @override
  ConsumerState<_DesktopScaffold> createState() => _DesktopScaffoldState();
}

class _DesktopScaffoldState extends ConsumerState<_DesktopScaffold> {
  double _sidebarWidth = 264;
  bool _sidebarCollapsed = false;
  static const double _minWidth = 200;
  static const double _maxWidth = 380;

  Future<void> _createNewChat() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final now = DateTime.now();
    final conv = Conversation(
      id: generateConversationId(),
      userId: user.id,
      title: '新对话',
      createdAt: now,
      updatedAt: now,
    );
    await ref.read(conversationRepositoryProvider).create(conv);
    ref.read(selectedConversationProvider.notifier).select(conv.id);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.bgPage,
      body: Row(
        children: [
          if (!_sidebarCollapsed) ...[
            SizedBox(
              width: _sidebarWidth,
              child: Container(
                color: p.bgSidebar,
                child: Column(
                  children: [
                    Expanded(
                      child: ConversationsList(
                        onCollapse: () =>
                            setState(() => _sidebarCollapsed = true),
                      ),
                    ),
                    _WsiNavTile(onTap: () => context.go('/wsi')),
                  ],
                ),
              ),
            ),
            _ResizeHandle(
              onDrag: (dx) {
                setState(() {
                  _sidebarWidth =
                      (_sidebarWidth + dx).clamp(_minWidth, _maxWidth);
                });
              },
            ),
          ],
          Expanded(
            child: Column(
              children: [
                if (_sidebarCollapsed || widget.conversationId != null)
                  _DesktopTopBar(
                    sidebarCollapsed: _sidebarCollapsed,
                    conversationId: widget.conversationId,
                    onExpandSidebar: () =>
                        setState(() => _sidebarCollapsed = false),
                    onNewChat: _createNewChat,
                  ),
                Expanded(
                  child: widget.conversationId == null
                      ? const _WelcomeScreen()
                      : CitationDrawerHost(
                          child: ChatScreen(
                            conversationId: widget.conversationId!,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DesktopTopBar extends ConsumerWidget {
  const _DesktopTopBar({
    required this.sidebarCollapsed,
    required this.conversationId,
    required this.onExpandSidebar,
    required this.onNewChat,
  });

  final bool sidebarCollapsed;
  final String? conversationId;
  final VoidCallback onExpandSidebar;
  final VoidCallback onNewChat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final convs = ref.watch(conversationsStreamProvider).value ?? const [];
    final matches = conversationId == null
        ? const <Conversation>[]
        : convs.where((c) => c.id == conversationId).toList();
    final activeTitle = matches.isEmpty ? null : matches.first.title;
    final drawerState = ref.watch(citationDrawerProvider);

    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: p.bgPage,
        border: Border(
          bottom: BorderSide(
            color: conversationId != null ? p.divider : Colors.transparent,
          ),
        ),
      ),
      child: Row(
        children: [
          if (sidebarCollapsed) ...[
            IconButton(
              icon: Icon(
                Icons.view_sidebar_outlined,
                size: 19,
                color: p.textSecondary,
              ),
              tooltip: '展开侧边栏',
              onPressed: onExpandSidebar,
            ),
            IconButton(
              icon: Icon(
                Icons.edit_outlined,
                size: 19,
                color: p.textSecondary,
              ),
              tooltip: '新建对话',
              onPressed: onNewChat,
            ),
            const SizedBox(width: 8),
          ],
          if (activeTitle != null)
            Expanded(
              child: Text(
                activeTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 16.5,
                  color: p.textPrimary,
                ),
              ),
            )
          else
            const Spacer(),
          if (drawerState.citations.isNotEmpty)
            TextButton(
              onPressed: () {
                if (drawerState.open) {
                  ref.read(citationDrawerProvider.notifier).close();
                } else {
                  ref.read(citationDrawerProvider.notifier).openFor(
                        messageId: drawerState.focus?.messageId ?? '',
                        citations: drawerState.citations,
                        citationId: drawerState.citations.first.id,
                      );
                }
              },
              style: TextButton.styleFrom(
                backgroundColor: drawerState.open
                    ? p.textPrimary
                    : Colors.transparent,
                foregroundColor:
                    drawerState.open ? p.bgPage : p.textPrimary,
                side: BorderSide(
                  color: drawerState.open ? p.textPrimary : p.divider,
                ),
                shape: const StadiumBorder(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              ),
              child: Text(
                drawerState.open
                    ? '收起循证'
                    : '参考文献 · ${drawerState.citations.length}',
                style: GoogleFonts.dmSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ResizeHandle extends StatefulWidget {
  const _ResizeHandle({required this.onDrag});
  final void Function(double dx) onDrag;

  @override
  State<_ResizeHandle> createState() => _ResizeHandleState();
}

class _ResizeHandleState extends State<_ResizeHandle> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        onHorizontalDragUpdate: (d) => widget.onDrag(d.delta.dx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 5,
          color: Colors.transparent,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: _hovering ? 2.5 : 1,
              color: _hovering ? p.primary : p.divider,
            ),
          ),
        ),
      ),
    );
  }
}

class _WsiNavTile extends StatelessWidget {
  const _WsiNavTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isAndroid = isAndroidPlatform(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius:
              BorderRadius.circular(isAndroid ? AppRadius.full : AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(Icons.biotech_outlined, color: p.textSecondary, size: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '全切片图像 (WSI)',
                    style: GoogleFonts.dmSans(
                      color: p.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(Icons.arrow_outward, color: p.textTertiary, size: 15),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Mobile Layout — iOS Liquid Glass vs Android Material 3 Expressive ─────────

class _MobileScaffold extends ConsumerWidget {
  const _MobileScaffold({required this.conversationId});
  final String? conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final isIOS = isIOSPlatform(context);
    final isAndroid = isAndroidPlatform(context);

    Future<void> onNewChat() async {
      final user = ref.read(currentUserProvider);
      if (user == null) return;
      final now = DateTime.now();
      final conv = Conversation(
        id: generateConversationId(),
        userId: user.id,
        title: '新对话',
        createdAt: now,
        updatedAt: now,
      );
      await ref.read(conversationRepositoryProvider).create(conv);
      ref.read(selectedConversationProvider.notifier).select(conv.id);
    }

    final body = conversationId == null
        ? const _WelcomeScreen()
        : CitationDrawerHost(
            child: ChatScreen(conversationId: conversationId!),
          );

    final drawerContent = SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ConversationsList(
              onSelect: () => Navigator.of(context).pop(),
            ),
          ),
          Divider(height: 1, color: p.divider),
          _WsiNavTile(onTap: () {
            Navigator.of(context).pop();
            context.go('/wsi');
          }),
        ],
      ),
    );

    return Scaffold(
      backgroundColor: p.bgPage,
      resizeToAvoidBottomInset: false,
      drawer: Drawer(
        backgroundColor: isIOS
            ? Colors.transparent
            : (isAndroid ? p.m3ContainerLow : p.bgSidebar),
        elevation: isIOS ? 0 : 2,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(28)),
        ),
        child: isIOS
            ? LiquidGlassSurface(
                isSheet: true,
                borderRadius:
                    const BorderRadius.horizontal(right: Radius.circular(28)),
                child: drawerContent,
              )
            : drawerContent,
      ),
      body: isIOS
          // iOS: scrollable content glides seamlessly underneath the floating
          // Liquid Glass navigation capsules.
          ? Stack(
              children: [
                Positioned.fill(child: body),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _IOSFloatingAppBar(
                    conversationId: conversationId,
                    onNewChat: onNewChat,
                  ),
                ),
              ],
            )
          // Android (Material 3 Expressive) & Web-mobile: crisp opaque top bar.
          : SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _AndroidTopAppBar(
                    conversationId: conversationId,
                    onNewChat: onNewChat,
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
    );
  }
}

class _IOSFloatingAppBar extends StatelessWidget {
  const _IOSFloatingAppBar({
    required this.conversationId,
    required this.onNewChat,
  });

  final String? conversationId;
  final VoidCallback onNewChat;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            p.bgPage.withValues(alpha: 0.90),
            p.bgPage.withValues(alpha: 0.45),
            p.bgPage.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.65, 1.0],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Row(
            children: [
              // Floating Liquid Glass menu pill
              Builder(
                builder: (ctx) => LiquidGlassSurface(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: IconButton(
                      icon: Icon(Icons.menu, color: p.textPrimary, size: 20),
                      onPressed: () => Scaffold.of(ctx).openDrawer(),
                      tooltip: '会话列表',
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              // Centered floating Liquid Glass title capsule
              LiquidGlassSurface(
                borderRadius: BorderRadius.circular(999),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PathPocketBrandMark(
                      size: 16,
                      accentColor: p.primary,
                      highlightColor: p.accent,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'PathPocket',
                      style: GoogleFonts.dmSerifDisplay(
                        fontSize: 16.5,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // Floating Liquid Glass new-chat pill
              LiquidGlassSurface(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: IconButton(
                    icon: Icon(
                      Icons.edit_outlined,
                      color: p.textPrimary,
                      size: 19,
                    ),
                    onPressed: onNewChat,
                    tooltip: '新建对话',
                    padding: EdgeInsets.zero,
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

class _AndroidTopAppBar extends StatelessWidget {
  const _AndroidTopAppBar({
    required this.conversationId,
    required this.onNewChat,
  });

  final String? conversationId;
  final VoidCallback onNewChat;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Container(
      height: 58,
      color: p.bgPage,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          Builder(
            builder: (ctx) => IconButton(
              icon: Icon(Icons.menu, color: p.textPrimary, size: 23),
              onPressed: () => Scaffold.of(ctx).openDrawer(),
              tooltip: '会话列表',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                PathPocketBrandMark(
                  size: 18,
                  accentColor: p.primary,
                  highlightColor: p.accent,
                ),
                const SizedBox(width: 8),
                Text(
                  'PathPocket',
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 18.5,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit_outlined, color: p.textPrimary, size: 22),
            onPressed: onNewChat,
            tooltip: '新建对话',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
        ],
      ),
    );
  }
}

// ── Welcome / Empty State — Editorial Monograph Opening + Quick Composer ──────

class _WelcomeScreen extends ConsumerStatefulWidget {
  const _WelcomeScreen();

  @override
  ConsumerState<_WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<_WelcomeScreen> {
  final TextEditingController _composer = TextEditingController();
  bool _submitting = false;

  static const _suggestions = [
    (
      tag: '病理报告',
      title: '解析病理文字报告与关键分级',
      prompt: '请帮我分析一份病理报告。',
    ),
    (
      tag: '鉴别诊断',
      title: '结合形态特征推荐免疫组化组合',
      prompt: '我想做鉴别诊断，请帮我分析以下病理特征。',
    ),
    (
      tag: '循证文献',
      title: '检索 WHO 指南与分级医学文献',
      prompt: '请帮我查找相关的病理学文献。',
    ),
    (
      tag: '病理切片',
      title: '上传 H&E 切片进行形态特征分析',
      prompt: '我想上传一张病理切片做图像分析与特征提取。',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _composer.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<void> _startConversation(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty || _submitting) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    setState(() => _submitting = true);
    try {
      final now = DateTime.now();
      final conv = Conversation(
        id: generateConversationId(),
        userId: user.id,
        title: trimmed.length > 36 ? '${trimmed.substring(0, 36)}…' : trimmed,
        createdAt: now,
        updatedAt: now,
      );
      await ref.read(conversationRepositoryProvider).create(conv);
      ref.read(selectedConversationProvider.notifier).select(conv.id);
      _composer.clear();
      await ref.read(chatProvider(conv.id).notifier).sendMessage(trimmed);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = Breakpoints.of(width) == Breakpoint.desktop;
    final isMobile = Breakpoints.of(width) == Breakpoint.mobile;
    final isIOS = isIOSPlatform(context);
    final isAndroid = isAndroidPlatform(context);
    final hasText = _composer.text.trim().isNotEmpty;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      behavior: HitTestBehavior.translucent,
      child: Container(
        color: p.bgPage,
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              isMobile ? 20 : 32,
              isIOS && isMobile ? 96 : 28,
              isMobile ? 20 : 32,
              32,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: isAndroid
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  PathPocketBrandMark(
                    size: isMobile ? 32 : 36,
                    accentColor: p.primary,
                    highlightColor: p.accent,
                  ),
                  SizedBox(height: isMobile ? 14 : 18),
                  Text(
                    '你好，我是 PathPocket',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: isDesktop ? 32 : (isMobile ? 25 : 28),
                      fontWeight: FontWeight.w400,
                      color: p.textPrimary,
                      letterSpacing: -0.3,
                      height: 1.22,
                    ),
                    textAlign: isAndroid ? TextAlign.left : TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'HKUST SmartX Lab · 病理学 AI 助手',
                    style: GoogleFonts.dmSans(
                      fontSize: 13.5,
                      color: p.textSecondary,
                    ),
                    textAlign: isAndroid ? TextAlign.left : TextAlign.center,
                  ),
                  SizedBox(height: isMobile ? 22 : 28),

                  // Inline direct composer — start typing immediately without
                  // an extra tap.
                  _WelcomeComposer(
                    controller: _composer,
                    hasText: hasText,
                    submitting: _submitting,
                    onSubmit: () => _startConversation(_composer.text),
                  ),

                  SizedBox(height: isMobile ? 20 : 24),

                  // Starter prompts: Android M3 tonal cards vs Editorial
                  // de-boxed hairline rows on iOS & Desktop.
                  if (isAndroid)
                    Column(
                      children: _suggestions
                          .map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _AndroidSuggestionCard(
                                tag: s.tag,
                                title: s.title,
                                onTap: () => _startConversation(s.prompt),
                              ),
                            ),
                          )
                          .toList(),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: p.divider),
                          bottom: BorderSide(color: p.divider),
                        ),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < _suggestions.length; i++) ...[
                            if (i > 0) Divider(height: 1, color: p.divider),
                            _EditorialStarterRow(
                              tag: _suggestions[i].tag,
                              title: _suggestions[i].title,
                              onTap: () =>
                                  _startConversation(_suggestions[i].prompt),
                            ),
                          ],
                        ],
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

class _WelcomeComposer extends StatelessWidget {
  const _WelcomeComposer({
    required this.controller,
    required this.hasText,
    required this.submitting,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool hasText;
  final bool submitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isIOS = isIOSPlatform(context);
    final isAndroid = isAndroidPlatform(context);

    final inner = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: controller,
            minLines: 2,
            maxLines: 5,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => onSubmit(),
            style: GoogleFonts.dmSans(
              fontSize: 15,
              height: 1.5,
              color: p.textPrimary,
            ),
            decoration: InputDecoration(
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              hintText: '输入病理问题、免疫组化指标，或点击下方场景开始…',
              hintStyle: GoogleFonts.dmSans(
                fontSize: 14.5,
                color: p.textTertiary,
              ),
              contentPadding: const EdgeInsets.only(bottom: 8),
            ),
          ),
          Row(
            children: [
              Text(
                '循证溯源 · 学术参考',
                style: AppTextStyles.tiny(context),
              ),
              const Spacer(),
              GestureDetector(
                onTap: hasText && !submitting ? onSubmit : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  width: isAndroid ? 40 : 34,
                  height: isAndroid ? 40 : 34,
                  decoration: BoxDecoration(
                    color: hasText
                        ? (isAndroid ? p.primary : p.textPrimary)
                        : (isAndroid
                            ? p.m3ContainerHighest
                            : p.divider.withValues(alpha: 0.7)),
                    borderRadius: BorderRadius.circular(
                      isAndroid ? (hasText ? 14 : 999) : 999,
                    ),
                  ),
                  child: submitting
                      ? Padding(
                          padding: const EdgeInsets.all(10),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: p.bgPage,
                          ),
                        )
                      : Icon(
                          Icons.arrow_upward_rounded,
                          size: 18,
                          color: hasText ? Colors.white : p.textTertiary,
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (isIOS) {
      return LiquidGlassSurface(
        borderRadius: BorderRadius.circular(24),
        child: inner,
      );
    }

    if (isAndroid) {
      return Container(
        decoration: BoxDecoration(
          color: p.m3ContainerHigh,
          borderRadius: BorderRadius.circular(28),
        ),
        child: inner,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: p.bgInput,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.divider),
        boxShadow: [
          BoxShadow(
            color: p.textPrimary.withValues(alpha: 0.045),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: inner,
    );
  }
}

class _EditorialStarterRow extends StatefulWidget {
  const _EditorialStarterRow({
    required this.tag,
    required this.title,
    required this.onTap,
  });

  final String tag;
  final String title;
  final VoidCallback onTap;

  @override
  State<_EditorialStarterRow> createState() => _EditorialStarterRowState();
}

class _EditorialStarterRowState extends State<_EditorialStarterRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          color: _hovered
              ? p.bgSidebarHover.withValues(alpha: 0.5)
              : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 68,
                child: Text(
                  widget.tag,
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: _hovered ? p.accent : p.textTertiary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.title,
                  style: GoogleFonts.dmSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                  ),
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: _hovered ? p.textPrimary : p.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AndroidSuggestionCard extends StatelessWidget {
  const _AndroidSuggestionCard({
    required this.tag,
    required this.title,
    required this.onTap,
  });

  final String tag;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.m3ContainerLow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tag,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.accent,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      style: GoogleFonts.dmSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: p.m3ContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: p.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
