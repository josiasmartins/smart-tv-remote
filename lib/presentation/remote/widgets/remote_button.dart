import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'fast_tap.dart';

/// Botão padrão do controle (redondo ou retangular).
class RemoteButton extends StatelessWidget {
  const RemoteButton({
    super.key,
    required this.onTap,
    this.icon,
    this.label,
    this.round = false,
    this.color = AppColors.surfaceHigh,
    this.tooltip,
    this.repeat = false,
  });

  final IconData? icon;
  final String? label;
  final VoidCallback onTap;
  final bool round;
  final Color color;
  final String? tooltip;
  final bool repeat;

  @override
  Widget build(BuildContext context) {
    final shape = round
        ? const CircleBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));
    final button = Material(
      color: color,
      shape: shape,
      child: FastTap(
        onTap: onTap,
        repeat: repeat,
        child: Container(
          width: round ? 60 : null,
          height: round ? 60 : null,
          alignment: Alignment.center,
          child: label != null
              ? Text(label!,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600))
              : Icon(icon, size: 26),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}