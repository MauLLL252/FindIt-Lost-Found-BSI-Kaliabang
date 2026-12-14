import 'dart:math';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../domain/report_image_model.dart';
import '../domain/report_model.dart';
import '../domain/report_update_model.dart';

class ReportRepository {
  final SupabaseClient _client;

  ReportRepository(this._client);

  String getPublicImageUrl(String storagePath) {
    final trimmed = storagePath.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final normalized = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    return _client.storage
        .from(AppConstants.bucketReportImages)
        .getPublicUrl(normalized);
  }

  /// Fallback URL bertanda tangan (signed URL) jika bucket Storage bersifat private.
  Future<String?> createSignedImageUrl(String storagePath) async {
    try {
      final trimmed = storagePath.trim();
      if (trimmed.isEmpty) return null;
      if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
        return trimmed;
      }
      final normalized =
          trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
      return await _client.storage
          .from(AppConstants.bucketReportImages)
          .createSignedUrl(normalized, 3600);
    } catch (_) {
      return null;
    }
  }

  Future<List<ReportModel>> fetchPublicReports({
    String? reportType,
    String? categoryId,
    String? searchQuery,
    int limit = 30,
    int offset = 0,
  }) async {
    try {
      var query = _client.from(AppConstants.tableReports).select('''
        *,
        categories(name),
        report_images(*)
      ''').inFilter('status', ['active', 'matched', 'completed']);

      if (reportType != null && reportType != 'all') {
        query = query.eq('report_type', reportType);
      }

      if (categoryId != null && categoryId.isNotEmpty) {
        query = query.eq('category_id', categoryId);
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        query = query.ilike('item_name', '%${searchQuery.trim()}%');
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      return (response as List)
          .map((item) => ReportModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Riwayat kasus kampus untuk pengguna: berhasil ditemukan vs belum/tidak ditemukan
  Future<List<ReportModel>> fetchCaseHistoryReports({
    String? reportType,
    int limit = 100,
  }) async {
    try {
      var query = _client.from(AppConstants.tableReports).select('''
        *,
        categories(name),
        report_images(*)
      ''').inFilter('status', ['completed', 'matched', 'active', 'closed']);

      if (reportType != null && reportType != 'all') {
        query = query.eq('report_type', reportType);
      }

      final response = await query
          .order('created_at', ascending: false)
          .limit(limit)
          .timeout(const Duration(seconds: 12));

      return (response as List)
          .map((item) => ReportModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  Future<List<ReportModel>> fetchUserReports({
    required String userId,
    String? reportType,
  }) async {
    try {
      var query = _client.from(AppConstants.tableReports).select('''
        *,
        categories(name),
        report_images(*)
      ''').eq('user_id', userId);

      if (reportType != null && reportType != 'all') {
        query = query.eq('report_type', reportType);
      }

      final response = await query.order('created_at', ascending: false);

      return (response as List)
          .map((item) => ReportModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  Future<ReportModel> fetchReportById(String reportId) async {
    Future<Map<String, dynamic>> runFetch(String selectClause) async {
      return await _client
          .from(AppConstants.tableReports)
          .select(selectClause)
          .eq('id', reportId)
          .single()
          .timeout(const Duration(seconds: 12));
    }

    try {
      Map<String, dynamic> response;
      try {
        response = await runFetch(
          '*, categories(name), profiles!reports_user_id_fkey(*), report_images(*)',
        );
      } on PostgrestException {
        try {
          response = await runFetch(
            '*, categories(name), profiles(*), report_images(*)',
          );
        } on PostgrestException {
          try {
            response = await runFetch('*, categories(name), report_images(*)');
          } on PostgrestException {
            response = await runFetch('*');
          }
        }
      }

      return ReportModel.fromJson(response);
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  Future<List<ReportUpdateModel>> fetchReportUpdates(String reportId) async {
    try {
      final response = await _client
          .from(AppConstants.tableReportUpdates)
          .select()
          .eq('report_id', reportId)
          .order('created_at', ascending: true);

      return (response as List)
          .map((item) => ReportUpdateModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  Future<ReportModel> createReport({
    required String userId,
    required String reportType,
    required String itemName,
    String? categoryId,
    required String description,
    required String location,
    required DateTime incidentAt,
    List<XFile> imageFiles = const [],
  }) async {
    try {
      // 1. Generate unique display code (e.g. FND-2026-4821 or LST-2026-9214)
      final prefix = reportType == 'found' ? 'FND' : 'LST';
      final year = DateTime.now().year;
      final randomSuffix = (1000 + Random().nextInt(9000)).toString();
      final reportCode = '$prefix-$year-$randomSuffix';

      // 2. Insert report with pending status (enforced by RLS)
      //    Selalu kirim UTC ISO-8601 (akhiran 'Z') agar timestamptz Supabase tidak menggeser jam!
      final reportData = {
        'report_code': reportCode,
        'user_id': userId,
        'report_type': reportType,
        'item_name': itemName.trim(),
        'category_id': categoryId,
        'description': description.trim(),
        'location': location.trim(),
        'incident_at': incidentAt.toUtc().toIso8601String(),
        'status': 'pending',
      };

      final reportResponse = await _client
          .from(AppConstants.tableReports)
          .insert(reportData)
          .select()
          .single();

      final newReportId = reportResponse['id'] as String;

      // 3. Upload images if provided
      final List<ReportImageModel> uploadedImages = [];
      for (int i = 0; i < imageFiles.length; i++) {
        final storagePath = await _uploadReportImageBinary(
          file: imageFiles[i],
          reportId: newReportId,
          userId: userId,
          index: i,
        );
        if (storagePath == null) continue;

        final imageRow = await _client
            .from(AppConstants.tableReportImages)
            .insert({
              'report_id': newReportId,
              'storage_path': storagePath,
              'is_primary': i == 0,
            })
            .select()
            .single();

        uploadedImages.add(ReportImageModel.fromJson(imageRow));
      }

      // 4. Record initial status update in report_updates
      try {
        await _client.from(AppConstants.tableReportUpdates).insert({
          'report_id': newReportId,
          'old_status': null,
          'new_status': 'pending',
          'note': 'Laporan berhasil dibuat oleh pengguna dan menunggu verifikasi admin.',
          'changed_by': userId,
        });
      } catch (_) {}

      return ReportModel.fromJson({
        ...reportResponse,
        'report_images': uploadedImages.map((img) => img.toJson()).toList(),
      });
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }

  /// Helper upload biner gambar ke bucket `report-images`
  Future<String?> _uploadReportImageBinary({
    required XFile file,
    required String reportId,
    required String userId,
    int index = 0,
  }) async {
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty) return null;
    if (bytes.length > AppConstants.maxImageSizeBytes) {
      throw const AppException(
        message: 'Ukuran salah satu foto melebihi batas maksimal 5MB.',
      );
    }

    final rawName = file.name.isNotEmpty ? file.name : file.path;
    final rawExt = rawName.contains('.')
        ? rawName.split('.').last.toLowerCase()
        : 'jpg';
    final ext = (rawExt == 'png' || rawExt == 'webp' || rawExt == 'gif')
        ? rawExt
        : 'jpg';
    final mimeType = ext == 'jpg' ? 'image/jpeg' : 'image/$ext';

    final fileName =
        '${userId}_${DateTime.now().millisecondsSinceEpoch}_$index.$ext';
    final storagePath = '$reportId/$fileName';

    await _client.storage
        .from(AppConstants.bucketReportImages)
        .uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: mimeType,
            upsert: false,
          ),
        );

    return storagePath;
  }

  /// Melaporkan penemuan barang langsung pada laporan kehilangan (`lost`) yang sudah ada,
  /// tanpa membuat laporan `found` publik baru agar tidak double laporan dan tidak diklaim orang lain.
  Future<void> reportFoundForLostItem({
    required String lostReportId,
    required String userId,
    required String foundLocation,
    required String note,
    XFile? proofImage,
  }) async {
    try {
      String? uploadedImagePath;
      if (proofImage != null) {
        uploadedImagePath = await _uploadReportImageBinary(
          file: proofImage,
          reportId: lostReportId,
          userId: userId,
          index: 99,
        );
      }

      await _client.rpc('report_found_for_lost_item', params: {
        'p_lost_report_id': lostReportId,
        'p_found_location': foundLocation.trim(),
        'p_note': note.trim(),
        'p_image_path': ?uploadedImagePath,
      });
    } catch (e) {
      throw AppException.fromSupabase(e);
    }
  }
}
