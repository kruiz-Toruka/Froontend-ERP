import 'dart:async';

import 'package:material_ui/material_ui.dart';
import '../../../core/widgets/imagen_red.dart';

import '../../../core/maps/coordenadas.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../shared/presentation/expediente_location_map.dart';

import '../../../data/expedientes/expediente_api_service.dart';
import '../../../data/expedientes/inmueble_realtime_service.dart';
import '../../../data/usuario/usuario_api_service.dart';
import '../../../domain/enums.dart';
import '../../../domain/expedientes/expediente_detalle.dart';
import '../../../domain/usuario/tasador.dart';
import '../../../domain/usuario/usuario_lista.dart';
import 'comparables_tab.dart';
import 'documentos/documentos_tab.dart';
import 'expediente_vista_previa_tab.dart';
import 'visitas_tab.dart';

class ExpedienteDetallePage extends StatefulWidget {
  const ExpedienteDetallePage({
    super.key,
    required this.accessToken,
    required this.expedienteId,
    required this.onBack,
    this.abrirVistaPrevia = false,
    this.abrirDocumentos = false,
  });

  final String accessToken;
  final String expedienteId;
  final VoidCallback onBack;
  final bool abrirVistaPrevia;
  final bool abrirDocumentos;

  @override
  State<ExpedienteDetallePage> createState() => _ExpedienteDetallePageState();
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.children, this.subtitle});

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: TC.text,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(subtitle!, style: TextStyle(color: TC.soft, fontSize: 9)),
          ],
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _DataField extends StatelessWidget {
  const _DataField(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: TC.soft,
            fontSize: 8,
            fontWeight: FontWeight.w800,
            letterSpacing: .5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: TC.text,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ResponsableRow extends StatelessWidget {
  const _ResponsableRow({required this.role, required this.responsable});

  final String role;
  final ExpedienteResponsable responsable;

  @override
  Widget build(BuildContext context) {
    final initials = responsable.nombreCompleto
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((part) => part.isEmpty ? '' : part[0])
        .join()
        .toUpperCase();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: TC.dark
                  ? const Color(0xFF2B3A55)
                  : const Color(0xFFE9EFF9),
              borderRadius: BorderRadius.circular(50),
            ),
            child: Text(
              initials,
              style: TextStyle(
                color: TC.dark
                    ? const Color(0xFFBFD4F5)
                    : const Color(0xFF406596),
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  responsable.nombreCompleto,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(role, style: TextStyle(color: TC.muted, fontSize: 9)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Documentos básicos obligatorios: una identificación y el título.
List<String> faltantesDocumentacion(ExpedienteDetalle detail) {
  bool recibido(Set<TipoDocumento> tipos) => detail.documentos.any(
    (d) =>
        tipos.contains(d.tipoDocumento) &&
        (d.estado == EstadoDocumento.validado ||
            d.estado == EstadoDocumento.recibido),
  );
  return [
    if (!recibido({
      TipoDocumento.cedula,
      TipoDocumento.rnc,
      TipoDocumento.pasaporte,
    }))
      'identificación',
    if (!recibido({TipoDocumento.titulo})) 'título',
  ];
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.label,
    required this.value,
    required this.done,
  });

  final String label;
  final String value;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 18,
            height: 18,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: done
                  ? const Color(0xFF23845C).withValues(alpha: .15)
                  : TC.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: Icon(
              done ? Icons.check : Icons.circle_outlined,
              size: 11,
              color: done ? const Color(0xFF23845C) : TC.soft,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(value, style: TextStyle(color: TC.muted, fontSize: 9)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MovimientoRow extends StatelessWidget {
  const _MovimientoRow(this.movimiento);

  final ExpedienteMovimientoDetalle movimiento;

  @override
  Widget build(BuildContext context) {
    final date = movimiento.creadoEnUtc.toLocal();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 4),
            decoration: const BoxDecoration(
              color: Color(0xFF3973DD),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  movimiento.tipoMovimiento.label,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (movimiento.comentario != null)
                  Text(
                    movimiento.comentario!,
                    style: TextStyle(color: TC.muted, fontSize: 9),
                  ),
                Text(
                  '${movimiento.usuario.nombreCompleto} · '
                  '${date.day}/${date.month}/${date.year} '
                  '${date.hour.toString().padLeft(2, '0')}:'
                  '${date.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(color: TC.soft, fontSize: 8),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpedienteDetallePageState extends State<ExpedienteDetallePage> {
  final _service = ExpedienteApiService();
  ExpedienteDetalle? _detalle;
  bool _loading = true;
  String? _error;
  int _tabIndex = 0;
  UbicacionSeleccionada? _ubicacionSeleccionada;
  InmuebleRealtimeService? _realtime;
  String? _realtimeError;
  Timer? _refreshTimer;
  bool _refreshing = false;
  bool _refreshPending = false;
  bool _connectingRealtime = false;
  bool _restartRealtimePending = false;
  bool _guardandoUbicacion = false;
  int _detailGeneration = 0;

  static const _tabs = [
    'Resumen',
    'Datos del inmueble',
    'Documentos',
    'Visitas',
    'Comparables',
    'Valoración',
    'Pagos',
    'Vista previa',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.abrirVistaPrevia) {
      _tabIndex = 7;
    } else if (widget.abrirDocumentos) {
      _tabIndex = 2;
    }
    _load();
  }

  @override
  void didUpdateWidget(ExpedienteDetallePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expedienteId != widget.expedienteId ||
        oldWidget.accessToken != widget.accessToken) {
      _refreshTimer?.cancel();
      _refreshPending = false;
      final realtime = _realtime;
      _realtime = null;
      if (realtime != null) unawaited(realtime.dispose());
      _detalle = null;
      _ubicacionSeleccionada = null;
      _realtimeError = null;
      _load();
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    final realtime = _realtime;
    _realtime = null;
    if (realtime != null) unawaited(realtime.dispose());
    _service.close();
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_detailGeneration;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await _service.obtenerPorId(
        accessToken: widget.accessToken,
        id: widget.expedienteId,
      );
      if (!mounted || generation != _detailGeneration) return;
      setState(() {
        _detalle = detail;
        _ubicacionSeleccionada = null;
      });
      if (_realtime == null) unawaited(_startRealtime());
    } on ExpedienteApiException catch (error) {
      if (!mounted || generation != _detailGeneration) return;
      setState(() {
        _error = error.statusCode == 404
            ? 'No se encontró el expediente solicitado.'
            : error.statusCode == 401
            ? 'No tienes permiso para ver este expediente.'
            : 'No se pudo cargar el expediente (${error.statusCode}).';
      });
    } catch (_) {
      if (!mounted || generation != _detailGeneration) return;
      setState(() {
        _error = 'No se pudo conectar con el servidor.';
      });
    } finally {
      if (mounted && generation == _detailGeneration) {
        setState(() => _loading = false);
        if (_refreshPending) {
          _refreshPending = false;
          _scheduleRefresh();
        }
      }
    }
  }

  Future<void> _startRealtime() async {
    if (_connectingRealtime) {
      _restartRealtimePending = true;
      return;
    }
    final detail = _detalle;
    if (detail == null) return;
    final generation = _detailGeneration;
    setState(() => _connectingRealtime = true);
    try {
      final previous = _realtime;
      _realtime = null;
      if (previous != null) await previous.dispose();
      if (!mounted) return;
      if (generation != _detailGeneration) {
        _restartRealtimePending = true;
        return;
      }
      late final InmuebleRealtimeService realtime;
      realtime = InmuebleRealtimeService(
        accessToken: widget.accessToken,
        expedienteId: detail.id,
        inmuebleId: detail.inmueble.id,
        onUpdate: () {
          if (mounted && identical(_realtime, realtime)) _scheduleRefresh();
        },
        onConnected: () {
          if (!mounted || !identical(_realtime, realtime)) return;
          setState(() => _realtimeError = null);
          _scheduleRefresh();
        },
        onError: () {
          if (!mounted || !identical(_realtime, realtime)) return;
          setState(() {
            _realtimeError =
                'No se pudo mantener la actualización en tiempo real.';
          });
        },
      );
      _realtime = realtime;
      await realtime.start();
    } catch (_) {
      if (mounted && generation == _detailGeneration) {
        setState(() {
          _realtimeError = 'No se pudo conectar a las actualizaciones.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _connectingRealtime = false);
        final restart = _restartRealtimePending;
        _restartRealtimePending = false;
        if (restart && _detalle != null) {
          unawaited(_startRealtime());
        }
      }
    }
  }

  void _scheduleRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer(const Duration(milliseconds: 200), () {
      unawaited(_refreshDetalle());
    });
  }

  Future<void> _refreshDetalle() async {
    if (_refreshing || _loading) {
      _refreshPending = true;
      return;
    }
    _refreshing = true;
    final generation = _detailGeneration;
    try {
      final detail = await _service.obtenerPorId(
        accessToken: widget.accessToken,
        id: widget.expedienteId,
      );
      if (!mounted || generation != _detailGeneration) return;
      setState(() {
        _detalle = detail;
        _ubicacionSeleccionada = null;
      });
    } catch (_) {
      if (mounted && generation == _detailGeneration) {
        setState(() {
          _realtimeError = 'No se pudieron actualizar los datos del inmueble.';
        });
      }
    } finally {
      _refreshing = false;
      if (mounted && _refreshPending) {
        _refreshPending = false;
        _scheduleRefresh();
      }
    }
  }

  Future<void> _guardarUbicacionSeleccionada(
    ExpedienteDetalle detail,
    UbicacionSeleccionada seleccion,
  ) async {
    if (_guardandoUbicacion) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Espera a que termine el guardado.')),
      );
      return;
    }
    final inmueble = detail.inmueble;
    final direccion = seleccion.direccion?.trim().isNotEmpty == true
        ? seleccion.direccion!.trim()
        : inmueble.direccion;
    final sector = seleccion.sector?.trim().isNotEmpty == true
        ? seleccion.sector!.trim()
        : inmueble.sector;
    final ciudad = seleccion.ciudad?.trim().isNotEmpty == true
        ? seleccion.ciudad!.trim()
        : inmueble.ciudad;
    final provincia = seleccion.provincia?.trim().isNotEmpty == true
        ? seleccion.provincia!.trim()
        : inmueble.provincia;

    if (direccion.trim().isEmpty ||
        ciudad.trim().isEmpty ||
        provincia.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Se necesita dirección, ciudad y provincia para guardar la ubicación.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _guardandoUbicacion = true;
      _ubicacionSeleccionada = seleccion;
    });
    try {
      await _service.actualizarUbicacion(
        accessToken: widget.accessToken,
        expedienteId: detail.id,
        latitud: seleccion.latitud,
        longitud: seleccion.longitud,
        altitudMetros: seleccion.altitudMetros,
        direccion: direccion,
        sector: sector,
        ciudad: ciudad,
        provincia: provincia,
        googlePlaceId: seleccion.googlePlaceId,
        direccionGoogle: seleccion.direccionGoogle,
        precisionUbicacionMetros: seleccion.precisionUbicacionMetros,
        fuenteUbicacion: seleccion.fuenteUbicacion ?? 'GoogleMaps',
      );
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ubicación actualizada correctamente.')),
      );
    } on ExpedienteApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.statusCode == 401
                ? 'No tienes permiso para actualizar la ubicación.'
                : 'No se pudo guardar la ubicación (${error.statusCode}).',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo conectar con el servidor.')),
      );
    } finally {
      if (mounted) setState(() => _guardandoUbicacion = false);
    }
  }

  Future<void> _showAsignarTasadorDialog(ExpedienteDetalle detail) async {
    final observacionController = TextEditingController();
    DateTime? fechaInspeccion = detail.fechaInspeccionUtc?.toLocal();
    List<Tasador> tasadores = [];
    String? tasadoresError;
    Tasador? tasadorSeleccionado;

    try {
      tasadores = await _service.obtenerTasadores(
        accessToken: widget.accessToken,
      );
    } on ExpedienteApiException catch (error) {
      tasadoresError = error.statusCode == 401
          ? 'No tienes permiso para consultar tasadores.'
          : 'No se pudieron cargar los tasadores (${error.statusCode}).';
    } catch (_) {
      tasadoresError = 'No se pudo conectar con el servidor.';
    }
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Asignar tasador'),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (tasadoresError != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFB42318).withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tasadoresError,
                      style: const TextStyle(
                        color: Color(0xFFB42318),
                        fontSize: 11,
                      ),
                    ),
                  )
                else if (tasadores.isEmpty)
                  Text(
                    'No hay tasadores activos disponibles.',
                    style: TextStyle(color: TC.muted, fontSize: 11),
                  )
                else
                  DropdownButtonFormField<Tasador>(
                    initialValue: tasadorSeleccionado,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Tasador',
                      border: OutlineInputBorder(),
                    ),
                    items: tasadores
                        .map(
                          (tasador) => DropdownMenuItem(
                            value: tasador,
                            child: Row(
                              children: [
                                UserAvatar(
                                  initials: [tasador.nombre, tasador.apellido]
                                      .where((part) => part.trim().isNotEmpty)
                                      .map((part) => part.trim()[0])
                                      .join()
                                      .toUpperCase(),
                                  imageSource: tasador.foto,
                                  size: 28,
                                  renovarFoto: () async {
                                    final actualizados = await _service
                                        .obtenerTasadores(
                                          accessToken: widget.accessToken,
                                        );
                                    for (final actual in actualizados) {
                                      if (actual.id == tasador.id) {
                                        return actual.foto;
                                      }
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${tasador.nombreCompleto}'
                                    '${tasador.codigoEmpleado.isEmpty ? '' : ' · ${tasador.codigoEmpleado}'}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setDialogState(() {
                        tasadorSeleccionado = value;
                      });
                    },
                  ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: dialogContext,
                      initialDate:
                          fechaInspeccion ??
                          DateTime.now().add(const Duration(days: 1)),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                    );
                    if (date == null) return;
                    if (!dialogContext.mounted) return;
                    final time = await showTimePicker(
                      context: dialogContext,
                      initialTime: TimeOfDay.fromDateTime(
                        fechaInspeccion ?? DateTime.now(),
                      ),
                    );
                    if (time == null) return;
                    setDialogState(() {
                      fechaInspeccion = DateTime(
                        date.year,
                        date.month,
                        date.day,
                        time.hour,
                        time.minute,
                      );
                    });
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(
                    fechaInspeccion == null
                        ? 'Seleccionar fecha de inspección'
                        : _formatDate(fechaInspeccion!),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: observacionController,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 2000,
                  decoration: const InputDecoration(
                    labelText: 'Observación',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (tasadorSeleccionado == null) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Selecciona un tasador.')),
                  );
                  return;
                }
                if (fechaInspeccion == null ||
                    fechaInspeccion!.isBefore(DateTime.now())) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('La fecha de inspección debe ser futura.'),
                    ),
                  );
                  return;
                }

                try {
                  final resultado = await _service.asignarTasador(
                    accessToken: widget.accessToken,
                    expedienteId: detail.id,
                    tasadorId: tasadorSeleccionado!.id,
                    fechaInspeccionUtc: fechaInspeccion!,
                    observacion: observacionController.text,
                  );
                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  await _load();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${resultado.nombreTasador} fue asignado '
                        'al expediente ${resultado.codigo}.',
                      ),
                    ),
                  );
                } on ExpedienteApiException catch (error) {
                  if (!dialogContext.mounted) return;
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text(
                        error.statusCode == 401
                            ? 'No tienes permiso para asignar tasadores.'
                            : 'No se pudo asignar (${error.statusCode}).',
                      ),
                    ),
                  );
                } catch (_) {
                  if (!dialogContext.mounted) return;
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('No se pudo conectar con el servidor.'),
                    ),
                  );
                }
              },
              child: const Text('Asignar tasador'),
            ),
          ],
        ),
      ),
    );
    observacionController.dispose();
  }

  Future<UsuarioLista?> _seleccionarUsuarioPorRol({
    required String rol,
    required String titulo,
  }) async {
    final service = UsuarioApiService();
    List<UsuarioLista> usuarios;
    try {
      usuarios = await service.listar(accessToken: widget.accessToken);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudieron cargar los usuarios: $error')),
        );
      }
      return null;
    } finally {
      service.close();
    }

    final candidatos = usuarios
        .where(
          (usuario) =>
              usuario.activo &&
              usuario.roles.any(
                (usuarioRol) => usuarioRol.toLowerCase() == rol.toLowerCase(),
              ),
        )
        .toList();
    if (candidatos.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No hay usuarios activos con el rol $rol.')),
        );
      }
      return null;
    }
    if (!mounted) return null;

    UsuarioLista? seleccionado;
    return showDialog<UsuarioLista>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(titulo),
          content: SizedBox(
            width: 440,
            child: DropdownButtonFormField<UsuarioLista>(
              initialValue: seleccionado,
              isExpanded: true,
              decoration: InputDecoration(labelText: rol),
              items: candidatos
                  .map(
                    (usuario) => DropdownMenuItem(
                      value: usuario,
                      child: Text(
                        usuario.codigoEmpleado.isEmpty
                            ? usuario.nombreCompleto
                            : '${usuario.nombreCompleto} · ${usuario.codigoEmpleado}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (usuario) =>
                  setDialogState(() => seleccionado = usuario),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: seleccionado == null
                  ? null
                  : () => Navigator.pop(dialogContext, seleccionado),
              child: const Text('Asignar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAsignarRevisorDialog(ExpedienteDetalle detail) async {
    final revisor = await _seleccionarUsuarioPorRol(
      rol: 'Revisor',
      titulo: 'Asignar revisor',
    );
    if (revisor == null || !mounted) return;

    try {
      await _service.asignarRevisor(
        accessToken: widget.accessToken,
        expedienteId: detail.id,
        revisorId: revisor.id,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${revisor.nombreCompleto} fue asignado como revisor.')),
      );
    } on ExpedienteApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.statusCode == 409
                ? 'El expediente ya no está disponible para asignación.'
                : 'No se pudo asignar el revisor (${error.statusCode}).',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo conectar con el servidor.')),
      );
    }
  }

  Future<void> _showAsignarResponsableComparablesDialog(
    ExpedienteDetalle detail,
  ) async {
    final responsable = await _seleccionarUsuarioPorRol(
      rol: 'Tasador',
      titulo: 'Asignar responsable de Comparables',
    );
    if (responsable == null || !mounted) return;

    try {
      await _service.asignarResponsableComparables(
        accessToken: widget.accessToken,
        expedienteId: detail.id,
        usuarioId: responsable.id,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${responsable.nombreCompleto} fue asignado para Comparables.',
          ),
        ),
      );
    } on ExpedienteApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.statusCode == 403
                ? 'Solo el revisor asignado puede delegar Comparables.'
                : 'No se pudo asignar el responsable (${error.statusCode}).',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo conectar con el servidor.')),
      );
    }
  }

  Future<void> _showEditarDialog(ExpedienteDetalle detail) async {
    TipoServicio tipoServicio = detail.tipoServicio;
    DateTime? fechaInspeccion = detail.fechaInspeccionUtc?.toLocal();
    DateTime? fechaEntrega = detail.fechaEntregaEstimadaUtc?.toLocal();
    final observacionesController = TextEditingController(
      text: detail.observaciones ?? '',
    );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            Future<void> seleccionarInspeccion() async {
              final date = await showDatePicker(
                context: dialogContext,
                initialDate: fechaInspeccion ?? DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime(2100),
              );
              if (date == null) return;
              if (!dialogContext.mounted) return;
              final time = await showTimePicker(
                context: dialogContext,
                initialTime: TimeOfDay.fromDateTime(
                  fechaInspeccion ?? DateTime.now(),
                ),
              );
              if (time == null) return;
              setDialogState(() {
                fechaInspeccion = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  time.hour,
                  time.minute,
                );
              });
            }

            Future<void> seleccionarEntrega() async {
              final date = await showDatePicker(
                context: dialogContext,
                initialDate: fechaEntrega ?? fechaInspeccion ?? DateTime.now(),
                firstDate: fechaInspeccion ?? DateTime.now(),
                lastDate: DateTime(2100),
              );
              if (date == null) return;
              setDialogState(() {
                fechaEntrega = DateTime(
                  date.year,
                  date.month,
                  date.day,
                  fechaEntrega?.hour ?? 17,
                  fechaEntrega?.minute ?? 0,
                );
              });
            }

            return AlertDialog(
              title: const Text('Editar expediente'),
              content: SizedBox(
                width: 520,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<TipoServicio>(
                        initialValue: tipoServicio,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Tipo de servicio',
                          border: OutlineInputBorder(),
                        ),
                        items: TipoServicio.values
                            .map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(item.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => tipoServicio = value);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: seleccionarInspeccion,
                              icon: const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                              ),
                              label: Text(
                                fechaInspeccion == null
                                    ? 'Fecha inspección'
                                    : _formatDate(fechaInspeccion!),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: seleccionarEntrega,
                              icon: const Icon(
                                Icons.event_available_outlined,
                                size: 16,
                              ),
                              label: Text(
                                fechaEntrega == null
                                    ? 'Entrega estimada'
                                    : _formatDate(fechaEntrega!),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: observacionesController,
                        minLines: 4,
                        maxLines: 6,
                        maxLength: 4000,
                        decoration: const InputDecoration(
                          labelText: 'Observaciones',
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (fechaInspeccion != null &&
                        fechaInspeccion!.isBefore(DateTime.now())) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'La fecha de inspección no puede estar en el pasado.',
                          ),
                        ),
                      );
                      return;
                    }
                    if (fechaEntrega != null &&
                        fechaInspeccion != null &&
                        fechaEntrega!.isBefore(fechaInspeccion!)) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'La entrega estimada no puede ser anterior a la inspección.',
                          ),
                        ),
                      );
                      return;
                    }

                    try {
                      final updated = await _service.actualizar(
                        accessToken: widget.accessToken,
                        id: detail.id,
                        tipoServicio: tipoServicio,
                        fechaInspeccionUtc: fechaInspeccion,
                        fechaEntregaEstimadaUtc: fechaEntrega,
                        observaciones: observacionesController.text,
                      );
                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext);
                      setState(() {
                        _detalle = updated;
                        _error = null;
                      });
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Expediente actualizado correctamente.',
                          ),
                        ),
                      );
                    } on ExpedienteApiException catch (error) {
                      if (!dialogContext.mounted) return;
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(
                          content: Text(
                            error.statusCode == 401
                                ? 'No tienes permiso para actualizar.'
                                : 'No se pudo actualizar (${error.statusCode}).',
                          ),
                        ),
                      );
                    } catch (_) {
                      if (!dialogContext.mounted) return;
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text('No se pudo conectar con el servidor.'),
                        ),
                      );
                    }
                  },
                  child: const Text('Guardar cambios'),
                ),
              ],
            );
          },
        );
      },
    );
    observacionesController.dispose();
  }

  Future<void> _showMenuOpciones(ExpedienteDetalle detail) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (detail.permisos.puedeEditar)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Editar expediente'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showEditarDialog(detail);
                },
              ),
            if (detail.permisos.puedeCancelar)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFFBD4D50),
                ),
                title: const Text(
                  'Eliminar expediente',
                  style: TextStyle(color: Color(0xFFBD4D50)),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showEliminarDialog(detail);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEliminarDialog(ExpedienteDetalle detail) async {
    final motivoController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar expediente'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '¿Deseas eliminar ${detail.codigo}?',
                style: TextStyle(
                  color: TC.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Esta acción cancelará el expediente y conservará el motivo en el historial.',
                style: TextStyle(color: TC.muted, fontSize: 11),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: motivoController,
                maxLength: 400,
                minLines: 3,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Motivo',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFBD4D50),
            ),
            onPressed: () async {
              try {
                final eliminado = await _service.eliminar(
                  accessToken: widget.accessToken,
                  id: detail.id,
                  motivo: motivoController.text,
                );
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                if (eliminado) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(
                      content: Text('Expediente ${detail.codigo} eliminado.'),
                    ),
                  );
                  widget.onBack();
                }
              } on ExpedienteApiException catch (error) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      error.statusCode == 401
                          ? 'No tienes permiso para eliminar.'
                          : error.statusCode == 404
                          ? 'El expediente ya no existe.'
                          : 'No se pudo eliminar (${error.statusCode}).',
                    ),
                  ),
                );
              } catch (_) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('No se pudo conectar con el servidor.'),
                  ),
                );
              }
            },
            child: const Text('Eliminar expediente'),
          ),
        ],
      ),
    );
    motivoController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 760;
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return _Panel(
        title: 'Detalle del expediente',
        children: [
          Text(
            _error!,
            style: const TextStyle(color: Color(0xFFB42318), fontSize: 12),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: widget.onBack,
                child: const Text('Volver'),
              ),
              FilledButton(onPressed: _load, child: const Text('Reintentar')),
            ],
          ),
        ],
      );
    }

    final detail = _detalle!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHeader(detail, isMobile),
        if (_realtimeError != null)
          Row(
            children: [
              Expanded(child: Text(_realtimeError!)),
              TextButton(
                onPressed: _connectingRealtime ? null : _startRealtime,
                child: const Text('Reconectar'),
              ),
            ],
          ),
        const SizedBox(height: 14),
        _buildBanner(detail),
        const SizedBox(height: 14),
        _buildStepper(detail),
        const SizedBox(height: 14),
        _buildTabs(isMobile),
        const SizedBox(height: 14),
        if (_tabIndex == 0)
          _buildSummary(detail, isMobile)
        else if (_tabIndex == 1)
          _buildDatosInmuebleTab(detail, isMobile)
        else if (_tabIndex == 2)
          DocumentosTab(
            expedienteId: detail.id,
            token: widget.accessToken,
            puedeSubir: detail.permisos.puedeSubirDocumentos,
            puedeVer: detail.permisos.puedeVerDocumentos,
            onDatosConfirmados: _load,
          )
        else if (_tabIndex == 3)
          VisitasTab(
            expedienteId: detail.id,
            token: widget.accessToken,
            onCambio: _load,
          )
        else if (_tabIndex == 4)
          ComparablesTab(detail: detail, token: widget.accessToken)
        else if (_tabIndex == 5)
          ValoracionTab(
            detail: detail,
            token: widget.accessToken,
            onSaved: _load,
          )
        else if (_tabIndex == 7)
          ExpedienteVistaPreviaTab(
            detail: detail,
            token: widget.accessToken,
            onChanged: _load,
            onAsignarComparables: () =>
                _showAsignarResponsableComparablesDialog(detail),
          )
        else
          _buildPlaceholderTab(detail),
      ],
    );
  }

  List<Widget> _accionesEtapa(ExpedienteDetalle detail) {
    final permisos = detail.permisos;
    final acciones = <Widget>[];
    if (permisos.puedeAsignarTasador) {
      acciones.add(
        FilledButton(
          onPressed: () => _showAsignarTasadorDialog(detail),
          child: const Text('Asignar tasador'),
        ),
      );
    }
    if (permisos.puedeRegistrarTasacion) {
      acciones.add(
        FilledButton(
          onPressed: () => setState(() => _tabIndex = 5),
          child: const Text('Registrar valoración'),
        ),
      );
    } else if (permisos.puedeEnviarARevision &&
        detail.valorTasacionDop != null &&
        detail.fechaTasacion != null) {
      acciones.add(
        FilledButton(
          onPressed: () => setState(() => _tabIndex = 5),
          child: const Text('Enviar valoración a revisión'),
        ),
      );
    }
    if (permisos.puedeAsignarRevisor) {
      acciones.add(
        FilledButton(
          onPressed: () => _showAsignarRevisorDialog(detail),
          child: Text(
            detail.revisor == null ? 'Asignar revisor' : 'Reasignar revisor',
          ),
        ),
      );
    }
    if (permisos.puedeAsignarResponsableComparables) {
      final tieneResponsableComparables = detail.asignaciones.any(
        (asignacion) =>
            asignacion.etapa == EtapaExpediente.analisis &&
            asignacion.estado == EstadoAsignacion.activa &&
            asignacion.asignadoPor.id == detail.revisor?.id,
      );
      acciones.add(
        FilledButton(
          onPressed: () => _showAsignarResponsableComparablesDialog(detail),
          child: Text(
            tieneResponsableComparables
                ? 'Cambiar responsable de Comparables'
                : 'Asignar responsable de Comparables',
          ),
        ),
      );
    }
    if (acciones.isNotEmpty) return acciones;

    switch (detail.etapa) {
      case EtapaExpediente.inspeccion:
        return [
          OutlinedButton(
            onPressed: () => setState(() => _tabIndex = 3),
            child: const Text('Ver visita'),
          ),
        ];
      case EtapaExpediente.analisis:
        return [
          OutlinedButton(
            onPressed: () => setState(() => _tabIndex = 5),
            child: const Text('Abrir valoración'),
          ),
        ];
      case EtapaExpediente.revision:
        return [
          OutlinedButton(
            onPressed: null,
            child: const Text('Revisión en curso'),
          ),
        ];
      case EtapaExpediente.firma:
        return [
          OutlinedButton(
            onPressed: () => setState(() => _tabIndex = 7),
            child: const Text('Abrir informe para firma'),
          ),
        ];
      case EtapaExpediente.entrega:
        return [
          OutlinedButton(
            onPressed: () => setState(() => _tabIndex = 7),
            child: const Text('Ver informe de entrega'),
          ),
        ];
      case EtapaExpediente.recepcion:
      case EtapaExpediente.documentacion:
      case EtapaExpediente.asignacion:
        return [];
    }
  }

  Widget _buildHeader(ExpedienteDetalle detail, bool isMobile) {
    final actions = <Widget>[
      IconButton(
        onPressed: () => _showMenuOpciones(detail),
        tooltip: 'Más opciones',
        icon: const Icon(Icons.more_horiz),
      ),
      if (detail.permisos.puedeEditar)
        OutlinedButton(
          onPressed: () => _showEditarDialog(detail),
          child: const Text('Editar expediente'),
        ),
      ..._accionesEtapa(detail),
    ];
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'EXPEDIENTE · ${detail.codigo}',
          style: TextStyle(
            color: TC.blue,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          detail.inmueble.titulo,
          style: TextStyle(
            color: TC.text,
            fontSize: isMobile ? 20 : 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Creado desde recepción · ${_formatDate(detail.fechaRecepcionUtc)}'
          ' · ${detail.creadoPor.nombreCompleto}',
          style: TextStyle(color: TC.muted, fontSize: 11),
        ),
      ],
    );
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: title),
        const SizedBox(width: 12),
        Wrap(spacing: 8, runSpacing: 8, children: actions),
      ],
    );
  }

  Widget _buildBanner(ExpedienteDetalle detail) {
    final portadaUrl = detail.inmueble.fotoPortadaUrl;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 70,
              height: 62,
              child: portadaUrl == null || portadaUrl.trim().isEmpty
                  ? Container(
                      color: TC.surfaceAlt,
                      child: Icon(
                        Icons.apartment_outlined,
                        color: TC.muted,
                        size: 28,
                      ),
                    )
                  : imagenRed(
                      portadaUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: TC.surfaceAlt,
                        child: Icon(
                          Icons.apartment_outlined,
                          color: TC.muted,
                          size: 28,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${detail.codigo} · ${detail.tipoServicio.label.toUpperCase()}',
                  style: TextStyle(
                    color: TC.blue,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail.inmueble.titulo,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${detail.inmueble.sector ?? detail.inmueble.ciudad} · '
                  '${detail.inmueble.ciudad} · ${detail.cliente.nombreCompleto}',
                  style: TextStyle(color: TC.muted, fontSize: 10),
                ),
              ],
            ),
          ),
          _StatusChip(detail.estado.label, _estadoColor(detail.estado)),
        ],
      ),
    );
  }

  Widget _buildStepper(ExpedienteDetalle detail) {
    final stages = EtapaExpediente.values;
    const stageLabels = [
      'Solicitud',
      'Pago inicial',
      'Asignación',
      'Visita',
      'Valoración',
      'Revisión',
      'Firma',
      'Entrega',
    ];
    final currentIndex = stages.indexWhere(
      (stage) => stage.value == detail.etapa.value,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 700;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: stages.map((stage) {
                final index = stages.indexOf(stage);
                final done = index < currentIndex;
                final active = index == currentIndex;
                return SizedBox(
                  width: compact ? 82 : 112,
                  child: Column(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: done
                              ? const Color(0xFF48A77C)
                              : active
                              ? const Color(0xFF2870D5)
                              : TC.surfaceAlt,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          done ? '✓' : '${index + 1}',
                          style: TextStyle(
                            color: done || active ? Colors.white : TC.soft,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        stageLabels[index],
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: active ? TC.blue : TC.soft,
                          fontSize: 8,
                          fontWeight: active
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTabs(bool isMobile) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: TC.surface,
        border: Border(bottom: BorderSide(color: TC.border)),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _tabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 4),
        itemBuilder: (context, index) {
          final active = index == _tabIndex;
          return InkWell(
            onTap: () => setState(() => _tabIndex = index),
            child: Container(
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 14),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: active ? TC.blue : Colors.transparent,
                    width: 2,
                  ),
                ),
              ),
              child: Text(
                _tabs[index],
                style: TextStyle(
                  color: active ? TC.blue : TC.soft,
                  fontSize: 10,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummary(ExpedienteDetalle detail, bool isMobile) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInmueblePanel(detail),
          const SizedBox(height: 12),
          _buildRightPanels(detail),
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final sideWidth = constraints.maxWidth >= 1100 ? 330.0 : 280.0;
        final mainWidth = constraints.maxWidth - sideWidth - 14;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            SizedBox(
              width: mainWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildInmueblePanel(detail),
                  const SizedBox(height: 12),
                  _buildMovimientosPanel(detail),
                ],
              ),
            ),
            SizedBox(width: sideWidth, child: _buildRightPanels(detail)),
          ],
        );
      },
    );
  }

  Widget _buildDatosInmuebleTab(ExpedienteDetalle detail, bool isMobile) {
    final inmueble = detail.inmueble;
    final coordenadas = CoordenadasGeo.parse(inmueble.coordenadas);
    final latitud =
        _ubicacionSeleccionada?.latitud ??
        inmueble.latitud ??
        coordenadas?.latitud;
    final longitud =
        _ubicacionSeleccionada?.longitud ??
        inmueble.longitud ??
        coordenadas?.longitud;
    final fields = [
      ('Título', inmueble.titulo),
      ('Tipo de inmueble', inmueble.tipoInmueble.label),
      ('Dirección', inmueble.direccion),
      (
        'Sector',
        inmueble.sector?.trim().isNotEmpty == true
            ? inmueble.sector!
            : 'No informado',
      ),
      ('Ciudad', inmueble.ciudad),
      ('Provincia', inmueble.provincia),
      ('Condominio', inmueble.condominio ?? 'No informado'),
      ('Unidad funcional', inmueble.unidadFuncional ?? 'No informada'),
      (
        'Designación catastral',
        inmueble.designacionCatastral ?? 'No informada',
      ),
      (
        'Coordenadas',
        latitud == null || longitud == null
            ? 'No informadas'
            : '$latitud, $longitud',
      ),
      ('Latitud', latitud?.toStringAsFixed(6) ?? 'No disponible'),
      ('Longitud', longitud?.toStringAsFixed(6) ?? 'No disponible'),
      (
        'Altitud',
        (_ubicacionSeleccionada?.altitudMetros ?? inmueble.altitudMetros) ==
                null
            ? 'No disponible'
            : '${(_ubicacionSeleccionada?.altitudMetros ?? inmueble.altitudMetros)!.toStringAsFixed(1)} m',
      ),
      (
        'Google Place ID',
        _ubicacionSeleccionada?.googlePlaceId ??
            inmueble.googlePlaceId ??
            'No disponible',
      ),
      (
        'Dirección de Google',
        _ubicacionSeleccionada?.direccionGoogle ??
            inmueble.direccionGoogle ??
            'No disponible',
      ),
      (
        'Precisión',
        (_ubicacionSeleccionada?.precisionUbicacionMetros ??
                    inmueble.precisionUbicacionMetros) ==
                null
            ? 'No disponible'
            : '${(_ubicacionSeleccionada?.precisionUbicacionMetros ?? inmueble.precisionUbicacionMetros)!.toStringAsFixed(1)} m',
      ),
      (
        'Fuente',
        _ubicacionSeleccionada?.fuenteUbicacion ??
            inmueble.fuenteUbicacion ??
            'Expediente existente',
      ),
      (
        'Área de terreno',
        inmueble.areaTerreno == 0
            ? 'Por verificar'
            : '${inmueble.areaTerreno.toStringAsFixed(1)} m²',
      ),
      (
        'Área construida',
        inmueble.areaConstruida == 0
            ? 'Por verificar'
            : '${inmueble.areaConstruida.toStringAsFixed(1)} m²',
      ),
      (
        'Año de construcción',
        inmueble.anioConstruccion == 0
            ? 'Por verificar'
            : inmueble.anioConstruccion.toString(),
      ),
      ('Uso actual', inmueble.usoActual),
      ('ID del inmueble', inmueble.id),
    ];

    return _Panel(
      title: 'Datos del inmueble',
      subtitle: 'Información registrada en el expediente.',
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = isMobile
                ? 1
                : constraints.maxWidth >= 900
                ? 3
                : 2;
            const spacing = 16.0;
            final width =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: 18,
              children: fields
                  .map(
                    (field) => SizedBox(
                      width: width,
                      child: _DataField(field.$1, field.$2),
                    ),
                  )
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 16),
        _buildLocationMap(detail, height: isMobile ? 300 : 360),
      ],
    );
  }

  Widget _buildInmueblePanel(ExpedienteDetalle detail) {
    final inmueble = detail.inmueble;
    return _Panel(
      title: 'Ficha del inmueble',
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 700 ? 2 : 1;
            final spacing = 16.0;
            final width =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            final fields = [
              ('Tipo de inmueble', inmueble.tipoInmueble.label),
              ('Uso actual', inmueble.usoActual),
              ('Dirección', inmueble.direccion),
              (
                'Municipio / provincia',
                '${inmueble.ciudad} · ${inmueble.provincia}',
              ),
              (
                'Área construida',
                inmueble.areaConstruida == 0
                    ? 'Por verificar'
                    : '${inmueble.areaConstruida.toStringAsFixed(1)} m²',
              ),
              (
                'Área de terreno',
                inmueble.areaTerreno == 0
                    ? 'Por verificar'
                    : '${inmueble.areaTerreno.toStringAsFixed(1)} m²',
              ),
              (
                'Año construcción',
                inmueble.anioConstruccion == 0
                    ? 'Por verificar'
                    : inmueble.anioConstruccion.toString(),
              ),
              ('Sector', inmueble.sector ?? 'No informado'),
              (
                'Coordenadas',
                inmueble.coordenadas?.trim().isNotEmpty == true
                    ? inmueble.coordenadas!
                    : 'No informadas',
              ),
            ];
            return Wrap(
              spacing: spacing,
              runSpacing: 12,
              children: fields
                  .map(
                    (field) => SizedBox(
                      width: width,
                      child: _DataField(field.$1, field.$2),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildMovimientosPanel(ExpedienteDetalle detail) {
    var valoracionAnteriorMostrada = false;
    final movimientos = detail.movimientos.where((movimiento) {
      if (movimiento.comentario?.startsWith('Tasación DOP:') == true) {
        if (valoracionAnteriorMostrada) return false;
        valoracionAnteriorMostrada = true;
      }
      return true;
    }).take(8).toList();
    return _Panel(
      title: 'Actividad del expediente',
      children: movimientos.isEmpty
          ? [
              Text(
                'No hay movimientos registrados.',
                style: TextStyle(color: TC.muted, fontSize: 11),
              ),
            ]
          : movimientos
                .map((movement) => _MovimientoRow(movement))
                .toList(),
    );
  }

  Widget _buildRightPanels(ExpedienteDetalle detail) {
    final responsables = [
      ('Responsable actual', detail.responsableActual),
      ('Tasador', detail.tasador),
      ('Revisor', detail.revisor),
      ('Firmante', detail.firmante),
      ('Recepción', detail.responsableRecepcion),
      ('Administración', detail.responsableAdministracion),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Panel(
          title: 'Responsables',
          children: responsables.any((item) => item.$2 != null)
              ? responsables
                    .where((item) => item.$2 != null)
                    .map(
                      (item) =>
                          _ResponsableRow(role: item.$1, responsable: item.$2!),
                    )
                    .toList()
              : [
                  Text(
                    'Sin responsables asignados',
                    style: TextStyle(color: TC.muted, fontSize: 10),
                  ),
                ],
        ),
        const SizedBox(height: 12),
        _Panel(
          title: 'Checklist de etapa',
          subtitle: '${detail.etapa.label} · ${detail.estado.label}',
          children: [
            _ChecklistRow(
              label: 'Anticipo validado',
              value: detail.estado.value >= EstadoExpediente.asignado.value
                  ? 'Administración · registrado'
                  : 'Pendiente de validación',
              done: detail.estado.value >= EstadoExpediente.asignado.value,
            ),
            _ChecklistRow(
              label: 'Documentación básica',
              value: faltantesDocumentacion(detail).isEmpty
                  ? 'Identificación y título recibidos'
                  : 'Falta: ${faltantesDocumentacion(detail).join(', ')}',
              done: faltantesDocumentacion(detail).isEmpty,
            ),
            _ChecklistRow(
              label: 'Visita de inspección',
              value: detail.etapa.value > EtapaExpediente.inspeccion.value
                  ? 'Realizada'
                  : detail.fechaInspeccionUtc == null
                  ? 'Sin fecha'
                  : 'Programada · ${_formatDate(detail.fechaInspeccionUtc!)}',
              done: detail.etapa.value > EtapaExpediente.inspeccion.value,
            ),
            if (detail.asignaciones.isNotEmpty)
              ...detail.asignaciones
                  .take(4)
                  .map(
                    (assignment) => _ChecklistRow(
                      label: assignment.etapa == EtapaExpediente.analisis &&
                              detail.etapa == EtapaExpediente.revision
                          ? 'Responsable de Comparables'
                          : assignment.etapa.label,
                      value: assignment.usuario.nombreCompleto,
                      done: assignment.estado == EstadoAsignacion.completada,
                    ),
                  ),
          ],
        ),
        const SizedBox(height: 12),
        _Panel(
          title: 'Ubicación',
          children: [
            _buildLocationMap(
              detail,
              height: MediaQuery.sizeOf(context).width < 760 ? 300 : 260,
            ),
            const SizedBox(height: 8),
            Text(
              detail.inmueble.direccion,
              style: TextStyle(
                color: TC.text,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${detail.inmueble.sector ?? ''} · ${detail.inmueble.ciudad}'
              ' · ${detail.inmueble.provincia}',
              style: TextStyle(color: TC.muted, fontSize: 9),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLocationMap(ExpedienteDetalle detail, {required double height}) {
    final inmueble = detail.inmueble;
    final coordenadas = inmueble.latitud != null && inmueble.longitud != null
        ? '${inmueble.latitud} ${inmueble.longitud}'
        : inmueble.coordenadas;
    final address =
        [
              inmueble.direccion,
              inmueble.sector,
              inmueble.ciudad,
              inmueble.provincia,
            ]
            .whereType<String>()
            .map((part) => part.trim())
            .where((part) => part.isNotEmpty)
            .join(', ');
    final direccion = inmueble.direccion.trim().toLowerCase();
    final suggestAddress =
        direccion.isNotEmpty &&
        !{
          'no disponible',
          'no informada',
          'sin dirección',
          'pendiente',
        }.contains(direccion);
    return ExpedienteLocationMap(
      key: ValueKey(
        '${inmueble.id}|$coordenadas|$address|${detail.permisos.puedeEditar}',
      ),
      coordenadas: coordenadas,
      address: address,
      height: height,
      selectable: detail.permisos.puedeEditar,
      suggestAddress: suggestAddress,
      onSelected: (selection) {
        _guardarUbicacionSeleccionada(detail, selection);
      },
    );
  }

  Widget _buildPlaceholderTab(ExpedienteDetalle detail) {
    final tab = _tabs[_tabIndex];
    return _Panel(
      title: tab,
      children: [
        Text(
          'Esta sección está preparada para el endpoint específico de $tab.',
          style: TextStyle(color: TC.muted, fontSize: 11),
        ),
      ],
    );
  }

  Color _estadoColor(EstadoExpediente estado) {
    switch (estado) {
      case EstadoExpediente.enInspeccion:
        return const Color(0xFF3973DD);
      case EstadoExpediente.pendientePago:
        return const Color(0xFFA76510);
      case EstadoExpediente.enRevision:
        return const Color(0xFF7354B5);
      case EstadoExpediente.listoParaFirma:
        return const Color(0xFF23845C);
      case EstadoExpediente.entregado:
        return const Color(0xFF667488);
      case EstadoExpediente.cancelado:
        return const Color(0xFFBD4D50);
      default:
        return const Color(0xFF3973DD);
    }
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    const months = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    return '${local.day} ${months[local.month - 1]} ${local.year}, '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
}
