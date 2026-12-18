import 'package:flutter/material.dart';

import '../../../domain/remote_key.dart';
import 'remote_button.dart';

class NumpadSheet extends StatelessWidget {
  const NumpadSheet({super.key, required this.onKey});

  final void Function(RemoteKey) onKey;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: GridView.count(
          shrinkWrap: true,
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.6,
          children: [
            for (final n in [1, 2, 3, 4, 5, 6, 7, 8, 9, 0])
              RemoteButton(label: '$n', onTap: () => onKey(RemoteKey.digit(n))),
            RemoteButton(
                icon: Icons.keyboard_return, onTap: () => onKey(RemoteKey.back)),
          ],
        ),
      );
}