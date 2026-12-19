import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../../profile/presentation/bloc/profile_event.dart';
import '../../../../profile/presentation/bloc/profile_state.dart';
import '../../../../profile/data/repositories/profile_repository.dart';
import '../../../../profile/data/datasources/profile_api.dart';
import '../../../../../core/network/api_client.dart';
import '../../../home/presentation/widgets/bottom_nav.dart';
import '../../../../../shared/widgets/theme_toggle_button.dart';
import '../../../../../shared/widgets/fixit_ui.dart';
import '../../../../../core/error/exceptions.dart';
import '../../../../profile/data/models/profile_model.dart';

class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ProfileBloc(
        ProfileRepository(ProfileApi(ApiClient())),
      )..add(LoadProfile()),
      child: const CustomerProfileView(),
    );
  }
}

class CustomerProfileView extends StatelessWidget {
  const CustomerProfileView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
        actions: const [ThemeToggleButton()],
      ),
      body: BlocBuilder<ProfileBloc, ProfileState>(
        builder: (context, state) {
          if (state is ProfileLoading || state is ProfileInitial) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is ProfileError) {
            return EmptyView(
              icon: Icons.wifi_off_rounded,
              title: "Couldn't load your profile",
              body: state.message,
              action: FilledButton(
                onPressed: () => context.read<ProfileBloc>().add(LoadProfile()),
                child: const Text('Try again'),
              ),
            );
          }

          if (state is ProfileLoaded) {
            final profile = state.profile;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                FadeSlideIn(
                  child: ProfileHero(
                    name: profile.displayName,
                    role: profile.role,
                    memberSince: profile.createdAt,
                  ),
                ),
                const SizedBox(height: 20),
                FadeSlideIn(
                  index: 1,
                  child: MenuGroup(
                    title: 'Account',
                    children: [
                      MenuTile(icon: Icons.alternate_email_rounded, title: 'Username', subtitle: profile.username),
                      MenuTile(
                        icon: Icons.mail_outline_rounded,
                        title: 'Email',
                        subtitle: profile.email.isEmpty ? 'Not added yet' : profile.email,
                      ),
                      MenuTile(
                        icon: Icons.call_outlined,
                        title: 'Phone',
                        subtitle: profile.phoneNumber.isEmpty
                            ? 'Add it so technicians can reach you'
                            : profile.phoneNumber,
                      ),
                      MenuTile(
                        icon: Icons.edit_outlined,
                        title: 'Edit profile',
                        onTap: () => showProfileEditor(context, profile),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FadeSlideIn(
                  index: 2,
                  child: MenuGroup(
                    title: 'Activity',
                    children: [
                      MenuTile(
                        icon: Icons.event_available_rounded,
                        title: 'My bookings',
                        onTap: () => Navigator.pushReplacementNamed(context, '/bookings'),
                      ),
                      MenuTile(
                        icon: Icons.campaign_outlined,
                        title: 'My requests',
                        onTap: () => Navigator.pushReplacementNamed(context, '/requests'),
                      ),
                      MenuTile(
                        icon: Icons.notifications_none_rounded,
                        title: 'Notifications',
                        onTap: () => Navigator.pushNamed(context, '/notifications'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FadeSlideIn(
                  index: 3,
                  child: MenuGroup(
                    title: 'App',
                    children: [
                      MenuTile(
                        icon: Icons.tune_rounded,
                        title: 'Settings',
                        subtitle: 'Theme and appearance',
                        onTap: () => Navigator.pushNamed(context, '/settings'),
                      ),
                      MenuTile(
                        icon: Icons.logout_rounded,
                        title: 'Sign out',
                        danger: true,
                        onTap: () async {
                          if (!await confirmSignOut(context)) return;
                          await ApiClient.clearSession();
                          if (!context.mounted) return;
                          Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          return const SizedBox.shrink();
        },
      ),
      bottomNavigationBar: const BottomNav(currentIndex: 4),
    );
  }
}

/// Bottom sheet to change name, email and phone. Saves through the API and
/// updates the [ProfileBloc] on success.
Future<void> showProfileEditor(BuildContext context, ProfileModel profile) {
  final bloc = context.read<ProfileBloc>();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ProfileEditor(profile: profile, bloc: bloc),
  );
}

class _ProfileEditor extends StatefulWidget {
  final ProfileModel profile;
  final ProfileBloc bloc;
  const _ProfileEditor({required this.profile, required this.bloc});

  @override
  State<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<_ProfileEditor> {
  final _form = GlobalKey<FormState>();
  late final _first = TextEditingController(text: widget.profile.firstName);
  late final _last = TextEditingController(text: widget.profile.lastName);
  late final _email = TextEditingController(text: widget.profile.email);
  late final _phone = TextEditingController(text: widget.profile.phoneNumber);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final updated = await widget.bloc.repo.updateProfile({
        'first_name': _first.text.trim(),
        'last_name': _last.text.trim(),
        'email': _email.text.trim(),
        'phone_number': _phone.text.trim(),
      });
      widget.bloc.add(ProfileReplaced(updated));
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved')));
    } catch (e) {
      setState(() {
        _saving = false;
        _error = userMessage(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Edit profile', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: TextFormField(controller: _first, decoration: const InputDecoration(labelText: 'First name'), textInputAction: TextInputAction.next)),
                const SizedBox(width: 12),
                Expanded(child: TextFormField(controller: _last, decoration: const InputDecoration(labelText: 'Last name'), textInputAction: TextInputAction.next)),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline_rounded)),
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty) return null;
                return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t) ? null : 'Enter a valid email';
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone', prefixIcon: Icon(Icons.call_outlined), hintText: '+251 9…'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: scheme.error, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4))
                  : const Text('Save changes'),
            ),
          ],
        ),
      ),
    );
  }
}
