import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

class Paginador extends StatelessWidget {
  const Paginador({
    super.key,
    required this.pagina,
    required this.totalPaginas,
    required this.totalElementos,
    required this.onCambiar,
  });

  final int pagina;
  final int totalPaginas;
  final int totalElementos;
  final void Function(int pagina) onCambiar;

  @override
  Widget build(BuildContext context) {
    if (totalPaginas <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            tooltip: 'Anterior',
            onPressed: pagina > 1 ? () => onCambiar(pagina - 1) : null,
            icon: const Icon(Icons.chevron_left),
          ),
          Text(
            'Página $pagina de $totalPaginas · $totalElementos registros',
            style: TextStyle(color: TC.muted, fontSize: 12),
          ),
          IconButton(
            tooltip: 'Siguiente',
            onPressed: pagina < totalPaginas
                ? () => onCambiar(pagina + 1)
                : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}
