// lib/game_components.dart

import 'package:flutter/material.dart';

// A reusable widget for the cartoon panel/card look.
class CartoonPanel extends StatelessWidget {
  final Widget child;
  final Color backgroundColor;
  final double width;
  final double height;
  final Alignment alignment;
  final double shadowOffset;

  const CartoonPanel({
    super.key,
    required this.child,
    this.backgroundColor = const Color(0xFFFFE57F), // Vibrant yellow
    this.width = 280,
    this.height = 150,
    this.alignment = Alignment.center,
    this.shadowOffset = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF2D2D2D),
          width: 5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2D2D2D),
            offset: Offset(shadowOffset, shadowOffset), // Dynamic shadow
            blurRadius: 0,
          ),
        ],
      ),
      alignment: alignment,
      child: child,
    );
  }
}