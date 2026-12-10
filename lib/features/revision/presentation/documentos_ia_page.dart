import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../data/expedientes/bandeja_revision_api_service.dart'
    show Pagina;
import '../../../data/expedientes/ia_actividad_api_service.dart';
import 'paginador.dart';

class DocumentosIaPage extends StatefulWidget {
  const DocumentosIaPage({
    super.key,
    required this.accessToken,
    this.onOpen,
    this.onOpenDocumento,
    this.service,
  });

  final String accessToken;
  final void Function(String expedienteId)? onOpen;
  final void Function(String expedienteId)? onOpenDocumento;
  final IaActividadApiService? service;

  @override
  State<DocumentosIaPage> createState() => _DocumentosIaPageState();
}

class _DocumentosIaPageState extends State<DocumentosIaPage> {
  late final _service = widget.service ?? IaActividadApiService();
  IaResumen? _resumen;
  Pagina<IaExtraccionItem>? _extracciones;
  Pagina<IaTranscripcionItem>? _voz;
  bool _loading = true;
  bool _soloAtencion = false;
  int _paginaExt = 1;
  int _paginaVoz = 1;
  String? _error;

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
      final token = widget.accessToken;
      final r = await Future.wait([
        _service.resumen(token),
        _service.extracciones(
          token,
          soloAtencion: _soloAtencion,
          pagina: _paginaExt,
        ),
        _service.transcripciones(token, pagina: _paginaVoz),
      ]);
      if (mounted) {
        setState(() {
          _resumen = r[0] as IaResumen;
          _extracciones = r[1] as Pagina<IaExtraccionItem>;
          _voz = r[2] as Pagina<IaTranscripcionItem>;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is Exception
              ? e.toString().replaceFirst('Exception: ', '')
              : 'No se pudo cargar la actividad de IA.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _resumen;
    final ext = _extracciones;
    final voz = _voz;
    if (_loading && data == null) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null || data == null || ext == null || voz == null) {
      return Column(
        children: [
          Text(_error ?? 'Sin información.', style: TextStyle(color: TC.muted)),
          TextButton(onPressed: _cargar, child: const Text('Reintentar')),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Actividad de la IA: lectura de documentos y notas de voz.',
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
          spacing: 12,
          runSpacing: 12,
          children: [
            _Metrica(
              'Documentos procesados',
              '${data.documentosProcesados}',
              Icons.document_scanner_outlined,
              const Color(0xFF2870D5),
            ),
            _Metrica(
              'Documentos por validar',
              '${data.documentosConDatosPorValidar}',
              Icons.fact_check_outlined,
              const Color(0xFFE59E00),
            ),
            _Metrica(
              'Datos de baja confianza',
              '${data.datosBajaConfianza}',
              Icons.warning_amber_outlined,
              const Color(0xFFD64545),
            ),
            _Metrica(
              'Errores de OCR',
              '${data.documentosConError}',
              Icons.error_outline,
              const Color(0xFFD64545),
            ),
            _Metrica(
              'Notas de voz transcritas',
              '${data.notasDeVozTranscritas}',
              Icons.mic_none,
              const Color(0xFF1FA463),
            ),
            _Metrica(
              'Datos de voz por validar',
              '${data.datosDeVozPorValidar}',
              Icons.rule,
              const Color(0xFFE59E00),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _Titulo('Documentos leídos por OCR (${ext.totalElementos})'),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Todos'),
                selected: !_soloAtencion,
                onSelected: (_) {
                  if (!_soloAtencion) return;
                  _soloAtencion = false;
                  _paginaExt = 1;
                  _cargar();
                },
              ),
              ChoiceChip(
                label: const Text('Requieren atención'),
                selected: _soloAtencion,
                onSelected: (_) {
                  if (_soloAtencion) return;
                  _soloAtencion = true;
                  _paginaExt = 1;
                  _cargar();
                },
              ),
            ],
          ),
        ),
        if (ext.items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _soloAtencion
                  ? 'No hay documentos que requieran atención.'
                  : 'Aún no hay documentos procesados.',
              style: TextStyle(color: TC.muted),
            ),
          )
        else
          for (final e in ext.items)
            _Fila(e, widget.onOpenDocumento ?? widget.onOpen),
        Paginador(
          pagina: ext.pagina,
          totalPaginas: ext.totalPaginas,
          totalElementos: ext.totalElementos,
          onCambiar: (p) {
            _paginaExt = p;
            _cargar();
          },
        ),
        const SizedBox(height: 16),
        _Titulo('Transcripciones de notas de voz (${voz.totalElementos})'),
        if (voz.items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Aún no hay notas de voz transcritas.',
              style: TextStyle(color: TC.muted),
            ),
          )
        else
          for (final t in voz.items) _FilaVoz(t, widget.onOpen),
        Paginador(
          pagina: voz.pagina,
          totalPaginas: voz.totalPaginas,
          totalElementos: voz.totalElementos,
          onCambiar: (p) {
            _paginaVoz = p;
            _cargar();
          },
        ),
      ],
    );
  }
}

class _FilaVoz extends StatelessWidget {
  const _FilaVoz(this.item, this.onOpen);
  final IaTranscripcionItem item;
  final void Function(String expedienteId)? onOpen;

  Color get _color => switch (item.estado) {
    4 => const Color(0xFF1FA463),
    3 => const Color(0xFF2870D5),
    5 || 6 => const Color(0xFFD64545),
    _ => const Color(0xFFE59E00),
  };

  @override
  Widget build(BuildContext context) {
    final f = item.fechaCapturaUtc.toLocal();
    final fecha =
        '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year} '
        '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';
    final texto = item.estado == 6
        ? (item.error ?? 'No se pudo transcribir el audio.')
        : (item.texto?.trim().isNotEmpty == true
              ? item.texto!.trim()
              : 'Sin texto transcrito.');
    final meta = [
      fecha,
      if (item.nombreTasador != null) 'Tasador: ${item.nombreTasador}',
      if (item.duracionSegundos != null) '${item.duracionSegundos} s',
      if (item.confianzaPromedio != null)
        'Confianza ${(item.confianzaPromedio! * (item.confianzaPromedio! <= 1 ? 100 : 1)).round()}%',
      '${item.totalDatos - item.datosPendientes}/${item.totalDatos} datos validados',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen == null ? null : () => onOpen!(item.expedienteId),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: TC.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: TC.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.mic_none, color: _color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.codigoExpediente,
                      style: TextStyle(
                        color: TC.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      texto,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: TC.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(meta, style: TextStyle(color: TC.soft, fontSize: 11)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.estadoLabel,
                  style: TextStyle(
                    color: _color,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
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

class _Titulo extends StatelessWidget {
  const _Titulo(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      text,
      style: TextStyle(
        color: TC.text,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _Metrica extends StatelessWidget {
  const _Metrica(this.title, this.value, this.icon, this.color);
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TC.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: TC.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: TC.text,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(title, style: TextStyle(color: TC.muted, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila(this.item, this.onOpen);
  final IaExtraccionItem item;
  final void Function(String expedienteId)? onOpen;

  Color get _color => switch (item.estado) {
    4 => const Color(0xFF1FA463),
    3 => const Color(0xFF2870D5),
    5 || 6 => const Color(0xFFD64545),
    _ => const Color(0xFFE59E00),
  };

  @override
  Widget build(BuildContext context) {
    final detalle = item.estado == 6
        ? (item.error ?? 'No se pudo leer el documento.')
        : '${item.datosValidados}/${item.totalDatos} datos validados'
              '${item.datosBajaConfianza > 0 ? ' · ${item.datosBajaConfianza} con baja confianza' : ''}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen == null ? null : () => onOpen!(item.expedienteId),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: TC.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: TC.border),
          ),
          child: Row(
            children: [
              Icon(Icons.auto_awesome_outlined, color: _color),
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
                      item.codigoExpediente,
                      style: TextStyle(color: TC.muted, fontSize: 12),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detalle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: TC.soft, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.estadoLabel,
                  style: TextStyle(
                    color: _color,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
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
