import 'package:flutter/material.dart';

/// No company data is shown until startup and owner checks complete.
class StartupProgressApp extends StatelessWidget {
  const StartupProgressApp({super.key, required this.restart});
  final bool restart;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Lotus ERP',
        home: Scaffold(
          backgroundColor: const Color(0xff101e30),
          body: Center(
              child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Lotus ERP',
                  style: TextStyle(
                      color: Color(0xffefc675),
                      fontSize: 30,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              const SizedBox(
                  width: 280,
                  child: LinearProgressIndicator(
                      color: Color(0xffefc675),
                      backgroundColor: Color(0xff334257))),
              const SizedBox(height: 16),
              Text(
                  restart
                      ? 'Checking company records after restart. Please keep this window open.'
                      : 'Opening your company workspace…',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white)),
            ]),
          )),
        ),
      );
}
