import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../remote_controller.dart';

/// Fala (ou digita) um texto e envia para o campo aberto na TV.
class VoiceSheet extends StatefulWidget {
  const VoiceSheet({super.key, required this.controller});

  final RemoteController controller;

  @override
  State<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<VoiceSheet> {
  final _speech = SpeechToText();
  final _text = TextEditingController();
  bool _ready = false;
  bool _listening = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final ok = await _speech.initialize(
      onStatus: (s) {
        if (mounted) setState(() => _listening = s == 'listening');
      },
      onError: (e) {
        if (mounted) setState(() => _error = 'Não ouvi nada. Tente de novo.');
      },
    );
    if (!mounted) return;
    setState(() {
      _ready = ok;
      if (!ok) _error = 'Reconhecimento de voz indisponível ou sem permissão.';
    });
    if (ok) _listen();
  }

  Future<void> _listen() async {
    setState(() => _error = null);
    await _speech.listen(
      localeId: 'pt_BR',
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.dictation,
      ),
      onResult: (r) {
        _text.text = r.recognizedWords;
        _text.selection = TextSelection.collapsed(offset: _text.text.length);
      },
    );
  }

  Future<void> _send({required bool submit}) async {
    await _speech.stop();
    final ok = await widget.controller.typeText(_text.text, submit: submit);
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _speech.cancel();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Digitar por voz', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text(
              'Abra a busca ou um campo de texto na TV, fale e envie.',
              style: TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _text,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: _listening ? 'Estou ouvindo...' : 'Texto para enviar',
                suffixIcon: IconButton(
                  icon: Icon(_listening ? Icons.mic : Icons.mic_none),
                  onPressed: !_ready
                      ? null
                      : _listening
                          ? _speech.stop
                          : _listen,
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _send(submit: false),
                    child: const Text('Enviar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _send(submit: true),
                    child: const Text('Enviar e buscar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}