import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import '../models/question.dart';

class DatabaseHelper {
  static late Isar isar;

  // ==========================================
  // 1. DATABASE INITIALIZATION
  // ==========================================
  static Future<void> initialize() async {
    final dir = await getApplicationDocumentsDirectory();
    
    if (Isar.instanceNames.isNotEmpty) {
      isar = Isar.getInstance()!;
    } else {
      isar = await Isar.open(
        [QuestionSchema],
        directory: dir.path,
      );
    }
    
    // IMPORTANT FIX: Ab DB baar-bar clear nahi hoga, varna aapke bookmarks aur score gayab ho jayenge!
    // Database tabhi JSON se load hoga jab wo poora khali ho (First Install)
    final count = await isar.questions.count();
    
    if (count == 0) {
      debugPrint("Database khali hai. Setting up fresh 1588+ MCQs... ⏳");
      
      final List<String> jsonFiles = [
        'assets/data/nimi_questions.json',
        'assets/data/yct_questions.json',
        'assets/data/iti_copa.json', 
        'assets/data/pyqs-iti_to-2016_shift-1.json', 
      ];

      for (var file in jsonFiles) {
        await _loadQuestionsFromFile(file);
      }
      debugPrint("Database initialization complete! 🚀");
    } else {
      debugPrint("Database already loaded with $count MCQs. JSON load skipped. ✅");
    }
  }

  // ==========================================
  // 2. GENERIC FILE LOADER
  // ==========================================
  static Future<void> _loadQuestionsFromFile(String path) async {
    try {
      final String response = await rootBundle.loadString(path);
      final List<dynamic> data = jsonDecode(response);

      List<Question> questionsToInsert = data.map((item) {
        return Question()
          ..moduleName = item['moduleName'] ?? "Unknown Module"
          ..questionText = item['questionText'] ?? "No text"
          ..options = List<String>.from(item['options'] ?? [])
          ..correctIndex = item['correctIndex'] ?? 0
          ..explanationJson = jsonEncode(item['explanation'] ?? {})
          ..isBookmarked = false
          ..timesAttempted = 0
          ..timesCorrect = 0
          ..timesIncorrect = 0;
      }).toList();

      await isar.writeTxn(() async {
        await isar.questions.putAll(questionsToInsert);
      });

      debugPrint("Success: $path loaded (${questionsToInsert.length} MCQs)");
    } on FlutterError catch (e) {
      debugPrint("Asset Error: File $path nahi mili. Check path! ❌ - $e");
    } catch (e) {
      debugPrint("Decoding Error in $path: $e ❌");
    }
  }

  // ==========================================
  // 3. READ / FETCH OPERATIONS
  // ==========================================
  
  static Future<List<Question>> getQuestionsByModule(String module) async {
    return await isar.questions
        .filter()
        .moduleNameContains(module, caseSensitive: false)
        .findAll();
  }

  // NAYA: Sirf Bookmarked questions Vault ke liye nikalna
  static Future<List<Question>> getSavedQuestions() async {
    return await isar.questions
        .filter()
        .isBookmarkedEqualTo(true)
        .findAll();
  }

  // ==========================================
  // 4. WRITE / UPDATE OPERATIONS (UI SE CONNECT HOGA)
  // ==========================================

  // Bookmark On/Off karna
  static Future<void> toggleBookmark(int questionId) async {
    await isar.writeTxn(() async {
      final q = await isar.questions.get(questionId);
      if (q != null) {
        q.isBookmarked = !q.isBookmarked;
        await isar.questions.put(q);
      }
    });
  }

  // QuizScreen me test submit hone ke baad Score save karna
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
  // 5. ANALYTICS ENGINE (Magic for HomeScreen)
  // ==========================================
  static Future<Map<String, dynamic>> getPerformanceAnalytics() async {
    // Sirf un questions ko uthao jo user ne kam se kam ek baar try kiye hain
    final allAttempted = await isar.questions.filter().timesAttemptedGreaterThan(0).findAll();
    
    int totalAttempted = 0;
    int totalCorrect = 0;
    int totalIncorrect = 0;
    
    // Module-wise calculation weak areas dhoondhne ke liye
    Map<String, Map<String, int>> moduleStats = {};

    for (var q in allAttempted) {
      totalAttempted += q.timesAttempted;
      totalCorrect += q.timesCorrect;
      totalIncorrect += q.timesIncorrect;

      // Module wise data store karo
      if (!moduleStats.containsKey(q.moduleName)) {
        moduleStats[q.moduleName] = {'attempted': 0, 'incorrect': 0};
      }
      moduleStats[q.moduleName]!['attempted'] = (moduleStats[q.moduleName]!['attempted']! + q.timesAttempted);
      moduleStats[q.moduleName]!['incorrect'] = (moduleStats[q.moduleName]!['incorrect']! + q.timesIncorrect);
    }

    // Weak Topics dhoondho (Jiski accuracy 60% se kam ho ya incorrect zyada hon)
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

    // Sabse zyada galat hone wale topics ko top par rakho
    weakTopics.sort((a, b) => b['incorrectCount'].compareTo(a['incorrectCount']));

    return {
      'totalAttempted': totalAttempted,
      'totalCorrect': totalCorrect,
      'totalIncorrect': totalIncorrect,
      'weakTopics': weakTopics.take(3).toList(), // Sirf Top 3 weak areas return karega
    };
  }
}