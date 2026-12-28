import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lms_student_app/app.dart';
import 'package:lms_student_app/features/auth/models/auth_models.dart';
import 'package:lms_student_app/features/auth/view_models/auth_view_model.dart';

class _FakeAuthViewModel extends AuthViewModel {
  @override
  Future<AuthState> build() async => const AuthState.unauthenticated();
}

void main() {
  testWidgets('shows login screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authViewModelProvider.overrideWith(_FakeAuthViewModel.new),
        ],
        child: const LmsStudentApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });
}
