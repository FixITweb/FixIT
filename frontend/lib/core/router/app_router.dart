import 'package:flutter/material.dart';
import '../../features/auth/presentation/pages/splash_screen.dart';
import '../../features/auth/presentation/pages/onboarding_screen.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_screen.dart';
import '../../features/customer/home/presentation/pages/customer_home_screen.dart';
import '../../features/customer/service_detail/presentation/pages/service_detail_screen.dart';
import '../../features/customer/create_request/presentation/pages/create_request_screen.dart';
import '../../features/customer/requests/presentation/pages/requests_screen.dart';
import '../../features/search/presentation/pages/enhanced_search_screen.dart';
import '../../features/notifications/presentation/pages/notifications_screen.dart';
import '../../features/bookings/presentation/pages/bookings_screen.dart';
import '../../features/customer/profile/presentation/pages/profile_screen.dart';
import '../../features/customer/ai_guide/presentation/screens/ai_guide_screen.dart';
import '../../features/worker/onboarding/presentation/pages/worker_onboarding_screen.dart';
import '../../features/worker/onboarding/presentation/pages/worker_profession_setup_screen.dart';
import '../../features/worker/dashboard/presentation/pages/worker_dashboard_screen.dart' as worker_home;
import '../../features/worker/services/presentation/pages/worker_services_screen.dart';
import '../../features/worker/bookings/presentation/pages/worker_bookings_screen.dart';
import '../../features/worker/notifications/presentation/pages/worker_notifications_screen.dart';
import '../../features/worker/profile/presentation/pages/worker_profile_screen.dart';
import '../../features/ratings/presentation/pages/worker_ratings_page.dart';
import '../../features/settings/presentation/pages/settings_screen.dart';

class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    // Screens opened on top of another: themed fade-and-slide forward.
    Route<dynamic> open(Widget page) =>
        MaterialPageRoute(settings: settings, builder: (_) => page);
    // Top-level places (tabs, splash, login): calm cross-fade, no sideways motion.
    Route<dynamic> swap(Widget page) => _FadeThroughRoute(settings, page);

    switch (settings.name) {
      case '/':
        return swap(const SplashScreen());
      case '/onboarding':
        return swap(const OnboardingScreen());
      case '/login':
        return swap(const LoginScreen());
      case '/register':
        return open(const RegisterScreen());
      case '/customer-home':
        return swap(const CustomerHomeScreen());
      case '/service-detail':
        final serviceId = settings.arguments as String;
        return open(ServiceDetailScreen(serviceId: serviceId));
      case '/create-service':
        return open(const CreateRequestScreen());
      case '/create-request':
        return open(const CreateRequestScreen());
      case '/search':
        return open(const EnhancedSearchScreen());
      case '/requests':
        return swap(const RequestsScreen());
      case '/ai-guide':
        return swap(const AIGuideScreen());
      case '/notifications':
        return open(const NotificationsScreen());
      case '/bookings':
        return swap(const BookingsScreen());
      case '/customer-profile':
        return swap(const CustomerProfileScreen());
      case '/worker-onboarding':
        return open(const WorkerOnboardingScreen());
      case '/worker-profession-setup':
        return open(const WorkerProfessionSetupScreen());
      case '/worker-home':
        return swap(const worker_home.WorkerDashboardScreen());
      case '/worker-services':
        return swap(const WorkerServicesScreen());
      case '/worker-bookings':
        return swap(const WorkerBookingsScreen());
      case '/worker-notifications':
        return open(const WorkerNotificationsScreen());
      case '/worker-profile':
        return swap(const WorkerProfileScreen());
      case '/worker-ratings':
        final args = settings.arguments as Map<String, dynamic>?;
        return open(WorkerRatingsPage(
          workerId: args?['workerId'] ?? 0,
          workerName: args?['workerName'] ?? 'Worker',
          averageRating: args?['averageRating'] ?? 0.0,
        ));
      case '/settings':
        return open(const SettingsScreen());
      default:
        return open(const Scaffold(
          body: Center(
            child: Text('Page not found'),
          ),
        ));
    }
  }
}

/// Fades the new page in with a slight zoom (0.97 → 1), like Material's
/// fade-through. Instant when the device asks for reduced motion.
class _FadeThroughRoute extends PageRouteBuilder<dynamic> {
  _FadeThroughRoute(RouteSettings settings, Widget page)
      : super(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 280),
          reverseTransitionDuration: const Duration(milliseconds: 200),
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (context, animation, _, child) {
            if (MediaQuery.of(context).disableAnimations) return child;
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween(begin: 0.97, end: 1.0).animate(curved),
                child: child,
              ),
            );
          },
        );
}
