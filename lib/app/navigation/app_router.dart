import '../../presentation/playback/pages/full_screen_player_page.dart';
import '../../presentation/navigation/widgets/signed_in_player_shell.dart';
import '../../application/playback/stores/playback_store.dart';
import '../../application/library/stores/favorites_store.dart';
import '../../application/catalog/services/catalog_service.dart';
import '../../presentation/library/pages/playlist_detail_page.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../application/appearance/stores/appearance_store.dart';
import '../../application/auth/services/device_security_service.dart';
import '../../application/auth/services/account_service.dart';
import '../../application/auth/services/biometric_sign_in_service.dart';
import '../../application/auth/stores/session_store.dart';
import '../../application/onboarding/services/onboarding_service.dart';
import '../../presentation/auth/pages/sign_in_page.dart';
import '../../presentation/auth/pages/password_recovery_page.dart';
import '../../presentation/auth/view_models/password_recovery_view_model.dart';
import '../../presentation/auth/pages/registration_page.dart';
import '../../presentation/auth/pages/email_verification_page.dart';
import '../../presentation/auth/view_models/email_verification_view_model.dart';
import '../../presentation/auth/view_models/sign_in_view_model.dart';
import '../../presentation/profile/pages/profile_page.dart';
import '../../presentation/profile/view_models/profile_view_model.dart';
import 'signed_in_scope.dart';
import '../../presentation/onboarding/pages/onboarding_page.dart';
import '../../presentation/onboarding/pages/splash_page.dart';
import '../../presentation/onboarding/view_models/onboarding_view_model.dart';

class AppRouter {
  AppRouter({
    required this._appearanceStore,
    required this._onboardingService,
    required this._isSignedIn,
    required this._readFavoritesStore,
    required this._readCatalogService,
    required this._readPlaybackStore,
  });

  static const _onboarding = '/onboarding';
  static const _signIn = '/sign-in';
  static const _home = '/home';
  static const _profile = '/profile';
  static const _registration = '/registration';
  static const _verification = '/email-verification';

  final AppearanceStore _appearanceStore;
  final OnboardingService _onboardingService;
  final bool Function() _isSignedIn;
  final FavoritesStore Function() _readFavoritesStore;
  final CatalogService Function() _readCatalogService;
  final PlaybackStore Function() _readPlaybackStore;

  List<Route<void>> initialRoutes(String _) => [
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: Navigator.defaultRouteName),
      builder: (context) => SplashPage(
        onStart: () async {
          final session = context.read<SessionStore>();
          await _appearanceStore.load();
          await session.loadSavedSession();
          if (!context.mounted) return;
          final complete = await _onboardingService.isComplete();
          if (context.mounted) {
            _replaceCurrentRoute(context, complete ? _signIn : _onboarding);
          }
        },
      ),
    ),
  ];

  Route<void>? generateRoute(RouteSettings settings) {
    final name = settings.name;
    final destination =
        (name == _home ||
                name == _profile ||
                name == '/playlist' ||
                name == '/player') &&
            !_isSignedIn()
        ? _signIn
        : name;
    final WidgetBuilder builder;
    switch (destination) {
      case _onboarding:
        builder = (context) => ChangeNotifierProvider(
          create: (_) => OnboardingViewModel(_appearanceStore, () async {
            await _onboardingService.complete();
            if (context.mounted) _replaceCurrentRoute(context, _signIn);
          }),
          child: const OnboardingPage(),
        );
      case _signIn:
        builder = _buildSignIn;
      case '/password-recovery':
        builder = (context) => ChangeNotifierProvider(
          create: (context) =>
              PasswordRecoveryViewModel(context.read<AccountService>()),
          child: PasswordRecoveryPage(
            onReturnToSignIn: () =>
                Navigator.of(context)
                    .pushNamedAndRemoveUntil(_signIn, (_) => false),
          ),
        );
      case _registration:
        builder = (context) => RegistrationPage(
          onRegistered: (email, delay) => Navigator.of(context)
              .pushReplacementNamed(
                _verification,
                arguments: EmailVerificationArguments(
                  email,
                  resendDelay: delay,
                ),
              ),
        );
      case _verification:
        final arguments = settings.arguments;
        if (arguments is! EmailVerificationArguments) {
          return generateRoute(const RouteSettings(name: _signIn));
        }
        builder = (context) => ChangeNotifierProvider(
          create: (context) => EmailVerificationViewModel(
            context.read<AccountService>(),
            email: arguments.email,
            initialResendDelay: arguments.resendDelay,
          ),
          child: EmailVerificationPage(
            onReturnToSignIn: () =>
                Navigator.of(context)
                    .pushNamedAndRemoveUntil(_signIn, (_) => false),
          ),
        );
      case _home:
        builder = (context) => _guard(
          SignedInScope(
            onOpenPlayer: () => Navigator.of(context).pushNamed('/player'),
            onOpenProfile: () => Navigator.of(context).pushNamed(_profile),
            onOpenPlaylist: (id) =>
                Navigator.of(context).pushNamed('/playlist', arguments: id),
          ),
        );
      case '/playlist':
        final id = settings.arguments;
        if (id is! int) return null;
        builder = (context) => _guard(
          SignedInPlayerShell(
            onOpenPlayer: () => Navigator.of(context).pushNamed('/player'),
            child: PlaylistDetailPage(id: id),
          ),
        );
      case '/player':
        builder = (_) => _guard(const FullScreenPlayerPage());
      case _profile:
        builder = (context) => _guard(
          SignedInPlayerShell(
            onOpenPlayer: () => Navigator.of(context).pushNamed('/player'),
            child: ChangeNotifierProvider(
              create: (context) => ProfileViewModel(
                context.read<AccountService>(),
                context.read<DeviceSecurityService>(),
                context.read<BiometricSignInService>(),
              )..load(),
              child: const ProfilePage(),
            ),
          ),
        );
      default:
        return null;
    }
    return MaterialPageRoute<void>(
      settings: RouteSettings(name: destination, arguments: settings.arguments),
      builder: builder,
    );
  }

  Widget _guard(Widget child) => Selector<SessionStore, bool>(
    selector: (_, store) => store.isSignedIn,
    builder: (context, signedIn, _) => signedIn
        ? MultiProvider(
            providers: [
              ChangeNotifierProvider.value(value: _readFavoritesStore()),
              Provider.value(value: _readCatalogService()),
              ChangeNotifierProvider.value(value: _readPlaybackStore()),
            ],
            child: child,
          )
        : _buildSignIn(context),
  );

  Widget _buildSignIn(BuildContext context) => ChangeNotifierProvider(
    create: (context) => SignInViewModel(
      context.read<SessionStore>(),
      context.read<DeviceSecurityService>(),
    ),
    child: SignInPage(
      onSignedIn: () =>
          Navigator.of(context).pushNamedAndRemoveUntil(_home, (_) => false),
      onRecoverPassword: () =>
          Navigator.of(context).pushNamed('/password-recovery'),
      onRegister: () => Navigator.of(context).pushNamed(_registration),
      onVerificationRequired: (email) => Navigator.of(
        context,
      ).pushNamed(_verification, arguments: EmailVerificationArguments(email)),
    ),
  );

  void _replaceCurrentRoute(BuildContext context, String destination) {
    if (ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pushReplacementNamed<void, void>(destination);
    }
  }
}

class EmailVerificationArguments {
  const EmailVerificationArguments(
    this.email, {
    this.resendDelay = Duration.zero,
  });

  final String email;
  final Duration resendDelay;
}
