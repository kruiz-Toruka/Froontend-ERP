import 'package:material_ui/material_ui.dart';
import '../../../core/widgets/imagen_red.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/visitas/visita_capturas_api_service.dart';

class GaleriaFotosVisita extends StatefulWidget {
  const GaleriaFotosVisita({
    super.key,
    required this.expedienteId,
    required this.visitaId,
    required this.token,
    this.service,
    this.puedeEditar = false,
    this.onPortadaCambiada,
  });
  final String expedienteId;
  final String? visitaId;
  final String token;
  final VisitaCapturasApiService? service;
  final bool puedeEditar;
  final VoidCallback? onPortadaCambiada;

  @override
  State<GaleriaFotosVisita> createState() => _GaleriaFotosVisitaState();
}

class _GaleriaFotosVisitaState extends State<GaleriaFotosVisita> {
  late final VisitaCapturasApiService _service;
  List<FotoVisita>? _fotos;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? VisitaCapturasApiService();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fotos = await _service.listarFotosExpediente(
        widget.token,
        widget.expedienteId,
      );
      if (mounted) setState(() => _fotos = fotos);
    } on CapturasException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudieron cargar las fotos.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _marcarPortada(FotoVisita foto) async {
    final visitaId = widget.visitaId;
    if (visitaId == null) return;
    try {
      await _service.marcarPortada(
        token: widget.token,
        visitaId: visitaId,
        fotoId: foto.id,
      );
      await _cargar();
      widget.onPortadaCambiada?.call();
    } on CapturasException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _ver(FotoVisita foto) async {
    final url = foto.urlTemporal;
    if (url == null) return;
    final marcar = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: InteractiveViewer(
                child: imagenRed(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(40),
                    child: Icon(Icons.broken_image_outlined, size: 40),
                  ),
                ),
              ),
            ),
            if (foto.descripcion != null && foto.descripcion!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(foto.descripcion!),
              ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Wrap(
                spacing: 8,
                children: [
                  if (widget.puedeEditar && !foto.esPortada)
                    FilledButton.icon(
                      onPressed: () => Navigator.pop(context, true),
                      icon: const Icon(Icons.star_outline, size: 16),
                      label: const Text('Usar como portada'),
                    ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cerrar'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (marcar == true) await _marcarPortada(foto);
  }

  @override
  Widget build(BuildContext context) {
    final fotos = _fotos;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            fotos == null || fotos.isEmpty
                ? 'Galería de fotos'
                : 'Galería de fotos (${fotos.length})',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const SizedBox(height: 8),
          if (_loading && fotos == null)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.redAccent))
          else if (fotos == null || fotos.isEmpty)
            Text(
              'El tasador aún no ha subido fotos.',
              style: TextStyle(color: TC.muted, fontSize: 11),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 180,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: fotos.length,
              itemBuilder: (_, index) => _Miniatura(
                foto: fotos[index],
                onTap: () => _ver(fotos[index]),
              ),
            ),
        ],
      ),
    );
  }
}

class _Miniatura extends StatelessWidget {
  const _Miniatura({required this.foto, required this.onTap});
  final FotoVisita foto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final url = foto.urlTemporal;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url == null)
              const ColoredBox(color: Colors.black12)
            else
              imagenRed(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: Colors.black12,
                  child: Icon(Icons.broken_image_outlined),
                ),
              ),
            if (foto.esPortada)
              Positioned(
                left: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.star, size: 12, color: Colors.amber),
                      SizedBox(width: 4),
                      Text(
                        'Portada',
                        style: TextStyle(fontSize: 10, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
