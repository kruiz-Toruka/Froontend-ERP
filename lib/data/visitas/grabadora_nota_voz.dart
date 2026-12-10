import 'dart:async';
import 'dart:io';

import 'package:record/record.dart';

class NotaGrabada {
  const NotaGrabada(this.bytes, this.nombre, this.tipoContenido);
  final List<int> bytes;
  final String nombre, tipoContenido;
}

abstract class GrabadoraNotaVoz {
  /// Devuelve false si no hay permiso de micrófono.
  Future<bool> iniciar();
  Future<NotaGrabada?> detener();
  Future<void> cancelar();
  void dispose();
}

class GrabadoraRecord implements GrabadoraNotaVoz {
  final AudioRecorder _recorder = AudioRecorder();
  String? _path;

  @override
  Future<bool> iniciar() async {
    if (!await _recorder.hasPermission()) return false;
    _path =
        '${Directory.systemTemp.path}${Platform.pathSeparator}nota_${DateTime.now().microsecondsSinceEpoch}.wav';
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: _path!,
    );
    return true;
  }

  @override
  Future<NotaGrabada?> detener() async {
    final path = await _recorder.stop() ?? _path;
    _path = null;
    if (path == null) return null;
    final file = File(path);
    try {
      final bytes = await file.readAsBytes();
      return NotaGrabada(bytes, 'nota_voz.wav', 'audio/wav');
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  @override
  Future<void> cancelar() async {
    final path = await _recorder.stop() ?? _path;
    _path = null;
    if (path != null) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
  }

  @override
  void dispose() => unawaited(_recorder.dispose());
}
