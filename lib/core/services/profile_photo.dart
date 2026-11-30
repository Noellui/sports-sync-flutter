import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/painting.dart';

const _photoTypes = XTypeGroup(
  label: 'Images',
  extensions: ['jpg', 'jpeg', 'png', 'webp'],
  mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
  uniformTypeIdentifiers: ['public.jpeg', 'public.png', 'org.webmproject.webp'],
);

Future<String?> pickProfilePhoto() async {
  final file = await openFile(acceptedTypeGroups: [_photoTypes]);
  if (file == null) return null;
  if (await file.length() > 10 * 1024 * 1024) {
    throw const FormatException('Choose a photo smaller than 10 MB.');
  }
  return encodeProfilePhoto(await file.readAsBytes());
}

Future<String> encodeProfilePhoto(Uint8List bytes) async {
  const maxDimension = 384;
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (width, height) {
      if (width <= maxDimension && height <= maxDimension) {
        return const ui.TargetImageSize();
      }
      return width >= height
          ? const ui.TargetImageSize(width: maxDimension)
          : const ui.TargetImageSize(height: maxDimension);
    },
  );
  try {
    final frame = await codec.getNextFrame();
    try {
      final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) {
        throw const FormatException('Could not process this photo.');
      }
      return Uri.dataFromBytes(
        png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        mimeType: 'image/png',
      ).toString();
    } finally {
      frame.image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

ImageProvider? profileImageProvider(String? photo) {
  if (photo == null || photo.isEmpty) return null;
  try {
    final uri = Uri.parse(photo);
    final data = uri.data;
    if (data != null && data.mimeType.startsWith('image/')) {
      return MemoryImage(data.contentAsBytes());
    }
    if ((uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty) {
      return NetworkImage(photo);
    }
  } on FormatException {
    return null;
  }
  return null;
}
