import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'fast_tap.dart';

/// Barra vertical com dois botões (volume, canal).
class Rocker extends StatelessWidget {
  const Rocker({
    super.key,
    required this.label,
    required this.up,
    required this.down,
    required this.onUp,
    required this.onDown,
  });

  final String label;
  final IconData up;
  final IconData down;
  final VoidCallback onUp;
  final VoidCallback onDown;

  @override
  Widget build(BuildContext context) => Container(
        width: 72,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Column(
          children: [
            FastTap(
                repeat: true,
                onTap: onUp,
                child: Padding(padding: const EdgeInsets.all(18), child: Icon(up, size: 32))),
            Text(label,
                style: const TextStyle(fontSize: 12, color: Colors.white54)),
            FastTap(
                repeat: true,
                onTap: onDown,
                child: Padding(padding: const EdgeInsets.all(18), child: Icon(down, size: 32))),
          ],
        ),
      );
}