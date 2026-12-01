import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// Serves the images of the test listings from this device, over loopback.
///
/// The production screens load photos with `Image.network`, so a loopback URL
/// lets them show random generated pictures and uploaded ones unchanged,
/// without any network. Debug builds only; bound to 127.0.0.1.
class TestImageServer {
  HttpServer? _server;
  final Map<String, Uint8List> _uploaded = {};
  final Map<String, Future<Uint8List>> _generated = {};

  bool get isRunning => _server != null;

  Future<void> start() async {
    if (_server != null) return;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;
    server.listen(_serve);
  }

  Future<void> stop() async {
    final server = _server;
    _server = null;
    await server?.close(force: true);
  }

  /// URL of the image [id]. Before [start] it points nowhere, which the
  /// screens show as a broken image.
  String urlFor(String id) => 'http://127.0.0.1:${_server?.port ?? 0}/$id.png';

  /// The image id inside a URL made by [urlFor], or null for any other URL.
  String? idOf(String url) {
    final segments = Uri.tryParse(url)?.pathSegments;
    if (segments == null || segments.isEmpty) return null;
    final last = segments.last;
    return last.endsWith('.png') ? last.substring(0, last.length - 4) : null;
  }

  /// Stores an uploaded picture under [id].
  void put(String id, Uint8List bytes) => _uploaded[id] = bytes;

  void remove(String id) {
    _uploaded.remove(id);
    _generated.remove(id);
  }

  Future<Uint8List> bytesFor(String id) async =>
      _uploaded[id] ?? await _generated.putIfAbsent(id, () => generate(id));

  Future<void> _serve(HttpRequest request) async {
    try {
      final name = request.uri.pathSegments.isEmpty
          ? ''
          : request.uri.pathSegments.last;
      final id = name.endsWith('.png')
          ? name.substring(0, name.length - 4)
          : name;
      final bytes = await bytesFor(id);
      request.response
        ..headers.contentType = ContentType('image', 'png')
        ..headers.set('Cache-Control', 'max-age=31536000')
        ..add(bytes);
    } catch (_) {
      request.response.statusCode = HttpStatus.internalServerError;
    } finally {
      await request.response.close();
    }
  }

  /// A random-looking picture, always the same for the same [id].
  static Future<Uint8List> generate(String id) async {
    const width = 900.0;
    const height = 600.0;
    final random = Random(id.codeUnits.fold<int>(7, (h, c) => h * 31 + c));
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final hue = random.nextDouble() * 360;
    Color tone(double shift, double sat, double val, [double alpha = 1]) =>
        HSVColor.fromAHSV(alpha, (hue + shift) % 360, sat, val).toColor();

    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(width, height),
          [tone(0, 0.55, 0.95), tone(70, 0.65, 0.75)],
        ),
    );
    for (var i = 0; i < 9; i++) {
      final paint = Paint()
        ..color = tone(
          random.nextDouble() * 160,
          0.5,
          1,
          0.25 + random.nextDouble() * 0.3,
        );
      final center = Offset(
        random.nextDouble() * width,
        random.nextDouble() * height,
      );
      if (random.nextBool()) {
        canvas.drawCircle(center, 50 + random.nextDouble() * 150, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: center,
              width: 80 + random.nextDouble() * 260,
              height: 60 + random.nextDouble() * 200,
            ),
            const Radius.circular(24),
          ),
          paint,
        );
      }
    }
    final image = await recorder.endRecording().toImage(
      width.toInt(),
      height.toInt(),
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }
}
