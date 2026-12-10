import 'package:material_ui/material_ui.dart';

class TorukaLogo extends StatelessWidget {
  const TorukaLogo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Image.asset(
        'assets/images/toruka_logo.png',
        semanticLabel: 'Logo de Toruka',
      ),
    );
  }
}
