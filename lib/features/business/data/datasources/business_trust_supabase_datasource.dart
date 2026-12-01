import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:ournego/features/business/domain/entities/business_verification_progress.dart';

class BusinessTrustSupabaseDatasource {
  BusinessTrustSupabaseDatasource({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  Future<BusinessVerificationProgress> getVerificationProgress({
    required String businessId,
  }) async {
    final response = await _supabase.rpc(
      'get_business_verification_progress',
      params: {'p_business_id': businessId},
    );
    return BusinessVerificationProgress.fromJson(
      Map<String, dynamic>.from(response as Map),
    );
  }
}
