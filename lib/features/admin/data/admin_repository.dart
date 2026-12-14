import 'dart:math';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../auth/domain/user_profile.dart';
import '../../claims/domain/claim_model.dart';
import '../../reports/domain/report_image_model.dart';
import '../../reports/domain/report_model.dart';
import '../domain/admin_stats_model.dart';

class HandoverLogItem {
  final String id;
  final String reportId;
  final String itemName;
  final String reportCode;
  final String recipientName;
  final String? recipientNim;
  final DateTime handoverAt;

  const HandoverLogItem({
    required this.id,
    required this.reportId,
    required this.itemName,
    required this.reportCode,
    required this.recipientName,
    this.recipientNim,
    required this.handoverAt,
  });
}

class ShiftNoteData {
  final String? id;
  final String note;
  final String shiftLabel;
  final DateTime? updatedAt;

  const ShiftNoteData({
    this.id,
    required this.note,
    this.shiftLabel = 'ADMIN BAAK SHIFT POS',
    this.updatedAt,
  });
}

class AdminRepository {
  final SupabaseClient _client;

  AdminRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  /// Mengambil metrik ringkasan dashboard admin secara paralel
  Future<AdminStatsModel> fetchAdminStats() async {
    try {
      const timeout = Duration(seconds: 8);
      final results = await Future.wait([
        _client
            .from('reports')
            .select('id')
            .eq('status', 'pending')
            .timeout(timeout),
        _client
            .from('reports')
            .select('id')
            .eq('status', 'active')
            .timeout(timeout),
        _client
            .from('claims')
            .select('id')
            .eq('status', 'pending')
            .timeout(timeout),
        _client
            .from('reward_redemptions')
            .select('id')
            .eq('status', 'pending')
            .timeout(timeout)
            .catchError((_) => <Map<String, dynamic>>[]),
      ]);

      return AdminStatsModel(
        pendingReportsCount: (results[0] as List).length,
        activeReportsCount: (results[1] as List).length,
        pendingClaimsCount: (results[2] as List).length,
        pendingRewardsCount: (results[3] as List).length,
      );
    } catch (_) {
      // Return empty stats if query fails to keep UI gracefully resilient
      return AdminStatsModel.empty();
    }
  }

  /// Mengambil daftar antrean laporan yang berstatus 'pending'
  Future<List<ReportModel>> fetchPendingReports({String? filterType}) async {
    Future<List<dynamic>> runSelect(String selectClause) async {
      var query = _client
          .from('reports')
          .select(selectClause)
          .eq('status', 'pending');

      if (filterType != null && filterType != 'all') {
        query = query.eq('report_type', filterType);
      }

      final response = await query
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 12));
      return response as List;
    }

    try {
      List<dynamic> rows;
      try {
        rows = await runSelect(
          '*, categories(*), profiles!reports_user_id_fkey(*), report_images(*)',
        );
      } on PostgrestException {
        try {
          rows = await runSelect('*, categories(*), report_images(*)');
        } on PostgrestException {
          rows = await runSelect('*');
        }
      }

      return rows
          .map((item) => ReportModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memuat antrean laporan: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat memuat antrean laporan: $e',
      );
    }
  }

  /// Mengambil daftar laporan aktif ('active' & 'matched') untuk tampilan admin
  Future<List<ReportModel>> fetchActiveReports({
    String? filterType,
    String? searchQuery,
  }) async {
    try {
      var query = _client
          .from('reports')
          .select('*, categories(*), profiles!reports_user_id_fkey(*), report_images(*)')
          .inFilter('status', ['active', 'matched']);

      if (filterType != null && filterType != 'all') {
        query = query.eq('report_type', filterType);
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        query = query.ilike('item_name', '%${searchQuery.trim()}%');
      }

      final response = await query
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 12));

      return (response as List)
          .map((item) => ReportModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memuat laporan aktif: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat memuat laporan aktif: $e',
      );
    }
  }

  /// Mengambil seluruh laporan (semua status) untuk rekapitulasi analitik bulanan/tahunan admin
  Future<List<ReportModel>> fetchAllReportsForAnalytics() async {
    Future<List<dynamic>> runSelect(String selectClause) async {
      final response = await _client
          .from('reports')
          .select(selectClause)
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 15));
      return response as List;
    }

    try {
      List<dynamic> rows;
      try {
        rows = await runSelect(
          '*, categories(*), profiles!reports_user_id_fkey(*), report_images(*)',
        );
      } on PostgrestException {
        try {
          rows = await runSelect('*, categories(*), report_images(*)');
        } on PostgrestException {
          rows = await runSelect('*');
        }
      }

      return rows
          .map((item) => ReportModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memuat data analitik laporan: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat memuat data rekapitulasi: $e',
      );
    }
  }

  /// Memperbarui progres kasus laporan (misal: active -> matched / completed / closed)
  Future<void> updateReportProgress({
    required String reportId,
    required String oldStatus,
    required String newStatus,
    String? note,
  }) async {
    try {
      final adminUser = _client.auth.currentUser;
      if (adminUser == null) {
        throw const AppException(
          message: 'Sesi admin tidak valid. Silakan login ulang.',
        );
      }

      final now = DateTime.now().toUtc().toIso8601String();
      final defaultNote = switch (newStatus) {
        'matched' => 'Barang dilaporkan cocok / ditemukan dan sedang diproses di loket BAAK.',
        'completed' => 'Kasus selesai: barang telah berhasil kembali ke pemilik sah.',
        'closed' => 'Kasus ditutup oleh petugas: barang belum ditemukan hingga batas pencarian.',
        'active' => 'Kasus dikembalikan ke status pencarian aktif.',
        _ => 'Status diperbarui oleh admin.',
      };
      final effectiveNote =
          (note != null && note.trim().isNotEmpty) ? note.trim() : defaultNote;

      await Future.wait([
        _client.from('reports').update({
          'status': newStatus,
          'admin_note': effectiveNote,
          if (newStatus == 'completed') 'completed_at': now,
          'updated_at': now,
        }).eq('id', reportId),
        _client.from('report_updates').insert({
          'report_id': reportId,
          'old_status': oldStatus,
          'new_status': newStatus,
          'note': effectiveNote,
          'changed_by': adminUser.id,
        }),
      ]).timeout(const Duration(seconds: 10));
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memperbarui progres laporan: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(
        message: 'Terjadi kesalahan saat memperbarui progres: $e',
      );
    }
  }

  /// Menyetujui laporan (memanggil RPC admin_approve_report dengan fallback aman)
  Future<void> approveReport({
    required String reportId,
    String? adminNote,
  }) async {
    try {
      // 1. Coba panggil fungsi database RPC jika tersedia
      try {
        await _client.rpc('admin_approve_report', params: {
          'p_report_id': reportId,
          'p_admin_note': ?adminNote,
        }).timeout(const Duration(seconds: 6));
        return;
      } catch (_) {
        // Fallback ke direct PostgREST jika RPC belum ter-apply di Supabase
      }

      final adminUser = _client.auth.currentUser;
      if (adminUser == null) {
        throw const AppException(
          message: 'Sesi admin tidak valid. Silakan login ulang.',
        );
      }

      final now = DateTime.now().toUtc().toIso8601String();

      // Cek report type
      final reportData = await _client
          .from('reports')
          .select('report_type, user_id, item_name')
          .eq('id', reportId)
          .single()
          .timeout(const Duration(seconds: 8));

      final reportType = reportData['report_type'] as String;

      await Future.wait([
        _client.from('reports').update({
          'status': 'active',
          'admin_note': ?adminNote,
          'verified_by': adminUser.id,
          'verified_at': now,
          if (reportType == 'lost') 'search_started_at': now,
          'updated_at': now,
        }).eq('id', reportId),
        _client.from('report_updates').insert({
          'report_id': reportId,
          'old_status': 'pending',
          'new_status': 'active',
          'note': adminNote ?? 'Laporan disetujui admin dan aktif dipublikasikan.',
          'changed_by': adminUser.id,
        }),
      ]).timeout(const Duration(seconds: 10));

      // Jika barang temuan, berikan 10 poin pertama
      if (reportType == 'found') {
        final userId = reportData['user_id'] as String;
        try {
          await _client.from('point_transactions').insert({
            'user_id': userId,
            'report_id': reportId,
            'transaction_type': 'earn_report_verified',
            'points': 10,
            'description':
                'Poin laporan penemuan barang disetujui admin (${reportData['item_name']})',
            'created_by': adminUser.id,
          }).timeout(const Duration(seconds: 8));

          // Update saldo points
          final currentPoints = await _client
              .from('user_points')
              .select('balance, lifetime_earned')
              .eq('user_id', userId)
              .maybeSingle()
              .timeout(const Duration(seconds: 8));

          if (currentPoints != null) {
            final oldBalance = (currentPoints['balance'] as int?) ?? 0;
            final oldLifetime =
                (currentPoints['lifetime_earned'] as int?) ?? 0;
            await _client.from('user_points').update({
              'balance': oldBalance + 10,
              'lifetime_earned': oldLifetime + 10,
              'updated_at': now,
            }).eq('user_id', userId).timeout(const Duration(seconds: 8));
          }
        } catch (_) {
          // Abaikan duplikasi poin jika constraint terpenuhi
        }
      }
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal menyetujui laporan: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(
        message: 'Terjadi kesalahan saat memverifikasi laporan: $e',
      );
    }
  }

  static final RegExp _lockerTagRegex =
      RegExp(r'\[Loker:\s*BOX\s*\d+\]\s*•?\s*', caseSensitive: false);

  String _stripLockerTag(String? note) {
    if (note == null || note.trim().isEmpty) return '';
    return note.replaceAll(_lockerTagRegex, '').trim();
  }

  /// Memperbarui kode loker penyimpanan barang temuan (tersinkron dengan admin_note)
  Future<void> updateReportLockerCode({
    required String reportId,
    required String lockerCode,
  }) async {
    final normalized = lockerCode.trim().toUpperCase();
    final now = DateTime.now().toUtc().toIso8601String();
    try {
      final row = await _client
          .from(AppConstants.tableReports)
          .select('admin_note')
          .eq('id', reportId)
          .maybeSingle()
          .timeout(const Duration(seconds: 6));

      final baseNote = _stripLockerTag(row?['admin_note'] as String?);
      final updatedNote = baseNote.isEmpty
          ? '[Loker: $normalized]'
          : '[Loker: $normalized] • $baseNote';

      try {
        await _client
            .from(AppConstants.tableReports)
            .update({
              'locker_code': normalized,
              'admin_note': updatedNote,
              'updated_at': now,
            })
            .eq('id', reportId)
            .timeout(const Duration(seconds: 8));
      } on PostgrestException {
        await _client
            .from(AppConstants.tableReports)
            .update({
              'admin_note': updatedNote,
              'updated_at': now,
            })
            .eq('id', reportId)
            .timeout(const Duration(seconds: 8));
      }
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal update loker: ${e.message}',
        code: e.code,
      );
    }
  }

  /// Melepas loker (set locker_code = null) ketika barang sudah diserahkan / dipindah
  Future<void> releaseLocker({required String reportId}) async {
    final now = DateTime.now().toUtc().toIso8601String();
    try {
      try {
        await _client
            .rpc('admin_release_locker', params: {'p_report_id': reportId})
            .timeout(const Duration(seconds: 6));
      } catch (_) {
        // Fallback ke direct update jika RPC belum ada
      }

      final row = await _client
          .from(AppConstants.tableReports)
          .select('admin_note')
          .eq('id', reportId)
          .maybeSingle()
          .timeout(const Duration(seconds: 6));

      final cleanedNote = _stripLockerTag(row?['admin_note'] as String?);
      try {
        await _client
            .from(AppConstants.tableReports)
            .update({
              'locker_code': null,
              if (row != null)
                'admin_note': cleanedNote.isEmpty ? null : cleanedNote,
              'updated_at': now,
            })
            .eq('id', reportId)
            .timeout(const Duration(seconds: 8));
      } on PostgrestException {
        await _client
            .from(AppConstants.tableReports)
            .update({
              if (row != null)
                'admin_note': cleanedNote.isEmpty ? null : cleanedNote,
              'updated_at': now,
            })
            .eq('id', reportId)
            .timeout(const Duration(seconds: 8));
      }
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal melepas loker: ${e.message}',
        code: e.code,
      );
    }
  }

  /// Serah Terima Langsung (Walk-In) tanpa perlu pengajuan klaim mahasiswa
  Future<void> walkinHandover({
    required String reportId,
    required String recipientName,
    String? recipientNim,
    String? note,
  }) async {
    try {
      try {
        await _client.rpc('admin_walkin_handover', params: {
          'p_report_id': reportId,
          'p_recipient_name': recipientName.trim(),
          'p_recipient_nim': recipientNim?.trim(),
          'p_note': note?.trim(),
        }).timeout(const Duration(seconds: 6));
        return;
      } catch (_) {
        // Fallback ke direct PostgREST jika RPC belum ter-apply
      }

      final adminUser = _client.auth.currentUser;
      if (adminUser == null) {
        throw const AppException(
          message: 'Sesi admin tidak valid. Silakan login ulang.',
        );
      }

      final now = DateTime.now().toUtc().toIso8601String();
      final reportData = await _client
          .from(AppConstants.tableReports)
          .select('user_id, item_name, report_type, status, admin_note')
          .eq('id', reportId)
          .single()
          .timeout(const Duration(seconds: 8));

      final finderId = reportData['user_id'] as String;
      final itemName = reportData['item_name'] as String? ?? 'Barang';
      final reportType = reportData['report_type'] as String? ?? 'found';
      final oldStatus = reportData['status'] as String? ?? 'active';

      // Cek apakah penerima punya profil mahasiswa terdaftar berdasarkan NIM
      String? ownerId;
      final trimmedNim = recipientNim?.trim();
      if (trimmedNim != null && trimmedNim.isNotEmpty) {
        final student = await lookupStudentByNim(trimmedNim);
        ownerId = student?.id;
      }

      final noteText = (note != null && note.trim().isNotEmpty)
          ? note.trim()
          : 'Serah terima walk-in Pos BAAK kepada ${recipientName.trim()}'
              '${(trimmedNim != null && trimmedNim.isNotEmpty) ? ' (NIM $trimmedNim)' : ''}.';

      final cleanedNote =
          _stripLockerTag(reportData['admin_note'] as String?);
      final updatedAdminNote =
          cleanedNote.isEmpty ? noteText : '$cleanedNote • $noteText';

      // 1. Update status report -> completed + kosongkan loker
      try {
        await _client.from(AppConstants.tableReports).update({
          'status': 'completed',
          'locker_code': null,
          'admin_note': updatedAdminNote,
          'completed_at': now,
          'updated_at': now,
        }).eq('id', reportId);
      } on PostgrestException {
        await _client.from(AppConstants.tableReports).update({
          'status': 'completed',
          'admin_note': updatedAdminNote,
          'completed_at': now,
          'updated_at': now,
        }).eq('id', reportId);
      }

      // 2. Catat handover_records (jika kolom walk-in tersedia)
      try {
        await _client.from('handover_records').insert({
          'report_id': reportId,
          'claim_id': null,
          'finder_id': finderId,
          'owner_id': ownerId,
          'admin_id': adminUser.id,
          'handover_at': now,
          'confirmation_note': noteText,
          'recipient_name': recipientName.trim(),
          'recipient_nim':
              (trimmedNim != null && trimmedNim.isNotEmpty) ? trimmedNim : null,
        });
      } catch (_) {
        // Fallback aman jika schema handover_records lama belum di-alter nullable
      }

      // 3. Catat report_updates
      await _client.from('report_updates').insert({
        'report_id': reportId,
        'old_status': oldStatus,
        'new_status': 'completed',
        'note': noteText,
        'changed_by': adminUser.id,
      });

      // 4. Beri +20 poin jika barang temuan dari mahasiswa
      if (reportType == 'found' && finderId != adminUser.id) {
        try {
          await _client.from('point_transactions').insert({
            'user_id': finderId,
            'report_id': reportId,
            'transaction_type': 'earn_returned',
            'points': 20,
            'description':
                'Poin serah terima walk-in barang temuan ($itemName)',
            'created_by': adminUser.id,
          });

          final userPoints = await _client
              .from('user_points')
              .select('balance, lifetime_earned')
              .eq('user_id', finderId)
              .maybeSingle();

          if (userPoints != null) {
            await _client.from('user_points').update({
              'balance': ((userPoints['balance'] as int?) ?? 0) + 20,
              'lifetime_earned':
                  ((userPoints['lifetime_earned'] as int?) ?? 0) + 20,
              'updated_at': now,
            }).eq('user_id', finderId);
          }
        } catch (_) {}
      }
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memproses serah terima walk-in: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(
        message: 'Terjadi kesalahan saat serah terima walk-in: $e',
      );
    }
  }

  /// Mencocokkan laporan kehilangan (lost) dengan laporan temuan (found)
  Future<void> linkReports({
    required String foundReportId,
    required String lostReportId,
  }) async {
    try {
      try {
        await _client.rpc('admin_link_reports', params: {
          'p_found_report_id': foundReportId,
          'p_lost_report_id': lostReportId,
        }).timeout(const Duration(seconds: 6));
        return;
      } catch (_) {
        // Fallback ke direct PostgREST jika RPC belum ter-apply
      }

      final adminUser = _client.auth.currentUser;
      if (adminUser == null) {
        throw const AppException(
          message: 'Sesi admin tidak valid. Silakan login ulang.',
        );
      }

      final now = DateTime.now().toUtc().toIso8601String();
      final reportsRows = await _client
          .from(AppConstants.tableReports)
          .select('id, report_code, status')
          .inFilter('id', [foundReportId, lostReportId])
          .timeout(const Duration(seconds: 8));

      final byId = <String, Map<String, dynamic>>{
        for (final r in (reportsRows as List))
          (r as Map<String, dynamic>)['id'] as String: r,
      };
      final foundRow = byId[foundReportId];
      final lostRow = byId[lostReportId];
      if (foundRow == null || lostRow == null) {
        throw const AppException(message: 'Salah satu laporan tidak ditemukan.');
      }

      try {
        await Future.wait([
          _client.from(AppConstants.tableReports).update({
            'linked_report_id': lostReportId,
            'status': 'matched',
            'updated_at': now,
          }).eq('id', foundReportId),
          _client.from(AppConstants.tableReports).update({
            'linked_report_id': foundReportId,
            'status': 'matched',
            'updated_at': now,
          }).eq('id', lostReportId),
        ]);
      } on PostgrestException {
        await Future.wait([
          _client.from(AppConstants.tableReports).update({
            'status': 'matched',
            'updated_at': now,
          }).eq('id', foundReportId),
          _client.from(AppConstants.tableReports).update({
            'status': 'matched',
            'updated_at': now,
          }).eq('id', lostReportId),
        ]);
      }

      await _client.from('report_updates').insert([
        {
          'report_id': foundReportId,
          'old_status': foundRow['status'] ?? 'active',
          'new_status': 'matched',
          'note':
              'Dicocokkan dengan laporan kehilangan #${lostRow['report_code']} oleh admin.',
          'changed_by': adminUser.id,
        },
        {
          'report_id': lostReportId,
          'old_status': lostRow['status'] ?? 'active',
          'new_status': 'matched',
          'note':
              'Dicocokkan dengan laporan temuan #${foundRow['report_code']} di Pos BAAK oleh admin.',
          'changed_by': adminUser.id,
        },
      ]);
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal mencocokkan laporan: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(
        message: 'Terjadi kesalahan saat mencocokkan laporan: $e',
      );
    }
  }

  /// Mendapatkan peta isi loker BOX 01 .. BOX 08 (lokerCode -> ReportModel)
  Future<Map<String, ReportModel>> fetchLockerInventory() async {
    final map = <String, ReportModel>{};
    try {
      final rows = await _client
          .from(AppConstants.tableReports)
          .select(
            '*, categories(*), report_images(*), profiles!reports_user_id_fkey(*)',
          )
          .inFilter('status', ['active', 'matched', 'pending'])
          .order('updated_at', ascending: false)
          .timeout(const Duration(seconds: 10));

      final noteRegex =
          RegExp(r'\[Loker:\s*(BOX\s*\d+)\]', caseSensitive: false);
      for (final raw in (rows as List)) {
        final report = ReportModel.fromJson(raw as Map<String, dynamic>);
        String? code = report.lockerCode?.trim().toUpperCase();
        if (code == null || code.isEmpty) {
          final m = noteRegex.firstMatch(report.adminNote ?? '');
          code = m?.group(1)?.toUpperCase();
        }
        if (code != null && code.isNotEmpty) {
          // Normalisasi spasi misalnya BOX01 -> BOX 01
          code = code.replaceAllMapped(
            RegExp(r'^BOX\s*(\d+)$'),
            (m) => 'BOX ${m.group(1)!.padLeft(2, '0')}',
          );
          map.putIfAbsent(code, () => report);
        }
      }
    } catch (_) {}
    return map;
  }

  /// Menolak laporan (memanggil RPC admin_reject_report dengan fallback aman)
  Future<void> rejectReport({
    required String reportId,
    required String rejectionNote,
  }) async {
    try {
      try {
        await _client.rpc('admin_reject_report', params: {
          'p_report_id': reportId,
          'p_rejection_note': rejectionNote,
        }).timeout(const Duration(seconds: 6));
        return;
      } catch (_) {
        // Fallback
      }

      final adminUser = _client.auth.currentUser;
      if (adminUser == null) {
        throw const AppException(
          message: 'Sesi admin tidak valid. Silakan login ulang.',
        );
      }

      final now = DateTime.now().toUtc().toIso8601String();

      await Future.wait([
        _client.from('reports').update({
          'status': 'rejected',
          'admin_note': rejectionNote,
          'verified_by': adminUser.id,
          'verified_at': now,
          'updated_at': now,
        }).eq('id', reportId),
        _client.from('report_updates').insert({
          'report_id': reportId,
          'old_status': 'pending',
          'new_status': 'rejected',
          'note': 'Laporan ditolak: $rejectionNote',
          'changed_by': adminUser.id,
        }),
      ]).timeout(const Duration(seconds: 10));
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal menolak laporan: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(
        message: 'Terjadi kesalahan saat menolak laporan: $e',
      );
    }
  }

  /// Mengambil antrean klaim yang berstatus 'pending'
  Future<List<ClaimModel>> fetchPendingClaims() async {
    try {
      final response = await _client
          .from('claims')
          .select(
            '*, reports(*, categories(*), report_images(*)), claimant:profiles!claims_claimant_id_fkey(*)',
          )
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 12));

      return (response as List)
          .map((item) => ClaimModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memuat antrean klaim: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat memuat antrean klaim: $e',
      );
    }
  }

  /// Mengambil detail klaim untuk admin
  Future<ClaimModel> fetchClaimDetails(String claimId) async {
    try {
      final response = await _client
          .from('claims')
          .select(
            '*, reports(*, categories(*), report_images(*), profiles!reports_user_id_fkey(*)), claimant:profiles!claims_claimant_id_fkey(*), reviewer:profiles!claims_reviewed_by_fkey(*)',
          )
          .eq('id', claimId)
          .single()
          .timeout(const Duration(seconds: 12));

      return ClaimModel.fromJson(response);
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memuat detail klaim: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat memuat data klaim: $e',
      );
    }
  }

  /// Meninjau klaim: menyetujui atau menolak
  Future<void> reviewClaim({
    required String claimId,
    required bool approve,
    String? adminNote,
  }) async {
    final newStatus = approve ? 'approved' : 'rejected';

    try {
      try {
        await _client.rpc('admin_review_claim', params: {
          'p_claim_id': claimId,
          'p_new_status': newStatus,
          'p_admin_note': ?adminNote,
        }).timeout(const Duration(seconds: 6));
        return;
      } catch (_) {
        // Fallback
      }

      final adminUser = _client.auth.currentUser;
      if (adminUser == null) {
        throw const AppException(
          message: 'Sesi admin tidak valid. Silakan login ulang.',
        );
      }

      final now = DateTime.now().toUtc().toIso8601String();

      final claimData = await _client
          .from('claims')
          .select('report_id')
          .eq('id', claimId)
          .single();
      final reportId = claimData['report_id'] as String;

      await _client.from('claims').update({
        'status': newStatus,
        'admin_note': ?adminNote,
        'reviewed_by': adminUser.id,
        'reviewed_at': now,
        'updated_at': now,
      }).eq('id', claimId);

      // Jika disetujui, update status laporan menjadi matched
      if (approve) {
        await _client.from('reports').update({
          'status': 'matched',
          'updated_at': now,
        }).eq('id', reportId);

        await _client.from('report_updates').insert({
          'report_id': reportId,
          'old_status': 'active',
          'new_status': 'matched',
          'note':
              'Klaim kepemilikan disetujui admin. Menjadwalkan proses serah terima fisik.',
          'changed_by': adminUser.id,
        });
      }
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memverifikasi klaim: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(
        message: 'Terjadi kesalahan saat memproses review klaim: $e',
      );
    }
  }

  /// Mengonfirmasi serah terima fisik (handover) dan memberikan +20 poin ke finder
  Future<void> confirmHandover({
    required String claimId,
    required String note,
  }) async {
    try {
      try {
        final rpcRes = await _client.rpc('admin_confirm_handover', params: {
          'p_claim_id': claimId,
          'p_confirmation_note': note,
        }).timeout(const Duration(seconds: 6));
        // Best-effort kosongkan tag loker di admin_note / locker_code jika RPC versi lama
        if (rpcRes is Map && rpcRes['report_id'] is String) {
          try {
            await releaseLocker(reportId: rpcRes['report_id'] as String);
          } catch (_) {}
        }
        return;
      } catch (_) {
        // Fallback
      }

      final adminUser = _client.auth.currentUser;
      if (adminUser == null) {
        throw const AppException(
          message: 'Sesi admin tidak valid. Silakan login ulang.',
        );
      }

      final now = DateTime.now().toUtc().toIso8601String();

      // Ambil claim dan report
      final claimData = await _client
          .from('claims')
          .select('report_id, claimant_id, status')
          .eq('id', claimId)
          .single();

      final reportId = claimData['report_id'] as String;
      final ownerId = claimData['claimant_id'] as String;

      final reportData = await _client
          .from('reports')
          .select('user_id, item_name, admin_note')
          .eq('id', reportId)
          .single();

      final finderId = reportData['user_id'] as String;
      final itemName = reportData['item_name'] as String;
      final cleanedNote = _stripLockerTag(reportData['admin_note'] as String?);

      // 1. Insert handover_records
      try {
        await _client.from('handover_records').insert({
          'report_id': reportId,
          'claim_id': claimId,
          'finder_id': finderId,
          'owner_id': ownerId,
          'admin_id': adminUser.id,
          'handover_at': now,
          'confirmation_note': note,
        });
      } catch (_) {
        // Handle duplicate record safely
      }

      // 2. Update claim & report status to completed + kosongkan loker
      await _client.from('claims').update({
        'status': 'completed',
        'updated_at': now,
      }).eq('id', claimId);

      try {
        await _client.from('reports').update({
          'status': 'completed',
          'locker_code': null,
          'admin_note': cleanedNote.isEmpty ? null : cleanedNote,
          'completed_at': now,
          'updated_at': now,
        }).eq('id', reportId);
      } on PostgrestException {
        await _client.from('reports').update({
          'status': 'completed',
          'admin_note': cleanedNote.isEmpty ? null : cleanedNote,
          'completed_at': now,
          'updated_at': now,
        }).eq('id', reportId);
      }

      // 3. Catat report_updates
      await _client.from('report_updates').insert({
        'report_id': reportId,
        'old_status': 'matched',
        'new_status': 'completed',
        'note': note,
        'changed_by': adminUser.id,
      });

      // 4. Berikan +20 poin tambahan ke penemu barang
      try {
        await _client.from('point_transactions').insert({
          'user_id': finderId,
          'report_id': reportId,
          'transaction_type': 'earn_returned',
          'points': 20,
          'description':
              'Poin serah terima barang temuan berhasil diselesaikan ($itemName)',
          'created_by': adminUser.id,
        });

        final userPoints = await _client
            .from('user_points')
            .select('balance, lifetime_earned')
            .eq('user_id', finderId)
            .maybeSingle();

        if (userPoints != null) {
          final oldBalance = (userPoints['balance'] as int?) ?? 0;
          final oldLifetime =
              (userPoints['lifetime_earned'] as int?) ?? 0;
          await _client.from('user_points').update({
            'balance': oldBalance + 20,
            'lifetime_earned': oldLifetime + 20,
            'updated_at': now,
          }).eq('user_id', finderId);
        }
      } catch (_) {
        // Aman jika sudah tercatat
      }
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal memproses serah terima: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException(
        message: 'Terjadi kesalahan saat mencatat serah terima: $e',
      );
    }
  }

  /// Mencari profil civitas UBSI berdasarkan NIM atau nama untuk Input Cepat Pos BAAK
  Future<UserProfile?> lookupStudentByNim(String nimOrQuery) async {
    final trimmed = nimOrQuery.trim();
    if (trimmed.isEmpty) return null;
    try {
      final exact = await _client
          .from(AppConstants.tableProfiles)
          .select()
          .eq('nim', trimmed)
          .maybeSingle()
          .timeout(const Duration(seconds: 8));
      if (exact != null) return UserProfile.fromJson(exact);

      final partial = await _client
          .from(AppConstants.tableProfiles)
          .select()
          .or('nim.ilike.%$trimmed%,full_name.ilike.%$trimmed%')
          .limit(1)
          .maybeSingle()
          .timeout(const Duration(seconds: 8));
      if (partial != null) return UserProfile.fromJson(partial);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Mendapatkan daftar kode loker BAAK (BOX 01 .. BOX 08) yang sedang terisi
  Future<Set<String>> fetchOccupiedLockers() async {
    final occupied = <String>{};
    try {
      List<dynamic> rows;
      try {
        rows = await _client
            .from(AppConstants.tableReports)
            .select('locker_code, admin_note')
            .inFilter('status', ['active', 'matched', 'pending'])
            .timeout(const Duration(seconds: 8));
      } on PostgrestException {
        rows = await _client
            .from(AppConstants.tableReports)
            .select('admin_note')
            .inFilter('status', ['active', 'matched', 'pending'])
            .timeout(const Duration(seconds: 8));
      }

      final noteRegex = RegExp(r'\[Loker:\s*(BOX\s*\d+)\]', caseSensitive: false);
      for (final row in rows) {
        final map = row as Map<String, dynamic>;
        final col = map['locker_code']?.toString().trim();
        if (col != null && col.isNotEmpty) {
          occupied.add(col.toUpperCase());
        }
        final note = map['admin_note']?.toString() ?? '';
        final match = noteRegex.firstMatch(note);
        if (match != null && match.group(1) != null) {
          occupied.add(match.group(1)!.toUpperCase());
        }
      }
    } catch (_) {}
    return occupied;
  }

  /// Membuat laporan langsung dari Meja Layanan Pos BAAK (Input Cepat Inventaris)
  Future<ReportModel> adminCreateReport({
    required String reportType,
    required String itemName,
    String? categoryId,
    required String location,
    required String description,
    String? secretNote,
    String? lockerCode,
    UserProfile? studentProfile,
    String? walkInNim,
    List<XFile> imageFiles = const [],
    bool publishImmediately = true,
  }) async {
    try {
      final adminUser = _client.auth.currentUser;
      if (adminUser == null) {
        throw const AppException(
          message: 'Sesi admin tidak valid. Silakan login ulang.',
        );
      }

      final prefix = reportType == 'found' ? 'FND' : 'LST';
      final year = DateTime.now().year;
      final randomSuffix = (1000 + Random().nextInt(9000)).toString();
      final reportCode = '$prefix-$year-$randomSuffix';
      final nowIso = DateTime.now().toUtc().toIso8601String();

      final targetUserId = studentProfile?.id ?? adminUser.id;
      final noteParts = <String>[
        if (lockerCode != null && lockerCode.isNotEmpty) '[Loker: $lockerCode]',
        if (studentProfile != null)
          'Civitas: ${studentProfile.fullName} (NIM ${studentProfile.nim ?? '-'})'
        else if (walkInNim != null && walkInNim.trim().isNotEmpty)
          'Walk-In NIM/ID: ${walkInNim.trim()}',
        if (publishImmediately) 'Diinput langsung melalui Pos BAAK.',
      ];
      final combinedAdminNote = noteParts.join(' • ');
      // secret_note disimpan di kolom terpisah — tidak digabung ke description
      final cleanDescription = description.trim();

      Map<String, dynamic> reportResponse;

      // Coba insert lengkap (dengan locker_code, secret_note, dan status target)
      try {
        reportResponse = await _client
            .from(AppConstants.tableReports)
            .insert({
              'report_code': reportCode,
              'user_id': targetUserId,
              'report_type': reportType,
              'item_name': itemName.trim(),
              'category_id': categoryId,
              'description': cleanDescription,
              'location': location.trim(),
              'incident_at': nowIso,
              'status': publishImmediately ? 'active' : 'pending',
              'admin_note': combinedAdminNote,
              'locker_code': lockerCode,
              'secret_note': secretNote?.trim(),
              if (publishImmediately) 'verified_by': adminUser.id,
              if (publishImmediately) 'verified_at': nowIso,
              if (publishImmediately && reportType == 'lost')
                'search_started_at': nowIso,
            })
            .select()
            .single();
      } on PostgrestException {
        // Fallback jika kolom baru / policy admin-insert belum dijalankan di Supabase
        reportResponse = await _client
            .from(AppConstants.tableReports)
            .insert({
              'report_code': reportCode,
              'user_id': adminUser.id,
              'report_type': reportType,
              'item_name': itemName.trim(),
              'category_id': categoryId,
              'description': cleanDescription,
              'location': location.trim(),
              'incident_at': nowIso,
              'status': 'pending',
              'admin_note': combinedAdminNote,
            })
            .select()
            .single();

        if (publishImmediately) {
          await approveReport(
            reportId: reportResponse['id'] as String,
            adminNote: combinedAdminNote,
          );
          reportResponse['status'] = 'active';
        }
      }

      final newReportId = reportResponse['id'] as String;

      // Upload foto fisik ke report-images
      final List<ReportImageModel> uploadedImages = [];
      for (int i = 0; i < imageFiles.length; i++) {
        final file = imageFiles[i];
        final bytes = await file.readAsBytes();
        if (bytes.isEmpty) continue;
        if (bytes.length > AppConstants.maxImageSizeBytes) {
          throw const AppException(
            message: 'Ukuran foto maksimal 5MB.',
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
            'pos_${DateTime.now().millisecondsSinceEpoch}_$i.$ext';
        final storagePath = '$newReportId/$fileName';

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

      // Catat timeline
      try {
        await _client.from(AppConstants.tableReportUpdates).insert({
          'report_id': newReportId,
          'old_status': null,
          'new_status': publishImmediately ? 'active' : 'pending',
          'note': publishImmediately
              ? 'Dicatat & diterbitkan langsung oleh Petugas Pos BAAK ($combinedAdminNote).'
              : 'Disimpan sebagai draf antrean Pos BAAK.',
          'changed_by': adminUser.id,
        });
      } catch (_) {}

      // Berikan +10 poin kejujuran jika barang temuan langsung diterbitkan untuk civitas terdaftar
      if (publishImmediately &&
          reportType == 'found' &&
          studentProfile != null) {
        try {
          await _client.from('point_transactions').insert({
            'user_id': studentProfile.id,
            'report_id': newReportId,
            'transaction_type': 'earn_report_verified',
            'points': 10,
            'description':
                'Poin titipan temuan Pos BAAK (${itemName.trim()})',
            'created_by': adminUser.id,
          });
          final currentPoints = await _client
              .from('user_points')
              .select('balance, lifetime_earned')
              .eq('user_id', studentProfile.id)
              .maybeSingle();
          if (currentPoints != null) {
            await _client.from('user_points').update({
              'balance': ((currentPoints['balance'] as int?) ?? 0) + 10,
              'lifetime_earned':
                  ((currentPoints['lifetime_earned'] as int?) ?? 0) + 10,
              'updated_at': nowIso,
            }).eq('user_id', studentProfile.id);
          }
        } catch (_) {}
      }

      return ReportModel.fromJson({
        ...reportResponse,
        'report_images': uploadedImages.map((img) => img.toJson()).toList(),
      });
    } on AppException {
      rethrow;
    } on PostgrestException catch (e) {
      throw AppException(
        message: 'Gagal menyimpan inventaris Pos: ${e.message}',
        code: e.code,
      );
    } catch (e) {
      throw AppException(
        message: 'Terjadi kesalahan saat menyimpan inventaris: $e',
      );
    }
  }

  /// Mengambil log serah terima barang terbaru untuk Dashboard Pos BAAK
  Future<List<HandoverLogItem>> fetchRecentHandovers({int limit = 6}) async {
    try {
      List<dynamic> rows;
      try {
        rows = await _client
            .from('handover_records')
            .select(
              'id, report_id, handover_at, recipient_name, recipient_nim, reports(item_name, report_code), owner:profiles!handover_records_owner_id_fkey(full_name, nim)',
            )
            .order('handover_at', ascending: false)
            .limit(limit)
            .timeout(const Duration(seconds: 8));
      } on PostgrestException {
        rows = await _client
            .from('handover_records')
            .select(
              'id, report_id, handover_at, reports(item_name, report_code), owner:profiles!handover_records_owner_id_fkey(full_name, nim)',
            )
            .order('handover_at', ascending: false)
            .limit(limit)
            .timeout(const Duration(seconds: 8));
      }

      final items = rows.map((row) {
        final m = row as Map<String, dynamic>;
        final rep = m['reports'] as Map<String, dynamic>?;
        final owner = m['owner'] as Map<String, dynamic>?;
        final walkinName = (m['recipient_name'] as String?)?.trim();
        final walkinNim = (m['recipient_nim'] as String?)?.trim();
        return HandoverLogItem(
          id: m['id'] as String,
          reportId: m['report_id'] as String,
          itemName: rep?['item_name'] as String? ?? 'Barang Kampus',
          reportCode: rep?['report_code'] as String? ?? '-',
          recipientName: owner?['full_name'] as String? ??
              (walkinName != null && walkinName.isNotEmpty
                  ? walkinName
                  : 'Civitas UBSI'),
          recipientNim: owner?['nim'] as String? ??
              (walkinNim != null && walkinNim.isNotEmpty ? walkinNim : null),
          handoverAt: DateTime.tryParse(m['handover_at']?.toString() ?? '') ??
              DateTime.now(),
        );
      }).toList();

      if (items.isNotEmpty) return items;
    } catch (_) {}

    // Fallback ke laporan berstatus completed jika handover_records kosong
    try {
      final completedRows = await _client
          .from(AppConstants.tableReports)
          .select('id, item_name, report_code, completed_at, updated_at')
          .eq('status', 'completed')
          .order('updated_at', ascending: false)
          .limit(limit)
          .timeout(const Duration(seconds: 8));

      return (completedRows as List).map((row) {
        final m = row as Map<String, dynamic>;
        return HandoverLogItem(
          id: m['id'] as String,
          reportId: m['id'] as String,
          itemName: m['item_name'] as String? ?? 'Barang Kampus',
          reportCode: m['report_code'] as String? ?? '-',
          recipientName: 'Pemilik Terverifikasi',
          handoverAt: DateTime.tryParse(
                (m['completed_at'] ?? m['updated_at'])?.toString() ?? '',
              ) ??
              DateTime.now(),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  /// Pencarian cepat tiket klaim atau kode laporan / NIM untuk Quick Handover
  Future<({ClaimModel? claim, ReportModel? report})> findTicketByQuery(
    String query,
  ) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return (claim: null, report: null);

    try {
      // 1. Cari di reports berdasarkan report_code exact/ilike
      final reportRow = await _client
          .from(AppConstants.tableReports)
          .select('*, categories(*), report_images(*)')
          .ilike('report_code', '%$trimmed%')
          .limit(1)
          .maybeSingle()
          .timeout(const Duration(seconds: 8));

      if (reportRow != null) {
        final report = ReportModel.fromJson(reportRow);
        // Cek apakah ada klaim aktif untuk laporan ini
        final claimRow = await _client
            .from('claims')
            .select(
              '*, reports(*, categories(*), report_images(*)), claimant:profiles!claims_claimant_id_fkey(*)',
            )
            .eq('report_id', report.id)
            .inFilter('status', ['pending', 'approved'])
            .limit(1)
            .maybeSingle();
        return (
          claim: claimRow != null ? ClaimModel.fromJson(claimRow) : null,
          report: report,
        );
      }

      // 2. Cari user berdasarkan NIM lalu cari klaim atau laporannya
      final student = await lookupStudentByNim(trimmed);
      if (student != null) {
        final claimRow = await _client
            .from('claims')
            .select(
              '*, reports(*, categories(*), report_images(*)), claimant:profiles!claims_claimant_id_fkey(*)',
            )
            .eq('claimant_id', student.id)
            .inFilter('status', ['pending', 'approved'])
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (claimRow != null) {
          return (claim: ClaimModel.fromJson(claimRow), report: null);
        }

        final userReportRow = await _client
            .from(AppConstants.tableReports)
            .select('*, categories(*), report_images(*)')
            .eq('user_id', student.id)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
        if (userReportRow != null) {
          return (claim: null, report: ReportModel.fromJson(userReportRow));
        }
      }
    } catch (_) {}

    return (claim: null, report: null);
  }

  /// Membaca catatan serah terima shift terbaru
  Future<ShiftNoteData> fetchLatestShiftNote() async {
    try {
      final row = await _client
          .from('admin_shift_notes')
          .select()
          .order('updated_at', ascending: false)
          .limit(1)
          .maybeSingle()
          .timeout(const Duration(seconds: 6));

      if (row != null) {
        return ShiftNoteData(
          id: row['id'] as String?,
          note: row['note'] as String? ?? '',
          shiftLabel: row['shift_label'] as String? ?? 'ADMIN BAAK SHIFT POS',
          updatedAt: DateTime.tryParse(row['updated_at']?.toString() ?? ''),
        );
      }
    } catch (_) {}

    return const ShiftNoteData(
      note:
          'Pastikan setiap pengambil barang membawa KTM fisik asli atau membuka Aplikasi Mahasiswa BSI Aktif sebelum verifikasi handover.',
      shiftLabel: 'ADMIN BAAK SHIFT POS',
    );
  }

  /// Menyimpan catatan serah terima shift petugas
  Future<ShiftNoteData> saveShiftNote({
    String? existingId,
    required String note,
    required String shiftLabel,
  }) async {
    final adminUser = _client.auth.currentUser;
    final nowIso = DateTime.now().toUtc().toIso8601String();
    try {
      if (existingId != null) {
        final updated = await _client
            .from('admin_shift_notes')
            .update({
              'note': note.trim(),
              'shift_label': shiftLabel.trim(),
              'updated_by': adminUser?.id,
              'updated_at': nowIso,
            })
            .eq('id', existingId)
            .select()
            .single();
        return ShiftNoteData(
          id: updated['id'] as String?,
          note: updated['note'] as String? ?? note.trim(),
          shiftLabel: updated['shift_label'] as String? ?? shiftLabel.trim(),
          updatedAt: DateTime.tryParse(updated['updated_at']?.toString() ?? ''),
        );
      } else {
        final inserted = await _client
            .from('admin_shift_notes')
            .insert({
              'note': note.trim(),
              'shift_label': shiftLabel.trim(),
              'updated_by': adminUser?.id,
              'updated_at': nowIso,
            })
            .select()
            .single();
        return ShiftNoteData(
          id: inserted['id'] as String?,
          note: inserted['note'] as String? ?? note.trim(),
          shiftLabel: inserted['shift_label'] as String? ?? shiftLabel.trim(),
          updatedAt:
              DateTime.tryParse(inserted['updated_at']?.toString() ?? ''),
        );
      }
    } catch (_) {
      // Tetap kembalikan nilai baru jika tabel SQL belum diterapkan agar UI responsif
      return ShiftNoteData(
        id: existingId,
        note: note.trim(),
        shiftLabel: shiftLabel.trim(),
        updatedAt: DateTime.now(),
      );
    }
  }
}
