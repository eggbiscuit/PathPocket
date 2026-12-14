import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:photo_view/photo_view.dart';

import '../../../core/platform_surfaces.dart';

/// Full-screen pinch-zoom pathology image viewer with platform-native floating
/// controls (translucent dark Liquid Glass on iOS, opaque M3 dark on Android).
class ImageViewerScreen extends StatelessWidget {
  const ImageViewerScreen._({this.bytes, this.uri, this.heroTag});

  final Uint8List? bytes;
  final String? uri;
  final String? heroTag;

  factory ImageViewerScreen.fromBytes({
    required Uint8List bytes,
    String? heroTag,
  }) =>
      ImageViewerScreen._(bytes: bytes, heroTag: heroTag);

  factory ImageViewerScreen.fromUri({
    required String uri,
    String? heroTag,
  }) =>
      ImageViewerScreen._(uri: uri, heroTag: heroTag);

  @override
  Widget build(BuildContext context) {
    final ImageProvider imageProvider;
    if (bytes != null) {
      imageProvider = MemoryImage(bytes!);
    } else if (uri!.startsWith('data:')) {
      imageProvider = MemoryImage(_decodeDataUri(uri!));
    } else {
      imageProvider = NetworkImage(uri!);
    }

    return Scaffold(
      backgroundColor: const Color(0xFF100F13),
      body: Stack(
        children: [
          Positioned.fill(
            child: PhotoView(
              backgroundDecoration:
                  const BoxDecoration(color: Color(0xFF100F13)),
              imageProvider: imageProvider,
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 4,
              heroAttributes: heroTag != null
                  ? PhotoViewHeroAttributes(tag: heroTag!)
                  : null,
              loadingBuilder: (_, __) => const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          // Top floating platform-native close & label controls
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    AdaptiveDarkOverlayPill(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Text(
                        '病理图像预览',
                        style: GoogleFonts.dmSans(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: const AdaptiveDarkOverlayPill(
                        padding: EdgeInsets.all(10),
                        child: Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom floating zoom hint
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Center(
                  child: AdaptiveDarkOverlayPill(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    child: Text(
                      '双指捏合可无极放大检查形态细节',
                      style: GoogleFonts.dmSans(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Uint8List _decodeDataUri(String dataUri) {
    final comma = dataUri.indexOf(',');
    if (comma == -1) return Uint8List(0);
    final b64 = dataUri.substring(comma + 1);
    return Uri.parse('data:application/octet-stream;base64,$b64')
        .data!
        .contentAsBytes();
  }
}
