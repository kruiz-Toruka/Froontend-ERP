import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/expedientes/documentos_api_service.dart';
import '../../../domain/enums.dart';
import '../../../domain/expedientes/documento_expediente.dart';
import 'documentos/subir_documento_dialog.dart';

class ArchivoCedula {
  const ArchivoCedula(this.nombre, this.bytes);

  final String nombre;
  final Uint8List bytes;
}

class ClienteDesdeCedula {
  const ClienteDesdeCedula({
    required this.clienteId,
    required this.documentoId,
    required this.nombreCompleto,
    required this.numeroDocumento,
  });

  final String clienteId;
  final String documentoId;
  final String nombreCompleto;
  final String numeroDocumento;
}

Future<ArchivoCedula?> seleccionarArchivoCedula() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'tif', 'tiff'],
    withData: false,
  );
  if (result == null) return null;
  final archivo = result.files.single;
  if (archivo.path == null) {
    throw const FormatException('No se pudo acceder al archivo seleccionado.');
  }
  final file = File(archivo.path!);
  if (await file.length() > maximoDocumentoBytes) {
    throw const FormatException('El archivo debe tener entre 1 byte y 20 MB.');
  }
  return ArchivoCedula(archivo.name, await file.readAsBytes());
}

class ClienteDesdeCedulaPanel extends StatefulWidget {
  const ClienteDesdeCedulaPanel({
    super.key,
    required this.accessToken,
    required this.onListo,
    this.service,
    this.seleccionarArchivo = seleccionarArchivoCedula,
  });

  final String accessToken;
  final ValueChanged<ClienteDesdeCedula> onListo;
  final DocumentosApiService? service;
  final Future<ArchivoCedula?> Function() seleccionarArchivo;

  @override
  State<ClienteDesdeCedulaPanel> createState() =>
      _ClienteDesdeCedulaPanelState();
}

class _ClienteDesdeCedulaPanelState extends State<ClienteDesdeCedulaPanel> {
  late final DocumentosApiService _service;
  late final bool _ownsService;
  ArchivoCedula? _archivo;
  String? _contenido;
  String? _documentoId;
  DatosExtraidos? _datos;
  List<TextEditingController> _valores = [];
  bool _revisado = false;
  bool _loading = false;
  String? _error;
  String? _estado;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? DocumentosApiService();
  }

  @override
  void dispose() {
    for (final c in _valores) {
      c.dispose();
    }
    if (_ownsService) _service.close();
    super.dispose();
  }

  Future<void> _elegir() async {
    try {
      final archivo = await widget.seleccionarArchivo();
      if (archivo == null) return;
      final contenido = validarArchivoDocumento(archivo.nombre, archivo.bytes);
      if (!mounted) return;
      setState(() {
        _archivo = archivo;
        _contenido = contenido;
        _documentoId = null;
        _datos = null;
        _error = null;
      });
    } on FormatException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo leer el archivo.');
    }
  }

  Future<void> _leer() async {
    final archivo = _archivo;
    if (archivo == null || _contenido == null) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final id =
          _documentoId ??
          await _service.subirTemporal(
            token: widget.accessToken,
            tipo: TipoDocumento.cedula,
            nombre: archivo.nombre,
            tipoContenido: _contenido!,
            bytes: archivo.bytes,
          );
      _documentoId = id;
      final datos = await _service.procesarTemporal(widget.accessToken, id);
      if (!mounted) return;
      for (final c in _valores) {
        c.dispose();
      }
      setState(() {
        _datos = datos;
        _estado = datos.estado;
        _revisado = false;
        _valores = [
          for (final d in datos.sugerencias)
            TextEditingController(text: d.valor ?? ''),
        ];
        if (datos.sugerencias.isEmpty || datos.estado == 'Error') {
          _error = 'No se pudieron leer datos de la imagen. Prueba con otra foto más nítida.';
        }
      });
    } on DocumentoApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo procesar la cédula. Reintenta.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _valor(String clave) {
    final datos = _datos;
    if (datos == null) return '';
    for (var i = 0; i < datos.sugerencias.length; i++) {
      if (datos.sugerencias[i].clave == clave) return _valores[i].text.trim();
    }
    return '';
  }

  Future<void> _confirmar() async {
    final datos = _datos;
    final id = _documentoId;
    if (datos == null || id == null) return;
    if (!_revisado) {
      setState(() => _error = 'Marca que revisaste los datos antes de crear.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resultado = await _service.confirmarTemporal(
        widget.accessToken,
        id,
        [
          for (var i = 0; i < datos.sugerencias.length; i++)
            {
              'clave': datos.sugerencias[i].clave,
              'nombreVisible': datos.sugerencias[i].nombre,
              'valor': _valores[i].text.trim(),
              'tipoDato': datos.sugerencias[i].tipoDato,
              'confianza': 1,
              'validado': true,
            },
        ],
      );
      _terminar(resultado.clienteId, id);
    } on ClienteConDiferenciasException catch (e) {
      if (!mounted) return;
      final conservar = await showDialog<bool>(
        context: context,
        builder: (_) => _DiferenciasDialog(diferencias: e.diferencias),
      );
      if (conservar == true && e.clienteId.isNotEmpty) {
        _terminar(e.clienteId, id);
      }
    } on DocumentoApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudo confirmar los datos. Reintenta.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _terminar(String clienteId, String documentoId) {
    final nombre = '${_valor('nombre')} ${_valor('apellido')}'.trim();
    widget.onListo(
      ClienteDesdeCedula(
        clienteId: clienteId,
        documentoId: documentoId,
        nombreCompleto: nombre.isEmpty ? 'Cliente de la cédula' : nombre,
        numeroDocumento: _valor('numero_documento'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final datos = _datos;
    final tieneDatos = datos != null && datos.sugerencias.isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TC.blue.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.blue.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.document_scanner_outlined, color: TC.blue, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Crear cliente desde la foto de la cédula',
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Sube la foto, revisa los datos detectados y confirma. '
            'No se crea nada hasta que confirmes. También puedes llenar el formulario manualmente.',
            style: TextStyle(color: TC.muted, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _loading ? null : _elegir,
                icon: const Icon(Icons.upload_file, size: 16),
                label: Text(
                  _archivo == null ? 'Seleccionar foto' : 'Cambiar foto',
                ),
              ),
              if (_archivo != null)
                Text(
                  _archivo!.nombre,
                  style: TextStyle(color: TC.muted, fontSize: 12),
                ),
              if (_archivo != null)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2870D5),
                  ),
                  onPressed: _loading ? null : _leer,
                  child: Text(datos == null ? 'Leer cédula' : 'Volver a leer'),
                ),
              if (_loading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          if (tieneDatos && _estado != 'Error') ...[
            const SizedBox(height: 14),
            Text(
              'DATOS DETECTADOS · corrige lo que haga falta',
              style: TextStyle(
                color: TC.soft,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < datos.sugerencias.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(
                  controller: _valores[i],
                  enabled: !_loading,
                  onChanged: (_) => setState(() => _revisado = false),
                  style: TextStyle(fontSize: 13, color: TC.text),
                  decoration: InputDecoration(
                    labelText: datos.sugerencias[i].nombre,
                    isDense: true,
                    border: const OutlineInputBorder(),
                    helperText: datos.sugerencias[i].confianza == null
                        ? null
                        : 'Confianza ${(datos.sugerencias[i].confianza! * 100).toStringAsFixed(0)}%',
                  ),
                ),
              ),
            Row(
              children: [
                Checkbox(
                  value: _revisado,
                  onChanged: _loading
                      ? null
                      : (v) => setState(() => _revisado = v == true),
                ),
                const Expanded(
                  child: Text(
                    'Revisé los datos con la cédula original',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF23845C),
              ),
              onPressed: _loading ? null : _confirmar,
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Confirmar y usar este cliente'),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(color: Color(0xFFBD4D50), fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

class _DiferenciasDialog extends StatelessWidget {
  const _DiferenciasDialog({required this.diferencias});

  final List<DiferenciaCliente> diferencias;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('El cliente ya existe'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Los datos de la cédula difieren de los registrados. '
                'Se conservarán los datos actuales del cliente.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              for (final d in diferencias)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${d.campo}: actual "${d.valorActual ?? '—'}" · cédula "${d.valorExtraido ?? '—'}"',
                    style: TextStyle(color: TC.muted, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Conservar actual y continuar'),
        ),
      ],
    );
  }
}
