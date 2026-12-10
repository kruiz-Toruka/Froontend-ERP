import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';
import '../../domain/clientes/cliente.dart';
import '../../domain/enums.dart';

class ClienteApiException implements Exception {
  const ClienteApiException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'Error HTTP $statusCode';
}

class ClienteApiService {
  ClienteApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Map<String, String> _headers(String accessToken) => {
    'Authorization': 'Bearer $accessToken',
    'Accept': 'application/json',
  };

  Future<ClienteLista> listar({
    required String accessToken,
    String busqueda = '',
    TipoCliente? tipoCliente,
    bool? activo,
    int pagina = 1,
    int tamanoPagina = 12,
  }) async {
    final query = <String, String>{
      if (busqueda.trim().isNotEmpty) 'busqueda': busqueda.trim(),
      if (tipoCliente != null) 'tipoCliente': tipoCliente.value.toString(),
      if (activo != null) 'activo': activo.toString(),
      'pagina': pagina.toString(),
      'tamanoPagina': tamanoPagina.toString(),
    };
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/clientes')
              .replace(queryParameters: query),
          headers: _headers(accessToken),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw ClienteApiException(response.statusCode);
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return ClienteLista.fromJson(data);
  }

  Future<ClienteDetalle> obtenerPorId({
    required String accessToken,
    required String id,
  }) async {
    final response = await _client
        .get(
          Uri.parse('${ApiConfig.baseUrl}/api/clientes/$id'),
          headers: _headers(accessToken),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw ClienteApiException(response.statusCode);
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return ClienteDetalle.fromJson(data);
  }

  void close() => _client.close();
}
