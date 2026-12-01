// TODO: Consider making Failure classes carry messages/metadata and
// implement Equatable for easier testing and comparison.
// Perspective: Introduce a base Failure with `message`, `code`, and
// optional `underlyingException` fields. This allows mapping failures to
// user-friendly UI messages and for analytics.
abstract class Failure {}

// Si el servidor falló en el proceso
class ServerFailure extends Failure {}

// Si no hay red o la conexión con el servidor se perdió
class NetworkFailure extends Failure {}

// Si la sesión dejó de ser válida y no pudo renovarse
class SessionExpiredFailure extends Failure {}

// Si hay un fallo en un proceso local
class LocalFailure extends Failure {}

// |---------------------------------| \\
// |------- FAILURES DE AUTH --------| \\
// |---------------------------------| \\

// Si alguna de las credenciales no es correcta
class InvalidCredentialsFailure extends Failure {}

// Si el email ya está en uso
class EmailAlreadyInUseFailure extends Failure {}

// Si el nombre ya está en uso
class UsernameAlreadyInUseFailure extends Failure {}

// Si se pidieron demasiados correos seguidos y hay que esperar un poco.
// [retryAfterSeconds] es la espera que indicó el servidor, si la dio.
class EmailRateLimitedFailure extends Failure {
  EmailRateLimitedFailure({this.retryAfterSeconds});

  final int? retryAfterSeconds;
}

// Si el correo aún no ha sido verificado
class EmailNotVerifiedFailure extends Failure {}

// Si no se encontró el perfil del usuario
class UserProfileNotFound extends Failure {}

// Si la persona cerró o canceló el selector de cuentas de Google
class GoogleSignInCancelledFailure extends Failure {}

// Si Google Sign-In no puede abrirse o está mal configurado en este build
// (huella de firma sin registrar, cliente OAuth incorrecto, sin interfaz)
class GoogleSignInUnavailableFailure extends Failure {}

// |---------------------------------| \\
// |------- FAILURES DE MAP ---------| \\
// |---------------------------------| \\

// Si no se pudo obtener la ubicación actual
class LocationPermissionDeniedFailure extends Failure {}

class LocationPermissionDeniedForeverFailure extends Failure {}

// Si el servicio de ubicacion del dispositivo esta apagado
class LocationServiceDisabledFailure extends Failure {}

// Si no se pudo resolver una posicion valida
class LocationUnavailableFailure extends Failure {}

// Si la operación requiere autenticación pero no hay usuario loggeado
class AuthenticationRequiredFailure extends Failure {}

// |---------------------------------| \\
// |----- FAILURES DE BUSINESS ------| \\
// |---------------------------------| \\

class BusinessRegistrationUnauthorizedFailure extends Failure {}

class BusinessRegistrationValidationFailure extends Failure {}

class BusinessRegistrationDuplicateFailure extends Failure {}

class BusinessRegistrationImageUploadFailure extends Failure {}

class BusinessRegistrationNetworkFailure extends Failure {}

class BusinessRegistrationUnknownFailure extends Failure {}

class BusinessProfileRequiredFailure extends Failure {}

class BusinessRegistrationLimitFailure extends Failure {
  final String limit;

  BusinessRegistrationLimitFailure(this.limit);
}

// Si la cuenta ya envió el máximo de reportes del día
class BusinessReportLimitFailure extends Failure {}

// Si la ficha ya no admite reportes (oculta, retirada o inexistente)
class BusinessReportUnavailableFailure extends Failure {}

// TODO: Add mapping helpers (e.g. `Failure.fromException`) to centralize
// translation from platform / third-party errors to domain failures.

// |---------------------------------| \\
// |----- FAILURES DE MODERACIÓN ----| \\
// |---------------------------------| \\

// Si la cuenta no es de personal autorizado para resolver solicitudes
class ModerationNotAuthorizedFailure extends Failure {}

// Si falta el motivo al rechazar o retirar una ficha
class ModerationReasonRequiredFailure extends Failure {}

// Si la ficha ya cambió de estado (otra revisora la resolvió antes)
class ModerationStaleFailure extends Failure {}
