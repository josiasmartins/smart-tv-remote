import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/streaming_app.dart';

/// Atalhos para abrir apps na TV e botão de digitar por voz.
class AppShortcuts extends StatelessWidget {
  const AppShortcuts({super.key, required this.onApp, required this.onVoice});

  final void Function(StreamingApp) onApp;
  final VoidCallback onVoice;

  static const _colors = {
    StreamingApp.youtube: Color(0xFFFF2D2D),
    StreamingApp.netflix: Color(0xFFE50914),
    StreamingApp.crunchyroll: Color(0xFFF47521),
  };

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (final app in StreamingApp.values) ...[
            Expanded(
              child: Material(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onApp(app),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Column(
                      children: [
                        Icon(Icons.play_circle_fill, color: _colors[app]),
                        const SizedBox(height: 4),
                        Text(app.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Tooltip(
            message: 'Digitar por voz',
            child: Material(
              color: AppColors.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onVoice,
                child: const Padding(
                  padding: EdgeInsets.all(18),
                  child: Icon(Icons.mic),
                ),
              ),
            ),
          ),
        ],
      );
}