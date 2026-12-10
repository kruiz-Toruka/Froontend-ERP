import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/visitas/visitas_api_service.dart';
import '../../../domain/visitas/visita.dart';
import '../../visitas/presentation/agenda_visitas_page.dart'
    show colorEstado, fechaVisita;
import '../../visitas/presentation/detalle_visita_dialog.dart';
import 'galeria_fotos_visita.dart';

class VisitasTab extends StatefulWidget {
  const VisitasTab({
    super.key,
    required this.expedienteId,
    required this.token,
    this.service,
    this.onCambio,
  });
  final String expedienteId;
  final String token;
  final VisitasApiService? service;
  final VoidCallback? onCambio;

  @override
  State<VisitasTab> createState() => _VisitasTabState();
}

class _VisitasTabState extends State<VisitasTab> {
  late final VisitasApiService _service;
  List<Visita>? _visitas;
  bool _loading = true;
  String? _error;
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? VisitasApiService();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final visitas = await _service.listarPorExpediente(
        widget.token,
        widget.expedienteId,
      );
      if (mounted) setState(() => _visitas = visitas);
    } on VisitasApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudieron cargar las visitas.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _abrir(Visita visita) async {
    await showDialog<void>(
      context: context,
      builder: (_) => DetalleVisitaDialog(
        visitaId: visita.id,
        token: widget.token,
        service: _service,
      ),
    );
    if (!mounted) return;
    setState(() => _version++);
    await _cargar();
    widget.onCambio?.call();
  }

  @override
  Widget build(BuildContext context) {
    final visitas = _visitas;
    final panel = Container(
      padding: const EdgeInsets.all(14),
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
              const Expanded(
                child: Text(
                  'Visitas',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              IconButton(
                onPressed: _loading ? null : _cargar,
                tooltip: 'Actualizar',
                icon: const Icon(Icons.refresh, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loading && visitas == null)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.redAccent))
          else if (visitas == null || visitas.isEmpty)
            Text(
              'Este expediente aún no tiene visitas.',
              style: TextStyle(color: TC.muted, fontSize: 11),
            )
          else
            for (final visita in visitas) _VisitaTile(visita, _abrir),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        panel,
        const SizedBox(height: 14),
        GaleriaFotosVisita(
          key: ValueKey('galeria-$_version'),
          expedienteId: widget.expedienteId,
          visitaId: visitas == null || visitas.isEmpty
              ? null
              : visitas.first.id,
          token: widget.token,
          puedeEditar: true,
          onPortadaCambiada: widget.onCambio,
        ),
      ],
    );
  }
}

class _VisitaTile extends StatelessWidget {
  const _VisitaTile(this.visita, this.onTap);
  final Visita visita;
  final ValueChanged<Visita> onTap;

  @override
  Widget build(BuildContext context) {
    final color = colorEstado(visita.estado);
    final fecha = visita.fechaRealFin ?? visita.fechaRealInicio;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onTap(visita),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: TC.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visita.tipo.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${visita.nombreTasador} · ${fecha != null ? 'Realizada ${fechaVisita(fecha)}' : 'Programada ${fechaVisita(visita.fechaProgramada)}'}',
                      style: TextStyle(color: TC.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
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
              const SizedBox(width: 6),
              Icon(Icons.chevron_right, size: 18, color: TC.muted),
            ],
          ),
        ),
      ),
    );
  }
}
