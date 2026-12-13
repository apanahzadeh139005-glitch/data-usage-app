import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const MethodChannel _iconChannel = MethodChannel('data_usage_app/native');

/// دریافت آیکون برنامه از اندروید
class AppIconProvider extends ImageProvider<AppIconProvider> {
  final String packageName;
  const AppIconProvider(this.packageName);

  @override
  Future<AppIconProvider> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<AppIconProvider>(this);
  }

  @override
  ImageStreamCompleter loadImage(
    AppIconProvider key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _load(decode),
      scale: 1.0,
    );
  }

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final Uint8List? bytes = await _iconChannel.invokeMethod<Uint8List>(
      'getIcon',
      {'package': packageName},
    );
    if (bytes == null || bytes.isEmpty) {
      throw StateError('no icon');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    return decode(buffer);
  }

  @override
  bool operator ==(Object other) =>
      other is AppIconProvider && other.packageName == packageName;

  @override
  int get hashCode => packageName.hashCode;
}