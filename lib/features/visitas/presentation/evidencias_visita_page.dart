import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/visitas/visitas_api_service.dart';
import '../../../domain/visitas/visita.dart';
import 'agenda_visitas_page.dart' show colorEstado, fechaVisita;
import 'detalle_visita_dialog.dart';

// Visitas del tasador listas para capturar fotos, GPS y notas.
// Una visita programada queda disponible a partir de su fecha.
class EvidenciasVisitaPage extends StatefulWidget {
  const EvidenciasVisitaPage({
    super.key,
    required this.accessToken,
    this.service,
  });
  final String accessToken;
  final VisitasApiService? service;

  @override
  State<EvidenciasVisitaPage> createState() => _EvidenciasVisitaPageState();
}

class _EvidenciasVisitaPageState extends State<EvidenciasVisitaPage> {
  late final VisitasApiService _service;
  List<Visita> _visitas = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? VisitasApiService();
    _cargar();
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
      final resultados = await Future.wait([
        for (final estado in [EstadoVisita.enCurso, EstadoVisita.programada])
          _service.listar(
            token: widget.accessToken,
            estado: estado,
            tamanoPagina: 50,
          ),
      ]);
      if (!mounted) return;
      setState(() {
        _visitas = [for (final r in resultados) ...r.items]
          ..sort((a, b) => a.fechaProgramada.compareTo(b.fechaProgramada));
      });
    } on VisitasApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      debugPrint('Error al cargar evidencias: $error');
      if (mounted) {
        setState(() => _error = 'No se pudieron cargar tus visitas.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _disponible(Visita v) {
    if (v.estado == EstadoVisita.enCurso) return true;
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day + 1);
    return v.fechaProgramada.isBefore(hoy);
  }

  Future<void> _abrir(Visita visita) async {
    await showDialog<void>(
      context: context,
      builder: (_) => DetalleVisitaDialog(
        visitaId: visita.id,
        token: widget.accessToken,
        service: _service,
      ),
    );
    if (mounted) _cargar();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return _vacio(_error!, accion: ('Reintentar', _cargar));
    }
    final disponibles = _visitas.where(_disponible).toList();
    final proximas = _visitas.where((v) => !_disponible(v)).toList();
    if (_visitas.isEmpty) {
      return _vacio(
        'No tienes visitas pendientes. Cuando se te asigne una, aparecerá aquí.',
        accion: ('Actualizar', _cargar),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titulo('Listas para capturar', disponibles.length),
        if (disponibles.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              'No hay visitas disponibles hoy.',
              style: TextStyle(color: TC.muted, fontSize: 12),
            ),
          )
        else
          _grid([for (final v in disponibles) _TarjetaVisita(v, true, _abrir)]),
        if (proximas.isNotEmpty) ...[
          const SizedBox(height: 8),
          _titulo('Próximas', proximas.length),
          _grid([for (final v in proximas) _TarjetaVisita(v, false, _abrir)]),
        ],
      ],
    );
  }

  Widget _titulo(String texto, int cantidad) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      '$texto · $cantidad',
      style: TextStyle(
        color: TC.text,
        fontSize: 14,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _grid(List<Widget> hijos) =>
      Wrap(spacing: 12, runSpacing: 12, children: hijos);

  Widget _vacio(String texto, {required (String, VoidCallback) accion}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: TC.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: TC.border),
        ),
        child: Column(
          children: [
            Icon(Icons.photo_camera_outlined, color: TC.muted, size: 32),
            const SizedBox(height: 10),
            Text(
              texto,
              textAlign: TextAlign.center,
              style: TextStyle(color: TC.muted),
            ),
            TextButton(onPressed: accion.$2, child: Text(accion.$1)),
          ],
        ),
      );
}

class _TarjetaVisita extends StatelessWidget {
  const _TarjetaVisita(this.visita, this.disponible, this.onAbrir);
  final Visita visita;
  final bool disponible;
  final void Function(Visita) onAbrir;

  @override
  Widget build(BuildContext context) {
    final color = colorEstado(visita.estado);
    return Container(
      width: 340,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  visita.expedienteCodigo,
                  style: TextStyle(
                    color: TC.blue,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  visita.estado.label,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            visita.inmuebleTitulo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: TC.text,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          if (visita.inmuebleDireccion?.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                visita.inmuebleDireccion!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: TC.muted, fontSize: 12),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            '${visita.tipo.label} · ${fechaVisita(visita.fechaProgramada)}',
            style: TextStyle(color: TC.soft, fontSize: 11),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: disponible ? () => onAbrir(visita) : null,
              icon: const Icon(Icons.photo_camera_outlined, size: 16),
              label: Text(
                disponible
                    ? (visita.estado == EstadoVisita.enCurso
                          ? 'Continuar captura'
                          : 'Capturar evidencias')
                    : 'Disponible el ${fechaVisita(visita.fechaProgramada, hora: false)}',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
