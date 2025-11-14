import 'dart:io';

class HttpConfig {
  static HttpClient createHttpClient() {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 30);
    client.idleTimeout = const Duration(seconds: 30);
    // Untuk development, izinkan sertifikat yang tidak valid
    client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
    return client;
  }
}
