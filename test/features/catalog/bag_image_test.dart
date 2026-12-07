import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:vuangon_vuahoi/features/catalog/presentation/widgets/bag_image.dart';

Widget _host(Widget child) => ScreenUtilInit(
      designSize: const Size(360, 800),
      builder: (_, _) => MaterialApp(home: Scaffold(body: SizedBox(width: 300, height: 200, child: child))),
    );

void main() {
  testWidgets('a bundled photo comes from the assets, not the network', (tester) async {
    await tester.pumpWidget(_host(const BagImage(url: 'assets/brand/icon-foreground.png')));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<AssetImage>());
  });

  testWidgets('while nothing is ready the photo is a shimmering bone the size of the photo', (tester) async {
    await tester.pumpWidget(_host(Builder(builder: BagImage.loading)));
    final bone = find.byWidgetPredicate((w) => w is Bone); // Bone() is a private subclass
    expect(bone, findsOneWidget);
    expect(tester.getSize(bone), const Size(300, 200));
  });
}
