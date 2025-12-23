// lib/game_over_screen.dart

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart'; // <--- NEW: Import audioplayers
// Assuming your files are in the lib folder:
import 'game_components.dart';
import 'game_screen.dart';
import 'main.dart'; // <--- CRUCIAL FIX 1: Import main.dart to access MenuScreen

class GameOverScreen extends StatefulWidget {
  final int finalScore;

  const GameOverScreen({super.key, required this.finalScore});

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen> with SingleTickerProviderStateMixin {
  int highScore = 0;
  bool isNewHighScore = false;

  // BGM Player for GameOverScreen
  final AudioPlayer bgmPlayer = AudioPlayer(); // <--- NEW: BGM Player instance

  // Animation for the "NEW RECORD" text
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    loadHighScoreAndCheck();
    playBGM(); // <--- NEW: Start background music

    // Setup Animation Controller for High Score effect
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.elasticOut,
      ),
    );
  }

  @override
  void dispose() {
    bgmPlayer.stop(); // Stop the music
    bgmPlayer.dispose(); // Dispose of the player
    _controller.dispose();
    super.dispose();
  }

  Future<void> playBGM() async {
    // Play the same background music as MenuScreen
    await bgmPlayer.setReleaseMode(ReleaseMode.loop);
    await bgmPlayer.play(AssetSource('sounds/bgm.mp3'));
  }

  Future<void> loadHighScoreAndCheck() async {
    final prefs = await SharedPreferences.getInstance();
    int existingHighScore = prefs.getInt('highScore') ?? 0;

    if (widget.finalScore > existingHighScore) {
      await prefs.setInt('highScore', widget.finalScore);
      isNewHighScore = true;
      highScore = widget.finalScore;

      // Start the animation when a new high score is confirmed
      _controller.forward();
    } else {
      highScore = existingHighScore;
      isNewHighScore = false;
    }

    if (mounted) {
      setState(() {});
    }
  }

  // Helper function for buttons
  Widget menuButton(String text, IconData icon, VoidCallback onTap, {double? customWidth}) {
    final size = MediaQuery.of(context).size;
    final bool isSmallScreen = size.height < 700;
    final bool isVerySmallScreen = size.height < 600;
    
    final double buttonWidth = customWidth ?? (size.width * (isVerySmallScreen ? 0.7 : 0.8));
    final double iconSize = isVerySmallScreen ? 24 : (isSmallScreen ? 27 : 30);
    final double fontSize = isVerySmallScreen ? 18 : (isSmallScreen ? 20 : 22);
    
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
          minimumSize: Size(buttonWidth, 60),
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

  Widget _buildResultIcon() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: isNewHighScore
          ? const Icon(
        Icons.emoji_events, // <--- ENHANCED: Trophy emoji icon
        size: 80,
        color: Color(0xFFFFD700),
        shadows: [
          Shadow(color: Color(0xFF2D2D2D), offset: Offset(5, 5), blurRadius: 0),
        ],
      )
          : const Icon(
        Icons.sentiment_very_dissatisfied, // <--- ENHANCED: More dramatic sad face
        size: 80,
        color: Color(0xFF75A2FF),
        shadows: [
          Shadow(color: Color(0xFF2D2D2D), offset: Offset(5, 5), blurRadius: 0),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isSmallScreen = size.height < 700;
    final bool isVerySmallScreen = size.height < 600;
    
    // <--- ENHANCED: Responsive sizing for mobile
    final double titleFontSize = isVerySmallScreen ? 35 : (isSmallScreen ? 40 : 45);
    final double highScoreFontSize = isVerySmallScreen ? 40 : (isSmallScreen ? 48 : 55);
    final double iconSize = isVerySmallScreen ? 60 : (isSmallScreen ? 70 : 80);
    final double sideIconSize = isVerySmallScreen ? 30 : (isSmallScreen ? 35 : 40);
    final double buttonWidth = size.width * (isVerySmallScreen ? 0.7 : 0.8);
    
    return Scaffold(
      body: Center(
        child: Container(
          width: double.infinity,
          color: const Color(0xFF6C8EAB),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // --- RESULT ICON ---
              _buildResultIcon(),

              // 1. CARTOON TITLE with Visual Effects (UNCHANGED)
              ScaleTransition(
                scale: isNewHighScore ? _scaleAnimation : const AlwaysStoppedAnimation(1.0),
                child: CartoonPanel(
                  width: size.width * (isVerySmallScreen ? 0.92 : 0.85),
                  height: isVerySmallScreen ? 80 : (isSmallScreen ? 90 : 100),
                  backgroundColor: const Color(0xFFFFF7E0),
                  shadowOffset: 6,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (!isNewHighScore)
                              Icon(
                                Icons.whatshot,
                                color: const Color(0xFFD30000),
                                size: sideIconSize,
                                shadows: const [
                                  Shadow(color: Color(0xFF2D2D2D), offset: Offset(2, 2)),
                                ],
                              ),

                            const SizedBox(width: 10),

                            Text(
                              isNewHighScore ? '🏆 BAG-ONG REKORD! 🏆' : '💀 DUWA NAHUMAN! 💀',
                              style: TextStyle(
                                fontSize: highScoreFontSize,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                                color: isNewHighScore
                                    ? const Color(0xFFFFD700)
                                    : const Color(0xFFD30000),
                                shadows: const [
                                  Shadow(
                                    color: Color(0xFF2D2D2D),
                                    offset: Offset(5, 5),
                                    blurRadius: 0,
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 10),

                            if (!isNewHighScore)
                              Icon(
                                Icons.whatshot,
                                color: const Color(0xFFD30000),
                                size: sideIconSize,
                                shadows: const [
                                  Shadow(color: Color(0xFF2D2D2D), offset: Offset(2, 2)),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // 2. SCORE WIDGET (Using CartoonPanel) (UNCHANGED)
              CartoonPanel(
                width: 320,
                height: 180,
                backgroundColor: isNewHighScore
                    ? const Color(0xFF5EDC5E)
                    : const Color(0xFFFFE57F),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isNewHighScore
                          ? 'IMONG BAG-ONG ISKOR:'
                          : 'IMONG ISKOR:',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D2D2D),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${widget.finalScore}',
                      style: const TextStyle(
                        fontSize: 65,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFD30000),
                      ),
                    ),
                    const SizedBox(height: 5),
                    if (!isNewHighScore)
                      Text(
                        'High Score: $highScore',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF2D2D2D),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // 3. ACTION BUTTONS
              menuButton('Dula Pag-usab', Icons.replay_circle_filled_rounded, () {
                // Navigates back to the GameScreen to start a new game
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const GameScreen()),
                );
              }),

              menuButton('Menu', Icons.home_rounded, () {
                // CRUCIAL FIX 2: Use pushAndRemoveUntil to guarantee a return to the root MenuScreen
                // This replaces all current routes with a fresh MenuScreen.
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const MenuScreen()),
                      (Route<dynamic> route) => false, // This predicate ensures ALL routes are removed
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}