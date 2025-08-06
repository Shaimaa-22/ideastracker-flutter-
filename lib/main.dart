import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'view_models/home_view_model.dart';
import 'view_models/idea_viewmodel.dart';
import 'view_models/community_view_model.dart';
import 'view_models/comment_viewmodel.dart';
import 'services/realtime_service.dart';
import 'utils/app_theme.dart';
import 'utils/logger.dart';
import 'views/splash/splash_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AppLogger.instance.initialize();
  await AppLogger.info('App', 'Application starting up');

  try {
    await dotenv.load(fileName: "assets/.env");
    await AppLogger.info('App', 'Environment variables loaded successfully');
  } catch (e, stackTrace) {
    await AppLogger.warning('App', 'Could not load .env file', {
      'error': e.toString(),
      'suggestion': 'Make sure to create assets/.env file with your API keys'
    });
    await AppLogger.debug(
        'App', 'Environment loading stack trace', stackTrace.toString());
  }

  try {
    await RealtimeService.instance.initialize();
    await AppLogger.info(
        'RealtimeService', 'Realtime service initialized successfully');
  } catch (e, stackTrace) {
    await AppLogger.error('RealtimeService',
        'Could not initialize realtime service', e, stackTrace);
  }

  await AppLogger.info('App', 'Starting Flutter app with providers');

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HomeViewModel()),
        ChangeNotifierProvider(create: (_) => IdeaViewModel()),
        ChangeNotifierProvider(create: (_) => CommunityViewModel()),
        ChangeNotifierProvider(create: (_) => CommentViewModel()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final homeViewModel = Provider.of<HomeViewModel>(context);

    AppLogger.debug(
        'App', 'Building app with theme mode: ${homeViewModel.themeMode}');

    return MaterialApp(
      title: 'IdeasTracker',
      debugShowCheckedModeBanner: false,
      themeMode: homeViewModel.themeMode,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      home: const SplashScreen(),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
                MediaQuery.of(context).textScaler.scale(1.0).clamp(0.6, 1.2)),
          ),
          child: child!,
        );
      },
    );
  }
}
