import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:queuebites/services/queue_api.dart';

void main() {
  group('HttpQueueApi', () {
    test('loads active services from the versioned endpoint', () async {
      final api = HttpQueueApi(
        baseUrl: 'http://localhost:5000/api/v1',
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/services');
          return http.Response(
            jsonEncode([
              {'id': 3, 'name': 'Hot meals', 'avg_minutes': 15, 'active': true},
            ]),
            200,
          );
        }),
      );

      final services = await api.getServices();

      expect(services, hasLength(1));
      expect(services.single.name, 'Hot meals');
      expect(services.single.averageMinutes, 15);
      api.close();
    });

    test('creates a ticket with the expected API fields', () async {
      final api = HttpQueueApi(
        baseUrl: 'http://localhost:5000/api/v1/',
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/api/v1/tickets');
          expect(jsonDecode(request.body), {
            'name': 'Alex Student',
            'email': 'alex@example.test',
            'service_id': 3,
            'pickup': 'Eat here',
            'dietary_note': 'No peanuts',
            'priority': false,
          });
          return http.Response(jsonEncode(_ticketJson()), 201);
        }),
      );

      final ticket = await api.createTicket(
        name: 'Alex Student',
        email: 'alex@example.test',
        serviceId: 3,
        pickup: 'Eat here',
        dietaryNote: 'No peanuts',
        priority: false,
      );

      expect(ticket.id, 204);
      expect(ticket.position, 2);
      expect(ticket.inLine, 5);
      api.close();
    });

    test('shows API field errors instead of a generic failure', () async {
      final api = HttpQueueApi(
        baseUrl: 'http://localhost:5000/api/v1',
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'title': 'Invalid ticket.',
              'status': 422,
              'errors': {'email': 'Enter a valid email address.'},
            }),
            422,
          ),
        ),
      );

      await expectLater(
        api.getTicket(204),
        throwsA(
          isA<QueueApiException>().having(
            (error) => error.message,
            'message',
            'email: Enter a valid email address.',
          ),
        ),
      );
      api.close();
    });
  });
}

Map<String, Object?> _ticketJson() => {
  'id': 204,
  'status': 'waiting',
  'service_id': 3,
  'service': 'Hot meals',
  'priority': false,
  'pickup': 'Eat here',
  'position': 2,
  'in_line': 5,
  'created_at': '2026-11-25T10:00:00',
  'called_at': null,
};
