import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../../../../shared/widgets/fixit_ui.dart';
import '../../../../core/theme/app_theme.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _phoneController = TextEditingController();

  String role = 'customer';
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isFetchingLocation = false;
  final _formKey = GlobalKey<FormState>();

  Future<void> _showLocationSettingsDialog(
      {required bool permanentlyDenied}) async {
    if (!mounted) return;

    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Location is blocked in your browser. In Microsoft Edge, click the lock icon near the address bar and allow Location for this site, then refresh.",
          ),
        ),
      );
      return;
    }

    final message = permanentlyDenied
        ? "Location permission is permanently denied. Please enable it in app settings to share your location during registration."
        : "Location services are turned off. Please enable location services to share your location during registration.";

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Location Access"),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Continue without location"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              if (permanentlyDenied) {
                await Geolocator.openAppSettings();
              } else {
                await Geolocator.openLocationSettings();
              }
            },
            child: const Text("Open settings"),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    //new
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthRegistered) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Account created. Please log in.'),
                backgroundColor: Colors.green,
              ),
            );
            // Fresh stack: back from login must not return to the sign-up form.
            Navigator.pushNamedAndRemoveUntil(
              context,
              '/login',
              (route) => false,
              arguments: {'username': state.username, 'role': state.role},
            );
          } else if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          final busy = state is AuthLoading || _isFetchingLocation;
          final scheme = Theme.of(context).colorScheme;
          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FadeSlideIn(
                          child: HeroPanel(
                            padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const FixLogo(light: true, size: 22),
                                const SizedBox(height: 18),
                                Text('Create your account',
                                    style: AppTheme.brandHeaderTitleStyle.copyWith(fontSize: 26)),
                                const SizedBox(height: 6),
                                Text('Book trusted help, or earn by offering your skills.',
                                    style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 15)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        FadeSlideIn(
                          index: 1,
                          child: SectionCard(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text('I want to', style: Theme.of(context).textTheme.titleSmall),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _RoleButton(
                                        label: 'Hire help',
                                        caption: 'Customer',
                                        icon: Icons.home_repair_service_rounded,
                                        selected: role == 'customer',
                                        onTap: () => setState(() => role = 'customer'),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _RoleButton(
                                        label: 'Offer services',
                                        caption: 'Technician',
                                        icon: Icons.handyman_rounded,
                                        selected: role == 'worker',
                                        onTap: () => setState(() => role = 'worker'),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                TextFormField(
                                  controller: _usernameController,
                                  autofillHints: const [AutofillHints.newUsername],
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Username',
                                    prefixIcon: Icon(Icons.person_outline_rounded),
                                  ),
                                  validator: (v) {
                                    final t = (v ?? '').trim();
                                    if (t.isEmpty) return 'Choose a username';
                                    if (!RegExp(r'^[\w.@+-]+$').hasMatch(t)) {
                                      return 'Use letters, numbers and . _ - + @ only';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  autofillHints: const [AutofillHints.telephoneNumber],
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Phone (optional)',
                                    hintText: '+251 9…',
                                    prefixIcon: Icon(Icons.call_outlined),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  autofillHints: const [AutofillHints.newPassword],
                                  textInputAction: TextInputAction.next,
                                  decoration: InputDecoration(
                                    labelText: 'Password',
                                    helperText: 'At least 8 characters, not only numbers',
                                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                                    suffixIcon: IconButton(
                                      tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                                      icon: Icon(_obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined),
                                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                    ),
                                  ),
                                  // Same rules the server enforces (Django's validators).
                                  validator: (v) {
                                    final p = v ?? '';
                                    if (p.length < 8) return 'Use at least 8 characters';
                                    if (RegExp(r'^\d+$').hasMatch(p)) return "Can't be only numbers";
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _confirmPasswordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => busy ? null : _submit(),
                                  decoration: const InputDecoration(
                                    labelText: 'Confirm password',
                                    prefixIcon: Icon(Icons.lock_outline_rounded),
                                  ),
                                  validator: (v) =>
                                      v != _passwordController.text ? "Passwords don't match" : null,
                                ),
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: scheme.secondaryContainer.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.my_location_rounded, size: 18, color: scheme.primary),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: Text(
                                          "We'll ask for your location so we can match you with nearby services. You can skip it.",
                                          style: TextStyle(height: 1.35, fontSize: 13),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),
                                SizedBox(
                                  height: 52,
                                  child: FilledButton(
                                    onPressed: busy ? null : _submit,
                                    child: busy
                                        ? SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(strokeWidth: 2.4, color: scheme.onPrimary),
                                          )
                                        : const Text('Create Account', style: TextStyle(fontSize: 16)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Already have an account?', style: TextStyle(color: scheme.onSurfaceVariant)),
                            TextButton(
                              onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
                              child: const Text('Login'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<Position?> _getCurrentLocation() async {
    if (kIsWeb) {
      try {
        return await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);
      } catch (e) {
        await _showLocationSettingsDialog(permanentlyDenied: false);
        return null;
      }
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      return null;
    }

    if (permission == LocationPermission.deniedForever) {
      await _showLocationSettingsDialog(permanentlyDenied: true);
      return null;
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await _showLocationSettingsDialog(permanentlyDenied: false);
      return null;
    }

    return Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    final phone = _phoneController.text.trim();

    setState(() {
      _isFetchingLocation = true;
    });

    Position? position;
    try {
      position = await _getCurrentLocation();
    } catch (_) {
      position = null;
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _isFetchingLocation = false;
    });

    if (position == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text("Location not shared. You can still continue registration."),
        ),
      );
    }

    context.read<AuthBloc>().add(
          RegisterEvent(
            username,
            password,
            role,
            phone,
            latitude: position?.latitude,
            longitude: position?.longitude,
          ),
        );
  }
}

class _RoleButton extends StatelessWidget {
  final String label;
  final String caption;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _RoleButton({
    required this.label,
    required this.caption,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? scheme.secondaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 2 : 1),
        ),
        child: PressableScale(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: selected ? scheme.primary : scheme.onSurfaceVariant),
                const SizedBox(height: 10),
                Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(caption, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
