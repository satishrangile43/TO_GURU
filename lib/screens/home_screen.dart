import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'quiz_screen.dart';
import '../database/db_helper.dart';
import '../models/question.dart'; // Vault ke liye Question model import kiya

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  
  // Real Data States
  bool _isLoading = true;
  int _totalQuestionsLoaded = 0;
  Map<String, int> _moduleQuestionCounts = {};
  
  // Analytics Data
  int _totalAttempted = 0;
  int _totalCorrect = 0;
  int _totalIncorrect = 0;
  List<Map<String, dynamic>> _weakTopics = [];

  // Vault Data
  List<Question> _savedQuestions = [];

  // ==========================================
  // GLOSSY LIGHT THEME PALETTE (High Contrast)
  // ==========================================
  static const Color primaryBlue = Color(0xFF2563EB); // Deep Glossy Blue
  static const Color accentBlue = Color(0xFF60A5FA); // Light Blue for gradients
  static const Color glossyGreen = Color(0xFF059669);
  static const Color glossyRed = Color(0xFFDC2626);
  static const Color glossyYellow = Color(0xFFD97706);
  static const Color textDark = Color(0xFF0F172A); // Very Dark Slate for 100% Text Visibility
  static const Color textLight = Color(0xFF475569); // Slate Grey for subtitles

  // ==========================================
  // ORIGINAL SEPARATED DATA LISTS
  // ==========================================
  final List<String> nimiModules = [
  "STT",
  "TP Module 1 - Safe Working Practices",
  "TP Module 2 - Assemble a Desktop PC",
  "TP Module 3 - Using Windows Operating System",
  "TP Module 4 - Computer Basics & Software Installation",
  "TP Module 5 - DOS Command Line Interface",
  "TP Module 6 - Install Ubuntu Linux operating system and execute basic Linux commands",
  "TP Module 7 - Using Word Processing Software",
  "TP Module 8 - Format documents",
  "TP Module 9 - Manage Tables and Lists",
  "TP Module 10 - Create and Manage References",
  "TP Module 11 - Manage Graphic Elements",
  "TP Module 12 - Manage Document Collaboration",
  "TP Module 13 - Manage Mailings",
  "TP Module 14 - Spread Sheet Application, Manage Worksheets and Workbooks",
  "TP Module 15 - Manage Data Cells and Ranges",
  "TP Module 16 - Manage Tables and Table Data",
  "TP Module 17 - Perform Operations using Formulas and Functions",
  "TP Module 18 - Manage Charts",
  "TP Module 19 - Manage Pivot Tables",
  "TP Module 20 - Power Point Presentations",
  "TP Module 21 - Format Presentations",
  "TP Module 22 - Manage Tables and Bulleted Text",
  "TP Module 23 - Manage Graphic Elements",
  "TP Module 24 - Manage Audio & Video Elements",
  "TP Module 25 - Manage Transitions and Animations",
  "TP Module 26 - Manage Collaboration",
  "TP Module 27 - Demonstrate on MySQL",
  "TP Module 28 - Demonstrate on Queries",
  "TP Module 29 - Demonstrate on Functions",
  "TP Module 30 - Set-up & Configure a Computer Network",
  "TP Module 31 - Create Simple Static Web Pages using HTML Tags",
  "TP Module 32 - JavaScript Embed JavaScript in HTML Pages",
  "TP Module 33 - Data Visualization or Analysis using Excel",
  "TP Module 34 - Browse E-Commerce Sites to Identify Products & Services",
  "TP Module 35 - Protect Information, Computers and Networks from Viruses, Spyware and other Malicious Code",
  "TP Module 36 - Cloud Computing",
  "TP Module 37 - Develop an application and perform the Application Development Life Cycle",
  "TP Module 38 - Elective Module I - Programming in Python (Part 1)",
  "TP Module 39 - Elective Module I - Programming in Python (Part 2)",
  "TP Module 40 - Elective Module I - Programming in Python (Part 3)",
  "TP Module 41 - Elective Module I - Programming in Python (Part 4)",
  "TP Module 42 - Elective Module I - Programming in Python (Part 5)"
];

  final List<String> copaSyllabusModules = [
  // --- Naye list ke 19 modules ---
  "Introduction to Computer System",
  "Computer Basics & Software Installation",
  "Introduction to Windows Operating System",
  "Word Processing Software",
  "Internet Concepts",
  "Communicating in a Connected World",
  "Set-up & Configure a Computer Network",
  "Spread Sheet Application & Advance Excel",
  "Image Editing & Presentations",
  "Database Management Systems",
  "Web Design Concepts",
  "Introduction to VBA, Features & Applications",
  "Introduction to JavaScript & Java",
  "Using Accounting Software (Tally)",
  "Cyber Security",
  "DOS Command Line Interface & Linux",
  "E–Commerce Concepts",
  "Introduction to Open Office",
  "Computer Networking",
  "Assemble a Desktop PC",
  "DOS Command Line Interface",
  "Cloud Computing",
];

  final List<String> pyqPapers = [
    "MP ITI TO 2016 - Shift 1", "MP ITI TO 2016 - Shift 2", "MP ITI TO 2016 - Shift 3",
    "MP ITI TO 2022 - Shift 2", "MP ITI TO 2024 - Shift 1", "MP ITI TO 2024 - Shift 2",
  ];

  @override
  void initState() {
    super.initState();
    _fetchAllData();
  }

  // Yahan hum Learn, Analytics aur Vault teeno ka data load karenge
  Future<void> _fetchAllData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      // 1. Fetch Module Counts (Learn Tab)
      int total = 0;
      Map<String, int> counts = {};
      List<String> allModules = [...nimiModules, ...copaSyllabusModules, ...pyqPapers];

      for (String module in allModules) {
        final questions = await DatabaseHelper.getQuestionsByModule(module);
        counts[module] = questions.length;
        total += questions.length;
      }

      // 2. Fetch Real Analytics Data
      final analytics = await DatabaseHelper.getPerformanceAnalytics();
      
      // 3. Fetch Real Saved/Bookmarked Questions
      final saved = await DatabaseHelper.getSavedQuestions();

      if (!mounted) return;

      setState(() {
        _moduleQuestionCounts = counts;
        _totalQuestionsLoaded = total;
        
        _totalAttempted = analytics['totalAttempted'] ?? 0;
        _totalCorrect = analytics['totalCorrect'] ?? 0;
        _totalIncorrect = analytics['totalIncorrect'] ?? 0;
        _weakTopics = List<Map<String, dynamic>>.from(analytics['weakTopics'] ?? []);
        
        _savedQuestions = saved;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Data Fetch Error: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    // Jab bhi tab switch ho, real-time data update karo
    _fetchAllData();
  }

  int get _availableModules {
    return _moduleQuestionCounts.values.where((count) => count > 0).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // High-Contrast Glossy Gradient Background
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF1F5F9), Color(0xFFE2E8F0)], // Soft slate to icy blue
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildGlossyAppBar(),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _buildCurrentTab(),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildGlossyBottomNav(),
    );
  }

  Widget _buildGlossyAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: primaryBlue.withValues(alpha: 0.08), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [primaryBlue, accentBlue]),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [BoxShadow(color: primaryBlue.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 4))],
                ),
                child: const Icon(Icons.school_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("TO GURU", style: GoogleFonts.spaceGrotesk(fontSize: 22, fontWeight: FontWeight.w900, color: textDark, letterSpacing: 1)),
                  const SizedBox(height: 2),
                  Text("MP ITI TO Mock Exams", style: GoogleFonts.roboto(fontSize: 12, fontWeight: FontWeight.w700, color: primaryBlue)),
                ],
              ),
            ],
          ),
          IconButton(
            onPressed: () {
              _fetchAllData(); // Refresh Data Button
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: const Text("Data Refreshed!"), backgroundColor: textDark, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              );
            },
            icon: const Icon(Icons.sync_rounded, color: textDark, size: 26),
          )
        ],
      ),
    );
  }

  Widget _buildCurrentTab() {
    switch (_selectedIndex) {
      case 0: return _buildLearnDashboard();
      case 1: return _buildPYQDashboard();
      case 2: return _buildAnalyticsDashboard(); 
      case 3: return _buildSavedQuestionsView(); 
      default: return _buildLearnDashboard();
    }
  }

  // ==========================================
  // TAB 0: LEARN DASHBOARD (2 TABS)
  // ==========================================
  Widget _buildLearnDashboard() {
    return DefaultTabController(
      length: 2, 
      child: Column(
        children: [
          _buildGlossyStatsHeader(),
          _buildGlossyTabSection(),
          Expanded(
            child: TabBarView(
              physics: const BouncingScrollPhysics(),
              children: [
                _buildModuleList(nimiModules, "NIMI"),
                _buildModuleList(copaSyllabusModules, "COPA"), 
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 1: PYQ DASHBOARD
  // ==========================================
  Widget _buildPYQDashboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildGlossyStatsHeader(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: primaryBlue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.history_edu_rounded, color: primaryBlue, size: 22),
              ),
              const SizedBox(width: 12),
              Text(
                "Previous Year Papers",
                style: GoogleFonts.roboto(fontSize: 18, fontWeight: FontWeight.w900, color: textDark),
              ),
            ],
          ),
        ),
        Expanded(
          child: _buildModuleList(pyqPapers, "PYQ"), 
        ),
      ],
    );
  }

  Widget _buildGlossyStatsHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Row(
                children: [
                  const Icon(Icons.storage_rounded, color: primaryBlue, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _isLoading 
                          ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(color: primaryBlue, strokeWidth: 2))
                          : Text("$_totalQuestionsLoaded", style: GoogleFonts.spaceGrotesk(fontSize: 20, fontWeight: FontWeight.w900, color: textDark)),
                        Text("Total MCQs", style: GoogleFonts.roboto(fontSize: 12, fontWeight: FontWeight.w700, color: textLight)),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_tree_rounded, color: glossyYellow, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("$_availableModules", style: GoogleFonts.spaceGrotesk(fontSize: 20, fontWeight: FontWeight.w900, color: textDark)),
                        Text("Active Nodes", style: GoogleFonts.roboto(fontSize: 12, fontWeight: FontWeight.w700, color: textLight)),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlossyTabSection() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: TabBar(
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 5, offset: const Offset(0, 2))],
        ),
        labelColor: primaryBlue,
        unselectedLabelColor: textLight,
        labelStyle: GoogleFonts.roboto(fontWeight: FontWeight.w900, fontSize: 13),
        unselectedLabelStyle: GoogleFonts.roboto(fontWeight: FontWeight.w700, fontSize: 13),
        tabs: const [
          Tab(text: "NIMI"),
          Tab(text: "COPA"), 
        ],
      ),
    );
  }

  Widget _buildModuleList(List<String> currentBookModules, String tag) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: primaryBlue));
    }

    return RefreshIndicator(
      onRefresh: _fetchAllData,
      color: primaryBlue,
      backgroundColor: Colors.white,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        itemCount: currentBookModules.length,
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        itemBuilder: (context, index) {
          String currentModule = currentBookModules[index];
          int questionCount = _moduleQuestionCounts[currentModule] ?? 0;
          bool hasQuestions = questionCount > 0;

          return ModuleCard(
            index: index,
            moduleName: currentModule,
            tag: tag,
            questionCount: questionCount,
            hasQuestions: hasQuestions,
            onTap: hasQuestions
                ? () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => QuizScreen(moduleName: currentModule),
                      ),
                    ).then((_) => _fetchAllData());
                  }
                : () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text("Module locked. Content not found."),
                        backgroundColor: glossyRed,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    );
                  },
          );
        },
      ),
    );
  }

  // ==========================================
  // TAB 2: REAL ANALYTICS DASHBOARD 
  // ==========================================
  Widget _buildAnalyticsDashboard() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: primaryBlue));
    
    // Safety check for division by zero
    double accuracy = _totalAttempted > 0 ? (_totalCorrect / _totalAttempted) : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Overall Performance", style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.w900, color: textDark)),
          const SizedBox(height: 16),
          
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 15, offset: const Offset(0, 5))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Total Questions Attempted", style: GoogleFonts.roboto(fontSize: 14, color: textLight, fontWeight: FontWeight.bold)),
                    Text("$_totalAttempted MCQs", style: GoogleFonts.roboto(fontSize: 15, fontWeight: FontWeight.w900, color: primaryBlue)),
                  ],
                ),
                const SizedBox(height: 16),
                LinearProgressIndicator(value: accuracy, backgroundColor: primaryBlue.withValues(alpha: 0.1), color: primaryBlue, minHeight: 10, borderRadius: BorderRadius.circular(5)),
                const SizedBox(height: 8),
                Text("Overall Accuracy: ${(accuracy * 100).toStringAsFixed(1)}%", style: GoogleFonts.roboto(fontSize: 12, fontWeight: FontWeight.bold, color: glossyGreen)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 15, offset: const Offset(0, 5))]),
                  child: Column(
                    children: [
                      const Icon(Icons.check_circle_rounded, color: glossyGreen, size: 36),
                      const SizedBox(height: 8),
                      Text("$_totalCorrect", style: GoogleFonts.spaceGrotesk(fontSize: 28, fontWeight: FontWeight.w900, color: textDark)),
                      Text("Correct", style: GoogleFonts.roboto(fontSize: 13, fontWeight: FontWeight.bold, color: textLight)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 15, offset: const Offset(0, 5))]),
                  child: Column(
                    children: [
                      const Icon(Icons.cancel_rounded, color: glossyRed, size: 36),
                      const SizedBox(height: 8),
                      Text("$_totalIncorrect", style: GoogleFonts.spaceGrotesk(fontSize: 28, fontWeight: FontWeight.w900, color: textDark)),
                      Text("Incorrect", style: GoogleFonts.roboto(fontSize: 13, fontWeight: FontWeight.bold, color: textLight)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 24),
          Text("Focus Areas (Weak Topics)", style: GoogleFonts.roboto(fontSize: 18, fontWeight: FontWeight.w900, color: textDark)),
          const SizedBox(height: 12),
          
          if (_weakTopics.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text("Awesome! You don't have any weak topics yet. Keep practicing.", textAlign: TextAlign.center, style: GoogleFonts.roboto(color: textLight, fontWeight: FontWeight.bold)),
              ),
            )
          else
            ..._weakTopics.map((topic) => _buildFocusAreaCard(topic['module'], topic['accuracy'], glossyRed)),
        ],
      ),
    );
  }

  Widget _buildFocusAreaCard(String topic, String accuracy, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2), width: 2),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), shape: BoxShape.circle),
            child: Icon(Icons.warning_amber_rounded, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(topic, style: GoogleFonts.roboto(fontWeight: FontWeight.w800, fontSize: 15, color: textDark)),
                const SizedBox(height: 4),
                Text("Requires more practice", style: GoogleFonts.roboto(fontSize: 12, color: textLight, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          Text(accuracy, style: GoogleFonts.roboto(fontWeight: FontWeight.w900, fontSize: 14, color: color)),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 3: REAL SAVED/VAULT VIEW 
  // ==========================================
  Widget _buildSavedQuestionsView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("Vault (Saved Questions)", style: GoogleFonts.roboto(fontSize: 20, fontWeight: FontWeight.w900, color: textDark)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: primaryBlue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Text("${_savedQuestions.length}", style: GoogleFonts.roboto(fontWeight: FontWeight.bold, color: primaryBlue)),
              )
            ],
          ),
        ),
        Expanded(
          child: _savedQuestions.isEmpty
              ? Center(child: Text("No saved questions yet.\nBookmark questions during the quiz to see them here.", textAlign: TextAlign.center, style: GoogleFonts.roboto(color: textLight, fontWeight: FontWeight.bold)))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  physics: const BouncingScrollPhysics(),
                  itemCount: _savedQuestions.length,
                  itemBuilder: (context, index) {
                    final q = _savedQuestions[index];
                    return _buildSavedQCard(q);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSavedQCard(Question question) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 15, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bookmark_rounded, size: 18, color: primaryBlue),
              const SizedBox(width: 8),
              Expanded(child: Text(question.moduleName, overflow: TextOverflow.ellipsis, style: GoogleFonts.roboto(fontSize: 12, fontWeight: FontWeight.w800, color: primaryBlue))),
            ],
          ),
          const SizedBox(height: 12),
          Text(question.questionText, style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w700, color: textDark, height: 1.4)),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: primaryBlue.withValues(alpha: 0.1),
                foregroundColor: primaryBlue,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), 
              ),
              onPressed: () {
                // Future Implementation: Open direct solution for this question
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Direct Review mode mapping required.")));
              },
              icon: const Icon(Icons.visibility_rounded, size: 18),
              label: const Text("Review Answer", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          )
        ],
      ),
    );
  }

  // ==========================================
  // GLOSSY BOTTOM NAVIGATION
  // ==========================================
  Widget _buildGlossyBottomNav() {
    return NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: _onItemTapped,
      backgroundColor: Colors.white,
      elevation: 20,
      shadowColor: Colors.black45,
      indicatorColor: primaryBlue.withValues(alpha: 0.15),
      destinations: [
        NavigationDestination(icon: const Icon(Icons.menu_book_outlined, color: textLight), selectedIcon: const Icon(Icons.menu_book_rounded, color: primaryBlue), label: "Learn"),
        NavigationDestination(icon: const Icon(Icons.history_edu_outlined, color: textLight), selectedIcon: const Icon(Icons.history_edu_rounded, color: primaryBlue), label: "PYQs"),
        NavigationDestination(icon: const Icon(Icons.insights_outlined, color: textLight), selectedIcon: const Icon(Icons.insights_rounded, color: primaryBlue), label: "Analytics"),
        NavigationDestination(icon: const Icon(Icons.bookmark_outline_rounded, color: textLight), selectedIcon: const Icon(Icons.bookmark_rounded, color: primaryBlue), label: "Vault"),
      ],
    );
  }
}

// ==========================================
// GLOSSY MODULE CARD
// ==========================================
class ModuleCard extends StatelessWidget {
  final int index;
  final String moduleName;
  final String tag;
  final int questionCount;
  final bool hasQuestions;
  final VoidCallback onTap;

  const ModuleCard({
    super.key, required this.index, required this.moduleName, required this.tag,
    required this.questionCount, required this.hasQuestions, required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF2563EB);
    const Color glossyGreen = Color(0xFF059669);
    const Color textDark = Color(0xFF0F172A);
    const Color textLight = Color(0xFF475569);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hasQuestions ? primaryBlue.withValues(alpha: 0.1) : Colors.transparent, width: 2),
        boxShadow: [
          BoxShadow(
            color: hasQuestions ? primaryBlue.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.02), 
            blurRadius: 15, 
            offset: const Offset(0, 5),
          )
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          splashColor: primaryBlue.withValues(alpha: 0.1),
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Glossy Index Circle
                Container(
                  height: 46, width: 46,
                  decoration: BoxDecoration(
                    gradient: hasQuestions 
                      ? const LinearGradient(colors: [primaryBlue, Color(0xFF60A5FA)]) 
                      : LinearGradient(colors: [Colors.grey.shade300, Colors.grey.shade200]),
                    shape: BoxShape.circle,
                    boxShadow: hasQuestions ? [BoxShadow(color: primaryBlue.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))] : [],
                  ),
                  child: Center(
                    child: Text(
                      "${index + 1}",
                      style: GoogleFonts.spaceGrotesk(
                        color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                
                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(6)),
                            child: Text(
                              tag,
                              style: GoogleFonts.roboto(color: textLight, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (hasQuestions) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: glossyGreen.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: glossyGreen.withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                "SYNCED",
                                style: GoogleFonts.roboto(color: glossyGreen, fontSize: 9, fontWeight: FontWeight.w900),
                              ),
                            ),
                          ]
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        moduleName,
                        maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.roboto(color: textDark, fontSize: 15, fontWeight: FontWeight.w800, height: 1.3),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hasQuestions ? "$questionCount MCQs available" : "Content updating soon",
                        style: GoogleFonts.roboto(
                          fontSize: 12, fontWeight: FontWeight.w700,
                          color: hasQuestions ? primaryBlue : Colors.red.shade400,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                
                // Action Icon
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: hasQuestions ? primaryBlue.withValues(alpha: 0.05) : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    hasQuestions ? Icons.chevron_right_rounded : Icons.lock_outline_rounded,
                    color: hasQuestions ? primaryBlue : Colors.black26,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}