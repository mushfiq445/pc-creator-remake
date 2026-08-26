import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

/// Wraps the Gemini API (gemini-flash-latest) to auto-generate
/// short, elegant marketing descriptions for jewelry products.
///
/// The API key is loaded from .env via flutter_dotenv - it is NEVER
/// hardcoded here. Make sure main.dart calls `await dotenv.load()` before
/// this service is used, and that GEMINI_API_KEY is set in your .env file.
class GeminiService {
  GenerativeModel? _model;

  GenerativeModel _getModel() {
    if (_model != null) return _model!;

    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null ||
        apiKey.isEmpty ||
        apiKey == 'paste_your_gemini_api_key_here') {
      throw Exception('GEMINI_API_KEY is missing. Add it to your .env file.');
    }

    _model = GenerativeModel(
      model: 'gemini-flash-latest', // auto-updating alias - always points to
      // Google's newest Flash model, so the app never needs a code change
      // when they release a new generation (unlike a pinned version string,
      // which will eventually get shut down like gemini-1.5-flash did).
      apiKey: apiKey,
      // A system instruction (rather than folding the same rules into
      // every prompt) keeps the persona/voice fixed and consistent across
      // calls, and keeps the per-call prompt focused on just the product
      // details that actually change.
      systemInstruction: Content.system(
        'তুমি "NAZAH" নামের একটি হস্তনির্মিত গহনার ব্র্যান্ডের একজন সৃজনশীল বাংলা '
        'কপিরাইটার ও কবি। তোমার কাজ হলো প্রতিটি গহনার জন্য কাব্যিক, ভাবগম্ভীর ও '
        'উষ্ণ বর্ণনা লেখা - যেন প্রতিটি লাইন কবিতার মতো শোনায়, কিন্তু অর্থ স্পষ্ট ও '
        'পণ্যকেন্দ্রিক থাকে।\n\n'
        'কঠোর নিয়মাবলী:\n'
        '- সবসময় শুদ্ধ, প্রমিত বাংলায় লিখবে - বানান ভুল একদম চলবে না।\n'
        '- বাক্য গঠন ব্যাকরণগতভাবে সঠিক হতে হবে; বাংলা ও ইংরেজি মিশ্রণ (বাংলিশ) করা যাবে না।\n'
        '- ২-৩টি ছোট, কাব্যিক বাক্য লিখবে, সর্বোচ্চ ৪৫টি শব্দের মধ্যে।\n'
        '- হ্যাশট্যাগ, ইমোজি, মার্কডাউন বা ইংরেজি শব্দ ব্যবহার করবে না।\n'
        '- পণ্যের নাম বর্ণনায় একবারের বেশি পুনরাবৃত্তি করবে না।\n'
        '- শুধু চূড়ান্ত বর্ণনাটি ফেরত দেবে, অন্য কোনো ভূমিকা, ব্যাখ্যা বা উদ্ধৃতি চিহ্ন ছাড়া।',
      ),
    );
    return _model!;
  }

  /// Generates a poetic, grammatically-correct Bangla product description
  /// based on the product's name and category. Throws on network/API
  /// errors so the UI can show a snackbar - it never silently returns
  /// garbage.
  Future<String> generateDescription({
    required String productName,
    required String category,
  }) async {
    final model = _getModel();

    final prompt = '''
পণ্যের নাম: "$productName"
বিভাগ: "$category"

উপরের গহনাটির জন্য একটি কাব্যিক বাংলা বর্ণনা লেখো।
''';

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text?.trim();
      if (text == null || text.isEmpty) {
        throw Exception('Gemini একটি খালি উত্তর দিয়েছে। আবার চেষ্টা করুন।');
      }
      return text;
    } catch (e) {
      final msg = e.toString();
      // Google's Generative Language API returns this exact message when
      // the request reaches it without a valid API key attached - almost
      // always because the key in .env is missing, a placeholder, expired,
      // or was generated as a restricted/Vertex-AI credential instead of a
      // plain "AI Studio" key. Surface a clear, actionable message instead
      // of the raw OAuth error.
      if (msg.contains('invalid authentication credentials') ||
          msg.contains('OAuth 2 access token')) {
        throw Exception(
          'অবৈধ Gemini API কী। https://aistudio.google.com/app/apikey থেকে '
          'একটি নতুন কী নিয়ে .env ফাইলে GEMINI_API_KEY আপডেট করুন, তারপর অ্যাপ '
          'রিস্টার্ট করুন।',
        );
      }
      rethrow;
    }
  }
}
