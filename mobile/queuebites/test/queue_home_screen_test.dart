import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:queuebites/main.dart';
import 'package:queuebites/models/cafeteria_service.dart';
import 'package:queuebites/models/queue_ticket.dart';
import 'package:queuebites/services/queue_api.dart';
import 'package:queuebites/services/ticket_store.dart';

void main() {
  testWidgets('validates the join form and saves a created ticket', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _FakeQueueApi();
    final store = _MemoryTicketStore();
    await tester.pumpWidget(QueueBitesApp(api: api, ticketStore: store));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('joinQueueButton')));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(api.createCalls, 0);

    await tester.enterText(find.byKey(const Key('nameField')), 'Alex Student');
    await tester.enterText(
      find.byKey(const Key('emailField')),
      'alex@example.test',
    );
    await tester.tap(find.byKey(const Key('joinQueueButton')));
    await tester.pumpAndSettle();

    expect(api.createCalls, 1);
    expect(api.createdServiceId, 7);
    expect(store.ticketId, 204);
    expect(find.text('Your ticket #204'), findsOneWidget);
    expect(find.text('You are #1 in line for Hot meals.'), findsOneWidget);
  });

  testWidgets('restores a saved ticket and displays refreshed status', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = _FakeQueueApi()
      ..ticket = _ticket(status: 'called', position: null, inLine: null);
    final store = _MemoryTicketStore()..ticketId = 204;
    await tester.pumpWidget(QueueBitesApp(api: api, ticketStore: store));
    await tester.pumpAndSettle();

    expect(find.text('Your ticket #204'), findsOneWidget);
    await tester.tap(find.text('Track ticket'));
    await tester.pumpAndSettle();

    expect(find.text('#204'), findsOneWidget);
    expect(find.text('Called'), findsOneWidget);
    expect(
      find.text("You're up! Head to the cafeteria counter."),
      findsOneWidget,
    );
    expect(api.getTicketCalls, 2);
  });
}

class _FakeQueueApi implements QueueApi {
  int createCalls = 0;
  int getTicketCalls = 0;
  int? createdServiceId;
  QueueTicket ticket = _ticket();

  @override
  Future<List<CafeteriaService>> getServices() async => const [
    CafeteriaService(id: 7, name: 'Hot meals', averageMinutes: 15),
  ];

  @override
  Future<QueueTicket> createTicket({
    required String name,
    required String email,
    required int serviceId,
    required String pickup,
    required String dietaryNote,
    required bool priority,
  }) async {
    createCalls++;
    createdServiceId = serviceId;
    return ticket;
  }

  @override
  Future<QueueTicket> getTicket(int ticketId) async {
    getTicketCalls++;
    return ticket;
  }

  @override
  Future<QueueTicket> updateTicketStatus(int ticketId, String status) async =>
      ticket;
}

class _MemoryTicketStore implements TicketStore {
  int? ticketId;

  @override
  Future<int?> readTicketId() async => ticketId;

  @override
  Future<void> saveTicketId(int ticketId) async {
    this.ticketId = ticketId;
  }

  @override
  Future<void> clearTicketId() async {
    ticketId = null;
  }
}

QueueTicket _ticket({
  String status = 'waiting',
  int? position = 1,
  int? inLine = 3,
}) => QueueTicket(
  id: 204,
  status: status,
  serviceId: 7,
  serviceName: 'Hot meals',
  priority: false,
  pickup: 'Takeaway',
  position: position,
  inLine: inLine,
  createdAt: DateTime.utc(2026, 11, 25, 10),
);
