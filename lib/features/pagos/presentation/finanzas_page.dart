import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formato.dart';
import '../../../data/pagos/pagos_api_service.dart';

class FinanzasPage extends StatefulWidget {
  const FinanzasPage({super.key, required this.accessToken, this.service});

  final String accessToken;
  final PagosApiService? service;

  @override
  State<FinanzasPage> createState() => _FinanzasPageState();
}

class _FinanzasPageState extends State<FinanzasPage> {
  late final _service = widget.service ?? PagosApiService();
  FinanzasResumen? _data;
  PagosListado? _pendientes;
  String? _error;
  String? _errorPendientes;
  bool _loading = true;
  bool _loadingPendientes = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    if (widget.service == null) _service.close();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _error = null;
      _errorPendientes = null;
      _loading = true;
      _loadingPendientes = true;
    });
    try {
      final data = await _service.finanzas(widget.accessToken);
      if (!mounted) return;
      setState(() => _data = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }

    if (!mounted) return;

    try {
      final pendientes = await _service.listar(
        widget.accessToken,
        filtro: 'ConSaldo',
        pagina: 1,
        tamanoPagina: 5,
      );
      if (mounted) setState(() => _pendientes = pendientes);
    } catch (e) {
      if (mounted) setState(() => _errorPendientes = e.toString());
    } finally {
      if (mounted) setState(() => _loadingPendientes = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final pactadoMes = data == null || data.meses.isEmpty
        ? 0.0
        : data.meses.last.facturado;
    final avanceCobro = data == null || data.totalHonorarios == 0
        ? null
        : data.totalCobrado / data.totalHonorarios * 100;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Finanzas',
                    style: TextStyle(
                      color: TC.text,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Actualizar',
                  onPressed: _loading || _loadingPendientes ? null : _cargar,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Lo pactado con los clientes frente a lo realmente cobrado.',
              style: TextStyle(color: TC.muted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: Color(0xFFB42318), fontSize: 12),
              ),
            if (data == null && _error == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (data != null) ...[
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _Tarjeta(
                    'Pactado este mes',
                    formatoDop(pactadoMes),
                    'Honorarios de expedientes recibidos este mes',
                    const Color(0xFF3973DD),
                  ),
                  _Tarjeta(
                    'Cobrado este mes',
                    formatoDop(data.cobradoMes),
                    'Pagos recibidos, sin anulados',
                    const Color(0xFF16A34A),
                  ),
                  _Tarjeta(
                    'Por cobrar',
                    formatoDop(data.totalPendiente),
                    '${data.expedientesConSaldo} expedientes activos con saldo',
                    const Color(0xFFF59E0B),
                  ),
                  _Tarjeta(
                    'Avance de cobro',
                    avanceCobro == null
                        ? '—'
                        : '${avanceCobro.toStringAsFixed(1)} %',
                    avanceCobro == null
                        ? 'Sin honorarios vigentes'
                        : 'Cobrado del total de honorarios vigentes',
                    const Color(0xFF7C3AED),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: TC.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: TC.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pactado y cobrado · últimos 6 meses',
                      style: TextStyle(
                        color: TC.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _Barras(meses: data.meses),
                    const SizedBox(height: 8),
                    Text(
                      'Pactado corresponde a honorarios de expedientes recibidos en '
                      'el mes; cobrado incluye pagos de expedientes de cualquier mes.',
                      style: TextStyle(color: TC.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _ExpedientesConSaldo(
                data: _pendientes,
                cargando: _loadingPendientes,
                error: _errorPendientes,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta(this.titulo, this.valor, this.detalle, this.color);
  final String titulo;
  final String valor;
  final String detalle;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 250,
    decoration: BoxDecoration(
      color: TC.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: TC.border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(1),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: ColoredBox(color: color),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(color: TC.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    valor,
                    style: TextStyle(
                      color: TC.text,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detalle,
                    style: TextStyle(color: TC.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Barras extends StatelessWidget {
  const _Barras({required this.meses});
  final List<MesFinanzas> meses;

  @override
  Widget build(BuildContext context) {
    final maximo = meses.fold<double>(
      1,
      (m, e) => [m, e.cobrado, e.facturado].reduce((a, b) => a > b ? a : b),
    );
    return Column(
      children: [
        const Row(
          children: [
            _Leyenda(Color(0xFF3973DD), 'Pactado'),
            SizedBox(width: 16),
            _Leyenda(Color(0xFF16A34A), 'Cobrado'),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 190,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final m in meses)
                Expanded(
                  child: Tooltip(
                    message:
                        '${mesCorto(m.mes)} ${m.anio}\n'
                        'Pactado: ${formatoDop(m.facturado)}\n'
                        'Cobrado: ${formatoDop(m.cobrado)}',
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _Barra(m.facturado / maximo, 0xFF3973DD),
                              const SizedBox(width: 4),
                              _Barra(m.cobrado / maximo, 0xFF16A34A),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          mesCorto(m.mes),
                          style: TextStyle(color: TC.soft, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Barra extends StatelessWidget {
  const _Barra(this.proporcion, this.color);
  final double proporcion;
  final int color;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: proporcion.clamp(0.02, 1.0),
    child: Container(
      width: 16,
      decoration: BoxDecoration(
        color: Color(color),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
      ),
    ),
  );
}

class _Leyenda extends StatelessWidget {
  const _Leyenda(this.color, this.texto);
  final Color color;
  final String texto;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 6),
      Text(texto, style: TextStyle(color: TC.muted, fontSize: 11)),
    ],
  );
}

class _ExpedientesConSaldo extends StatelessWidget {
  const _ExpedientesConSaldo({
    required this.data,
    required this.cargando,
    required this.error,
  });

  final PagosListado? data;
  final bool cargando;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final items = data?.expedientes.items ?? const <PagoFila>[];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: TC.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Expedientes con saldo pendiente',
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${data?.conSaldo ?? 0} en total',
                style: TextStyle(color: TC.muted, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (cargando)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (error != null)
            Text(
              error!,
              style: const TextStyle(color: Color(0xFFB42318), fontSize: 12),
            )
          else if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(
                'No hay expedientes con saldo pendiente.',
                style: TextStyle(color: TC.muted, fontSize: 12),
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              _FilaSaldo(pago: items[i]),
              if (i < items.length - 1)
                Divider(height: 1, color: TC.border),
            ],
        ],
      ),
    );
  }
}

class _FilaSaldo extends StatelessWidget {
  const _FilaSaldo({required this.pago});

  final PagoFila pago;

  @override
  Widget build(BuildContext context) {
    final cliente = pago.cliente?.trim();
    final detalleInmueble = pago.inmueble?.trim();
    final ultimoPago = pago.ultimoPagoUtc == null
        ? 'Sin pagos registrados'
        : 'Último pago: ${fechaCorta(pago.ultimoPagoUtc!)}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cliente != null && cliente.isNotEmpty
                      ? cliente
                      : 'Cliente sin registrar',
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    pago.codigo,
                    if (detalleInmueble != null && detalleInmueble.isNotEmpty)
                      detalleInmueble,
                  ].join(' · '),
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
                const SizedBox(height: 3),
                Text(
                  'Pactado: ${formatoDop(pago.honorario)}  ·  '
                  'Cobrado: ${formatoDop(pago.pagado)}  ·  $ultimoPago',
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Pendiente',
                style: TextStyle(color: TC.muted, fontSize: 10),
              ),
              const SizedBox(height: 3),
              Text(
                formatoDop(pago.pendiente),
                style: const TextStyle(
                  color: Color(0xFFF59E0B),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
