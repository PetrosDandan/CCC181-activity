import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/cafeteria_service.dart';
import '../models/queue_ticket.dart';

abstract interface class QueueApi {
  Future<List<CafeteriaService>> getServices();

  Future<QueueTicket> createTicket({
    required String name,
    required String email,
    required int serviceId,
    required String pickup,
    required String dietaryNote,
    required bool priority,
  });

  Future<QueueTicket> getTicket(int ticketId);

  Future<QueueTicket> updateTicketStatus(int ticketId, String status);
}

class QueueApiException implements Exception {
  const QueueApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class HttpQueueApi implements QueueApi {
  HttpQueueApi({
    required String baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 12),
  }) : _baseUri = _normalizeBaseUri(baseUrl),
       _client = client ?? http.Client();

  final Uri _baseUri;
  final http.Client _client;
  final Duration timeout;

  static Uri _normalizeBaseUri(String baseUrl) {
    final parsed = Uri.tryParse(baseUrl.trim());
    if (parsed == null ||
        (parsed.scheme != 'http' && parsed.scheme != 'https') ||
        parsed.host.isEmpty) {
      throw ArgumentError.value(baseUrl, 'baseUrl', 'Must be an HTTP(S) URL.');
    }

    final path = parsed.path.endsWith('/') ? parsed.path : '${parsed.path}/';
    return parsed.replace(path: path, query: null, fragment: null);
  }

  Uri _endpoint(String resource) => _baseUri.resolve(resource);

  @override
  Future<List<CafeteriaService>> getServices() async {
    final response = await _send(() => _client.get(_endpoint('services')));
    final decoded = _decodeResponse(response);
    if (decoded is! List) {
      throw const QueueApiException(
        'The server returned an invalid services list.',
      );
    }

    try {
      return decoded
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException('Invalid service response.');
            }
            return CafeteriaService.fromJson(item);
          })
          .toList(growable: false);
    } on FormatException {
      throw const QueueApiException('The server returned an invalid service.');
    }
  }

  @override
  Future<QueueTicket> createTicket({
    required String name,
    required String email,
    required int serviceId,
    required String pickup,
    required String dietaryNote,
    required bool priority,
  }) async {
    final response = await _send(
      () => _client.post(
        _endpoint('tickets'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'service_id': serviceId,
          'pickup': pickup,
          'dietary_note': dietaryNote,
          'priority': priority,
        }),
      ),
    );
    return _ticketFromResponse(response);
  }

  @override
  Future<QueueTicket> getTicket(int ticketId) async {
    final response = await _send(
      () => _client.get(_endpoint('tickets/$ticketId')),
    );
    return _ticketFromResponse(response);
  }

  @override
  Future<QueueTicket> updateTicketStatus(int ticketId, String status) async {
    final response = await _send(
      () => _client.patch(
        _endpoint('tickets/$ticketId'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'status': status}),
      ),
    );
    return _ticketFromResponse(response);
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request().timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw _apiError(response);
      }
      return response;
    } on http.ClientException {
      throw const QueueApiException(
        'Could not connect to QueueBites. Check the server and network.',
      );
    } on TimeoutException {
      throw const QueueApiException(
        'The server took too long to respond. Please try again.',
      );
    }
  }

  QueueTicket _ticketFromResponse(http.Response response) {
    final decoded = _decodeResponse(response);
    if (decoded is! Map<String, dynamic>) {
      throw const QueueApiException('The server returned an invalid ticket.');
    }

    try {
      return QueueTicket.fromJson(decoded);
    } on FormatException {
      throw const QueueApiException('The server returned an invalid ticket.');
    }
  }

  Object? _decodeResponse(http.Response response) {
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const QueueApiException(
        'The server returned an unreadable response.',
      );
    }
  }

  QueueApiException _apiError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final title = decoded['title'];
        final errors = decoded['errors'];
        if (errors is Map<String, dynamic> && errors.isNotEmpty) {
          final details = errors.entries
              .where((entry) => entry.value is String)
              .map((entry) => '${entry.key}: ${entry.value}')
              .join('\n');
          if (details.isNotEmpty) {
            return QueueApiException(details, statusCode: response.statusCode);
          }
        }
        if (title is String && title.isNotEmpty) {
          return QueueApiException(title, statusCode: response.statusCode);
        }
      }
    } on FormatException {
      return QueueApiException(
        'Request failed (${response.statusCode}).',
        statusCode: response.statusCode,
      );
    }
    return QueueApiException(
      'Request failed (${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }

  void close() => _client.close();
}
