import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/cafeteria_service.dart';
import '../models/queue_ticket.dart';
import '../services/queue_api.dart';
import '../services/ticket_store.dart';
import '../theme.dart';
import 'ticket_screen.dart';

class QueueHomeScreen extends StatefulWidget {
  const QueueHomeScreen({
    required this.api,
    required this.ticketStore,
    super.key,
  });

  final QueueApi api;
  final TicketStore ticketStore;

  @override
  State<QueueHomeScreen> createState() => _QueueHomeScreenState();
}

class _QueueHomeScreenState extends State<QueueHomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _dietaryNoteController = TextEditingController();

  List<CafeteriaService> _services = const [];
  int? _selectedServiceId;
  String _pickup = 'Takeaway';
  bool _priority = false;
  bool _loadingServices = true;
  bool _submitting = false;
  bool _restoringTicket = true;
  String? _servicesError;
  String? _submitError;
  String? _restoreError;
  int? _savedTicketId;
  QueueTicket? _savedTicket;

  @override
  void initState() {
    super.initState();
    unawaited(_loadServices());
    unawaited(_restoreSavedTicket());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _dietaryNoteController.dispose();
    super.dispose();
  }

  Future<void> _loadServices() async {
    setState(() {
      _loadingServices = true;
      _servicesError = null;
    });
    try {
      final services = await widget.api.getServices();
      if (!mounted) return;
      setState(() {
        _services = services;
        if (!services.any((service) => service.id == _selectedServiceId)) {
          _selectedServiceId = services.isEmpty ? null : services.first.id;
        }
        _loadingServices = false;
      });
    } on QueueApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _servicesError = error.message;
        _loadingServices = false;
      });
    }
  }

  Future<void> _restoreSavedTicket() async {
    setState(() {
      _restoringTicket = true;
      _restoreError = null;
    });
    try {
      final ticketId = await widget.ticketStore.readTicketId();
      if (!mounted) return;
      if (ticketId == null) {
        setState(() {
          _savedTicketId = null;
          _savedTicket = null;
          _restoringTicket = false;
        });
        return;
      }

      setState(() => _savedTicketId = ticketId);
      final ticket = await widget.api.getTicket(ticketId);
      if (!mounted) return;
      setState(() {
        _savedTicket = ticket;
        _restoringTicket = false;
      });
    } on TicketStoreException catch (error) {
      if (!mounted) return;
      setState(() {
        _restoreError = error.message;
        _restoringTicket = false;
      });
    } on QueueApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _restoreError = error.message;
        _restoringTicket = false;
      });
    }
  }

  Future<void> _joinQueue() async {
    if (!_formKey.currentState!.validate()) return;
    final serviceId = _selectedServiceId;
    if (serviceId == null) return;

    setState(() {
      _submitting = true;
      _submitError = null;
    });
    try {
      final ticket = await widget.api.createTicket(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        serviceId: serviceId,
        pickup: _pickup,
        dietaryNote: _dietaryNoteController.text.trim(),
        priority: _priority,
      );
      if (!mounted) return;

      String? persistenceError;
      try {
        await widget.ticketStore.saveTicketId(ticket.id);
      } on TicketStoreException catch (error) {
        persistenceError = error.message;
      }
      if (!mounted) return;
      setState(() {
        _savedTicketId = ticket.id;
        _savedTicket = ticket;
        _restoreError = persistenceError;
        _submitting = false;
      });
    } on QueueApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _submitError = error.message;
        _submitting = false;
      });
    }
  }

  Future<void> _openSavedTicket() async {
    final ticket = _savedTicket;
    if (ticket == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TicketScreen(api: widget.api, ticket: ticket),
      ),
    );
    if (mounted) await _restoreSavedTicket();
  }

  Future<void> _clearSavedTicket() async {
    try {
      await widget.ticketStore.clearTicketId();
      if (!mounted) return;
      setState(() {
        _savedTicketId = null;
        _savedTicket = null;
        _restoreError = null;
      });
    } on TicketStoreException catch (error) {
      if (!mounted) return;
      setState(() => _restoreError = error.message);
    }
  }

  Future<void> _retrySavingTicket() async {
    final ticketId = _savedTicket?.id;
    if (ticketId == null) return;
    try {
      await widget.ticketStore.saveTicketId(ticketId);
      if (!mounted) return;
      setState(() => _restoreError = null);
    } on TicketStoreException catch (error) {
      if (!mounted) return;
      setState(() => _restoreError = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: queueMaroon,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Text(
                'QB',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 11),
            const Text(
              'QueueBites',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            _WelcomePanel(),
            const SizedBox(height: 18),
            if (_restoringTicket) ...[
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              ),
            ] else if (_savedTicket != null) ...[
              _SavedTicketCard(
                ticket: _savedTicket!,
                onTap: _openSavedTicket,
                onClear: _savedTicket!.isWaiting ? null : _clearSavedTicket,
              ),
              if (_restoreError != null) ...[
                const SizedBox(height: 10),
                _NoticeCard(
                  message: _restoreError!,
                  actionLabel: 'Retry save',
                  onAction: () => unawaited(_retrySavingTicket()),
                ),
              ],
              const SizedBox(height: 18),
            ] else if (_savedTicketId != null || _restoreError != null) ...[
              _NoticeCard(
                message:
                    _restoreError ??
                    'Your saved ticket #$_savedTicketId is not available.',
                actionLabel: _savedTicketId == null ? null : 'Try again',
                onAction: _savedTicketId == null
                    ? null
                    : () => unawaited(_restoreSavedTicket()),
              ),
              const SizedBox(height: 18),
            ],
            _JoinQueueCard(
              formKey: _formKey,
              nameController: _nameController,
              emailController: _emailController,
              dietaryNoteController: _dietaryNoteController,
              services: _services,
              selectedServiceId: _selectedServiceId,
              pickup: _pickup,
              priority: _priority,
              loadingServices: _loadingServices,
              servicesError: _servicesError,
              submitting: _submitting,
              submitError: _submitError,
              onServiceChanged: (id) => setState(() => _selectedServiceId = id),
              onPickupChanged: (pickup) => setState(() => _pickup = pickup),
              onPriorityChanged: (priority) =>
                  setState(() => _priority = priority),
              onRetryServices: () => unawaited(_loadServices()),
              onSubmit: _joinQueue,
            ),
            const SizedBox(height: 18),
            const Center(
              child: Text(
                'Good food, less time in line.',
                style: TextStyle(color: Color(0xFF766B68), fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomePanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: queueGold,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'CAFETERIA QUEUE',
                    style: TextStyle(
                      color: queueDeepMaroon,
                      fontSize: 10,
                      letterSpacing: 0.9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 13),
                Text(
                  'Your lunch break,\nback on track.',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    height: 1.12,
                  ),
                ),
                const SizedBox(height: 9),
                const Text(
                  'Pick a service, grab your spot, and keep an eye on your place in line.',
                  style: TextStyle(color: Color(0xFFF7E9E8), height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.ramen_dining, color: queueGold, size: 52),
        ],
      ),
    );
  }
}

class _SavedTicketCard extends StatelessWidget {
  const _SavedTicketCard({
    required this.ticket,
    required this.onTap,
    required this.onClear,
  });

  final QueueTicket ticket;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.confirmation_number, color: queueMaroon),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Your ticket #${ticket.id}',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                _StatusPill(status: ticket.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              ticket.isWaiting && ticket.position != null
                  ? 'You are #${ticket.position} in line for ${ticket.serviceName}.'
                  : '${ticket.serviceName} - ${ticket.status}',
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: onTap,
                    child: const Text('Track ticket'),
                  ),
                ),
                if (onClear != null) ...[
                  const SizedBox(width: 10),
                  IconButton(
                    tooltip: 'Clear saved ticket',
                    onPressed: onClear,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _JoinQueueCard extends StatelessWidget {
  const _JoinQueueCard({
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.dietaryNoteController,
    required this.services,
    required this.selectedServiceId,
    required this.pickup,
    required this.priority,
    required this.loadingServices,
    required this.servicesError,
    required this.submitting,
    required this.submitError,
    required this.onServiceChanged,
    required this.onPickupChanged,
    required this.onPriorityChanged,
    required this.onRetryServices,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final TextEditingController dietaryNoteController;
  final List<CafeteriaService> services;
  final int? selectedServiceId;
  final String pickup;
  final bool priority;
  final bool loadingServices;
  final String? servicesError;
  final bool submitting;
  final String? submitError;
  final ValueChanged<int?> onServiceChanged;
  final ValueChanged<String> onPickupChanged;
  final ValueChanged<bool> onPriorityChanged;
  final VoidCallback onRetryServices;
  final VoidCallback onSubmit;

  String? _requiredText(String? value, String label, int maxLength) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your $label.';
    if (text.length > maxLength) return 'Use $maxLength characters or fewer.';
    return null;
  }

  String? _validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your email address.';
    if (text.length > 120 ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Join the queue',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              const Text(
                "A few details and you're all set.",
                style: TextStyle(color: Color(0xFF766B68)),
              ),
              const SizedBox(height: 18),
              TextFormField(
                key: const Key('nameField'),
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Your name',
                  prefixIcon: Icon(Icons.person_outline),
                  counterText: '',
                ),
                validator: (value) => _requiredText(value, 'name', 80),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('emailField'),
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                maxLength: 120,
                decoration: const InputDecoration(
                  labelText: 'Email address',
                  prefixIcon: Icon(Icons.alternate_email),
                  counterText: '',
                ),
                validator: _validateEmail,
              ),
              const SizedBox(height: 12),
              if (loadingServices)
                const LinearProgressIndicator()
              else if (servicesError != null)
                _InlineError(message: servicesError!, onRetry: onRetryServices)
              else if (services.isEmpty)
                const _InlineError(
                  message: 'No cafeteria services are available right now.',
                )
              else
                DropdownButtonFormField<int>(
                  key: const Key('serviceField'),
                  initialValue: selectedServiceId,
                  decoration: const InputDecoration(
                    labelText: 'Choose a service',
                    prefixIcon: Icon(Icons.storefront_outlined),
                  ),
                  items: services
                      .map(
                        (service) => DropdownMenuItem(
                          value: service.id,
                          child: Text(service.name),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: onServiceChanged,
                  validator: (id) => id == null ? 'Choose a service.' : null,
                ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: const Key('pickupField'),
                initialValue: pickup,
                decoration: const InputDecoration(
                  labelText: 'Pickup',
                  prefixIcon: Icon(Icons.takeout_dining),
                ),
                items: const [
                  DropdownMenuItem(value: 'Takeaway', child: Text('Takeaway')),
                  DropdownMenuItem(value: 'Eat here', child: Text('Eat here')),
                ],
                onChanged: (value) {
                  if (value != null) onPickupChanged(value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('dietaryNoteField'),
                controller: dietaryNoteController,
                maxLength: 120,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Dietary note (optional)',
                  hintText: 'Anything the cafeteria should know?',
                  prefixIcon: Icon(Icons.restaurant_menu),
                  alignLabelWithHint: true,
                ),
                validator: (value) {
                  if ((value?.trim().length ?? 0) > 120) {
                    return 'Use 120 characters or fewer.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 4),
              SwitchListTile(
                key: const Key('prioritySwitch'),
                contentPadding: EdgeInsets.zero,
                value: priority,
                onChanged: onPriorityChanged,
                title: const Text(
                  'Priority lane',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('Use this only when it applies to you.'),
                secondary: const Icon(Icons.bolt, color: queueMaroon),
              ),
              if (submitError != null) ...[
                const SizedBox(height: 4),
                _InlineError(message: submitError!),
              ],
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('joinQueueButton'),
                onPressed: submitting || loadingServices || services.isEmpty
                    ? null
                    : onSubmit,
                child: submitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Get my ticket'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0ED),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Color(0xFF9B3D32), size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF7F3029)),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.message, this.actionLabel, this.onAction});

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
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
