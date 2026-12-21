import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../theme/lotus_theme.dart';
import '../../theme/lotus_tokens.dart';

class BootstrapFailureApp extends StatelessWidget {
  final String errorMessage;
  final Future<void> Function()? onRetry;

  const BootstrapFailureApp({
    super.key,
    required this.errorMessage,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: LotusTheme.document,
      home: BootstrapFailureScreen(
        errorMessage: errorMessage,
        onRetry: onRetry,
      ),
    );
  }
}

class BootstrapFailureScreen extends StatefulWidget {
  final String errorMessage;
  final Future<void> Function()? onRetry;

  const BootstrapFailureScreen({
    super.key,
    required this.errorMessage,
    this.onRetry,
  });

  @override
  State<BootstrapFailureScreen> createState() => _BootstrapFailureScreenState();
}

class _BootstrapFailureScreenState extends State<BootstrapFailureScreen> {
  bool _retrying = false;

  Future<void> _retry() async {
    final retry = widget.onRetry;
    if (_retrying || retry == null) return;
    setState(() => _retrying = true);
    try {
      await retry();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F5),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: EdgeInsets.all(
                    LotusLayout.inset(MediaQuery.sizeOf(context).width)),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: LotusLayout.cardRadius,
                    border: Border.all(color: const Color(0xFFD9DDE3)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x12101827),
                        blurRadius: 20,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(
                        LotusLayout.inset(MediaQuery.sizeOf(context).width)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConfig.appName,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: const Color(0xFF101827),
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Application startup needs attention.',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: const Color(0xFF101827),
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.errorMessage,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: const Color(0xFF172435),
                                    height: 1.5,
                                  ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          widget.errorMessage.contains('already open')
                              ? 'Switch to the Lotus ERP window that is already running.'
                              : widget.onRetry != null
                                  ? 'Connect the same data drive, then select Retry.'
                                  : 'Check local database access and application settings before relaunching.',
                          style: const TextStyle(
                            color: Color(0xFF596575),
                            height: 1.4,
                          ),
                        ),
                        if (widget.onRetry != null) ...[
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: _retrying ? null : _retry,
                            icon: _retrying
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : const Icon(Icons.refresh),
                            label:
                                Text(_retrying ? 'Checking drive…' : 'Retry'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
