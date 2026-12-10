import 'package:material_ui/material_ui.dart';

import '../../../core/maps/coordenadas.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/inmuebles/inmueble_api_service.dart';
import '../../../domain/clientes/cliente.dart';
import '../../../domain/enums.dart';
import '../../../domain/inmuebles/inmueble.dart';
import '../../shared/presentation/expediente_location_map.dart';
import 'inmueble_utils.dart';

/// Abre el formulario para crear (sin [existente]) o editar un inmueble.
/// Devuelve el inmueble guardado, o null si se cancela.
Future<InmuebleDetalle?> mostrarFormularioInmueble(
  BuildContext context, {
  required String accessToken,
  required InmuebleApiService service,
  InmuebleDetalle? existente,
  bool comparable = false,
}) => showDialog<InmuebleDetalle>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _FormularioInmueble(
    accessToken: accessToken,
    service: service,
    existente: existente,
    comparable: comparable,
  ),
);

class _FormularioInmueble extends StatefulWidget {
  const _FormularioInmueble({
    required this.accessToken,
    required this.service,
    this.existente,
    this.comparable = false,
  });

  final String accessToken;
  final InmuebleApiService service;
  final InmuebleDetalle? existente;
  final bool comparable;

  @override
  State<_FormularioInmueble> createState() => _FormularioInmuebleState();
}

class _FormularioInmuebleState extends State<_FormularioInmueble> {
  final _formKey = GlobalKey<FormState>();
  late TipoInmueble _tipo;
  late final TextEditingController _titulo;
  late final TextEditingController _direccion;
  late final TextEditingController _sector;
  late final TextEditingController _ciudad;
  late final TextEditingController _provincia;
  late final TextEditingController _uso;
  late final TextEditingController _areaTerreno;
  late final TextEditingController _areaConstruida;
  late final TextEditingController _anio;
  late final Map<String, TextEditingController> _campos;
  late final TextEditingController _valorRef;
  late final TextEditingController _fechaRef;
  late final TextEditingController _fuenteRef;
  late bool _esComparable;
  ClienteResumen? _cliente;
  UbicacionSeleccionada? _ubicacion;
  bool _guardando = false;
  bool _mostrarClienteError = false;
  String? _error;

  bool get _edicion => widget.existente != null;

  static String _num(double? v) => v == null
      ? ''
      : (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString());

  @override
  void initState() {
    super.initState();
    final e = widget.existente;
    _tipo = e?.tipo ?? TipoInmueble.casa;
    _titulo = TextEditingController(text: e?.titulo);
    _direccion = TextEditingController(text: e?.direccion);
    _sector = TextEditingController(text: e?.sector);
    _ciudad = TextEditingController(text: e?.ciudad);
    _provincia = TextEditingController(text: e?.provincia);
    _uso = TextEditingController(text: e?.usoActual ?? 'Residencial');
    _areaTerreno = TextEditingController(text: _num(e?.areaTerreno));
    _areaConstruida = TextEditingController(text: _num(e?.areaConstruida));
    _anio = TextEditingController(text: e?.anioConstruccion?.toString());
    _esComparable = e?.esComparable ?? widget.comparable;
    _valorRef = TextEditingController(text: _num(e?.valorReferenciaDop));
    _fechaRef = TextEditingController(
      text:
          e?.fechaReferencia ??
          DateTime.now().toIso8601String().substring(0, 10),
    );
    _fuenteRef = TextEditingController(text: e?.fuenteReferencia);
    _campos = {
      for (final key in InmuebleDetalle.camposTexto.keys)
        key: TextEditingController(text: e?.campos[key]),
    };
  }

  @override
  void dispose() {
    for (final c in [
      _titulo,
      _direccion,
      _sector,
      _ciudad,
      _provincia,
      _uso,
      _areaTerreno,
      _areaConstruida,
      _anio,
      _valorRef,
      _fechaRef,
      _fuenteRef,
      ..._campos.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _alSeleccionarEnMapa(UbicacionSeleccionada u) {
    void rellenar(TextEditingController c, String? valor) {
      if (c.text.trim().isEmpty && valor != null && valor.trim().isNotEmpty) {
        c.text = valor.trim();
      }
    }

    setState(() {
      _ubicacion = u;
      rellenar(_direccion, u.direccion ?? u.direccionGoogle);
      rellenar(_sector, u.sector);
      rellenar(_ciudad, u.ciudad);
      rellenar(_provincia, u.provincia);
    });
  }

  Future<void> _elegirCliente() async {
    final cliente = await seleccionarCliente(
      context,
      accessToken: widget.accessToken,
    );
    if (cliente != null) {
      setState(() {
        _cliente = cliente;
        _mostrarClienteError = false;
      });
    }
  }

  double? _decimal(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', ''));

  String? _requerido(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Obligatorio' : null;

  String? _numeroOpcional(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = double.tryParse(v.trim().replaceAll(',', ''));
    return n == null || n < 0 ? 'Número inválido' : null;
  }

  Future<void> _guardar() async {
    final valido = _formKey.currentState!.validate();
    if (!_edicion && !_esComparable && _cliente == null) {
      setState(() => _mostrarClienteError = true);
      return;
    }
    if (!valido) return;

    String? texto(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    final datos = GuardarInmueble(
      clienteId: _edicion || _esComparable ? null : _cliente!.id,
      esComparable: _esComparable,
      valorReferenciaDop: _esComparable ? _decimal(_valorRef) : null,
      fechaReferencia: _esComparable ? texto(_fechaRef) : null,
      fuenteReferencia: _esComparable ? texto(_fuenteRef) : null,
      tipo: _tipo,
      titulo: _titulo.text.trim(),
      direccion: _direccion.text.trim(),
      sector: texto(_sector),
      ciudad: _ciudad.text.trim(),
      provincia: _provincia.text.trim(),
      usoActual: _uso.text.trim(),
      areaTerreno: _decimal(_areaTerreno),
      areaConstruida: _decimal(_areaConstruida),
      anioConstruccion: int.tryParse(_anio.text.trim()),
      campos: {
        for (final entry in _campos.entries)
          if (entry.value.text.trim().isNotEmpty)
            entry.key: entry.value.text.trim(),
      },
      ubicacion: _ubicacion?.toJson(),
    );

    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      final guardado = _edicion
          ? await widget.service.actualizar(
              widget.accessToken,
              widget.existente!.id,
              datos,
            )
          : await widget.service.crear(widget.accessToken, datos);
      if (mounted) Navigator.pop(context, guardado);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _error = error is InmuebleApiException
            ? error.message
            : 'No se pudo guardar el inmueble.';
      });
    }
  }

  InputDecoration _dec(
    String label, {
    bool obligatorio = false,
    String? hint,
  }) => InputDecoration(
    labelText: obligatorio ? '$label *' : label,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    labelStyle: TextStyle(color: TC.muted, fontSize: 14),
    hintText: hint,
    hintStyle: TextStyle(color: TC.soft, fontSize: 12),
    isDense: true,
    filled: true,
    fillColor: TC.surfaceAlt,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: TC.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: TC.border),
    ),
  );

  Widget _campo(
    String label,
    TextEditingController controller, {
    String? Function(String?)? validator,
    TextInputType? teclado,
    int? maxLength,
    bool obligatorio = false,
    String? hint,
  }) => TextFormField(
    controller: controller,
    validator: validator,
    keyboardType: teclado,
    maxLength: maxLength,
    style: TextStyle(color: TC.text, fontSize: 13),
    decoration: _dec(label, obligatorio: obligatorio, hint: hint)
        .copyWith(counterText: ''),
  );

  Widget _fila(List<Widget> hijos) => LayoutBuilder(
    builder: (context, c) {
      if (c.maxWidth < 520) {
        return Column(
          children: [
            for (final h in hijos)
              Padding(padding: const EdgeInsets.only(bottom: 10), child: h),
          ],
        );
      }
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < hijos.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: hijos[i]),
            ],
          ],
        ),
      );
    },
  );

  Widget _titulo2(String texto) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 8),
    child: Text(
      texto,
      style: TextStyle(
        color: TC.text,
        fontSize: 13,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final e = widget.existente;
    final coordenadas = _ubicacion != null
        ? '${_ubicacion!.latitud}, ${_ubicacion!.longitud}'
        : e?.coordenadas;
    return AlertDialog(
      backgroundColor: TC.surface,
      title: Text(
        _edicion
            ? (_esComparable ? 'Editar comparable' : 'Editar inmueble')
            : (_esComparable ? 'Nuevo comparable' : 'Nuevo inmueble'),
        style: TextStyle(color: TC.text, fontSize: 17),
      ),
      content: SizedBox(
        width: 760,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Los campos marcados con * son obligatorios.',
                  style: TextStyle(color: TC.muted, fontSize: 12),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Es un comparable',
                    style: TextStyle(
                      color: TC.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    'Inmueble de referencia para comparar valores; no requiere cliente.',
                    style: TextStyle(color: TC.muted, fontSize: 11),
                  ),
                  value: _esComparable,
                  onChanged: _guardando
                      ? null
                      : (v) => setState(() => _esComparable = v),
                ),
                if (_esComparable) ...[
                  _fila([
                    _campo(
                      'Valor de referencia (DOP)',
                      _valorRef,
                      teclado: TextInputType.number,
                      obligatorio: true,
                      hint: 'Ej.: 1500000',
                      validator: (v) {
                        final n = double.tryParse(
                          (v ?? '').trim().replaceAll(',', ''),
                        );
                        return n == null || n <= 0 ? 'Valor mayor que 0' : null;
                      },
                    ),
                    _campo(
                      'Fecha de referencia (AAAA-MM-DD)',
                      _fechaRef,
                      obligatorio: true,
                      validator: (v) {
                        final f = DateTime.tryParse((v ?? '').trim());
                        if (f == null) return 'Fecha inválida';
                        return f.isAfter(DateTime.now())
                            ? 'No puede ser futura'
                            : null;
                      },
                    ),
                  ]),
                  _fila([
                    _campo(
                      'Fuente (portal, anuncio, tasador…)',
                      _fuenteRef,
                      maxLength: 200,
                    ),
                  ]),
                ],
                if (!_edicion && !_esComparable) ...[
                  Text(
                    'Cliente propietario *',
                    style: TextStyle(color: TC.text, fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: _guardando ? null : _elegirCliente,
                    icon: const Icon(Icons.person_search_outlined, size: 16),
                    label: Text(
                      _cliente?.nombreCompleto ?? 'Seleccionar cliente',
                    ),
                  ),
                  if (_mostrarClienteError)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Selecciona el cliente dueño del inmueble.',
                        style: TextStyle(
                          color: Color(0xFFD64545),
                          fontSize: 11,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                ] else if (e != null && e.nombreCliente != null) ...[
                  Text(
                    'Cliente: ${e.nombreCliente}',
                    style: TextStyle(color: TC.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                ],
                _fila([
                  DropdownButtonFormField<TipoInmueble>(
                    initialValue: _tipo,
                    isExpanded: true,
                    dropdownColor: TC.surface,
                    style: TextStyle(color: TC.text, fontSize: 13),
                    decoration: _dec('Tipo de inmueble'),
                    items: [
                      for (final t in TipoInmueble.values)
                        DropdownMenuItem(value: t, child: Text(t.label)),
                    ],
                    onChanged: (v) => setState(() => _tipo = v ?? _tipo),
                  ),
                  _campo(
                    'Título',
                    _titulo,
                    validator: _requerido,
                    maxLength: 200,
                    obligatorio: true,
                    hint: 'Ej.: Apartamento 401',
                  ),
                ]),
                _titulo2('Ubicación'),
                _fila([
                  _campo(
                    'Dirección',
                    _direccion,
                    validator: _requerido,
                    maxLength: 300,
                    obligatorio: true,
                  ),
                  _campo('Sector', _sector, maxLength: 100),
                ]),
                _fila([
                  _campo(
                    'Ciudad',
                    _ciudad,
                    validator: _requerido,
                    maxLength: 100,
                    obligatorio: true,
                  ),
                  _campo(
                    'Provincia',
                    _provincia,
                    validator: _requerido,
                    maxLength: 100,
                    obligatorio: true,
                  ),
                ]),
                Text(
                  'Haz clic en el mapa para colocar el pin; la dirección vacía se completa sola. '
                  'Con Shift + rueda del mouse acercas o alejas.',
                  style: TextStyle(color: TC.soft, fontSize: 11),
                ),
                const SizedBox(height: 8),
                ExpedienteLocationMap(
                  key: ValueKey(widget.existente?.id ?? 'nuevo'),
                  coordenadas: coordenadas,
                  address: [
                    _direccion.text,
                    _ciudad.text,
                    _provincia.text,
                  ].where((s) => s.trim().isNotEmpty).join(', '),
                  height: 300,
                  suggestAddress: !_edicion,
                  onSelected: _alSeleccionarEnMapa,
                ),
                _titulo2('Características'),
                _fila([
                  _campo(
                    'Uso actual',
                    _uso,
                    validator: _requerido,
                    maxLength: 100,
                    obligatorio: true,
                    hint: 'Ej.: vivienda, oficina o comercio',
                  ),
                  _campo(
                    'Año de construcción',
                    _anio,
                    teclado: TextInputType.number,
                    hint: 'Ej.: 2015',
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final n = int.tryParse(v.trim());
                      return n == null || n < 1800 || n > 2200
                          ? 'Entre 1800 y 2200'
                          : null;
                    },
                  ),
                ]),
                _fila([
                  _campo(
                    'Área de terreno (m²)',
                    _areaTerreno,
                    teclado: TextInputType.number,
                    validator: _numeroOpcional,
                  ),
                  _campo(
                    'Área construida (m²)',
                    _areaConstruida,
                    teclado: TextInputType.number,
                    validator: _numeroOpcional,
                  ),
                ]),
                Theme(
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    initiallyExpanded: _campos.values.any(
                      (c) => c.text.isNotEmpty,
                    ),
                    title: Text(
                      'Datos de registro y catastro (opcional)',
                      style: TextStyle(
                        color: TC.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    children: [const SizedBox(height: 6), ..._filasRegistro()],
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: Color(0xFFD64545),
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: _guardando
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_edicion ? 'Guardar cambios' : 'Crear inmueble'),
        ),
      ],
    );
  }

  // Muestra los campos de registro de dos en dos.
  List<Widget> _filasRegistro() {
    final keys = InmuebleDetalle.camposTexto.keys.toList();
    Widget campo(String key) =>
        _campo(InmuebleDetalle.camposTexto[key]!, _campos[key]!);
    return [
      for (var i = 0; i < keys.length; i += 2)
        _fila([
          campo(keys[i]),
          if (i + 1 < keys.length) campo(keys[i + 1]) else const SizedBox(),
        ]),
    ];
  }
}
