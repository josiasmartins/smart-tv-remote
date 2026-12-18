import 'dart:async';

import 'package:flutter/material.dart';

import '../../../data/nfc_service.dart';
import '../../../domain/remote_key.dart';
import '../remote_controller.dart';

/// Gravar e ler tags NFC que controlam a TV ao aproximar o celular.
class NfcSheet extends StatefulWidget {
  const NfcSheet({super.key, required this.controller});

  final RemoteController controller;

  @override
  State<NfcSheet> createState() => _NfcSheetState();
}

class _NfcSheetState extends State<NfcSheet> {
  static const _actions = [
    RemoteKey.power,
    RemoteKey.mute,
    RemoteKey.volumeUp,
    RemoteKey.volumeDown,
    RemoteKey.home,
    RemoteKey.source,
    RemoteKey.play,
  ];

  final _nfc = NfcService();
  RemoteKey? _action = RemoteKey.power; // null = só conectar
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _nfc.cancel();
    super.dispose();
  }

  Future<void> _run(String waiting, Future<String> Function() job) async {
    if (!await _nfc.isAvailable()) {
      setState(() => _message = 'NFC indisponível. Ative o NFC nas configurações do celular.');
      return;
    }
    setState(() {
      _busy = true;
      _message = waiting;
    });
    String result;
    try {
      result = await job();
    } on TimeoutException {
      result = 'Nenhuma tag encontrada.';
    } catch (e) {
      result = '$e'.replaceFirst('Bad state: ', '');
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = result;
      });
    }
  }

  void _write() {
    if (widget.controller.device == null) {
      setState(() => _message = 'Conecte-se a uma TV antes de gravar a tag.');
      return;
    }
    _run('Aproxime uma tag NFC do celular...', () async {
      await _nfc.writeUri(widget.controller.buildLink(_action));
      return 'Tag gravada! Aproxime o celular dela para usar.';
    });
  }

  void _read() => _run('Aproxime a tag do celular...', () async {
        final uri = await _nfc.readUri();
        await widget.controller.handleLink(uri);
        return widget.controller.notice ?? 'Comando executado.';
      });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('NFC', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text(
              'Grave uma tag e cole onde quiser. Ao encostar o celular nela, '
              'o app abre e executa a ação na TV.',
              style: TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<RemoteKey?>(
              initialValue: _action,
              decoration: const InputDecoration(
                labelText: 'Ação da tag',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Só conectar na TV')),
                for (final k in _actions)
                  DropdownMenuItem(value: k, child: Text(k.label)),
              ],
              onChanged: _busy ? null : (v) => setState(() => _action = v),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _write,
                    icon: const Icon(Icons.nfc),
                    label: const Text('Gravar tag'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _read,
                    icon: const Icon(Icons.sensors),
                    label: const Text('Ler tag'),
                  ),
                ),
              ],
            ),
            if (_busy) const Padding(
              padding: EdgeInsets.only(top: 16),
              child: LinearProgressIndicator(),
            ),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(_message!),
              ),
          ],
        ),
      );
}