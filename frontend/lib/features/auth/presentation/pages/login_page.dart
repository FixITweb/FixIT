import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';
import '../../../../shared/widgets/fixit_ui.dart';
import '../../../../core/theme/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  bool _showPassword = false;
  bool _isUpdatingLocation = false;
  // Set when sign-up sent the user here; a new worker still has to set up a profession.
  bool _justRegistered = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && !_justRegistered) {
      _justRegistered = true;
      usernameController.text = args['username'] ?? '';
    }
  }

  Future<void> _showLocationSettingsDialog() async {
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

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Location Access"),
        content: const Text(
          "Please enable location services and allow permission to improve nearby service matching.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Skip"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await Geolocator.openLocationSettings();
            },
            child: const Text("Open settings"),
          ),
        ],
      ),
    );
  }

  Future<Position?> _requestLocationAfterLogin() async {
    if (kIsWeb) {
      try {
        return await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
      } catch (_) {
        await _showLocationSettingsDialog();
        return null;
      }
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      await _showLocationSettingsDialog();
      return null;
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await _showLocationSettingsDialog();
      return null;
    }

    return Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  Future<void> _captureAndSaveLocationIfMissing() async {
    final repo = context.read<AuthBloc>().repo;
    late final Map<String, dynamic> profile;
    try {
      profile = await repo.getProfile();
    } on Exception catch (error) {
      debugPrint('Skipping location sync because profile load failed: $error');
      return;
    }
    final hasLocation =
        profile['latitude'] != null && profile['longitude'] != null;

    if (hasLocation) {
      return;
    }

    if (!mounted) return;
    setState(() => _isUpdatingLocation = true);

    try {
      final position = await _requestLocationAfterLogin();
      if (position != null) {
        await repo.updateLocation(position.latitude, position.longitude);
      }
    } catch (_) {
      // Non-blocking: login navigation should continue even if location update fails.
    } finally {
      if (mounted) {
        setState(() => _isUpdatingLocation = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthSuccess) {
            SharedPreferences.getInstance().then((prefs) {
              prefs.setString('role', state.role);
            });
            _captureAndSaveLocationIfMissing().whenComplete(() {
              if (!mounted) return;
              if (state.role == 'worker') {
                Navigator.pushReplacementNamed(context,
                    _justRegistered ? '/worker-profession-setup' : '/worker-home');
              } else {
                Navigator.pushReplacementNamed(context, '/customer-home');
              }
            });
          } else if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          }
        },
        builder: (context, state) {
          final busy = state is AuthLoading || _isUpdatingLocation;
          final scheme = Theme.of(context).colorScheme;
          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FadeSlideIn(
                        child: HeroPanel(
                          padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FixLogo(light: true, size: 24),
                              const SizedBox(height: 22),
                              Text(
                                _justRegistered ? 'Account created!' : 'Welcome back',
                                style: AppTheme.brandHeaderTitleStyle.copyWith(fontSize: 28),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _justRegistered
                                    ? 'Sign in to get started.'
                                    : 'Trusted local technicians, a tap away.',
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      FadeSlideIn(
                        index: 1,
                        child: SectionCard(
                          padding: const EdgeInsets.all(20),
                          child: AutofillGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextField(
                                  controller: usernameController,
                                  autofillHints: const [AutofillHints.username],
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: "Username",
                                    hintText: "Enter your username",
                                    prefixIcon: Icon(Icons.person_outline_rounded),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextField(
                                  controller: passwordController,
                                  obscureText: !_showPassword,
                                  autofillHints: const [AutofillHints.password],
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => busy ? null : _submit(),
                                  decoration: InputDecoration(
                                    labelText: "Password",
                                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                                    suffixIcon: IconButton(
                                      tooltip: _showPassword ? 'Hide password' : 'Show password',
                                      icon: Icon(_showPassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined),
                                      onPressed: () => setState(() => _showPassword = !_showPassword),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 22),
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
                                        : const Text("Login", style: TextStyle(fontSize: 16)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('New to FixIT?', style: TextStyle(color: scheme.onSurfaceVariant)),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(context, '/register'),
                            child: const Text("Create Account"),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _submit() {
    final username = usernameController.text.trim();
    // Passwords are sent exactly as typed: spaces can be part of them.
    final password = passwordController.text;
    if (username.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter your username and password")),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(LoginEvent(username, password));
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}
