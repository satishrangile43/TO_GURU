import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../database/db_helper.dart';
import '../models/question.dart';

// --- ENUM FOR EXAM QUESTION STATUS ---
enum QuestionStatus {
  notVisited,
  unattempted,
  answered,
  markedForReview,
  answeredAndMarkedForReview
}

class QuizScreen extends StatefulWidget {
  final String moduleName;

  const QuizScreen({super.key, required this.moduleName});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
  List<Question> _questionsList = [];
  bool _isLoading = true;
  bool _isSavingResults = false; // Analytics save karte time loading screen ke liye
  
  // State Flags
  bool _isExamFinished = false;
  bool _isReviewMode = false; 

  int _currentIndex = 0;
  
  // --- REAL EXAM TRACKING LOGIC ---
  late List<int?> _selectedAnswers; 
  late List<QuestionStatus> _questionStatuses; 
  late List<int> _timeSpentPerQuestion; 
  
  Timer? _examTimer;
  Timer? _questionTimer;
  int _totalTimeLeft = 0; 

  // ==========================================
  // GLOSSY LIGHT THEME PALETTE (High Contrast)
  // ==========================================
  static const Color primaryBlue = Color(0xFF2563EB); // Deep Glossy Blue
  static const Color accentBlue = Color(0xFF60A5FA); // Light Blue for gradients
  static const Color glossyGreen = Color(0xFF059669);
  static const Color glossyRed = Color(0xFFDC2626);
  static const Color glossyYellow = Color(0xFFD97706);
  static const Color reviewPurple = Color(0xFF7C3AED); // Glossy Purple for Review
  static const Color notVisitedGrey = Color(0xFFCBD5E1); 
  static const Color textDark = Color(0xFF0F172A); 
  static const Color textLight = Color(0xFF475569); 

  @override
  void initState() {
    super.initState();
    _loadQuestionsFromDB();
  }

  @override
  void dispose() {
    _examTimer?.cancel();
    _questionTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadQuestionsFromDB() async {
    try {
      final questions = await DatabaseHelper.getQuestionsByModule(widget.moduleName);
      if (!mounted) return;
      
      setState(() {
        _questionsList = questions;
        if (_questionsList.isNotEmpty) {
          _selectedAnswers = List.filled(_questionsList.length, null);
          _questionStatuses = List.filled(_questionsList.length, QuestionStatus.notVisited);
          _timeSpentPerQuestion = List.filled(_questionsList.length, 0);
          
          _questionStatuses[0] = QuestionStatus.unattempted;
          
          // Total Time: 1 minute per question
          _totalTimeLeft = _questionsList.length * 60; 
        }
        _isLoading = false;
      });

      if (questions.isNotEmpty) {
        _startExamTimer();
        _startQuestionTimer();
      }
    } catch (e) {
      debugPrint("DB Load Error: $e");
      setState(() => _isLoading = false);
    }
  }

  // ==========================================
  // EXAM TIMER LOGIC
  // ==========================================
  void _startExamTimer() {
    _examTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_totalTimeLeft > 0) {
        setState(() => _totalTimeLeft--);
      } else {
        _submitAndSaveAnalytics(); // Time up par auto-submit aur save
      }
    });
  }

  void _startQuestionTimer() {
    _questionTimer?.cancel();
    _questionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _timeSpentPerQuestion[_currentIndex]++;
    });
  }

  // ==========================================
  // REAL DATABASE ACTIONS (Bookmarks & Analytics)
  // ==========================================
  
  // Real-time Bookmark Toggle
  Future<void> _toggleBookmark() async {
    HapticFeedback.selectionClick();
    final q = _questionsList[_currentIndex];
    
    // UI update instantly for smooth experience
    setState(() {
      q.isBookmarked = !q.isBookmarked;
    });
    
    // Save to database
    await DatabaseHelper.toggleBookmark(q.id);
  }

  // Real-time Analytics Save
  Future<void> _submitAndSaveAnalytics() async {
    _examTimer?.cancel();
    _questionTimer?.cancel();
    
    setState(() {
      _isSavingResults = true; // Show loading while saving to DB
    });

    // Save attempts to DB for Analytics & Focus Areas
    for (int i = 0; i < _questionsList.length; i++) {
      if (_selectedAnswers[i] != null) {
        bool isCorrect = _selectedAnswers[i] == _questionsList[i].correctIndex;
        await DatabaseHelper.saveQuestionAttempt(_questionsList[i].id, isCorrect);
      }
    }

    if (!mounted) return;

    setState(() {
      _isSavingResults = false;
      _isExamFinished = true;
      _isReviewMode = false;
    });
  }

  // ==========================================
  // EXAM NAVIGATION & ACTIONS 
  // ==========================================
  void _handleOptionSelect(int optionIndex) {
    if (_isReviewMode) return; 

    HapticFeedback.lightImpact();
    setState(() {
      _selectedAnswers[_currentIndex] = optionIndex;
    });
  }

  void _clearResponse() {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedAnswers[_currentIndex] = null;
      _questionStatuses[_currentIndex] = QuestionStatus.unattempted;
    });
  }

  void _saveAndNext() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedAnswers[_currentIndex] != null) {
        _questionStatuses[_currentIndex] = QuestionStatus.answered;
      } else {
        _questionStatuses[_currentIndex] = QuestionStatus.unattempted;
      }
      _moveToNextQuestion();
    });
  }

  void _markForReviewAndNext() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedAnswers[_currentIndex] != null) {
        _questionStatuses[_currentIndex] = QuestionStatus.answeredAndMarkedForReview;
      } else {
        _questionStatuses[_currentIndex] = QuestionStatus.markedForReview;
      }
      _moveToNextQuestion();
    });
  }

  void _moveToNextQuestion() {
    if (_currentIndex < _questionsList.length - 1) {
      _jumpToQuestion(_currentIndex + 1);
    } else {
      if (_isReviewMode) {
        setState(() => _isReviewMode = false);
      } else {
        _scaffoldKey.currentState?.openEndDrawer();
      }
    }
  }

  void _moveToPreviousQuestion() {
    if (_currentIndex > 0) {
      _jumpToQuestion(_currentIndex - 1);
    }
  }

  void _jumpToQuestion(int index) {
    if (!_isReviewMode && _questionStatuses[_currentIndex] == QuestionStatus.notVisited) {
      _questionStatuses[_currentIndex] = QuestionStatus.unattempted;
    }
    
    setState(() {
      _currentIndex = index;
      if (!_isReviewMode && _questionStatuses[_currentIndex] == QuestionStatus.notVisited) {
        _questionStatuses[_currentIndex] = QuestionStatus.unattempted;
      }
    });
  }

  void _showSubmitConfirmation() {
    int answered = _questionStatuses.where((s) => s == QuestionStatus.answered || s == QuestionStatus.answeredAndMarkedForReview).length;
    int unattempted = _questionsList.length - answered;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Submit Exam", style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w900, color: textDark)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Are you sure you want to submit the test?", style: GoogleFonts.roboto(color: textLight, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: glossyGreen.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: glossyGreen, size: 20),
                  const SizedBox(width: 8),
                  Text("Attempted: $answered", style: GoogleFonts.roboto(fontWeight: FontWeight.w900, color: glossyGreen)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: glossyRed.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.cancel_rounded, color: glossyRed, size: 20),
                  const SizedBox(width: 8),
                  Text("Unattempted: $unattempted", style: GoogleFonts.roboto(fontWeight: FontWeight.w900, color: glossyRed)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Resume Test", style: GoogleFonts.roboto(color: textLight, fontWeight: FontWeight.bold)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: primaryBlue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            onPressed: () {
              Navigator.pop(context);
              _submitAndSaveAnalytics(); // 🚀 Ab yahan se Real Data save hoga
            },
            child: const Text("Submit Now", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    int m = seconds ~/ 60;
    int s = seconds % 60;
    return "${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  }

  // ==========================================
  // UI BUILDER
  // ==========================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF1F5F9), // Soft icy blue background
      appBar: (_isExamFinished && !_isReviewMode) ? null : _buildGlossyAppBar(),
      endDrawer: (_isExamFinished && !_isReviewMode) ? null : _buildQuestionPaletteDrawer(),
      body: _buildBody(),
      bottomNavigationBar: (_isExamFinished && !_isReviewMode) ? null : _buildGlossyBottomNav(),
    );
  }

  PreferredSizeWidget _buildGlossyAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: textDark,
      elevation: 0,
      scrolledUnderElevation: 2,
      shadowColor: Colors.black12,
      titleSpacing: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () {
          if (_isReviewMode) {
            setState(() => _isReviewMode = false); 
          } else {
            _showSubmitConfirmation();
          }
        },
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.moduleName, style: GoogleFonts.spaceGrotesk(fontSize: 16, fontWeight: FontWeight.w900)),
          Text(
            _isReviewMode ? "Solutions & Explanations" : "MP ITI TO Mock Test", 
            style: GoogleFonts.roboto(fontSize: 12, fontWeight: FontWeight.bold, color: _isReviewMode ? glossyGreen : textLight)
          ),
        ],
      ),
      actions: [
        if (!_isReviewMode) 
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: _totalTimeLeft < 300 ? glossyRed.withValues(alpha: 0.1) : primaryBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _totalTimeLeft < 300 ? glossyRed.withValues(alpha: 0.3) : primaryBlue.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.timer_outlined, size: 16, color: _totalTimeLeft < 300 ? glossyRed : primaryBlue),
                const SizedBox(width: 4),
                Text(
                  _formatTime(_totalTimeLeft),
                  style: GoogleFonts.jetBrainsMono(
                    fontWeight: FontWeight.w900,
                    color: _totalTimeLeft < 300 ? glossyRed : primaryBlue,
                  ),
                ),
              ],
            ),
          ),
        
        // 🚀 NAYA: REAL VAULT BOOKMARK ICON
        if (_questionsList.isNotEmpty)
          IconButton(
            icon: Icon(
              _questionsList[_currentIndex].isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: _questionsList[_currentIndex].isBookmarked ? primaryBlue : textLight,
            ),
            onPressed: _toggleBookmark,
          ),
          
        IconButton(
          icon: const Icon(Icons.grid_view_rounded, color: textLight),
          onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: primaryBlue));
    if (_isSavingResults) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: primaryBlue),
            const SizedBox(height: 16),
            Text("Saving Analytics to Vault...", style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: textDark)),
          ],
        ),
      );
    }
    if (_questionsList.isEmpty) return const Center(child: Text("No questions available."));
    
    if (_isExamFinished && !_isReviewMode) return _buildResultDashboard();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(gradient: const LinearGradient(colors: [primaryBlue, accentBlue]), borderRadius: BorderRadius.circular(10)),
                child: Text(
                  "Q. ${_currentIndex + 1}",
                  style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.white),
                ),
              ),
              if (!_isReviewMode)
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: glossyGreen.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                      child: Text("+1.0", style: GoogleFonts.roboto(color: glossyGreen, fontSize: 12, fontWeight: FontWeight.w900)),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: glossyRed.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                      child: Text("-0.25", style: GoogleFonts.roboto(color: glossyRed, fontSize: 12, fontWeight: FontWeight.w900)),
                    ),
                  ],
                ),
            ],
          ),
        ),
        
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            physics: const BouncingScrollPhysics(),
            children: [
              Text(
                _questionsList[_currentIndex].questionText,
                style: GoogleFonts.roboto(fontSize: 18, height: 1.5, color: textDark, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              ...List.generate(
                _questionsList[_currentIndex].options.length,
                (index) => _buildGlossyOptionCard(index, _questionsList[_currentIndex].options[index]),
              ),
              
              const SizedBox(height: 16),
              if (_isReviewMode) _buildGlossyExplanation(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGlossyOptionCard(int index, String optionText) {
    bool isUserSelected = _selectedAnswers[_currentIndex] == index;
    bool isCorrectOption = index == _questionsList[_currentIndex].correctIndex;
    
    Color bgColor = Colors.white;
    Color borderColor = Colors.grey.shade300;
    Color textColor = textDark;
    IconData? trailingIcon;

    if (_isReviewMode) {
      if (isCorrectOption) {
        bgColor = glossyGreen.withValues(alpha: 0.05);
        borderColor = glossyGreen;
        textColor = glossyGreen;
        trailingIcon = Icons.check_circle_rounded;
      } else if (isUserSelected) {
        bgColor = glossyRed.withValues(alpha: 0.05);
        borderColor = glossyRed;
        textColor = glossyRed;
        trailingIcon = Icons.cancel_rounded;
      } else {
        textColor = textLight; 
      }
    } else {
      if (isUserSelected) {
        bgColor = primaryBlue.withValues(alpha: 0.05);
        borderColor = primaryBlue;
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: () => _handleOptionSelect(index),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: isUserSelected || (_isReviewMode && isCorrectOption) ? 2 : 1),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 8, offset: const Offset(0, 4))],
          ),
          child: Row(
            children: [
              Container(
                height: 24, width: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _isReviewMode && (isCorrectOption || isUserSelected) ? Colors.transparent : (isUserSelected ? primaryBlue : Colors.grey.shade400), width: 2),
                  color: _isReviewMode && (isCorrectOption || isUserSelected) ? Colors.transparent : Colors.transparent,
                ),
                child: _isReviewMode 
                    ? (trailingIcon != null ? Icon(trailingIcon, size: 24, color: borderColor) : null)
                    : (isUserSelected ? Center(child: Container(height: 12, width: 12, decoration: const BoxDecoration(shape: BoxShape.circle, color: primaryBlue))) : null),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  optionText,
                  style: GoogleFonts.roboto(fontSize: 16, color: textColor, height: 1.4, fontWeight: isUserSelected || (_isReviewMode && isCorrectOption) ? FontWeight.w800 : FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGlossyExplanation() {
    final currentQ = _questionsList[_currentIndex];
    final options = currentQ.options;
    final correctOptionIndex = currentQ.correctIndex;

    Map<String, dynamic> deepExplanation = {};
    try {
      if (currentQ.explanationJson.isNotEmpty) {
        deepExplanation = jsonDecode(currentQ.explanationJson) as Map<String, dynamic>;
      }
    } catch (e) {
      deepExplanation = {"correct_logic": "Explanation formatting error."};
    }

    bool hasWrongExplanations = options.any((opt) => options.indexOf(opt) != correctOptionIndex && deepExplanation.containsKey(opt));

    return Container(
      decoration: BoxDecoration(
        color: primaryBlue.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: primaryBlue.withValues(alpha: 0.2), width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: primaryBlue.withValues(alpha: 0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.lightbulb_outline_rounded, color: primaryBlue, size: 20),
                ),
                const SizedBox(width: 12),
                Text("Solution Analysis", style: GoogleFonts.spaceGrotesk(fontSize: 18, fontWeight: FontWeight.w900, color: primaryBlue)),
              ],
            ),
            const SizedBox(height: 16),
            Text("Why it is correct:", style: GoogleFonts.roboto(fontWeight: FontWeight.w900, color: glossyGreen, fontSize: 14)),
            const SizedBox(height: 4),
            Text(deepExplanation["correct_logic"]?.toString() ?? "Explanation not available.", style: GoogleFonts.roboto(height: 1.5, fontSize: 15, color: textDark, fontWeight: FontWeight.w500)),
            
            if (hasWrongExplanations) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16.0),
                child: Divider(height: 1, color: Colors.black12),
              ),
              Text("Why others are incorrect:", style: GoogleFonts.roboto(fontWeight: FontWeight.w900, color: glossyRed, fontSize: 14)),
              const SizedBox(height: 8),
              ...options.where((opt) => options.indexOf(opt) != correctOptionIndex && deepExplanation.containsKey(opt)).map((opt) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.roboto(color: textDark, height: 1.5, fontSize: 14),
                      children: [
                        TextSpan(text: "• $opt: \n", style: const TextStyle(fontWeight: FontWeight.w900)),
                        TextSpan(text: deepExplanation[opt]?.toString() ?? "", style: TextStyle(color: textLight, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // GLOSSY BOTTOM NAVIGATION
  // ==========================================
  Widget _buildGlossyBottomNav() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, -10))],
      ),
      child: SafeArea(
        child: _isReviewMode 
        ? Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textDark,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: Colors.grey.shade300, width: 2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _currentIndex > 0 ? _moveToPreviousQuestion : null,
                  child: const Text("Previous", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _moveToNextQuestion,
                  child: Text(_currentIndex == _questionsList.length - 1 ? "Back to Result" : "Next", style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          )
        : Row(
            children: [
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: textDark,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                  side: BorderSide(color: Colors.grey.shade300, width: 2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _clearResponse,
                child: const Text("Clear", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: reviewPurple,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: reviewPurple, width: 2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _markForReviewAndNext,
                  child: const Text("Mark for Review", maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryBlue,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _saveAndNext,
                  child: const Text("Save & Next", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
      ),
    );
  }

  // ==========================================
  // QUESTION PALETTE DRAWER
  // ==========================================
  Widget _buildQuestionPaletteDrawer() {
    int answered = _questionStatuses.where((s) => s == QuestionStatus.answered || s == QuestionStatus.answeredAndMarkedForReview).length;
    int notVisited = _questionStatuses.where((s) => s == QuestionStatus.notVisited).length;
    int unattempted = _questionStatuses.where((s) => s == QuestionStatus.unattempted).length;
    int marked = _questionStatuses.where((s) => s == QuestionStatus.markedForReview || s == QuestionStatus.answeredAndMarkedForReview).length;

    return Drawer(
      backgroundColor: const Color(0xFFF1F5F9),
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              color: Colors.white,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [primaryBlue, accentBlue]), shape: BoxShape.circle, boxShadow: [BoxShadow(color: primaryBlue.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4))]),
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                  const SizedBox(width: 16),
                  Text("Aspirant Profile", style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w900, fontSize: 18, color: textDark)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      _paletteLegend(glossyGreen, "Answered", answered),
                      const SizedBox(width: 16),
                      _paletteLegend(glossyRed, "Not Answered", unattempted),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _paletteLegend(notVisitedGrey, "Not Visited", notVisited),
                      const SizedBox(width: 16),
                      _paletteLegend(reviewPurple, "Review", marked),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.black12),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text("SECTION: MOCK TEST", style: GoogleFonts.roboto(fontWeight: FontWeight.w900, fontSize: 14, color: textLight)),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: _questionsList.length,
                itemBuilder: (context, index) {
                  return _buildPaletteButton(index);
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.white,
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: _isReviewMode ? textDark : primaryBlue,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.pop(context); 
                  if (_isReviewMode) {
                    setState(() => _isReviewMode = false); 
                  } else {
                    _showSubmitConfirmation();
                  }
                },
                child: Text(_isReviewMode ? "BACK TO RESULTS" : "SUBMIT TEST", style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _paletteLegend(Color color, String text, int count) {
    return Expanded(
      child: Row(
        children: [
          Container(
            height: 28, width: 28,
            decoration: BoxDecoration(
              color: color == notVisitedGrey ? Colors.white : color,
              border: Border.all(color: color == notVisitedGrey ? Colors.grey.shade400 : color, width: 2),
              borderRadius: BorderRadius.circular(6), 
              boxShadow: color != notVisitedGrey ? [BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 4, offset: const Offset(0, 2))] : [],
            ),
            child: Center(
              child: Text(count.toString(), style: GoogleFonts.roboto(color: color == notVisitedGrey ? Colors.black : Colors.white, fontSize: 12, fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: GoogleFonts.roboto(fontSize: 12, fontWeight: FontWeight.w700, color: textDark))),
        ],
      ),
    );
  }

  Widget _buildPaletteButton(int index) {
    Color bgColor;
    Color textColor = Colors.white;

    if (_isReviewMode) {
      if (_selectedAnswers[index] == null) {
        bgColor = notVisitedGrey;
        textColor = textDark;
      } else if (_selectedAnswers[index] == _questionsList[index].correctIndex) {
        bgColor = glossyGreen;
      } else {
        bgColor = glossyRed;
      }
    } else {
      QuestionStatus status = _questionStatuses[index];
      switch (status) {
        case QuestionStatus.answered:
        case QuestionStatus.answeredAndMarkedForReview:
          bgColor = glossyGreen;
          break;
        case QuestionStatus.unattempted:
          bgColor = glossyRed;
          break;
        case QuestionStatus.markedForReview:
          bgColor = reviewPurple;
          break;
        case QuestionStatus.notVisited:
          bgColor = Colors.white;
          textColor = textDark;
          break;
      }
    }

    return InkWell(
      onTap: () {
        Navigator.pop(context); 
        _jumpToQuestion(index);
      },
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: bgColor == Colors.white ? Colors.grey.shade400 : bgColor, width: 2),
          boxShadow: bgColor != Colors.white ? [BoxShadow(color: bgColor.withValues(alpha: 0.3), blurRadius: 4, offset: const Offset(0, 2))] : [],
        ),
        child: Center(
          child: Text((index + 1).toString(), style: GoogleFonts.spaceGrotesk(color: textColor, fontWeight: FontWeight.w900, fontSize: 16)),
        ),
      ),
    );
  }

  // ==========================================
  // GLOSSY RESULT DASHBOARD
  // ==========================================
  Widget _buildResultDashboard() {
    int totalQuestions = _questionsList.length;
    int correct = 0;
    int incorrect = 0;
    int unattempted = 0;

    for (int i = 0; i < totalQuestions; i++) {
      if (_selectedAnswers[i] == null) {
        unattempted++;
      } else if (_selectedAnswers[i] == _questionsList[i].correctIndex) {
        correct++;
      } else {
        incorrect++;
      }
    }

    double totalScore = correct - (incorrect * 0.25);
    double accuracy = correct + incorrect > 0 ? correct / (correct + incorrect) : 0;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [glossyYellow, Color(0xFFFBBF24)]), shape: BoxShape.circle, boxShadow: [BoxShadow(color: glossyYellow.withValues(alpha: 0.4), blurRadius: 20, offset: const Offset(0, 10))]),
              child: const Icon(Icons.workspace_premium_rounded, size: 60, color: Colors.white), 
            ),
            const SizedBox(height: 24),
            Text("Quiz Completed", style: GoogleFonts.spaceGrotesk(fontSize: 28, fontWeight: FontWeight.w900, color: textDark)),
            const SizedBox(height: 8),
            Text("Here is your performance report", style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w600, color: textLight)),
            
            const SizedBox(height: 32),
            
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 20, offset: const Offset(0, 10))]),
              child: Column(
                children: [
                  Text("Total Score", style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w700, color: textLight)),
                  Text("$totalScore / $totalQuestions", style: GoogleFonts.spaceGrotesk(fontSize: 40, fontWeight: FontWeight.w900, color: primaryBlue)),
                  
                  const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Divider(color: Colors.black12)),
                  
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildResultStat("Correct", "$correct", glossyGreen),
                      _buildResultStat("Incorrect", "$incorrect", glossyRed),
                      _buildResultStat("Skipped", "$unattempted", textLight),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(color: primaryBlue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                    child: Text("Accuracy: ${(accuracy * 100).toStringAsFixed(1)}%", style: GoogleFonts.roboto(fontWeight: FontWeight.w900, color: primaryBlue)),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: textDark,
                side: const BorderSide(color: Colors.black12, width: 2),
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () {
                setState(() {
                  _currentIndex = 0; 
                  _isReviewMode = true; 
                });
              },
              icon: const Icon(Icons.fact_check_rounded),
              label: const Text("View Solutions (Review Errors)", style: TextStyle(fontWeight: FontWeight.w900)),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: primaryBlue,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () => Navigator.pop(context), // Wapas HomeScreen, data apne aap update hoga
              icon: const Icon(Icons.home_rounded),
              label: const Text("Return to Home", style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: GoogleFonts.spaceGrotesk(fontSize: 28, fontWeight: FontWeight.w900, color: color)),
        Text(label, style: GoogleFonts.roboto(fontSize: 13, fontWeight: FontWeight.w700, color: textDark)),
      ],
    );
  }
}