import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class AvatarBadge extends StatelessWidget {
  const AvatarBadge({
    super.key,
    required this.emoji,
    this.size = 56,
    this.frame,
  });

  final String emoji;
  final String? frame;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: frame == null
            ? null
            : Border.all(
                width: 3,
                color: frame == 'frame_gold'
                    ? AppColors.gold
                    : Colors.deepPurpleAccent,
              ),
        gradient: const LinearGradient(
          colors: [AppColors.indigo, AppColors.purple],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.34),
      ),
      child: Text(emoji, style: TextStyle(fontSize: size * 0.5)),
    );
  }
}
