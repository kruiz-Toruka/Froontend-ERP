import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/clientes/cliente_api_service.dart';
import '../../../data/expedientes/documentos_api_service.dart';
import '../../../data/expedientes/expediente_api_service.dart';
import '../../../domain/clientes/cliente.dart';
import '../../../domain/enums.dart';
import '../../../domain/expedientes/documento_expediente.dart';
import '../../../domain/expedientes/expediente_creacion.dart';
import '../../../domain/inmuebles/inmueble.dart';
import '../../inmuebles/presentation/selector_inmueble_dialog.dart';
import 'cliente_desde_cedula_panel.dart';
import 'inmueble_desde_titulo_panel.dart';

class CrearExpedientePage extends StatefulWidget {
  const CrearExpedientePage({
    super.key,
    required this.accessToken,
    required this.onCreated,
    this.clienteService,
    this.documentosService,
  });

  final String accessToken;
  final VoidCallback onCreated;
  final ClienteApiService? clienteService;
  final DocumentosApiService? documentosService;

  @override
  State<CrearExpedientePage> createState() => _CrearExpedientePageState();
}

class _CrearExpedientePageState extends State<CrearExpedientePage> {
  final _formKey = GlobalKey<FormState>();
  final _service = ExpedienteApiService();
  late final ClienteApiService _clienteService;
  late final bool _ownsClienteService;
  final _clienteBusqueda = TextEditingController();
  List<ClienteResumen> _clienteResultados = const [];
  ClienteResumen? _clienteSeleccionado;
  String? _documentoTemporalId;
  final List<InmuebleExtraido> _inmueblesTitulo = [];
  InmuebleExtraido? _inmuebleTituloSeleccionado;
  InmuebleListado? _inmuebleExistente;
  bool _buscandoCliente = false;
  String? _errorBusquedaCliente;
  int _busquedaClienteId = 0;
  int _step = 0;
  bool _clienteExiste = false;
  bool _inmuebleExiste = false;
  bool _loading = false;
  String? _error;

  final _clienteId = TextEditingController();
  final _clienteNombre = TextEditingController();
  final _clienteApellido = TextEditingController();
  final _clienteRazonSocial = TextEditingController();
  final _clienteNumeroDocumento = TextEditingController();
  final _clienteCorreo = TextEditingController();
  final _clienteTelefono = TextEditingController();
  final _clienteTelefonoAlternativo = TextEditingController();
  final _clienteDireccion = TextEditingController();
  final _clienteSector = TextEditingController();
  final _clienteCiudad = TextEditingController();
  final _clienteProvincia = TextEditingController();

  final _inmuebleId = TextEditingController();
  final _inmuebleTitulo = TextEditingController();
  final _inmuebleDireccion = TextEditingController();
  final _inmuebleSector = TextEditingController();
  final _inmuebleCiudad = TextEditingController();
  final _inmuebleProvincia = TextEditingController();
  final _inmuebleCondominio = TextEditingController();
  final _inmuebleUnidad = TextEditingController();
  final _inmuebleNivel = TextEditingController();
  final _inmuebleBloque = TextEditingController();
  final _inmuebleUso = TextEditingController();

  final _observaciones = TextEditingController();
  final _honorario = TextEditingController();

  TipoCliente _tipoCliente = TipoCliente.personaFisica;
  TipoDocumentoCliente _tipoDocumentoCliente = TipoDocumentoCliente.cedula;
  TipoInmueble _tipoInmueble = TipoInmueble.apartamento;
  TipoServicio _tipoServicio = TipoServicio.tasacionResidencial;
  DateTime? _fechaInspeccion;

  @override
  void initState() {
    super.initState();
    _ownsClienteService = widget.clienteService == null;
    _clienteService = widget.clienteService ?? ClienteApiService();
  }

  Future<void> _buscarClientes() async {
    final id = ++_busquedaClienteId;
    setState(() {
      _buscandoCliente = true;
      _errorBusquedaCliente = null;
    });
    try {
      final lista = await _clienteService.listar(
        accessToken: widget.accessToken,
        busqueda: _clienteBusqueda.text,
        activo: true,
        tamanoPagina: 6,
      );
      if (!mounted || id != _busquedaClienteId) return;
      setState(() {
        _clienteResultados = lista.items;
        _buscandoCliente = false;
      });
    } catch (_) {
      if (!mounted || id != _busquedaClienteId) return;
      setState(() {
        _buscandoCliente = false;
        _errorBusquedaCliente = 'No se pudo buscar clientes.';
      });
    }
  }

  void _clienteDesdeCedula(ClienteDesdeCedula cliente) {
    setState(() {
      _limpiarInmueblesTitulo();
      _clienteExiste = true;
      _documentoTemporalId = cliente.documentoId;
      _clienteId.text = cliente.clienteId;
      _clienteSeleccionado = ClienteResumen(
        id: cliente.clienteId,
        tipoCliente: TipoCliente.personaFisica,
        nombreCompleto: cliente.nombreCompleto,
        razonSocial: null,
        tipoDocumento: TipoDocumentoCliente.cedula,
        numeroDocumento: cliente.numeroDocumento,
        correoElectronico: null,
        telefono: null,
        direccion: null,
        sector: null,
        ciudad: null,
        provincia: null,
        activo: true,
        cantidadInmuebles: 0,
        cantidadDocumentos: 0,
        creadoEnUtc: null,
      );
      _error = null;
    });
  }

  void _seleccionarCliente(ClienteResumen? cliente) {
    setState(() {
      if (_clienteId.text != cliente?.id) _limpiarInmueblesTitulo();
      _documentoTemporalId = null;
      _clienteSeleccionado = cliente;
      _clienteId.text = cliente?.id ?? '';
      _error = null;
    });
  }

  void _limpiarInmueblesTitulo() {
    _inmueblesTitulo.clear();
    if (_inmuebleTituloSeleccionado != null) {
      _inmuebleId.clear();
      _inmuebleExiste = false;
      _inmuebleTituloSeleccionado = null;
    }
  }

  @override
  void dispose() {
    _service.close();
    if (_ownsClienteService) _clienteService.close();
    _clienteBusqueda.dispose();
    for (final controller in [
      _clienteId,
      _clienteNombre,
      _clienteApellido,
      _clienteRazonSocial,
      _clienteNumeroDocumento,
      _clienteCorreo,
      _clienteTelefono,
      _clienteTelefonoAlternativo,
      _clienteDireccion,
      _clienteSector,
      _clienteCiudad,
      _clienteProvincia,
      _inmuebleId,
      _inmuebleTitulo,
      _inmuebleDireccion,
      _inmuebleSector,
      _inmuebleCiudad,
      _inmuebleProvincia,
      _inmuebleCondominio,
      _inmuebleUnidad,
      _inmuebleNivel,
      _inmuebleBloque,
      _inmuebleUso,
      _observaciones,
      _honorario,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _validarCliente() {
    if (_clienteExiste) {
      return _clienteId.text.trim().isNotEmpty;
    }
    return _clienteNombre.text.trim().isNotEmpty &&
        _clienteApellido.text.trim().isNotEmpty &&
        _clienteNumeroDocumento.text.trim().isNotEmpty;
  }

  bool _validarInmueble() {
    if (_inmuebleExiste) {
      return _inmuebleId.text.trim().isNotEmpty;
    }
    return _inmuebleTitulo.text.trim().isNotEmpty &&
        _inmuebleDireccion.text.trim().isNotEmpty &&
        _inmuebleCiudad.text.trim().isNotEmpty &&
        _inmuebleProvincia.text.trim().isNotEmpty &&
        _inmuebleUso.text.trim().isNotEmpty;
  }

  void _avanzar() {
    if (_step == 0 && !_validarCliente()) {
      setState(
        () => _error = _clienteExiste
            ? 'Selecciona un cliente existente.'
            : 'Completa nombre, apellido y número de documento.',
      );
      return;
    }
    if (_step == 1 && !_validarInmueble()) {
      setState(
        () => _error = _inmuebleExiste
            ? 'Selecciona el inmueble existente.'
            : 'Completa título, dirección, ciudad, provincia y uso actual.',
      );
      return;
    }
    setState(() {
      _error = null;
      _step++;
    });
  }

  Future<void> _crear() async {
    if (!_validarCliente() || !_validarInmueble()) {
      setState(
        () => _error =
            'Completa los datos obligatorios del cliente y el inmueble.',
      );
      return;
    }

    final honorarioTexto = _honorario.text.replaceAll(',', '').trim();
    final honorario = honorarioTexto.isEmpty
        ? null
        : double.tryParse(honorarioTexto);
    if (honorarioTexto.isNotEmpty && (honorario == null || honorario < 0)) {
      setState(() => _error = 'Indica un honorario válido.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    final payload = CreacionExpedienteRecepcion(
      honorarioDop: honorario,
      clienteExiste: _clienteExiste,
      clienteId: _clienteExiste ? _clienteId.text.trim() : null,
      clienteNuevo: _clienteExiste
          ? null
          : CreacionClienteExpediente(
              nombre: _clienteNombre.text.trim(),
              apellido: _clienteApellido.text.trim(),
              razonSocial: _valueOrNull(_clienteRazonSocial),
              tipoCliente: _tipoCliente,
              tipoDocumento: _tipoDocumentoCliente,
              numeroDocumento: _clienteNumeroDocumento.text.trim(),
              correoElectronico: _valueOrNull(_clienteCorreo),
              telefono: _valueOrNull(_clienteTelefono),
              telefonoAlternativo: _valueOrNull(_clienteTelefonoAlternativo),
              direccion: _valueOrNull(_clienteDireccion),
              sector: _valueOrNull(_clienteSector),
              ciudad: _valueOrNull(_clienteCiudad),
              provincia: _valueOrNull(_clienteProvincia),
            ),
      inmuebleExiste: _inmuebleExiste,
      inmuebleId: _inmuebleExiste ? _inmuebleId.text.trim() : null,
      inmuebleNuevo: _inmuebleExiste
          ? null
          : CreacionInmuebleExpediente(
              tipoInmueble: _tipoInmueble,
              titulo: _inmuebleTitulo.text.trim(),
              direccion: _inmuebleDireccion.text.trim(),
              sector: _valueOrNull(_inmuebleSector),
              ciudad: _inmuebleCiudad.text.trim(),
              provincia: _inmuebleProvincia.text.trim(),
              condominio: _valueOrNull(_inmuebleCondominio),
              unidadFuncional: _valueOrNull(_inmuebleUnidad),
              nivel: _valueOrNull(_inmuebleNivel),
              bloque: _valueOrNull(_inmuebleBloque),
              usoActual: _inmuebleUso.text.trim(),
            ),
      tipoServicio: _tipoServicio,
      fechaInspeccionUtc: _fechaInspeccion,
      observaciones: _valueOrNull(_observaciones),
      documentoTemporalId: _clienteExiste ? _documentoTemporalId : null,
    );

    try {
      final result = await _service.crear(
        accessToken: widget.accessToken,
        payload: payload,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Expediente ${result.codigo} creado correctamente.'),
        ),
      );
      widget.onCreated();
    } on ExpedienteApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.statusCode == 401
            ? 'No tienes permiso para crear expedientes.'
            : 'No se pudo crear el expediente (${error.statusCode}).';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo conectar con el servidor.';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _valueOrNull(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  Widget _panel({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> children,
    required Widget footer,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: TC.blue.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: TC.blue, size: 21),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: TC.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(color: TC.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: TC.border),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
          Divider(height: 1, color: TC.border),
          Container(
            color: TC.surfaceAlt,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: footer,
          ),
        ],
      ),
    );
  }

  Widget _section(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 15, color: TC.soft),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: TC.muted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: .6,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Divider(height: 1, color: TC.border)),
        ],
      ),
    );
  }

  InputDecoration _decoration(
    String label, {
    IconData? icon,
    bool req = false,
    String? hint,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: color),
    );
    return InputDecoration(
      labelText: req ? '$label *' : label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: TextStyle(color: TC.muted, fontSize: 13),
      hintText: hint,
      hintStyle: TextStyle(color: TC.soft, fontSize: 12),
      prefixIcon: icon == null ? null : Icon(icon, size: 17, color: TC.soft),
      isDense: true,
      filled: true,
      fillColor: TC.surfaceAlt,
      border: border(TC.border),
      enabledBorder: border(TC.border),
      focusedBorder: border(TC.blue),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required IconData icon,
    required T value,
    required List<T> items,
    required String Function(T) labelOf,
    required ValueChanged<T> onChanged,
  }) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      style: TextStyle(fontSize: 12, color: TC.text),
      decoration: _decoration(label, icon: icon),
      items: [
        for (final item in items)
          DropdownMenuItem(value: item, child: Text(labelOf(item))),
      ],
      onChanged: (v) => onChanged(v as T),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    IconData? icon,
    bool req = false,
    String? hint,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: TextStyle(fontSize: 12, color: TC.text),
      decoration: _decoration(label, icon: icon, req: req, hint: hint),
    );
  }

  Widget _responsiveGrid(bool isMobile, List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = isMobile
            ? 1
            : constraints.maxWidth >= 900
            ? 3
            : 2;
        const spacing = 12.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: 12,
          children: children
              .map((child) => SizedBox(width: width, child: child))
              .toList(),
        );
      },
    );
  }

  Widget _opcionCliente({
    required bool existente,
    required IconData icon,
    required String title,
    required String description,
  }) {
    final selected = _clienteExiste == existente;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? TC.blue.withValues(alpha: .08) : TC.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            setState(() {
              if (_clienteExiste != existente) _limpiarInmueblesTitulo();
              _clienteExiste = existente;
              _error = null;
            });
            if (existente && _clienteResultados.isEmpty && !_buscandoCliente) {
              _buscarClientes();
            }
          },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? TC.blue : TC.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: TC.blue.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: TC.blue, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: TC.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: TextStyle(color: TC.muted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  color: selected ? TC.blue : TC.soft,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _selectorTipoCliente() {
    final opciones = [
      _opcionCliente(
        existente: false,
        icon: Icons.person_add_alt_outlined,
        title: 'Cliente nuevo',
        description: 'Registra los datos de un cliente.',
      ),
      _opcionCliente(
        existente: true,
        icon: Icons.manage_search_outlined,
        title: 'Cliente existente',
        description: 'Asocia un cliente ya registrado.',
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [opciones[0], const SizedBox(height: 10), opciones[1]],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: opciones[0]),
            const SizedBox(width: 12),
            Expanded(child: opciones[1]),
          ],
        );
      },
    );
  }

  Widget _clienteResultadoTile(ClienteResumen c) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => _seleccionarCliente(c),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: TC.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: TC.border),
          ),
          child: Row(
            children: [
              Icon(Icons.person_outline, size: 18, color: TC.blue),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.nombreCompleto,
                      style: TextStyle(
                        color: TC.text,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${c.tipoDocumento.label} ${c.numeroDocumento}'
                      '${c.correoElectronico != null ? ' · ${c.correoElectronico}' : ''}',
                      style: TextStyle(color: TC.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: TC.soft),
            ],
          ),
        ),
      ),
    );
  }

  Widget _clienteSeleccionadoCard(ClienteResumen c) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: TC.blue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: TC.blue),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, size: 20, color: TC.blue),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.nombreCompleto,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${c.tipoDocumento.label} ${c.numeroDocumento}',
                  style: TextStyle(color: TC.muted, fontSize: 11),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _seleccionarCliente(null),
            child: const Text('Cambiar'),
          ),
        ],
      ),
    );
  }

  Widget _clienteExistente() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: TC.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Asociar cliente existente',
            style: TextStyle(
              color: TC.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Busca por nombre, documento o correo y selecciona el cliente.',
            style: TextStyle(color: TC.muted, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 18),
          if (_clienteSeleccionado != null)
            _clienteSeleccionadoCard(_clienteSeleccionado!)
          else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _clienteBusqueda,
                    onSubmitted: (_) => _buscarClientes(),
                    style: TextStyle(fontSize: 14, color: TC.text),
                    decoration: InputDecoration(
                      hintText: 'Buscar cliente',
                      hintStyle: TextStyle(color: TC.soft, fontSize: 13),
                      prefixIcon: Icon(Icons.search, size: 18, color: TC.soft),
                      filled: true,
                      fillColor: TC.surface,
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: TC.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: TC.border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2870D5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _buscandoCliente ? null : _buscarClientes,
                  child: const Text('Buscar'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_buscandoCliente)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_errorBusquedaCliente != null)
              Text(
                _errorBusquedaCliente!,
                style: TextStyle(color: TC.muted, fontSize: 13),
              )
            else if (_clienteResultados.isEmpty)
              Text(
                'No se encontraron clientes.',
                style: TextStyle(color: TC.muted, fontSize: 13),
              )
            else
              for (final c in _clienteResultados)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _clienteResultadoTile(c),
                ),
          ],
        ],
      ),
    );
  }

  Widget _buildStep(bool isMobile) {
    if (_step == 0) {
      return _panel(
        icon: Icons.person_outline,
        title: 'Datos del cliente',
        subtitle: 'Selecciona un cliente existente o registra uno nuevo.',
        children: [
          _selectorTipoCliente(),
          const SizedBox(height: 20),
          if (_clienteExiste)
            _clienteExistente()
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClienteDesdeCedulaPanel(
                  accessToken: widget.accessToken,
                  service: widget.documentosService,
                  onListo: _clienteDesdeCedula,
                ),
                const SizedBox(height: 20),
                Text(
                  'Los campos marcados con * son obligatorios.',
                  style: TextStyle(color: TC.muted, fontSize: 12),
                ),
                _section('Identificación', Icons.badge_outlined),
                _responsiveGrid(isMobile, [
                  _dropdown<TipoCliente>(
                    label: 'Tipo de cliente',
                    icon: Icons.category_outlined,
                    value: _tipoCliente,
                    items: TipoCliente.values,
                    labelOf: (item) => item.label,
                    onChanged: (value) => setState(() => _tipoCliente = value),
                  ),
                  _dropdown<TipoDocumentoCliente>(
                    label: 'Tipo de documento',
                    icon: Icons.description_outlined,
                    value: _tipoDocumentoCliente,
                    items: TipoDocumentoCliente.values,
                    labelOf: (item) => item.label,
                    onChanged: (value) =>
                        setState(() => _tipoDocumentoCliente = value),
                  ),
                  _field(
                    _clienteNumeroDocumento,
                    'Número de documento',
                    icon: Icons.numbers_outlined,
                    req: true,
                  ),
                  _field(
                    _clienteNombre,
                    'Nombre',
                    icon: Icons.person_outline,
                    req: true,
                  ),
                  _field(
                    _clienteApellido,
                    'Apellido',
                    icon: Icons.person_outline,
                    req: true,
                  ),
                  _field(
                    _clienteRazonSocial,
                    'Razón social (si aplica)',
                    icon: Icons.business_outlined,
                  ),
                ]),
                const SizedBox(height: 8),
                _section('Contacto', Icons.contact_phone_outlined),
                _responsiveGrid(isMobile, [
                  _field(
                    _clienteCorreo,
                    'Correo electrónico',
                    keyboardType: TextInputType.emailAddress,
                    icon: Icons.mail_outline,
                  ),
                  _field(
                    _clienteTelefono,
                    'Teléfono',
                    keyboardType: TextInputType.phone,
                    icon: Icons.phone_outlined,
                  ),
                  _field(
                    _clienteTelefonoAlternativo,
                    'Teléfono alternativo',
                    keyboardType: TextInputType.phone,
                    icon: Icons.phone_forwarded_outlined,
                  ),
                ]),
                const SizedBox(height: 8),
                _section('Ubicación', Icons.place_outlined),
                _responsiveGrid(isMobile, [
                  _field(
                    _clienteDireccion,
                    'Dirección',
                    icon: Icons.home_outlined,
                  ),
                  _field(
                    _clienteSector,
                    'Sector',
                    icon: Icons.location_city_outlined,
                  ),
                  _field(
                    _clienteCiudad,
                    'Ciudad',
                    icon: Icons.location_on_outlined,
                  ),
                  _field(
                    _clienteProvincia,
                    'Provincia',
                    icon: Icons.map_outlined,
                  ),
                ]),
              ],
            ),
        ],
        footer: Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _avanzar,
            icon: const Icon(Icons.arrow_forward, size: 16),
            label: const Text('Continuar'),
          ),
        ),
      );
    }

    if (_step == 1) {
      return _panel(
        icon: Icons.apartment_outlined,
        title: 'Datos del inmueble',
        subtitle: 'Selecciona un inmueble existente o registra uno nuevo.',
        children: [
          InmuebleDesdeTituloPanel(
            accessToken: widget.accessToken,
            clienteId: _clienteExiste ? _clienteId.text.trim() : null,
            clienteNombre: _clienteSeleccionado?.nombreCompleto,
            service: widget.documentosService,
            inmuebles: _inmueblesTitulo,
            inmuebleSeleccionadoId:
                _inmuebleExiste &&
                    _inmuebleId.text == _inmuebleTituloSeleccionado?.id
                ? _inmuebleTituloSeleccionado?.id
                : null,
            onInmuebles: (inmuebles) => setState(() {
              for (final inmueble in inmuebles) {
                _inmueblesTitulo.removeWhere((item) => item.id == inmueble.id);
                _inmueblesTitulo.add(inmueble);
              }
            }),
            onSeleccionar: (inmueble) => setState(() {
              _inmuebleExiste = true;
              _inmuebleId.text = inmueble.id;
              _inmuebleTituloSeleccionado = inmueble;
              _error = null;
            }),
          ),
          const SizedBox(height: 20),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.add_home_work_outlined, size: 16),
                label: Text('Inmueble nuevo'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.manage_search_outlined, size: 16),
                label: Text('Inmueble existente'),
              ),
            ],
            selected: {_inmuebleExiste},
            onSelectionChanged: (value) {
              setState(() => _inmuebleExiste = value.first);
            },
          ),
          const SizedBox(height: 20),
          if (_inmuebleExiste)
            _selectorInmuebleExistente()
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _section('General', Icons.home_work_outlined),
                Text(
                  'Los campos marcados con * son obligatorios.',
                  style: TextStyle(color: TC.muted, fontSize: 12),
                ),
                const SizedBox(height: 8),
                _responsiveGrid(isMobile, [
                  _dropdown<TipoInmueble>(
                    label: 'Tipo de inmueble',
                    icon: Icons.category_outlined,
                    value: _tipoInmueble,
                    items: TipoInmueble.values,
                    labelOf: (item) => item.label,
                    onChanged: (value) => setState(() => _tipoInmueble = value),
                  ),
                  _field(
                    _inmuebleTitulo,
                    'Título',
                    icon: Icons.title_outlined,
                    req: true,
                    hint: 'Ej.: Apartamento 401',
                  ),
                  _field(
                    _inmuebleUso,
                    'Uso actual',
                    icon: Icons.donut_small_outlined,
                    req: true,
                    hint: 'Ej.: vivienda, oficina o comercio',
                  ),
                ]),
                const SizedBox(height: 8),
                _section('Ubicación', Icons.place_outlined),
                _responsiveGrid(isMobile, [
                  _field(
                    _inmuebleDireccion,
                    'Dirección',
                    icon: Icons.home_outlined,
                    req: true,
                  ),
                  _field(
                    _inmuebleSector,
                    'Sector',
                    icon: Icons.location_city_outlined,
                  ),
                  _field(
                    _inmuebleCiudad,
                    'Ciudad',
                    icon: Icons.location_on_outlined,
                    req: true,
                  ),
                  _field(
                    _inmuebleProvincia,
                    'Provincia',
                    icon: Icons.map_outlined,
                    req: true,
                  ),
                ]),
                const SizedBox(height: 8),
                _section('Detalles de la unidad', Icons.apartment_outlined),
                _responsiveGrid(isMobile, [
                  _field(_inmuebleCondominio, 'Condominio'),
                  _field(_inmuebleUnidad, 'Unidad funcional', hint: 'Ej.: 401'),
                  _field(_inmuebleNivel, 'Nivel', hint: 'Ej.: 4'),
                  _field(_inmuebleBloque, 'Bloque', hint: 'Ej.: A'),
                ]),
              ],
            ),
        ],
        footer: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 12,
          children: [
            OutlinedButton.icon(
              onPressed: () => setState(() => _step = 0),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: const Text('Atrás'),
            ),
            FilledButton.icon(
              onPressed: _avanzar,
              icon: const Icon(Icons.arrow_forward, size: 16),
              label: const Text('Continuar'),
            ),
          ],
        ),
      );
    }

    return _panel(
      icon: Icons.folder_open_outlined,
      title: 'Datos del expediente',
      subtitle:
          'Define el servicio, la inspección y las observaciones de recepción.',
      children: [
        _section('Servicio', Icons.miscellaneous_services_outlined),
        _responsiveGrid(isMobile, [
          _dropdown<TipoServicio>(
            label: 'Tipo de servicio',
            icon: Icons.room_service_outlined,
            value: _tipoServicio,
            items: TipoServicio.values,
            labelOf: (item) => item.label,
            onChanged: (value) => setState(() => _tipoServicio = value),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: _elegirFechaInspeccion,
            child: InputDecorator(
              decoration: _decoration(
                'Fecha de inspección',
                icon: Icons.event_outlined,
              ),
              child: Text(
                _fechaInspeccion == null
                    ? 'Sin programar'
                    : _formatFecha(_fechaInspeccion!),
                style: TextStyle(
                  fontSize: 12,
                  color: _fechaInspeccion == null ? TC.soft : TC.text,
                ),
              ),
            ),
          ),
          _field(
            _honorario,
            'Honorario pactado (RD\$)',
            icon: Icons.payments_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            hint: 'Ej.: 15000',
          ),
        ]),
        const SizedBox(height: 8),
        _section('Observaciones', Icons.notes_outlined),
        _field(_observaciones, 'Observaciones de recepción', maxLines: 4),
        const SizedBox(height: 8),
        _section('Resumen', Icons.fact_check_outlined),
        _resumen(isMobile),
      ],
      footer: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        runSpacing: 12,
        children: [
          OutlinedButton.icon(
            onPressed: () => setState(() => _step = 1),
            icon: const Icon(Icons.arrow_back, size: 16),
            label: const Text('Atrás'),
          ),
          FilledButton.icon(
            onPressed: _loading ? null : _crear,
            icon: _loading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check, size: 18),
            label: const Text('Crear expediente'),
          ),
        ],
      ),
    );
  }

  String _formatFecha(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Future<void> _elegirFechaInspeccion() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _fechaInspeccion ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null) return;
    setState(() {
      _fechaInspeccion = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  String _tituloInmuebleExistente() {
    final id = _inmuebleId.text.trim();
    if (_inmuebleExistente?.id == id) return _inmuebleExistente!.titulo;
    if (_inmuebleTituloSeleccionado?.id == id) {
      return _inmuebleTituloSeleccionado!.titulo;
    }
    return id;
  }

  Future<void> _elegirInmuebleExistente() async {
    final elegido = await seleccionarInmueble(
      context,
      accessToken: widget.accessToken,
      clienteId: _clienteExiste ? _clienteId.text.trim() : null,
      clienteNombre: _clienteSeleccionado?.nombreCompleto,
    );
    if (elegido == null || !mounted) return;
    setState(() {
      _inmuebleExistente = elegido;
      _inmuebleId.text = elegido.id;
      _error = null;
    });
  }

  Widget _selectorInmuebleExistente() {
    final id = _inmuebleId.text.trim();
    final elegido = _inmuebleExistente?.id == id ? _inmuebleExistente : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (id.isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: TC.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: TC.blue),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle, size: 18, color: TC.blue),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tituloInmuebleExistente(),
                        style: TextStyle(
                          color: TC.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (elegido != null)
                        Text(
                          '${elegido.tipo.label} · ${elegido.direccion}, '
                          '${elegido.ciudad} · '
                          '${elegido.totalExpedientes == 0 ? 'Sin expedientes' : '${elegido.totalExpedientes} expediente(s)'}',
                          style: TextStyle(color: TC.muted, fontSize: 11),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          onPressed: _elegirInmuebleExistente,
          icon: const Icon(Icons.manage_search_outlined, size: 16),
          label: Text(
            id.isEmpty ? 'Buscar inmueble existente' : 'Cambiar inmueble',
          ),
        ),
      ],
    );
  }

  Widget _resumen(bool isMobile) {
    final cliente = _clienteExiste
        ? 'Cliente existente · ${_clienteSeleccionado?.nombreCompleto ?? _clienteId.text.trim()}'
        : '${_clienteNombre.text.trim()} ${_clienteApellido.text.trim()}'
              ' · ${_tipoDocumentoCliente.label} ${_clienteNumeroDocumento.text.trim()}';
    final inmueble = _inmuebleExiste
        ? 'Inmueble existente · ${_tituloInmuebleExistente()}'
        : '${_inmuebleTitulo.text.trim()} · ${_inmuebleCiudad.text.trim()}, '
              '${_inmuebleProvincia.text.trim()}';

    Widget item(IconData icon, String label, String value) => Row(
      children: [
        Icon(icon, size: 18, color: TC.blue),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: TC.muted, fontSize: 10)),
              Text(
                value,
                overflow: TextOverflow.ellipsis,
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
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TC.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: TC.border),
      ),
      child: _responsiveGrid(isMobile, [
        item(Icons.person_outline, 'Cliente', cliente),
        item(Icons.apartment_outlined, 'Inmueble', inmueble),
        item(Icons.room_service_outlined, 'Servicio', _tipoServicio.label),
      ]),
    );
  }

  Widget _stepItem(int index, bool isMobile) {
    const labels = ['Cliente', 'Inmueble', 'Expediente'];
    const hints = ['Quién solicita', 'Qué se tasa', 'Servicio y visita'];
    final active = index == _step;
    final done = index < _step;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: done
                ? const Color(0xFF23845C)
                : active
                ? const Color(0xFF2870D5)
                : TC.surfaceAlt,
            shape: BoxShape.circle,
            border: Border.all(
              color: done || active ? Colors.transparent : TC.border,
            ),
          ),
          child: done
              ? const Icon(Icons.check, size: 16, color: Colors.white)
              : Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: active ? Colors.white : TC.soft,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
        ),
        if (!isMobile || active) ...[
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                labels[index],
                style: TextStyle(
                  color: done || active ? TC.text : TC.soft,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (!isMobile)
                Text(
                  hints[index],
                  style: TextStyle(color: TC.muted, fontSize: 10),
                ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => _buildForm(constraints.maxWidth < 760),
    );
  }

  Widget _buildForm(bool isMobile) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 20,
              vertical: 16,
            ),
            decoration: BoxDecoration(
              color: TC.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: TC.border),
            ),
            child: Row(
              children: [
                for (var index = 0; index < 3; index++) ...[
                  _stepItem(index, isMobile),
                  if (index < 2)
                    Expanded(
                      child: Container(
                        height: 2,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: index < _step
                              ? const Color(0xFF23845C)
                              : TC.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_error != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFB42318).withValues(alpha: .12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFF1C7C3)),
              ),
              child: Text(
                _error!,
                style: const TextStyle(color: Color(0xFFB42318), fontSize: 11),
              ),
            ),
          _buildStep(isMobile),
        ],
      ),
    );
  }
}
