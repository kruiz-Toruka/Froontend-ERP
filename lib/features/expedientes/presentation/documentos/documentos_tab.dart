import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/expedientes/documentos_api_service.dart';
import '../../../../domain/expedientes/documento_expediente.dart';
import 'datos_extraidos_dialog.dart';
import 'subir_documento_dialog.dart';

class DocumentosTab extends StatefulWidget {
  const DocumentosTab({
    super.key,
    required this.expedienteId,
    required this.token,
    required this.puedeSubir,
    required this.puedeVer,
    required this.onDatosConfirmados,
    this.service,
  });
  final String expedienteId;
  final String token;
  final bool puedeSubir;
  final bool puedeVer;
  final VoidCallback onDatosConfirmados;
  final DocumentosApiService? service;

  @override
  State<DocumentosTab> createState() => _DocumentosTabState();
}

class _DocumentosTabState extends State<DocumentosTab> {
  late final _service = widget.service ?? DocumentosApiService();
  List<DocumentoExpediente> _documentos = [];
  bool _loading = false;
  String? _error;
  String? _procesando;

  @override
  void initState() {
    super.initState();
    if (widget.puedeVer) _cargar();
  }

  @override
  void didUpdateWidget(DocumentosTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expedienteId != widget.expedienteId ||
        (!oldWidget.puedeVer && widget.puedeVer)) {
      if (widget.puedeVer) _cargar();
    }
  }

  @override
  void dispose() {
    if (widget.service == null) _service.close();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final docs = await _service.listar(widget.token, widget.expedienteId);
      if (mounted) setState(() => _documentos = docs);
    } on DocumentoApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      debugPrint('Error al consultar documentos.');
      if (mounted) {
        setState(() => _error = 'No se pudieron cargar los documentos.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _mensaje(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _subir() async {
    final doc = await showDialog<DocumentoExpediente>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SubirDocumentoDialog(
        service: _service,
        token: widget.token,
        expedienteId: widget.expedienteId,
      ),
    );
    if (!mounted || doc == null) return;
    await _procesar(doc, recienSubido: true);
  }

  Future<void> _procesar(
    DocumentoExpediente documento, {
    bool recienSubido = false,
  }) async {
    if (_procesando != null) return;
    if (!recienSubido) {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Procesar documento'),
          content: const Text(
            'Al procesar de nuevo se reemplazan los datos extraídos anteriores, '
            'incluidas sus validaciones. ¿Deseas continuar?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Procesar'),
            ),
          ],
        ),
      );
      if (!mounted || confirmar != true) return;
    }
    setState(() => _procesando = documento.id);
    var procesado = false;
    try {
      await _service.procesar(widget.token, widget.expedienteId, documento.id);
      procesado = true;
      final datos = await _service.obtenerDatos(
        widget.token,
        widget.expedienteId,
        documento.id,
      );
      if (!mounted) return;
      await _cargar();
      if (mounted) {
        setState(() => _procesando = null);
        await _mostrarDatos(datos, documento);
      }
    } on DocumentoApiException catch (error) {
      if (mounted) {
        _mensaje(
          procesado
              ? 'El documento se procesó, pero no se pudieron consultar los datos: ${error.message}'
              : 'El documento está guardado, pero no se completó el procesamiento: ${error.message}',
        );
      }
      if (mounted) await _cargar();
    } catch (_) {
      debugPrint('Error al procesar o consultar documento.');
      if (mounted) {
        _mensaje(
          'El documento está guardado. No se pudo confirmar el procesamiento; '
          'consulta los datos antes de intentar procesarlo de nuevo.',
        );
      }
      if (mounted) await _cargar();
    } finally {
      if (mounted) setState(() => _procesando = null);
    }
  }

  Future<void> _revisar(DocumentoExpediente doc) async {
    if (_procesando != null) return;
    setState(() => _procesando = doc.id);
    try {
      final datos = await _service.obtenerDatos(
        widget.token,
        widget.expedienteId,
        doc.id,
      );
      if (mounted) {
        setState(() => _procesando = null);
        await _mostrarDatos(datos, doc);
      }
    } on DocumentoApiException catch (error) {
      if (mounted) _mensaje(error.message);
    } catch (_) {
      debugPrint('Error al consultar datos extraídos.');
      if (mounted) _mensaje('No se pudieron consultar los datos extraídos.');
    } finally {
      if (mounted) setState(() => _procesando = null);
    }
  }

  Future<void> _mostrarDatos(
    DatosExtraidos datos,
    DocumentoExpediente documento,
  ) async {
    final confirmado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => DatosExtraidosDialog(
        datos: datos,
        nombreArchivo: documento.nombre,
        onAbrirOriginal: () => _abrir(documento),
        service: _service,
        token: widget.token,
        expedienteId: widget.expedienteId,
        puedeConfirmar:
            widget.puedeSubir &&
            (datos.estado.toLowerCase() == 'transcrito' ||
                datos.estado.toLowerCase() == 'validado'),
      ),
    );
    if (!mounted) return;
    if (confirmado == true) {
      _mensaje('Datos validados correctamente.');
      widget.onDatosConfirmados();
    }
  }

  Future<void> _abrir(DocumentoExpediente doc) async {
    try {
      final url = await _service.obtenerUrl(
        widget.token,
        widget.expedienteId,
        doc.id,
      );
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw StateError('No se pudo abrir el documento.');
      }
    } on DocumentoApiException catch (error) {
      if (mounted) _mensaje(error.message);
    } catch (_) {
      debugPrint('Error al abrir documento.');
      if (mounted) _mensaje('No se pudo abrir el documento.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.puedeVer) {
      return Text(
        'No tienes permiso para consultar los documentos.',
        style: TextStyle(color: TC.muted),
      );
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Documentos del expediente',
                    style: TextStyle(
                      color: TC.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Carga y revisa los datos extraídos de cada documento.',
                    style: TextStyle(color: TC.muted, fontSize: 12),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                children: [
                  IconButton(
                    onPressed: _loading ? null : _cargar,
                    tooltip: 'Actualizar documentos',
                    icon: const Icon(Icons.refresh),
                  ),
                  if (widget.puedeSubir)
                    FilledButton.icon(
                      onPressed: _procesando == null ? _subir : null,
                      icon: const Icon(Icons.upload_file_outlined),
                      label: const Text('Agregar documento'),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_procesando != null) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text(
              'Procesando o consultando datos...',
              style: TextStyle(color: TC.muted),
            ),
            const SizedBox(height: 12),
          ],
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            Column(
              children: [
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                TextButton(onPressed: _cargar, child: const Text('Reintentar')),
              ],
            )
          else if (_documentos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  Icon(Icons.folder_open_outlined, size: 36, color: TC.soft),
                  const SizedBox(height: 8),
                  Text(
                    'Todavía no hay documentos en este expediente.',
                    style: TextStyle(color: TC.muted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            for (final doc in _documentos)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: TC.surfaceAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: TC.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.description_outlined, color: TC.blue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doc.nombre,
                                style: TextStyle(
                                  color: TC.text,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${doc.tipo.label}${doc.lado == null ? '' : ' · ${doc.lado!.label}'} · ${doc.estado.label}',
                                style: TextStyle(color: TC.muted, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _abrir(doc),
                          icon: const Icon(Icons.open_in_new, size: 16),
                          label: const Text('Abrir'),
                        ),
                        OutlinedButton.icon(
                          onPressed: _procesando == null
                              ? () => _revisar(doc)
                              : null,
                          icon: const Icon(Icons.fact_check_outlined, size: 16),
                          label: const Text('Revisar datos'),
                        ),
                        if (widget.puedeSubir)
                          TextButton.icon(
                            onPressed: _procesando == null
                                ? () => _procesar(doc)
                                : null,
                            icon: const Icon(
                              Icons.document_scanner_outlined,
                              size: 16,
                            ),
                            label: const Text('Procesar de nuevo'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
