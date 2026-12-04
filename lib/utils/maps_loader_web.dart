import 'dart:js_interop';

@JS('treinoCarregarMaps')
external JSPromise<JSBoolean> _carregarMaps();

Future<bool> carregarMaps() async {
  try {
    return (await _carregarMaps().toDart).toDart;
  } catch (_) {
    return false;
  }
}
