import 'package:flutter/material.dart';

import 'package:lotus_erp/features/authentication/application/auth_session_controller.dart';

import '../../theme/dashboard/app/uv.dart';

class AuthGateScreen extends StatelessWidget {
  const AuthGateScreen({super.key, required this.session});

  final AuthSessionController session;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        // The gate can rebuild while the router switches to dashboard or login.
        if (session.status != AuthSessionStatus.unavailable) {
          return const Scaffold(
            backgroundColor: Color(0xff101e30),
            body: Center(
              child: CircularProgressIndicator(color: Color(0xffefc675)),
            ),
          );
        }
        return Scaffold(
          backgroundColor: UV.colors.bgPrimary,
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 40),
                    const SizedBox(height: 16),
                    Text('Sign-in unavailable', style: UV.styles.h2),
                    const SizedBox(height: 8),
                    Text(
                      session.message,
                      textAlign: TextAlign.center,
                      style: UV.styles.body,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: session.retry,
                      child: const Text('Retry'),
                    ),
                    TextButton(
                      onPressed: session.signOut,
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
