import 'dart:async';
import 'dart:io';

import 'package:arsync_image_picker/arsync_image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as path;

/// A processor that compresses images to reduce file size
class ImageCompressionProcessor implements ImageProcessor {
  final double targetMaxSizeMB;
  final int quality;
  final int minQuality;
  final int maxAttempts;

  /// Shorter side for each pass. The first is used until quality reaches
  /// [minQuality], then each next pass moves one step, staying on the last.
  final List<int> maxDimensions;

  ImageCompressionProcessor({
    required this.targetMaxSizeMB,
    this.quality = 80,
    this.minQuality = 10,
    this.maxAttempts = 3,
    this.maxDimensions = const [1920, 1440, 1152, 922, 738, 720],
  }) : assert(maxDimensions.isNotEmpty);

  @override
  FutureOr<bool> shouldProcess(XFile image, _, _) async {
    // Only compress if the file is larger than the target size
    final currentSize = await ArsyncImagePicker.getFileSizeMB(image);
    return currentSize > targetMaxSizeMB;
  }

  @override
  Future<XFile> process(XFile image, _, _) async {
    final extension = ArsyncImagePicker.getFileExtension(image.path);
    final isPng = extension == '.png';
    final format = isPng ? CompressFormat.png : CompressFormat.jpeg;
    // flutter_image_compress needs the temp name to match the format,
    // so a .heic source still gets a .jpg temp file.
    final tempExtension = isPng ? '.png' : '.jpg';

    XFile currentImage = image;
    int currentQuality = quality;
    int attempts = 0;
    int dimensionIndex = 0;

    while (attempts < maxAttempts) {
      // Check if the image is already small enough
      final currentSize = await ArsyncImagePicker.getFileSizeMB(currentImage);
      if (currentSize <= targetMaxSizeMB) {
        break;
      }

      // Create a temporary file path for compression
      final dir = path.dirname(currentImage.path);
      final filename = path.basenameWithoutExtension(currentImage.path);
      final tempPath = path.join(dir, '${filename}_temp$tempExtension');

      try {
        // Compress the image to temporary path
        final result = await FlutterImageCompress.compressAndGetFile(
          currentImage.path,
          tempPath,
          quality: currentQuality,
          format: format,
          minWidth: maxDimensions[dimensionIndex],
          minHeight: maxDimensions[dimensionIndex],
        );

        if (result != null) {
          // Replace original file with compressed version
          final compressedFile = File(tempPath);
          final originalPath = currentImage.path;

          // Copy compressed file to original path
          await compressedFile.copy(originalPath);

          // Delete the temporary file
          await compressedFile.delete();

          // Clean up any intermediate file if it's not the original
          if (currentImage.path != image.path) {
            try {
              await File(currentImage.path).delete();
            } catch (e) {
              debugPrint('Error deleting intermediate file: $e');
            }
          }

          currentImage = XFile(originalPath);
        } else {
          // Compression failed, break the loop
          break;
        }
      } catch (e) {
        debugPrint('Error during compression: $e');
        break;
      }

      // Reduce quality for next attempt
      currentQuality = (currentQuality * 0.7).round();
      if (currentQuality < minQuality) {
        currentQuality = minQuality;
        if (dimensionIndex < maxDimensions.length - 1) dimensionIndex++;
      }

      attempts++;
    }

    return currentImage;
  }

  Future<XFile> processWithCheck(XFile image) async {
    if (!(await shouldProcess(image, false, 0))) return image;
    return process(image, false, 0);
  }
}
