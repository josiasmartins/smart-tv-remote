import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:ndef_record/ndef_record.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';

/// Leitura e gravação de tags NFC com um link `tvremote://tv?...`.
class NfcService {
  static const _timeout = Duration(seconds: 30);

  Future<bool> isAvailable() async =>
      await NfcManager.instance.checkAvailability() == NfcAvailability.enabled;

  Future<void> cancel() async {
    try {
      await NfcManager.instance.stopSession();
    } catch (_) {}
  }

  /// Grava [uri] na próxima tag aproximada do celular.
  Future<void> writeUri(Uri uri) {
    final done = Completer<void>();
    NfcManager.instance.startSession(
      pollingOptions: {NfcPollingOption.iso14443},
      onDiscovered: (tag) async {
        try {
          final ndef = NdefAndroid.from(tag);
          if (ndef == null || !ndef.isWritable) {
            throw StateError('Esta tag não aceita gravação.');
          }
          final bytes = utf8.encode(uri.toString());
          final record = NdefRecord(
            typeNameFormat: TypeNameFormat.wellKnown,
            type: Uint8List.fromList([0x55]), // "U" = URI
            identifier: Uint8List(0),
            payload: Uint8List.fromList([0x00, ...bytes]),
          );
          if (record.byteLength > ndef.maxSize) {
            throw StateError('A tag é pequena demais.');
          }
          await ndef.writeNdefMessage(NdefMessage(records: [record]));
          if (!done.isCompleted) done.complete();
        } catch (e) {
          if (!done.isCompleted) done.completeError(e);
        } finally {
          await cancel();
        }
      },
    );
    return done.future.timeout(_timeout, onTimeout: () async {
      await cancel();
      throw TimeoutException('Nenhuma tag foi encontrada.');
    });
  }

  /// Lê o link gravado na próxima tag aproximada do celular.
  Future<Uri> readUri() {
    final done = Completer<Uri>();
    NfcManager.instance.startSession(
      pollingOptions: {NfcPollingOption.iso14443},
      onDiscovered: (tag) async {
        try {
          final ndef = NdefAndroid.from(tag);
          final records = ndef?.cachedNdefMessage?.records ?? const [];
          for (final r in records) {
            if (r.typeNameFormat == TypeNameFormat.wellKnown &&
                r.type.length == 1 &&
                r.type[0] == 0x55 &&
                r.payload.length > 1) {
              final uri = Uri.tryParse(utf8.decode(r.payload.sublist(1)));
              if (uri != null && !done.isCompleted) {
                done.complete(uri);
                return;
              }
            }
          }
          throw StateError('Esta tag não tem um comando deste app.');
        } catch (e) {
          if (!done.isCompleted) done.completeError(e);
        } finally {
          await cancel();
        }
      },
    );
    return done.future.timeout(_timeout, onTimeout: () async {
      await cancel();
      throw TimeoutException('Nenhuma tag foi encontrada.');
    });
  }
}