import 'package:flutter/material.dart';

void main() {
  runApp(const BriefBuddyApp());
}

class BriefBuddyApp extends StatelessWidget {
  const BriefBuddyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Removing the debug banner
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Brief Buddy'),
          backgroundColor: Colors.blueGrey[800],
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text(
            'به دستیار نامه‌ها خوش آمدید!',
            style: TextStyle(fontSize: 22),
          ),
        ),
      ),
    );
  }
}