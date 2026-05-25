import 'dart:async';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/home_screen.dart';
import 'database/db_helper.dart';

void main() {
  // 1. Flutter Engine & Robust Async Boundary Initialization
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // 2. Immersive System UI Customization (Full Edge-to-Edge)
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Color(0xFF020617), // Deepest dark slate
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    // 3. Native Framework Exception Pipeline Guard
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      debugPrint("🛑 [System Core Error]: ${details.exceptionAsString()}");
    };

    // 4. Async Platform Loop Exception Interceptor
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint("🛑 [Platform Async Error]: $error\n$stack");
      return true;
    };

    runApp(const TOGuruApp());
  }, (error, stack) {
    debugPrint("🛑 [Zone Guard Crash]: $error\n$stack");
  });
}

// ============================================================================
// CORE APPLICATION CONTAINER
// ============================================================================
class TOGuruApp extends StatelessWidget {
  const TOGuruApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TO Guru',
      debugShowCheckedModeBanner: false,
      theme: CyberTheme.darkEngineTheme, 
      
      // Layout Preservation & Device Font Overrides
      builder: (context, child) {
        return ScrollConfiguration(
          behavior: const PremiumScrollBehavior(),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.0),
            ),
            child: child!,
          ),
        );
      },
      
      home: const AppBootstrapper(),
    );
  }
}

// ============================================================================
// APP BOOTSTRAPPER (Futuristic Orbital Splash Sequence)
// ============================================================================
class AppBootstrapper extends StatefulWidget {
  const AppBootstrapper({super.key});

  @override
  State<AppBootstrapper> createState() => _AppBootstrapperState();
}

class _AppBootstrapperState extends State<AppBootstrapper> with TickerProviderStateMixin {
  bool _hasError = false;
  String _errorMessage = "";
  
  late AnimationController _fadeScaleController;
  late AnimationController _rotationController;
  
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    
    // Core Entrance Animations
    _fadeScaleController = AnimationController(
      vsync: this, 
      duration: const Duration(milliseconds: 1400),
    );
    
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat(); // Continuous telemetry rotation

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeScaleController, curve: const Interval(0.0, 0.65, curve: Curves.easeOut)),
    );

    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _fadeScaleController, curve: const Interval(0.0, 0.80, curve: Curves.elasticOut)),
    );

    _fadeScaleController.forward();
    _initializeAppLifecycle();
  }

  @override
  void dispose() {
    _fadeScaleController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  Future<void> _initializeAppLifecycle() async {
    try {
      // Parallel execution window for system database boots and dynamic warmups
      await Future.wait([
        DatabaseHelper.initialize(),
        Future.delayed(const Duration(milliseconds: 2200)), // Fluid visual timing window
      ]);

      if (!mounted) return;
      
      // Cinematic Tech Transition to Home Workspace
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 1000),
          reverseTransitionDuration: const Duration(milliseconds: 800),
          pageBuilder: (context, animation, secondaryAnimation) => FadeTransition(
            opacity: animation,
            child: const HomeScreen(),
          ),
        ),
      );
    } catch (e) {
      debugPrint("🛰️ Core Boot Sequence Fault: $e");
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return StartupErrorScreen(
        errorMessage: _errorMessage,
        onRetry: () {
          setState(() {
            _hasError = false;
            _errorMessage = "";
          });
          _fadeScaleController.reset();
          _fadeScaleController.forward();
          _initializeAppLifecycle();
        },
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF020617), // Rich Cyber Void Space Dark
      body: Stack(
        children: [
          // Background Atmospheric Spatial Gradients - FIXED
          Positioned(
            top: -100,
            left: -100,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.15),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            right: -50,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 80, sigmaY: 80),
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                ),
              ),
            ),
          ),
          
          // Main System Telemetry Viewport
          Center(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Advanced Telemetry Orbital Core
                    AnimatedBuilder(
                      animation: _rotationController,
                      builder: (context, child) {
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            // Outer Tech Ring
                            Transform.rotate(
                              angle: _rotationController.value * 2 * 3.1415926535,
                              child: Container(
                                width: 150,
                                height: 150,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF3B82F6).withValues(alpha: 0.25),
                                    width: 2,
                                    style: BorderStyle.solid,
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Positioned(
                                      top: 10,
                                      left: 10,
                                      child: Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFF3B82F6), shape: BoxShape.circle)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Counter-Rotating Inner Tech Ring
                            Transform.rotate(
                              angle: -_rotationController.value * 4 * 3.1415926535,
                              child: Container(
                                width: 125,
                                height: 125,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                                    width: 1.5,
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Positioned(
                                      bottom: 12,
                                      right: 12,
                                      child: Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFFF59E0B), shape: BoxShape.circle)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Core Central Shield Node
                            Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A).withValues(alpha: 0.8),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF3B82F6).withValues(alpha: 0.4),
                                    blurRadius: 30,
                                    spreadRadius: -2,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.terminal_rounded, // Next Gen developer-centric tech icon
                                size: 42, 
                                color: Color(0xFFF59E0B),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 40),
                    
                    // High-Tech Crisp Typography Array
                    Text(
                      "TO GURU",
                      style: GoogleFonts.orbitron(
                        fontSize: 36, 
                        fontWeight: FontWeight.w900, 
                        color: Colors.white, 
                        letterSpacing: 6,
                        shadows: [
                          Shadow(color: const Color(0xFF3B82F6).withValues(alpha: 0.5), blurRadius: 15),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "PADHO • SAMJHO • SAFAL BANO",
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 12, 
                        fontWeight: FontWeight.w600, 
                        color: Colors.white.withValues(alpha: 0.5), 
                        letterSpacing: 3,
                      ),
                    ),
                    const SizedBox(height: 64),
                    
                    // Linear Pulse Micro-Loader
                    SizedBox(
                      width: 140,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: const LinearProgressIndicator(
                          backgroundColor: Color(0xFF0F172A),
                          color: Color(0xFF3B82F6),
                          minHeight: 3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// METRIC STARTUP ERROR SCREEN
// ============================================================================
class StartupErrorScreen extends StatelessWidget {
  final String errorMessage;
  final VoidCallback onRetry;

  const StartupErrorScreen({super.key, required this.errorMessage, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020617),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.3), width: 1.5),
              boxShadow: [
                BoxShadow(color: const Color(0xFFEF4444).withValues(alpha: 0.1), blurRadius: 40),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.1), 
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.bolt_rounded, size: 44, color: Color(0xFFEF4444)),
                ),
                const SizedBox(height: 24),
                Text(
                  "BOOT SECTOR FAULT",
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 20, 
                    fontWeight: FontWeight.bold, 
                    color: Colors.white, 
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "System sequence could not initialize standard local nodes. Check data storage layer integrity.",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF94A3B8), height: 1.5), // Fixed 'Colors.slate.shade400'
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF020617), 
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                  ),
                  child: Text(
                    "LOG DATA: $errorMessage", 
                    textAlign: TextAlign.left, 
                    style: GoogleFonts.jetBrainsMono(fontSize: 11, color: const Color(0xFFEF4444)),
                  ),
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: const BorderSide(color: Color(0xFF334155)), // Fixed 'Colors.slate.shade700'
                          ),
                        ),
                        onPressed: () => SystemNavigator.pop(),
                        child: Text("TERMINATE", style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.bold, color: const Color(0xFF94A3B8), letterSpacing: 1)), // Fixed 'Colors.slate.shade400'
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: onRetry,
                        child: Text("REBOOT", style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.bold, letterSpacing: 1)),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// SYSTEM ENGINE THEME ENGINE SETUP
// ============================================================================
class CyberTheme {
  static ThemeData get darkEngineTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF3B82F6), // Electric Cyber Blue
        secondary: Color(0xFFF59E0B), // Plasma Amber
        surface: Color(0xFF0F172A), // Dark Slate Panels
        error: Color(0xFFEF4444), // Critical Alert Crimson
      ),
      scaffoldBackgroundColor: const Color(0xFF020617),
      textTheme: GoogleFonts.spaceGroteskTextTheme(ThemeData.dark().textTheme),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFF020617),
        foregroundColor: Colors.white,
        titleTextStyle: GoogleFonts.spaceGrotesk(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.5),
      ),
    );
  }
}

// ============================================================================
// HIGH PERFORMANCE PHYSICS SCROLL BEHAVIOR
// ============================================================================
class PremiumScrollBehavior extends ScrollBehavior {
  const PremiumScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
  }

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) {
    return child;
  }
}