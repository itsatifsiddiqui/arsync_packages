import 'dart:io';

import 'package:arsync_image_picker/arsync_image_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

const _pickerChannel = MethodChannel('plugins.flutter.io/image_picker');

/// Records image_picker calls and answers each one as if the user cancelled.
List<MethodCall> _fakeImagePicker() {
  final calls = <MethodCall>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_pickerChannel, (call) async {
        calls.add(call);
        return null;
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_pickerChannel, null),
  );
  return calls;
}

Future<BuildContext> _pumpContext(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(
    Builder(
      builder: (value) {
        context = value;
        return const SizedBox();
      },
    ),
  );
  return context;
}

class _RejectAll implements ImageValidator {
  @override
  Future<bool> validate(XFile image) async => false;

  @override
  String get errorMessage => 'Too big';
}

void main() {
  group('SuperImagePickerService', () {
    test('should initialize with default config', () {
      final service = ArsyncImagePicker(imageQuality: 100);
      expect(service.validators, isEmpty);
      expect(service.processors, isEmpty);
      expect(service.appname, 'This app');
    });

    test('should add validators and processors', () {
      final service = ArsyncImagePicker(imageQuality: 100);
      final validator = FileSizeValidator(maxSizeMB: 5.0);
      final processor = FileNameProcessor(newFileName: 'test');

      service.addValidator(validator);
      service.addProcessor(processor);

      expect(service.validators.length, 1);
      expect(service.processors.length, 1);
    });

    test('should create custom config', () {
      const config = ImagePickerUIConfig(
        title: 'Custom Title',
        galleryButtonText: 'Custom Gallery',
      );

      expect(config.title, 'Custom Title');
      expect(config.galleryButtonText, 'Custom Gallery');
      expect(config.cameraButtonText, 'Take Photo'); // default
    });
  });

  group('FileSizeValidator', () {
    test('should have correct error message', () {
      final validator = FileSizeValidator(maxSizeMB: 5.0);
      expect(validator.errorMessage, 'File size exceeds the limit of 5.0 MB');
    });

    test('should accept custom error message', () {
      final validator = FileSizeValidator(
        maxSizeMB: 5.0,
        errorMessage: 'Custom error',
      );
      expect(validator.errorMessage, 'Custom error');
    });
  });

  group('canPick', () {
    testWidgets('stops the gallery pick when it returns false', (tester) async {
      final calls = _fakeImagePicker();
      final sources = <ImageSource>[];
      final picker = ArsyncImagePicker(
        imageQuality: 100,
        canPick: (context, source) async {
          sources.add(source);
          return false;
        },
      );

      final image = await picker.pickImageFromGallery(
        context: await _pumpContext(tester),
      );

      expect(image, isNull);
      expect(sources, [ImageSource.gallery]);
      expect(calls, isEmpty);
    });

    testWidgets('stops the camera pick when it returns false', (tester) async {
      final calls = _fakeImagePicker();
      final sources = <ImageSource>[];
      final picker = ArsyncImagePicker(
        imageQuality: 100,
        canPick: (context, source) async {
          sources.add(source);
          return false;
        },
      );

      final image = await picker.pickImageFromCamera(
        context: await _pumpContext(tester),
      );

      expect(image, isNull);
      expect(sources, [ImageSource.camera]);
      expect(calls, isEmpty);
    });

    testWidgets('lets the pick run when it returns true', (tester) async {
      final calls = _fakeImagePicker();
      final picker = ArsyncImagePicker(
        imageQuality: 100,
        canPick: (context, source) async => true,
      );

      await picker.pickImageFromGallery(context: await _pumpContext(tester));

      expect(calls.single.method, 'pickImage');
      expect(calls.single.arguments['imageQuality'], 100);
    });

    testWidgets('passes imageQuality to image_picker', (tester) async {
      final calls = _fakeImagePicker();
      final picker = ArsyncImagePicker(imageQuality: 85);

      await picker.pickImageFromCamera(context: await _pumpContext(tester));

      expect(calls.single.arguments['imageQuality'], 85);
    });
  });

  group('onRejected', () {
    testWidgets('gets the validator message when an image is rejected', (
      tester,
    ) async {
      final messages = <String>[];
      final picker = ArsyncImagePicker(
        imageQuality: 100,
        validators: [_RejectAll()],
        onRejected: messages.add,
      );

      final images = await picker.processSelectedImages(
        [XFile('photo.jpg')],
        await _pumpContext(tester),
        null,
      );

      expect(images, isNull);
      expect(messages, ['Too big']);
    });
  });

  group('FileNameProcessor.shouldProcess', () {
    test('skips a single file that already has the new name', () {
      final processor = FileNameProcessor(newFileName: 'avatar');
      expect(
        processor.shouldProcess(XFile('/tmp/avatar.jpg'), false, 0),
        false,
      );
      expect(processor.shouldProcess(XFile('/tmp/photo.jpg'), false, 0), true);
    });

    test('compares against the indexed name for multiple files', () {
      final processor = FileNameProcessor(newFileName: 'avatar');
      expect(
        processor.shouldProcess(XFile('/tmp/avatar_1.jpg'), true, 1),
        false,
      );
      expect(processor.shouldProcess(XFile('/tmp/avatar.jpg'), true, 1), true);
    });

    test('uses nameGenerator and indexParam like process does', () {
      final processor = FileNameProcessor(
        newFileName: 'user',
        indexParam: 0,
        nameGenerator: (name, index) => index == 0 ? name : '${name}_$index',
      );
      expect(processor.shouldProcess(XFile('/tmp/user.jpg'), false, 0), false);
      expect(processor.shouldProcess(XFile('/tmp/user_2.jpg'), true, 2), false);
      expect(processor.shouldProcess(XFile('/tmp/user_2.jpg'), true, 1), true);
    });
  });

  group('FormatConverterProcessor', () {
    test('writes a real JPEG next to the source PNG', () async {
      final dir = await Directory.systemTemp.createTemp('format_converter');
      addTearDown(() => dir.delete(recursive: true));
      final source = File('${dir.path}/photo.png')
        ..writeAsBytesSync(img.encodePng(img.Image(width: 4, height: 3)));
      final processor = FormatConverterProcessor(
        targetFormat: ImageFormatType.jpg,
      );

      expect(await processor.shouldProcess(XFile(source.path), false, 0), true);
      final result = await processor.process(XFile(source.path), false, 0);

      expect(result.path, '${dir.path}/photo.jpg');
      final jpg = img.decodeJpg(await File(result.path).readAsBytes());
      expect((jpg?.width, jpg?.height), (4, 3));
    });
  });
}
