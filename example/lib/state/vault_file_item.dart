import 'dart:convert';
import 'dart:typed_data';

import 'package:xue_hua_file_operations/xue_hua_file_operations.dart';

class VaultFileItem {
  const VaultFileItem({
    required this.id,
    required this.name,
    required this.size,
    required this.addedAt,
    this.path,
    this.identifier,
    this.bytes,
  });

  factory VaultFileItem.fromPlatformFile(
    PlatformFile file, {
    required String id,
  }) {
    return VaultFileItem(
      id: id,
      name: file.name,
      size: file.size,
      path: file.path,
      identifier: file.identifier,
      bytes: file.bytes,
      addedAt: DateTime.now(),
    );
  }

  final String id;
  final String name;
  final int size;
  final String? path;
  final String? identifier;
  final Uint8List? bytes;
  final DateTime addedAt;

  String get extension {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) {
      return '';
    }
    return name.substring(dot + 1).toLowerCase();
  }

  bool get isImage {
    const imageExts = <String>{'png', 'jpg', 'jpeg', 'webp', 'gif'};
    return imageExts.contains(extension);
  }

  bool get isText {
    const textExts = <String>{'txt', 'md', 'json', 'log', 'csv'};
    return textExts.contains(extension);
  }

  bool get canPreviewImage => isImage && bytes != null && bytes!.isNotEmpty;

  bool get canPreviewText => isText && bytes != null;

  String get decodedText {
    final data = bytes;
    if (data == null) return '';
    return utf8.decode(data, allowMalformed: true);
  }

  String get typeLabel {
    if (isImage) return '图片 (${extension.toUpperCase()})';
    if (isText) return '文本 (${extension.toUpperCase()})';
    if (extension.isNotEmpty) return extension.toUpperCase();
    return '文件';
  }

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) {
      return '${(size / 1024).toStringAsFixed(1)} KB';
    }
    return '${(size / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}
