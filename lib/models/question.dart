import 'package:isar/isar.dart';

part 'question.g.dart'; // Isko auto-generate karne ke liye build_runner chalana hoga

@collection
class Question {
  Id id = Isar.autoIncrement;

  @Index(type: IndexType.value)
  late String moduleName; 

  late String questionText;
  
  late List<String> options; 
  
  late int correctIndex; 
  
  late String explanationJson; 

  // ==========================================
  // REAL-TIME TRACKING FIELDS (Naya Addition)
  // ==========================================
  
  // 1. Vault/Bookmark feature ke liye
  bool isBookmarked = false;

  // 2. Analytics / Performance track karne ke liye
  int timesAttempted = 0;
  int timesCorrect = 0;
  int timesIncorrect = 0;

  // 3. Daily Stats ke liye
  DateTime? lastAttemptDate;
}