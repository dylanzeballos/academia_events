part of 'class_enrollment_provider.dart';

class EnrollmentActionNotifier extends Notifier<EnrollmentActionState> {
  @override
  EnrollmentActionState build() => const EnrollmentActionState();

  Future<bool> enroll(String classId) async {
    state = const EnrollmentActionState(isLoading: true);
    try {
      final repo = ref.read(classEnrollmentRepositoryProvider);
      await repo.enrollInClass(classId);
      ref.invalidate(myEnrollmentsProvider);
      state = const EnrollmentActionState();
      return true;
    } catch (e) {
      state = EnrollmentActionState(error: e.toString());
      return false;
    }
  }

  Future<bool> cancel(String enrollmentId) async {
    state = const EnrollmentActionState(isLoading: true);
    try {
      final repo = ref.read(classEnrollmentRepositoryProvider);
      await repo.cancelEnrollment(enrollmentId);
      ref.invalidate(myEnrollmentsProvider);
      state = const EnrollmentActionState();
      return true;
    } catch (e) {
      state = EnrollmentActionState(error: e.toString());
      return false;
    }
  }

  void clearError() => state = const EnrollmentActionState();
}

final enrollmentActionProvider =
    NotifierProvider<EnrollmentActionNotifier, EnrollmentActionState>(() {
      return EnrollmentActionNotifier();
    });
