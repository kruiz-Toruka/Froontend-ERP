import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import '../../../core/maps/coordenadas.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/expedientes/comparables_api_service.dart';
import '../../../domain/enums.dart';
import '../../../domain/expedientes/expediente_detalle.dart';
import '../../../domain/expedientes/estimacion_valor.dart';
import 'estimacion_panel.dart';
import '../../../data/inmuebles/inmueble_api_service.dart';
import '../../inmuebles/presentation/inmueble_form_dialog.dart';
import '../../shared/presentation/expediente_location_map.dart';
import '../../inmuebles/presentation/inmueble_utils.dart';

const _colorConValor = 0xFF23845C;
const _colorSinValor = 0xFFD97706;
const _colorComparable = 0xFF2563EB;

String _fecha(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

class ValoracionTab extends StatefulWidget {
  const ValoracionTab({
    super.key,
    required this.detail,
    required this.token,
    required this.onSaved,
    this.service,
  });
  final ExpedienteDetalle detail;
  final String token;
  final VoidCallback onSaved;
  final ComparablesApiService? service;

  @override
  State<ValoracionTab> createState() => _ValoracionTabState();
}

class _ValoracionTabState extends State<ValoracionTab> {
  late final _service = widget.service ?? ComparablesApiService();
  late final _valor = TextEditingController(
    text: widget.detail.valorTasacionDop?.toStringAsFixed(2) ?? '',
  );
  late DateTime _fechaTasacion = widget.detail.fechaTasacion ?? DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void didUpdateWidget(ValoracionTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.detail.id != widget.detail.id ||
        oldWidget.detail.valorTasacionDop != widget.detail.valorTasacionDop ||
        oldWidget.detail.fechaTasacion != widget.detail.fechaTasacion) {
      _valor.text = widget.detail.valorTasacionDop?.toStringAsFixed(2) ?? '';
      _fechaTasacion = widget.detail.fechaTasacion ?? DateTime.now();
    }
  }

  @override
  void dispose() {
    _valor.dispose();
    if (widget.service == null) _service.close();
    super.dispose();
  }

  Future<void> _seleccionarFecha() async {
    final now = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaTasacion.isAfter(now) ? now : _fechaTasacion,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (fecha != null && mounted) setState(() => _fechaTasacion = fecha);
  }

  Future<void> _guardar() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.registrar(
        token: widget.token,
        expedienteId: widget.detail.id,
        valorDop: _valor.text.trim().replaceAll(',', '.'),
        fechaTasacion: _fecha(_fechaTasacion),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Valoración registrada y enviada a revisión.'),
        ),
      );
      widget.onSaved();
    } on ComparablesException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on TimeoutException {
      if (mounted) {
        setState(() => _error = 'La solicitud agotó el tiempo de espera.');
      }
    } on http.ClientException {
      if (mounted) {
        setState(() => _error = 'No se pudo conectar con el servidor.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _enviarARevision() async {
    final valorRegistrado = widget.detail.valorTasacionDop;
    final fechaRegistrada = widget.detail.fechaTasacion;
    if (valorRegistrado == null || fechaRegistrada == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await _service.registrar(
        token: widget.token,
        expedienteId: widget.detail.id,
        valorDop: valorRegistrado.toStringAsFixed(2),
        fechaTasacion: _fecha(fechaRegistrada),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Valoración enviada a revisión.')),
      );
      widget.onSaved();
    } on ComparablesException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on TimeoutException {
      if (mounted) {
        setState(() => _error = 'La solicitud agotó el tiempo de espera.');
      }
    } on http.ClientException {
      if (mounted) {
        setState(() => _error = 'No se pudo conectar con el servidor.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editable = widget.detail.permisos.puedeRegistrarTasacion;
    final puedeEnviarARevision =
        widget.detail.permisos.puedeEnviarARevision &&
        widget.detail.valorTasacionDop != null &&
        widget.detail.fechaTasacion != null;
    return _Card(
      title: 'Valoración',
      children: [
        Text(
          'Registra una sola valoración final en DOP. Al guardarla se bloquea y '
          'el expediente pasa a revisión.',
          style: TextStyle(color: TC.muted, fontSize: 11),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 220,
              child: TextField(
                controller: _valor,
                enabled: editable && !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Valor final (DOP)',
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: editable && !_saving ? _seleccionarFecha : null,
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text(
                !editable && widget.detail.fechaTasacion == null
                    ? 'Sin fecha'
                    : 'Fecha: ${_fecha(_fechaTasacion)}',
              ),
            ),
            if (editable)
              FilledButton(
                onPressed: _saving ? null : _guardar,
                child: Text(_saving ? 'Guardando...' : 'Guardar tasación'),
              ),
            if (puedeEnviarARevision)
              FilledButton(
                onPressed: _saving ? null : _enviarARevision,
                child: Text(
                  _saving ? 'Enviando...' : 'Enviar valoración a revisión',
                ),
              ),
          ],
        ),
        if (widget.detail.valorTasacionDop != null && !editable)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              puedeEnviarARevision
                  ? 'Valoración registrada y bloqueada; falta completar el traspaso a revisión.'
                  : 'Valoración registrada y bloqueada.',
              style: TextStyle(color: TC.muted, fontSize: 10),
            ),
          ),
        if (!editable && widget.detail.valorTasacionDop == null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Solo el tasador asignado o un usuario con acceso global puede registrar el valor.',
              style: TextStyle(color: TC.muted, fontSize: 10),
            ),
          ),
        if (_error != null) _ErrorText(_error!),
        const SizedBox(height: 18),
        EstimacionPanel(
          token: widget.token,
          expedienteId: widget.detail.id,
          tipo: widget.detail.inmueble.tipoInmueble,
          areaSujeto: areaBaseValoracion(
            widget.detail.inmueble.tipoInmueble,
            areaConstruida: widget.detail.inmueble.areaConstruida,
            areaTerreno: widget.detail.inmueble.areaTerreno,
          ),
          service: widget.service,
          onUsar: editable
              ? (v) => setState(() => _valor.text = v.toStringAsFixed(2))
              : null,
        ),
      ],
    );
  }
}

class ComparablesTab extends StatefulWidget {
  const ComparablesTab({
    super.key,
    required this.detail,
    required this.token,
    this.service,
    this.inmuebleService,
  });
  final ExpedienteDetalle detail;
  final String token;
  final ComparablesApiService? service;
  final InmuebleApiService? inmuebleService;

  @override
  State<ComparablesTab> createState() => _ComparablesTabState();
}

int _colorDe(Comparable c) => c.esComparable
    ? _colorComparable
    : (c.tieneValor ? _colorConValor : _colorSinValor);

class _ComparablesTabState extends State<ComparablesTab> {
  late final _service = widget.service ?? ComparablesApiService();
  late final _inmuebleService = widget.inmuebleService ?? InmuebleApiService();
  bool _soloComparables = false;
  final _radio = TextEditingController(text: '5');
  final _construidaMin = TextEditingController();
  final _construidaMax = TextEditingController();
  final _terrenoMin = TextEditingController();
  final _terrenoMax = TextEditingController();
  final _designacion = TextEditingController();
  late String _tipo = widget.detail.inmueble.tipoInmueble.value.toString();
  ComparablesResultado? _resultado;
  BusquedaCatastral? _catastral;
  CoordenadasGeo? _centroMapa;
  String? _error;
  String? _errorCatastral;
  bool _loading = false;
  bool _buscandoCatastral = false;
  int _requestVersion = 0;
  int _catastralVersion = 0;

  CoordenadasGeo? get _coordenadas {
    final inmueble = widget.detail.inmueble;
    if (inmueble.latitud != null && inmueble.longitud != null) {
      return CoordenadasGeo.parse('${inmueble.latitud} ${inmueble.longitud}');
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _centroMapa = _coordenadas;
    if (_coordenadas != null) _buscar();
  }

  @override
  void didUpdateWidget(ComparablesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.detail.id != widget.detail.id ||
        oldWidget.detail.inmueble.latitud != widget.detail.inmueble.latitud ||
        oldWidget.detail.inmueble.longitud != widget.detail.inmueble.longitud ||
        oldWidget.detail.inmueble.coordenadas !=
            widget.detail.inmueble.coordenadas) {
      _centroMapa = _coordenadas;
      _resultado = null;
      _error = null;
      _loading = false;
      _requestVersion++;
      if (_coordenadas != null) _buscar();
    }
  }

  @override
  void dispose() {
    _radio.dispose();
    _construidaMin.dispose();
    _construidaMax.dispose();
    _terrenoMin.dispose();
    _terrenoMax.dispose();
    _designacion.dispose();
    if (widget.service == null) _service.close();
    if (widget.inmuebleService == null) _inmuebleService.close();
    super.dispose();
  }

  Future<void> _nuevoComparable() async {
    final creado = await mostrarFormularioInmueble(
      context,
      accessToken: widget.token,
      service: _inmuebleService,
      comparable: true,
    );
    if (creado != null && mounted && _coordenadas != null) _buscar();
  }

  double? _numeroOpcional(TextEditingController controller) {
    final input = controller.text.trim().replaceAll(',', '.');
    if (input.isEmpty) return null;
    final value = double.tryParse(input);
    if (value == null || !value.isFinite || value < 0) {
      throw const ComparablesException(
        'Introduce áreas válidas y no negativas.',
      );
    }
    return value;
  }

  Future<void> _buscar() async {
    final request = ++_requestVersion;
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
        token: widget.token,
        expedienteId: widget.detail.id,
        radioKm: radio,
        tipo: _tipo == 'todos'
            ? null
            : TipoInmueble.fromValue(int.parse(_tipo)),
        areaConstruidaMin: _numeroOpcional(_construidaMin),
        areaConstruidaMax: _numeroOpcional(_construidaMax),
        areaTerrenoMin: _numeroOpcional(_terrenoMin),
        areaTerrenoMax: _numeroOpcional(_terrenoMax),
        soloComparables: _soloComparables,
      );
      if (!mounted || request != _requestVersion) return;
      setState(() {
        _resultado = resultado;
        _centroMapa = _coordenadas;
      });
    } on ComparablesException catch (error) {
      if (mounted && request == _requestVersion) {
        setState(() => _error = error.message);
      }
    } catch (_) {
      if (mounted && request == _requestVersion) {
        setState(() => _error = 'No se pudieron consultar los comparables.');
      }
    } finally {
      if (mounted && request == _requestVersion) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _buscarCatastral() async {
    final request = ++_catastralVersion;
    setState(() {
      _buscandoCatastral = true;
      _errorCatastral = null;
      _catastral = null;
    });
    try {
      final designacion = _designacion.text.trim();
      if (!RegExp(r'^\d{12}$').hasMatch(designacion)) {
        throw const ComparablesException('Introduce exactamente 12 dígitos.');
      }
      final result = await _service.buscarCatastral(widget.token, designacion);
      if (mounted && request == _catastralVersion) {
        setState(() => _catastral = result);
      }
    } on ComparablesException catch (error) {
      if (mounted && request == _catastralVersion) {
        setState(() => _errorCatastral = error.message);
      }
    } catch (_) {
      if (mounted && request == _catastralVersion) {
        setState(
          () => _errorCatastral = 'No se pudo consultar la designación.',
        );
      }
    } finally {
      if (mounted && request == _catastralVersion) {
        setState(() => _buscandoCatastral = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final puntos = <PuntoMapa>[
      for (final item in _resultado?.items ?? <Comparable>[])
        PuntoMapa(
          id: 'comparable-${item.inmuebleId}',
          latitud: item.latitud,
          longitud: item.longitud,
          titulo:
              '${item.tipo.label} · ${item.titulo} · ${item.tieneValor ? formatoDop(item.valorDop) : 'Sin tasación'}'
              '${item.esComparable ? ' · Comparable' : ''}'
              '${item.areaConstruida == null ? '' : ' · ${formatoArea(item.areaConstruida)}'}',
          color: _colorDe(item),
        ),
      for (final item in _catastral?.items ?? <ResultadoCatastral>[])
        if (item.latitud != null && item.longitud != null)
          PuntoMapa(
            id: 'catastral-${item.id}',
            latitud: item.latitud!,
            longitud: item.longitud!,
            titulo: '${item.titulo} · ${item.designacion}',
          ),
    ];
    final center = _centroMapa;
    final mapKey =
        '${center?.latitud}|${center?.longitud}|${puntos.map((p) => '${p.id}:${p.latitud}:${p.longitud}:${p.titulo}').join('|')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Card(
          title: 'Buscar tasaciones',
          children: [
            Text(
              'Inmuebles registrados en Toruka dentro del radio. El valor sale de su tasación entregada más reciente.',
              style: TextStyle(color: TC.muted, fontSize: 11),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _input(_radio, 'Radio (km)', width: 120),
                SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<String>(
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
                      for (final tipo in TipoInmueble.values)
                        DropdownMenuItem(
                          value: tipo.value.toString(),
                          child: Text(
                            tipo.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _tipo = value ?? 'todos'),
                  ),
                ),
                _input(_construidaMin, 'Construcción mín. m²'),
                _input(_construidaMax, 'Construcción máx. m²'),
                _input(_terrenoMin, 'Terreno mín. m²'),
                _input(_terrenoMax, 'Terreno máx. m²'),
                FilledButton(
                  onPressed: _loading || _coordenadas == null ? null : _buscar,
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
            if (_coordenadas == null)
              _ErrorText(
                'Confirma la ubicación del inmueble antes de buscar comparables.',
              ),
            if (_error != null) _ErrorText(_error!),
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
                _resultado!.items.isEmpty
                    ? 'No se encontraron inmuebles con estos filtros.'
                    : '${_resultado!.items.length} inmuebles encontrados · ${_resultado!.conValor} con tasación',
                style: TextStyle(color: TC.muted, fontSize: 11),
              ),
              if (_resultado!.items.isNotEmpty) ...[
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
        _Card(
          title: 'Localizador de inmuebles',
          children: [
            Text(
              'Busca en los inmuebles registrados en Toruka; no es una consulta al catastro oficial.',
              style: TextStyle(color: TC.muted, fontSize: 11),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: 240,
                  child: TextField(
                    controller: _designacion,
                    keyboardType: TextInputType.number,
                    maxLength: 12,
                    decoration: const InputDecoration(
                      labelText: 'Designación posicional (12 dígitos)',
                    ),
                  ),
                ),
                FilledButton(
                  onPressed: _buscandoCatastral ? null : _buscarCatastral,
                  child: Text(_buscandoCatastral ? 'Buscando...' : 'Buscar'),
                ),
              ],
            ),
            if (_errorCatastral != null) _ErrorText(_errorCatastral!),
            if (_catastral != null && _catastral!.items.isEmpty)
              const Text(
                'No se encontraron inmuebles registrados con esa designación.',
              ),
            if (_catastral?.hayMas == true)
              const Text('Se muestran los primeros 100 inmuebles.'),
            for (final item in _catastral?.items ?? <ResultadoCatastral>[])
              ListTile(
                title: Text(item.titulo),
                subtitle: Text(
                  '${item.designacion} · ${item.direccion}, ${item.ciudad}',
                ),
                trailing: Text(
                  item.latitud == null || item.longitud == null
                      ? 'Sin coordenadas'
                      : 'Ver en mapa',
                ),
                onTap: item.latitud == null || item.longitud == null
                    ? null
                    : () => setState(
                        () => _centroMapa = CoordenadasGeo(
                          latitud: item.latitud!,
                          longitud: item.longitud!,
                        ),
                      ),
              ),
            const SizedBox(height: 12),
            ExpedienteLocationMap(
              key: ValueKey(mapKey),
              coordenadas: center == null
                  ? null
                  : '${center.latitud} ${center.longitud}',
              address: '',
              selectable: false,
              points: puntos,
              height: 360,
              zoom: 12.5,
            ),
            for (final item in _resultado?.items ?? <Comparable>[])
              ListTile(
                leading: Icon(Icons.location_on, color: Color(_colorDe(item))),
                title: Text(
                  item.esComparable
                      ? '${item.titulo} · Comparable'
                      : item.titulo,
                ),
                subtitle: Text(
                  '${item.tipo.label} · ${item.direccion}, ${item.ciudad} · ${item.distanciaKm.toStringAsFixed(2)} km'
                  '${item.areaConstruida == null ? '' : ' · Const. ${formatoArea(item.areaConstruida)}'}'
                  '${item.areaTerreno == null ? '' : ' · Terreno ${formatoArea(item.areaTerreno)}'}'
                  '${item.fechaTasacion == null ? '' : ' · Tasado ${_fecha(item.fechaTasacion!)}'}',
                ),
                trailing: Text(
                  item.tieneValor ? formatoDop(item.valorDop) : 'Sin tasación',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: item.tieneValor ? TC.text : TC.muted,
                  ),
                ),
                onTap: () => setState(
                  () => _centroMapa = CoordenadasGeo(
                    latitud: item.latitud,
                    longitud: item.longitud,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _leyenda(int color, String texto) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, size: 10, color: Color(color)),
      const SizedBox(width: 4),
      Text(texto, style: TextStyle(color: TC.muted, fontSize: 10)),
    ],
  );

  Widget _input(
    TextEditingController controller,
    String label, {
    double width = 155,
  }) => SizedBox(
    width: width,
    child: TextField(
      controller: controller,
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
        value == null ? 'Sin datos' : 'DOP ${value.toStringAsFixed(2)}',
        style: TextStyle(
          color: TC.text,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children});
  final String title;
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
            title,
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

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      message,
      style: const TextStyle(color: Color(0xFFB42318), fontSize: 11),
    ),
  );
}
