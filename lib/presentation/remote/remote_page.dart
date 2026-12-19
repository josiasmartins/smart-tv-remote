import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/remote_key.dart';
import 'remote_controller.dart';
import 'widgets/app_shortcuts.dart';
import 'widgets/connect_sheet.dart';
import 'widgets/dpad.dart';
import 'widgets/nfc_sheet.dart';
import 'widgets/numpad_sheet.dart';
import 'widgets/remote_button.dart';
import 'widgets/rocker.dart';
import 'widgets/status_pill.dart';
import 'widgets/voice_sheet.dart';

class RemotePage extends StatefulWidget {
  const RemotePage({super.key});

  @override
  State<RemotePage> createState() => _RemotePageState();
}

class _RemotePageState extends State<RemotePage> with WidgetsBindingObserver {
  final _controller = RemoteController();
  final _links = AppLinks();
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  /// Abre pelo link de uma tag NFC ou reconecta na última TV.
  Future<void> _start() async {
    _linkSub = _links.uriLinkStream.listen(_controller.handleLink);
    final initial = await _links.getInitialLink();
    if (initial != null) {
      await _controller.handleLink(initial);
    } else {
      await _controller.restore();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.onResumed();
    } else if (state == AppLifecycleState.paused) {
      _controller.onPaused();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _linkSub?.cancel();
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
        onPick: (device, {psk}) {
          Navigator.pop(sheetContext);
          _controller.connect(device, key: psk);
        },
      ),
    );
  }

  void _openNfc() => _showSheet(
        scroll: true,
        (_) => NfcSheet(controller: _controller),
      );

  void _openVoice() => _showSheet(
        scroll: true,
        (_) => VoiceSheet(controller: _controller),
      );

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
            final notice = _controller.notice;
            if (notice != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || _controller.notice == null) return;
                _controller.notice = null;
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(notice)));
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
                        device: _controller.device,
                        onTap: _openConnect,
                      ),
                      const Spacer(),
                      RemoteButton(
                        icon: Icons.nfc,
                        round: true,
                        tooltip: 'NFC',
                        onTap: _openNfc,
                      ),
                      const SizedBox(width: 10),
                      RemoteButton(
                        icon: Icons.power_settings_new,
                        color: AppColors.danger,
                        round: true,
                        tooltip: 'Desligar',
                        onTap: () => press(RemoteKey.power),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AppShortcuts(onApp: _controller.launch, onVoice: _openVoice),
                  const SizedBox(height: 24),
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