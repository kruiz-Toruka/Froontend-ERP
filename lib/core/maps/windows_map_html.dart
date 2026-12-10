import 'dart:convert';

import 'coordenadas.dart';

UbicacionSeleccionada? ubicacionDesdeMensajeWindows(Object? message) {
  if (message is! Map ||
      (message['type'] != 'selection' && message['type'] != 'suggestion')) {
    return null;
  }
  final lat = message['lat'];
  final lng = message['lng'];
  if (lat is! num ||
      lng is! num ||
      !lat.isFinite ||
      !lng.isFinite ||
      lat < -90 ||
      lat > 90 ||
      lng < -180 ||
      lng > 180) {
    return null;
  }
  final address = message['address'];
  final placeId = message['placeId'];
  String? texto(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;
  double? numero(Object? value) =>
      value is num && value.isFinite ? value.toDouble() : null;
  return UbicacionSeleccionada(
    latitud: lat.toDouble(),
    longitud: lng.toDouble(),
    altitudMetros: numero(message['altitude']),
    googlePlaceId: texto(placeId),
    direccionGoogle: texto(address),
    precisionUbicacionMetros: numero(message['precision']),
    direccion: texto(address),
    sector: texto(message['sector']),
    ciudad: texto(message['ciudad']),
    provincia: texto(message['provincia']),
    fuenteUbicacion: 'Google Maps Windows',
  );
}

String windowsMapHtml({
  required String apiKey,
  required double latitud,
  required double longitud,
  required bool selectable,
  required bool hasLocation,
  String? suggestedAddress,
  List<PuntoMapa> points = const [],
  double zoom = 16,
}) {
  final key = Uri.encodeQueryComponent(apiKey);
  final encodedAddress = jsonEncode(suggestedAddress)
      .replaceAll('<', r'\u003c');
  final encodedPoints = jsonEncode(
    points
        .map(
          (point) => {
            'lat': point.latitud,
            'lng': point.longitud,
            'title': point.titulo,
            'color': point.color == null
                ? null
                : '#${(point.color! & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}',
          },
        )
        .toList(),
  ).replaceAll('<', r'\u003c');
  return '''
<!doctype html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <style>
    html, body, #map { height: 100%; margin: 0; }
    #search {
      position: absolute; top: 10px; left: 10px; z-index: 5;
      width: calc(100% - 20px); max-width: 420px;
    }
    gmp-place-autocomplete {
      width: 100%; border-radius: 8px; font-size: 14px;
      box-shadow: 0 2px 10px rgba(0,0,0,.18);
    }
    #error {
      display: none; position: absolute; top: 56px; left: 10px;
      z-index: 5; max-width: calc(100% - 40px); padding: 8px;
      background: white; color: #a42b32; border-radius: 8px;
      font: 13px sans-serif;
    }
  </style>
</head>
<body>
  <div id="search"></div>
  <div id="error" role="alert"></div>
  <div id="map"></div>
  <script>
    const selectable = $selectable;
    const suggestedAddress = $encodedAddress;
    const points = $encodedPoints;
    let map, marker, geocoder, elevator;
    let selectionVersion = 0;
    function showError(message) {
      const error = document.getElementById("error");
      error.textContent = message;
      error.style.display = "block";
    }
    function clearError() {
      document.getElementById("error").style.display = "none";
    }
    function reportMapError() {
      window.chrome.webview.postMessage({
        type: "error",
        message: "No se pudo cargar Google Maps. Verifica la clave, las APIs y la facturación."
      });
    }
    window.gm_authFailure = reportMapError;
    const precisionPorTipo = {
      ROOFTOP: 5, RANGE_INTERPOLATED: 25, GEOMETRIC_CENTER: 75, APPROXIMATE: 500
    };
    function geocodeAsync(request) {
      return new Promise(resolve => geocoder.geocode(request, (results, status) =>
        resolve({ results: results || [], status })));
    }
    function findComponent(results, types) {
      for (const result of results) {
        for (const type of types) {
          const found = result.address_components.find(c => c.types.includes(type));
          if (found) return found.long_name;
        }
      }
      return null;
    }
    async function elevationAt(position) {
      try {
        const response = await elevator.getElevationForLocations({ locations: [position] });
        return response.results && response.results.length ? response.results[0].elevation : null;
      } catch (error) {
        return null;
      }
    }
    // Completa dirección, sector, ciudad, provincia, altitud y precisión con Google.
    async function publish(position, options = {}) {
      const version = ++selectionVersion;
      let results = options.results;
      if (!results) {
        const geo = await geocodeAsync({ location: position });
        if (version !== selectionVersion) return;
        if (geo.status !== "OK" && geo.status !== "ZERO_RESULTS") {
          showError("No se pudo obtener la dirección. Se conservarán las coordenadas.");
        }
        results = geo.results;
      }
      const altitude = await elevationAt(position);
      if (version !== selectionVersion) return;
      const first = results.length ? results[0] : null;
      const locationType = first && first.geometry ? first.geometry.location_type : null;
      window.chrome.webview.postMessage({
        type: options.type || "selection",
        lat: position.lat(),
        lng: position.lng(),
        placeId: options.placeId || (first ? first.place_id : null),
        address: options.address || (first ? first.formatted_address : null),
        sector: findComponent(results, ["sublocality_level_1", "sublocality", "neighborhood"]),
        ciudad: findComponent(results, ["locality", "administrative_area_level_2"]),
        provincia: findComponent(results, ["administrative_area_level_1"]),
        altitude,
        precision: precisionPorTipo[locationType] ?? null
      });
    }
    function selectPoint(position) {
      marker.setPosition(position);
      marker.setVisible(true);
      clearError();
      publish(position);
    }
    // Zoom con la rueda centrado en el cursor (el de Google no lo hace dentro del WebView).
    function enableCursorZoom(mapElement) {
      let lastMouse = null;
      let lastZoomAt = 0;
      mapElement.addEventListener("mousemove", event => {
        lastMouse = { x: event.clientX, y: event.clientY };
      }, true);
      mapElement.addEventListener("wheel", event => {
        event.preventDefault();
        event.stopPropagation();
        const now = Date.now();
        if (now - lastZoomAt < 90) return;
        const delta = event.deltaY || event.deltaX;
        if (!delta) return;
        lastZoomAt = now;
        const projection = map.getProjection();
        const bounds = map.getBounds();
        const zoom = map.getZoom();
        const newZoom = Math.max(2, Math.min(21, zoom + (delta < 0 ? 1 : -1)));
        if (newZoom === zoom) return;
        if (!projection || !bounds) { map.setZoom(newZoom); return; }
        const rect = mapElement.getBoundingClientRect();
        const point = lastMouse || { x: rect.left + rect.width / 2, y: rect.top + rect.height / 2 };
        const ne = projection.fromLatLngToPoint(bounds.getNorthEast());
        const sw = projection.fromLatLngToPoint(bounds.getSouthWest());
        const fx = Math.max(0, Math.min(1, (point.x - rect.left) / rect.width));
        const fy = Math.max(0, Math.min(1, (point.y - rect.top) / rect.height));
        const cursor = { x: sw.x + fx * (ne.x - sw.x), y: ne.y + fy * (sw.y - ne.y) };
        const center = projection.fromLatLngToPoint(map.getCenter());
        const k = Math.pow(2, zoom - newZoom);
        const newCenter = projection.fromPointToLatLng(new google.maps.Point(
          cursor.x + (center.x - cursor.x) * k, cursor.y + (center.y - cursor.y) * k));
        map.setOptions({ center: newCenter, zoom: newZoom });
      }, { passive: false, capture: true });
    }
    async function initMap() {
      try {
        const center = { lat: $latitud, lng: $longitud };
        map = new google.maps.Map(document.getElementById("map"), {
          center, zoom: $zoom, mapTypeId: "hybrid", mapTypeControl: true,
          streetViewControl: false, fullscreenControl: false,
          scrollwheel: false, gestureHandling: "greedy"
        });
        enableCursorZoom(document.getElementById("map"));
        geocoder = new google.maps.Geocoder();
        elevator = new google.maps.ElevationService();
        marker = new google.maps.Marker({
          position: center, map, draggable: selectable, visible: $hasLocation
        });
        for (const point of points) {
          const pointMarker = new google.maps.Marker({
            map, position: { lat: point.lat, lng: point.lng },
            title: point.title,
            icon: point.color ? {
              path: google.maps.SymbolPath.CIRCLE, scale: 9, fillColor: point.color,
              fillOpacity: 0.95, strokeColor: "#ffffff", strokeWeight: 2
            } : undefined
          });
          const info = new google.maps.InfoWindow({
            content: document.createTextNode(point.title)
          });
          pointMarker.addListener("click", () => info.open({ map, anchor: pointMarker }));
        }
        if (!selectable) return;
        map.addListener("click", event => selectPoint(event.latLng));
        marker.addListener("dragend", () => selectPoint(marker.getPosition()));
        if (suggestedAddress) {
          const version = ++selectionVersion;
          geocoder.geocode({ address: suggestedAddress }, (results, status) => {
            if (version !== selectionVersion) return;
            if (status !== "OK" || !results || !results.length ||
                !results[0].geometry || !results[0].geometry.location) {
              showError(status === "ZERO_RESULTS"
                ? "No se encontró la dirección del inmueble. Selecciona la ubicación manualmente."
                : "No se pudo buscar la dirección. Verifica Geocoding API y la clave.");
              return;
            }
            const result = results[0];
            const position = result.geometry.location;
            marker.setPosition(position);
            marker.setVisible(true);
            map.setCenter(position);
            publish(position, { results, type: "suggestion" });
          });
        }
        try {
          const { PlaceAutocompleteElement } = await google.maps.importLibrary("places");
          const autocomplete = new PlaceAutocompleteElement();
          autocomplete.placeholder = "Buscar dirección o lugar";
          document.getElementById("search").appendChild(autocomplete);
          if (map.getBounds()) autocomplete.locationBias = map.getBounds();
          map.addListener("bounds_changed", () => {
            autocomplete.locationBias = map.getBounds();
          });
          autocomplete.addEventListener("gmp-error", () => {
            showError("No se pudo buscar lugares. Verifica Places API (New) y la clave.");
          });
          autocomplete.addEventListener("gmp-select", async ({ placePrediction }) => {
            const version = ++selectionVersion;
            clearError();
            try {
              const place = placePrediction.toPlace();
              await place.fetchFields({ fields: ["id", "location", "formattedAddress"] });
              if (version !== selectionVersion) return;
              if (!place.location) {
                showError("El lugar seleccionado no tiene coordenadas.");
                return;
              }
              map.setCenter(place.location);
              map.setZoom(16);
              marker.setPosition(place.location);
              marker.setVisible(true);
              publish(place.location, {
                placeId: place.id,
                address: place.formattedAddress
              });
            } catch (error) {
              if (version === selectionVersion) {
                showError("No se pudo obtener el lugar seleccionado. Inténtalo de nuevo.");
              }
            }
          });
        } catch (error) {
          showError("No se pudo iniciar la búsqueda. Verifica Places API (New) y la clave.");
        }
      } catch (error) {
        reportMapError();
      }
    }
  </script>
  <script src="https://maps.googleapis.com/maps/api/js?key=$key&loading=async&callback=initMap&language=es"
    async onerror="reportMapError()"></script>
</body>
</html>
''';
}
