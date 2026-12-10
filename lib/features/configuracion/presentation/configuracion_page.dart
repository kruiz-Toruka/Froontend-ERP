import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/configuracion/configuracion_api_service.dart';

// Parámetros del sistema editables por Gerencia y Desarrollador.
class ConfiguracionPage extends StatefulWidget {
  const ConfiguracionPage({super.key, required this.accessToken, this.service});
  final String accessToken;
  final ConfiguracionApiService? service;

  @override
  State<ConfiguracionPage> createState() => _ConfiguracionPageState();
}

class _ConfiguracionPageState extends State<ConfiguracionPage> {
  late final ConfiguracionApiService _service;
  final _controllers = <String, TextEditingController>{};
  List<ParametroSistema> _parametros = [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? ConfiguracionApiService();
    _cargar();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    if (widget.service == null) _service.close();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final lista = await _service.listar(widget.accessToken);
      for (final p in lista) {
        final c = _controllers.putIfAbsent(p.clave, TextEditingController.new);
        c.text = p.valor;
      }
      if (mounted) setState(() => _parametros = lista);
    } on ConfiguracionApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo cargar la configuración.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _hayCambios =>
      _parametros.any((p) => _controllers[p.clave]!.text.trim() != p.valor);

  Future<void> _guardar() async {
    setState(() => _saving = true);
    final mensajes = ScaffoldMessenger.of(context);
    try {
      for (final p in _parametros) {
        final nuevo = _controllers[p.clave]!.text.trim();
        if (nuevo != p.valor) {
          await _service.guardar(widget.accessToken, p.clave, nuevo);
        }
      }
      mensajes.showSnackBar(const SnackBar(content: Text('Configuración guardada.')));
    } on ConfiguracionApiException catch (e) {
      mensajes.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      mensajes.showSnackBar(const SnackBar(content: Text('No se pudo guardar.')));
    }
    if (mounted) {
      await _cargar();
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _parametros.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            TextButton(onPressed: _cargar, child: const Text('Reintentar')),
          ],
        ),
      );
    }
    final grupos = <String, List<ParametroSistema>>{};
    for (final p in _parametros) {
      grupos.putIfAbsent(p.grupo, () => []).add(p);
    }
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Configuración',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: TC.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Parámetros generales del sistema.',
          style: TextStyle(color: TC.muted),
        ),
        const SizedBox(height: 16),
        for (final g in grupos.entries) _grupo(g.key, g.value),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: _saving || !_hayCambios ? null : _guardar,
            icon: const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Guardando…' : 'Guardar cambios'),
          ),
        ),
      ],
    );
  }

  Widget _grupo(String nombre, List<ParametroSistema> items) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: TC.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: TC.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nombre,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: TC.text,
                ),
              ),
              const SizedBox(height: 12),
              for (final p in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    key: ValueKey(p.clave),
                    controller: _controllers[p.clave],
                    onChanged: (_) => setState(() {}),
                    keyboardType: p.esNumero
                        ? const TextInputType.numberWithOptions(decimal: true)
                        : TextInputType.text,
                    decoration: InputDecoration(
                      labelText: p.etiqueta,
                      helperText: p.descripcion,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
