import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formato.dart';
import '../../../data/contabilidad/contabilidad_api_service.dart';
import '../../../data/expedientes/bandeja_revision_api_service.dart'
    show Pagina;
import '../../../data/usuario/usuario_api_service.dart';
import '../../../domain/usuario/usuario_lista.dart';
import '../../pagos/presentation/pagos_page.dart' show parsearMonto;
import '../../revision/presentation/paginador.dart';

const _categoriasIngreso = {'Tasacion': 'Tasación', 'Otro': 'Otro ingreso'};
const _categoriasEgreso = {
  'Nomina': 'Nómina',
  'Iguala': 'Iguala',
  'Impuesto': 'Impuesto',
  'Gasto': 'Gasto',
  'Otro': 'Otro egreso',
};
const _formasPago = ['Transferencia', 'Efectivo', 'Tarjeta', 'Cheque'];

String etiquetaCategoria(String c) =>
    {'Tasacion': 'Tasación', 'Nomina': 'Nómina', 'Comision': 'Comisión'}[c] ??
    c;

const _verde = Color(0xFF16A34A);
const _rojo = Color(0xFFB42318);

class ContabilidadPage extends StatefulWidget {
  const ContabilidadPage({super.key, required this.accessToken, this.service});

  final String accessToken;
  final ContabilidadApiService? service;

  @override
  State<ContabilidadPage> createState() => _ContabilidadPageState();
}

class _ContabilidadPageState extends State<ContabilidadPage> {
  late final _service = widget.service ?? ContabilidadApiService();
  int _tab = 0;
  late int _anio = DateTime.now().year;
  late int _mes = DateTime.now().month;
  // Se incrementa para forzar la recarga de las pestañas tras un cambio.
  int _version = 0;

  @override
  void dispose() {
    if (widget.service == null) _service.close();
    super.dispose();
  }

  void _moverMes(int delta) {
    final f = DateTime(_anio, _mes + delta);
    setState(() {
      _anio = f.year;
      _mes = f.month;
    });
  }

  Future<void> _nuevoMovimiento() async {
    final creado = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _MovimientoDialog(accessToken: widget.accessToken, service: _service),
    );
    if (creado == true && mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final titulo = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Contabilidad',
                      style: TextStyle(
                        color: TC.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(switch (_tab) {
                      0 => 'Consulta los totales y el balance del período seleccionado.',
                      1 => 'Consulta los ingresos y egresos registrados en el período.',
                      2 => 'Consulta comisiones pendientes y pagos registrados de todos los períodos.',
                      _ => 'Gestiona la nómina, los perfiles y las obligaciones fiscales.',
                    }, style: TextStyle(color: TC.muted, fontSize: 12)),
                  ],
                );
                final boton = FilledButton.icon(
                  onPressed: _nuevoMovimiento,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Nuevo movimiento'),
                );
                if (constraints.maxWidth < 600) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [titulo, const SizedBox(height: 8), boton],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: titulo),
                    boton,
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final (i, e) in [
                  'Resumen',
                  'Movimientos',
                  'Comisiones',
                  'Nómina',
                ].indexed)
                  ChoiceChip(
                    label: Text(e),
                    selected: _tab == i,
                    onSelected: (_) => setState(() => _tab = i),
                  ),
                if (_tab != 2) ...[
                  const SizedBox(width: 12),
                  IconButton(
                    tooltip: 'Mes anterior',
                    onPressed: () => _moverMes(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Text(
                    'Período: ${mesCorto(_mes)} $_anio',
                    style: TextStyle(
                      color: TC.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Mes siguiente',
                    onPressed: () => _moverMes(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: switch (_tab) {
                0 => _ResumenTab(
                  key: ValueKey('r$_anio$_mes$_version'),
                  token: widget.accessToken,
                  service: _service,
                  anio: _anio,
                  mes: _mes,
                ),
                1 => _MovimientosTab(
                  key: ValueKey('m$_anio$_mes$_version'),
                  token: widget.accessToken,
                  service: _service,
                  anio: _anio,
                  mes: _mes,
                ),
                2 => _ComisionesTab(
                  key: ValueKey('c$_version'),
                  token: widget.accessToken,
                  service: _service,
                  onCambio: () => setState(() => _version++),
                ),
                _ => _NominaTab(
                  key: ValueKey('n$_anio$_mes$_version'),
                  token: widget.accessToken,
                  service: _service,
                  anio: _anio,
                  mes: _mes,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta(this.titulo, this.valor, this.color);
  final String titulo;
  final String valor;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 220,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: TC.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: TC.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: TextStyle(color: TC.muted, fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          valor,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _ErrorVacio extends StatelessWidget {
  const _ErrorVacio({this.error, this.cargando = false, this.vacio});
  final String? error;
  final bool cargando;
  final String? vacio;

  @override
  Widget build(BuildContext context) => Center(
    child: cargando
        ? const CircularProgressIndicator()
        : Text(
            error ?? vacio ?? '',
            style: TextStyle(color: error != null ? _rojo : TC.muted),
          ),
  );
}

class _ResumenTab extends StatefulWidget {
  const _ResumenTab({
    super.key,
    required this.token,
    required this.service,
    required this.anio,
    required this.mes,
  });
  final String token;
  final ContabilidadApiService service;
  final int anio;
  final int mes;

  @override
  State<_ResumenTab> createState() => _ResumenTabState();
}

class _ResumenTabState extends State<_ResumenTab> {
  ResumenContable? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.service
        .resumen(widget.token, widget.anio, widget.mes)
        .then((d) {
          if (mounted) setState(() => _data = d);
        })
        .catchError((Object e) {
          if (mounted) setState(() => _error = e.toString());
        });
  }

  Widget _grupos(
    String titulo,
    List<GrupoContable> g,
    bool categoria,
  ) => Container(
    width: 340,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: TC.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: TC.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: TextStyle(color: TC.text, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (g.isEmpty)
          Text('Sin movimientos', style: TextStyle(color: TC.muted)),
        for (final x in g)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${categoria ? etiquetaCategoria(x.clave) : x.clave} (${x.cantidad})',
                    style: TextStyle(color: TC.muted, fontSize: 12),
                  ),
                ),
                Text(
                  formatoDop(x.total),
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (d == null) {
      return _ErrorVacio(error: _error, cargando: _error == null);
    }
    return SingleChildScrollView(
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _Tarjeta('Ingresos', formatoDop(d.ingresos), _verde),
          _Tarjeta('Egresos', formatoDop(d.egresos), _rojo),
          _Tarjeta(
            'Balance',
            formatoDop(d.balance),
            d.balance >= 0 ? _verde : _rojo,
          ),
          _Tarjeta('ITBIS facturado', formatoDop(d.itbisFacturado), TC.text),
          _Tarjeta('ITBIS en compras', formatoDop(d.itbisCompras), TC.text),
          _Tarjeta(
            'Comisiones pendientes',
            formatoDop(d.comisionesPendientes),
            const Color(0xFFF59E0B),
          ),
          _grupos('Ingresos por categoría', d.ingresosPorCategoria, true),
          _grupos('Egresos por categoría', d.egresosPorCategoria, true),
          _grupos('Ingresos por forma de pago', d.ingresosPorFormaPago, false),
          _grupos('Egresos por forma de pago', d.egresosPorFormaPago, false),
          Container(
            width: 340,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: TC.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: TC.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Comisiones del mes',
                  style: TextStyle(color: TC.text, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                if (d.comisiones.isEmpty)
                  Text('Sin comisiones', style: TextStyle(color: TC.muted)),
                for (final c in d.comisiones)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text(
                      '${c.nombre} (${c.porcentaje.toStringAsFixed(0)} %): '
                      '${formatoDop(c.total)} · pendiente ${formatoDop(c.pendiente)}',
                      style: TextStyle(color: TC.muted, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MovimientosTab extends StatefulWidget {
  const _MovimientosTab({
    super.key,
    required this.token,
    required this.service,
    required this.anio,
    required this.mes,
  });
  final String token;
  final ContabilidadApiService service;
  final int anio;
  final int mes;

  @override
  State<_MovimientosTab> createState() => _MovimientosTabState();
}

class _MovimientosTabState extends State<_MovimientosTab> {
  final _busqueda = TextEditingController();
  Pagina<MovimientoContable>? _data;
  int? _tipo;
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
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await widget.service.movimientos(
        widget.token,
        anio: widget.anio,
        mes: widget.mes,
        tipo: _tipo,
        busqueda: _busqueda.text,
        pagina: _pagina,
      );
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _anular(MovimientoContable m) async {
    final motivo = await showDialog<String>(
      context: context,
      builder: (_) => const _MotivoDialog(),
    );
    if (motivo == null) return;
    try {
      await widget.service.anularMovimiento(widget.token, m.id, motivo);
      _cargar();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (v, e) in <(int?, String)>[
              (null, 'Todos'),
              (1, 'Ingresos'),
              (2, 'Egresos'),
            ])
              ChoiceChip(
                label: Text(e),
                selected: _tipo == v,
                onSelected: (_) {
                  _tipo = v;
                  _pagina = 1;
                  _cargar();
                },
              ),
            SizedBox(
              width: 240,
              child: TextField(
                controller: _busqueda,
                decoration: const InputDecoration(
                  isDense: true,
                  prefixIcon: Icon(Icons.search, size: 18),
                  hintText: 'Buscar y presionar Enter',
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
        const SizedBox(height: 8),
        Text(
          'Los ingresos automáticos se anulan desde Pagos. '
          'Los pagos de nómina e impuestos se anulan desde su sección de origen.',
          style: TextStyle(color: TC.muted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: d == null
              ? _ErrorVacio(error: _error, cargando: _loading)
              : d.items.isEmpty
              ? const _ErrorVacio(vacio: 'No hay movimientos en este mes.')
              : ListView(
                  children: [
                    for (final m in d.items)
                      _FilaMovimiento(
                        m,
                        onAnular: m.anulado || m.automatico
                            ? null
                            : () => _anular(m),
                      ),
                    Paginador(
                      pagina: d.pagina,
                      totalPaginas: d.totalPaginas,
                      totalElementos: d.totalElementos,
                      onCambiar: (p) {
                        _pagina = p;
                        _cargar();
                      },
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _FilaMovimiento extends StatelessWidget {
  const _FilaMovimiento(this.m, {this.onAnular});
  final MovimientoContable m;
  final VoidCallback? onAnular;

  @override
  Widget build(BuildContext context) {
    final color = m.esIngreso ? _verde : _rojo;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: TC.border),
      ),
      child: Row(
        children: [
          Icon(
            m.esIngreso ? Icons.south_west : Icons.north_east,
            color: color,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.descripcion,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: TC.text,
                    fontWeight: FontWeight.w700,
                    decoration: m.anulado ? TextDecoration.lineThrough : null,
                  ),
                ),
                Text(
                  [
                    fechaCorta(m.fecha),
                    etiquetaCategoria(m.categoria),
                    if (m.tercero != null) m.tercero!,
                    if (m.ncf != null) m.ncf!,
                    if (m.formaPago != null) m.formaPago!,
                    if (m.automatico) 'automático',
                    if (m.anulado) 'ANULADO',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            '${m.esIngreso ? '+' : '-'} ${formatoDop(m.total)}',
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
          IconButton(
            tooltip: 'Anular',
            onPressed: onAnular,
            icon: const Icon(Icons.block, size: 18),
          ),
        ],
      ),
    );
  }
}

class _MotivoDialog extends StatefulWidget {
  const _MotivoDialog({this.title = 'Anular movimiento'});
  final String title;

  @override
  State<_MotivoDialog> createState() => _MotivoDialogState();
}

class _MotivoDialogState extends State<_MotivoDialog> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: _c,
      autofocus: true,
      maxLength: 300,
      decoration: const InputDecoration(labelText: 'Motivo'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (_c.text.trim().isNotEmpty) Navigator.pop(context, _c.text.trim());
        },
        child: const Text('Anular'),
      ),
    ],
  );
}

class _ComisionesTab extends StatefulWidget {
  const _ComisionesTab({
    super.key,
    required this.token,
    required this.service,
    required this.onCambio,
  });
  final String token;
  final ContabilidadApiService service;
  final VoidCallback onCambio;

  @override
  State<_ComisionesTab> createState() => _ComisionesTabState();
}

class _ComisionesTabState extends State<_ComisionesTab> {
  List<Beneficiario> _beneficiarios = const [];
  Pagina<ComisionFila>? _data;
  final _seleccion = <String>{};
  bool _pendientes = true;
  bool _pagando = false;
  int _pagina = 1;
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
      final b = await widget.service.beneficiarios(widget.token);
      final d = await widget.service.comisiones(
        widget.token,
        pagada: !_pendientes,
        pagina: _pagina,
      );
      if (!mounted) return;
      setState(() {
        _beneficiarios = b;
        _data = d;
        _seleccion.clear();
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _pagar() async {
    if (_pagando) return;
    final seleccionadas = _data!.items
        .where((comision) => _seleccion.contains(comision.id))
        .toList();
    if (seleccionadas
            .map((comision) => comision.beneficiarioId)
            .toSet()
            .length !=
        1) {
      _aviso('Selecciona comisiones de un solo beneficiario a la vez.');
      return;
    }
    final total = seleccionadas.fold<double>(
      0,
      (suma, comision) => suma + comision.monto,
    );
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Registrar pago de comisiones'),
        content: Text(
          '${seleccionadas.first.beneficiario}: ${seleccionadas.length} comisión(es), '
          '${formatoDop(total)}.\n\n'
          'Se marcarán como pagadas y se registrará un egreso por transferencia. '
          'Toruka no realiza la transferencia bancaria.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Registrar pago'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    setState(() => _pagando = true);
    try {
      await widget.service.pagarComisiones(
        widget.token,
        seleccionadas.map((comision) => comision.id).toList(),
      );
      if (mounted) widget.onCambio();
    } catch (e) {
      _aviso(e.toString());
    } finally {
      if (mounted) setState(() => _pagando = false);
    }
  }

  Future<void> _nuevoBeneficiario() async {
    final nombre = TextEditingController();
    final pct = TextEditingController(text: '25');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nuevo beneficiario'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nombre,
              decoration: const InputDecoration(labelText: 'Nombre'),
            ),
            TextField(
              controller: pct,
              decoration: const InputDecoration(
                labelText: 'Porcentaje (%)',
                helperText:
                    'Verifica el porcentaje propuesto antes de guardar.',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    final texto = nombre.text.trim();
    final porcentaje = parsearMonto(pct.text);
    nombre.dispose();
    pct.dispose();
    if (ok != true) return;
    if (texto.isEmpty || porcentaje == null) {
      _aviso('Indique nombre y porcentaje.');
      return;
    }
    try {
      await widget.service.crearBeneficiario(
        widget.token,
        nombre: texto,
        porcentaje: porcentaje,
      );
      _cargar();
    } catch (e) {
      _aviso(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final b in _beneficiarios)
              InputChip(
                label: Text(
                  '${b.nombre} ${b.porcentaje.toStringAsFixed(0)} %'
                  '${b.activo ? '' : ' (inactivo)'}',
                ),
                onPressed: () async {
                  try {
                    await widget.service.actualizarBeneficiario(
                      widget.token,
                      b.id,
                      activo: !b.activo,
                    );
                    _cargar();
                  } catch (e) {
                    _aviso(e.toString());
                  }
                },
              ),
            TextButton.icon(
              onPressed: _nuevoBeneficiario,
              icon: const Icon(Icons.person_add_alt, size: 18),
              label: const Text('Beneficiario'),
            ),
            const SizedBox(width: 12),
            ChoiceChip(
              label: const Text('Pendientes'),
              selected: _pendientes,
              onSelected: (_) {
                _pendientes = true;
                _pagina = 1;
                _cargar();
              },
            ),
            ChoiceChip(
              label: const Text('Pagadas'),
              selected: !_pendientes,
              onSelected: (_) {
                _pendientes = false;
                _pagina = 1;
                _cargar();
              },
            ),
            if (_pendientes && _seleccion.isNotEmpty)
              FilledButton(
                onPressed: _pagando ? null : _pagar,
                child: Text(
                  'Registrar pago de ${_seleccion.length} seleccionada(s)',
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Las comisiones se calculan para los beneficiarios activos al registrar '
          'ingresos aplicables. Activarlos o desactivarlos solo afecta ingresos futuros. '
          'Selecciona comisiones de un beneficiario para registrar su pago.',
          style: TextStyle(color: TC.muted, fontSize: 11),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: d == null
              ? _ErrorVacio(error: _error, cargando: _loading)
              : d.items.isEmpty
              ? const _ErrorVacio(vacio: 'No hay comisiones.')
              : ListView(
                  children: [
                    for (final c in d.items)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: TC.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: TC.border),
                        ),
                        child: ListTile(
                          leading: _pendientes
                              ? Checkbox(
                                  value: _seleccion.contains(c.id),
                                  onChanged: (v) => setState(() {
                                    if (v == true) {
                                      _seleccion.add(c.id);
                                    } else {
                                      _seleccion.remove(c.id);
                                    }
                                  }),
                                )
                              : const Icon(Icons.check_circle, color: _verde),
                          title: Text(
                            '${c.beneficiario} · ${formatoDop(c.monto)}',
                            style: TextStyle(
                              color: TC.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${fechaCorta(c.fecha)} · ${c.descripcion}'
                            ' · ${c.porcentaje.toStringAsFixed(0)} %',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    Paginador(
                      pagina: d.pagina,
                      totalPaginas: d.totalPaginas,
                      totalElementos: d.totalElementos,
                      onCambiar: (p) {
                        _pagina = p;
                        _cargar();
                      },
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _NominaTab extends StatefulWidget {
  const _NominaTab({
    super.key,
    required this.token,
    required this.service,
    required this.anio,
    required this.mes,
  });

  final String token;
  final ContabilidadApiService service;
  final int anio;
  final int mes;

  @override
  State<_NominaTab> createState() => _NominaTabState();
}

class _NominaTabState extends State<_NominaTab> {
  final _usuariosApi = UsuarioApiService();
  List<UsuarioLista> _usuarios = const [];
  List<SocioEmpresa> _socios = const [];
  List<ConfiguracionNomina> _configuraciones = const [];
  List<RegistroNomina> _registros = const [];
  bool _usuariosCargados = false;
  bool _generando = false;
  int _vista = 0;
  int _quincena = 1;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    _usuariosApi.close();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final socios = await widget.service.socios(widget.token);
      final configuraciones = await widget.service.configuracionesNomina(
        widget.token,
      );
      final registros = await widget.service.nomina(
        widget.token,
        anio: widget.anio,
        mes: widget.mes,
        quincena: _quincena,
      );
      if (!mounted) return;
      setState(() {
        _socios = socios;
        _configuraciones = configuraciones;
        _registros = registros;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _aviso(String mensaje) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensaje)));
    }
  }

  Future<void> _cargarUsuarios() async {
    if (_usuariosCargados) return;
    try {
      final usuarios = await _usuariosApi.listar(accessToken: widget.token);
      if (mounted) {
        setState(() {
          _usuarios = usuarios.where((u) => u.activo).toList();
          _usuariosCargados = true;
        });
      }
    } catch (e) {
      _aviso('No se pudieron cargar los empleados: $e');
    }
  }

  Future<void> _editarSocio([SocioEmpresa? socio]) async {
    final data = await showDialog<_SocioFormData>(
      context: context,
      builder: (_) => _SocioDialog(socio: socio),
    );
    if (data == null) return;
    try {
      if (socio == null) {
        await widget.service.crearSocio(
          widget.token,
          nombre: data.nombre,
          cargo: data.cargo,
          participacionPorcentual: data.participacion,
          fechaIngreso: data.fechaIngreso,
          observacion: data.observacion,
        );
      } else {
        await widget.service.actualizarSocio(
          widget.token,
          socio.id,
          nombre: data.nombre,
          cargo: data.cargo,
          participacionPorcentual: data.participacion,
          fechaIngreso: data.fechaIngreso,
          observacion: data.observacion,
        );
      }
      await _cargar();
    } catch (e) {
      _aviso(e.toString());
    }
  }

  Future<void> _cambiarEstadoSocio(SocioEmpresa socio) async {
    try {
      await widget.service.actualizarSocio(
        widget.token,
        socio.id,
        activo: !socio.activo,
      );
      await _cargar();
    } catch (e) {
      _aviso(e.toString());
    }
  }

  Future<void> _nuevoRegistro() async {
    await _cargarUsuarios();
    if (!mounted) return;
    final data = await showDialog<_NominaFormData>(
      context: context,
      builder: (_) => _NominaDialog(
        usuarios: _usuarios,
        socios: _socios.where((s) => s.activo).toList(),
      ),
    );
    if (data == null) return;
    try {
      await widget.service.crearRegistroNomina(
        widget.token,
        usuarioId: data.usuarioId,
        socioId: data.socioId,
        anio: widget.anio,
        mes: widget.mes,
        quincena: _quincena,
        salarioBase: data.salarioBase,
        comisiones: data.comisiones,
        bonificaciones: data.bonificaciones,
        otrasDeducciones: data.otrasDeducciones,
      );
      await _cargar();
    } catch (e) {
      _aviso(e.toString());
    }
  }

  Future<void> _editarRegistro(RegistroNomina registro) async {
    final data = await showDialog<_ImportesNomina>(
      context: context,
      builder: (_) => _ImportesNominaDialog(registro: registro),
    );
    if (data == null) return;
    try {
      await widget.service.actualizarRegistroNomina(
        widget.token,
        registro.id,
        salarioBase: data.salarioBase,
        comisiones: data.comisiones,
        bonificaciones: data.bonificaciones,
        afpDeduccion: data.afp,
        sfsDeduccion: data.sfs,
        isr: data.isr,
        otrasDeducciones: data.otrasDeducciones,
      );
      await _cargar();
    } catch (e) {
      _aviso(e.toString());
    }
  }

  Future<void> _pagar(RegistroNomina registro) async {
    final forma = await showDialog<String>(
      context: context,
      builder: (ctx) {
        var seleccion = _formasPago.first;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: const Text('Registrar pago de nómina'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${registro.beneficiario} · ${formatoDop(registro.neto)}'),
                const SizedBox(height: 8),
                const Text(
                  'Se registrará el pago y un egreso en Toruka. '
                  'Esta acción no transfiere dinero.',
                ),
                DropdownButtonFormField<String>(
                  initialValue: seleccion,
                  decoration: const InputDecoration(labelText: 'Forma de pago'),
                  items: [
                    for (final forma in _formasPago)
                      DropdownMenuItem(value: forma, child: Text(forma)),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => seleccion = value);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, seleccion),
                child: const Text('Registrar pago'),
              ),
            ],
          ),
        );
      },
    );
    if (forma == null) return;
    try {
      await widget.service.pagarRegistroNomina(
        widget.token,
        registro.id,
        formaPago: forma,
      );
      await _cargar();
    } catch (e) {
      _aviso(e.toString());
    }
  }

  Future<void> _anularPago(RegistroNomina registro) async {
    final motivo = await showDialog<String>(
      context: context,
      builder: (_) => const _MotivoDialog(title: 'Anular pago de nómina'),
    );
    if (motivo == null) return;
    if (motivo.isEmpty) {
      _aviso('Indique el motivo de la anulación.');
      return;
    }
    try {
      await widget.service.anularPagoNomina(
        widget.token,
        registro.id,
        motivo: motivo,
      );
      await _cargar();
    } catch (e) {
      _aviso(e.toString());
    }
  }

  Future<void> _generarNomina() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Generar nómina'),
        content: Text(
          'Se crearán registros pendientes para la quincena $_quincena de '
          '${mesCorto(widget.mes)} ${widget.anio}, usando los perfiles activos. '
          'Los empleados que ya tengan un registro en esa quincena no se duplicarán. '
          'Esta acción no realiza pagos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Generar registros'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    setState(() => _generando = true);
    try {
      final registros = await widget.service.generarNomina(
        widget.token,
        anio: widget.anio,
        mes: widget.mes,
        quincena: _quincena,
      );
      if (!mounted) return;
      setState(() => _registros = registros);
      _aviso('Nómina generada para la quincena $_quincena.');
    } catch (e) {
      _aviso(e.toString());
    } finally {
      if (mounted) setState(() => _generando = false);
    }
  }

  Future<void> _editarConfiguracion(UsuarioLista usuario) async {
    ConfiguracionNomina? actual;
    for (final config in _configuraciones) {
      if (config.usuarioId == usuario.id) {
        actual = config;
        break;
      }
    }
    final data = await showDialog<_PerfilNominaData>(
      context: context,
      builder: (_) =>
          _PerfilNominaDialog(usuario: usuario, configuracion: actual),
    );
    if (data == null) return;
    try {
      await widget.service.guardarConfiguracionNomina(
        widget.token,
        usuarioId: usuario.id,
        sueldoMensual: data.sueldoMensual,
        afpPorcentaje: data.afpPorcentaje,
        sfsPorcentaje: data.sfsPorcentaje,
        isrPorQuincena: data.isrPorQuincena,
        activa: data.activa,
      );
      await _cargar();
    } catch (e) {
      _aviso(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPendiente = _registros
        .where((r) => !r.pagada)
        .fold<double>(0, (total, r) => total + r.neto);
    final totalPagado = _registros
        .where((r) => r.pagada)
        .fold<double>(0, (total, r) => total + r.neto);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          flex: 2,
          fit: FlexFit.loose,
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('Quincenas'),
                  selected: _vista == 0,
                  onSelected: (_) => setState(() => _vista = 0),
                ),
                ChoiceChip(
                  label: const Text('Perfiles'),
                  selected: _vista == 1,
                  onSelected: (_) {
                    setState(() => _vista = 1);
                    _cargarUsuarios();
                  },
                ),
                ChoiceChip(
                  label: const Text('Socios'),
                  selected: _vista == 2,
                  onSelected: (_) => setState(() => _vista = 2),
                ),
                ChoiceChip(
                  label: const Text('Obligaciones fiscales'),
                  selected: _vista == 3,
                  onSelected: (_) => setState(() => _vista = 3),
                ),
                if (_vista == 0) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('1.ª quincena · 15'),
                    selected: _quincena == 1,
                    onSelected: (_) {
                      setState(() => _quincena = 1);
                      _cargar();
                    },
                  ),
                  ChoiceChip(
                    label: const Text('2.ª quincena · fin de mes'),
                    selected: _quincena == 2,
                    onSelected: (_) {
                      setState(() => _quincena = 2);
                      _cargar();
                    },
                  ),
                ],
                if (_vista == 0)
                  FilledButton.icon(
                    onPressed: _generando ? null : _generarNomina,
                    icon: Icon(
                      _generando ? Icons.hourglass_top : Icons.autorenew,
                      size: 18,
                    ),
                    label: Text(_generando ? 'Generando…' : 'Generar nómina'),
                  ),
                if (_vista == 0 || _vista == 2)
                  OutlinedButton.icon(
                    onPressed: _vista == 2
                        ? () => _editarSocio()
                        : _nuevoRegistro,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(
                      _vista == 2 ? 'Registrar socio' : 'Registro manual',
                    ),
                  ),
                IconButton(
                  tooltip: 'Actualizar',
                  onPressed: _cargar,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          flex: 3,
          child: _cargando
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? _ErrorVacio(error: _error, cargando: false)
              : switch (_vista) {
                  1 => _listaPerfiles(),
                  2 => _listaSocios(),
                  3 => _ObligacionesTab(
                    key: ValueKey('fiscal-${widget.anio}-${widget.mes}'),
                    token: widget.token,
                    service: widget.service,
                    anio: widget.anio,
                    mes: widget.mes,
                  ),
                  _ => _listaNomina(totalPendiente, totalPagado),
                },
        ),
      ],
    );
  }

  Widget _listaSocios() {
    if (_socios.isEmpty) {
      return const _ErrorVacio(vacio: 'Todavía no hay socios registrados.');
    }
    return ListView(
      children: [
        for (final socio in _socios)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: TC.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: TC.border),
            ),
            child: ListTile(
              leading: Icon(
                Icons.business_center_outlined,
                color: socio.activo ? _verde : TC.muted,
              ),
              title: Text(
                socio.nombre,
                style: TextStyle(color: TC.text, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                [
                  if (socio.cargo?.isNotEmpty == true) socio.cargo!,
                  if (socio.participacionPorcentual != null)
                    '${socio.participacionPorcentual!.toStringAsFixed(2)} % de participación',
                  'Desde ${fechaCorta(socio.fechaIngreso)}',
                  if (!socio.activo) 'Inactivo',
                ].join(' · '),
              ),
              trailing: Wrap(
                children: [
                  IconButton(
                    tooltip: 'Editar socio',
                    onPressed: () => _editarSocio(socio),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: socio.activo
                        ? 'Desactivar socio'
                        : 'Activar socio',
                    onPressed: () => _cambiarEstadoSocio(socio),
                    icon: Icon(
                      socio.activo
                          ? Icons.person_off_outlined
                          : Icons.person_add_alt,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _listaPerfiles() {
    if (_usuarios.isEmpty) {
      return const _ErrorVacio(
        vacio: 'No hay empleados activos disponibles para configurar.',
      );
    }
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Configura cada usuario una vez. Los perfiles empiezan vacíos; '
            'solo los perfiles activos se incluyen al generar una quincena.',
            style: TextStyle(color: TC.muted, fontSize: 12),
          ),
        ),
        for (final usuario in _usuarios)
          Builder(
            builder: (context) {
              ConfiguracionNomina? config;
              for (final item in _configuraciones) {
                if (item.usuarioId == usuario.id) {
                  config = item;
                  break;
                }
              }
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: TC.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: TC.border),
                ),
                child: ListTile(
                  leading: Icon(
                    config?.activa == true
                        ? Icons.account_balance_wallet_outlined
                        : Icons.person_outline,
                    color: config?.activa == true ? _verde : TC.muted,
                  ),
                  title: Text(
                    usuario.nombreCompleto,
                    style: TextStyle(
                      color: TC.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    config == null
                        ? 'Sin configurar'
                        : 'Mensual ${formatoDop(config.sueldoMensual)} · '
                              'AFP ${config.afpPorcentaje.toStringAsFixed(2)} % · '
                              'SFS ${config.sfsPorcentaje.toStringAsFixed(2)} % · '
                              'ISR/quincena ${formatoDop(config.isrPorQuincena)} · '
                              '${config.activa ? 'Activo' : 'Inactivo'}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    tooltip: 'Configurar nómina',
                    onPressed: () => _editarConfiguracion(usuario),
                    icon: const Icon(Icons.edit_outlined),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  Widget _listaNomina(double pendiente, double pagado) {
    if (_registros.isEmpty) {
      return const _ErrorVacio(
        vacio: 'No hay registros para este período de nómina.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Tarjeta('Pendiente', formatoDop(pendiente), _rojo),
            _Tarjeta('Pagado', formatoDop(pagado), _verde),
            _Tarjeta('Registros', '${_registros.length}', TC.text),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView(
            children: [
              for (final registro in _registros)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: TC.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: TC.border),
                  ),
                  child: ListTile(
                    leading: Icon(
                      registro.pagada
                          ? Icons.check_circle_outline
                          : Icons.pending_outlined,
                      color: registro.pagada ? _verde : _rojo,
                    ),
                    title: Text(
                      '${registro.beneficiario} · ${formatoDop(registro.neto)}',
                      style: TextStyle(
                        color: TC.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'Q${registro.quincena} · Base ${formatoDop(registro.salarioBase)} · '
                      'Comisiones ${formatoDop(registro.comisiones)} · '
                      'Bonos ${formatoDop(registro.bonificaciones)} · AFP '
                      '${formatoDop(registro.afp)} · SFS ${formatoDop(registro.sfs)} · '
                      'ISR ${formatoDop(registro.isr)} · Otras '
                      '${formatoDop(registro.otrasDeducciones)} · '
                      '${registro.pagada ? 'Pagada' : 'Pendiente'}'
                      '${registro.fechaPago == null ? '' : ' el ${fechaCorta(registro.fechaPago!)}'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Wrap(
                      children: [
                        if (!registro.pagada)
                          IconButton(
                            tooltip: 'Editar montos',
                            onPressed: () => _editarRegistro(registro),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                        if (!registro.pagada)
                          IconButton(
                            tooltip: 'Registrar pago',
                            onPressed: () => _pagar(registro),
                            icon: const Icon(Icons.payments_outlined),
                          )
                        else
                          IconButton(
                            tooltip: 'Anular pago',
                            onPressed: () => _anularPago(registro),
                            icon: const Icon(Icons.undo_outlined),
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

class _PerfilNominaData {
  const _PerfilNominaData({
    required this.sueldoMensual,
    required this.afpPorcentaje,
    required this.sfsPorcentaje,
    required this.isrPorQuincena,
    required this.activa,
  });

  final double sueldoMensual;
  final double afpPorcentaje;
  final double sfsPorcentaje;
  final double isrPorQuincena;
  final bool activa;
}

class _PerfilNominaDialog extends StatefulWidget {
  const _PerfilNominaDialog({required this.usuario, this.configuracion});

  final UsuarioLista usuario;
  final ConfiguracionNomina? configuracion;

  @override
  State<_PerfilNominaDialog> createState() => _PerfilNominaDialogState();
}

class _PerfilNominaDialogState extends State<_PerfilNominaDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _sueldo = TextEditingController(
    text: widget.configuracion?.sueldoMensual.toStringAsFixed(2) ?? '',
  );
  late final _afp = TextEditingController(
    text: (widget.configuracion?.afpPorcentaje ?? 2.87).toStringAsFixed(2),
  );
  late final _sfs = TextEditingController(
    text: (widget.configuracion?.sfsPorcentaje ?? 3.04).toStringAsFixed(2),
  );
  late final _isr = TextEditingController(
    text: widget.configuracion?.isrPorQuincena.toStringAsFixed(2) ?? '0.00',
  );
  late bool _activa = widget.configuracion?.activa ?? false;

  @override
  void dispose() {
    _sueldo.dispose();
    _afp.dispose();
    _sfs.dispose();
    _isr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Perfil de nómina · ${widget.usuario.nombreCompleto}'),
    content: SizedBox(
      width: 440,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _campo(_sueldo, 'Sueldo mensual (DOP)'),
              _campo(_afp, 'AFP (%)'),
              _campo(_sfs, 'SFS (%)'),
              _campo(_isr, 'ISR por quincena (DOP)'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Incluir al generar nómina'),
                value: _activa,
                onChanged: (value) => setState(() => _activa = value),
              ),
              Text(
                'Se generará la mitad del sueldo mensual en cada quincena. '
                'AFP y SFS se calculan sobre ese bruto; el ISR queda editable.',
                style: TextStyle(color: TC.muted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (!_formKey.currentState!.validate()) return;
          final sueldo = parsearMonto(_sueldo.text)!;
          if (_activa && sueldo <= 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'El sueldo debe ser mayor que cero para activar.',
                ),
              ),
            );
            return;
          }
          Navigator.pop(
            context,
            _PerfilNominaData(
              sueldoMensual: sueldo,
              afpPorcentaje: parsearMonto(_afp.text)!,
              sfsPorcentaje: parsearMonto(_sfs.text)!,
              isrPorQuincena: parsearMonto(_isr.text)!,
              activa: _activa,
            ),
          );
        },
        child: const Text('Guardar perfil'),
      ),
    ],
  );

  Widget _campo(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        validator: (value) {
          final monto = parsearMonto(value ?? '');
          if (monto == null || monto < 0) return 'Monto no válido';
          if (label.endsWith('(%)') && monto > 100) {
            return 'El porcentaje debe estar entre 0 y 100';
          }
          return null;
        },
      );
}

class _ObligacionesTab extends StatefulWidget {
  const _ObligacionesTab({
    super.key,
    required this.token,
    required this.service,
    required this.anio,
    required this.mes,
  });

  final String token;
  final ContabilidadApiService service;
  final int anio;
  final int mes;

  @override
  State<_ObligacionesTab> createState() => _ObligacionesTabState();
}

class _ObligacionesTabState extends State<_ObligacionesTab> {
  List<ObligacionFiscal> _obligaciones = const [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final obligaciones = await widget.service.obligacionesFiscales(
        widget.token,
        anio: widget.anio,
        mes: widget.mes,
      );
      if (mounted) setState(() => _obligaciones = obligaciones);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _aviso(String mensaje) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensaje)));
    }
  }

  Future<void> _pagar(ObligacionFiscal obligacion) async {
    final pago = await showDialog<_PagoObligacionData>(
      context: context,
      builder: (_) => _PagoObligacionDialog(obligacion: obligacion),
    );
    if (pago == null) return;
    try {
      await widget.service.pagarObligacionFiscal(
        widget.token,
        obligacion.id,
        monto: pago.monto,
        formaPago: pago.formaPago,
      );
      await _cargar();
    } catch (e) {
      _aviso(e.toString());
    }
  }

  Future<void> _presentar(ObligacionFiscal obligacion) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Marcar declaración como presentada'),
        content: Text(
          '¿Confirmas que "${obligacion.nombre}" ya fue presentada? '
          'Esto solo actualiza su estado en Toruka; no envía la declaración a la DGII.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Marcar presentada'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;
    try {
      await widget.service.presentarDeclaracionFiscal(
        widget.token,
        obligacion.id,
      );
      await _cargar();
    } catch (e) {
      _aviso(e.toString());
    }
  }

  Future<void> _anular(ObligacionFiscal obligacion) async {
    final motivo = await showDialog<String>(
      context: context,
      builder: (_) => const _MotivoDialog(title: 'Anular pago de impuesto'),
    );
    if (motivo == null) return;
    if (motivo.isEmpty) {
      _aviso('Indique el motivo de la anulación.');
      return;
    }
    try {
      await widget.service.anularPagoObligacionFiscal(
        widget.token,
        obligacion.id,
        motivo: motivo,
      );
      await _cargar();
    } catch (e) {
      _aviso(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_error != null) return _ErrorVacio(error: _error);
    if (_obligaciones.isEmpty) {
      return const _ErrorVacio(vacio: 'No hay obligaciones para este mes.');
    }
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Los importes anteriores son solo sugerencias. Cada pago requiere '
            'confirmar el monto del período actual. Toruka registra pagos y '
            'declaraciones ya realizados; no transfiere dinero ni envía declaraciones.',
            style: TextStyle(color: TC.muted, fontSize: 12),
          ),
        ),
        for (final obligacion in _obligaciones)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: TC.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: TC.border),
            ),
            child: ListTile(
              leading: Icon(
                obligacion.completada
                    ? Icons.check_circle_outline
                    : obligacion.esPago
                    ? Icons.payments_outlined
                    : Icons.description_outlined,
                color: obligacion.completada ? _verde : _rojo,
              ),
              title: Text(
                obligacion.nombre,
                style: TextStyle(color: TC.text, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${obligacion.esPago ? 'Pago' : 'Declaración'} · '
                'Vence ${fechaCorta(obligacion.fechaVencimiento)} · '
                '${obligacion.completada
                    ? obligacion.esPago
                          ? 'Pagado ${formatoDop(obligacion.monto ?? 0)}'
                          : 'Presentada'
                    : obligacion.montoSugerido == null
                    ? 'Sin pago anterior'
                    : 'Último pago ${formatoDop(obligacion.montoSugerido!)}'}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: obligacion.completada
                  ? obligacion.esPago
                        ? IconButton(
                            tooltip: 'Anular pago',
                            onPressed: () => _anular(obligacion),
                            icon: const Icon(Icons.undo_outlined),
                          )
                        : const Icon(Icons.done, color: _verde)
                  : FilledButton.tonal(
                      onPressed: () => obligacion.esPago
                          ? _pagar(obligacion)
                          : _presentar(obligacion),
                      child: Text(
                        obligacion.esPago
                            ? 'Registrar pago'
                            : 'Marcar presentada',
                      ),
                    ),
            ),
          ),
      ],
    );
  }
}

class _PagoObligacionData {
  const _PagoObligacionData({required this.monto, required this.formaPago});
  final double monto;
  final String formaPago;
}

class _PagoObligacionDialog extends StatefulWidget {
  const _PagoObligacionDialog({required this.obligacion});
  final ObligacionFiscal obligacion;

  @override
  State<_PagoObligacionDialog> createState() => _PagoObligacionDialogState();
}

class _PagoObligacionDialogState extends State<_PagoObligacionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _monto = TextEditingController(
    text: widget.obligacion.montoSugerido?.toStringAsFixed(2) ?? '',
  );
  String _formaPago = _formasPago.first;

  @override
  void dispose() {
    _monto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Registrar pago · ${widget.obligacion.nombre}'),
    content: SizedBox(
      width: 400,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Este registro crea un egreso en Toruka; no realiza el pago bancario.',
            ),
            if (widget.obligacion.montoSugerido != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Último pago: ${formatoDop(widget.obligacion.montoSugerido!)}. '
                  'Confirma o modifica el monto.',
                  style: TextStyle(color: TC.muted, fontSize: 12),
                ),
              ),
            TextFormField(
              controller: _monto,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Monto actual (DOP)',
              ),
              validator: (value) {
                final monto = parsearMonto(value ?? '');
                return monto == null || monto <= 0 ? 'Monto no válido' : null;
              },
            ),
            DropdownButtonFormField<String>(
              initialValue: _formaPago,
              decoration: const InputDecoration(labelText: 'Forma de pago'),
              items: [
                for (final forma in _formasPago)
                  DropdownMenuItem(value: forma, child: Text(forma)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _formaPago = value);
              },
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (!_formKey.currentState!.validate()) return;
          Navigator.pop(
            context,
            _PagoObligacionData(
              monto: parsearMonto(_monto.text)!,
              formaPago: _formaPago,
            ),
          );
        },
        child: const Text('Registrar pago'),
      ),
    ],
  );
}

class _SocioFormData {
  const _SocioFormData({
    required this.nombre,
    required this.fechaIngreso,
    this.cargo,
    this.participacion,
    this.observacion,
  });
  final String nombre;
  final String? cargo;
  final double? participacion;
  final DateTime fechaIngreso;
  final String? observacion;
}

class _SocioDialog extends StatefulWidget {
  const _SocioDialog({this.socio});
  final SocioEmpresa? socio;

  @override
  State<_SocioDialog> createState() => _SocioDialogState();
}

class _SocioDialogState extends State<_SocioDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _nombre = TextEditingController(text: widget.socio?.nombre);
  late final _cargo = TextEditingController(text: widget.socio?.cargo);
  late final _participacion = TextEditingController(
    text: widget.socio?.participacionPorcentual?.toString() ?? '',
  );
  late final _observacion = TextEditingController(
    text: widget.socio?.observacion,
  );
  late DateTime _fechaIngreso = widget.socio?.fechaIngreso ?? DateTime.now();

  @override
  void dispose() {
    _nombre.dispose();
    _cargo.dispose();
    _participacion.dispose();
    _observacion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.socio == null ? 'Registrar socio' : 'Editar socio'),
    content: SizedBox(
      width: 420,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nombre,
                decoration: const InputDecoration(labelText: 'Nombre completo'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Requerido' : null,
              ),
              TextFormField(
                controller: _cargo,
                decoration: const InputDecoration(labelText: 'Cargo o función'),
              ),
              TextFormField(
                controller: _participacion,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Participación (%) · opcional',
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  final value = parsearMonto(v);
                  return value == null || value < 0 || value > 100
                      ? 'Debe estar entre 0 y 100'
                      : null;
                },
              ),
              TextFormField(
                controller: _observacion,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Observaciones'),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () async {
                    final fecha = await showDatePicker(
                      context: context,
                      initialDate: _fechaIngreso,
                      firstDate: DateTime(1950),
                      lastDate: DateTime.now(),
                    );
                    if (fecha != null) setState(() => _fechaIngreso = fecha);
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text('Ingreso: ${fechaCorta(_fechaIngreso)}'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (!_formKey.currentState!.validate()) return;
          final participation = _participacion.text.trim().isEmpty
              ? null
              : parsearMonto(_participacion.text);
          Navigator.pop(
            context,
            _SocioFormData(
              nombre: _nombre.text.trim(),
              cargo: _cargo.text.trim(),
              participacion: participation,
              fechaIngreso: _fechaIngreso,
              observacion: _observacion.text.trim(),
            ),
          );
        },
        child: const Text('Guardar'),
      ),
    ],
  );
}

class _NominaFormData {
  const _NominaFormData({
    required this.usuarioId,
    required this.socioId,
    required this.salarioBase,
    required this.comisiones,
    required this.bonificaciones,
    required this.otrasDeducciones,
  });
  final String? usuarioId;
  final String? socioId;
  final double salarioBase;
  final double comisiones;
  final double bonificaciones;
  final double otrasDeducciones;
}

class _NominaDialog extends StatefulWidget {
  const _NominaDialog({required this.usuarios, required this.socios});
  final List<UsuarioLista> usuarios;
  final List<SocioEmpresa> socios;

  @override
  State<_NominaDialog> createState() => _NominaDialogState();
}

class _NominaDialogState extends State<_NominaDialog> {
  final _formKey = GlobalKey<FormState>();
  final _salario = TextEditingController(text: '0');
  final _comisiones = TextEditingController(text: '0');
  final _bonificaciones = TextEditingController(text: '0');
  final _otrasDeducciones = TextEditingController(text: '0');
  bool _paraSocio = false;
  String? _destinatarioId;

  @override
  void dispose() {
    _salario.dispose();
    _comisiones.dispose();
    _bonificaciones.dispose();
    _otrasDeducciones.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = _paraSocio
        ? widget.socios
              .map((s) => DropdownMenuItem(value: s.id, child: Text(s.nombre)))
              .toList()
        : widget.usuarios
              .map(
                (u) => DropdownMenuItem(
                  value: u.id,
                  child: Text('${u.nombreCompleto} · ${u.codigoEmpleado}'),
                ),
              )
              .toList();
    return AlertDialog(
      title: const Text('Agregar a nómina'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<bool>(
                  initialValue: _paraSocio,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de persona',
                  ),
                  items: const [
                    DropdownMenuItem(value: false, child: Text('Empleado')),
                    DropdownMenuItem(value: true, child: Text('Socio')),
                  ],
                  onChanged: (value) => setState(() {
                    _paraSocio = value ?? false;
                    _destinatarioId = null;
                  }),
                ),
                DropdownButtonFormField<String>(
                  initialValue: items.any((i) => i.value == _destinatarioId)
                      ? _destinatarioId
                      : null,
                  decoration: InputDecoration(
                    labelText: _paraSocio ? 'Socio' : 'Empleado',
                  ),
                  items: items,
                  validator: (v) => v == null ? 'Selecciona una persona' : null,
                  onChanged: (value) => setState(() => _destinatarioId = value),
                ),
                _campoMonto(_salario, 'Salario base'),
                _campoMonto(_comisiones, 'Comisiones'),
                _campoMonto(_bonificaciones, 'Bonificaciones'),
                _campoMonto(_otrasDeducciones, 'Otras deducciones'),
                const SizedBox(height: 8),
                Text(
                  'El neto se calcula con los montos ingresados. '
                  'Las retenciones legales se aplican desde el perfil del empleado.',
                  style: TextStyle(color: TC.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }

  Widget _campoMonto(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: '$label (DOP)'),
        validator: (v) {
          final value = parsearMonto(v ?? '');
          return value == null || value < 0 ? 'Monto no válido' : null;
        },
      );

  void _guardar() {
    if (!_formKey.currentState!.validate()) return;
    final salario = parsearMonto(_salario.text)!;
    final comisiones = parsearMonto(_comisiones.text)!;
    final bonos = parsearMonto(_bonificaciones.text)!;
    final otrasDeducciones = parsearMonto(_otrasDeducciones.text)!;
    if (salario + comisiones + bonos - otrasDeducciones <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El monto neto debe ser mayor que cero.')),
      );
      return;
    }
    Navigator.pop(
      context,
      _NominaFormData(
        usuarioId: _paraSocio ? null : _destinatarioId,
        socioId: _paraSocio ? _destinatarioId : null,
        salarioBase: salario,
        comisiones: comisiones,
        bonificaciones: bonos,
        otrasDeducciones: otrasDeducciones,
      ),
    );
  }
}

class _ImportesNomina {
  const _ImportesNomina({
    required this.salarioBase,
    required this.comisiones,
    required this.bonificaciones,
    required this.afp,
    required this.sfs,
    required this.isr,
    required this.otrasDeducciones,
  });
  final double salarioBase;
  final double comisiones;
  final double bonificaciones;
  final double afp;
  final double sfs;
  final double isr;
  final double otrasDeducciones;
}

class _ImportesNominaDialog extends StatefulWidget {
  const _ImportesNominaDialog({required this.registro});
  final RegistroNomina registro;

  @override
  State<_ImportesNominaDialog> createState() => _ImportesNominaDialogState();
}

class _ImportesNominaDialogState extends State<_ImportesNominaDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _salario = TextEditingController(
    text: widget.registro.salarioBase.toStringAsFixed(2),
  );
  late final _comisiones = TextEditingController(
    text: widget.registro.comisiones.toStringAsFixed(2),
  );
  late final _bonificaciones = TextEditingController(
    text: widget.registro.bonificaciones.toStringAsFixed(2),
  );
  late final _afp = TextEditingController(
    text: widget.registro.afp.toStringAsFixed(2),
  );
  late final _sfs = TextEditingController(
    text: widget.registro.sfs.toStringAsFixed(2),
  );
  late final _isr = TextEditingController(
    text: widget.registro.isr.toStringAsFixed(2),
  );
  late final _otrasDeducciones = TextEditingController(
    text: widget.registro.otrasDeducciones.toStringAsFixed(2),
  );

  @override
  void dispose() {
    _salario.dispose();
    _comisiones.dispose();
    _bonificaciones.dispose();
    _afp.dispose();
    _sfs.dispose();
    _isr.dispose();
    _otrasDeducciones.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Editar nómina · ${widget.registro.beneficiario}'),
    content: SizedBox(
      width: 440,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (controller, label) in [
              (_salario, 'Salario base'),
              (_comisiones, 'Comisiones'),
              (_bonificaciones, 'Bonificaciones'),
              (_afp, 'AFP'),
              (_sfs, 'SFS'),
              (_isr, 'ISR'),
              (_otrasDeducciones, 'Otras deducciones'),
            ])
              TextFormField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: '$label (DOP)'),
                validator: (v) {
                  final value = parsearMonto(v ?? '');
                  return value == null || value < 0 ? 'Monto no válido' : null;
                },
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (!_formKey.currentState!.validate()) return;
          final salario = parsearMonto(_salario.text)!;
          final comisiones = parsearMonto(_comisiones.text)!;
          final bonos = parsearMonto(_bonificaciones.text)!;
          final afp = parsearMonto(_afp.text)!;
          final sfs = parsearMonto(_sfs.text)!;
          final isr = parsearMonto(_isr.text)!;
          final otrasDeducciones = parsearMonto(_otrasDeducciones.text)!;
          if (salario +
                  comisiones +
                  bonos -
                  afp -
                  sfs -
                  isr -
                  otrasDeducciones <=
              0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('El monto neto debe ser mayor que cero.'),
              ),
            );
            return;
          }
          Navigator.pop(
            context,
            _ImportesNomina(
              salarioBase: salario,
              comisiones: comisiones,
              bonificaciones: bonos,
              afp: afp,
              sfs: sfs,
              isr: isr,
              otrasDeducciones: otrasDeducciones,
            ),
          );
        },
        child: const Text('Guardar'),
      ),
    ],
  );
}

class _MovimientoDialog extends StatefulWidget {
  const _MovimientoDialog({required this.accessToken, required this.service});
  final String accessToken;
  final ContabilidadApiService service;

  @override
  State<_MovimientoDialog> createState() => _MovimientoDialogState();
}

class _MovimientoDialogState extends State<_MovimientoDialog> {
  int _tipo = 2;
  String _categoria = 'Gasto';
  DateTime _fecha = DateTime.now();
  String _forma = _formasPago.first;
  bool _usd = false;
  bool _comisiones = true;
  bool _guardando = false;
  String? _error;
  final _descripcion = TextEditingController();
  final _tercero = TextEditingController();
  final _ncf = TextEditingController();
  final _subtotal = TextEditingController();
  final _itbis = TextEditingController();
  final _propina = TextEditingController();
  final _montoUsd = TextEditingController();
  final _tasa = TextEditingController();

  @override
  void dispose() {
    for (final c in [
      _descripcion,
      _tercero,
      _ncf,
      _subtotal,
      _itbis,
      _propina,
      _montoUsd,
      _tasa,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> get _categorias =>
      _tipo == 1 ? _categoriasIngreso : _categoriasEgreso;

  Future<void> _guardar() async {
    final subtotal = parsearMonto(_subtotal.text);
    final usd = parsearMonto(_montoUsd.text);
    final tasa = parsearMonto(_tasa.text);
    if (_descripcion.text.trim().isEmpty) {
      return setState(() => _error = 'La descripción es requerida.');
    }
    if (_usd ? (usd == null || tasa == null) : subtotal == null) {
      return setState(() => _error = 'Complete los montos.');
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await widget.service.crearMovimiento(
        widget.accessToken,
        tipo: _tipo,
        categoria: _categoria,
        fecha: _fecha,
        descripcion: _descripcion.text.trim(),
        subtotal: subtotal ?? 0,
        itbis: parsearMonto(_itbis.text) ?? 0,
        propinaLey: parsearMonto(_propina.text) ?? 0,
        tercero: _tercero.text.trim(),
        ncf: _ncf.text.trim(),
        formaPago: _forma,
        moneda: _usd ? 'USD' : 'DOP',
        montoOriginal: _usd ? usd : null,
        tasaCambio: _usd ? tasa : null,
        aplicarComisiones: _comisiones,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _guardando = false;
        });
      }
    }
  }

  Widget _campo(String etiqueta, TextEditingController c) => SizedBox(
    width: 200,
    child: TextField(
      controller: c,
      decoration: InputDecoration(labelText: etiqueta, isDense: true),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nuevo movimiento'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 1, label: Text('Ingreso')),
                  ButtonSegment(value: 2, label: Text('Egreso')),
                ],
                selected: {_tipo},
                onSelectionChanged: (s) => setState(() {
                  _tipo = s.first;
                  _categoria = _categorias.keys.first;
                }),
              ),
              Text(
                'Registra un ingreso o egreso manual. Los pagos de clientes, '
                'nómina e impuestos también pueden registrarse desde sus secciones.',
                style: TextStyle(color: TC.muted, fontSize: 12),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String>(
                  initialValue: _categoria,
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    isDense: true,
                  ),
                  items: [
                    for (final e in _categorias.entries)
                      DropdownMenuItem(value: e.key, child: Text(e.value)),
                  ],
                  onChanged: (v) => setState(() => _categoria = v!),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final f = await showDatePicker(
                    context: context,
                    initialDate: _fecha,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (f != null) setState(() => _fecha = f);
                },
                icon: const Icon(Icons.event, size: 16),
                label: Text('${_fecha.day}/${_fecha.month}/${_fecha.year}'),
              ),
              SizedBox(
                width: 420,
                child: TextField(
                  controller: _descripcion,
                  decoration: const InputDecoration(
                    labelText: 'Descripción *',
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    isDense: true,
                  ),
                ),
              ),
              _campo('Cliente / proveedor', _tercero),
              _campo('NCF (opcional)', _ncf),
              SwitchListTile(
                dense: true,
                title: const Text('Pago en dólares (tasa DGII)'),
                subtitle: const Text(
                  'Introduce la tasa de cambio manualmente.',
                ),
                value: _usd,
                onChanged: (v) => setState(() => _usd = v),
              ),
              if (_usd) ...[
                _campo('Monto USD', _montoUsd),
                _campo('Tasa de cambio', _tasa),
              ] else
                _campo('Subtotal RD\$', _subtotal),
              _campo('ITBIS RD\$', _itbis),
              _campo('Propina de ley RD\$', _propina),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String>(
                  initialValue: _forma,
                  decoration: const InputDecoration(
                    labelText: 'Forma de pago',
                    isDense: true,
                  ),
                  items: [
                    for (final f in _formasPago)
                      DropdownMenuItem(value: f, child: Text(f)),
                  ],
                  onChanged: (v) => setState(() => _forma = v!),
                ),
              ),
              if (_tipo == 1 && _categoria == 'Tasacion')
                SwitchListTile(
                  dense: true,
                  title: const Text('Generar comisiones'),
                  subtitle: const Text(
                    'Calcula comisiones para los beneficiarios activos de este ingreso.',
                  ),
                  value: _comisiones,
                  onChanged: (v) => setState(() => _comisiones = v),
                ),
              if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(color: _rojo, fontSize: 12),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
