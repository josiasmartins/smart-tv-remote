import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/remote_key.dart';
import 'fast_tap.dart';

/// Direcional circular com botão OK no centro.
class Dpad extends StatelessWidget {
  const Dpad({super.key, required this.onKey});

  final void Function(RemoteKey) onKey;

  @override
  Widget build(BuildContext context) {
    Widget arrow(IconData icon, RemoteKey key, Alignment at) => Align(
          alignment: at,
          child: FastTap(
            repeat: true,
            onTap: () => onKey(key),
            child: SizedBox(width: 72, height: 72, child: Icon(icon, size: 38)),
          ),
        );
    return Container(
      width: 270,
      height: 270,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [AppColors.surfaceHigh, Color(0xFF12151F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          arrow(Icons.keyboard_arrow_up, RemoteKey.up, const Alignment(0, -.85)),
          arrow(Icons.keyboard_arrow_down, RemoteKey.down, const Alignment(0, .85)),
          arrow(Icons.keyboard_arrow_left, RemoteKey.left, const Alignment(-.85, 0)),
          arrow(Icons.keyboard_arrow_right, RemoteKey.right, const Alignment(.85, 0)),
          Center(
            child: FastTap(
              onTap: () => onKey(RemoteKey.enter),
              child: Container(
                width: 96,
                height: 96,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                ),
                child: const Text('OK',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}