import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/platform_surfaces.dart';
import '../../../core/theme.dart';
import 'asr_engine_provider.dart';
import 'font_scale_provider.dart';
import 'theme_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final themeMode = ref.watch(themeModeProvider);
    final fontScale = ref.watch(fontScaleProvider);
    final asrEngine = ref.watch(asrEngineProvider);
    final isAndroid = isAndroidPlatform(context);

    Widget group(List<Widget> children) {
      if (isAndroid) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: p.m3ContainerLow,
            borderRadius: BorderRadius.circular(24),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        );
      }
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: p.bgSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.divider),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      );
    }

    return Scaffold(
      backgroundColor: p.bgPage,
      appBar: AppBar(
        backgroundColor: p.bgPage,
        title: Text(
          '设置',
          style: GoogleFonts.dmSerifDisplay(
            fontSize: 20,
            color: p.textPrimary,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              const _SectionHeader('外观与阅读'),
              group([
                _ThemeTile(current: themeMode),
                Divider(height: 1, indent: 16, endIndent: 16, color: p.divider),
                _FontScaleTile(current: fontScale),
              ]),
              const _SectionHeader('语音识别'),
              group([
                _AsrEngineTile(current: asrEngine),
              ]),
              const _SectionHeader('关于'),
              group([
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  leading: PathPocketBrandMark(
                    size: 24,
                    accentColor: p.primary,
                    highlightColor: p.accent,
                  ),
                  title: Text(
                    'PathPocket',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 16,
                      color: p.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    '循证病理问答助手 · 仅供学术参考',
                    style: AppTextStyles.caption(context),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
      child: Text(
        title,
        style: GoogleFonts.dmSans(
          color: context.palette.textSecondary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ThemeTile extends ConsumerWidget {
  const _ThemeTile({required this.current});
  final ThemeMode current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.brightness_6_outlined, size: 20, color: p.textSecondary),
              const SizedBox(width: 12),
              Text('主题外观', style: AppTextStyles.label(context)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto, size: 16),
                  label: Text('跟随系统'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode, size: 16),
                  label: Text('浅色'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode, size: 16),
                  label: Text('深色'),
                ),
              ],
              selected: {current},
              onSelectionChanged: (s) =>
                  ref.read(themeModeProvider.notifier).setMode(s.first),
            ),
          ),
        ],
      ),
    );
  }
}

class _AsrEngineTile extends ConsumerWidget {
  const _AsrEngineTile({required this.current});
  final AsrEngine current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.record_voice_over_outlined,
                size: 20,
                color: p.textSecondary,
              ),
              const SizedBox(width: 12),
              Text('语音识别引擎', style: AppTextStyles.label(context)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<AsrEngine>(
              segments: const [
                ButtonSegment(value: AsrEngine.aliyun, label: Text('阿里云')),
                ButtonSegment(value: AsrEngine.volcengine, label: Text('火山引擎')),
              ],
              selected: {current},
              onSelectionChanged: (s) =>
                  ref.read(asrEngineProvider.notifier).setEngine(s.first),
            ),
          ),
        ],
      ),
    );
  }
}

class _FontScaleTile extends ConsumerWidget {
  const _FontScaleTile({required this.current});
  final double current;

  static final _labels = <double, String>{
    0.85: '小',
    1.0: '标准',
    1.15: '大',
    1.3: '超大',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.text_fields_outlined, size: 20, color: p.textSecondary),
              const SizedBox(width: 12),
              Text('正文排版字号', style: AppTextStyles.label(context)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<double>(
              segments: fontScaleSteps
                  .map(
                    (s) => ButtonSegment<double>(
                      value: s,
                      label: Text(_labels[s] ?? s.toString()),
                    ),
                  )
                  .toList(),
              selected: {current},
              onSelectionChanged: (s) =>
                  ref.read(fontScaleProvider.notifier).setScale(s.first),
            ),
          ),
        ],
      ),
    );
  }
}
