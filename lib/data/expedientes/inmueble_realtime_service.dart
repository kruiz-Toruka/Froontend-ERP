import 'package:signalr_netcore/signalr_client.dart';

import '../../core/config/api_config.dart';

class InmuebleRealtimeService {
  InmuebleRealtimeService({
    required this.accessToken,
    required this.expedienteId,
    required this.inmuebleId,
    required this.onUpdate,
    required this.onConnected,
    required this.onError,
    this.hubUrl,
  });

  final String accessToken;
  final String expedienteId;
  final String inmuebleId;
  final void Function() onUpdate;
  final void Function() onConnected;
  final void Function() onError;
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
    connection.on('InmuebleActualizado', (arguments) {
      if (_disposed || arguments == null || arguments.length != 1) return;
      final payload = arguments.first;
      if (payload is! Map ||
          payload['inmuebleId']?.toString().toLowerCase() !=
              inmuebleId.toLowerCase()) {
        return;
      }
      onUpdate();
    });
    connection.onreconnecting(({error}) {
      if (!_disposed) onError();
    });
    connection.onclose(({error}) {
      if (!_disposed) onError();
    });
    connection.onreconnected(({connectionId}) async {
      try {
        await connection.invoke('UnirseExpediente', args: [expedienteId]);
        if (!_disposed) onConnected();
      } catch (_) {
        if (!_disposed) onError();
      }
    });
    await connection.start();
    if (_disposed) {
      await connection.stop();
      return;
    }
    await connection.invoke('UnirseExpediente', args: [expedienteId]);
    if (!_disposed) onConnected();
  }

  Future<void> dispose() async {
    _disposed = true;
    await _connection?.stop();
  }
}
