// lib/main.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // <--- NEW: Import for SystemNavigator
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart'; // <--- NEW: Import audioplayers
import 'game_screen.dart';
import 'game_over_screen.dart';
import 'game_components.dart';

void main() {
  // Ensure Flutter binding is initialized before using shared_preferences/audioplayers
  WidgetsFlutterBinding.ensureInitialized();
  runApp(LikayBatoApp());
}

class LikayBatoApp extends StatelessWidget {
// ... (LikayBatoApp remains the same)
// ... (The rest of LikayBatoApp build method remains the same)
// ...
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Likay Bato',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF6C8EAB),
        textTheme: ThemeData.dark().textTheme.apply(
          fontFamily: 'ComicSans', // Replace with your actual custom font!
          bodyColor: const Color(0xFF2D2D2D),
          displayColor: const Color(0xFF2D2D2D),
        ).copyWith(
          headlineLarge: const TextStyle(
            fontSize: 40,
            color: Color(0xFFFFD700),
            fontWeight: FontWeight.w900,
          ),
        ),
        // Elevated button theme is ALREADY defined for the consistent style
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFF7F7F7),
            foregroundColor: const Color(0xFF2D2D2D),
            minimumSize: const Size(200, 70),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
              side: const BorderSide(
                color: Color(0xFF2D2D2D),
                width: 4,
              ),
            ),
            elevation: 8,
            shadowColor: const Color(0xFF2D2D2D),
          ),
        ),
      ),
      home: const MenuScreen(),
    );
  }
}

// -----------------------------------------------------------------------------
// MENU SCREEN IMPLEMENTATION
// -----------------------------------------------------------------------------

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> with SingleTickerProviderStateMixin {
  int highScore = 0;

  // BGM Player for Menu/Game
  final AudioPlayer bgmPlayer = AudioPlayer(); // <--- NEW: BGM Player instance

  late AnimationController _idleController;
  late Animation<double> _idleBobAnimation;

  @override
  void initState() {
    super.initState();
    loadHighScore();
    playBGM(); // <--- NEW: Start background music

    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _idleBobAnimation = Tween<double>(begin: 0.0, end: -10.0).animate(
      CurvedAnimation(
        parent: _idleController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    bgmPlayer.stop(); // Stop the music
    bgmPlayer.dispose(); // Dispose of the player
    _idleController.dispose();
    super.dispose();
  }

  Future<void> playBGM() async {
    // You'll need to add an audio file named 'bgm.mp3' or similar
    // to your 'assets/sounds' folder.
    await bgmPlayer.setReleaseMode(ReleaseMode.loop);
    await bgmPlayer.play(AssetSource('sounds/bgm.mp3'));
  }

  // --- Other methods (loadHighScore, menuButton, navigateToScoreScreen, etc.) remain the same ---
  Future<void> loadHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    highScore = prefs.getInt('highScore') ?? 0;
  }

  Widget menuButton(String text, IconData icon, VoidCallback onTap) {
    final size = MediaQuery.of(context).size;
    final double buttonWidth = size.width * (size.height < 600 ? 0.75 : 0.8); // <--- ENHANCED: Responsive button width
    final double buttonHeight = size.height < 600 ? 55 : 60; // <--- ENHANCED: Responsive button height
    final double iconSize = size.height < 600 ? 24 : 30; // <--- ENHANCED: Responsive icon size
    final double fontSize = size.height < 600 ? 18 : 22; // <--- ENHANCED: Responsive font size
    
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ElevatedButton.icon(
        icon: Icon(icon, size: iconSize),
        label: Text(
          text,
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
        ),
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFF7F7F7),
          foregroundColor: const Color(0xFF2D2D2D),
          minimumSize: Size(buttonWidth, buttonHeight), // <--- ENHANCED: Responsive sizing
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: const BorderSide(
              color: Color(0xFF2D2D2D),
              width: 4,
            ),
          ),
          elevation: 8,
        ),
      ),
    );
  }

  void navigateToScoreScreen() {
    loadHighScore();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFFFFF7E0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: Color(0xFF2D2D2D), width: 3),
        ),
        title: const Text(
          'PINAKATAAS NGA ISKOR',
          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2D2D2D)),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Imong Labing Maayo:',
              style: TextStyle(color: Color(0xFF2D2D2D), fontSize: 18),
            ),
            const SizedBox(height: 10),
            Text(
              '$highScore',
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.w900,
                color: Color(0xFFD30000),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Sira',
              style: TextStyle(color: Color(0xFF75A2FF), fontWeight: FontWeight.bold),
            ),
          )
        ],
      ),
    );
  }

  void _exitApp() {
    if (!mounted) return;
    exit(0);
  }

  Future<void> _confirmExit() async {
    if (!mounted) return;

    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFFFFF7E0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: Color(0xFF2D2D2D), width: 3),
        ),
        title: const Text(
          'Gawas?',
          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2D2D2D)),
        ),
        content: const Text(
          'Sigurado ka nga gusto ka mogawas sa app?',
          style: TextStyle(color: Color(0xFF2D2D2D)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Dili',
              style: TextStyle(color: Color(0xFF75A2FF), fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Oo',
              style: TextStyle(color: Color(0xFFD30000), fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (shouldExit != true) return;

    try {
      await bgmPlayer.stop();
    } catch (_) {}

    _exitApp();
  }

  // NOTE: Settings/Sound button logic updated to control BGM
  Widget _buildSettingsButton() {
    return IconButton(
      icon: Icon(bgmPlayer.state == PlayerState.playing ? Icons.volume_up : Icons.volume_off, size: 36), // <--- Icon changes based on state
      color: const Color(0xFFFFF7E0),
      onPressed: () {
        if (bgmPlayer.state == PlayerState.playing) {
          bgmPlayer.pause();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Music Paused!')),
          );
        } else {
          bgmPlayer.resume();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Music Resumed!')),
          );
        }
        if (mounted) { // <--- FIX: Check mounted before setState
          setState(() {}); // Update the icon
        }
      },
    );
  }

  void _showAboutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFFFFF7E0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: Color(0xFF2D2D2D), width: 3),
        ),
        title: const Text(
          'Mahitungod sa Likay Bato',
          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2D2D2D), fontSize: 22),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                '🎮 TUMONG SA DULA:',
                style: TextStyle(
                  color: Color(0xFFD30000),
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Likaya ang mga naghulog nga bato ug mabuhi kutob sa imong mahimo!',
                style: TextStyle(color: Color(0xFF2D2D2D), fontSize: 15),
              ),
              SizedBox(height: 16),
              Text(
                '🕹️ UNSAON PAGDULA:',
                style: TextStyle(
                  color: Color(0xFFD30000),
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '👉 I-swipe o i-drag ang karakter paingon sa wala ug tuo\n'
                '❤️ Adunay 3 ka buhat (lives) - ayaw paigo sa bato!\n'
                '⏱️ Mas dugay ka mabuhi, mas motaas ang iskor\n'
                '🔥 Mas paspas ug daghan ang bato samtang molabay ang oras',
                style: TextStyle(color: Color(0xFF2D2D2D), fontSize: 14, height: 1.5),
              ),
              SizedBox(height: 16),
              Text(
                '⭐ MGA ESPESYAL NGA BATO:',
                style: TextStyle(
                  color: Color(0xFFD30000),
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '🟢 Berde nga Bato - Shield power-up! (+50 puntos)\n'
                '🟤 Brown nga Bato - Hinay ang lihok sulod 3 segundos\n'
                '⚪ Puti nga Bato - Regular nga bato, likaya kini!',
                style: TextStyle(color: Color(0xFF2D2D2D), fontSize: 14, height: 1.5),
              ),
              SizedBox(height: 16),
              Text(
                '🏆 MGA TIPS:',
                style: TextStyle(
                  color: Color(0xFFD30000),
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '✨ Near miss bonus - Likay sa bato og duol para sa extra puntos!\n'
                '🔗 Combo system - Sunod-sunod nga near miss para sa mas taas nga iskor\n'
                '🛡️ Shield - Protektado ka sa usa ka bato\n'
                '📈 Stages - Mas lisud ang dula kada 500 puntos',
                style: TextStyle(color: Color(0xFF2D2D2D), fontSize: 14, height: 1.5),
              ),
              SizedBox(height: 16),
              Text(
                'Maayo nga swerte! 🎉',
                style: TextStyle(
                  color: Color(0xFF5EDC5E),
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'OK!',
              style: TextStyle(color: Color(0xFFD30000), fontWeight: FontWeight.bold, fontSize: 18),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildDecorativePanel(Color color, double size, Alignment alignment, double offset) {
    return Align(
      alignment: alignment,
      child: CartoonPanel(
        width: size,
        height: size / 2,
        backgroundColor: color,
        shadowOffset: offset,
        child: Container(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isSmallHeight = size.height < 700;
    final double titleFontSize = size.height < 600 ? 36 : (size.height < 700 ? 42 : 56); // <--- ENHANCED: Better mobile responsiveness
    final double titlePaddingH = size.height < 600 ? 12 : (size.height < 700 ? 16 : 24); // <--- ENHANCED: Better mobile responsiveness
    final double groundHeight = size.height * 0.18;
    final double playerSize = size.width * (size.height < 600 ? 0.28 : 0.32); // <--- ENHANCED: Responsive player size
    final double panelWidth = size.width * (size.height < 600 ? 0.9 : 0.8); // <--- ENHANCED: Better mobile responsiveness
    final double panelHeight = size.height < 600 ? 360 : (size.height < 700 ? 400 : 440); // <--- ENHANCED: Increased to fit all 4 buttons

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF88B9E8), // Lighter sky top
              Color(0xFF6C8EAB), // Original base color
            ],
          ),
        ),
        child: Stack(
          children: [
            // --- NEW: DECORATIVE BACKGROUND WIDGETS ---
            _buildDecorativePanel(
              const Color(0xFFFFF7E0), 120, // Soft yellow "cloud"
              const Alignment(-0.95, -0.75), 4,
            ),
            _buildDecorativePanel(
              const Color(0xFFB3E5FC), 160, // Light blue highlight
              const Alignment(0.85, -0.35), 5,
            ),
            _buildDecorativePanel(
              const Color(0xFF5EDC5E), 110, // Green accent
              const Alignment(0.75, 0.85), 4,
            ),

            // Subtle "ground" strip at the bottom to ground the character
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                height: groundHeight,

                decoration: const BoxDecoration(
                  color: Color(0xFF3E5E6F),
                  border: Border(
                    top: BorderSide(color: Color(0xFF2D2D2D), width: 4),
                  ),
                ),
              ),
            ),

            // --- TOP Title/Slogan with Player Logo ---
            Positioned(
              top: isSmallHeight ? 40 : 60,
              left: 20,
              right: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Title Container
                  Flexible(
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: titlePaddingH, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7E0),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Color(0xFF2D2D2D), width: 4),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0xFF2D2D2D),
                            offset: Offset(4, 4),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: Text(
                          'LIKAY BATO',
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.visible,
                          style: TextStyle(
                            fontSize: titleFontSize,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3,
                            color: Color(0xFF2D2D2D),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Player Logo (Animated)
                  AnimatedBuilder(
                    animation: _idleBobAnimation,
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _idleBobAnimation.value),
                        child: child,
                      );
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/player.png',
                          width: playerSize * 0.6, // Smaller for logo positioning
                          height: playerSize * 0.6,
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7E0),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Color(0xFF2D2D2D), width: 2),
                          ),
                          child: const Text(
                            'Andam na ka?',
                            style: TextStyle(
                              color: Color(0xFF2D2D2D),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // --- MENU BUTTONS + HIGH SCORE PANEL (CENTERED COLUMN) ---
            Center(
              child: Padding(
                padding: EdgeInsets.only(top: size.height < 600 ? 100 : (size.height < 700 ? 130 : 150)), // <--- ENHANCED: Better mobile spacing
                child: CartoonPanel(
                  width: panelWidth,
                  height: panelHeight,

                  backgroundColor: const Color(0xFFFFF7E0),
                  shadowOffset: 6,
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Small high score badge inside the panel
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.emoji_events_rounded, color: Color(0xFFD30000)),
                            const SizedBox(width: 6),
                            Text(
                              'Labing taas nga iskor: $highScore',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2D2D2D),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      // 1. START GAME (Dula) - PAUSE BGM ON START
                      menuButton('Sugdi ang Dula', Icons.play_arrow_rounded, () async {
                        if (mounted) {
                          bgmPlayer.pause(); // <--- NEW: Pause BGM when starting game
                        }

                        final resultScore = await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const GameScreen()),
                        );

                        if (mounted) {
                          bgmPlayer.resume(); // <--- NEW: Resume BGM when returning from GameScreen
                        }

                        if (resultScore != null && resultScore is int) {
                          await Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => GameOverScreen(finalScore: resultScore),
                            ),
                          );
                        }

                        await loadHighScore();
                        if (mounted) { // <--- FIX: Check mounted before setState
                          setState(() {});
                        }
                      }),

                      // 2. SCORE (Iskor)
                      menuButton('Iskor', Icons.score, () {
                        if (mounted) { // <--- FIXED: Check mounted before navigation
                          navigateToScoreScreen();
                        }
                      }),

                      // 3. ABOUT/INFO
                      menuButton('Bahin sa Duwa', Icons.info_outline, () {
                        if (mounted) { // <--- FIXED: Check mounted before navigation
                          _showAboutDialog(context);
                        }
                      }),

                      // 4. EXIT (Gawas)
                      menuButton('Gawas', Icons.exit_to_app_rounded, () {
                        if (mounted) { // <--- FIXED: Check mounted before exit
                          // Exit application
                          _confirmExit();
                        }
                      }),
                    ],
                  ),
                ),
              ),
            ),

            // --- UTILITY WIDGET: SETTINGS/SOUND BUTTON (Top-Left) ---
            Positioned(
              left: 20,
              top: 15,
              child: _buildSettingsButton(),
            ),
          ],
        ),
      ),
    );
  }
}