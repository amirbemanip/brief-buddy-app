import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';

class LetterDetailScreen extends StatefulWidget {
  final Map<String, dynamic> letterData;

  const LetterDetailScreen({
    super.key,
    required this.letterData,
  });

  @override
  State<LetterDetailScreen> createState() => _LetterDetailScreenState();
}

class _LetterDetailScreenState extends State<LetterDetailScreen> {
  String _translatedText = '';
  bool _isTranslating = false;
  late final OnDeviceTranslator _onDeviceTranslator;

  @override
  void initState() {
    super.initState();
    _onDeviceTranslator = OnDeviceTranslator(
      sourceLanguage: TranslateLanguage.german,
      targetLanguage: TranslateLanguage.persian,
    );
  }

  @override
  void dispose() {
    _onDeviceTranslator.close();
    super.dispose();
  }

  Future<void> _translateText(String text) async {
    if (text.isEmpty) {
      setState(() => _translatedText = 'هیچ متنی برای ترجمه یافت نشد.');
      return;
    }
    setState(() {
      _isTranslating = true;
      _translatedText = 'در حال دانلود مدل زبان و ترجمه...';
    });
    try {
      final modelManager = OnDeviceTranslatorModelManager();
      if (!await modelManager.isModelDownloaded('fa')) {
        await modelManager.downloadModel('fa');
      }
      if (!await modelManager.isModelDownloaded('de')) {
         await modelManager.downloadModel('de');
      }
      final result = await _onDeviceTranslator.translateText(text);
      setState(() => _translatedText = result);
    } catch (e) {
      setState(() => _translatedText = 'خطا در ترجمه: $e');
    } finally {
      setState(() => _isTranslating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String title = widget.letterData['title'] ?? 'بدون عنوان';
    final String imageBase64 = widget.letterData['imageBase64'];
    final String extractedText = widget.letterData['extractedText'] ?? 'متنی یافت نشد.';
    final String category = widget.letterData['category'] ?? 'نامشخص';
    final String deadline = widget.letterData['deadline'] ?? 'N/A';
    final Uint8List imageBytes = base64Decode(imageBase64);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            color: Colors.blue[50],
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('دسته بندی: $category', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('مهلت: $deadline', style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: deadline != 'N/A' ? Colors.red : Colors.black
                  )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Image.memory(imageBytes),
          const SizedBox(height: 24),
          const Text('متن کامل:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const Divider(),
          SelectableText(extractedText),
          const SizedBox(height: 24),
          const Text('ترجمه به فارسی:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const Divider(),
          ElevatedButton(
            onPressed: _isTranslating ? null : () => _translateText(extractedText),
            child: const Text('ترجمه کن'),
          ),
          const SizedBox(height: 8),
          SelectableText(_translatedText),
        ],
      ),
    );
  }
}