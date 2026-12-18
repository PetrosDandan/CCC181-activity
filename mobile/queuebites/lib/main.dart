import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/queue_home_screen.dart';
import 'services/queue_api.dart';
import 'services/ticket_store.dart';
import 'theme.dart';

void main() {
  const configuredApiUrl = String.fromEnvironment('API_BASE_URL');
  runApp(
    QueueBitesApp(
      api: HttpQueueApi(
        baseUrl: apiBaseUrl(
          configuredUrl: configuredApiUrl,
          platform: defaultTargetPlatform,
        ),
      ),
      ticketStore: SharedPreferencesTicketStore(),
    ),
  );
}

class QueueBitesApp extends StatelessWidget {
  const QueueBitesApp({
    required this.api,
    required this.ticketStore,
    super.key,
  });

  final QueueApi api;
  final TicketStore ticketStore;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QueueBites',
      theme: queueBitesTheme,
      home: QueueHomeScreen(api: api, ticketStore: ticketStore),
    );
  }
}

String apiBaseUrl({
  required String configuredUrl,
  required TargetPlatform platform,
}) {
  if (configuredUrl.trim().isNotEmpty) {
    return configuredUrl.trim();
  }

  return switch (platform) {
    TargetPlatform.android => 'http://10.0.2.2:5000/api/v1',
    _ => 'http://127.0.0.1:5000/api/v1',
  };
}
