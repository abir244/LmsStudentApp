import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/views/login_view.dart';
import '../../features/auth/view_models/auth_view_model.dart';
import '../../features/courses/views/course_detail_view.dart';
import '../../features/courses/views/home_view.dart';
import '../../features/lessons/views/lesson_viewer_view.dart';
import '../../features/notifications/views/notifications_view.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authAsync = ref.watch(authViewModelProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final auth = authAsync.valueOrNull;
      final isLoading = authAsync.isLoading;
      final isLoggedIn = auth?.isAuthenticated == true;
      final isLoginRoute = state.matchedLocation == '/login';

      if (isLoading) return null;
      if (!isLoggedIn && !isLoginRoute) return '/login';
      if (isLoggedIn && isLoginRoute) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginView(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeView(),
      ),
      GoRoute(
        path: '/course/:courseId',
        builder: (context, state) => CourseDetailView(
          courseId: state.pathParameters['courseId']!,
          course: state.extra,
        ),
      ),
      GoRoute(
        path: '/lesson/:lessonId',
        builder: (context, state) => LessonViewerView(
          lessonId: state.pathParameters['lessonId']!,
          extra: state.extra,
        ),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsView(),
      ),
    ],
  );
});