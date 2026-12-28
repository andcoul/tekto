// The onboarding API must survive its provider being auto-disposed between saveProfile and
// generatePlan (the other onboarding tests replace the API with a fake, which hid this).
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekto/core/di/providers.dart';
import 'package:tekto/features/onboarding/domain/onboarding_controller.dart';
import 'package:tekto/shared/services/api/supabase_client.dart';

class _FakeDio extends TektoDioClient {
  _FakeDio() : super(accessToken: () => null);
  final paths = <String>[];

  @override
  Future<Response<T>> post<T>(String path, {Object? data, Map<String, dynamic>? queryParameters}) async {
    paths.add(path);
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: {
        'plan': {'id': 'p1', 'source': 'template'},
      } as T,
    );
  }
}

void main() {
  test('generatePlan works after the provider has been auto-disposed', () async {
    final dio = _FakeDio();
    final container = ProviderContainer(overrides: [dioClientProvider.overrideWithValue(dio)]);
    addTearDown(container.dispose);

    final api = container.read(onboardingApiProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20)); // as while saveProfile is awaited
    expect(container.exists(onboardingApiProvider), isFalse, reason: 'the provider should be disposed by now');

    final plan = await api.generatePlan();
    expect(plan.planId, 'p1');
    expect(dio.paths, ['/functions/v1/generate-plan']);
  });
}
