import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:signalr_netcore/signalr_client.dart';

import '../../core/config/api_config.dart';

class Notificacion {
  const Notificacion({
    required this.id,
    required this.titulo,
    required this.mensaje,
    required this.tipo,
    required this.leida,
    required this.creadaEnUtc,
    this.ruta,
    this.referenciaId,
  });

  final String id;
  final String titulo;
  final String mensaje;
  final String tipo;
  final String? ruta;
  final String? referenciaId;
  final bool leida;
  final DateTime creadaEnUtc;

  Notificacion conLeida(bool valor) => Notificacion(
    id: id,
    titulo: titulo,
    mensaje: mensaje,
    tipo: tipo,
    ruta: ruta,
    referenciaId: referenciaId,
    leida: valor,
    creadaEnUtc: creadaEnUtc,
  );

  factory Notificacion.fromJson(Map<String, dynamic> json) => Notificacion(
    id: json['id'] as String,
    titulo: json['titulo'] as String? ?? '',
    mensaje: json['mensaje'] as String? ?? '',
    tipo: json['tipo'] as String? ?? 'info',
    ruta: json['ruta'] as String?,
    referenciaId: json['referenciaId'] as String?,
    leida: json['leida'] == true,
    creadaEnUtc: DateTime.parse(json['creadaEnUtc'] as String),
  );
}

class PaginaNotificaciones {
  const PaginaNotificaciones({
    required this.items,
    required this.pagina,
    required this.totalPaginas,
    required this.totalElementos,
    required this.noLeidas,
  });

  final List<Notificacion> items;
  final int pagina;
  final int totalPaginas;
  final int totalElementos;
  final int noLeidas;

  factory PaginaNotificaciones.fromJson(Map<String, dynamic> json) =>
      PaginaNotificaciones(
        items: (json['items'] as List? ?? const [])
            .map((v) => Notificacion.fromJson(v as Map<String, dynamic>))
            .toList(),
        pagina: json['pagina'] as int? ?? 1,
        totalPaginas: json['totalPaginas'] as int? ?? 0,
        totalElementos: json['totalElementos'] as int? ?? 0,
        noLeidas: json['noLeidas'] as int? ?? 0,
      );
}

class NotificacionesApiService {
  NotificacionesApiService({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json',
  };

  Future<PaginaNotificaciones> listar(
    String token, {
    int pagina = 1,
    int tamanoPagina = 10,
    bool soloNoLeidas = false,
  }) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/notificaciones').replace(
            queryParameters: {
              'pagina': '$pagina',
              'tamanoPagina': '$tamanoPagina',
              'soloNoLeidas': '$soloNoLeidas',
            },
          ),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw Exception(
        'No se pudieron cargar las notificaciones (${response.statusCode}).',
      );
    }
    return PaginaNotificaciones.fromJson(
      jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
    );
  }

  Future<void> marcarLeida(String token, String id) async {
    final response = await _client
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/notificaciones/$id/leida'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 204 && response.statusCode != 404) {
      throw Exception('No se pudo marcar como leída.');
    }
  }

  Future<void> marcarTodasLeidas(String token) async {
    final response = await _client
        .post(
          Uri.parse('${ApiConfig.baseUrl}/api/notificaciones/leidas'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 30));
    if (response.statusCode != 204) {
      throw Exception('No se pudieron marcar como leídas.');
    }
  }

  void close() => _client.close();
}

/// Escucha las notificaciones nuevas del usuario por SignalR.
class NotificacionesRealtimeService {
  NotificacionesRealtimeService({
    required this.accessToken,
    required this.onNueva,
    this.onReconnected,
    this.onClosed,
    this.hubUrl,
  });

  final String accessToken;
  final void Function(Notificacion notificacion) onNueva;
  final void Function()? onReconnected;
  final void Function()? onClosed;
  final String? hubUrl;
  HubConnection? _connection;
  bool _disposed = false;

  Future<void> start() async {
    final connection = HubConnectionBuilder()
        .withUrl(
          hubUrl ?? '${ApiConfig.baseUrl}/hubs/inmuebles',
          options: HttpConnectionOptions(
            accessTokenFactory: () async => accessToken,
          ),
        )
        .withAutomaticReconnect()
        .build();
    _connection = connection;
    connection.onreconnected(({connectionId}) {
      if (!_disposed) onReconnected?.call();
    });
    connection.onclose(({error}) {
      if (!_disposed) onClosed?.call();
    });
    connection.on('NotificacionNueva', (arguments) {
      if (_disposed || arguments == null || arguments.isEmpty) return;
      final payload = arguments.first;
      if (payload is! Map) return;
      try {
        onNueva(Notificacion.fromJson(Map<String, dynamic>.from(payload)));
      } catch (error) {
        debugPrint('No se pudo interpretar la notificación recibida: $error');
      }
    });
    await connection.start();
    if (_disposed) await connection.stop();
  }

  Future<void> dispose() async {
    _disposed = true;
    await _connection?.stop();
  }
}
