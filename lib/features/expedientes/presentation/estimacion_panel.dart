import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/expedientes/comparables_api_service.dart';
import '../../../domain/enums.dart';
import '../../../domain/expedientes/estimacion_valor.dart';
import '../../inmuebles/presentation/inmueble_utils.dart';

/// Estimación del valor de un sujeto a partir del valor/m² de comparables
/// cercanos. El sujeto se indica por [expedienteId] o por coordenadas.
class EstimacionPanel extends StatefulWidget {
  const EstimacionPanel({
    super.key,
    required this.token,
    required this.tipo,
    required this.areaSujeto,
    this.expedienteId,
    this.latitud,
    this.longitud,
    this.excluirInmuebleId,
    this.service,
    this.onUsar,
  });

  final String token;
  final TipoInmueble tipo;
  final double areaSujeto;
  final String? expedienteId;
  final double? latitud;
  final double? longitud;
  final String? excluirInmuebleId;
  final ComparablesApiService? service;

  /// Si se indica, muestra «Usar como valor final» con el valor estimado.
  final ValueChanged<double>? onUsar;

  @override
  State<EstimacionPanel> createState() => _EstimacionPanelState();
}

class _EstimacionPanelState extends State<EstimacionPanel> {
  late final _service = widget.service ?? ComparablesApiService();
  final _radio = TextEditingController(text: '5');
  List<Comparable>? _usados;
  final _excluidos = <String>{};
  bool _estimando = false;
  String? _error;

  bool get _haySujeto =>
      widget.expedienteId != null ||
      (widget.latitud != null && widget.longitud != null);

  @override
  void didUpdateWidget(EstimacionPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expedienteId != widget.expedienteId ||
        oldWidget.latitud != widget.latitud ||
        oldWidget.longitud != widget.longitud ||
        oldWidget.tipo != widget.tipo) {
      _usados = null;
      _excluidos.clear();
      _error = null;
    }
  }

  @override
  void dispose() {
    _radio.dispose();
    if (widget.service == null) _service.close();
    super.dispose();
  }

  Future<void> _estimar() async {
    final radio = double.tryParse(_radio.text.trim().replaceAll(',', '.'));
    if (radio == null || radio < 0.1 || radio > 100) {
      setState(() => _error = 'El radio debe estar entre 0.1 y 100 km.');
      return;
    }
    setState(() {
      _estimando = true;
      _error = null;
    });
    try {
      final resultado = await _service.buscar(
        token: widget.token,
        expedienteId: widget.expedienteId,
        latitud: widget.latitud,
        longitud: widget.longitud,
        excluirInmuebleId: widget.excluirInmuebleId,
        radioKm: radio,
        tipo: widget.tipo,
      );
      if (!mounted) return;
      setState(() {
        _usados = resultado.items.where((c) => valorPorM2(c) != null).toList();
        _excluidos.clear();
      });
    } on ComparablesException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No se pudieron consultar los comparables.');
      }
    } finally {
      if (mounted) setState(() => _estimando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usados = _usados;
    final estimacion = estimarValor([
      for (final c in usados ?? <Comparable>[])
        if (!_excluidos.contains(c.inmuebleId)) c,
    ], areaSujeto: widget.areaSujeto);
    final puedeEstimar = _haySujeto && widget.areaSujeto > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Estimación por comparables',
          style: TextStyle(
            color: TC.text,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Usa el valor por m² de inmuebles del mismo tipo cercanos. '
          'Estimado = mediana del valor/m² × ${formatoArea(widget.areaSujeto)}.',
          style: TextStyle(color: TC.muted, fontSize: 11),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 120,
              child: TextField(
                controller: _radio,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Radio (km)'),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _estimando || !puedeEstimar ? null : _estimar,
              icon: const Icon(Icons.calculate_outlined, size: 16),
              label: Text(_estimando ? 'Calculando...' : 'Estimar valor'),
            ),
          ],
        ),
        if (_haySujeto && widget.areaSujeto <= 0)
          const _Aviso(
            'El inmueble no tiene área registrada para estimar.',
            error: true,
          ),
        if (_error != null) _Aviso(_error!, error: true),
        if (usados != null && usados.isEmpty)
          const _Aviso('No hay comparables con valor y área en este radio.'),
        if (usados != null && usados.isNotEmpty) ...[
          const SizedBox(height: 8),
          for (final c in usados)
            CheckboxListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: !_excluidos.contains(c.inmuebleId),
              onChanged: (v) => setState(() {
                if (v == true) {
                  _excluidos.remove(c.inmuebleId);
                } else {
                  _excluidos.add(c.inmuebleId);
                }
              }),
              title: Text(
                '${c.titulo}${c.esComparable ? ' · Comparable' : ''}',
                style: TextStyle(color: TC.text, fontSize: 12),
              ),
              subtitle: Text(
                '${formatoDop(c.valorDop)} · ${formatoArea(areaComparable(c))} · '
                '${formatoDop(valorPorM2(c))}/m² · ${c.distanciaKm.toStringAsFixed(2)} km',
                style: TextStyle(color: TC.muted, fontSize: 11),
              ),
            ),
          const SizedBox(height: 8),
          if (estimacion == null)
            const _Aviso('Selecciona al menos un comparable.')
          else
            Wrap(
              spacing: 28,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                _dato('Valor estimado', formatoDop(estimacion.valorEstimado)),
                _dato(
                  'Rango',
                  '${formatoDop(estimacion.valorMinimo)} – ${formatoDop(estimacion.valorMaximo)}',
                ),
                _dato('Mediana /m²', formatoDop(estimacion.medianaM2)),
                _dato('Promedio /m²', formatoDop(estimacion.promedioM2)),
                _dato('Comparables', '${estimacion.utilizados}'),
                if (widget.onUsar != null)
                  FilledButton(
                    onPressed: () => widget.onUsar!(estimacion.valorEstimado),
                    child: const Text('Usar como valor final'),
                  ),
              ],
            ),
        ],
      ],
    );
  }

  Widget _dato(String label, String valor) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: TextStyle(color: TC.muted, fontSize: 10)),
      Text(
        valor,
        style: TextStyle(
          color: TC.text,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _Aviso extends StatelessWidget {
  const _Aviso(this.texto, {this.error = false});
  final String texto;
  final bool error;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      texto,
      style: TextStyle(
        color: error ? const Color(0xFFB42318) : TC.muted,
        fontSize: 11,
      ),
    ),
  );
}
