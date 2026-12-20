import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/feedback/app_feedback.dart';
import '../../database/local_database/shop_database_helper.dart';
import 'package:lotus_erp/features/authentication/application/auth_service.dart';
import 'package:lotus_erp/features/authentication/application/auth_session_controller.dart';
import 'package:lotus_erp/features/authentication/application/company_google_enrollment.dart';
import 'widgets/auth_brand_panel.dart';
import 'widgets/company_creation_panel.dart';
import 'widgets/company_registration_input.dart';
import 'widgets/luxury_auth_background.dart';
import 'widgets/luxury_auth_palette.dart';
import 'widgets/luxury_sign_in_panel.dart';
import 'widgets/password_recovery_panel.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _session = AuthSessionController.instance;
  final _authService = AuthService();
  final _companyEnrollment = CompanyGoogleEnrollment();
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();

  bool _showCompanyCreation = false;
  bool _showPasswordRecovery = false;
  bool _isLoading = false;
  bool _isPasswordVisible = false;
  bool _canCreateOwner = false;
  bool _registrationChecked = false;
  bool _hasCompanyProfile = false;
  bool _registrationCheckFailed = false;
  String? _companyConnectionStatus;

  @override
  void initState() {
    super.initState();
    _loadRegistrationAvailability();
  }

  Future<void> _loadRegistrationAvailability() async {
    try {
      final canCreateOwner = !await _authService.hasOwnerAccount();
      final hasCompanyProfile = !canCreateOwner &&
          await ShopDatabaseHelper().firstPersistedTenantId() != null;
      if (mounted) {
        setState(() {
          _canCreateOwner = canCreateOwner;
          _hasCompanyProfile = hasCompanyProfile;
          _registrationChecked = true;
          _registrationCheckFailed = false;
        });
      }
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _canCreateOwner = false;
        _registrationCheckFailed = true;
        _companyConnectionStatus = error.message;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _canCreateOwner = false;
          _registrationCheckFailed = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: LuxuryAuthPalette.navy,
        body: LayoutBuilder(
          builder: (context, viewport) {
            final width = math.min(
              1260.0,
              math.max(0.0, viewport.maxWidth - 48),
            );
            final compact = width < 880;
            final height = compact
                ? 920.0
                : math.min(706.0, math.max(660.0, viewport.maxHeight - 64));
            return Stack(
              children: [
                const Positioned.fill(child: LuxuryAuthBackground()),
                SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: viewport.maxHeight),
                    child: Center(
                      child: Container(
                        width: width,
                        height: height,
                        margin: const EdgeInsets.symmetric(vertical: 24),
                        decoration: BoxDecoration(
                          color: LuxuryAuthPalette.navy,
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(
                              color: LuxuryAuthPalette.gold, width: 1.5),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xCC000717),
                              blurRadius: 48,
                              offset: Offset(0, 24),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(30),
                          child: compact
                              ? Column(
                                  children: [
                                    const SizedBox(
                                      height: 225,
                                      child: AuthBrandPanel(),
                                    ),
                                    Expanded(child: _animatedRightPanel()),
                                  ],
                                )
                              : Row(
                                  children: [
                                    const Expanded(
                                      flex: 41,
                                      child: AuthBrandPanel(),
                                    ),
                                    Expanded(
                                        flex: 59, child: _animatedRightPanel()),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );

  Widget _animatedRightPanel() => AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(.04, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey(_showPasswordRecovery
              ? 'recovery'
              : _showCompanyCreation
                  ? 'company'
                  : 'login'),
          child: _rightPanel(),
        ),
      );

  Widget _rightPanel() {
    if (_showPasswordRecovery) {
      return PasswordRecoveryPanel(
        authService: _authService,
        onBackToSignIn: () => setState(() {
          _password.clear();
          _isPasswordVisible = false;
          _showPasswordRecovery = false;
        }),
      );
    }
    if (_showCompanyCreation) {
      return CompanyCreationPanel(
        isLoading: _isLoading,
        onSubmit: _handleRegister,
        onVerifyEmail: _companyEnrollment.verifyEmail,
        onCancelVerification: _companyEnrollment.cancelVerification,
        onEmailChanged: _companyEnrollment.invalidateEmail,
        onBackToSignIn: _leaveCompanyCreation,
      );
    }
    return LuxurySignInPanel(
      formKey: _formKey,
      usernameController: _username,
      passwordController: _password,
      isLoading: _isLoading,
      passwordVisible: _isPasswordVisible,
      onTogglePassword: _togglePassword,
      onForgotPassword: () => setState(() => _showPasswordRecovery = true),
      onSignIn: _handleLogin,
      onCreateCompany: _registrationChecked && _canCreateOwner
          ? () => setState(() => _showCompanyCreation = true)
          : null,
      companyStatus: _companyConnectionStatus ??
          (_registrationChecked && !_canCreateOwner
              ? (_hasCompanyProfile
                  ? 'Current company account is ready. Sign in to continue.'
                  : 'Owner account created. Sign in to finish company setup.')
              : null),
      onRetryStatus:
          _registrationCheckFailed ? _loadRegistrationAvailability : null,
    );
  }

  void _togglePassword() =>
      setState(() => _isPasswordVisible = !_isPasswordVisible);

  Future<void> _handleLogin() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final result = await _session.loginUser(
      username: _username.text,
      password: _password.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (result.isSuccess) return;
    AppFeedback.show(
      context,
      type: AppFeedbackType.error,
      message: result.message,
    );
  }

  Future<CompanySubmissionStatus> _handleRegister(
      CompanyRegistrationInput input) async {
    setState(() => _isLoading = true);
    try {
      final result = await _companyEnrollment.createVerifiedCompany(
        email: input.email,
        password: input.password,
        ownerName: input.ownerName,
        mobile: input.mobile,
        companyName: input.companyName,
      );
      if (!mounted) return CompanySubmissionStatus.failed;
      if (!result.accountCreated) {
        AppFeedback.show(
          context,
          type: AppFeedbackType.error,
          message: result.message,
        );
        return CompanySubmissionStatus.failed;
      }
      _username.text = input.email;
      _password.clear();
      setState(() {
        _canCreateOwner = false;
        _hasCompanyProfile = false;
        _registrationChecked = true;
        _companyConnectionStatus = result.message;
      });
      if (!mounted) return CompanySubmissionStatus.created;
      setState(() {
        _showCompanyCreation = false;
        _companyConnectionStatus = result.message;
      });
      return CompanySubmissionStatus.created;
    } catch (error) {
      if (!mounted) return CompanySubmissionStatus.failed;
      AppFeedback.show(
        context,
        type: AppFeedbackType.error,
        message: error.toString().replaceFirst('Bad state: ', ''),
      );
      return _companyEnrollment.hasVerifiedEmail
          ? CompanySubmissionStatus.failed
          : CompanySubmissionStatus.verificationExpired;
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _leaveCompanyCreation() async {
    setState(() => _isLoading = true);
    try {
      await _companyEnrollment.abandonVerification();
    } catch (_) {
      // The account remains uncreated even if Google token cleanup fails.
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _showCompanyCreation = false;
        });
      }
    }
  }
}
