import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/tv_device.dart';
import '../../../domain/tv_status.dart';

/// Indicador de conexão; toque para escolher a TV.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status, required this.onTap, this.device});

  final TvStatus status;
  final TvDevice? device;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = device == null
        ? 'TV'
        : device!.isIr
            ? '${device!.brand.label} · infravermelho'
            : '${device!.brand.label} · ${device!.ip}';
    final (color, text) = switch (status) {
      TvStatus.connected => (Colors.greenAccent, name),
      TvStatus.connecting => (Colors.amber, 'Conectando...'),
      TvStatus.waitingApproval => (Colors.amber, 'Aceite na TV'),
      TvStatus.disconnected => (Colors.redAccent, 'Toque para conectar'),
    };
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, size: 10, color: color),
            const SizedBox(width: 8),
            Text(text),
          ],
        ),
      ),
    );
  }
}