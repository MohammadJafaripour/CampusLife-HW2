import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'data/store.dart';
import 'design.dart';

Future<String?> pickCampusImage() async {
  final source = await campusPlatform.invokeMethod<Uint8List>('pickImage');
  if (source == null) return null;
  final codec = await ui.instantiateImageCodec(
    source,
    targetWidth: 540,
    allowUpscaling: false,
  );
  try {
    final frame = await codec.getNextFrame();
    try {
      final bytes = (await frame.image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!.buffer.asUint8List();
      if (bytes.length > 2 * 1024 * 1024) {
        throw const FormatException('Image is too large.');
      }
      return base64Encode(bytes);
    } finally {
      frame.image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

class CampusImage extends StatelessWidget {
  const CampusImage(
    this.encoded, {
    this.height,
    this.width,
    this.fit,
    this.fallbackAsset,
    super.key,
  });
  final String? encoded;
  final double? height;
  final double? width;
  final BoxFit? fit;
  final String? fallbackAsset;

  @override
  Widget build(BuildContext context) {
    final code = encoded;
    if (code != null) {
      try {
        return Image.memory(
          base64Decode(code),
          height: height,
          width: width,
          fit: fit,
          errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
        );
      } on FormatException {
        return const Icon(Icons.broken_image_outlined);
      }
    }
    final asset = fallbackAsset;
    if (asset != null) {
      return Image.asset(asset, height: height, width: width, fit: fit);
    }
    return const Icon(Icons.person_outline);
  }
}

class CampusPhotoField extends StatelessWidget {
  const CampusPhotoField({
    required this.label,
    required this.image,
    required this.onChange,
    this.fallbackAsset,
    super.key,
  });
  final String label;
  final String? fallbackAsset;
  final String? image;
  final ValueChanged<String?> onChange;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      if (image != null || fallbackAsset != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: CampusImage(
            image,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            fallbackAsset: fallbackAsset,
          ),
        ),
      OutlinedButton.icon(
        label: Text(label),
        icon: const Icon(Icons.image_outlined),
        onPressed: () async {
          try {
            final picked = await pickCampusImage();
            if (context.mounted && picked != null) onChange(picked);
          } catch (_) {
            if (context.mounted) {
              context.showCampusMessage(
                context.tr(
                  'تصویر قابل خواندن نیست یا حجم آن زیاد است.',
                  'Could not read this image or it is too large.',
                ),
              );
            }
          }
        },
      ),
      if (image != null)
        IconButton(
          tooltip: context.tr('حذف تصویر', 'Remove image'),
          icon: const Icon(Icons.close),
          onPressed: () => onChange(null),
        ),
    ],
  );
}
