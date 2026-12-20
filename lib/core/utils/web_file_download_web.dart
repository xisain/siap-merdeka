import 'dart:js_interop';
import 'dart:typed_data';

@JS('Blob')
extension type _JSBlob._(JSObject _) implements JSObject {
  external factory _JSBlob(JSArray<JSAny> parts, _JSBlobOptions options);
}

extension type _JSBlobOptions._(JSObject _) implements JSObject {
  external factory _JSBlobOptions({String type});
}

@JS('URL.createObjectURL')
external String _createObjectURL(_JSBlob blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectURL(String url);

@JS('document.createElement')
external _JSAnchorElement _createElement(String tagName);

@JS('document.body.appendChild')
external void _appendToBody(JSObject node);

extension type _JSAnchorElement._(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external set target(String value);
  external void click();
  external void remove();
}

/// Triggers a browser download for raw file bytes on Flutter Web.
bool downloadBytesOnWeb({
  required Uint8List bytes,
  required String fileName,
  required String contentType,
}) {
  final blob = _JSBlob(
    <JSAny>[bytes.toJS].toJS,
    _JSBlobOptions(type: contentType),
  );
  final objectUrl = _createObjectURL(blob);
  final anchor = _createElement('a')
    ..href = objectUrl
    ..download = fileName
    ..target = '_blank';
  _appendToBody(anchor);
  anchor.click();
  anchor.remove();
  _revokeObjectURL(objectUrl);
  return true;
}
