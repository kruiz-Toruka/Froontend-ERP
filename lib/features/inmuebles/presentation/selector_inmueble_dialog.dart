import 'dart:async';

import 'package:material_ui/material_ui.dart';
import '../../../core/widgets/imagen_red.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/expedientes/bandeja_revision_api_service.dart';
import '../../../data/inmuebles/inmueble_api_service.dart';
import '../../../domain/inmuebles/inmueble.dart';
import '../../revision/presentation/paginador.dart';

/// Diálogo para elegir un inmueble existente (con o sin expedientes).
/// Si se indica [clienteId], arranca filtrado por ese cliente.
Future<InmuebleListado?> seleccionarInmueble(
  BuildContext context, {
  required String accessToken,
  String? clienteId,
  String? clienteNombre,
  InmuebleApiService? service,
}) => showDialog<InmuebleListado>(
  context: context,
  builder: (_) => _SelectorInmuebleDialog(
    accessToken: accessToken,
    clienteId: clienteId,
    clienteNombre: clienteNombre,
    service: service,
  ),
);

class _SelectorInmuebleDialog extends StatefulWidget {
  const _SelectorInmuebleDialog({
    required this.accessToken,
    this.clienteId,
    this.clienteNombre,
    this.service,
  });

  final String accessToken;
  final String? clienteId;
  final String? clienteNombre;
  final InmuebleApiService? service;

  @override
  State<_SelectorInmuebleDialog> createState() =>
      _SelectorInmuebleDialogState();
}

class _SelectorInmuebleDialogState extends State<_SelectorInmuebleDialog> {
  late final InmuebleApiService _service;
  late final bool _ownsService;
  final _controller = TextEditingController();
  Timer? _debounce;
  Pagina<InmuebleListado>? _pagina;
  bool _loading = true;
  String? _error;
  int _request = 0;
  late bool _soloDelCliente = widget.clienteId != null;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.service == null;
    _service = widget.service ?? InmuebleApiService();
    _buscar();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    if (_ownsService) _service.close();
    super.dispose();
  }

  Future<void> _buscar({int pagina = 1}) async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final lista = await _service.listar(
        widget.accessToken,
        busqueda: _controller.text,
        clienteId: _soloDelCliente ? widget.clienteId : null,
        pagina: pagina,
        tamanoPagina: 8,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _pagina = lista.inmuebles;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _error = error is InmuebleApiException
            ? error.message
            : 'No se pudieron cargar los inmuebles.';
      });
    }
  }

  Widget _tile(InmuebleListado i) {
    final ubicacion = [
      if (i.sector != null && i.sector!.isNotEmpty) i.sector!,
      i.ciudad,
      i.provincia,
    ].join(', ');
    final sinExpedientes = i.totalExpedientes == 0;
    return ListTile(
      dense: true,
      onTap: () => Navigator.pop(context, i),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: 52,
          height: 40,
          child: i.fotoPortadaUrl == null
              ? Container(
                  color: TC.surfaceAlt,
                  child: Icon(Icons.apartment_outlined, color: TC.soft),
                )
              : imagenRed(
                  i.fotoPortadaUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(color: TC.surfaceAlt),
                ),
        ),
      ),
      title: Text(
        i.titulo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: TC.text, fontSize: 13),
      ),
      subtitle: Text(
        [
          i.tipo.label,
          ubicacion,
          if (i.nombreCliente != null) i.nombreCliente!,
        ].join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: TC.soft, fontSize: 11),
      ),
      trailing: Text(
        sinExpedientes ? 'Sin expedientes' : '${i.totalExpedientes} exp.',
        style: TextStyle(
          color: sinExpedientes ? const Color(0xFFD08A1E) : TC.muted,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pagina = _pagina;
    return AlertDialog(
      backgroundColor: TC.surface,
      title: Text(
        'Seleccionar inmueble',
        style: TextStyle(color: TC.text, fontSize: 16),
      ),
      content: SizedBox(
        width: 560,
        height: 480,
        child: Column(
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              style: TextStyle(color: TC.text, fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Buscar por título, dirección, sector o matrícula',
                prefixIcon: Icon(Icons.search, size: 18),
                isDense: true,
              ),
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 350), _buscar);
              },
            ),
            if (widget.clienteId != null)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _soloDelCliente,
                title: Text(
                  'Solo inmuebles de ${widget.clienteNombre ?? 'este cliente'}',
                  style: TextStyle(color: TC.muted, fontSize: 12),
                ),
                onChanged: (v) {
                  _soloDelCliente = v ?? true;
                  _buscar();
                },
              ),
            const SizedBox(height: 6),
            Expanded(
              child: _loading && pagina == null
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Text(_error!, style: TextStyle(color: TC.muted)),
                    )
                  : pagina == null || pagina.items.isEmpty
                  ? Center(
                      child: Text(
                        'No hay inmuebles que coincidan.',
                        style: TextStyle(color: TC.muted),
                      ),
                    )
                  : Opacity(
                      opacity: _loading ? 0.5 : 1,
                      child: ListView(
                        children: [for (final i in pagina.items) _tile(i)],
                      ),
                    ),
            ),
            if (pagina != null)
              Paginador(
                pagina: pagina.pagina,
                totalPaginas: pagina.totalPaginas,
                totalElementos: pagina.totalElementos,
                onCambiar: (p) => _buscar(pagina: p),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ],
    );
  }
}
