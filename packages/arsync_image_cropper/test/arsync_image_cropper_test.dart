import 'dart:io';

import 'package:arsync_image_cropper/arsync_image_cropper.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_cropper/image_cropper.dart';

const _cropperChannel = MethodChannel('plugins.hunghd.vn/image_cropper');

/// Crops with [options] and returns the arguments sent to the native cropper.
Future<Map<Object?, Object?>> _cropArguments(CropOptions options) async {
  Map<Object?, Object?>? arguments;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_cropperChannel, (call) async {
        arguments = call.arguments as Map<Object?, Object?>;
        return null;
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_cropperChannel, null),
  );
  final dir = await Directory.systemTemp.createTemp('cropper');
  addTearDown(() => dir.delete(recursive: true));
  final source = File('${dir.path}/photo.jpg')..writeAsBytesSync([0]);

  await ImageCroppingProcessor(
    options: options,
  ).process(XFile(source.path), false, 0);
  return arguments!;
}

List<Object?> _presetNames(Map<Object?, Object?> arguments) => [
  for (final preset in arguments['android.aspect_ratio_presets'] as List)
    (preset as Map)['name'],
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('keeps original first when no presets are set', () async {
    final arguments = await _cropArguments(const CropOptions());

    expect(arguments['android.init_aspect_ratio'], 'original');
    expect(_presetNames(arguments), [
      'original',
      'square',
      '3x2',
      '4x3',
      '16x9',
    ]);
    expect(arguments['android.toolbar_color'], isNull);
  });

  test('opens on the first preset when presets are set', () async {
    final arguments = await _cropArguments(
      const CropOptions(
        aspectRatioPresets: [
          CropAspectRatioPreset.square,
          CropAspectRatioPreset.original,
        ],
      ),
    );

    expect(arguments['android.init_aspect_ratio'], 'square');
    expect(_presetNames(arguments), ['square', 'original']);
  });

  test('initAspectRatio picks the opening preset', () async {
    final arguments = await _cropArguments(
      const CropOptions(initAspectRatio: CropAspectRatioPreset.square),
    );

    expect(arguments['android.init_aspect_ratio'], 'square');
    expect(_presetNames(arguments).first, 'original');
  });

  test('passes toolbarColor to the Android cropper', () async {
    final arguments = await _cropArguments(
      const CropOptions(toolbarColor: Color(0xFF112233)),
    );

    expect(arguments['android.toolbar_color'], 0xFF112233 - 0x100000000);
  });
}
