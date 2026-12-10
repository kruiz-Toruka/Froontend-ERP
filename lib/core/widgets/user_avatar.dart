import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../config/api_config.dart';
import '../theme/app_theme.dart';
import 'imagen_red.dart';

class UserAvatar extends StatefulWidget {
  const UserAvatar({
    super.key,
    required this.initials,
    this.imageSource,
    this.fallbackSource,
    this.renovarFoto,
    this.size = 32,
    this.radius = 8,
  });

  final String initials;
  final String? imageSource;
  final String? fallbackSource;
  final Future<String?> Function()? renovarFoto;
  final double size;
  final double radius;

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> with WidgetsBindingObserver {
  String? _source;
  Future<Uint8List?>? _image;
  Timer? _timer;
  bool _renewing = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setSource(widget.imageSource);
  }

  @override
  void didUpdateWidget(UserAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.imageSource != oldWidget.imageSource ||
        widget.fallbackSource != oldWidget.fallbackSource) {
      _setSource(widget.imageSource);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _scheduleRenewal();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _setSource(String? source, {bool renewed = false}) {
    _generation++;
    _source = source;
    final expiry = _expiry(source);
    if (expiry != null &&
        widget.renovarFoto != null &&
        !expiry.isAfter(DateTime.now().toUtc())) {
      _image = null;
    } else {
      _image = _loadFirst([source, widget.fallbackSource]);
    }
    _scheduleRenewal(renewed: renewed);
  }

  DateTime? _expiry(String? source) {
    final uri = Uri.tryParse(source ?? '');
    if (uri == null || !uri.queryParameters.containsKey('sig')) return null;
    return DateTime.tryParse(uri.queryParameters['se'] ?? '')?.toUtc();
  }

  void _scheduleRenewal({bool renewed = false}) {
    _timer?.cancel();
    final expiry = _expiry(_source);
    if (expiry == null || widget.renovarFoto == null) return;
    final delay = expiry
        .subtract(const Duration(minutes: 1))
        .difference(DateTime.now().toUtc());
    _timer = Timer(
      delay.isNegative
          ? (renewed ? const Duration(minutes: 1) : Duration.zero)
          : delay,
      _renew,
    );
  }

  Future<void> _renew() async {
    if (widget.renovarFoto == null) return;
    if (_renewing) {
      _timer = Timer(const Duration(seconds: 1), _renew);
      return;
    }
    _renewing = true;
    final generation = _generation;
    try {
      final url = await widget.renovarFoto!();
      if (!mounted || generation != _generation) return;
      setState(() => _setSource(url, renewed: true));
    } catch (error) {
      if (!mounted || generation != _generation) return;
      debugPrint('No se pudo renovar la foto de perfil.');
      _timer?.cancel();
      _timer = Timer(const Duration(minutes: 1), _renew);
    } finally {
      _renewing = false;
    }
  }

  Future<Uint8List?> _loadFirst(List<String?> sources) async {
    for (final source in sources) {
      final value = source?.trim();
      if (value == null || value.isEmpty) continue;
      try {
        if (value.startsWith('http://') ||
            value.startsWith('https://') ||
            value.startsWith('/')) {
          final url = value.startsWith('/')
              ? '${ApiConfig.baseUrl}$value'
              : value;
          final bytes = await bytesImagen(
            url,
            headers: const {
              'User-Agent':
                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) Toruka/1.0',
              'Accept': 'image/avif,image/webp,image/png,image/jpeg,image/*',
            },
          );
          if (bytes != null) return bytes;
        } else {
          final raw = value.startsWith('data:')
              ? value.substring(value.indexOf(',') + 1)
              : value;
          return base64Decode(raw);
        }
      } catch (_) {
        debugPrint('No se pudo cargar una imagen de perfil.');
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: widget.size,
      height: widget.size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: TC.dark ? const Color(0xFF2B3A55) : const Color(0xFFE8EEF8),
        borderRadius: BorderRadius.circular(widget.radius),
      ),
      child: Text(
        widget.initials,
        style: TextStyle(
          color: TC.dark ? Colors.white : const Color(0xFF17335F),
          fontSize: widget.size * .38,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    if (_image == null) return fallback;
    return FutureBuilder<Uint8List?>(
      future: _image,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) return fallback;
        return ClipRRect(
          borderRadius: BorderRadius.circular(widget.radius),
          child: Image.memory(
            bytes,
            width: widget.size,
            height: widget.size,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => fallback,
          ),
        );
      },
    );
  }
}
