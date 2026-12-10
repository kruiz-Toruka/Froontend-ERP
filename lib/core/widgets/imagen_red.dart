import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

// Las URLs SAS cambian de firma al renovarse; la clave usa solo la ruta del blob
// para que la imagen en disco se reutilice entre renovaciones y sesiones.
String claveImagen(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || !uri.queryParameters.containsKey('sig')) return url;
  return uri.replace(query: '', fragment: '').toString().replaceAll('?', '');
}

ImageProvider proveedorImagen(String url) =>
    CachedNetworkImageProvider(url, cacheKey: claveImagen(url));

Image imagenRed(
  String url, {
  BoxFit? fit,
  double? width,
  double? height,
  ImageErrorWidgetBuilder? errorBuilder,
  ImageLoadingBuilder? loadingBuilder,
}) => Image(
  image: proveedorImagen(url),
  fit: fit,
  width: width,
  height: height,
  errorBuilder: errorBuilder,
  loadingBuilder: loadingBuilder,
);

Future<Uint8List?> bytesImagen(String url, {Map<String, String>? headers}) async {
  if (!kIsWeb) {
    try {
      final file = await DefaultCacheManager().getSingleFile(
        url,
        key: claveImagen(url),
        headers: headers,
      );
      final bytes = await file.readAsBytes();
      if (bytes.isNotEmpty) return bytes;
    } catch (_) {
      // Si la caché falla se intenta la descarga directa.
    }
  }
  final response = await http
      .get(Uri.parse(url), headers: headers)
      .timeout(const Duration(seconds: 20));
  if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
    return response.bodyBytes;
  }
  debugPrint('No se pudo cargar la imagen (HTTP ${response.statusCode}).');
  return null;
}
