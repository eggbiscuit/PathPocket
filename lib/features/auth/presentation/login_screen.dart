import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/platform_surfaces.dart';
import '../../../core/theme.dart';
import 'auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await ref
        .read(authProvider.notifier)
        .login(_email.text.trim(), _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authProvider);
    final p = context.palette;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;
    final isIOS = isIOSPlatform(context);
    final isAndroid = isAndroidPlatform(context);

    ref.listen<AuthState>(authProvider, (prev, next) {
      final err = next.errorMessage;
      if (err != null && err != prev?.errorMessage) {
        if (next.blocker == AuthBlocker.none) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(
              backgroundColor: p.error,
              content: Text(err),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ));
        }
      }
      if (next.blocker != AuthBlocker.none &&
          next.blocker != (prev?.blocker ?? AuthBlocker.none)) {
        context.go('/pending');
      }
    });

    final formColumn = _buildForm(
      context,
      p: p,
      state: state,
      showBrandHeader: !isWide,
      isAndroid: isAndroid,
      isIOS: isIOS,
    );

    if (isWide) {
      return Scaffold(
        backgroundColor: p.bgPage,
        body: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          behavior: HitTestBehavior.translucent,
          child: Row(
            children: [
              // Left editorial clinical brand column
              Expanded(
                flex: 45,
                child: Container(
                  color: p.bgSidebar,
                  padding: const EdgeInsets.all(44),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          PathPocketBrandMark(
                            size: 24,
                            accentColor: p.primary,
                            highlightColor: p.accent,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'PathPocket',
                            style: GoogleFonts.dmSerifDisplay(
                              fontSize: 20,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'HKUST SmartX Lab · 病理学 AI 助手',
                              style: GoogleFonts.dmSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: p.accent,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              '每一条病理诊断建议，都可追溯至分级文献与形态学依据。',
                              style: GoogleFonts.dmSerifDisplay(
                                fontSize: 28,
                                height: 1.32,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 28),
                            Divider(height: 1, color: p.divider),
                            const SizedBox(height: 20),
                            Row(
                              children: [
                                _MetricCol(value: '11万+', label: '循证文献'),
                                const SizedBox(width: 28),
                                _MetricCol(value: '455万+', label: '知识实体'),
                                const SizedBox(width: 28),
                                _MetricCol(value: '2.1万+', label: '病例验证'),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '香港科技大学 × 南方医科大学南方医院 联合研发',
                        style: AppTextStyles.tiny(context),
                      ),
                    ],
                  ),
                ),
              ),
              Container(width: 1, color: p.divider),
              // Right minimal login form
              Expanded(
                flex: 55,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 32,
                      ),
                      child: formColumn,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Mobile / Tablet layout: iOS Liquid Glass card vs Android M3 tonal surface
    return Scaffold(
      backgroundColor: p.bgPage,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: Container(
          decoration: isIOS
              ? BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.7, -0.8),
                    radius: 1.4,
                    colors: [
                      p.accent.withValues(alpha: 0.06),
                      p.bgPage,
                    ],
                  ),
                )
              : null,
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 28,
                  ),
                  child: isIOS
                      ? LiquidGlassSurface(
                          borderRadius: BorderRadius.circular(28),
                          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                          child: formColumn,
                        )
                      : isAndroid
                          ? Container(
                              padding:
                                  const EdgeInsets.fromLTRB(24, 28, 24, 24),
                              decoration: BoxDecoration(
                                color: p.m3ContainerLow,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              child: formColumn,
                            )
                          : formColumn,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(
    BuildContext context, {
    required AppPalette p,
    required AuthState state,
    required bool showBrandHeader,
    required bool isAndroid,
    required bool isIOS,
  }) {
    final fieldFill = isAndroid
        ? p.bgPage
        : (isIOS ? p.bgSurface.withValues(alpha: 0.78) : p.bgInput);
    final fieldBorder = isAndroid
        ? OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          )
        : OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
            borderSide: BorderSide(color: p.divider),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showBrandHeader) ...[
          Center(
            child: PathPocketBrandMark(
              size: 36,
              accentColor: p.primary,
              highlightColor: p.accent,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'PathPocket',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 28,
              color: p.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'HKUST SmartX Lab · 病理学 AI 助手',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSans(
              fontSize: 13,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 30),
        ] else ...[
          Text(
            '登录账号',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 26,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '进入 PathPocket 循证病理工作区',
            style: GoogleFonts.dmSans(
              fontSize: 13.5,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 28),
        ],
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          style: GoogleFonts.dmSans(color: p.textPrimary, fontSize: 15),
          decoration: InputDecoration(
            labelText: '邮箱',
            labelStyle: GoogleFonts.dmSans(color: p.textTertiary),
            fillColor: fieldFill,
            border: fieldBorder,
            enabledBorder: fieldBorder,
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(isAndroid ? 16 : AppRadius.md),
              borderSide: BorderSide(color: p.primary, width: 1.5),
            ),
            prefixIcon: Icon(
              Icons.email_outlined,
              size: 18,
              color: p.textTertiary,
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _password,
          obscureText: _obscure,
          style: GoogleFonts.dmSans(color: p.textPrimary, fontSize: 15),
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: '密码',
            labelStyle: GoogleFonts.dmSans(color: p.textTertiary),
            fillColor: fieldFill,
            border: fieldBorder,
            enabledBorder: fieldBorder,
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(isAndroid ? 16 : AppRadius.md),
              borderSide: BorderSide(color: p.primary, width: 1.5),
            ),
            prefixIcon: Icon(
              Icons.lock_outline,
              size: 18,
              color: p.textTertiary,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                _obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 18,
                color: p.textTertiary,
              ),
              onPressed: () => setState(() => _obscure = !_obscure),
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 48,
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: isAndroid ? p.primary : p.textPrimary,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
            ),
            onPressed: state.isLoading ? null : _submit,
            child: state.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    '登录',
                    style: GoogleFonts.dmSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '还没有账号？',
              style: GoogleFonts.dmSans(
                fontSize: 13,
                color: p.textSecondary,
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
              onPressed: () => context.go('/register'),
              child: Text(
                '申请注册',
                style: GoogleFonts.dmSans(
                  fontSize: 13,
                  color: p.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          '本产品由 AI 生成回答，仅供学术参考，不构成医疗诊断。',
          textAlign: TextAlign.center,
          style: GoogleFonts.dmSans(
            fontSize: 12,
            height: 1.5,
            color: p.textTertiary,
          ),
        ),
      ],
    );
  }
}

class _MetricCol extends StatelessWidget {
  const _MetricCol({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: AppTextStyles.tabular(
            context,
            size: 16,
            color: p.textPrimary,
          ).copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.tiny(context)),
      ],
    );
  }
}
