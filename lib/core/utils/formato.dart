String formatoDop(num? valor) {
  if (valor == null) return 'RD\$ —';
  final negativo = valor < 0;
  final partes = valor.abs().toStringAsFixed(2).split('.');
  final entero = partes[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return '${negativo ? '-' : ''}RD\$ $entero.${partes[1]}';
}

const _meses = [
  'Ene',
  'Feb',
  'Mar',
  'Abr',
  'May',
  'Jun',
  'Jul',
  'Ago',
  'Sep',
  'Oct',
  'Nov',
  'Dic',
];

String mesCorto(int mes) => _meses[(mes - 1).clamp(0, 11)];

String fechaCorta(DateTime utc) {
  final f = utc.toLocal();
  return '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';
}
