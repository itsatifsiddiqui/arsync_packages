import 'dart:async';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;

import '../core/interfaces.dart';

/// A processor for renaming image files
class FileNameProcessor implements ImageProcessor {
  final String newFileName;

  // This is used to generate a unique filename for multiple images
  // This is useful when editing a single image from multiple images
  final int? indexParam;

  // This is used to change the filename of the image before saving it
  final Function(String, int)? nameGenerator;

  FileNameProcessor({
    required this.newFileName,
    this.indexParam,
    this.nameGenerator,
  });

  @override
  FutureOr<bool> shouldProcess(XFile image, bool isMultiple, int index) {
    return path.basenameWithoutExtension(image.path) !=
        _targetName(isMultiple, index);
  }

  @override
  Future<XFile> process(XFile image, bool isMultiple, int index) async {
    final extension = path.extension(image.path);
    final newPath = path.join(
      path.dirname(image.path),
      '${_targetName(isMultiple, index)}$extension',
    );

    await image.saveTo(newPath);

    return XFile(newPath);
  }

  /// The file name [process] gives the image, without the extension
  String _targetName(bool isMultiple, int index) {
    // Single File
    if (indexParam == null && isMultiple == false) return newFileName;

    // Multiple Files
    if (indexParam == null && isMultiple == true) {
      return nameGenerator?.call(newFileName, index) ?? '${newFileName}_$index';
    }

    // Multiple Files with indexParam
    if (indexParam != null && isMultiple == true) {
      final newIndex = indexParam! + index;
      return nameGenerator?.call(newFileName, newIndex) ??
          '${newFileName}_$newIndex';
    }

    // Editing a single image from multiple images
    return nameGenerator?.call(newFileName, indexParam!) ??
        '${newFileName}_$indexParam';
  }
}
