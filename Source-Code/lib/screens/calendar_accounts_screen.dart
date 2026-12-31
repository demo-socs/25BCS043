import 'package:material_ui/material_ui.dart';

import '../services/calendar_connection_service.dart';

class CalendarAccountsScreen extends StatefulWidget {
  const CalendarAccountsScreen({super.key});

  @override
  State<CalendarAccountsScreen> createState() =>
      _CalendarAccountsScreenState();
}

class _CalendarAccountsScreenState extends State<CalendarAccountsScreen> {
  List<CalendarConnection> _connections = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final connections =
        await CalendarConnectionService.instance.connections();
    if (!mounted) return;
    setState(() {
      _connections = connections;
      _loading = false;
    });
  }

  Future<void> _connect(CalendarProvider provider) async {
    final controller = TextEditingController();
    final email = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Connect ${_providerName(provider)}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Calendar account email',
            prefixIcon: Icon(Icons.email_outlined),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Connect'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (email == null) return;
    try {
      final connection =
          await CalendarConnectionService.instance.connect(
        provider: provider,
        email: email,
      );
      if (!mounted) return;
      setState(() {
        _connections.add(connection);
        _error = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_providerName(provider)} account added to demo connections.',
          ),
        ),
      );
    } on CalendarConnectionException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } on Exception catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Connection could not be saved.');
    }
  }

  Future<void> _disconnect(CalendarConnection connection) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disconnect account?'),
        content: Text(
          'Remove ${connection.email} from Calendarcraft demo connections?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await CalendarConnectionService.instance.disconnect(connection.id);
    if (!mounted) return;
    setState(() {
      _connections.removeWhere((item) => item.id == connection.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar accounts'),
        centerTitle: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    'Local demo connections only. Google OAuth and Apple '
                    'CalDAV credentials are not configured, so no real '
                    'calendar data is read or synchronized.',
                    style: TextStyle(color: colors.onErrorContainer),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Connect an account',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                _ProviderCard(
                  name: 'Google Calendar',
                  icon: Icons.g_mobiledata,
                  color: const Color(0xFF4285F4),
                  onConnect: () => _connect(CalendarProvider.google),
                ),
                const SizedBox(height: 12),
                _ProviderCard(
                  name: 'Apple Calendar',
                  icon: Icons.phone_iphone_rounded,
                  color: const Color(0xFF111111),
                  onConnect: () => _connect(CalendarProvider.apple),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(_error!, style: TextStyle(color: colors.error)),
                ],
                const SizedBox(height: 28),
                Text(
                  'Connected accounts',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                if (_connections.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      'No calendar accounts connected.',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  )
                else
                  for (final connection in _connections)
                    _ConnectedAccount(
                      connection: connection,
                      onDisconnect: () => _disconnect(connection),
                    ),
              ],
            ),
    );
  }

  String _providerName(CalendarProvider provider) {
    return provider == CalendarProvider.google
        ? 'Google Calendar'
        : 'Apple Calendar';
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({
    required this.name,
    required this.icon,
    required this.color,
    required this.onConnect,
  });

  final String name;
  final IconData icon;
  final Color color;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          FilledButton(onPressed: onConnect, child: const Text('Connect')),
        ],
      ),
    );
  }
}

class _ConnectedAccount extends StatelessWidget {
  const _ConnectedAccount({
    required this.connection,
    required this.onDisconnect,
  });

  final CalendarConnection connection;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final providerName = connection.provider == CalendarProvider.google
        ? 'Google Calendar'
        : 'Apple Calendar';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_month_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  providerName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  connection.email,
                  style: TextStyle(
                    color:
                        Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Disconnect',
            onPressed: onDisconnect,
            icon: const Icon(Icons.link_off_rounded),
          ),
        ],
      ),
    );
  }
}
