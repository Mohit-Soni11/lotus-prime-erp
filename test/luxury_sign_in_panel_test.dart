import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/ui/auth/widgets/luxury_sign_in_panel.dart';

void main() {
  testWidgets('company setup action disappears after owner registration',
      (tester) async {
    final username = TextEditingController();
    final password = TextEditingController();
    addTearDown(username.dispose);
    addTearDown(password.dispose);
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var createCompanyCalls = 0;

    Widget buildPanel(VoidCallback? onCreateCompany) => MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 740,
              height: 706,
              child: LuxurySignInPanel(
                formKey: GlobalKey<FormState>(),
                usernameController: username,
                passwordController: password,
                isLoading: false,
                passwordVisible: false,
                onTogglePassword: () {},
                onForgotPassword: () {},
                onSignIn: () {},
                onCreateCompany: onCreateCompany,
                companyStatus: onCreateCompany == null
                    ? 'Current company account is ready. Sign in to continue.'
                    : null,
              ),
            ),
          ),
        );

    await tester.pumpWidget(
      buildPanel(() => createCompanyCalls++),
    );
    expect(
        find.widgetWithText(OutlinedButton, 'Create Company'), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Create Company'));
    expect(createCompanyCalls, 1);

    await tester.pumpWidget(buildPanel(null));
    expect(find.text('Create Company'), findsNothing);
    expect(find.text('or'), findsNothing);
    expect(find.text('SIGN IN'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Current company account is ready. Sign in to continue.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
