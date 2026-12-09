/// Centralized route names for Strangler-Fig GetX named navigation.
///
/// Other legacy screens can continue using their existing navigation until
/// each feature is migrated to Clean Architecture.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
}