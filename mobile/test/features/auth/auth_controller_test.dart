import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:titik_bogor/core/network/api_error.dart';
import 'package:titik_bogor/core/storage/token_storage.dart';
import 'package:titik_bogor/features/auth/data/auth_repository.dart';
import 'package:titik_bogor/features/auth/presentation/auth_controller.dart';

import '../../helpers/fakes.dart';

ProviderContainer makeContainer({
  required InMemoryTokenStorage storage,
  FakeAuthRepository? repository,
}) {
  final container = ProviderContainer(
    retry: (retryCount, error) => null,
    overrides: [
      tokenStorageProvider.overrideWithValue(storage),
      authRepositoryProvider.overrideWithValue(repository ?? FakeAuthRepository()),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// Waits for the startup session check to finish, whether it succeeds or fails.
Future<void> settle(ProviderContainer container) {
  return container
      .read(authControllerProvider.future)
      .then<void>((_) {}, onError: (Object _) {});
}

void main() {
  const expired = ApiError(
    message: 'Unauthenticated.',
    code: 'UNAUTHENTICATED',
    statusCode: 401,
  );
  const offline = ApiError(message: 'Cannot reach the server.', code: 'NETWORK_ERROR');

  test('starts signed out when there is no stored token', () async {
    final container = makeContainer(storage: InMemoryTokenStorage());

    await settle(container);

    expect(container.read(authControllerProvider).value, isNull);
  });

  test('restores the user when the stored token is valid', () async {
    final container = makeContainer(storage: InMemoryTokenStorage('valid-token'));

    await settle(container);

    expect(container.read(authControllerProvider).value?.username, 'test_user');
  });

  test('clears an expired token and starts signed out', () async {
    final storage = InMemoryTokenStorage('old-token');
    final container = makeContainer(
      storage: storage,
      repository: FakeAuthRepository(meError: expired),
    );

    await settle(container);

    expect(container.read(authControllerProvider).value, isNull);
    expect(storage.token, isNull);
  });

  test('keeps the token and reports an error when the server is unreachable', () async {
    final storage = InMemoryTokenStorage('keep-me');
    final container = makeContainer(
      storage: storage,
      repository: FakeAuthRepository(meError: offline),
    );

    await settle(container);

    final state = container.read(authControllerProvider);
    expect(state.hasError, isTrue);
    expect(state.error, isA<ApiError>());
    expect(storage.token, 'keep-me');
  });

  test('login signs the user in', () async {
    final container = makeContainer(storage: InMemoryTokenStorage());
    await settle(container);

    await container
        .read(authControllerProvider.notifier)
        .login(email: 'test@example.com', password: 'secret-pass-123');

    expect(container.read(authControllerProvider).value?.username, 'test_user');
  });

  test('a failed login throws the error and stays signed out', () async {
    const wrong = ApiError(
      message: 'The email or password is incorrect.',
      code: 'INVALID_CREDENTIALS',
      statusCode: 401,
    );
    final container = makeContainer(
      storage: InMemoryTokenStorage(),
      repository: FakeAuthRepository(loginError: wrong),
    );
    await settle(container);

    await expectLater(
      container
          .read(authControllerProvider.notifier)
          .login(email: 'test@example.com', password: 'nope'),
      throwsA(isA<ApiError>()),
    );

    expect(container.read(authControllerProvider).value, isNull);
  });

  test('logout signs the user out', () async {
    final container = makeContainer(storage: InMemoryTokenStorage('valid-token'));
    await settle(container);

    await container.read(authControllerProvider.notifier).logout();

    expect(container.read(authControllerProvider).value, isNull);
  });
}
