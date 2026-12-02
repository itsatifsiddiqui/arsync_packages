import 'package:arsync_image_compression/arsync_image_compression.dart';
import 'package:arsync_image_picker/arsync_image_picker.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const MaterialApp(home: ExamplePage()));

class ExamplePage extends StatelessWidget {
  const ExamplePage({super.key});

  Future<void> _pickImage(BuildContext context) async {
    final picker = ArsyncImagePicker(imageQuality: 100)
      ..addProcessor(
        ImageCompressionProcessor(
          targetMaxSizeMB: 2.0,
          maxAttempts: 5,
          // Shorter side limit for each pass, from largest to smallest.
          maxDimensions: const [1920, 1440, 1080],
        ),
      );

    final image = await picker.pickImage(context: context);
    if (image != null) debugPrint('Compressed image: ${image.path}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => _pickImage(context),
          child: const Text('Pick image'),
        ),
      ),
    );
  }
}
