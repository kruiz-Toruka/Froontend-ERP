import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/usuario/usuario_api_service.dart';

const tamanoMaximoFoto = 5 * 1024 * 1024;

String? tipoFoto(String nombre, Uint8List bytes) {
  final extension = nombre.split('.').last.toLowerCase();
  if ((extension == 'jpg' || extension == 'jpeg') &&
      bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff) {
    return 'image/jpeg';
  }
  if (extension == 'png' &&
      bytes.length >= 8 &&
      [
        137,
        80,
        78,
        71,
        13,
        10,
        26,
        10,
      ].asMap().entries.every((entry) => bytes[entry.key] == entry.value)) {
    return 'image/png';
  }
  if (extension == 'webp' &&
      bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
    return 'image/webp';
  }
  return null;
}

String validarFoto(String nombre, Uint8List bytes) {
  if (bytes.isEmpty || bytes.length > tamanoMaximoFoto) {
    throw const FormatException('La imagen debe tener entre 1 byte y 5 MB.');
  }
  final tipo = tipoFoto(nombre, bytes);
  if (tipo == null) {
    throw const FormatException(
      'Selecciona una imagen JPG, PNG o WebP válida.',
    );
  }
  return tipo;
}

Future<({String blobName, String urlTemporal})?> seleccionarYSubirFoto({
  required BuildContext context,
  required UsuarioApiService service,
  required String accessToken,
  String? usuarioId,
}) async {
  try {
    final seleccion = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      withData: false,
    );
    if (seleccion == null) return null;
    final archivo = seleccion.files.single;
    if (archivo.path == null) {
      throw const FormatException(
        'No se pudo acceder al archivo seleccionado.',
      );
    }
    final file = File(archivo.path!);
    final longitud = await file.length();
    if (longitud == 0) {
      throw const FormatException('La imagen está vacía.');
    }
    if (longitud > tamanoMaximoFoto) {
      throw const FormatException('La imagen no puede superar 5 MB.');
    }
    final bytes = await file.readAsBytes();
    final tipo = validarFoto(archivo.name, bytes);
    final resultado = await service.subirFoto(
      accessToken: accessToken,
      nombreArchivo: archivo.name,
      bytes: bytes,
      tipoContenido: tipo,
      usuarioId: usuarioId,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto actualizada correctamente.')),
      );
    }
    return resultado;
  } on UsuarioApiException catch (error) {
    if (context.mounted) {
      final mensaje =
          error.error ??
          switch (error.statusCode) {
            401 => 'Tu sesión expiró. Inicia sesión nuevamente.',
            403 => 'No tienes permiso para cambiar esta foto.',
            404 => 'No se encontró el usuario.',
            _ => 'No se pudo subir la foto (HTTP ${error.statusCode}).',
          };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensaje)));
    }
  } on FormatException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  } catch (error, stack) {
    debugPrint('Error al seleccionar o subir la foto: $error\n$stack');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo seleccionar o subir la foto.'),
        ),
      );
    }
  }
  return null;
}
