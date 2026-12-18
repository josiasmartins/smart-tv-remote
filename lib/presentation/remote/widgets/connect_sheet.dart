import 'package:flutter/material.dart';

import '../../../data/tv_scanner.dart';

/// Lista TVs encontradas na rede e permite digitar o IP.
class ConnectSheet extends StatefulWidget {
  const ConnectSheet({super.key, required this.scanner, required this.onPick});

  final TvScanner scanner;
  final void Function(String ip) onPick;

  @override
  State<ConnectSheet> createState() => _ConnectSheetState();
}

class _ConnectSheetState extends State<ConnectSheet> {
  final _found = <String>[];
  final _ip = TextEditingController();
  bool _scanning = true;

  @override
  void initState() {
    super.initState();
    widget.scanner.scan().listen(
      (ip) {
        if (mounted) setState(() => _found.add(ip));
      },
      onDone: () {
        if (mounted) setState(() => _scanning = false);
      },
    );
  }

  @override
  void dispose() {
    _ip.dispose();
    super.dispose();
  }

  void _submit() {
    final ip = _ip.text.trim();
    if (ip.isNotEmpty) widget.onPick(ip);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Conectar à TV', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text('Celular e TV no mesmo Wi-Fi.',
                style: TextStyle(color: Colors.white54)),
            const SizedBox(height: 16),
            if (_scanning) const LinearProgressIndicator(),
            for (final ip in _found)
              ListTile(
                leading: const Icon(Icons.tv),
                title: Text('TV Samsung  $ip'),
                onTap: () => widget.onPick(ip),
              ),
            if (!_scanning && _found.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Nenhuma TV encontrada. Digite o IP abaixo.'),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ip,
                    keyboardType: TextInputType.number,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      labelText: 'IP da TV',
                      hintText: '192.168.0.20',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(onPressed: _submit, child: const Text('Conectar')),
              ],
            ),
          ],
        ),
      );
}