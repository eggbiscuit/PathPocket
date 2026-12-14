import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/platform_surfaces.dart';
import '../../../core/theme.dart';
import '../domain/wsi_slide.dart';
import 'wsi_providers.dart';

class WsiHomePage extends ConsumerWidget {
  const WsiHomePage({super.key});

  Future<void> _pickAndUpload(WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['svs', 'tiff', 'tif', 'sdpc', 'kfb'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    await ref
        .read(uploadControllerProvider.notifier)
        .uploadPicked(result.files.first);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final upload = ref.watch(uploadControllerProvider);
    final slides = ref.watch(slidesProvider);

    return Scaffold(
      backgroundColor: p.bgPage,
      appBar: AppBar(
        backgroundColor: p.bgPage,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: p.textPrimary),
          onPressed: () => context.go('/'),
        ),
        title: Text(
          '全切片图像 (WSI)',
          style: GoogleFonts.dmSerifDisplay(
            color: p.textPrimary,
            fontSize: 19,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _UploadBar(upload: upload, onPick: () => _pickAndUpload(ref)),
              Divider(height: 1, color: p.divider),
              Expanded(
                child: slides.when(
                  loading: () => Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: p.primary,
                    ),
                  ),
                  error: (e, _) => Center(
                    child: Text(
                      '加载失败：$e',
                      style: TextStyle(color: p.error),
                    ),
                  ),
                  data: (list) => _SlideList(slides: list),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatSize(int bytes) {
  if (bytes >= 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(0)} MB';
}

class _SlideList extends StatelessWidget {
  const _SlideList({required this.slides});
  final List<WsiSlide> slides;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (slides.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PathPocketBrandMark(
              size: 36,
              accentColor: p.primary,
              highlightColor: p.accent,
            ),
            const SizedBox(height: 12),
            Text(
              '还没有上传数字切片，点击上方按钮添加',
              style: AppTextStyles.caption(context),
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: slides.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _GlassSlideCard(slide: slides[i]),
    );
  }
}

class _UploadBar extends StatelessWidget {
  const _UploadBar({required this.upload, required this.onPick});
  final UploadState upload;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isAndroid = isAndroidPlatform(context);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '支持 .svs / .tiff / .sdpc / .kfb 格式，上传后可平移无极缩放预览。',
                  style: GoogleFonts.dmSans(
                    color: p.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: isAndroid ? p.primary : p.textPrimary,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                ),
                onPressed: upload.isUploading ? null : onPick,
                icon: const Icon(Icons.upload_file_rounded, size: 17),
                label: Text(upload.isUploading ? '上传中…' : '上传切片'),
              ),
            ],
          ),
          if (upload.isUploading) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: upload.progress,
                color: p.primary,
                backgroundColor: p.divider,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${(upload.progress * 100).toStringAsFixed(0)}%',
              style: AppTextStyles.tabular(context, size: 12),
            ),
          ],
          if (upload.error != null) ...[
            const SizedBox(height: 8),
            Text(
              upload.error!,
              style: TextStyle(color: p.error, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

/// Physical glass-slide inspired WSI card: frosted label band on the left,
/// H&E optical thumbnail on the right.
class _GlassSlideCard extends ConsumerWidget {
  const _GlassSlideCard({required this.slide});
  final WsiSlide slide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final isAndroid = isAndroidPlatform(context);
    final ready = slide.isReady;

    return Material(
      color: isAndroid ? p.m3ContainerLow : p.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: isAndroid ? BorderSide.none : BorderSide(color: p.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: ready ? () => context.push('/wsi/view/${slide.id}') : null,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Subtle Hematoxylin / Eosin glass-slide edge stripe
              Container(
                width: 4,
                color: ready ? p.primary : p.textTertiary,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  child: Row(
                    children: [
                      _Thumbnail(slideId: slide.id, ready: ready),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              slide.originalFilename,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.dmSans(
                                color: p.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ready && slide.width != null
                                  ? '${slide.width}×${slide.height} · ${_formatSize(slide.fileSize)} · ${slide.fmt}'
                                  : _formatSize(slide.fileSize),
                              style: AppTextStyles.tabular(
                                context,
                                size: 12,
                                color: p.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!ready)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '处理中',
                            style: TextStyle(
                              color: p.accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: p.textTertiary,
                          size: 20,
                        ),
                        tooltip: '删除',
                        onPressed: () async {
                          await ref
                              .read(wsiRepositoryProvider)
                              .delete(slide.id);
                          ref.invalidate(slidesProvider);
                        },
                      ),
                    ],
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

class _Thumbnail extends ConsumerWidget {
  const _Thumbnail({required this.slideId, required this.ready});
  final String slideId;
  final bool ready;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    Widget placeholder(Widget child) => Container(
          width: 64,
          height: 56,
          decoration: BoxDecoration(
            color: p.bgSidebar,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: child,
        );
    if (!ready) {
      return placeholder(
        SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: p.primary,
          ),
        ),
      );
    }
    return FutureBuilder(
      future: ref.read(wsiRepositoryProvider).thumbnail(slideId),
      builder: (_, snap) {
        if (snap.hasData) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.memory(
              snap.data!,
              width: 64,
              height: 56,
              fit: BoxFit.cover,
            ),
          );
        }
        return placeholder(
          PathPocketBrandMark(
            size: 22,
            accentColor: p.primary,
            highlightColor: p.accent,
          ),
        );
      },
    );
  }
}
