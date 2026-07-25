/// Noms de routes centralises. La navigation principale utilise
/// actuellement une NavigationRail interne (voir HomeScreen), mais ces
/// constantes sont prevues pour les evolutions futures nécessitant une
/// navigation par route nommee (ex. fenêtre de détail de dump,
/// section 6 "Reverse Engineering").
class AppRoutes {
  AppRoutes._();

  static const String home = '/';
  static const String connection = '/connection';
  static const String reader = '/reader';
  static const String compare = '/compare';
  static const String history = '/history';
  static const String settings = '/settings';
}
