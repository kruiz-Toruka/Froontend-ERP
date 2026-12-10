import 'dart:io';
import 'dart:async';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_windows/webview_windows.dart';

import '../../../core/maps/coordenadas.dart';
import '../../../core/maps/windows_map_html.dart';
import '../../../core/theme/app_theme.dart';

class ExpedienteLocationMap extends StatefulWidget {
  const ExpedienteLocationMap({
    super.key,
    required this.coordenadas,
    required this.address,
    this.height = 300,
    this.selectable = true,
    this.suggestAddress = false,
    this.points = const [],
    this.zoom = 16,
    this.onSelected,
  });

  final String? coordenadas;
  final String address;
  final double height;
  final bool selectable;
  final bool suggestAddress;
  final List<PuntoMapa> points;
  final double zoom;
  final ValueChanged<UbicacionSeleccionada>? onSelected;

  @override
  State<ExpedienteLocationMap> createState() => _ExpedienteLocationMapState();
}

class _ExpedienteLocationMapState extends State<ExpedienteLocationMap> {
  LatLng? _selected;
  UbicacionSeleccionada? _currentSelection;
  UbicacionSeleccionada? _suggestion;
  String? _suggestionError;
  GoogleMapController? _androidController;
  MapType _androidMapType = MapType.hybrid;
  int _selectionVersion = 0;
  WebviewController? _windowsController;
  StreamSubscription<dynamic>? _windowsMessageSubscription;
  bool _windowsReady = false;
  String? _windowsError;

  @override
  void initState() {
    super.initState();
    final initial = CoordenadasGeo.parse(widget.coordenadas);
    if (initial != null) {
      _selected = LatLng(initial.latitud, initial.longitud);
    }
    if (Platform.isWindows) {
      _initWindowsMap();
    } else if (Platform.isAndroid &&
        widget.selectable &&
        widget.suggestAddress &&
        initial == null) {
      _suggestAndroidAddress();
    }
  }

  @override
  void dispose() {
    _windowsMessageSubscription?.cancel();
    _windowsController?.dispose();
    _androidController?.dispose();
    super.dispose();
  }

  Future<void> _initWindowsMap() async {
    const apiKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');
    if (apiKey.isEmpty) {
      setState(() {
        _windowsError = 'Configura GOOGLE_MAPS_API_KEY para usar el mapa.';
      });
      return;
    }
    final controller = WebviewController();
    try {
      await controller.initialize();
      await controller.setBackgroundColor(Colors.transparent);
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _windowsMessageSubscription = controller.webMessage.listen(
        _handleWindowsMessage,
      );
      await controller.loadStringContent(
        windowsMapHtml(
          apiKey: apiKey,
          latitud: _selected?.latitude ?? 18.486057,
          longitud: _selected?.longitude ?? -69.931211,
          selectable: widget.selectable,
          hasLocation: _selected != null,
          suggestedAddress:
              widget.selectable && widget.suggestAddress && _selected == null
              ? widget.address
              : null,
          points: widget.points,
          zoom: widget.zoom,
        ),
      );
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _windowsController = controller;
        _windowsReady = true;
      });
    } catch (_) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _windowsError = 'No se pudo iniciar Google Maps. Verifica WebView2.';
      });
    }
  }

  void _handleWindowsMessage(dynamic message) {
    if (!mounted) return;
    if (message is Map && message['type'] == 'error') {
      final error = message['message'];
      setState(() {
        _windowsError = error is String
            ? error
            : 'No se pudo cargar Google Maps.';
      });
      return;
    }
    if (!widget.selectable) return;
    final selection = ubicacionDesdeMensajeWindows(message);
    if (selection == null) {
      if (message is Map && message['type'] == 'selection') {
        debugPrint('Google Maps: se recibió una ubicación inválida.');
      }
      return;
    }
    if (message is Map && message['type'] == 'suggestion') {
      setState(() {
        _selected = LatLng(selection.latitud, selection.longitud);
        _suggestion = _asSuggestion(selection);
      });
      return;
    }
    if (_suggestion != null) {
      setState(() {
        _selected = LatLng(selection.latitud, selection.longitud);
        _suggestion = _asSuggestion(selection);
      });
      return;
    }
    setState(() {
      _selected = LatLng(selection.latitud, selection.longitud);
      _currentSelection = selection;
      _suggestion = null;
    });
    widget.onSelected?.call(selection);
  }

  Future<void> _selectAndroid(LatLng position) async {
    if (!widget.selectable) return;
    final version = ++_selectionVersion;
    setState(() => _selected = position);
    String? address;
    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;
        final parts = <String?>[
          placemark.street,
          placemark.subLocality,
          placemark.locality,
          placemark.administrativeArea,
        ];
        address = parts
            .where((item) => item != null && item.trim().isNotEmpty)
            .map((item) => item!)
            .join(', ');
      }
    } catch (_) {}

    if (!mounted || version != _selectionVersion) return;
    final selection = UbicacionSeleccionada(
      latitud: position.latitude,
      longitud: position.longitude,
      direccionGoogle: address,
      direccion: address,
      fuenteUbicacion: 'Google Maps Android',
    );
    if (_suggestion != null) {
      setState(() => _suggestion = _asSuggestion(selection));
      return;
    }
    setState(() => _currentSelection = selection);
    widget.onSelected?.call(selection);
  }

  UbicacionSeleccionada _asSuggestion(UbicacionSeleccionada selection) {
    return UbicacionSeleccionada(
      latitud: selection.latitud,
      longitud: selection.longitud,
      altitudMetros: selection.altitudMetros,
      googlePlaceId: selection.googlePlaceId,
      direccionGoogle: selection.direccionGoogle,
      precisionUbicacionMetros: selection.precisionUbicacionMetros,
      sector: selection.sector,
      ciudad: selection.ciudad,
      provincia: selection.provincia,
      fuenteUbicacion: 'Dirección sugerida',
    );
  }

  Future<void> _suggestAndroidAddress() async {
    final version = ++_selectionVersion;
    try {
      final locations = await Geocoding().locationFromAddress(widget.address);
      if (!mounted || version != _selectionVersion) return;
      if (locations.isEmpty) {
        setState(() {
          _suggestionError = 'No se encontró la dirección. Selecciona la ubicación manualmente.';
        });
        return;
      }
      final location = locations.first;
      final position = LatLng(location.latitude, location.longitude);
      setState(() {
        _selected = position;
        _suggestion = UbicacionSeleccionada(
          latitud: position.latitude,
          longitud: position.longitude,
          fuenteUbicacion: 'Dirección sugerida',
        );
      });
      await _androidController?.animateCamera(CameraUpdate.newLatLng(position));
    } catch (_) {
      if (!mounted || version != _selectionVersion) return;
      setState(() {
        _suggestionError = 'No se pudo buscar la dirección. Selecciona la ubicación manualmente.';
      });
    }
  }

  Future<void> _useCurrentLocation() async {
    if (!widget.selectable) return;
    final version = ++_selectionVersion;
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!mounted || version != _selectionVersion) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Activa la ubicación del dispositivo.')),
      );
      return;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      if (!mounted || version != _selectionVersion) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permiso de ubicación denegado.')),
      );
      return;
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    String? address;
    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;
        final parts = <String?>[
          placemark.street,
          placemark.subLocality,
          placemark.locality,
          placemark.administrativeArea,
        ];
        address = parts
            .where((item) => item != null && item.trim().isNotEmpty)
            .map((item) => item!)
            .join(', ');
      }
    } catch (_) {}

    final selection = UbicacionSeleccionada(
      latitud: position.latitude,
      longitud: position.longitude,
      altitudMetros: position.altitude,
      precisionUbicacionMetros: position.accuracy,
      direccionGoogle: address,
      direccion: address,
      fuenteUbicacion: 'Ubicación actual',
    );
    if (!mounted || version != _selectionVersion) return;
    if (_suggestion != null) {
      setState(() {
        _selected = LatLng(position.latitude, position.longitude);
        _suggestion = _asSuggestion(selection);
      });
      return;
    }
    setState(() {
      _selected = LatLng(position.latitude, position.longitude);
      _currentSelection = selection;
      _suggestion = null;
    });
    widget.onSelected?.call(selection);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Mapa casi cuadrado: el alto sigue al ancho disponible.
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 0.0;
        return _buildMap(width.clamp(widget.height, 560.0).toDouble());
      },
    );
  }

  Widget _buildMap(double height) {
    final target = _selected ?? const LatLng(18.486057, -69.931211);

    if (Platform.isAndroid) {
      return _withSuggestion(
        SizedBox(
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              fit: StackFit.expand,
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: target,
                    zoom: widget.zoom,
                  ),
                  mapType: _androidMapType,
                  onMapCreated: (controller) {
                    _androidController = controller;
                    if (_selected != null) {
                      controller.animateCamera(
                        CameraUpdate.newLatLng(_selected!),
                      );
                    }
                  },
                  markers: {
                    if (_selected != null)
                      Marker(
                        markerId: const MarkerId('expediente-location'),
                        position: _selected!,
                      ),
                    for (final point in widget.points)
                      Marker(
                        markerId: MarkerId('point-${point.id}'),
                        position: LatLng(point.latitud, point.longitud),
                        infoWindow: InfoWindow(title: point.titulo),
                        icon: BitmapDescriptor.defaultMarkerWithHue(
                          point.color == null
                              ? BitmapDescriptor.hueAzure
                              : HSVColor.fromColor(Color(point.color!)).hue,
                        ),
                      ),
                  },
                  onTap: widget.selectable ? _selectAndroid : null,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: true,
                ),
                Positioned(
                  left: 8,
                  top: 8,
                  child: FilledButton(
                    onPressed: () => setState(() {
                      _androidMapType = _androidMapType == MapType.hybrid
                          ? MapType.normal
                          : MapType.hybrid;
                    }),
                    child: Text(
                      _androidMapType == MapType.hybrid ? 'Mapa' : 'Híbrido',
                    ),
                  ),
                ),
                if (widget.selectable)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: FilledButton.icon(
                      onPressed: _useCurrentLocation,
                      icon: const Icon(Icons.my_location, size: 16),
                      label: const Text('Mi ubicación'),
                    ),
                  ),
                if (widget.selectable)
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 8,
                    child: _SelectionSummary(
                      selection: _suggestion ?? _currentSelection,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return _withSuggestion(
      SizedBox(
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_windowsError != null)
                _MapFallbackMessage(message: _windowsError!)
              else if (!_windowsReady)
                const Center(child: CircularProgressIndicator())
              else
                Webview(_windowsController!),
              if (_windowsError == null && _windowsReady)
                const Positioned(right: 8, top: 8, child: _ZoomHint()),
              if (widget.selectable && _windowsError == null)
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: _SelectionSummary(
                    selection: _suggestion ?? _currentSelection,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _withSuggestion(Widget map) {
    if (_suggestion == null && _suggestionError == null) return map;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        map,
        const SizedBox(height: 8),
        if (_suggestion != null) ...[
          Text(
            'Ubicación aproximada a partir de la dirección. Revísala antes de guardar.',
            style: TextStyle(color: TC.muted, fontSize: 11),
          ),
          Text(
            _suggestion!.direccionGoogle ?? widget.address,
            style: TextStyle(color: TC.text, fontSize: 11),
          ),
          if (widget.selectable)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: () => widget.onSelected?.call(_suggestion!),
                child: const Text('Confirmar ubicación'),
              ),
            ),
        ] else
          Text(
            _suggestionError!,
            style: TextStyle(color: TC.muted, fontSize: 11),
          ),
      ],
    );
  }
}

class _ZoomHint extends StatelessWidget {
  const _ZoomHint();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xCC0F172A),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.mouse_outlined, size: 14, color: Colors.white),
            SizedBox(width: 6),
            Text(
              'Shift + rueda del mouse para acercar o alejar',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapFallbackMessage extends StatelessWidget {
  const _MapFallbackMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TC.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.map_outlined, color: TC.soft, size: 30),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: TC.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectionSummary extends StatelessWidget {
  const _SelectionSummary({required this.selection});

  final UbicacionSeleccionada? selection;

  @override
  Widget build(BuildContext context) {
    if (selection == null) {
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xF2FFFFFF),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text(
          'Selecciona un punto en el mapa.',
          style: TextStyle(color: Color(0xFF64748B), fontSize: 9),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xF2FFFFFF),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '${selection!.latitud.toStringAsFixed(6)}, '
        '${selection!.longitud.toStringAsFixed(6)}'
        '${selection!.direccionGoogle == null ? '' : ' · ${selection!.direccionGoogle}'}'
        '${selection!.sector == null ? '' : ' · Sector ${selection!.sector}'}'
        '${selection!.altitudMetros == null ? '' : ' · Alt. ${selection!.altitudMetros!.toStringAsFixed(0)} m'}'
        '${selection!.precisionUbicacionMetros == null ? '' : ' · ± ${selection!.precisionUbicacionMetros!.toStringAsFixed(0)} m'}',
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Color(0xFF1E293B),
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
