import 'dart:async';

import 'package:flutter/material.dart';

/// Dispara no instante em que o dedo encosta (não espera soltar, como faz o
/// `onTap`) e, com [repeat], continua disparando enquanto o dedo estiver
/// segurando, igual ao controle original (volume, setas, canal).
class FastTap extends StatefulWidget {
  const FastTap({super.key, required this.onTap, required this.child, this.repeat = false});

  final VoidCallback onTap;
  final Widget child;
  final bool repeat;

  @override
  State<FastTap> createState() => _FastTapState();
}

class _FastTapState extends State<FastTap> {
  static const _firstDelay = Duration(milliseconds: 450);
  static const _every = Duration(milliseconds: 160);

  bool _down = false;
  Timer? _delay;
  Timer? _loop;

  void _press() {
    setState(() => _down = true);
    widget.onTap();
    if (widget.repeat) {
      _delay = Timer(_firstDelay, () {
        _loop = Timer.periodic(_every, (_) => widget.onTap());
      });
    }
  }

  void _release() {
    _delay?.cancel();
    _loop?.cancel();
    if (mounted && _down) setState(() => _down = false);
  }

  @override
  void dispose() {
    _delay?.cancel();
    _loop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _press(),
        onPointerUp: (_) => _release(),
        onPointerCancel: (_) => _release(),
        child: AnimatedScale(
          scale: _down ? 0.92 : 1,
          duration: const Duration(milliseconds: 60),
          child: widget.child,
        ),
      );
}