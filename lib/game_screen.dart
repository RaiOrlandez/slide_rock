// lib/game_screen.dart

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'rock_manager.dart';

// You need to import the MenuScreen to navigate back without crashing.
// Assuming MenuScreen is in main.dart:
import 'main.dart'; // REQUIRED: Imports MenuScreen for navigation

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  double playerX = 0.0;
  int score = 0;
  int highScore = 0;

  double rockSpeed = 0.02;
  double playerMovementFactor = 150.0; // Base drag sensitivity - Reduced for faster response
  double baseMovementFactor = 150.0; // <--- NEW: Store base sensitivity for calculations
  int currentStage = 1;
  double spawnRateInterval = 60.0; // Ticks between spawns

  // NEW DEBUFF STATE: Mud Rock
  bool isMudded = false;
  Timer? mudTimer;

  // NEW GAMEPLAY MECHANICS
  int combo = 0;
  int maxCombo = 0;
  bool hasShield = false;
  Timer? shieldTimer;
  int lives = 3;
  double playerSize = 1.0;
  bool isInvulnerable = false;
  Timer? invulnerabilityTimer;

  // Animation for background elements
  late AnimationController _bgAnimationController;
  late Animation<double> _cloudAnimation;
  late AnimationController _playerAnimationController;
  late Animation<double> _playerPulseAnimation;

  // Stage-based background colors (2D cartoon style)
  final List<Color> stageColors = [
    const Color(0xFF87CEEB), // Sky blue - Stage 1
    const Color(0xFF98D8C8), // Mint green - Stage 2
    const Color(0xFFDDA0DD), // Plum - Stage 3
  ];

  late Timer gameTimer;
  final AudioPlayer audioPlayer = AudioPlayer(); // Audio player for SFX (Hit/Dodge)
  final AudioPlayer bgmPlayer = AudioPlayer(); // BGM Player instance

  final List<String> rockImages = [
    'assets/images/rock1.png',
    'assets/images/rock2.png',
    'assets/images/rock3.png',
  ];

  late RockManager rockManager;

  // State for pop-up text (Near Miss/PowerUp bonus)
  String? floatingText;
  double floatingTextOpacity = 0.0;

  // Bonus Constants
  static const double nearMissThreshold = 0.25;
  static const int nearMissBonus = 5;

  // --- WIDGET HELPER FOR PAUSE MENU (Enhanced Styling) ---
  Widget pauseButton(String text, IconData icon, VoidCallback onTap, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ElevatedButton.icon(
        icon: Icon(icon, size: 28),
        label: Text(
          text,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: const Color(0xFF2D2D2D),
          minimumSize: const Size(220, 60),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(
              color: Color(0xFF2D2D2D),
              width: 3,
            ),
          ),
          elevation: 6,
        ),
      ),
    );
  }
  // --- END WIDGET HELPER ---


  @override
  void initState() {
    rockManager = RockManager(rockImages);

    // Initialize background animation
    _bgAnimationController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    );
    _cloudAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _bgAnimationController, curve: Curves.linear),
    );
    _bgAnimationController.repeat();

    // Initialize player animation
    _playerAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _playerPulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _playerAnimationController, curve: Curves.elasticOut),
    );

    super.initState();
    loadHighScore();
    playBGM(); // Start background music
    startGame();
  }

  @override
  void dispose() {
    gameTimer?.cancel();
    mudTimer?.cancel();
    shieldTimer?.cancel();
    invulnerabilityTimer?.cancel();
    bgmPlayer.stop(); // Stop the music
    bgmPlayer.dispose(); // Dispose of the player
    _bgAnimationController.dispose();
    _playerAnimationController.dispose();
    super.dispose();
  }

  Future<void> playBGM() async {
    // Play the game-specific background music
    try {
      await bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await bgmPlayer.setPlayerMode(PlayerMode.mediaPlayer);
      await bgmPlayer.setVolume(0.6);
      await bgmPlayer.play(AssetSource('sounds/bgm_game.mp3'));
    } catch (e) {
      // Fallback to default BGM if game-specific track not found
      await bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await bgmPlayer.setPlayerMode(PlayerMode.mediaPlayer);
      await bgmPlayer.setVolume(0.6);
      await bgmPlayer.play(AssetSource('sounds/bgm.mp3'));
    }
  }

  Future<void> loadHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    highScore = prefs.getInt('highScore') ?? 0;
  }

  Future<void> saveHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    if (score > highScore) {
      await prefs.setInt('highScore', score);
    }
  }

  void playHitSound() async {
    try {
      await audioPlayer.stop();
      await audioPlayer.setPlayerMode(PlayerMode.lowLatency);
      await audioPlayer.setVolume(1.0);
      await audioPlayer.play(AssetSource('sounds/hit.wav'));
    } catch (e) {
      // Ignore if sound fails to play
    }
  }

  void playDodgeSound() async {
    try {
      await audioPlayer.stop();
      await audioPlayer.setPlayerMode(PlayerMode.lowLatency);
      await audioPlayer.setVolume(1.0);
      await audioPlayer.play(AssetSource('sounds/dodge.wav'));
    } catch (e) {
      // Ignore if sound fails to play
    }
  }

  void showBonusText(String text) {
    setState(() {
      floatingText = text;
      floatingTextOpacity = 1.0;
    });

    Timer(const Duration(milliseconds: 700), () {
      if (mounted) {
        setState(() {
          floatingTextOpacity = 0.0;
        });
      }
    });
  }

  // Function to apply Mud Rock effect
  void applyMudEffect() {
    if (isMudded) return; // Don't stack the effect

    setState(() {
      isMudded = true;
      // Slower movement factor = higher division, resulting in smaller steps
      playerMovementFactor = 400.0;
    });

    // Set a timer to remove the effect after 3 seconds
    mudTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          isMudded = false;
          playerMovementFactor = 150.0; // Restore speed
        });
      }
    });
  }

  // Function to update difficulty stage
  void updateStageDifficulty() {
    int newStage = (score ~/ 500) + 1; // Change stage every 500 points

    if (newStage > currentStage) {
      currentStage = newStage.clamp(1, stageColors.length); // Max 3 stages for now

      // Increase spawn rate (more rocks)
      spawnRateInterval = (spawnRateInterval - 10).clamp(20, 60);

      // Display stage change feedback (optional)
      showBonusText('STAGE ${currentStage}!');
    }
  }

  void startGame() {
    // Reset initial state
    score = 0;
    rockSpeed = 0.02;
    currentStage = 1;
    spawnRateInterval = 60.0;
    playerMovementFactor = 150.0;
    isMudded = false;
    mudTimer?.cancel();
    rockManager.activeRocks.clear();

    // Reset new gameplay mechanics
    combo = 0;
    maxCombo = 0;
    hasShield = false;
    lives = 3;
    playerSize = 1.0;
    isInvulnerable = false;
    shieldTimer?.cancel();
    invulnerabilityTimer?.cancel();

    // Start the game update timer
    gameTimer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        updateStageDifficulty(); // Check and update difficulty

        rockManager.update(rockSpeed, playerX);

        if (timer.tick % spawnRateInterval.toInt() == 0) {
          rockManager.spawnRock();
        }

        // --- NEAR MISS CHECK & CLEANUP ---
        final finishedRocks = rockManager.getRocksToCleanup();
        for (var rock in finishedRocks) {
          if (rock.minDistanceToPlayer < nearMissThreshold) {
            combo++; // Increase combo
            score += nearMissBonus + (combo > 3 ? 5 : 0); // Bonus points for high combo
            maxCombo = combo > maxCombo ? combo : maxCombo;
            showBonusText('+${nearMissBonus + (combo > 3 ? 5 : 0)} COMBO x$combo!');
            _playerAnimationController.forward().then((_) => _playerAnimationController.reset());
          }
        }

        // --- COLLISION CHECK ---
        var rocksToHit = <Rock>[];
        for (var rock in rockManager.activeRocks) {
          final adjustedHitbox = 0.2 * playerSize; // Dynamic hitbox based on player size
          if (rock.y > 0.8 && (playerX - rock.x).abs() < adjustedHitbox) {
            rocksToHit.add(rock);
          }
        }

        // Process collisions
        for (var rock in rocksToHit) {
          rockManager.activeRocks.remove(rock); // Always remove the object on impact

          if (isInvulnerable) {
            // Skip damage if invulnerable
            continue;
          }

          if (rock.type == RockType.powerUp) {
            // POWER UP EFFECT - Enhanced
            score += 50;
            rockSpeed = (rockSpeed - 0.005).clamp(0.01, 0.1);
            activateShield(); // New shield mechanic
            showBonusText('SHIELD UP! +50');
            playDodgeSound();
            combo += 2; // Power-up increases combo
          } else if (rock.type == RockType.mudRock) {
            // MUD ROCK EFFECT - Enhanced
            applyMudEffect();
            showBonusText('SLOW!');
            combo = 0; // Reset combo on mud
          } else {
            // REGULAR ROCK - Enhanced damage system
            if (hasShield) {
              hasShield = false;
              shieldTimer?.cancel();
              showBonusText('SHIELD BLOCKED!');
              playDodgeSound();
              score += 10; // Bonus for blocking with shield
            } else {
              lives--;
              combo = 0; // Reset combo on hit
              activateInvulnerability(); // Brief invulnerability

              if (lives <= 0) {
                timer.cancel();
                playHitSound();
                saveHighScore();
                Navigator.pop(context, score);
                return;
              } else {
                showBonusText('LIVES: $lives');
                playHitSound();
              }
            }
          }
        }

        score++;
        rockSpeed += 0.0002;
      });
    });
  }

  void resumeGame() {
    // Resume the game timer without resetting score or game state
    gameTimer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        updateStageDifficulty(); // Check and update difficulty

        rockManager.update(rockSpeed, playerX);

        if (timer.tick % spawnRateInterval.toInt() == 0) {
          rockManager.spawnRock();
        }

        // --- NEAR MISS CHECK & CLEANUP ---
        final finishedRocks = rockManager.getRocksToCleanup();
        for (var rock in finishedRocks) {
          if (rock.minDistanceToPlayer < nearMissThreshold) {
            combo++; // Increase combo
            score += nearMissBonus + (combo > 3 ? 5 : 0); // Bonus points for high combo
            maxCombo = combo > maxCombo ? combo : maxCombo;
            showBonusText('+${nearMissBonus + (combo > 3 ? 5 : 0)} COMBO x$combo!');
            _playerAnimationController.forward().then((_) => _playerAnimationController.reset());
          }
        }

        // --- COLLISION CHECK ---
        var rocksToHit = <Rock>[];
        for (var rock in rockManager.activeRocks) {
          final adjustedHitbox = 0.2 * playerSize; // Dynamic hitbox based on player size
          if (rock.y > 0.8 && (playerX - rock.x).abs() < adjustedHitbox) {
            rocksToHit.add(rock);
          }
        }

        // Process collisions
        for (var rock in rocksToHit) {
          rockManager.activeRocks.remove(rock); // Always remove the object on impact

          if (isInvulnerable) {
            // Skip damage if invulnerable
            continue;
          }

          if (rock.type == RockType.powerUp) {
            // POWER UP EFFECT - Enhanced
            score += 50;
            rockSpeed = (rockSpeed - 0.005).clamp(0.01, 0.1);
            activateShield(); // New shield mechanic
            showBonusText('SHIELD UP! +50');
            playDodgeSound();
            combo += 2; // Power-up increases combo
          } else if (rock.type == RockType.mudRock) {
            // MUD ROCK EFFECT - Enhanced
            applyMudEffect();
            showBonusText('SLOW!');
            combo = 0; // Reset combo on mud
          } else {
            // REGULAR ROCK - Enhanced damage system
            if (hasShield) {
              hasShield = false;
              shieldTimer?.cancel();
              showBonusText('SHIELD BLOCKED!');
              playDodgeSound();
              score += 10; // Bonus for blocking with shield
            } else {
              lives--;
              combo = 0; // Reset combo on hit
              activateInvulnerability(); // Brief invulnerability

              if (lives <= 0) {
                timer.cancel();
                playHitSound();
                saveHighScore();
                Navigator.pop(context, score);
                return;
              } else {
                showBonusText('LIVES: $lives');
                playHitSound();
              }
            }
          }
        }

        score++;
        rockSpeed += 0.0002;
      });
    });
  }

  void activateShield() {
    hasShield = true;
    shieldTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() {
          hasShield = false;
        });
      }
    });
  }

  void activateInvulnerability() {
    isInvulnerable = true;
    invulnerabilityTimer = Timer(const Duration(milliseconds: 1000), () {
      if (mounted) {
        setState(() {
          isInvulnerable = false;
        });
      }
    });
  }

  // --- REFACTORED AND ENHANCED PAUSE DIALOG ---
  void _showPauseDialog() {
    gameTimer.cancel(); // Pause the game timer
    bgmPlayer.pause(); // Pause BGM when dialog opens

    showDialog(
      context: context,
      barrierDismissible: false, // Force user to use the buttons
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFFF7E0),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
              side: const BorderSide(color: Color(0xFF2D2D2D), width: 3)),
          title: const Text(
              'GIHUNONG ANG DULA',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF2D2D2D),
                fontWeight: FontWeight.bold,
                fontSize: 26,
              )
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                  'Unsa ang imong gusto buhaton?',
                  style: TextStyle(color: Color(0xFF2D2D2D), fontSize: 18)
              ),
              // Current Score inside the Pause Dialog (New enhancement)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                    'Iskor: $score',
                    style: const TextStyle(
                        color: Color(0xFFD30000),
                        fontWeight: FontWeight.w900,
                        fontSize: 30
                    )
                ),
              ),
            ],
          ),
          // Buttons arranged vertically using actionsPadding and Column
          actionsPadding: const EdgeInsets.only(bottom: 20, left: 10, right: 10),
          actions: <Widget>[
            Center(
              child: Column(
                children: [
                  // 1. CONTINUE
                  pauseButton('PADAYON', Icons.play_arrow_rounded, () {
                    Navigator.pop(context);
                    bgmPlayer.resume(); // Resume BGM when continuing
                    resumeGame(); // Resume game without resetting score
                  }, const Color(0xFF5EDC5E)), // Green

                  // 2. EXIT (Uses pushAndRemoveUntil for reliable menu return)
                  pauseButton('MENU (Gawas)', Icons.home_rounded, () async {
                    Navigator.pop(context); // Close the dialog first
                    await saveHighScore(); // Save score before exiting

                    // Navigate to MenuScreen and clear the entire stack below it
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const MenuScreen()),
                          (Route<dynamic> route) => false,
                    );
                  }, const Color(0xFF75A2FF)), // Blue
                ],
              ),
            ),
          ],
        );
      },
    );
  }
  // --- END PAUSE DIALOG ---

  // Build animated background clouds
  Widget _buildAnimatedClouds() {
    return AnimatedBuilder(
      animation: _cloudAnimation,
      builder: (context, child) {
        return Stack(
          children: [
            // Cloud 1
            Positioned(
              top: 100 + sin(_cloudAnimation.value * 50) * 20,
              left: -50 + (_cloudAnimation.value * 200),
              child: Container(
                width: 80,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            // Cloud 2
            Positioned(
              top: 150 + sin(_cloudAnimation.value * 50 + 100) * 15,
              right: -100 + (_cloudAnimation.value * 250),
              child: Container(
                width: 100,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
            ),
            // Cloud 3
            Positioned(
              top: 80 + sin(_cloudAnimation.value * 50 + 200) * 25,
              left: 100 + (_cloudAnimation.value * 150),
              child: Container(
                width: 60,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isSmallScreen = size.height < 700;
    final bool isVerySmallScreen = size.height < 600;
    
    // <--- ENHANCED: Responsive sizing for mobile
    final double scoreFontSize = isVerySmallScreen ? 24 : (isSmallScreen ? 26 : 28);
    final double labelFontSize = isVerySmallScreen ? 14 : (isSmallScreen ? 15 : 16);
    final double livesIconSize = isVerySmallScreen ? 18 : (isSmallScreen ? 20 : 20);
    final double comboFontSize = isVerySmallScreen ? 10 : (isSmallScreen ? 11 : 12);
    final double stageFontSize = isVerySmallScreen ? 16 : (isSmallScreen ? 17 : 18);
    final double pauseIconSize = isVerySmallScreen ? 32 : (isSmallScreen ? 36 : 40);
    
    // <--- ENHANCED: Responsive positioning
    final double topPadding = isVerySmallScreen ? 20 : (isSmallScreen ? 30 : 40);
    final double sidePadding = isVerySmallScreen ? 10 : 20;
    final double rightOffset = isVerySmallScreen ? 60 : 80;
    final double containerPadding = isVerySmallScreen ? 8 : 12;
    return Scaffold(
      body: GestureDetector(
        onHorizontalDragUpdate: (details) {
          setState(() {
            // <--- ENHANCED: Fast real-time swipe control for mobile
            final double responsiveFactor = isVerySmallScreen ? 0.6 : (isSmallScreen ? 0.7 : 1.0);
            final double adjustedMovement = baseMovementFactor * responsiveFactor;
            playerX += details.delta.dx / adjustedMovement;
            playerX = playerX.clamp(-1.0, 1.0);
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                stageColors[currentStage - 1],
                stageColors[currentStage - 1].withOpacity(0.7),
              ],
            ),
          ),
          child: Stack(
            children: [
              // Animated background clouds
              _buildAnimatedClouds(),

              // Ground strip
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B7355),
                    border: Border(
                      top: BorderSide(color: const Color(0xFF2D2D2D), width: 4),
                    ),
                  ),
                ),
              ),

              // 1. Enhanced Score Display with lives and combo
              Positioned(
                top: topPadding,
                left: sidePadding,
                child: Container(
                  padding: EdgeInsets.all(containerPadding), // <--- ENHANCED: Responsive padding
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7E0),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0xFF2D2D2D), width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF2D2D2D),
                        offset: Offset(3, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ISKOR:',
                        style: TextStyle(
                          color: const Color(0xFF2D2D2D),
                          fontSize: labelFontSize, // <--- ENHANCED: Responsive font size
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$score',
                        style: TextStyle(
                          color: const Color(0xFFD30000),
                          fontSize: scoreFontSize, // <--- ENHANCED: Responsive font size
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Lives display
                      Row(
                        children: [
                          Text(
                            'BUHAT:',
                            style: TextStyle(
                              color: const Color(0xFF2D2D2D),
                              fontSize: labelFontSize - 2, // <--- ENHANCED: Responsive font size
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ...List.generate(3, (index) => Icon(
                            index < lives ? Icons.favorite : Icons.favorite_border,
                            color: Colors.red,
                            size: livesIconSize, // <--- ENHANCED: Responsive icon size
                          )),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Combo display
                      if (combo > 0)
                        Text(
                          'COMBO x$combo',
                          style: TextStyle(
                            color: const Color(0xFF5EDC5E),
                            fontSize: comboFontSize, // <--- ENHANCED: Responsive font size
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // 2. Stage indicator
              Positioned(
                top: topPadding,
                right: rightOffset,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isVerySmallScreen ? 12 : 16, // <--- ENHANCED: Responsive padding
                    vertical: isVerySmallScreen ? 6 : 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7E0),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF2D2D2D), width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF2D2D2D),
                        offset: Offset(2, 2),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Text(
                    'YAPO $currentStage',
                    style: TextStyle(
                      color: const Color(0xFF2D2D2D),
                      fontSize: stageFontSize, // <--- ENHANCED: Responsive font size
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),

              // 3. Falling Rocks
              ...rockManager.activeRocks.map((rock) {
                return Align(
                  alignment: Alignment(rock.x, rock.y),
                  child: Container(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          offset: const Offset(2, 2),
                          blurRadius: 2,
                        ),
                      ],
                    ),
                    child: Image.asset(
                      rock.asset,
                      width: rock.width,
                      height: rock.height,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: rock.width,
                          height: rock.height,
                          decoration: BoxDecoration(
                            color: rock.type == RockType.powerUp
                                ? Colors.green
                                : (rock.type == RockType.mudRock
                                ? Colors.brown
                                : Colors.grey),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF2D2D2D), width: 2),
                          ),
                          child: Icon(
                            rock.type == RockType.powerUp
                                ? Icons.star
                                : (rock.type == RockType.mudRock
                                ? Icons.opacity
                                : Icons.circle),
                            color: Colors.white,
                            size: 30,
                          ),
                        );
                      },
                    ),
                  ),
                );
              }).toList(),

              // 4. Enhanced Player Character with visual effects
              Align(
                alignment: Alignment(playerX, 0.85),
                child: AnimatedBuilder(
                  animation: _playerPulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _playerPulseAnimation.value,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Player with shield/invulnerability effects
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: hasShield
                                    ? const Color(0xFF75A2FF) // Blue shield
                                    : (isInvulnerable
                                    ? Colors.white // White invulnerability
                                    : const Color(0xFF2D2D2D)),
                                width: hasShield ? 4 : 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: hasShield
                                      ? const Color(0xFF75A2FF).withOpacity(0.5)
                                      : Colors.black.withOpacity(0.3),
                                  offset: const Offset(2, 2),
                                  blurRadius: hasShield ? 8 : 3,
                                ),
                              ],
                            ),
                            child: Image.asset(
                              'assets/images/player.png',
                              width: 60,
                              height: 60,
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: Colors.blue,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: const Color(0xFF2D2D2D), width: 2),
                                  ),
                                  child: const Icon(
                                    Icons.person,
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                );
                              },
                            ),
                          ),
                          // Status indicators
                          if (isMudded)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF8B4513),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFF2D2D2D), width: 2),
                              ),
                              child: const Text(
                                  'MUD!',
                                  style: TextStyle(
                                      color: Color(0xFFFFF7E0),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold
                                  )
                              ),
                            ),
                          if (hasShield)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF75A2FF),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFF2D2D2D), width: 2),
                              ),
                              child: const Text(
                                  'SHIELD!',
                                  style: TextStyle(
                                      color: Color(0xFFFFF7E0),
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold
                                  )
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // 5. FLOATING BONUS/STAGE TEXT
              Align(
                alignment: const Alignment(0, -0.5),
                child: AnimatedOpacity(
                  opacity: floatingTextOpacity,
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    floatingText ?? '',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: const Color(0xFFFFD700),
                        fontWeight: FontWeight.w900,
                        fontSize: 40,
                        shadows: const [
                          Shadow(color: Color(0xFF2D2D2D), offset: Offset(2, 2)),
                        ]
                    ),
                  ),
                ),
              ),

              // 6. Pause Button
              Positioned(
                top: topPadding,
                right: sidePadding,
                child: IconButton(
                  icon: Icon(Icons.pause_circle_filled_rounded, size: pauseIconSize), // <--- ENHANCED: Responsive icon size
                  color: const Color(0xFFF7F7F7),
                  onPressed: _showPauseDialog,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}