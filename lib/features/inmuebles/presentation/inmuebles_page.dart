import 'package:material_ui/material_ui.dart';
import '../../../core/widgets/imagen_red.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/inmuebles/inmueble_api_service.dart';
import '../../../domain/enums.dart';
import '../../../domain/inmuebles/inmueble.dart';
import '../../revision/presentation/paginador.dart';
import 'inmueble_form_dialog.dart';
import 'inmueble_utils.dart';

class InmueblesPage extends StatefulWidget {
  const InmueblesPage({
    super.key,
    required this.accessToken,
    required this.puedeGestionar,
    required this.onOpen,
    this.service,
  });

  final String accessToken;
  final bool puedeGestionar;
  final ValueChanged<String> onOpen;
  final InmuebleApiService? service;

  @override
  State<InmueblesPage> createState() => _InmueblesPageState();
}

class _InmueblesPageState extends State<InmueblesPage> {
  late final InmuebleApiService _service;
  late final bool _ownsService;
  final _search = TextEditingController();

  InmuebleLista? _lista;
  List<String> _provincias = const [];
  bool _loading = true;
  String? _error;
  int _pagina = 1;
  int _request = 0;
  TipoInmueble? _tipo;
  String? _provincia;
  FiltroEstadoInmueble _estado = FiltroEstadoInmueble.activos;
  String? _clienteId;
  String? _clienteNombre;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? InmuebleApiService();
    _cargar();
    _cargarProvincias();
  }

  @override
  void dispose() {
    _search.dispose();
    if (_ownsService) _service.close();
    super.dispose();
  }

  Future<void> _cargarProvincias() async {
    try {
      final provincias = await _service.provincias(widget.accessToken);
      if (mounted) setState(() => _provincias = provincias);
    } catch (_) {}
  }

  Future<void> _cargar() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final lista = await _service.listar(
        widget.accessToken,
        busqueda: _search.text,
        tipo: _tipo,
        provincia: _provincia,
        clienteId: _clienteId,
        estado: _estado,
        pagina: _pagina,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _lista = lista;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _error = error is InmuebleApiException
            ? error.message
            : 'No se pudo conectar con el servidor.';
      });
    }
  }

  void _buscar() {
    _pagina = 1;
    _cargar();
  }

  Future<void> _elegirCliente() async {
    final cliente = await seleccionarCliente(
      context,
      accessToken: widget.accessToken,
    );
    if (cliente == null) return;
    _clienteId = cliente.id;
    _clienteNombre = cliente.nombreCompleto;
    _buscar();
  }

  Future<void> _nuevo() async {
    final creado = await mostrarFormularioInmueble(
      context,
      accessToken: widget.accessToken,
      service: _service,
    );
    if (creado == null || !mounted) return;
    _cargarProvincias();
    widget.onOpen(creado.id);
  }

  InputDecoration _decoration(String hint, {IconData? icon}) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: TC.soft, fontSize: 12),
    prefixIcon: icon == null ? null : Icon(icon, size: 17, color: TC.soft),
    filled: true,
    fillColor: TC.surface,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: TC.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: TC.border),
    ),
  );

  Widget _resumen(ResumenInmuebles r) {
    Widget chip(String label, int value, IconData icon, Color color) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: TC.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: TC.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 8),
              Text(
                '$value',
                style: TextStyle(
                  color: TC.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(color: TC.muted, fontSize: 11)),
            ],
          ),
        );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        chip('Total', r.total, Icons.apartment_outlined, TC.blue),
        chip(
          'Activos',
          r.activos,
          Icons.check_circle_outline,
          const Color(0xFF23845C),
        ),
        chip('Archivados', r.archivados, Icons.inventory_2_outlined, TC.soft),
        chip(
          'Sin ubicación',
          r.sinUbicacion,
          Icons.location_off_outlined,
          const Color(0xFFD08A1E),
        ),
        chip(
          'Sin fotos',
          r.sinFotos,
          Icons.no_photography_outlined,
          const Color(0xFFD08A1E),
        ),
      ],
    );
  }

  Widget _filters(bool isMobile) {
    Widget labeled(String label, Widget child) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: TextStyle(color: TC.text, fontSize: 12)),
        const SizedBox(height: 6),
        child,
      ],
    );

    final search = SizedBox(
      height: 38,
      child: TextField(
        controller: _search,
        onSubmitted: (_) => _buscar(),
        style: TextStyle(color: TC.text, fontSize: 12),
        decoration: _decoration(
          'Buscar por título, dirección, sector, matrícula o catastro',
          icon: Icons.search,
        ),
      ),
    );
    Widget drop<T>(
      String hint,
      T value,
      List<DropdownMenuItem<T>> items,
      ValueChanged<T?> onChanged,
      double width,
    ) => SizedBox(
      height: 38,
      width: isMobile ? null : width,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        isExpanded: true,
        dropdownColor: TC.surface,
        style: TextStyle(color: TC.text, fontSize: 12),
        decoration: _decoration(hint),
        items: items,
        onChanged: onChanged,
      ),
    );
    final tipo = drop<TipoInmueble?>(
      'Tipo',
      _tipo,
      [
        const DropdownMenuItem(value: null, child: Text('Todos los tipos')),
        for (final t in TipoInmueble.values)
          DropdownMenuItem(value: t, child: Text(t.label)),
      ],
      (v) {
        _tipo = v;
        _buscar();
      },
      170,
    );
    final provincia = drop<String?>(
      'Provincia',
      _provincias.contains(_provincia) ? _provincia : null,
      [
        const DropdownMenuItem(
          value: null,
          child: Text('Todas las provincias'),
        ),
        for (final p in _provincias) DropdownMenuItem(value: p, child: Text(p)),
      ],
      (v) {
        _provincia = v;
        _buscar();
      },
      190,
    );
    final estado = drop<FiltroEstadoInmueble>(
      'Estado',
      _estado,
      [
        for (final e in FiltroEstadoInmueble.values)
          DropdownMenuItem(value: e, child: Text(e.label)),
      ],
      (v) {
        _estado = v ?? FiltroEstadoInmueble.activos;
        _buscar();
      },
      140,
    );
    final cliente = SizedBox(
      height: 38,
      child: OutlinedButton.icon(
        onPressed: _elegirCliente,
        icon: Icon(
          _clienteId == null ? Icons.person_search_outlined : Icons.person,
          size: 16,
        ),
        label: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 150),
          child: Text(
            _clienteNombre ?? 'Filtrar por cliente',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ),
    );
    final limpiarCliente = _clienteId == null
        ? null
        : IconButton(
            tooltip: 'Quitar filtro de cliente',
            onPressed: () {
              _clienteId = null;
              _clienteNombre = null;
              _buscar();
            },
            icon: const Icon(Icons.close, size: 16),
          );
    final buscar = SizedBox(
      height: 38,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF2870D5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        onPressed: _buscar,
        child: const Text('Buscar', style: TextStyle(fontSize: 12)),
      ),
    );
    final nuevo = widget.puedeGestionar
        ? SizedBox(
            height: 38,
            child: FilledButton.icon(
              onPressed: _nuevo,
              icon: const Icon(Icons.add, size: 16),
              label: const Text(
                'Nuevo inmueble',
                style: TextStyle(fontSize: 12),
              ),
            ),
          )
        : null;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        SizedBox(
          width: isMobile ? double.infinity : 360,
          child: labeled('Buscar inmueble', search),
        ),
        SizedBox(
          width: isMobile ? double.infinity : 170,
          child: labeled('Tipo de inmueble', tipo),
        ),
        SizedBox(
          width: isMobile ? double.infinity : 190,
          child: labeled('Provincia', provincia),
        ),
        SizedBox(
          width: isMobile ? double.infinity : 140,
          child: labeled('Estado', estado),
        ),
        cliente,
        ?limpiarCliente,
        buscar,
        ?nuevo,
      ],
    );
  }

  Widget _message(String text, {bool retry = false}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: TC.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: TC.border),
    ),
    child: Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(color: TC.muted, fontSize: 13),
        ),
        if (retry) ...[
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _cargar, child: const Text('Reintentar')),
        ],
      ],
    ),
  );

  Widget _grid(List<InmuebleListado> items) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final columns = width < 700 ? 1 : (width < 1100 ? 2 : 3);
      const gap = 14.0;
      final cardWidth = (width - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final i in items)
            SizedBox(
              width: cardWidth,
              child: _InmuebleCard(
                inmueble: i,
                onTap: () => widget.onOpen(i.id),
              ),
            ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          _buildContent(constraints.maxWidth < 760),
    );
  }

  Widget _buildContent(bool isMobile) {
    final lista = _lista;
    final items = lista?.inmuebles.items ?? const <InmuebleListado>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lista != null) ...[
          _resumen(lista.resumen),
          const SizedBox(height: 12),
        ],
        _filters(isMobile),
        const SizedBox(height: 14),
        if (_loading && lista == null)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          _message(_error!, retry: true)
        else if (items.isEmpty)
          _message('No hay inmuebles que coincidan con la búsqueda.')
        else ...[
          Opacity(opacity: _loading ? 0.5 : 1, child: _grid(items)),
          const SizedBox(height: 10),
          Paginador(
            pagina: lista!.inmuebles.pagina,
            totalPaginas: lista.inmuebles.totalPaginas,
            totalElementos: lista.inmuebles.totalElementos,
            onCambiar: (p) {
              _pagina = p;
              _cargar();
            },
          ),
        ],
      ],
    );
  }
}

class _InmuebleCard extends StatefulWidget {
  const _InmuebleCard({required this.inmueble, required this.onTap});

  final InmuebleListado inmueble;
  final VoidCallback onTap;

  @override
  State<_InmuebleCard> createState() => _InmuebleCardState();
}

class _InmuebleCardState extends State<_InmuebleCard> {
  bool _hover = false;

  Widget _portada(InmuebleListado i) {
    final url = i.fotoPortadaUrl;
    final vacio = Container(
      color: TC.surfaceAlt,
      alignment: Alignment.center,
      child: Icon(Icons.apartment_outlined, size: 36, color: TC.soft),
    );
    return AspectRatio(
      aspectRatio: 16 / 10,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (url == null || url.isEmpty)
            vacio
          else
            imagenRed(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => vacio,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : vacio,
            ),
          Positioned(
            left: 8,
            top: 8,
            child: _Etiqueta(i.tipo.label, const Color(0xFF2870D5)),
          ),
          if (!i.activo)
            const Positioned(
              right: 8,
              top: 8,
              child: _Etiqueta('Archivado', Color(0xFF667488)),
            ),
          if (i.totalFotos > 0)
            Positioned(
              right: 8,
              bottom: 8,
              child: _Etiqueta(
                '${i.totalFotos} foto${i.totalFotos == 1 ? '' : 's'}',
                Colors.black54,
                icon: Icons.photo_library_outlined,
              ),
            ),
        ],
      ),
    );
  }

  Widget _dato(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 5),
    child: Row(
      children: [
        Icon(icon, size: 13, color: TC.soft),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: TC.muted, fontSize: 11),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final i = widget.inmueble;
    final ubicacion = [
      if (i.sector != null && i.sector!.isNotEmpty) i.sector!,
      i.ciudad,
      i.provincia,
    ].join(', ');
    final areas = [
      if (i.areaTerreno != null) 'Terreno ${formatoArea(i.areaTerreno)}',
      if (i.areaConstruida != null)
        'Construido ${formatoArea(i.areaConstruida)}',
    ].join(' · ');
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _hover ? TC.surfaceAlt : TC.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _hover ? TC.blue : TC.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _portada(i),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: TC.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    _dato(Icons.place_outlined, ubicacion),
                    if (areas.isNotEmpty) _dato(Icons.square_foot, areas),
                    _dato(
                      Icons.home_work_outlined,
                      [
                        i.usoActual,
                        if (i.anioConstruccion != null)
                          'Año ${i.anioConstruccion}',
                      ].join(' · '),
                    ),
                    if (i.nombreCliente != null)
                      _dato(Icons.person_outline, i.nombreCliente!),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _Etiqueta(
                          '${i.totalExpedientes} expediente${i.totalExpedientes == 1 ? '' : 's'}',
                          TC.blue,
                          claro: true,
                        ),
                        const SizedBox(width: 6),
                        if (i.esComparable)
                          const _Etiqueta(
                            'Comparable',
                            Color(0xFF2563EB),
                            claro: true,
                          ),
                        if (!i.tieneUbicacion)
                          const _Etiqueta(
                            'Sin ubicación',
                            Color(0xFFD08A1E),
                            claro: true,
                          ),
                        const Spacer(),
                        if ((i.esComparable
                                ? i.valorReferenciaDop
                                : i.ultimoValorTasacionDop) !=
                            null)
                          Text(
                            formatoDop(
                              i.esComparable
                                  ? i.valorReferenciaDop
                                  : i.ultimoValorTasacionDop,
                            ),
                            style: TextStyle(
                              color: TC.text,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                      ],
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

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto, this.color, {this.icon, this.claro = false});

  final String texto;
  final Color color;
  final IconData? icon;
  final bool claro;

  @override
  Widget build(BuildContext context) {
    final fg = claro ? color : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: claro ? color.withValues(alpha: 0.14) : color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            texto,
            style: TextStyle(
              color: fg,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
