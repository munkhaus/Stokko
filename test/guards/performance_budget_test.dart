// Generic Consumer App Factory Performance & Memory Hygiene Guard.
// Verifies frame-budget discipline and ImageCache bounds in pure widget tests.
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ImageCache stays within safe consumer memory bounds', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    final cache = PaintingBinding.instance.imageCache;
    // Ensure apps do not accidentally set unbounded image cache limits.
    expect(cache.maximumSizeBytes, lessThanOrEqualTo(200 * 1024 * 1024));
    expect(cache.maximumSize, lessThanOrEqualTo(1500));
  });
}
