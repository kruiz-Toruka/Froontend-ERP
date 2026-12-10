import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/expedientes/documentos_api_service.dart';
import '../../../../domain/enums.dart';

const maximoDocumentoBytes = 20 * 1024 * 1024;

String validarArchivoDocumento(String nombre, Uint8List bytes) {
  if (bytes.isEmpty || bytes.length > maximoDocumentoBytes) {
    throw const FormatException('El archivo debe tener entre 1 byte y 20 MB.');
  }
  final extension = nombre.split('.').last.toLowerCase();
  bool empieza(List<int> firma) =>
      bytes.length >= firma.length &&
      firma.asMap().entries.every((entry) => bytes[entry.key] == entry.value);
  if (extension == 'pdf') {
    final header = [0x25, 0x50, 0x44, 0x46, 0x2d];
    final limite = bytes.length < 1024 ? bytes.length : 1024;
    for (var i = 0; i + header.length <= limite; i++) {
      if (header.asMap().entries.every(
        (entry) => bytes[i + entry.key] == entry.value,
      )) {
        return 'application/pdf';
      }
    }
  }
  if ((extension == 'jpg' || extension == 'jpeg') &&
      empieza([0xff, 0xd8, 0xff])) {
    return 'image/jpeg';
  }
  if (extension == 'png' && empieza([137, 80, 78, 71, 13, 10, 26, 10])) {
    return 'image/png';
  }
  if ((extension == 'tif' || extension == 'tiff') &&
      (empieza([0x49, 0x49, 0x2a, 0x00]) ||
          empieza([0x4d, 0x4d, 0x00, 0x2a]) ||
          empieza([0x49, 0x49, 0x2b, 0x00, 0x08, 0x00, 0x00, 0x00]) ||
          empieza([0x4d, 0x4d, 0x00, 0x2b, 0x00, 0x08, 0x00, 0x00]))) {
    return 'image/tiff';
  }
  throw const FormatException('Selecciona un PDF, JPG, PNG o TIFF válido.');
}

class SubirDocumentoDialog extends StatefulWidget {
  const SubirDocumentoDialog({
    super.key,
    required this.service,
    required this.token,
    required this.expedienteId,
  });
  final DocumentosApiService service;
  final String token;
  final String expedienteId;

  @override
  State<SubirDocumentoDialog> createState() => _SubirDocumentoDialogState();
}

class _SubirDocumentoDialogState extends State<SubirDocumentoDialog> {
  final _descripcion = TextEditingController();
  TipoDocumento _tipo = TipoDocumento.cedula;
  LadoDocumento? _lado;
  DateTime? _vencimiento;
  bool _revision = false;
  bool _loading = false;
  String? _error;
  String? _nombre;
  String? _contenido;
  Uint8List? _bytes;

  @override
  void dispose() {
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _seleccionar() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'tif', 'tiff'],
        withData: false,
      );
      if (result == null) return;
      final archivo = result.files.single;
      if (archivo.path == null) {
        throw const FormatException(
          'No se pudo acceder al archivo seleccionado.',
        );
      }
      final file = File(archivo.path!);
      final length = await file.length();
      if (length == 0 || length > maximoDocumentoBytes) {
        throw const FormatException(
          'El archivo debe tener entre 1 byte y 20 MB.',
        );
      }
      final bytes = await file.readAsBytes();
      final tipo = validarArchivoDocumento(archivo.name, bytes);
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _nombre = archivo.name;
        _contenido = tipo;
        _error = null;
      });
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      debugPrint('Error al seleccionar el documento.');
      if (mounted) {
        setState(() => _error = 'No se pudo leer el archivo seleccionado.');
      }
    }
  }

  Future<void> _subir() async {
    if (_bytes == null || _nombre == null || _contenido == null) {
      setState(() => _error = 'Selecciona un documento antes de continuar.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final documento = await widget.service.subir(
        token: widget.token,
        expedienteId: widget.expedienteId,
        tipo: _tipo,
        nombre: _nombre!,
        tipoContenido: _contenido!,
        bytes: _bytes!,
        lado: _lado,
        vencimiento: _vencimiento,
        descripcion: _descripcion.text,
        requiereRevision: _revision,
      );
      if (mounted) Navigator.of(context).pop(documento);
    } on DocumentoApiException catch (error) {
      if (mounted) {
        setState(
          () => _error = error.statusCode >= 500
              ? '${error.message} Comprueba el listado antes de reintentar para evitar duplicados.'
              : error.message,
        );
      }
    } catch (_) {
      debugPrint('Error al subir el documento.');
      if (mounted) {
        setState(
          () => _error = 'No se pudo confirmar la carga. Antes de reintentar, comprueba el listado para evitar duplicados.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_loading,
      child: AlertDialog(
        title: const Text('Agregar documento'),
        content: SizedBox(
          width: 580,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<TipoDocumento>(
                  initialValue: _tipo,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de documento',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final tipo in TipoDocumento.values)
                      DropdownMenuItem(value: tipo, child: Text(tipo.label)),
                  ],
                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value != null) setState(() => _tipo = value);
                        },
                ),
                const SizedBox(height: 14),
                _ReferenciaDocumento(tipo: _tipo),
                const SizedBox(height: 14),
                DropdownButtonFormField<LadoDocumento?>(
                  initialValue: _lado,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Lado (opcional)',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem<LadoDocumento?>(
                      value: null,
                      child: Text('No especificado'),
                    ),
                    for (final lado in LadoDocumento.values)
                      DropdownMenuItem(value: lado, child: Text(lado.label)),
                  ],
                  onChanged: _loading
                      ? null
                      : (value) => setState(() => _lado = value),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _loading ? null : _seleccionar,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(_nombre ?? 'Seleccionar archivo'),
                ),
                Text(
                  'PDF, JPG, PNG o TIFF · máximo 20 MB',
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descripcion,
                  enabled: !_loading,
                  maxLength: 500,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _loading
                          ? null
                          : () async {
                              final fecha = await showDatePicker(
                                context: context,
                                initialDate: _vencimiento ?? DateTime.now(),
                                firstDate: DateTime(1900),
                                lastDate: DateTime(2100),
                              );
                              if (fecha != null && mounted) {
                                setState(() => _vencimiento = fecha);
                              }
                            },
                      icon: const Icon(Icons.event_outlined, size: 18),
                      label: Text(
                        _vencimiento == null
                            ? 'Vencimiento (opcional)'
                            : '${_vencimiento!.day}/${_vencimiento!.month}/${_vencimiento!.year}',
                      ),
                    ),
                    if (_vencimiento != null)
                      TextButton(
                        onPressed: _loading
                            ? null
                            : () => setState(() => _vencimiento = null),
                        child: const Text('Quitar fecha'),
                      ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Requiere revisión'),
                  value: _revision,
                  onChanged: _loading
                      ? null
                      : (value) => setState(() => _revision = value),
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _loading ? null : () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: _loading ? null : _subir,
            icon: _loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_outlined),
            label: Text(_loading ? 'Subiendo...' : 'Subir y procesar'),
          ),
        ],
      ),
    );
  }
}

class _ReferenciaDocumento extends StatelessWidget {
  const _ReferenciaDocumento({required this.tipo});
  final TipoDocumento tipo;

  @override
  Widget build(BuildContext context) {
    final identidad =
        tipo == TipoDocumento.cedula || tipo == TipoDocumento.pasaporte;
    final icon = switch (tipo) {
      TipoDocumento.cedula => Icons.badge_outlined,
      TipoDocumento.rnc => Icons.business_outlined,
      TipoDocumento.pasaporte => Icons.public_outlined,
      TipoDocumento.titulo => Icons.home_work_outlined,
      TipoDocumento.poder => Icons.gavel_outlined,
      TipoDocumento.contrato => Icons.handshake_outlined,
      TipoDocumento.otro => Icons.description_outlined,
    };
    final titulo = tipo == TipoDocumento.titulo
        ? 'Título de propiedad'
        : tipo.label;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TC.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'REFERENCIA VISUAL · SIN DATOS REALES',
            style: TextStyle(
              color: TC.muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: identidad ? 250 : 200,
              height: identidad ? 145 : 190,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: TC.surface,
                borderRadius: BorderRadius.circular(identidad ? 12 : 4),
                border: Border.all(color: TC.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .08),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: TC.blue, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          titulo.toUpperCase(),
                          maxLines: 2,
                          style: TextStyle(
                            color: TC.text,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (identidad) ...[
                          Container(
                            width: 48,
                            height: 60,
                            decoration: BoxDecoration(
                              color: TC.surfaceAlt,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Icon(Icons.person_outline, color: TC.soft),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final width in [1.0, .8, .95, .65]) ...[
                                FractionallySizedBox(
                                  widthFactor: width,
                                  child: Container(
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: TC.border,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'EJEMPLO',
                    style: TextStyle(
                      color: TC.soft,
                      fontSize: 9,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
