import 'package:material_ui/material_ui.dart';

import '../../../domain/expedientes/expediente_detalle.dart';
import '../../../domain/inmuebles/inmueble.dart';
import '../../inmuebles/presentation/inmueble_utils.dart';

class InformeTasacionVistaPrevia extends StatelessWidget {
  const InformeTasacionVistaPrevia({
    super.key,
    required this.expediente,
    required this.inmueble,
  });

  final ExpedienteDetalle expediente;
  final InmuebleDetalle inmueble;

  static const _ink = Color(0xFF1E3045);
  static const _muted = Color(0xFF607083);
  static const _line = Color(0xFFE0E6EC);
  static const _accent = Color(0xFF1B4D72);

  String _text(String? value) =>
      value == null || value.trim().isEmpty ? 'No registrado' : value.trim();

  String _date(DateTime? date) =>
      date == null ? 'No registrada' : formatoFecha(date);

  @override
  Widget build(BuildContext context) {
    final cliente = expediente.cliente;
    final nombreCliente = cliente.razonSocial?.trim().isNotEmpty == true
        ? cliente.razonSocial!
        : cliente.nombreCompleto;
    final direccion = [
      inmueble.direccion,
      inmueble.sector,
      inmueble.ciudad,
      inmueble.provincia,
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(', ');
    final grupos = <String, List<InmuebleDato>>{};
    for (final dato in inmueble.datos) {
      final grupo = dato.grupo?.trim();
      grupos.putIfAbsent(
        grupo == null || grupo.isEmpty ? 'Características adicionales' : grupo,
        () => [],
      ).add(dato);
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: _line),
            boxShadow: const [
              BoxShadow(
                color: Color(0x120E2941),
                blurRadius: 18,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final narrow = constraints.maxWidth < 600;
              return Padding(
                padding: EdgeInsets.all(narrow ? 20 : 42),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(narrow),
                    const SizedBox(height: 32),
                    Text(
                      'INFORME DE TASACIÓN',
                      style: TextStyle(
                        color: _ink,
                        fontSize: narrow ? 22 : 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      _text(inmueble.titulo),
                      style: const TextStyle(
                        color: _accent,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _text(direccion),
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _notice(),
                    const SizedBox(height: 28),
                    _sectionTitle('01', 'Identificación del expediente'),
                    _grid([
                      ('Expediente', expediente.codigo),
                      ('Servicio', expediente.tipoServicio.label),
                      ('Solicitante', nombreCliente),
                      (
                        cliente.tipoDocumento.label,
                        _text(cliente.numeroDocumento),
                      ),
                      ('Recepción', _date(expediente.fechaRecepcionUtc)),
                      ('Fecha de tasación', _date(expediente.fechaTasacion)),
                      (
                        'Tasador',
                        _text(expediente.tasador?.nombreCompleto),
                      ),
                      ('Estado del expediente', expediente.estado.label),
                    ], narrow),
                    _sectionTitle('02', 'Identificación y ubicación del inmueble'),
                    _grid([
                      ('Tipo de inmueble', inmueble.tipo.label),
                      ('Uso actual', _text(inmueble.usoActual)),
                      ('Dirección', _text(direccion)),
                      ('Dirección verificada', _text(inmueble.direccionGoogle)),
                      ('Coordenadas', _text(inmueble.coordenadas)),
                      ('Área de terreno', formatoArea(inmueble.areaTerreno)),
                      ('Área construida', formatoArea(inmueble.areaConstruida)),
                      (
                        'Año de construcción',
                        inmueble.anioConstruccion?.toString() ?? 'No registrado',
                      ),
                    ], narrow),
                    _sectionTitle('03', 'Datos registrales y catastrales'),
                    if (inmueble.campos.isEmpty)
                      _empty('No hay datos registrales o catastrales disponibles.')
                    else
                      _grid([
                        for (final entry in inmueble.campos.entries)
                          (
                            InmuebleDetalle.camposTexto[entry.key] ?? entry.key,
                            entry.value,
                          ),
                      ], narrow),
                    _sectionTitle('04', 'Características del inmueble'),
                    if (grupos.isEmpty)
                      _empty('No hay características capturadas.')
                    else
                      for (final grupo in grupos.entries) ...[
                        Text(
                          grupo.key.toUpperCase(),
                          style: const TextStyle(
                            color: _accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        _grid([
                          for (final dato in grupo.value)
                            (
                              dato.nombre,
                              '${_text(dato.valor)}${dato.validado ? '' : ' · Pendiente de validar'}',
                            ),
                        ], narrow),
                      ],
                    _sectionTitle('05', 'Resultado de la valoración'),
                    _valuation(),
                    if (expediente.observaciones?.trim().isNotEmpty == true) ...[
                      _sectionTitle('06', 'Observaciones'),
                      Text(
                        expediente.observaciones!,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    ],
                    const SizedBox(height: 30),
                    const Divider(color: _line),
                    const SizedBox(height: 10),
                    const Text(
                      'Las fotografías y los documentos disponibles se muestran en los anexos del expediente.',
                      style: TextStyle(color: _muted, fontSize: 10, height: 1.5),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Vista preliminar del expediente ${expediente.codigo} · Sin firma digital',
                      style: const TextStyle(color: _muted, fontSize: 10),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header(bool narrow) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 20,
    runSpacing: 14,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/toruka_logo.png',
            width: 40,
            height: 40,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TORUKA',
                style: TextStyle(
                  color: _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              Text(
                'TASACIONES INMOBILIARIAS',
                style: TextStyle(color: _muted, fontSize: 9, letterSpacing: .6),
              ),
            ],
          ),
        ],
      ),
      Column(
        crossAxisAlignment:
            narrow ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          const Text(
            'EXPEDIENTE',
            style: TextStyle(
              color: _muted,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: .7,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            expediente.codigo,
            style: const TextStyle(
              color: _ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ],
  );

  Widget _notice() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xFFF2F6F9),
      border: Border.all(color: const Color(0xFFDCE7EF)),
      borderRadius: BorderRadius.circular(4),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.description_outlined, color: _accent, size: 18),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Vista preliminar sin firma digital. Los datos pendientes de validar se identifican en el informe.',
            style: TextStyle(color: _ink, fontSize: 11, height: 1.45),
          ),
        ),
      ],
    ),
  );

  Widget _sectionTitle(String number, String title) => Padding(
    padding: const EdgeInsets.only(top: 25, bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              number,
              style: const TextStyle(
                color: _accent,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: const TextStyle(
                  color: _ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        const Divider(height: 1, color: _line),
      ],
    ),
  );

  Widget _grid(List<(String, String)> fields, bool narrow) => LayoutBuilder(
    builder: (context, constraints) {
      final width =
          narrow ? constraints.maxWidth : (constraints.maxWidth - 20) / 2;
      return Wrap(
        spacing: 20,
        runSpacing: 13,
        children: [
          for (final field in fields)
            SizedBox(
              width: width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    field.$1.toUpperCase(),
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _text(field.$2),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );

  Widget _valuation() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFFF2F6F9),
      border: Border.all(color: const Color(0xFFDCE7EF)),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'VALOR DE TASACIÓN REGISTRADO',
          style: TextStyle(
            color: _muted,
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: .6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          expediente.valorTasacionDop == null
              ? 'Pendiente de registro'
              : 'RD\$ ${expediente.valorTasacionDop!.toStringAsFixed(2)}',
          style: const TextStyle(
            color: _accent,
            fontSize: 23,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _empty(String message) => Text(
    message,
    style: const TextStyle(color: _muted, fontSize: 11, height: 1.5),
  );
}
