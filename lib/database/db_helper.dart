import 'dart:convert';
import 'dart:io'; 
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart'; 
import 'package:isar/isar.dart'; 
import 'package:path_provider/path_provider.dart';
import '../models/question.dart';

class DatabaseHelper {
  static late Isar isar;

  // ==========================================
  // 1. DATABASE INITIALIZATION (Pro Smart Update System)
  // ==========================================
  static Future<void> initialize() async {
    final dir = await getApplicationDocumentsDirectory();
    
    if (Isar.instanceNames.isNotEmpty) {
      isar = Isar.getInstance()!;
    } else {
      isar = await Isar.open(
        [QuestionSchema],
        directory: dir.path,
        inspector: kDebugMode && !Platform.isWindows, 
      );
    }
    
    final dbCount = await isar.questions.count();
    
    final List<String> jsonFiles = [
      'assets/data/nimi_questions.json',
      'assets/data/iti_copa.json', 
      'assets/data/pyqs-iti_to-2016_shift-1.json', 
    ];

    // Optimization: JSON data ek hi baar read aur parse karenge memory mein
    List<dynamic> allJsonData = [];
    for (var file in jsonFiles) {
      try {
        final String response = await rootBundle.loadString(file);
        allJsonData.addAll(jsonDecode(response));
      } catch (e) {
        debugPrint("❌ File read error ($file): $e");
      }
    }
    
    int totalJsonCount = allJsonData.length;

    // Agar data update hua hai (Count mismatch)
    if (dbCount != totalJsonCount) { 
      debugPrint("🔄 Data Change Detected! DB: $dbCount, JSON: $totalJsonCount. Updating DB securely...");
      
      // CRITICAL FIX: Purane user stats aur bookmarks ko bacha kar rakhna
      final existingQuestions = await isar.questions.where().findAll();
      Map<String, Question> userProgressMap = {};
      for (var q in existingQuestions) {
        // Hum questionText ko key maan kar data save kar rahe hain taaki update hone par progress na ude
        userProgressMap[q.questionText] = q; 
      }

      await isar.writeTxn(() async {
        await isar.questions.clear(); // Purana data clear karein (taaki duplicates na bane)

        List<Question> questionsToInsert = allJsonData.map((item) {
          final String qText = item['questionText'] ?? "No text";
          final Question? oldData = userProgressMap[qText]; // Purana progress dhoondo

          // Naye Explanation format ko safely handle karna
          final expData = item['explanation'] as Map<String, dynamic>? ?? {};
          final safeExplanation = {
            "correct_logic": expData['correct_logic'] ?? "Explanation not available.",
            "additional_info": expData['additional_info'] ?? ""
          };

          return Question()
            ..moduleName = item['moduleName'] ?? "Unknown Module"
            ..questionText = qText
            ..options = List<String>.from(item['options'] ?? [])
            ..correctIndex = item['correctIndex'] ?? 0
            ..explanationJson = jsonEncode(safeExplanation)
            // Restore User Data (Agar purana question mila toh uski progress wapas daal do)
            ..isBookmarked = oldData?.isBookmarked ?? false
            ..timesAttempted = oldData?.timesAttempted ?? 0
            ..timesCorrect = oldData?.timesCorrect ?? 0
            ..timesIncorrect = oldData?.timesIncorrect ?? 0
            ..lastAttemptDate = oldData?.lastAttemptDate;
        }).toList();

        await isar.questions.putAll(questionsToInsert);
      });
      
      final newCount = await isar.questions.count();
      debugPrint("✅ Database Ready! Total MCQs: $newCount. (User Progress Preserved 🛡️)");
    } else {
      debugPrint("⚡ Database is Up-to-date with $dbCount MCQs. Skipping JSON load.");
    }
  }

  // ==========================================
  // 2. READ / FETCH OPERATIONS
  // ==========================================
  static Future<List<Question>> getQuestionsByModule(String module) async {
    return await isar.questions
        .filter()
        .moduleNameContains(module, caseSensitive: false)
        .findAll();
  }

  static Future<List<Question>> getSavedQuestions() async {
    return await isar.questions
        .filter()
        .isBookmarkedEqualTo(true)
        .findAll();
  }

  // ==========================================
  // 3. WRITE / UPDATE OPERATIONS
  // ==========================================
  static Future<void> toggleBookmark(int questionId) async {
    await isar.writeTxn(() async {
      final q = await isar.questions.get(questionId);
      if (q != null) {
        q.isBookmarked = !q.isBookmarked;
        await isar.questions.put(q);
      }
    });
  }

  static Future<void> saveQuestionAttempt(int questionId, bool isCorrect) async {
    await isar.writeTxn(() async {
      final q = await isar.questions.get(questionId);
      if (q != null) {
        q.timesAttempted += 1;
        if (isCorrect) {
          q.timesCorrect += 1;
        } else {
          q.timesIncorrect += 1;
        }
        q.lastAttemptDate = DateTime.now();
        await isar.questions.put(q);
      }
    });
  }

  // ==========================================
  // 4. ANALYTICS ENGINE
  // ==========================================
  static Future<Map<String, dynamic>> getPerformanceAnalytics() async {
    final allAttempted = await isar.questions.filter().timesAttemptedGreaterThan(0).findAll();
    
    double totalAttempted = 0;
    double totalCorrect = 0;
    double totalIncorrect = 0;
    
    Map<String, Map<String, double>> moduleStats = {};

    for (var q in allAttempted) {
      totalAttempted += q.timesAttempted;
      totalCorrect += q.timesCorrect;
      totalIncorrect += q.timesIncorrect;

      if (!moduleStats.containsKey(q.moduleName)) {
        moduleStats[q.moduleName] = {'attempted': 0, 'incorrect': 0};
      }
      moduleStats[q.moduleName]!['attempted'] = (moduleStats[q.moduleName]!['attempted']! + q.timesAttempted);
      moduleStats[q.moduleName]!['incorrect'] = (moduleStats[q.moduleName]!['incorrect']! + q.timesIncorrect);
    }

    List<Map<String, dynamic>> weakTopics = [];
    moduleStats.forEach((module, stats) {
      if (stats['attempted']! > 0) {
        double accuracy = ((stats['attempted']! - stats['incorrect']!) / stats['attempted']!) * 100;
        if (accuracy < 60.0) { 
          weakTopics.add({
            'module': module,
            'accuracy': "${accuracy.toStringAsFixed(1)}%",
            'incorrectCount': stats['incorrect']
          });
        }
      }
    });

    // Sabse jyada galat hone wale topics top par rakhein
    weakTopics.sort((a, b) => b['incorrectCount'].compareTo(a['incorrectCount']));

    return {
      'totalAttempted': totalAttempted.toInt(),
      'totalCorrect': totalCorrect.toInt(),
      'totalIncorrect': totalIncorrect.toInt(),
      'weakTopics': weakTopics.take(3).toList(), // Top 3 weak topics
    };
  }
}