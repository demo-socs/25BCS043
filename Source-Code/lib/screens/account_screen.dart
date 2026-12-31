import 'package:material_ui/material_ui.dart';

import '../services/account_service.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isRegistering = false;
  bool _loading = true;
  bool _submitting = false;
  Account? _account;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAccount();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadAccount() async {
    final account = await AccountService.instance.currentAccount();
    if (!mounted) return;
    setState(() {
      _account = account;
      _loading = false;
    });
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final account = _isRegistering
          ? await AccountService.instance.register(
              displayName: _nameController.text,
              email: _emailController.text,
              password: _passwordController.text,
            )
          : await AccountService.instance.login(
              email: _emailController.text,
              password: _passwordController.text,
            );
      if (!mounted) return;
      setState(() {
        _account = account;
        _submitting = false;
      });
      _clearAuthFields();
    } on AccountException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _submitting = false;
      });
    } on Exception catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Account storage is unavailable. Try again.';
        _submitting = false;
      });
    }
  }

  void _clearAuthFields() {
    _emailController.clear();
    _nameController.clear();
    _passwordController.clear();
  }

  Future<void> _logout() async {
    await AccountService.instance.logout();
    if (!mounted) return;
    setState(() => _account = null);
  }

  Future<void> _changePassword() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentController,
              obscureText: true,
              decoration:
                  const InputDecoration(labelText: 'Current password'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'New password',
                helperText: '8+ characters, uppercase, lowercase, and number',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              '${currentController.text}\u0001${newController.text}',
            ),
            child: const Text('Change'),
          ),
        ],
      ),
    );
    currentController.dispose();
    newController.dispose();
    if (result == null) return;
    final parts = result.split('\u0001');
    try {
      final account = await AccountService.instance.changePassword(
        currentPassword: parts[0],
        newPassword: parts[1],
      );
      if (!mounted) return;
      setState(() => _account = account);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password changed.')),
      );
    } on AccountException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } on Exception catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password change failed.')),
      );
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently removes your local demo account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await AccountService.instance.deleteCurrentAccount();
      if (!mounted) return;
      setState(() => _account = null);
    } on AccountException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } on Exception catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deletion failed.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Account'),
        centerTitle: false,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _account == null
              ? _buildAuth(colors)
              : _buildAccount(colors),
    );
  }

  Widget _buildAuth(ColorScheme colors) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.errorContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              'Local demo only. Accounts and password hashes stay on this device. '
              'This is not production-secure authentication.',
              style: TextStyle(color: colors.onErrorContainer),
            ),
          ),
          const SizedBox(height: 24),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Sign in')),
              ButtonSegment(value: true, label: Text('Create account')),
            ],
            selected: {_isRegistering},
            onSelectionChanged: (selection) {
              setState(() {
                _isRegistering = selection.first;
                _error = null;
              });
            },
          ),
          const SizedBox(height: 24),
          if (_isRegistering)
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Name',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
          if (_isRegistering) const SizedBox(height: 14),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _passwordController,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: const InputDecoration(
              labelText: 'Password',
              prefixIcon: Icon(Icons.lock_outline_rounded),
              helperText: _isRegistering
                  ? '8+ characters, uppercase, lowercase, and number'
                  : null,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(
              _error!,
              style: TextStyle(color: colors.error),
            ),
          ],
          const SizedBox(height: 22),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_isRegistering ? 'Create account' : 'Sign in'),
          ),
        ],
      ),
    );
  }

  Widget _buildAccount(ColorScheme colors) {
    final account = _account!;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [colors.primary, colors.tertiary],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: colors.onPrimary,
                foregroundColor: colors.primary,
                child: Text(
                  account.displayName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.displayName,
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      account.email,
                      style: TextStyle(color: colors.onPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Account management',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 10),
        ListTile(
          leading: const Icon(Icons.lock_reset_rounded),
          title: const Text('Change password'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: _changePassword,
        ),
        ListTile(
          leading: const Icon(Icons.logout_rounded),
          title: const Text('Sign out'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: _logout,
        ),
        const Divider(),
        ListTile(
          leading: Icon(Icons.delete_outline_rounded, color: colors.error),
          title: Text(
            'Delete account',
            style: TextStyle(color: colors.error),
          ),
          trailing: Icon(Icons.chevron_right_rounded, color: colors.error),
          onTap: _deleteAccount,
        ),
        const SizedBox(height: 24),
        Text(
          'Local demo account. For production, connect a hosted auth provider '
          'or a custom secure backend with server-side password verification.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
