import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 84});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.blue,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(Icons.home_rounded, color: Colors.white, size: 42),
          Positioned(
            right: size * 0.18,
            bottom: size * 0.16,
            child: Icon(
              Icons.trending_up_rounded,
              color: AppColors.green,
              size: size * 0.38,
            ),
          ),
        ],
      ),
    );
  }
}
