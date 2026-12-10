import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/clientes/cliente_api_service.dart';
import '../../../domain/clientes/cliente.dart';
import '../../../domain/enums.dart';

class ClientesPage extends StatefulWidget {
  const ClientesPage({
    super.key,
    required this.accessToken,
    required this.onOpen,
    this.service,
  });

  final String accessToken;
  final ValueChanged<String> onOpen;
  final ClienteApiService? service;

  @override
  State<ClientesPage> createState() => _ClientesPageState();
}

class _ClientesPageState extends State<ClientesPage> {
  late final ClienteApiService _service;
  late final bool _ownsService;
  final _searchController = TextEditingController();

  ClienteLista? _lista;
  bool _loading = true;
  String? _error;
  int _pagina = 1;
  int _request = 0;
  TipoCliente? _tipo;
  bool? _activo;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? ClienteApiService();
    _cargar();
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsService) _service.close();
    super.dispose();
  }

  Future<void> _cargar() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final lista = await _service.listar(
        accessToken: widget.accessToken,
        busqueda: _searchController.text,
        tipoCliente: _tipo,
        activo: _activo,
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
        _error = error is ClienteApiException
            ? 'No se pudieron cargar los clientes (${error.statusCode}).'
            : 'No se pudo conectar con el servidor.';
      });
    }
  }

  void _buscar() {
    _pagina = 1;
    _cargar();
  }

  InputDecoration _decoration(String hint, {IconData? icon}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: TC.soft, fontSize: 12),
      prefixIcon: icon == null ? null : Icon(icon, size: 17, color: TC.soft),
      filled: true,
      fillColor: TC.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: TC.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: TC.border),
      ),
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
        controller: _searchController,
        onSubmitted: (_) => _buscar(),
        style: TextStyle(color: TC.text, fontSize: 12),
        decoration: _decoration(
          'Buscar por nombre, documento o correo',
          icon: Icons.search,
        ),
      ),
    );
    final tipo = SizedBox(
      height: 38,
      width: 170,
      child: DropdownButtonFormField<TipoCliente?>(
        initialValue: _tipo,
        isExpanded: true,
        dropdownColor: TC.surface,
        style: TextStyle(color: TC.text, fontSize: 12),
        decoration: _decoration('Tipo'),
        items: [
          const DropdownMenuItem(value: null, child: Text('Todos los tipos')),
          for (final t in TipoCliente.values)
            DropdownMenuItem(value: t, child: Text(t.label)),
        ],
        onChanged: (value) {
          _tipo = value;
          _buscar();
        },
      ),
    );
    final activo = SizedBox(
      height: 38,
      width: 140,
      child: DropdownButtonFormField<bool?>(
        initialValue: _activo,
        isExpanded: true,
        dropdownColor: TC.surface,
        style: TextStyle(color: TC.text, fontSize: 12),
        decoration: _decoration('Estado'),
        items: const [
          DropdownMenuItem(value: null, child: Text('Todos')),
          DropdownMenuItem(value: true, child: Text('Activos')),
          DropdownMenuItem(value: false, child: Text('Inactivos')),
        ],
        onChanged: (value) {
          _activo = value;
          _buscar();
        },
      ),
    );
    final button = SizedBox(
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

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          labeled('Buscar clientes', search),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: labeled('Tipo de cliente', tipo)),
              const SizedBox(width: 8),
              Expanded(child: labeled('Estado', activo)),
            ],
          ),
          const SizedBox(height: 8),
          button,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: labeled('Buscar clientes', search)),
        const SizedBox(width: 8),
        SizedBox(width: 170, child: labeled('Tipo de cliente', tipo)),
        const SizedBox(width: 8),
        SizedBox(width: 140, child: labeled('Estado', activo)),
        const SizedBox(width: 8),
        button,
      ],
    );
  }

  Widget _message(String text, {bool retry = false}) {
    return Container(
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
  }

  Widget _grid(List<ClienteResumen> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width < 760 ? 1 : (width < 1180 ? 2 : 3);
        const gap = 12.0;
        final cardWidth = (width - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final c in items)
              SizedBox(
                width: cardWidth,
                child: _ClienteCard(
                  cliente: c,
                  onTap: () => widget.onOpen(c.id),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _pagination(ClienteLista lista) {
    final total = lista.totalPaginas < 1 ? 1 : lista.totalPaginas;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Página ${lista.pagina} de $total · ${lista.totalElementos} elementos',
            style: TextStyle(color: TC.muted, fontSize: 11),
          ),
        ),
        Row(
          children: [
            IconButton(
              tooltip: 'Anterior',
              onPressed: _pagina > 1 && !_loading
                  ? () {
                      _pagina--;
                      _cargar();
                    }
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              tooltip: 'Siguiente',
              onPressed: _pagina < total && !_loading
                  ? () {
                      _pagina++;
                      _cargar();
                    }
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lista = _lista;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _filters(constraints.maxWidth < 760),
          const SizedBox(height: 14),
          if (_loading && lista == null)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _message(_error!, retry: true)
          else if (lista == null || lista.items.isEmpty)
            _message('No hay clientes que coincidan con la búsqueda.')
          else ...[
            Opacity(opacity: _loading ? 0.5 : 1, child: _grid(lista.items)),
            const SizedBox(height: 10),
            _pagination(lista),
          ],
        ],
      ),
    );
  }
}

class _ClienteCard extends StatefulWidget {
  const _ClienteCard({required this.cliente, required this.onTap});

  final ClienteResumen cliente;
  final VoidCallback onTap;

  @override
  State<_ClienteCard> createState() => _ClienteCardState();
}

class _ClienteCardState extends State<_ClienteCard> {
  bool _hover = false;

  Widget _line(IconData icon, String? text) {
    if (text == null || text.isEmpty) return const SizedBox.shrink();
    return Padding(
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
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.cliente;
    final color = c.activo ? const Color(0xFF23845C) : const Color(0xFF667488);
    final initial = c.nombreCompleto.trim().isEmpty
        ? '?'
        : c.nombreCompleto.trim()[0].toUpperCase();
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _hover ? TC.surfaceAlt : TC.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _hover ? TC.blue : TC.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: TC.blue.withValues(alpha: 0.14),
                    child: Text(
                      initial,
                      style: TextStyle(
                        color: TC.blue,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c.nombreCompleto,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: TC.text,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          c.tipoCliente.label,
                          style: TextStyle(color: TC.soft, fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      c.activo ? 'Activo' : 'Inactivo',
                      style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _line(
                Icons.badge_outlined,
                '${c.tipoDocumento.label} ${c.numeroDocumento}',
              ),
              _line(Icons.mail_outline, c.correoElectronico),
              _line(Icons.phone_outlined, c.telefono),
              _line(Icons.place_outlined, c.ubicacion),
              const SizedBox(height: 10),
              Divider(height: 1, color: TC.border),
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.home_work_outlined, size: 13, color: TC.soft),
                      const SizedBox(width: 4),
                      Text(
                        '${c.cantidadInmuebles} inmuebles',
                        style: TextStyle(color: TC.muted, fontSize: 11),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.description_outlined, size: 13, color: TC.soft),
                      const SizedBox(width: 4),
                      Text(
                        '${c.cantidadDocumentos} documentos',
                        style: TextStyle(color: TC.muted, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Ver detalle',
                    style: TextStyle(
                      color: TC.blue,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 18, color: TC.blue),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
