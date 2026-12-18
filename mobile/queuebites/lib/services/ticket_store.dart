import 'package:shared_preferences/shared_preferences.dart';

abstract interface class TicketStore {
  Future<int?> readTicketId();

  Future<void> saveTicketId(int ticketId);

  Future<void> clearTicketId();
}

class TicketStoreException implements Exception {
  const TicketStoreException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SharedPreferencesTicketStore implements TicketStore {
  static const _ticketIdKey = 'active_ticket_id';

  @override
  Future<int?> readTicketId() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getInt(_ticketIdKey);
    } catch (error) {
      throw TicketStoreException('Could not read the saved ticket: $error');
    }
  }

  @override
  Future<void> saveTicketId(int ticketId) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setInt(_ticketIdKey, ticketId);
      if (!saved) {
        throw const TicketStoreException(
          'Could not save this ticket on this device.',
        );
      }
    } on TicketStoreException {
      rethrow;
    } catch (error) {
      throw TicketStoreException('Could not save the ticket: $error');
    }
  }

  @override
  Future<void> clearTicketId() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final removed = await preferences.remove(_ticketIdKey);
      if (!removed) {
        throw const TicketStoreException('Could not clear the saved ticket.');
      }
    } on TicketStoreException {
      rethrow;
    } catch (error) {
      throw TicketStoreException('Could not clear the saved ticket: $error');
    }
  }
}
