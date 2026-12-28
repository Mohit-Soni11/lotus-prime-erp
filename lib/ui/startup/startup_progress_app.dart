import 'package:flutter/material.dart';

/// Only shown when reopening Lotus ERP to finish a restore.
class RestoreRestartApp extends StatelessWidget {
  const RestoreRestartApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Lotus ERP',
        home: Scaffold(
          backgroundColor: Color(0xff101e30),
          body: Center(
              child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Lotus ERP',
                  style: TextStyle(
                      color: Color(0xffefc675),
                      fontSize: 30,
                      fontWeight: FontWeight.bold)),
              SizedBox(height: 24),
              SizedBox(
                  width: 280,
                  child: LinearProgressIndicator(
                      color: Color(0xffefc675),
                      backgroundColor: Color(0xff334257))),
              SizedBox(height: 16),
              Text(
                  'Checking company records after restart. Please keep this window open.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white)),
            ]),
          )),
        ),
      );
}
