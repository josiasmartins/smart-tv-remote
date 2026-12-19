import 'package:flutter/material.dart';

import '../../../data/drivers/ir_driver.dart';
import '../../../data/tv_scanner.dart';
import '../../../domain/tv_brand.dart';
import '../../../domain/tv_device.dart';

/// Lista TVs encontradas na rede e permite conectar manualmente.
class ConnectSheet extends StatefulWidget {
  const ConnectSheet({super.key, required this.scanner, required this.onPick});

  final TvScanner scanner;
  final void Function(TvDevice device, {String? psk}) onPick;

  @override
  State<ConnectSheet> createState() => _ConnectSheetState();
}

class _ConnectSheetState extends State<ConnectSheet> {
  final _found = <TvDevice>[];
  final _ip = TextEditingController();
  final _psk = TextEditingController(text: '0000');
  TvBrand _brand = TvBrand.samsung;
  bool _scanning = true;
  bool _hasIr = false;

  @override
  void initState() {
    super.initState();
    IrDriver.hasEmitter().then((v) {
      if (mounted) setState(() => _hasIr = v);
    });
    widget.scanner.scan().listen(
      (d) {
        if (mounted && !_found.contains(d)) setState(() => _found.add(d));
      },
      onDone: () {
        if (mounted) setState(() => _scanning = false);
      },
    );
  }

  @override
  void dispose() {
    _ip.dispose();
    _psk.dispose();
    super.dispose();
  }

  void _submit() {
    final ip = _ip.text.trim();
    if (ip.isEmpty) return;
    widget.onPick(TvDevice(_brand, ip),
        psk: _brand == TvBrand.sony ? _psk.text.trim() : null);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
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
            if (_hasIr) ...[
              ListTile(
                leading: const Icon(Icons.settings_remote),
                title: const Text('Usar infravermelho (sem Wi-Fi)'),
                subtitle: const Text('Como o controle original: Samsung ou LG'),
                onTap: () => widget.onPick(TvDevice.ir(
                    IrDriver.supports(_brand) ? _brand : TvBrand.samsung)),
              ),
              const Divider(),
            ],
            if (_scanning) const LinearProgressIndicator(),
            for (final d in _found)
              ListTile(
                leading: const Icon(Icons.tv),
                title: Text('TV ${d.brand.label}'),
                subtitle: Text(d.ip),
                onTap: () => widget.onPick(d),
              ),
            if (!_scanning && _found.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('Nenhuma TV encontrada. Escolha a marca e digite o IP.'),
              ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                for (final b in TvBrand.values)
                  ChoiceChip(
                    label: Text(b.label),
                    selected: _brand == b,
                    onSelected: (_) => setState(() => _brand = b),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ip,
              keyboardType: TextInputType.number,
              onSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'IP da TV',
                hintText: '192.168.0.20',
                border: OutlineInputBorder(),
              ),
            ),
            if (_brand == TvBrand.sony) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _psk,
                decoration: const InputDecoration(
                  labelText: 'Chave PSK (definida na TV)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _submit, child: const Text('Conectar')),
            ),
          ],
        ),
      );
}