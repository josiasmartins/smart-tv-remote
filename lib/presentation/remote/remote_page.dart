import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/remote_key.dart';
import 'remote_controller.dart';
import 'widgets/connect_sheet.dart';
import 'widgets/dpad.dart';
import 'widgets/numpad_sheet.dart';
import 'widgets/remote_button.dart';
import 'widgets/rocker.dart';
import 'widgets/status_pill.dart';

class RemotePage extends StatefulWidget {
  const RemotePage({super.key});

  @override
  State<RemotePage> createState() => _RemotePageState();
}

class _RemotePageState extends State<RemotePage> {
  final _controller = RemoteController();

  @override
  void initState() {
    super.initState();
    _controller.restore();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showSheet(WidgetBuilder builder, {bool scroll = false}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: scroll,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: builder,
    );
  }

  Future<void> _openConnect() async {
    _showSheet(
      scroll: true,
      (sheetContext) => ConnectSheet(
        scanner: _controller.scanner,
        onPick: (ip) {
          Navigator.pop(sheetContext);
          _controller.connect(ip);
        },
      ),
    );
  }

  void _openNumbers() => _showSheet(
        (_) => NumpadSheet(onKey: _controller.press),
      );

  @override
  Widget build(BuildContext context) {
    final press = _controller.press;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final error = _controller.error;
            if (error != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || _controller.error == null) return;
                _controller.error = null;
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(error)));
              });
            }
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      StatusPill(
                        status: _controller.status,
                        ip: _controller.ip,
                        onTap: _openConnect,
                      ),
                      const Spacer(),
                      RemoteButton(
                        icon: Icons.power_settings_new,
                        color: AppColors.danger,
                        round: true,
                        tooltip: 'Desligar',
                        onTap: () => press(RemoteKey.power),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Dpad(onKey: press),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RemoteButton(icon: Icons.arrow_back, round: true, tooltip: 'Voltar', onTap: () => press(RemoteKey.back)),
                      RemoteButton(icon: Icons.home_rounded, round: true, tooltip: 'Início', onTap: () => press(RemoteKey.home)),
                      RemoteButton(icon: Icons.menu, round: true, tooltip: 'Menu', onTap: () => press(RemoteKey.menu)),
                      RemoteButton(icon: Icons.input, round: true, tooltip: 'Fonte', onTap: () => press(RemoteKey.source)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Rocker(
                        label: 'VOL',
                        up: Icons.add,
                        down: Icons.remove,
                        onUp: () => press(RemoteKey.volumeUp),
                        onDown: () => press(RemoteKey.volumeDown),
                      ),
                      const Spacer(),
                      Column(
                        children: [
                          RemoteButton(icon: Icons.volume_off, round: true, tooltip: 'Mudo', onTap: () => press(RemoteKey.mute)),
                          const SizedBox(height: 14),
                          RemoteButton(icon: Icons.dialpad, round: true, tooltip: 'Números', onTap: _openNumbers),
                        ],
                      ),
                      const Spacer(),
                      Rocker(
                        label: 'CH',
                        up: Icons.keyboard_arrow_up,
                        down: Icons.keyboard_arrow_down,
                        onUp: () => press(RemoteKey.channelUp),
                        onDown: () => press(RemoteKey.channelDown),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RemoteButton(icon: Icons.fast_rewind, round: true, tooltip: 'Voltar', onTap: () => press(RemoteKey.rewind)),
                      RemoteButton(icon: Icons.play_arrow, round: true, tooltip: 'Play', onTap: () => press(RemoteKey.play)),
                      RemoteButton(icon: Icons.pause, round: true, tooltip: 'Pausa', onTap: () => press(RemoteKey.pause)),
                      RemoteButton(icon: Icons.fast_forward, round: true, tooltip: 'Avançar', onTap: () => press(RemoteKey.fastForward)),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}