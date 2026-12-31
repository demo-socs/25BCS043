import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../services/booking_link_service.dart';

class BookingLinksScreen extends StatefulWidget {
  const BookingLinksScreen({super.key});

  @override
  State<BookingLinksScreen> createState() => _BookingLinksScreenState();
}

class _BookingLinksScreenState extends State<BookingLinksScreen> {
  final _nameController = TextEditingController();
  final _slugController = TextEditingController();
  List<BookingLink> _links = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final links = await BookingLinkService.instance.links();
    if (!mounted) return;
    setState(() {
      _links = links;
      _loading = false;
    });
  }

  Future<void> _create() async {
    setState(() => _error = null);
    try {
      final link = await BookingLinkService.instance.create(
        hostName: _nameController.text,
        slug: _slugController.text,
      );
      if (!mounted) return;
      setState(() {
        _links.add(link);
        _nameController.clear();
        _slugController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Personalized reservation URL created.')),
      );
    } on BookingLinkException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } on Exception catch (_) {
      if (!mounted) return;
      setState(() => _error = 'The reservation URL could not be saved.');
    }
  }

  Future<void> _delete(BookingLink link) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete reservation URL?'),
        content: Text('Delete /book/${link.slug}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await BookingLinkService.instance.delete(link.id);
    if (!mounted) return;
    setState(() {
      _links.removeWhere((item) => item.id == link.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking links'),
        centerTitle: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [colors.primary, colors.tertiary],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personalized reservation URL',
                        style: TextStyle(
                          color: colors.onPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create a custom booking address for your meeting page.',
                        style: TextStyle(color: colors.onPrimary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                TextField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Host display name',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _slugController,
                  decoration: const InputDecoration(
                    labelText: 'Custom slug',
                    prefixText: '/book/',
                    helperText: '3–30 lowercase letters, numbers, or hyphens',
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: TextStyle(color: colors.error)),
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _create,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                  ),
                  icon: const Icon(Icons.link_rounded),
                  label: const Text('Create reservation URL'),
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Local demo URLs only. No public domain, hosting, '
                    'routing, or internet resolution is configured.',
                    style: TextStyle(color: colors.onErrorContainer),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Your reservation URLs',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 10),
                if (_links.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      'No personalized reservation URLs created.',
                      style: TextStyle(color: colors.onSurfaceVariant),
                    ),
                  )
                else
                  for (final link in _links)
                    _BookingLinkCard(
                      link: link,
                      onDelete: () => _delete(link),
                    ),
              ],
            ),
    );
  }
}

class _BookingLinkCard extends StatelessWidget {
  const _BookingLinkCard({
    required this.link,
    required this.onDelete,
  });

  final BookingLink link;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            link.hostName,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 5),
          SelectableText(
            link.url,
            style: TextStyle(
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                '/book/${link.slug}',
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Copy URL',
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: link.url),
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Reservation URL copied.')),
                  );
                },
                icon: const Icon(Icons.copy_rounded),
              ),
              IconButton(
                tooltip: 'Delete URL',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
