import 'dart:io';

import 'package:dart_frog/dart_frog.dart';
import 'package:grimoji_server/config.dart';

Future<void> init(InternetAddress ip, int port) async {
  loadConfig();
}

Future<HttpServer> run(Handler handler, InternetAddress ip, int port) {
  return serve(handler, ip, port);
}
