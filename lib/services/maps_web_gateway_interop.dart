import 'dart:js_interop';

import '../utils/maps_loader.dart';
import 'mapa_service.dart';
import 'mapa_service_web.dart';

@JS('google.maps.importLibrary')
external JSPromise<JSObject> _importarBiblioteca(JSString nome);

extension type _PlacesLibrary(JSObject _) implements JSObject {
  external _PlaceClass get Place;
}

extension type _PlaceClass(JSObject _) implements JSObject {
  external JSPromise<_PlaceResponse> searchByText(JSObject request);
}

extension type _PlaceResponse(JSObject _) implements JSObject {
  external JSArray<_Place>? get places;
}

extension type _Place(JSObject _) implements JSObject {
  external JSString? get id;
  external JSString? get displayName;
  external JSString? get formattedAddress;
  external _LatLng? get location;
}

extension type _LatLng(JSObject _) implements JSObject {
  external JSNumber lat();
  external JSNumber lng();
}

extension type _RoutesLibrary(JSObject _) implements JSObject {
  external _RouteClass get Route;
}

extension type _RouteClass(JSObject _) implements JSObject {
  external JSPromise<_RouteResponse> computeRoutes(JSObject request);
}

extension type _RouteResponse(JSObject _) implements JSObject {
  external JSArray<_Route>? get routes;
}

extension type _Route(JSObject _) implements JSObject {
  external JSNumber? get distanceMeters;
  external JSNumber? get durationMillis;
  external JSArray<_LatLngAltitude>? get path;
}

extension type _LatLngAltitude(JSObject _) implements JSObject {
  external JSNumber get lat;
  external JSNumber get lng;
}

MapsWebGateway criarMapsWebGateway() => const _GoogleMapsWebGateway();

class _GoogleMapsWebGateway implements MapsWebGateway {
  const _GoogleMapsWebGateway();

  Future<JSObject> _biblioteca(String nome) async {
    if (!await carregarMaps()) {
      throw const MapaServiceException(
        'Não foi possível carregar o Google Maps. Confira a chave Web.',
      );
    }
    return _importarBiblioteca(nome.toJS).toDart;
  }

  @override
  Future<List<Map<String, Object?>>> buscar(Map<String, Object?> dados) async {
    final lib = _PlacesLibrary(await _biblioteca('places'));
    final resposta = await lib.Place.searchByText(dados.jsify() as JSObject)
        .toDart;
    final locais = resposta.places?.toDart ?? [];
    return locais.take(10).map((local) {
      final posicao = local.location;
      return <String, Object?>{
        'id': local.id?.toDart,
        'displayName': local.displayName?.toDart,
        'formattedAddress': local.formattedAddress?.toDart,
        'location': posicao == null ? null : {
          'lat': posicao.lat().toDartDouble,
          'lng': posicao.lng().toDartDouble,
        },
      };
    }).toList(growable: false);
  }

  @override
  Future<List<Map<String, Object?>>> rotas(Map<String, Object?> dados) async {
    final lib = _RoutesLibrary(await _biblioteca('routes'));
    final resposta = await lib.Route.computeRoutes(dados.jsify() as JSObject)
        .toDart;
    final rotas = resposta.routes?.toDart ?? [];
    return rotas.take(1).map((rota) {
      final pontos = rota.path?.toDart;
      if (pontos != null && pontos.length > 100000) {
        throw const FormatException('Trajeto excessivo.');
      }
      return <String, Object?>{
        'distanceMeters': rota.distanceMeters?.toDartDouble,
        'durationMillis': rota.durationMillis?.toDartDouble,
        'path': pontos?.map((ponto) => {
          'lat': ponto.lat.toDartDouble,
          'lng': ponto.lng.toDartDouble,
        }).toList(growable: false),
      };
    }).toList(growable: false);
  }
}
