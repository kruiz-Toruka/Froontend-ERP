import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formato.dart';
import '../../../data/pagos/pagos_api_service.dart';
import '../../../domain/enums.dart';
import '../../revision/presentation/paginador.dart';

Color colorEstadoPago(String estado) => switch (estado) {
  'Pagado' => const Color(0xFF16A34A),
  'Parcial' => const Color(0xFFF59E0B),
  'Pendiente' => const Color(0xFFB42318),
  _ => const Color(0xFF64748B),
};

String etiquetaEstadoPago(String estado) => switch (estado) {
  'Pagado' => 'Pagado',
  'Parcial' => 'Pago parcial',
  'Pendiente' => 'Pendiente',
  _ => 'Sin honorario',
};

double? parsearMonto(String texto) =>
    double.tryParse(texto.replaceAll(',', '').replaceAll(' ', '').trim());

class PagosPage extends StatefulWidget {
  const PagosPage({
    super.key,
    required this.accessToken,
    required this.puedeAnular,
    this.onOpenExpediente,
    this.service,
  });

  final String accessToken;
  final bool puedeAnular;
  final void Function(String expedienteId)? onOpenExpediente;
  final PagosApiService? service;

  @override
  State<PagosPage> createState() => _PagosPageState();
}

class _PagosPageState extends State<PagosPage> {
  late final _service = widget.service ?? PagosApiService();
  final _busqueda = TextEditingController();
  PagosListado? _data;
  String _filtro = 'Todos';
  int _pagina = 1;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _busqueda.dispose();
    if (widget.service == null) _service.close();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.listar(
        widget.accessToken,
        filtro: _filtro,
        busqueda: _busqueda.text,
        pagina: _pagina,
      );
      if (!mounted) return;
      setState(() => _data = data);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _cambiarFiltro(String filtro) {
    _filtro = filtro;
    _pagina = 1;
    _cargar();
  }

  Future<void> _abrir(PagoFila fila) async {
    await showDialog<void>(
      context: context,
      builder: (_) => DetallePagoDialog(
        accessToken: widget.accessToken,
        expedienteId: fila.expedienteId,
        puedeAnular: widget.puedeAnular,
        service: _service,
        onOpenExpediente: widget.onOpenExpediente,
      ),
    );
    if (mounted) _cargar();
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Pagos',
              style: TextStyle(
                color: TC.text,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Honorario pactado por expediente y pagos recibidos del cliente.',
              style: TextStyle(color: TC.muted, fontSize: 12),
            ),
            const SizedBox(height: 14),
            if (data != null)
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _Resumen(
                    'Total pactado',
                    formatoDop(data.totalHonorarios),
                    Icons.request_quote_outlined,
                    const Color(0xFF3973DD),
                  ),
                  _Resumen(
                    'Cobrado',
                    formatoDop(data.totalCobrado),
                    Icons.payments_outlined,
                    const Color(0xFF16A34A),
                  ),
                  _Resumen(
                    'Por cobrar',
                    formatoDop(data.totalPendiente),
                    Icons.hourglass_bottom,
                    const Color(0xFFF59E0B),
                  ),
                ],
              ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final (valor, etiqueta, cantidad) in [
                  ('Todos', 'Todos', data?.todos),
                  ('ConSaldo', 'Con saldo', data?.conSaldo),
                  ('Pagados', 'Pagados', data?.pagados),
                  ('SinHonorario', 'Sin honorario', data?.sinHonorario),
                ])
                  ChoiceChip(
                    label: Text(
                      cantidad == null ? etiqueta : '$etiqueta ($cantidad)',
                    ),
                    selected: _filtro == valor,
                    onSelected: (_) => _cambiarFiltro(valor),
                  ),
                SizedBox(
                  width: 240,
                  child: TextField(
                    controller: _busqueda,
                    decoration: const InputDecoration(
                      isDense: true,
                      prefixIcon: Icon(Icons.search, size: 18),
                      hintText: 'Buscar por código',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) {
                      _pagina = 1;
                      _cargar();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_error != null)
              Text(
                _error!,
                style: const TextStyle(color: Color(0xFFB42318), fontSize: 12),
              ),
            if (_loading && data == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            if (data != null && data.expedientes.items.isEmpty && !_loading)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(
                  child: Text(
                    'No hay expedientes para este filtro.',
                    style: TextStyle(color: TC.muted),
                  ),
                ),
              ),
            if (data != null)
              for (final f in data.expedientes.items)
                _FilaPago(fila: f, onTap: () => _abrir(f)),
            if (data != null)
              Paginador(
                pagina: data.expedientes.pagina,
                totalPaginas: data.expedientes.totalPaginas,
                totalElementos: data.expedientes.totalElementos,
                onCambiar: (p) {
                  _pagina = p;
                  _cargar();
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen(this.titulo, this.valor, this.icono, this.color);
  final String titulo;
  final String valor;
  final IconData icono;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 240,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: TC.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: TC.border),
    ),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .10),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icono, size: 18, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: TextStyle(color: TC.muted, fontSize: 12)),
              const SizedBox(height: 2),
              Text(
                valor,
                style: TextStyle(
                  color: TC.text,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _FilaPago extends StatelessWidget {
  const _FilaPago({required this.fila, required this.onTap});
  final PagoFila fila;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = colorEstadoPago(fila.estadoPago);
    final avance = fila.honorario == null || fila.honorario == 0
        ? 0.0
        : (fila.pagado / fila.honorario!).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: TC.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Wrap(
            spacing: 18,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 260,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fila.codigo,
                      style: TextStyle(
                        color: TC.blue,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      fila.cliente ?? 'Sin cliente',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: TC.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${fila.inmueble ?? 'Sin inmueble'} · '
                      '${EstadoExpediente.fromValue(fila.estado).label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: TC.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              _Dato('Honorario', formatoDop(fila.honorario)),
              _Dato('Pagado', formatoDop(fila.pagado)),
              _Dato('Pendiente', formatoDop(fila.pendiente)),
              SizedBox(
                width: 120,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        etiquetaEstadoPago(fila.estadoPago),
                        style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: avance,
                        minHeight: 5,
                        backgroundColor: TC.surfaceAlt,
                        color: color,
                      ),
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
}

class _Dato extends StatelessWidget {
  const _Dato(this.titulo, this.valor);
  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 120,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: TextStyle(color: TC.muted, fontSize: 10)),
        const SizedBox(height: 2),
        Text(
          valor,
          style: TextStyle(
            color: TC.text,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

/// Ficha de pagos de un expediente: honorario, historial y registro de pagos.
class DetallePagoDialog extends StatefulWidget {
  const DetallePagoDialog({
    super.key,
    required this.accessToken,
    required this.expedienteId,
    required this.puedeAnular,
    required this.service,
    this.onOpenExpediente,
  });

  final String accessToken;
  final String expedienteId;
  final bool puedeAnular;
  final PagosApiService service;
  final void Function(String expedienteId)? onOpenExpediente;

  @override
  State<DetallePagoDialog> createState() => _DetallePagoDialogState();
}

class _DetallePagoDialogState extends State<DetallePagoDialog> {
  static const _metodos = ['Efectivo', 'Transferencia', 'Cheque', 'Tarjeta'];
  static const _conceptos = ['Anticipo', 'Abono', 'Saldo'];

  final _honorario = TextEditingController();
  final _monto = TextEditingController();
  final _referencia = TextEditingController();
  PagosExpediente? _data;
  String _metodo = 'Transferencia';
  String _concepto = 'Abono';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _honorario.dispose();
    _monto.dispose();
    _referencia.dispose();
    super.dispose();
  }

  void _aplicar(PagosExpediente data) {
    _data = data;
    _honorario.text = data.honorario?.toStringAsFixed(2) ?? '';
    _error = null;
  }

  Future<void> _cargar() async {
    try {
      final data = await widget.service.obtener(
        widget.accessToken,
        widget.expedienteId,
      );
      if (mounted) setState(() => _aplicar(data));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _ejecutar(Future<PagosExpediente> Function() accion) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await accion();
      if (mounted) setState(() => _aplicar(data));
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _guardarHonorario() async {
    final texto = _honorario.text.trim();
    final valor = texto.isEmpty ? null : parsearMonto(texto);
    if (texto.isNotEmpty && (valor == null || valor < 0)) {
      setState(() => _error = 'Indique un honorario válido.');
      return;
    }
    await _ejecutar(
      () => widget.service.fijarHonorario(
        widget.accessToken,
        widget.expedienteId,
        valor,
      ),
    );
  }

  Future<void> _registrar() async {
    final monto = parsearMonto(_monto.text);
    if (monto == null || monto <= 0) {
      setState(() => _error = 'Indique un monto mayor que cero.');
      return;
    }
    await _ejecutar(() async {
      final data = await widget.service.registrarPago(
        widget.accessToken,
        widget.expedienteId,
        monto: monto,
        metodo: _metodo,
        concepto: _concepto,
        referencia: _referencia.text.trim().isEmpty
            ? null
            : _referencia.text.trim(),
      );
      _monto.clear();
      _referencia.clear();
      return data;
    });
  }

  Future<void> _anular(PagoRegistrado pago) async {
    final motivo = TextEditingController();
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Anular pago'),
        content: TextField(
          controller: motivo,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'Motivo'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Anular'),
          ),
        ],
      ),
    );
    final texto = motivo.text.trim();
    motivo.dispose();
    if (confirmado != true || texto.isEmpty) return;
    await _ejecutar(
      () => widget.service.anular(widget.accessToken, pago.id, texto),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
        child: data == null
            ? Padding(
                padding: const EdgeInsets.all(40),
                child: Center(
                  child: _error == null
                      ? const CircularProgressIndicator()
                      : Text(_error!),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${data.codigo} · ${data.cliente ?? 'Sin cliente'}',
                            style: TextStyle(
                              color: TC.text,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (widget.onOpenExpediente != null)
                          TextButton(
                            onPressed: () {
                              Navigator.pop(context);
                              widget.onOpenExpediente!(data.expedienteId);
                            },
                            child: const Text('Ver expediente'),
                          ),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    Text(
                      data.inmueble ?? 'Sin inmueble',
                      style: TextStyle(color: TC.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 18,
                      runSpacing: 8,
                      children: [
                        _Dato('Honorario', formatoDop(data.honorario)),
                        _Dato('Pagado', formatoDop(data.pagado)),
                        _Dato('Pendiente', formatoDop(data.pendiente)),
                        _Dato('Estado', etiquetaEstadoPago(data.estadoPago)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Honorario pactado (RD\$)',
                      style: TextStyle(
                        color: TC.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _honorario,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              border: OutlineInputBorder(),
                              hintText: 'Monto total que pagará el cliente',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _busy ? null : _guardarHonorario,
                          child: const Text('Guardar'),
                        ),
                      ],
                    ),
                    if (data.honorario != null && data.pendiente > 0) ...[
                      const SizedBox(height: 18),
                      Text(
                        'Registrar pago',
                        style: TextStyle(
                          color: TC.text,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          SizedBox(
                            width: 150,
                            child: TextField(
                              controller: _monto,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
                                labelText: 'Monto',
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 150,
                            child: DropdownButtonFormField<String>(
                              initialValue: _metodo,
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
                                labelText: 'Método',
                              ),
                              items: [
                                for (final m in _metodos)
                                  DropdownMenuItem(value: m, child: Text(m)),
                              ],
                              onChanged: (v) =>
                                  setState(() => _metodo = v ?? _metodo),
                            ),
                          ),
                          SizedBox(
                            width: 130,
                            child: DropdownButtonFormField<String>(
                              initialValue: _concepto,
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
                                labelText: 'Concepto',
                              ),
                              items: [
                                for (final c in _conceptos)
                                  DropdownMenuItem(value: c, child: Text(c)),
                              ],
                              onChanged: (v) =>
                                  setState(() => _concepto = v ?? _concepto),
                            ),
                          ),
                          SizedBox(
                            width: 180,
                            child: TextField(
                              controller: _referencia,
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
                                labelText: 'Referencia',
                              ),
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: _busy ? null : _registrar,
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Registrar'),
                          ),
                        ],
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Color(0xFFB42318),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Text(
                      'Historial de pagos',
                      style: TextStyle(
                        color: TC.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (data.pagos.isEmpty)
                      Text(
                        'Aún no hay pagos registrados.',
                        style: TextStyle(color: TC.muted, fontSize: 12),
                      ),
                    for (final p in data.pagos)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          '${formatoDop(p.monto)} · ${p.concepto}',
                          style: TextStyle(
                            color: p.anulado ? TC.muted : TC.text,
                            decoration: p.anulado
                                ? TextDecoration.lineThrough
                                : null,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${fechaCorta(p.fechaPagoUtc)} · ${p.metodo}'
                          '${p.referencia == null ? '' : ' · ${p.referencia}'}'
                          '${p.anulado ? '\nAnulado: ${p.motivoAnulacion ?? ''}' : ''}',
                        ),
                        trailing: widget.puedeAnular && !p.anulado
                            ? TextButton(
                                onPressed: _busy ? null : () => _anular(p),
                                child: const Text('Anular'),
                              )
                            : null,
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
