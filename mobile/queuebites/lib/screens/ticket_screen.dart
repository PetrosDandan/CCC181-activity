import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/queue_ticket.dart';
import '../services/queue_api.dart';
import '../theme.dart';

class TicketScreen extends StatefulWidget {
  const TicketScreen({required this.api, required this.ticket, super.key});

  final QueueApi api;
  final QueueTicket ticket;

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  late QueueTicket _ticket = widget.ticket;
  Timer? _pollTimer;
  bool _refreshing = false;
  bool _updatingStatus = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 12),
      (_) => unawaited(_refreshTicket()),
    );
    unawaited(_refreshTicket());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshTicket() async {
    if (_refreshing || _updatingStatus) return;
    setState(() {
      _refreshing = true;
      _error = null;
    });
    try {
      final ticket = await widget.api.getTicket(_ticket.id);
      if (!mounted) return;
      setState(() {
        _ticket = ticket;
        _refreshing = false;
      });
      _stopPollingIfTerminal(ticket.status);
    } on QueueApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _refreshing = false;
      });
    }
  }

  Future<void> _leaveQueue() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave the queue?'),
        content: const Text(
          'Your waiting ticket will be marked as left and cannot be restored.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep my spot'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave queue'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _updatingStatus = true;
      _error = null;
    });
    try {
      final ticket = await widget.api.updateTicketStatus(_ticket.id, 'left');
      if (!mounted) return;
      setState(() {
        _ticket = ticket;
        _updatingStatus = false;
      });
      _stopPollingIfTerminal(ticket.status);
    } on QueueApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _updatingStatus = false;
      });
    }
  }

  void _stopPollingIfTerminal(String status) {
    if (status == 'served' || status == 'left' || status == 'no-show') {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusMessage = switch (_ticket.status) {
      'waiting' => "You're in line. We'll keep your place updated.",
      'called' => "You're up! Head to the cafeteria counter.",
      'served' => 'All set. Enjoy your meal!',
      'left' => 'This ticket has left the queue.',
      'no-show' => 'This ticket was marked as a no-show.',
      _ => 'Your ticket status is ${_ticket.status}.',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your ticket'),
        actions: [
          IconButton(
            tooltip: 'Refresh ticket',
            onPressed: _refreshing ? null : _refreshTicket,
            icon: _refreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _refreshTicket,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: queueDeepMaroon,
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    colors: [queueMaroon, queueDeepMaroon],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TICKET NUMBER',
                      style: TextStyle(
                        color: Color(0xFFF7E9E8),
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '#${_ticket.id}',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _StatusPill(status: _ticket.status),
                        if (_ticket.priority) ...[
                          const SizedBox(width: 8),
                          const _PriorityPill(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      statusMessage,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Queue position',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 14),
                      if (_ticket.isWaiting &&
                          _ticket.position != null &&
                          _ticket.inLine != null)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${_ticket.position}',
                              style: Theme.of(context).textTheme.displayMedium
                                  ?.copyWith(
                                    color: queueMaroon,
                                    fontWeight: FontWeight.w900,
                                  ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: 11,
                                left: 8,
                              ),
                              child: Text(
                                'of ${_ticket.inLine} waiting',
                                style: const TextStyle(
                                  color: Color(0xFF766B68),
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        )
                      else if (_ticket.isWaiting)
                        const Text('Checking your place in line...')
                      else
                        Text(_positionMessage(_ticket.status)),
                      const Divider(height: 28),
                      _TicketDetailRow(
                        icon: Icons.storefront_outlined,
                        label: 'Service',
                        value: _ticket.serviceName,
                      ),
                      const SizedBox(height: 14),
                      _TicketDetailRow(
                        icon: Icons.takeout_dining,
                        label: 'Pickup',
                        value: _ticket.pickup,
                      ),
                      const SizedBox(height: 14),
                      _TicketDetailRow(
                        icon: Icons.schedule,
                        label: 'Joined',
                        value: _formatTime(_ticket.createdAt),
                      ),
                    ],
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0ED),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Color(0xFF7F3029)),
                  ),
                ),
              ],
              if (_ticket.isWaiting) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _updatingStatus || _refreshing
                      ? null
                      : _leaveQueue,
                  icon: _updatingStatus
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.close),
                  label: Text(
                    _updatingStatus ? 'Updating...' : 'Leave the queue',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  'Ticket details refresh automatically every 12 seconds.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF766B68), fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _positionMessage(String status) => switch (status) {
  'called' => 'Please head to the counter.',
  'served' => 'You have been served.',
  'left' => 'You are no longer in line.',
  'no-show' => 'No position is available for this ticket.',
  _ => 'No position is available.',
};

String _formatTime(DateTime time) {
  final local = time.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final period = local.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}

class _TicketDetailRow extends StatelessWidget {
  const _TicketDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: queueMaroon, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Color(0xFF766B68), fontSize: 12),
              ),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, background, foreground) = switch (status) {
      'waiting' => ('Waiting', const Color(0xFFFFF1D2), queueDeepMaroon),
      'called' => ('Called', const Color(0xFFE8F2E6), const Color(0xFF315D35)),
      'served' => ('Served', const Color(0xFFE7F0F6), const Color(0xFF31536B)),
      'left' => ('Left', const Color(0xFFF0ECEB), const Color(0xFF635A57)),
      'no-show' => (
        'No-show',
        const Color(0xFFFFE6E2),
        const Color(0xFF8A352C),
      ),
      _ => (status, const Color(0xFFF0ECEB), const Color(0xFF635A57)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _PriorityPill extends StatelessWidget {
  const _PriorityPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: queueGold,
        borderRadius: BorderRadius.circular(30),
      ),
      child: const Text(
        'Priority',
        style: TextStyle(
          color: queueDeepMaroon,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}
