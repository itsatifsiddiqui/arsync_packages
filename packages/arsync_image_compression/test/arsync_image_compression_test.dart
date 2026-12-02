import 'package:arsync_image_compression/arsync_image_compression.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('default sizes keep the old step down from 1920 to 720', () {
    final processor = ImageCompressionProcessor(targetMaxSizeMB: 5);

    expect(processor.maxDimensions, [1920, 1440, 1152, 922, 738, 720]);
  });

  test('an empty size list is rejected', () {
    expect(
      () => ImageCompressionProcessor(targetMaxSizeMB: 5, maxDimensions: []),
      throwsA(isA<AssertionError>()),
    );
  });
}
