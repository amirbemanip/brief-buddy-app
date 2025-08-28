import 'dart:convert';
import 'dart:typed_data';
import 'package:brief_buddy/auth_gate.dart';
import 'package:brief_buddy/letter_detail_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

// کلید API شما به صورت امن از اینجا خوانده می‌شود
const String GEMINI_API_KEY = String.fromEnvironment('GEMINI_API_KEY');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const BriefBuddyApp());
}

class BriefBuddyApp extends StatelessWidget {
  const BriefBuddyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: AuthGate(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isProcessing = false;

  Future<Map<String, dynamic>> _analyzeTextWithGemini(String text) async {
    if (GEMINI_API_KEY.isEmpty) {
      print('کلید API برای Gemini تنظیم نشده است!');
      return {'error': 'API Key is not configured.'};
    }

    final model = GenerativeModel(model: 'gemini-pro', apiKey: GEMINI_API_KEY);
    final prompt =
        'Analyze the following text from a German letter. Extract these details in JSON format: "sender" (who sent the letter), "category" (e.g., "Bank", "Insurance", "Government", "Invoice", "Personal"), and "deadline" (any specific date in YYYY-MM-DD format). If a field is not found, use "N/A". Text: "$text"';
    
    try {
      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      final jsonString = response.text!.replaceAll('```json', '').replaceAll('```', '').trim();
      return jsonDecode(jsonString);
    } catch(e) {
      print('خطا در تحلیل متن با Gemini: $e');
      return {'error': 'Failed to analyze text.'};
    }
  }

  Future<void> _scanAndSaveLetter() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.camera);

    if (image == null) {
      setState(() => _isProcessing = false);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isProcessing = false);
      return;
    }

    try {
      final textRecognizer = TextRecognizer();
      final RecognizedText recognizedText = await textRecognizer.processImage(InputImage.fromFilePath(image.path));
      final String extractedText = recognizedText.text;
      textRecognizer.close();

      final analysisResult = await _analyzeTextWithGemini(extractedText);

      final Uint8List imageBytes = await image.readAsBytes();
      final String base64Image = base64Encode(imageBytes);

      await FirebaseFirestore.instance.collection('letters').add({
        'userId': user.uid,
        'imageBase64': base64Image,
        'extractedText': extractedText,
        'uploadedAt': FieldValue.serverTimestamp(),
        'title': analysisResult['sender'] ?? 'نامه جدید',
        'category': analysisResult['category'] ?? 'نامشخص',
        'deadline': analysisResult['deadline'] ?? 'N/A',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('نامه با موفقیت تحلیل و ذخیره شد!')),
        );
      }
    } catch (e) {
      print('خطا: $e');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('نامه‌های من'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('letters')
            .where('userId', isEqualTo: user!.uid)
            .orderBy('uploadedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('هنوز نامه‌ای اسکن نکرده‌اید.'));
          }
          final letters = snapshot.data!.docs;
          return ListView.builder(
            itemCount: letters.length,
            itemBuilder: (context, index) {
              final letter = letters[index];
              final data = letter.data() as Map<String, dynamic>;
              final deadline = data['deadline'] ?? 'N/A';
              return Card(
                color: deadline != 'N/A' ? Colors.orange[50] : null,
                margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: ListTile(
                  leading: Image.memory(
                    base64Decode(data['imageBase64']),
                    width: 50, height: 50, fit: BoxFit.cover,
                  ),
                  title: Text(data['title'] ?? 'بدون عنوان'),
                  subtitle: Text('دسته: ${data['category'] ?? ''} - مهلت: $deadline'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => LetterDetailScreen(
                          letterData: data,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _scanAndSaveLetter,
        child: _isProcessing
            ? const CircularProgressIndicator(color: Colors.white)
            : const Icon(Icons.camera_alt),
      ),
    );
  }
}