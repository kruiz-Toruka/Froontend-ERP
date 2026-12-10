import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/expedientes/documentos_api_service.dart';
import '../../../../domain/expedientes/documento_expediente.dart';

class DatosExtraidosDialog extends StatefulWidget {
  const DatosExtraidosDialog({
    super.key,
    required this.datos,
    required this.nombreArchivo,
    required this.onAbrirOriginal,
    required this.service,
    required this.token,
    required this.expedienteId,
    required this.puedeConfirmar,
  });
  final DatosExtraidos datos;
  final String nombreArchivo;
  final VoidCallback onAbrirOriginal;
  final DocumentosApiService service;
  final String token;
  final String expedienteId;
  final bool puedeConfirmar;

  @override
  State<DatosExtraidosDialog> createState() => _DatosExtraidosDialogState();
}

class _DatosExtraidosDialogState extends State<DatosExtraidosDialog> {
  late final List<TextEditingController> _valores;
  late final List<bool> _validados;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _valores = widget.datos.sugerencias
        .map((dato) => TextEditingController(text: dato.valor ?? ''))
        .toList();
    _validados = widget.datos.sugerencias.map((dato) => dato.validado).toList();
  }

  @override
  void dispose() {
    for (final controller in _valores) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _confirmar() async {
    if (_validados.isEmpty || _validados.any((validado) => !validado)) {
      setState(() => _error = 'Revisa y marca cada dato antes de confirmar.');
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar datos'),
        content: const Text(
          'Esta acción valida el documento y puede actualizar los datos del cliente. '
          'Los valores vacíos no se aplicarán al cliente. ¿Deseas continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final datos = [
        for (var i = 0; i < _valores.length; i++)
          {
            'clave': widget.datos.sugerencias[i].clave,
            'nombreVisible': widget.datos.sugerencias[i].nombre,
            'valor': _valores[i].text,
            'tipoDato': widget.datos.sugerencias[i].tipoDato,
            'confianza': widget.datos.sugerencias[i].confianza,
            'validado': _validados[i],
          },
      ];
      await widget.service.confirmar(
        widget.token,
        widget.expedienteId,
        widget.datos.documentoId,
        datos,
      );
      if (mounted) Navigator.pop(context, true);
    } on DocumentoApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      debugPrint('Error al confirmar los datos extraídos.');
      if (mounted) {
        setState(
          () => _error = 'No se pudo confirmar la operación. Vuelve a consultar los datos antes de reintentar.',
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
        title: const Text('Revisar datos extraídos'),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.nombreArchivo,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _loading ? null : widget.onAbrirOriginal,
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Abrir documento original'),
                  ),
                ),
                Text(
                  'Estado de extracción: ${widget.datos.estado}',
                  style: TextStyle(color: TC.muted),
                ),
                const SizedBox(height: 8),
                Text(
                  'Comprueba cada valor con el documento original antes de validarlo.',
                  style: TextStyle(color: TC.muted, fontSize: 12),
                ),
                if (_valores.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${_validados.where((validado) => validado).length} de ${_validados.length} datos revisados',
                      style: TextStyle(color: TC.muted),
                    ),
                  ),
                if (widget.datos.texto?.isNotEmpty == true)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Ver texto extraído'),
                    children: [SelectableText(widget.datos.texto!)],
                  ),
                if (_valores.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text('No hay datos sugeridos para validar.'),
                  ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final ancho = constraints.maxWidth >= 500
                        ? (constraints.maxWidth - 16) / 2
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: 16,
                      children: [
                        for (var i = 0; i < _valores.length; i++)
                          SizedBox(
                            width: ancho,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _valores[i],
                                  enabled: widget.puedeConfirmar && !_loading,
                                  onChanged: (_) =>
                                      setState(() => _validados[i] = false),
                                  decoration: InputDecoration(
                                    labelText:
                                        widget.datos.sugerencias[i].nombre,
                                    border: const OutlineInputBorder(),
                                    helperText:
                                        widget.datos.sugerencias[i].confianza ==
                                            null
                                        ? null
                                        : 'Confianza: ${(widget.datos.sugerencias[i].confianza! * 100).toStringAsFixed(0)}%',
                                  ),
                                ),
                                CheckboxListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  title: const Text('He revisado este dato'),
                                  value: _validados[i],
                                  onChanged: widget.puedeConfirmar && !_loading
                                      ? (value) => setState(
                                          () => _validados[i] = value == true,
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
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
            onPressed: _loading ? null : () => Navigator.pop(context, false),
            child: const Text('Cerrar'),
          ),
          if (widget.puedeConfirmar && _valores.isNotEmpty)
            FilledButton(
              onPressed: _loading ? null : _confirmar,
              child: Text(
                _loading
                    ? 'Guardando...'
                    : widget.datos.estado.toLowerCase() == 'validado'
                    ? 'Validar de nuevo'
                    : 'Validar datos',
              ),
            ),
        ],
      ),
    );
  }
}
