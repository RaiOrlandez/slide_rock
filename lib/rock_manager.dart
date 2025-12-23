// lib/rock_manager.dart

import 'dart:math';
import 'package:flutter/material.dart';

// UPDATED: Define rock types
enum RockType { rock, powerUp, mudRock }

// 1. Define the Rock object properties
class Rock {
  double x;
  double y;
  String asset;
  final RockType type;
  final double width = 50.0;
  final double height = 50.0;

  double minDistanceToPlayer = 2.0;

  Rock({required this.x, required this.y, required this.asset, required this.type});
}

// 2. Manage the list of rocks and update logic
class RockManager {
  final List<Rock> activeRocks = [];
  final List<String> rockAssets;
  final String powerUpAsset = 'assets/images/powerup.png';
  // NEW ASSET: Assume you have a mud rock image
  final String mudRockAsset = 'assets/images/mud_rock.png';
  final Random random = Random();

  RockManager(this.rockAssets);

  // Method to add a new rock (spawn)
  void spawnRock() {
    final newX = random.nextDouble() * 2 - 1;

    // Logic for object type spawning
    // 5% chance for PowerUp, 10% chance for MudRock (if not PowerUp), rest is Rock
    final spawnRoll = random.nextDouble();

    RockType newType;
    String newAsset;

    if (spawnRoll < 0.05) { // 5% chance
      newType = RockType.powerUp;
      newAsset = powerUpAsset;
    } else if (spawnRoll < 0.15) { // 10% chance (0.05 to 0.15)
      newType = RockType.mudRock;
      newAsset = mudRockAsset;
    } else { // 85% chance
      newType = RockType.rock;
      newAsset = rockAssets[random.nextInt(rockAssets.length)];
    }

    activeRocks.add(Rock(x: newX, y: -1.2, asset: newAsset, type: newType));
  }

  // Method to update all rocks positions and track player distance
  void update(double speed, double playerX) {
    for (var rock in activeRocks) {
      rock.y += speed;

      final distance = (playerX - rock.x).abs();
      if (distance < rock.minDistanceToPlayer) {
        rock.minDistanceToPlayer = distance;
      }
    }
  }

  // Method to get rocks that fell off-screen (for Near Miss check) and remove them
  List<Rock> getRocksToCleanup() {
    final rocksToCleanup = activeRocks.where((rock) => rock.y > 1.2).toList();
    activeRocks.removeWhere((rock) => rock.y > 1.2);
    return rocksToCleanup;
  }
}