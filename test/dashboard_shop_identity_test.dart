import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:lotus_erp/features/dashboard/shop_identity/presentation/shop_identity_logo.dart';
import 'package:lotus_erp/models/setting/shop_setup/shop_profile_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/events/shop_identity_updates.dart';
import 'package:lotus_erp/features/dashboard/shop_identity/application/shop_identity_controller.dart';
import 'package:lotus_erp/features/dashboard/shop_identity/data/shop_identity_repository.dart';
import 'package:lotus_erp/features/dashboard/shop_identity/domain/shop_identity.dart';
import 'package:lotus_erp/features/dashboard/shop_identity/presentation/shop_identity_card.dart';

void main() {
  group('ShopIdentityRepository', () {
    test('maps the complete persisted Shop Setup identity', () async {
      final repository = ShopIdentityRepository(
        payloadLoader: () async => {
          'basic_info': {
            'brand_display_name': 'Anjali Jewellers',
            'display_name': 'Anjali Jewellery House',
            'owner_name': 'Mohit Soni',
            'shop_phone': '9876543210',
            'business_email': 'hello@anjali.example',
            'logo_path': r'D:\\shop_identity\\official_logo.png',
            'logo_shape': 'square',
          },
          'address': {'city': 'Patna', 'state': 'Bihar'},
          'tax_compliance': {
            'gstin': '10ABCDE1234F1Z5',
            'bis_license_no': 'BIS-1234',
          },
          'branding_social': {'website': 'anjali.example'},
        },
      );

      final identity = await repository.load();

      expect(identity.status, ShopIdentityStatus.configured);
      expect(identity.displayName, 'Anjali Jewellers');
      expect(identity.ownerName, 'Mohit Soni');
      expect(identity.formattedLocation, 'Patna, Bihar');
      expect(identity.mobile, '9876543210');
      expect(identity.email, 'hello@anjali.example');
      expect(identity.website, 'anjali.example');
      expect(identity.gstin, '10ABCDE1234F1Z5');
      expect(identity.bisLicense, 'BIS-1234');
      expect(identity.logoPath, r'D:\\shop_identity\\official_logo.png');
      expect(identity.logoShape, 'square');
    });

    test('registration fills an empty shop card only for an active owner',
        () async {
      final owner = <String, dynamic>{
        'role': 'OWNER',
        'isActive': true,
        'registrationCompanyName': 'Test Jewels',
        'name': 'Shop Owner',
        'mobile': '9000000001',
        'username': 'owner@example.test',
      };
      final repository = ShopIdentityRepository(
          payloadLoader: () async => null, ownerLoader: () async => owner);
      final identity = await repository.load();
      expect(identity.isConfigured, isTrue);
      expect(identity.displayName, 'Test Jewels');
      expect(identity.ownerName, 'Shop Owner');
      expect(identity.gstin, isEmpty);
      owner['isActive'] = false;
      expect((await repository.load()).isConfigured, isFalse);
    });
    test('returns an explicit not-configured state without master data',
        () async {
      final identity = await ShopIdentityRepository(
        payloadLoader: () async => null,
      ).load();

      expect(identity.status, ShopIdentityStatus.notConfigured);
      expect(identity.displayName, isEmpty);
    });
  });

  test('reloads automatically after a committed Shop Setup update', () async {
    var currentName = 'First Name';
    final controller = ShopIdentityController(
      _FakeShopIdentityReader(() async => ShopIdentity(
            status: ShopIdentityStatus.configured,
            displayName: currentName,
            ownerName: '',
            city: '',
            state: '',
            mobile: '',
            email: '',
            website: '',
            gstin: '',
            bisLicense: '',
            logoPath: null,
            logoShape: 'circle',
          )),
    );
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.identity.displayName, 'First Name');

    currentName = 'Updated Name';
    ShopIdentityUpdates.instance.publish();
    await _settle();

    expect(controller.identity.displayName, 'Updated Name');
  });

  testWidgets(
      'saved logo fills the desktop card and follows committed shape changes',
      (tester) async {
    final directory =
        Directory.systemTemp.createTempSync('lotus-dashboard-logo-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final file = File('${directory.path}/brand.png')
      ..writeAsBytesSync(img.encodePng(img.fill(
          img.Image(width: 220, height: 220),
          color: img.ColorRgb8(20, 60, 100))));
    var profile = ShopProfileModel(
      displayName: 'ANJALI JEWELLERS',
      ownerName: 'SONE LAL',
      logoPath: file.path,
      logoShape: 'square',
    );
    final reader = ShopIdentityRepository(
        payloadLoader: () async => {
              'basic_info': profile.toJson(),
              'address': {'city': 'PATNA', 'state': 'BIHAR'},
            });
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Center(
      child: SizedBox(
          width: 462, height: 168, child: ShopIdentityCard(reader: reader)),
    ))));
    await tester.pump();
    final logo = find.byType(ShopIdentityLogo);
    final image = find.descendant(of: logo, matching: find.byType(Image));
    bool decoded = false;
    precacheImage(FileImage(file), tester.element(logo))
        .then((_) => decoded = true);
    for (var i = 0; i < 100 && !decoded; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();
    }
    expect(decoded, isTrue);
    expect(find.byType(RawImage), findsOneWidget);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(tester.widget<Image>(image).fit, BoxFit.contain);
    expect(tester.getSize(logo), const Size.square(136));
    expect(tester.getSize(image).width, greaterThan(130));
    expect(tester.widget<Text>(find.text(profile.displayName)).style!.color,
        const Color(0xFF17365D));
    BoxDecoration frame() {
      final container = tester.widget<Container>(
          find.descendant(of: logo, matching: find.byType(Container)));
      expect(container.clipBehavior, Clip.antiAlias);
      return container.decoration! as BoxDecoration;
    }

    expect(frame().shape, BoxShape.rectangle);
    expect(frame().borderRadius, isNull);
    profile = profile.copyWith(logoShape: 'circle');
    ShopIdentityUpdates.instance.publish();
    await tester.pumpAndSettle();
    expect(frame().shape, BoxShape.circle);
    expect(tester.getSize(logo), const Size.square(136));
    expect(tester.takeException(), isNull);
  });

  testWidgets('logo and long names fit small cards and larger text',
      (tester) async {
    final reader = ShopIdentityRepository(
        payloadLoader: () async => {
              'basic_info': {
                'display_name':
                    'The Long Jewellery Store and Diamond Collection',
                'owner_name': 'Owner',
                'logo_shape': 'square'
              },
              'address': {'city': 'Patna', 'state': 'Bihar'},
            });
    for (final width in [240.0, 280.0, 306.0, 360.0, 462.0]) {
      for (final scale in [1.0, 1.5]) {
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child:
              SizedBox(width: width, child: ShopIdentityCard(reader: reader)),
        ))));
        await tester.pumpAndSettle();
        final logo = find.byType(ShopIdentityLogo);
        expect(tester.getSize(logo).width, greaterThanOrEqualTo(88));
        expect(
            tester
                .getRect(logo)
                .overlaps(tester.getRect(find.text('View Details'))),
            isFalse);
        expect(tester.takeException(), isNull,
            reason: 'Card width $width at scale $scale');
      }
    }
  });

  testWidgets('renders a compact card, fallback logo and expandable details',
      (tester) async {
    const identity = ShopIdentity(
      status: ShopIdentityStatus.configured,
      displayName: 'Anjali Jewellers',
      ownerName: 'Mohit Soni',
      city: 'Patna',
      state: 'Bihar',
      mobile: '9876543210',
      email: 'hello@anjali.example',
      website: '',
      gstin: '',
      bisLicense: '',
      logoPath: null,
      logoShape: 'circle',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: ShopIdentityCard(
              reader: _FakeShopIdentityReader(() async => identity),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Anjali Jewellers'), findsOneWidget);
    expect(find.text('AJ'), findsOneWidget);
    expect(find.text('Patna, Bihar'), findsOneWidget);
    expect(find.text('9876543210'), findsNothing);

    await tester.tap(find.text('View Details'));
    await tester.pumpAndSettle();

    expect(find.text('9876543210'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _settle() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

class _FakeShopIdentityReader implements ShopIdentityReader {
  _FakeShopIdentityReader(this._loader);

  final Future<ShopIdentity> Function() _loader;

  @override
  Future<ShopIdentity> load() => _loader();
}
