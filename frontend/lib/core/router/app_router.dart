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
    // Pass settings so pages can read their route arguments.
    Route<dynamic> open(Widget page) =>
        MaterialPageRoute(settings: settings, builder: (_) => page);

    switch (settings.name) {
      case '/':
        return open(const SplashScreen());
      case '/onboarding':
        return open(const OnboardingScreen());
      case '/login':
        return open(const LoginScreen());
      case '/register':
        return open(const RegisterScreen());
      case '/customer-home':
        return open(const CustomerHomeScreen());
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
        return open(const RequestsScreen());
      case '/ai-guide':
        return open(const AIGuideScreen());
      case '/notifications':
        return open(const NotificationsScreen());
      case '/bookings':
        return open(const BookingsScreen());
      case '/customer-profile':
        return open(const CustomerProfileScreen());
      case '/worker-onboarding':
        return open(const WorkerOnboardingScreen());
      case '/worker-profession-setup':
        return open(const WorkerProfessionSetupScreen());
      case '/worker-home':
        return open(const worker_home.WorkerDashboardScreen());
      case '/worker-services':
        return open(const WorkerServicesScreen());
      case '/worker-bookings':
        return open(const WorkerBookingsScreen());
      case '/worker-notifications':
        return open(const WorkerNotificationsScreen());
      case '/worker-profile':
        return open(const WorkerProfileScreen());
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

