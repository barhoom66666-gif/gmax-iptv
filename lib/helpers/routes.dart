part of 'helpers.dart';

const String screenSplash = "/";

const String screenDownload = "downloading";

const String screenHome = "home";
const String screenRegister = "register";
const String screenPlaylists = "playlists";
const String screenSettings = "settings";
const String screenAccount = "account";
const String screenMovies = "movies";
const String screenMoviesDetails = "movies-detail";
const String screenSeries = "series";
const String screenSerieDetails = "series-detail";
const String screenSerieSeasons = "series-seasons";
const String screenLive = "live";
const String screenLiveMore = "live-more";
const String screenArchive = "archive";
const String screenFavorites = "favorites";

const String screenMoreMovies = "more-movie";
const String screenMoreSeries = "more-series";
const String screenSeriesCategories = "categories-series";

//const String screenPlayerWeb = "player-web";
const String screenPlayerDesktop = "player-desk";
const String playerVideo = "movie-player";
const String livePlayer = "live-player";

const screenYoutube = "youtube";

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

/// Re-builds the wrapped page as soon as the language or appearance changes,
/// so the current screen updates immediately instead of on the next visit.
Widget localizedRoute(Widget Function() build) {
  return ValueListenableBuilder<String>(
    valueListenable: AppLanguage.code,
    builder: (context, _, __) {
      return ValueListenableBuilder<bool>(
        valueListenable: AppAppearance.light,
        builder: (context, __, ___) => build(),
      );
    },
  );
}

final router = GoRouter(
  navigatorKey: _rootNavigatorKey,
  routes: [
    GoRoute(
      path: "/",
      name: screenSplash,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => localizedRoute(() => const SplashScreen()),
    ),
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) {
        return BlocBuilder<AuthBloc, AuthState>(
          builder: (context, stateAuth) {
            if (stateAuth is AuthSuccess) {
              return SafeArea(
                left: !UniversalPlatform.isDesktopOrWeb,
                right: false,
                top: false,
                bottom: false,
                child: localizedRoute(
                  () => WelcomeScreen(
                    shellContext: _shellNavigatorKey.currentContext,
                    state: state,
                    child: child,
                  ),
                ),
              );
            }

            return localizedRoute(() => const RegisterPage());
          },
        );
      },
      routes: [
        GoRoute(
          path: '/$screenHome',
          name: screenHome,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) => localizedRoute(() => const HomePage()),
        ),
        GoRoute(
          path: "/$screenSeries",
          name: screenSeries,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) => localizedRoute(() => const SeriePage()),
        ),
        GoRoute(
          path: "/$screenMoviesDetails",
          name: screenMoviesDetails,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) {
            final model = state.extra as ChannelMovie;
            final channelName = state.uri.queryParameters['channel_name'] ?? "";

            return localizedRoute(() => MovieDetailsPage(
                channelMovie: model, channelName: channelName));
          },
        ),
        GoRoute(
          path: "/$screenMoreMovies",
          name: screenMoreMovies,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) {
            final id = state.uri.queryParameters['id'] ?? "";
            final name = state.uri.queryParameters['name'] ?? "";
            return localizedRoute(() => MoreMoviesPage(id: id, name: name));
          },
        ),
        GoRoute(
          path: "/$screenMoreSeries",
          name: screenMoreSeries,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) {
            final id = state.uri.queryParameters['id'] ?? "";
            final name = state.uri.queryParameters['name'] ?? "";
            return localizedRoute(() => MoreSeriesPage(id: id, name: name));
          },
        ),
        GoRoute(
          path: "/$screenSerieDetails",
          name: screenSerieDetails,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) {
            final model = state.extra as ChannelSerie;
            final channelName = state.uri.queryParameters['channel_name'] ?? "";

            return localizedRoute(() => SerieDetailsPage(
              catyName: channelName,
              channelSerie: model,
            ));
          },
        ),
        GoRoute(
          path: "/$screenLive",
          name: screenLive,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) => localizedRoute(() => const LivePage()),
        ),
        GoRoute(
          path: "/$screenLiveMore",
          name: screenLiveMore,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) {
            final id = state.uri.queryParameters['id'] ?? "";
            final name = state.uri.queryParameters['name'] ?? "";
            return localizedRoute(() => MoreLivePage(
              id: id,
              name: name,
            ));
          },
        ),
        GoRoute(
          path: "/$screenSettings",
          name: screenSettings,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) => localizedRoute(() => const SettingsPage()),
        ),
        GoRoute(
          path: "/$screenArchive",
          name: screenArchive,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) => localizedRoute(() => const ArchivePage()),
        ),
        GoRoute(
          path: "/$screenFavorites",
          name: screenFavorites,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) => localizedRoute(() => const FavoritesPage()),
        ),
        GoRoute(
          path: '/$screenMovies',
          name: screenMovies,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) => localizedRoute(() => const MoviePage()),
        ),
        GoRoute(
          path: "/$screenYoutube",
          name: screenYoutube,
          parentNavigatorKey: _shellNavigatorKey,
          builder: (context, state) => localizedRoute(
              () => YoutubeTrailerPage(trailerId: state.extra as String)),
        ),
      ],
    ),

    ///OutSide

    GoRoute(
      path: "/$screenSerieSeasons",
      name: screenSerieSeasons,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        final season = state.uri.queryParameters['season'] ?? "";
        final image = state.uri.queryParameters['image'] ?? "";
        final episodes = state.extra as List<Episode?>?;

        return localizedRoute(() => SeasonPage(
          season: season,
          episodes: episodes ?? const [],
          image: image,
        ));
      },
    ),

    GoRoute(
      path: "/$screenRegister",
      name: screenRegister,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => localizedRoute(() => const RegisterPage()),
    ),

    GoRoute(
      path: "/$screenDownload",
      name: screenDownload,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => localizedRoute(() => const DownloadPage()),
    ),

    GoRoute(
      path: "/$playerVideo",
      name: playerVideo,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        return localizedRoute(
            () => MoviePlayerPage(videoModel: state.extra as VideoModel));
      },
    ),

    GoRoute(
      path: "/$livePlayer",
      name: livePlayer,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) {
        return localizedRoute(
            () => LivePlayerPage(videoModel: state.extra as VideoModel));
      },
    ),
  ],
);

String get locationName {
  final RouteMatch lastMatch = router.routerDelegate.currentConfiguration.last;
  final RouteMatchList matchList = lastMatch is ImperativeRouteMatch
      ? lastMatch.matches
      : router.routerDelegate.currentConfiguration;
  final String location = matchList.uri.toString();

  return location;
}
