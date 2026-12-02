import 'package:arsync_image_cropper/arsync_image_cropper.dart';
import 'package:arsync_image_picker/arsync_image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: CropExamplePage()));

class CropExamplePage extends StatelessWidget {
  const CropExamplePage({super.key});

  @override
  Widget build(BuildContext context) {
    final picker = ArsyncImagePicker(imageQuality: 100)
      ..addProcessor(
        ImageCroppingProcessor(
          quality: 90,
          options: const CropOptions(
            title: 'Crop Your Photo',
            initAspectRatio: CropAspectRatioPreset.square,
            aspectRatioPresets: [
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.original,
            ],
          ),
        ),
      );

    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            final image = await picker.pickImage(context: context);
            debugPrint('Cropped image: ${image?.path}');
          },
          child: const Text('Pick and crop'),
        ),
      ),
    );
  }
}
