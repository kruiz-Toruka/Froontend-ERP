import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/expedientes/bandeja_revision_api_service.dart';
import '../../../domain/enums.dart';

import 'paginador.dart';

// `valor` coincide con FiltroBandejaRevision en el backend.
enum _Filtro {
  porVerificar('Por verificar', 1),
  datos('Datos por validar', 2),
  rechazados('Rechazados', 3),
  validados('Validados', 4),
  todos('Todos', 5);

  const _Filtro(this.label, this.valor);
  final String label;
  final int valor;

  int contar(ResumenBandeja r) => switch (this) {
    _Filtro.porVerificar => r.porVerificar,
    _Filtro.datos => r.datosPorValidar,
    _Filtro.rechazados => r.rechazados,
    _Filtro.validados => r.validados,
    _Filtro.todos => r.todos,
  };
}

class BandejaRevisionPage extends StatefulWidget {
  const BandejaRevisionPage({
    super.key,
    required this.accessToken,
    this.onOpen,
    this.service,
  });

  final String accessToken;
  final void Function(String expedienteId)? onOpen;
  final BandejaRevisionApiService? service;

  @override
  State<BandejaRevisionPage> createState() => _BandejaRevisionPageState();
}

class _BandejaRevisionPageState extends State<BandejaRevisionPage> {
  late final _service = widget.service ?? BandejaRevisionApiService();
  BandejaRevision? _data;
  bool _loading = true;
  String? _error;
  _Filtro _filtro = _Filtro.porVerificar;
  int _pagina = 1;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void dispose() {
    if (widget.service == null) _service.close();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _service.listar(
        widget.accessToken,
        filtro: _filtro.valor,
        pagina: _pagina,
      );
      if (mounted) setState(() => _data = data);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is Exception
              ? e.toString().replaceFirst('Exception: ', '')
              : 'No se pudo cargar la bandeja.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final visibles = data?.documentos.items ?? const <BandejaRevisionItem>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Documentos que requieren revisión o verificación.',
                style: TextStyle(color: TC.muted, fontSize: 13),
              ),
            ),
            IconButton(
              tooltip: 'Actualizar',
              onPressed: _loading ? null : _cargar,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in _Filtro.values)
              ChoiceChip(
                label: Text(
                  data == null
                      ? f.label
                      : '${f.label} (${f.contar(data.resumen)})',
                ),
                selected: _filtro == f,
                onSelected: (_) {
                  if (_filtro == f) return;
                  _filtro = f;
                  _pagina = 1;
                  _cargar();
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_error != null)
          Column(
            children: [
              Text(_error!, style: TextStyle(color: TC.muted)),
              TextButton(onPressed: _cargar, child: const Text('Reintentar')),
            ],
          )
        else if (visibles.isEmpty)
          Padding(
            padding: const EdgeInsets.all(40),
            child: Center(
              child: Text(
                'No hay documentos en esta categoría.',
                style: TextStyle(color: TC.muted),
              ),
            ),
          )
        else ...[
          for (final item in visibles)
            _Fila(
              item: item,
              onTap: widget.onOpen == null
                  ? null
                  : () => widget.onOpen!(item.expedienteId),
            ),
          Paginador(
            pagina: data!.documentos.pagina,
            totalPaginas: data.documentos.totalPaginas,
            totalElementos: data.documentos.totalElementos,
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

class _Fila extends StatelessWidget {
  const _Fila({required this.item, this.onTap});
  final BandejaRevisionItem item;
  final VoidCallback? onTap;

  Color get _color => switch (item.estado) {
    EstadoDocumento.validado => const Color(0xFF1FA463),
    EstadoDocumento.rechazado => const Color(0xFFD64545),
    EstadoDocumento.recibido => const Color(0xFFE59E00),
    EstadoDocumento.pendiente => const Color(0xFF8A94A6),
  };

  @override
  Widget build(BuildContext context) {
    final fecha = item.fechaCreacionUtc.toLocal();
    final fechaTxt =
        '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: TC.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: TC.border),
          ),
          child: Row(
            children: [
              Icon(Icons.description_outlined, color: _color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.tipo.label} · ${item.nombreArchivo}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: TC.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.codigoExpediente}'
                      '${item.tituloInmueble == null ? '' : ' · ${item.tituloInmueble}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: TC.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 3),
                    if (item.nombreCliente != null)
                      Text(
                        'Cliente: ${item.nombreCliente}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: TC.muted, fontSize: 12),
                      ),
                    const SizedBox(height: 3),
                    Text(
                      'Subido $fechaTxt'
                      '${item.nombreTasador == null ? '' : ' · Tasador: ${item.nombreTasador}'}',
                      style: TextStyle(color: TC.soft, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _Etiqueta(item.estado.label, _color),
                  if (item.datosPorValidar) ...[
                    const SizedBox(height: 4),
                    const _Etiqueta('Datos por validar', Color(0xFF2870D5)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
