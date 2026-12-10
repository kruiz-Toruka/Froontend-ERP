import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/visitas/visitas_api_service.dart';
import '../../../data/visitas/grabadora_nota_voz.dart';
import '../../../data/visitas/visita_capturas_api_service.dart';
import '../../../domain/visitas/visita.dart';
import 'agenda_visitas_page.dart' show fechaVisita;
import 'captura_visita_panel.dart';

class DetalleVisitaDialog extends StatefulWidget {
  const DetalleVisitaDialog({
    super.key,
    required this.visitaId,
    required this.token,
    required this.service,
    this.capturas,
    this.grabadora,
  });
  final String visitaId;
  final String token;
  final VisitasApiService service;
  final VisitaCapturasApiService? capturas;
  final GrabadoraNotaVoz? grabadora;

  @override
  State<DetalleVisitaDialog> createState() => _DetalleVisitaDialogState();
}

class _DetalleVisitaDialogState extends State<DetalleVisitaDialog> {
  Visita? _visita;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final visita = await widget.service.obtener(
        widget.token,
        widget.visitaId,
      );
      if (mounted) setState(() => _visita = visita);
    } on VisitasApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      debugPrint('Error al consultar visita: $error');
      if (mounted) setState(() => _error = 'No se pudo consultar la visita.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _actualizar(Map<String, Object> cambios) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final visita = await widget.service.actualizar(
        widget.token,
        widget.visitaId,
        cambios,
      );
      if (mounted) {
        setState(() => _visita = visita);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Visita actualizada.')));
      }
    } on VisitasApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      debugPrint('Error al actualizar visita: $error');
      if (mounted) {
        setState(
          () => _error = 'No se pudo confirmar la actualización. Consulta la visita antes de reintentar.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reprogramar() async {
    final ahora = DateTime.now();
    final fechaActual = _visita!.fechaProgramada;
    final inicial = fechaActual.isAfter(ahora) ? fechaActual : ahora;
    final fecha = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(ahora.year, ahora.month, ahora.day),
      lastDate: DateTime(2100),
    );
    if (fecha == null || !mounted) return;
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(inicial),
    );
    if (hora == null || !mounted) return;
    final seleccion = DateTime(
      fecha.year,
      fecha.month,
      fecha.day,
      hora.hour,
      hora.minute,
    );
    if (!seleccion.isAfter(DateTime.now())) {
      setState(() => _error = 'La fecha programada debe ser futura.');
      return;
    }
    await _actualizar({
      'fechaProgramadaUtc': seleccion.toUtc().toIso8601String(),
    });
  }

  Future<void> _finalizar() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Finalizar visita'),
        content: const Text(
          'Revisa que hayas validado o rechazado los datos de las notas de voz. '
          'Después de finalizar ya no podrás agregar fotos ni notas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Finalizar'),
          ),
        ],
      ),
    );
    if (confirmar == true && mounted) {
      await _actualizar({'estado': EstadoVisita.realizada.value});
    }
  }

  Future<void> _cancelar() async {
    final motivo = await showDialog<String>(
      context: context,
      builder: (_) => const _MotivoDialog(),
    );
    if (motivo != null && mounted) {
      await _actualizar({
        'estado': EstadoVisita.cancelada.value,
        'motivoCancelacion': motivo,
      });
    }
  }

  Future<void> _editarContacto() async {
    final cambios = await showDialog<Map<String, Object>>(
      context: context,
      builder: (_) => _ContactoDialog(visita: _visita!),
    );
    if (cambios != null && cambios.isNotEmpty && mounted) {
      await _actualizar(cambios);
    }
  }

  Widget _dato(String label, String? valor) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: TC.muted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        SelectableText(
          valor == null || valor.trim().isEmpty ? 'No registrado' : valor,
          style: TextStyle(color: TC.text, fontSize: 13),
        ),
      ],
    ),
  );

  Widget _seccion(String titulo, List<Widget> datos) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: TextStyle(
            color: TC.text,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final columnas = constraints.maxWidth >= 480 ? 2 : 1;
            const espacio = 16.0;
            final ancho = (constraints.maxWidth - espacio * (columnas - 1)) /
                columnas;
            return Wrap(
              spacing: espacio,
              children: [
                for (final dato in datos) SizedBox(width: ancho, child: dato),
              ],
            );
          },
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final visita = _visita;
    return PopScope(
      canPop: !_loading,
      child: AlertDialog(
        title: const Text('Detalle de la visita'),
        content: SizedBox(
          width: 580,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_loading) const Center(child: CircularProgressIndicator()),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  if (visita == null)
                    TextButton(
                      onPressed: _loading ? null : _cargar,
                      child: const Text('Reintentar'),
                    ),
                  const SizedBox(height: 10),
                ],
                if (visita != null) ...[
                  _seccion('Visita', [
                    _dato('Expediente', visita.expedienteCodigo),
                    _dato('Inmueble', visita.inmuebleTitulo),
                    _dato('Dirección del inmueble', visita.inmuebleDireccion),
                    _dato('Tasador', visita.nombreTasador),
                    _dato('Tipo de visita', visita.tipo.label),
                    _dato('Estado', visita.estado.label),
                  ]),
                  _seccion('Horario', [
                    _dato(
                      'Fecha programada',
                      fechaVisita(visita.fechaProgramada),
                    ),
                    if (visita.fechaRealInicio != null)
                      _dato('Inicio real', fechaVisita(visita.fechaRealInicio!)),
                    if (visita.fechaRealFin != null)
                      _dato('Fin real', fechaVisita(visita.fechaRealFin!)),
                    if (visita.fechaReprogramacion != null)
                      _dato(
                        'Reprogramada el',
                        fechaVisita(visita.fechaReprogramacion!),
                      ),
                  ]),
                  _seccion('Contacto y acceso', [
                    _dato('Contacto', visita.nombreContacto),
                    _dato('Teléfono', visita.telefonoContacto),
                    _dato('Dirección confirmada', visita.direccionConfirmada),
                    _dato('Observaciones de acceso', visita.observacionesAcceso),
                    if (visita.personaRecibio != null)
                      _dato('Persona que recibió', visita.personaRecibio),
                  ]),
                  _seccion('Observaciones', [
                    _dato('Observaciones', visita.observaciones),
                    if (visita.motivoCancelacion != null)
                      _dato('Motivo de cancelación', visita.motivoCancelacion),
                  ]),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _loading ? null : _reprogramar,
                        icon: const Icon(Icons.event_repeat, size: 16),
                        label: const Text('Reprogramar'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _loading ? null : _editarContacto,
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('Editar contacto'),
                      ),
                      if (visita.estado != EstadoVisita.cancelada)
                        OutlinedButton.icon(
                          onPressed: _loading ? null : _cancelar,
                          icon: const Icon(Icons.event_busy_outlined, size: 16),
                          label: const Text('Cancelar visita'),
                        ),
                      if (visita.estado == EstadoVisita.programada ||
                          visita.estado == EstadoVisita.reprogramada)
                        FilledButton.icon(
                          onPressed: _loading
                              ? null
                              : () => _actualizar({
                                  'estado': EstadoVisita.enCurso.value,
                                }),
                          icon: const Icon(Icons.play_arrow, size: 16),
                          label: const Text('Iniciar visita'),
                        ),
                      if (visita.estado == EstadoVisita.enCurso)
                        FilledButton.icon(
                          onPressed: _loading ? null : _finalizar,
                          icon: const Icon(
                            Icons.check_circle_outline,
                            size: 16,
                          ),
                          label: const Text('Finalizar visita'),
                        ),
                    ],
                  ),
                  if (visita.estado == EstadoVisita.enCurso ||
                      visita.estado == EstadoVisita.realizada)
                    CapturaVisitaPanel(
                      visitaId: widget.visitaId,
                      token: widget.token,
                      service: widget.capturas,
                      grabadora: widget.grabadora,
                    ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _loading ? null : () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }
}

class _MotivoDialog extends StatefulWidget {
  const _MotivoDialog();
  @override
  State<_MotivoDialog> createState() => _MotivoDialogState();
}

class _MotivoDialogState extends State<_MotivoDialog> {
  final _motivo = TextEditingController();
  String? _error;
  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Cancelar visita'),
    content: TextField(
      controller: _motivo,
      maxLength: 1000,
      maxLines: 3,
      decoration: InputDecoration(
        labelText: 'Motivo obligatorio',
        errorText: _error,
        border: const OutlineInputBorder(),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Volver'),
      ),
      FilledButton(
        onPressed: () {
          final motivo = _motivo.text.trim();
          if (motivo.isEmpty) {
            setState(() => _error = 'Indica el motivo de cancelación.');
            return;
          }
          Navigator.pop(context, motivo);
        },
        child: const Text('Confirmar cancelación'),
      ),
    ],
  );
}

class _ContactoDialog extends StatefulWidget {
  const _ContactoDialog({required this.visita});
  final Visita visita;
  @override
  State<_ContactoDialog> createState() => _ContactoDialogState();
}

class _ContactoDialogState extends State<_ContactoDialog> {
  late final TextEditingController _nombre;
  late final TextEditingController _telefono;
  late final TextEditingController _direccion;
  late final TextEditingController _acceso;
  late final TextEditingController _observaciones;
  late TipoVisita _tipo;

  @override
  void initState() {
    super.initState();
    final v = widget.visita;
    _nombre = TextEditingController(text: v.nombreContacto ?? '');
    _telefono = TextEditingController(text: v.telefonoContacto ?? '');
    _direccion = TextEditingController(text: v.direccionConfirmada ?? '');
    _acceso = TextEditingController(text: v.observacionesAcceso ?? '');
    _observaciones = TextEditingController(text: v.observaciones ?? '');
    _tipo = v.tipo;
  }

  @override
  void dispose() {
    for (final c in [_nombre, _telefono, _direccion, _acceso, _observaciones]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Editar datos de la visita'),
    content: SizedBox(
      width: 500,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<TipoVisita>(
              initialValue: _tipo,
              decoration: const InputDecoration(
                labelText: 'Tipo de visita',
                floatingLabelBehavior: FloatingLabelBehavior.always,
              ),
              items: [
                for (final tipo in TipoVisita.values)
                  DropdownMenuItem(value: tipo, child: Text(tipo.label)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _tipo = value);
              },
            ),
            TextField(
              controller: _nombre,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Nombre del contacto',
                floatingLabelBehavior: FloatingLabelBehavior.always,
              ),
            ),
            TextField(
              controller: _telefono,
              maxLength: 30,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Teléfono del contacto',
                floatingLabelBehavior: FloatingLabelBehavior.always,
              ),
            ),
            TextField(
              controller: _direccion,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Dirección confirmada',
                floatingLabelBehavior: FloatingLabelBehavior.always,
              ),
            ),
            TextField(
              controller: _acceso,
              maxLength: 2000,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Observaciones de acceso',
                floatingLabelBehavior: FloatingLabelBehavior.always,
                hintText: 'Ej.: avisar en recepción',
              ),
            ),
            TextField(
              controller: _observaciones,
              maxLength: 4000,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Observaciones',
                floatingLabelBehavior: FloatingLabelBehavior.always,
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Volver'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, <String, Object>{
          if (_tipo != widget.visita.tipo) 'tipoVisita': _tipo.value,
          if (_nombre.text.trim() != (widget.visita.nombreContacto ?? ''))
            'nombreContacto': _nombre.text.trim(),
          if (_telefono.text.trim() != (widget.visita.telefonoContacto ?? ''))
            'telefonoContacto': _telefono.text.trim(),
          if (_direccion.text.trim() !=
              (widget.visita.direccionConfirmada ?? ''))
            'direccionConfirmada': _direccion.text.trim(),
          if (_acceso.text.trim() != (widget.visita.observacionesAcceso ?? ''))
            'observacionesAcceso': _acceso.text.trim(),
          if (_observaciones.text.trim() != (widget.visita.observaciones ?? ''))
            'observaciones': _observaciones.text.trim(),
        }),
        child: const Text('Guardar'),
      ),
    ],
  );
}
