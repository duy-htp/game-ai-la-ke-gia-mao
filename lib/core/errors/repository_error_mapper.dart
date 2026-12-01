import '../logging/local_diagnostics.dart';

import 'dart:io';

import 'app_error.dart';

abstract final class RepositoryErrorMapper {
  static AppError auth(Object error) {
    LocalDiagnostics.shared.record(
      DiagnosticEvent.rpc,
      DiagnosticCategory.unavailable,
    );
    if (error is SocketException) return const NetworkAppError();
    return const AnonymousSignInAppError();
  }

  static AppError profileLoad(Object error) {
    LocalDiagnostics.shared.record(
      DiagnosticEvent.rpc,
      DiagnosticCategory.unavailable,
    );
    if (error is SocketException) return const NetworkAppError();
    return const ProfileLoadAppError();
  }

  static AppError profileCreation(Object error) {
    LocalDiagnostics.shared.record(
      DiagnosticEvent.rpc,
      DiagnosticCategory.unavailable,
    );
    if (error is SocketException) return const NetworkAppError();
    return const ProfileCreationAppError();
  }
}
