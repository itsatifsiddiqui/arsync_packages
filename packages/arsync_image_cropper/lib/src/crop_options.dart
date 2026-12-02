import 'package:material_ui/material_ui.dart';
import 'package:image_cropper/image_cropper.dart';

/// Options for image cropping
class CropOptions {
  final CropAspectRatio? aspectRatio;
  final List<CropAspectRatioPreset>? aspectRatioPresets;

  /// Preset the Android cropper opens with. Defaults to the first of
  /// [aspectRatioPresets], or original.
  final CropAspectRatioPreset? initAspectRatio;
  final bool lockAspectRatio;
  final String title;
  final Color? toolbarColor;
  final List<PlatformUiSettings>? uiSettings;

  const CropOptions({
    this.aspectRatio,
    this.aspectRatioPresets,
    this.initAspectRatio,
    this.lockAspectRatio = false,
    this.title = 'Crop Image',
    this.toolbarColor,
    this.uiSettings,
  });
}
