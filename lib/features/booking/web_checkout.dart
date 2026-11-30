import 'dart:js_interop';

@JS('sportsSyncCheckout')
external JSPromise<JSObject> _open(JSObject options);

Future<Map<dynamic, dynamic>> openWebCheckout(Map<String, dynamic> options) async {
  final response = await _open(options.jsify() as JSObject).toDart;
  return response.dartify() as Map<dynamic, dynamic>;
}
