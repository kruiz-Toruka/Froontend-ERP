import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/clientes/cliente_api_service.dart';
import '../../../domain/clientes/cliente.dart';

String formatoDop(double? valor) {
  if (valor == null) return '—';
  final entero = valor.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < entero.length; i++) {
    if (i > 0 && (entero.length - i) % 3 == 0) buffer.write(',');
    buffer.write(entero[i]);
  }
  return 'RD\$ $buffer';
}

String formatoArea(double? valor) {
  if (valor == null) return '—';
  final texto = valor == valor.roundToDouble()
      ? valor.toStringAsFixed(0)
      : valor.toStringAsFixed(2);
  return '$texto m²';
}

String formatoFecha(DateTime fecha) {
  final f = fecha.toLocal();
  String dos(int n) => n.toString().padLeft(2, '0');
  return '${dos(f.day)}/${dos(f.month)}/${f.year}';
}

/// Diálogo de búsqueda para elegir un cliente existente.
Future<ClienteResumen?> seleccionarCliente(
  BuildContext context, {
  required String accessToken,
}) => showDialog<ClienteResumen>(
  context: context,
  builder: (_) => _SelectorClienteDialog(accessToken: accessToken),
);

class _SelectorClienteDialog extends StatefulWidget {
  const _SelectorClienteDialog({required this.accessToken});
  final String accessToken;

  @override
  State<_SelectorClienteDialog> createState() => _SelectorClienteDialogState();
}

class _SelectorClienteDialogState extends State<_SelectorClienteDialog> {
  final _service = ClienteApiService();
  final _controller = TextEditingController();
  Timer? _debounce;
  List<ClienteResumen> _items = const [];
  bool _loading = true;
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _buscar();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _service.close();
    super.dispose();
  }

  Future<void> _buscar() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final lista = await _service.listar(
        accessToken: widget.accessToken,
        busqueda: _controller.text,
        activo: true,
        tamanoPagina: 10,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _items = lista.items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _error = 'No se pudieron cargar los clientes.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: TC.surface,
      title: Text(
        'Seleccionar cliente',
        style: TextStyle(color: TC.text, fontSize: 16),
      ),
      content: SizedBox(
        width: 420,
        height: 360,
        child: Column(
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              style: TextStyle(color: TC.text, fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Buscar por nombre, documento o correo',
                prefixIcon: Icon(Icons.search, size: 18),
                isDense: true,
              ),
              onChanged: (_) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 350), _buscar);
              },
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Text(_error!, style: TextStyle(color: TC.muted)),
                    )
                  : _items.isEmpty
                  ? Center(
                      child: Text(
                        'Sin resultados.',
                        style: TextStyle(color: TC.muted),
                      ),
                    )
                  : ListView(
                      children: [
                        for (final c in _items)
                          ListTile(
                            dense: true,
                            title: Text(
                              c.nombreCompleto,
                              style: TextStyle(color: TC.text, fontSize: 13),
                            ),
                            subtitle: Text(
                              c.numeroDocumento,
                              style: TextStyle(color: TC.soft, fontSize: 11),
                            ),
                            onTap: () => Navigator.pop(context, c),
                          ),
                      ],
                    ),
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
