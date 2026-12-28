import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lotus_erp/logic/setting/shop_setup/tabs/basic_info/basic_info_logic.dart';
import 'package:lotus_erp/ui/settings/shop_setup/tabs/shop_image_crop_dialog.dart';
import 'package:lotus_erp/ui/settings/shop_setup/tabs/professional_photo_widget.dart';

Uint8List _sample(int width, int height) {
  final image = img.Image(width: width, height: height, numChannels: 4);
  for (final pixel in image) {
    final left = pixel.x < width ~/ 2;
    pixel.setRgba(left ? 255 : 0, 0, left ? 0 : 255, 255);
  }
  return img.encodePng(image);
}

Future<void> _until(WidgetTester tester, bool Function() ready) async {
  for (int i = 0; i < 200 && !ready(); i++) {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump(const Duration(milliseconds: 16));
  }
  expect(ready(), isTrue);
}

final _frame = find.byKey(const ValueKey('shop-crop-frame'));

Future<void> _open(WidgetTester tester, Uint8List bytes,
    {required bool signature,
    required ValueChanged<ShopImageResult?> done,
    bool invalid = false,
    Size size = const Size(980, 720)}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark(),
      home: Builder(
          builder: (context) => Scaffold(
              body: TextButton(
                  onPressed: () async {
                    done(await showDialog<ShopImageResult>(
                        context: context,
                        builder: (_) => ShopImageCropDialog(
                            bytes: bytes,
                            isSignature: signature,
                            initialShape: signature ? 'square' : 'circle')));
                  },
                  child: const Text('Upload'))))));
  await tester.tap(find.text('Upload'));
  await tester.pump();
  await _until(
      tester,
      () => (invalid ? find.textContaining('Cannot open') : _frame)
          .evaluate()
          .isNotEmpty);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'Wide signature preserves both ends and transparent margins after reset',
      (tester) async {
    ShopImageResult? result;
    await _open(tester, _sample(600, 100),
        signature: true, done: (r) => result = r);
    expect(tester.getSize(_frame).aspectRatio, closeTo(3, .01));
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    expect(find.text('120%'), findsOneWidget);
    await tester.drag(_frame, const Offset(70, 20));
    await tester.tap(find.text('Rotate'));
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsOneWidget);
    await tester.tap(find.text('Use signature'));
    await _until(tester, () => result != null);
    await tester.pumpAndSettle();
    expect(result!.shape, 'square');
    final photo = img.decodePng(result!.bytes)!;
    expect(photo.width, 3 * photo.height);
    expect(photo.getPixel(4, photo.height ~/ 2).r, 255);
    expect(photo.getPixel(photo.width - 5, photo.height ~/ 2).b, 255);
    expect(photo.getPixel(photo.width ~/ 2, 5).a, 0);
  });

  testWidgets(
      'Manage Photo can readjust a saved signature and keep the original',
      (tester) async {
    final root = Directory.systemTemp.createTempSync('lotus-signature-edit-');
    addTearDown(() => root.deleteSync(recursive: true));
    final original = File('${root.path}/signature.png')
      ..writeAsBytesSync(_sample(240, 80));
    final logic = BasicInfoLogic(supportDirectory: () async => root);
    addTearDown(logic.dispose);
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      body: ProfessionalPhotoUploadSystem(
        title: 'Authorized Signatory',
        subtitle: 'Signature',
        icon: Icons.edit,
        isSignature: true,
        defaultShape: 'square',
        isInitiallyLocked: false,
        heroTag: 'sample-signature',
        initialImagePath: original.path,
        onImageSaved: (file, shape) async {
          await logic.updateSignature(file, shape);
          return logic.signatureFile.value;
        },
      ),
    )));
    await tester.tap(find.text('Manage Photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adjust signature'));
    await tester.pump();
    await _until(tester, () => _frame.evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    await tester.drag(_frame, const Offset(120, 0));
    await tester.pump();
    await tester.tap(find.text('Use signature'));
    await _until(
        tester,
        () =>
            logic.signatureFile.value != null &&
            find.byType(CircularProgressIndicator).evaluate().isEmpty &&
            find.byType(ShopImageCropDialog).evaluate().isEmpty);
    await tester.pumpAndSettle();
    final saved = logic.signatureFile.value!;
    expect(saved.path, isNot(original.path));
    expect(original.existsSync(), isTrue);
    final output = img.decodePng(saved.readAsBytesSync())!;
    expect(output.getPixel(output.width ~/ 2 + 12, output.height ~/ 2).r, 255);
    expect(output.getPixel(5, output.height ~/ 2).a, 0);
    expect(find.text('Manage Photo'), findsOneWidget);
    var decoded = false;
    precacheImage(FileImage(saved), tester.element(find.text('Manage Photo')))
        .then((_) => decoded = true);
    await _until(tester, () => decoded);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });

  testWidgets('Circle logo preview exports rotation and transparent corners',
      (tester) async {
    ShopImageResult? result;
    await _open(tester, _sample(96, 96),
        signature: false, done: (r) => result = r);
    await tester.tap(find.text('Rotate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use logo'));
    await _until(tester, () => result != null);
    await tester.pumpAndSettle();
    expect(result!.shape, 'circle');
    final photo = img.decodePng(result!.bytes)!;
    expect(photo.width, photo.height);
    expect(photo.getPixel(1, 1).a, 0);
    expect(photo.getPixel(photo.width ~/ 2, photo.height ~/ 4).r, 255);
    expect(photo.getPixel(photo.width ~/ 2, photo.height * 3 ~/ 4).b, 255);
  });

  testWidgets(
      'Compact editor allows changing the frame and cancelling without saving',
      (tester) async {
    bool cancelled = false;
    await _open(tester, _sample(240, 120),
        size: const Size(360, 500),
        signature: true,
        done: (r) => cancelled = r == null);
    await tester.tap(find.text('Square'));
    await tester.pumpAndSettle();
    expect(tester.getSize(_frame).aspectRatio, closeTo(1, .01));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(cancelled, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Unreadable upload cannot be saved', (tester) async {
    await _open(tester, Uint8List(6),
        signature: false, invalid: true, done: (r) => expect(r, isNull));
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });

  test('Saved files survive a replacement, repeated upload and failed edit',
      () async {
    final root = await Directory.systemTemp.createTemp('lotus-crop-test-');
    addTearDown(() => root.delete(recursive: true));
    final logic = BasicInfoLogic(supportDirectory: () async => root);
    addTearDown(logic.dispose);
    final upload = File('${root.path}/sample.png');
    final first = _sample(60, 40);
    await upload.writeAsBytes(first);
    await logic.updateLogo(upload, 'circle');
    final oldFile = logic.logoFile.value!;
    await upload.writeAsBytes(_sample(80, 40));
    await logic.updateLogo(upload, 'square');
    final newFile = logic.logoFile.value!;
    await logic.updateLogo(upload, 'square');
    expect(logic.logoFile.value!.path, newFile.path);
    expect(await oldFile.readAsBytes(), first);
    await upload.delete();
    await expectLater(logic.updateLogo(upload, 'circle'),
        throwsA(isA<FileSystemException>()));
    expect(logic.logoFile.value!.path, newFile.path);
    expect(logic.logoShape.value, 'square');
    expect(await newFile.exists(), isTrue);
  });
}
