import 'package:flutter_test/flutter_test.dart';

import 'package:ournego/core/failures.dart';
import 'package:ournego/features/auth/data/datasources/local_error_messages_datasource.dart';

void main() {
  final messages = LocalErrorMessagesDatasource();

  test('rate limit tells how long to wait', () {
    final text = messages.getErrorMessage(
      EmailRateLimitedFailure(retryAfterSeconds: 9),
    );
    expect(text, contains('9 segundos'));
  });

  test('rate limit without seconds still explains', () {
    final text = messages.getErrorMessage(EmailRateLimitedFailure());
    expect(text, contains('unos segundos'));
  });
}
