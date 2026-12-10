import 'dart:async';

import 'package:flutter/foundation.dart';

import 'notificaciones_api_service.dart';

/// Estado compartido de notificaciones: contador de no leídas y avisos activos.
class NotificacionesController extends ChangeNotifier {
  NotificacionesController({
    required this._accessToken,
    NotificacionesApiService? service,
    this.conTiempoReal = true,
    this.maxAvisos = 3,
  }) : _service = service ?? NotificacionesApiService(),
       _propioServicio = service == null;

  String _accessToken;
  final bool conTiempoReal;
  final int maxAvisos;
  final NotificacionesApiService _service;
  final bool _propioServicio;
  NotificacionesRealtimeService? _realtime;
  bool _disposed = false;
  bool _iniciado = false;
  Timer? _retry;
  int _generation = 0;
  int _counterRequest = 0;

  int noLeidas = 0;
  int version = 0;
  final List<Notificacion> avisos = [];

  Future<void> iniciar() async {
    if (_iniciado || _disposed) return;
    _iniciado = true;
    final generation = _generation;
    await refrescarContador();
    if (!conTiempoReal || _disposed || generation != _generation) return;
    await _conectar();
  }

  Future<void> actualizarToken(String token) async {
    if (_accessToken == token || _disposed) return;
    _accessToken = token;
    _generation++;
    _retry?.cancel();
    final anterior = _realtime;
    _realtime = null;
    await anterior?.dispose();
    if (!_iniciado || _disposed) return;
    await refrescarContador();
    if (conTiempoReal && !_disposed) await _conectar();
  }

  Future<void> _conectar() async {
    final generation = ++_generation;
    final realtime = NotificacionesRealtimeService(
      accessToken: _accessToken,
      onNueva: recibir,
      onReconnected: () {
        if (_disposed || generation != _generation) return;
        version++;
        notifyListeners();
        unawaited(refrescarContador());
      },
      onClosed: () {
        if (generation == _generation) _programarReintento();
      },
    );
    _realtime = realtime;
    try {
      await realtime.start();
      if (_disposed || generation != _generation) {
        await realtime.dispose();
      } else {
        version++;
        notifyListeners();
        unawaited(refrescarContador());
      }
    } catch (error) {
      debugPrint('No se pudo conectar el hub de notificaciones: $error');
      await realtime.dispose();
      if (!_disposed && generation == _generation) {
        _realtime = null;
        _programarReintento();
      }
    }
  }

  void _programarReintento() {
    if (_disposed || !conTiempoReal) return;
    _retry?.cancel();
    final generation = _generation;
    _retry = Timer(const Duration(seconds: 15), () async {
      if (_disposed || generation != _generation) return;
      final anterior = _realtime;
      _realtime = null;
      await anterior?.dispose();
      if (!_disposed && generation == _generation) await _conectar();
    });
  }

  Future<void> refrescarContador() async {
    final token = _accessToken;
    final versionAnterior = version;
    final request = ++_counterRequest;
    try {
      final pagina = await _service.listar(token, tamanoPagina: 1);
      if (_disposed || token != _accessToken || request != _counterRequest) return;
      if (versionAnterior != version) {
        unawaited(refrescarContador());
        return;
      }
      noLeidas = pagina.noLeidas;
      notifyListeners();
    } catch (error) {
      debugPrint('No se pudo actualizar el contador de notificaciones: $error');
    }
  }

  void recibir(Notificacion n) {
    if (_disposed) return;
    noLeidas++;
    version++;
    avisos.add(n);
    while (avisos.length > maxAvisos) {
      avisos.removeAt(0);
    }
    notifyListeners();
  }

  void cerrarAviso(Notificacion n) {
    if (avisos.remove(n)) notifyListeners();
  }

  Future<void> marcarLeida(Notificacion n) async {
    if (n.leida) return;
    try {
      await _service.marcarLeida(_accessToken, n.id);
    } catch (error) {
      debugPrint('No se pudo marcar la notificación como leída: $error');
      return;
    }
    if (_disposed) return;
    if (noLeidas > 0) noLeidas--;
    notifyListeners();
  }

  Future<void> marcarTodasLeidas() async {
    await _service.marcarTodasLeidas(_accessToken);
    if (_disposed) return;
    noLeidas = 0;
    version++;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _retry?.cancel();
    unawaited(_realtime?.dispose());
    if (_propioServicio) _service.close();
    super.dispose();
  }
}
