import 'package:material_ui/material_ui.dart';

import '../../../core/maps/coordenadas.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/expedientes/comparables_api_service.dart';
import '../../../data/inmuebles/inmueble_api_service.dart';
import '../../../domain/enums.dart';
import '../../../domain/expedientes/estimacion_valor.dart';
import '../../../domain/inmuebles/inmueble.dart';
import '../../expedientes/presentation/estimacion_panel.dart';
import '../../inmuebles/presentation/inmueble_form_dialog.dart';
import '../../inmuebles/presentation/inmueble_utils.dart';
import '../../inmuebles/presentation/selector_inmueble_dialog.dart';
import '../../shared/presentation/expediente_location_map.dart';

const _colorConValor = 0xFF23845C;
const _colorSinValor = 0xFFD97706;
const _colorComparable = 0xFF2563EB;

int _colorDe(Comparable c) => c.esComparable
    ? _colorComparable
    : (c.tieneValor ? _colorConValor : _colorSinValor);

/// Inmueble de referencia (sujeto) elegido desde el selector.
class _Sujeto extends StatelessWidget {
  const _Sujeto({required this.sujeto, required this.onElegir});

  final InmuebleListado? sujeto;
  final VoidCallback onElegir;

  @override
  Widget build(BuildContext context) {
    final s = sujeto;
    final areas = s == null
        ? ''
        : [
            if (s.areaConstruida != null)
              'Const. ${formatoArea(s.areaConstruida)}',
            if (s.areaTerreno != null) 'Terreno ${formatoArea(s.areaTerreno)}',
          ].join(' · ');
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilledButton.icon(
          onPressed: onElegir,
          icon: const Icon(Icons.home_work_outlined, size: 16),
          label: Text(s == null ? 'Elegir inmueble' : 'Cambiar inmueble'),
        ),
        if (s != null)
          Text(
            '${s.titulo} · ${s.tipo.label}${areas.isEmpty ? '' : ' · $areas'}',
            style: TextStyle(
              color: TC.text,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.titulo, required this.children});
  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: TC.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: TC.border),
    ),
    child: Material(
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: TextStyle(
              color: TC.text,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    ),
  );
}

Widget _encabezado(String titulo, String subtitulo) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(
      titulo,
      style: TextStyle(
        color: TC.text,
        fontSize: 22,
        fontWeight: FontWeight.w800,
      ),
    ),
    const SizedBox(height: 4),
    Text(subtitulo, style: TextStyle(color: TC.muted, fontSize: 12)),
    const SizedBox(height: 16),
  ],
);

Widget _textoError(String texto) => Padding(
  padding: const EdgeInsets.only(top: 8),
  child: Text(
    texto,
    style: const TextStyle(color: Color(0xFFB42318), fontSize: 11),
  ),
);

/// Sección «Comparables» del menú: búsqueda de referencias de mercado
/// alrededor de un inmueble, sin necesidad de un expediente.
class ComparablesPage extends StatefulWidget {
  const ComparablesPage({
    super.key,
    required this.accessToken,
    this.service,
    this.inmuebleService,
  });

  final String accessToken;
  final ComparablesApiService? service;
  final InmuebleApiService? inmuebleService;

  @override
  State<ComparablesPage> createState() => _ComparablesPageState();
}

class _ComparablesPageState extends State<ComparablesPage> {
  late final _service = widget.service ?? ComparablesApiService();
  late final _inmuebleService = widget.inmuebleService ?? InmuebleApiService();
  final _radio = TextEditingController(text: '5');
  final _construidaMin = TextEditingController();
  final _construidaMax = TextEditingController();
  final _terrenoMin = TextEditingController();
  final _terrenoMax = TextEditingController();
  String _tipo = 'todos';
  bool _soloComparables = false;
  InmuebleListado? _sujeto;
  ComparablesResultado? _resultado;
  CoordenadasGeo? _centro;
  String? _error;
  bool _loading = false;
  int _version = 0;

  @override
  void dispose() {
    for (final c in [
      _radio,
      _construidaMin,
      _construidaMax,
      _terrenoMin,
      _terrenoMax,
    ]) {
      c.dispose();
    }
    if (widget.service == null) _service.close();
    if (widget.inmuebleService == null) _inmuebleService.close();
    super.dispose();
  }

  Future<void> _elegir() async {
    final elegido = await seleccionarInmueble(
      context,
      accessToken: widget.accessToken,
      service: _inmuebleService,
    );
    if (elegido == null || !mounted) return;
    setState(() {
      _sujeto = elegido;
      _tipo = elegido.tipo.value.toString();
      _resultado = null;
      _error = elegido.tieneUbicacion
          ? null
          : 'Este inmueble no tiene ubicación confirmada.';
      _centro = elegido.tieneUbicacion
          ? CoordenadasGeo(
              latitud: elegido.latitud!,
              longitud: elegido.longitud!,
            )
          : null;
    });
    if (elegido.tieneUbicacion) _buscar();
  }

  Future<void> _nuevoComparable() async {
    final creado = await mostrarFormularioInmueble(
      context,
      accessToken: widget.accessToken,
      service: _inmuebleService,
      comparable: true,
    );
    if (creado != null && mounted && _sujeto?.tieneUbicacion == true) {
      _buscar();
    }
  }

  double? _numero(TextEditingController c) {
    final texto = c.text.trim().replaceAll(',', '.');
    if (texto.isEmpty) return null;
    final v = double.tryParse(texto);
    if (v == null || !v.isFinite || v < 0) {
      throw const ComparablesException(
        'Introduce áreas válidas y no negativas.',
      );
    }
    return v;
  }

  Future<void> _buscar() async {
    final sujeto = _sujeto;
    if (sujeto == null || !sujeto.tieneUbicacion) return;
    final version = ++_version;
    setState(() {
      _loading = true;
      _error = null;
      _resultado = null;
    });
    try {
      final radio = double.tryParse(_radio.text.trim().replaceAll(',', '.'));
      if (radio == null || !radio.isFinite || radio < 0.1 || radio > 100) {
        throw const ComparablesException(
          'El radio debe estar entre 0.1 y 100 km.',
        );
      }
      final resultado = await _service.buscar(
        token: widget.accessToken,
        latitud: sujeto.latitud,
        longitud: sujeto.longitud,
        excluirInmuebleId: sujeto.id,
        radioKm: radio,
        tipo: _tipo == 'todos'
            ? null
            : TipoInmueble.fromValue(int.parse(_tipo)),
        areaConstruidaMin: _numero(_construidaMin),
        areaConstruidaMax: _numero(_construidaMax),
        areaTerrenoMin: _numero(_terrenoMin),
        areaTerrenoMax: _numero(_terrenoMax),
        soloComparables: _soloComparables,
      );
      if (!mounted || version != _version) return;
      setState(() {
        _resultado = resultado;
        _centro = CoordenadasGeo(
          latitud: sujeto.latitud!,
          longitud: sujeto.longitud!,
        );
      });
    } on ComparablesException catch (e) {
      if (mounted && version == _version) setState(() => _error = e.message);
    } catch (_) {
      if (mounted && version == _version) {
        setState(() => _error = 'No se pudieron consultar los comparables.');
      }
    } finally {
      if (mounted && version == _version) setState(() => _loading = false);
    }
  }

  Widget _input(TextEditingController c, String label, {double width = 155}) =>
      SizedBox(
        width: width,
        child: TextField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: label),
        ),
      );

  Widget _stat(String label, double? value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: TextStyle(color: TC.muted, fontSize: 10)),
      Text(
        value == null ? 'Sin datos' : formatoDop(value),
        style: TextStyle(
          color: TC.text,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );

  Widget _leyenda(int color, String texto) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 10, color: Color(color)),
      const SizedBox(width: 4),
      Text(texto, style: TextStyle(color: TC.muted, fontSize: 10)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final items = _resultado?.items ?? const <Comparable>[];
    final puntos = [
      for (final c in items)
        PuntoMapa(
          id: 'comparable-${c.inmuebleId}',
          latitud: c.latitud,
          longitud: c.longitud,
          titulo:
              '${c.tipo.label} · ${c.titulo} · ${c.tieneValor ? formatoDop(c.valorDop) : 'Sin tasación'}'
              '${c.esComparable ? ' · Comparable' : ''}',
          color: _colorDe(c),
        ),
    ];
    final centro = _centro;
    final mapKey =
        '${centro?.latitud}|${centro?.longitud}|${puntos.map((p) => '${p.id}:${p.titulo}').join('|')}';
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _encabezado(
            'Comparables',
            'Referencias de mercado cercanas a un inmueble, incluidos los comparables registrados.',
          ),
          _Tarjeta(
            titulo: 'Buscar comparables',
            children: [
              _Sujeto(sujeto: _sujeto, onElegir: _elegir),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _input(_radio, 'Radio (km)', width: 120),
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey(_tipo),
                      isExpanded: true,
                      initialValue: _tipo,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de inmueble',
                      ),
                      items: [
                        const DropdownMenuItem(
                          value: 'todos',
                          child: Text('Todos'),
                        ),
                        for (final t in TipoInmueble.values)
                          DropdownMenuItem(
                            value: t.value.toString(),
                            child: Text(
                              t.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) => setState(() => _tipo = v ?? 'todos'),
                    ),
                  ),
                  _input(_construidaMin, 'Construcción mín. m²'),
                  _input(_construidaMax, 'Construcción máx. m²'),
                  _input(_terrenoMin, 'Terreno mín. m²'),
                  _input(_terrenoMax, 'Terreno máx. m²'),
                  FilledButton(
                    onPressed: _loading || _centro == null ? null : _buscar,
                    child: Text(_loading ? 'Buscando...' : 'Buscar'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _nuevoComparable,
                    icon: const Icon(Icons.add_location_alt_outlined, size: 16),
                    label: const Text('Nuevo comparable'),
                  ),
                ],
              ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _soloComparables,
                onChanged: (v) => setState(() => _soloComparables = v == true),
                title: Text(
                  'Solo comparables registrados (ficticios, sin tasación propia)',
                  style: TextStyle(color: TC.text, fontSize: 12),
                ),
              ),
              if (_sujeto == null)
                Text(
                  'Elige un inmueble para buscar comparables a su alrededor.',
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
              if (_error != null) _textoError(_error!),
              if (_resultado != null) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 28,
                  runSpacing: 8,
                  children: [
                    _stat('Promedio', _resultado!.promedio),
                    _stat('Máximo', _resultado!.maximo),
                    _stat('Mínimo', _resultado!.minimo),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  items.isEmpty
                      ? 'No se encontraron inmuebles con estos filtros.'
                      : '${items.length} inmuebles encontrados · ${_resultado!.conValor} con valor',
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
                if (items.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 16,
                    children: [
                      _leyenda(_colorComparable, 'Comparable registrado'),
                      _leyenda(_colorConValor, 'Con tasación'),
                      _leyenda(_colorSinValor, 'Sin tasación'),
                    ],
                  ),
                ],
              ],
            ],
          ),
          const SizedBox(height: 12),
          _Tarjeta(
            titulo: 'Mapa',
            children: [
              ExpedienteLocationMap(
                key: ValueKey(mapKey),
                coordenadas: centro == null
                    ? null
                    : '${centro.latitud} ${centro.longitud}',
                address: '',
                selectable: false,
                points: puntos,
                height: 380,
                zoom: 12.5,
              ),
              for (final c in items)
                ListTile(
                  leading: Icon(Icons.location_on, color: Color(_colorDe(c))),
                  title: Text(
                    c.esComparable ? '${c.titulo} · Comparable' : c.titulo,
                  ),
                  subtitle: Text(
                    '${c.tipo.label} · ${c.direccion}, ${c.ciudad} · ${c.distanciaKm.toStringAsFixed(2)} km'
                    '${c.areaConstruida == null ? '' : ' · Const. ${formatoArea(c.areaConstruida)}'}'
                    '${c.areaTerreno == null ? '' : ' · Terreno ${formatoArea(c.areaTerreno)}'}'
                    '${c.fuenteReferencia == null ? '' : ' · ${c.fuenteReferencia}'}',
                  ),
                  trailing: Text(
                    c.tieneValor ? formatoDop(c.valorDop) : 'Sin tasación',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: c.tieneValor ? TC.text : TC.muted,
                    ),
                  ),
                  onTap: () => setState(
                    () => _centro = CoordenadasGeo(
                      latitud: c.latitud,
                      longitud: c.longitud,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Sección «Valoración» del menú: estimación del valor de un inmueble a
/// partir de comparables cercanos, sin necesidad de un expediente.
class ValoracionPage extends StatefulWidget {
  const ValoracionPage({
    super.key,
    required this.accessToken,
    this.service,
    this.inmuebleService,
  });

  final String accessToken;
  final ComparablesApiService? service;
  final InmuebleApiService? inmuebleService;

  @override
  State<ValoracionPage> createState() => _ValoracionPageState();
}

class _ValoracionPageState extends State<ValoracionPage> {
  late final _inmuebleService = widget.inmuebleService ?? InmuebleApiService();
  InmuebleListado? _sujeto;

  @override
  void dispose() {
    if (widget.inmuebleService == null) _inmuebleService.close();
    super.dispose();
  }

  Future<void> _elegir() async {
    final elegido = await seleccionarInmueble(
      context,
      accessToken: widget.accessToken,
      service: _inmuebleService,
    );
    if (elegido != null && mounted) setState(() => _sujeto = elegido);
  }

  @override
  Widget build(BuildContext context) {
    final s = _sujeto;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _encabezado(
            'Valoración',
            'Estima el valor de un inmueble con el valor por m² de comparables cercanos.',
          ),
          _Tarjeta(
            titulo: 'Inmueble a valorar',
            children: [
              _Sujeto(sujeto: s, onElegir: _elegir),
              if (s != null && !s.tieneUbicacion)
                _textoError('Este inmueble no tiene ubicación confirmada.'),
              const SizedBox(height: 16),
              EstimacionPanel(
                token: widget.accessToken,
                tipo: s?.tipo ?? TipoInmueble.casa,
                areaSujeto: s == null
                    ? 0
                    : areaBaseValoracion(
                        s.tipo,
                        areaConstruida: s.areaConstruida ?? 0,
                        areaTerreno: s.areaTerreno ?? 0,
                      ),
                latitud: s != null && s.tieneUbicacion ? s.latitud : null,
                longitud: s != null && s.tieneUbicacion ? s.longitud : null,
                excluirInmuebleId: s?.id,
                service: widget.service,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
