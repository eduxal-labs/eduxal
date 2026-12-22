import 'package:eduxal_school/content/tex_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('maths renders off screen to a print image with a baseline', (t) async {
    final img = await t.runAsync(() => texImage(r'2\frac{1}{2}', size: 11));
    expect(img, isNotNull);
    expect(img!.width, greaterThan(5));
    expect(img.height, greaterThan(img.baseline * 0.5));
    expect(img.png.length, greaterThan(100));
  });
}
