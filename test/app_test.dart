import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:findit_bsi_kla/app/router.dart';
import 'package:findit_bsi_kla/app/theme/app_theme.dart';
import 'package:findit_bsi_kla/core/services/local_notification_service.dart';
import 'package:findit_bsi_kla/core/utils/validators.dart';
import 'package:findit_bsi_kla/features/admin/domain/admin_stats_model.dart';
import 'package:findit_bsi_kla/features/admin/presentation/admin_dashboard_screen.dart';
import 'package:findit_bsi_kla/features/admin/presentation/admin_manage_reports_screen.dart';
import 'package:findit_bsi_kla/features/admin/presentation/admin_manage_rewards_screen.dart';
import 'package:findit_bsi_kla/features/admin/presentation/admin_providers.dart';
import 'package:findit_bsi_kla/features/admin/presentation/admin_report_detail_screen.dart';
import 'package:findit_bsi_kla/features/admin/presentation/widgets/admin_pos_dialogs.dart';
import 'package:findit_bsi_kla/features/auth/domain/user_profile.dart';
import 'package:findit_bsi_kla/features/auth/presentation/auth_providers.dart';
import 'package:findit_bsi_kla/features/auth/presentation/login_screen.dart';
import 'package:findit_bsi_kla/features/claims/domain/claim_model.dart';
import 'package:findit_bsi_kla/features/claims/presentation/claim_detail_screen.dart';
import 'package:findit_bsi_kla/features/claims/presentation/claim_providers.dart';
import 'package:findit_bsi_kla/features/home/presentation/widgets/home_leaderboard_card.dart';
import 'package:findit_bsi_kla/features/leaderboard/domain/leaderboard_entry_model.dart';
import 'package:findit_bsi_kla/features/leaderboard/presentation/leaderboard_providers.dart';
import 'package:findit_bsi_kla/features/leaderboard/presentation/leaderboard_screen.dart';
import 'package:findit_bsi_kla/features/notifications/domain/app_notification_model.dart';
import 'package:findit_bsi_kla/features/notifications/presentation/notification_providers.dart';
import 'package:findit_bsi_kla/features/notifications/presentation/notifications_screen.dart';
import 'package:findit_bsi_kla/features/profile/domain/point_transaction_model.dart';
import 'package:findit_bsi_kla/features/profile/domain/user_points.dart';
import 'package:findit_bsi_kla/features/profile/presentation/edit_profile_screen.dart';
import 'package:findit_bsi_kla/features/profile/presentation/profile_screen.dart';
import 'package:findit_bsi_kla/features/reports/domain/report_image_model.dart';
import 'package:findit_bsi_kla/features/reports/domain/report_model.dart';
import 'package:findit_bsi_kla/features/reports/domain/report_update_model.dart';
import 'package:findit_bsi_kla/features/reports/presentation/case_history_screen.dart';
import 'package:findit_bsi_kla/features/reports/presentation/explore_screen.dart';
import 'package:findit_bsi_kla/features/reports/presentation/report_detail_screen.dart';
import 'package:findit_bsi_kla/features/reports/presentation/report_providers.dart';
import 'package:findit_bsi_kla/features/reports/presentation/widgets/report_progress_stepper.dart';
import 'package:findit_bsi_kla/features/reports/presentation/widgets/share_report_sheet.dart';
import 'package:findit_bsi_kla/shared/providers/common_providers.dart';
import 'package:findit_bsi_kla/features/rewards/domain/reward_model.dart';
import 'package:findit_bsi_kla/features/rewards/domain/reward_redemption_model.dart';
import 'package:findit_bsi_kla/features/rewards/presentation/reward_catalog_screen.dart';
import 'package:findit_bsi_kla/features/rewards/presentation/reward_providers.dart';
import 'package:findit_bsi_kla/features/rewards/presentation/widgets/reward_image_box.dart';
import 'package:findit_bsi_kla/shared/models/category_model.dart';

void main() {
  group('FormValidators Unit Tests', () {
    test('requiredField returns error when empty', () {
      expect(FormValidators.requiredField('', 'Nama'), 'Nama wajib diisi.');
      expect(FormValidators.requiredField('   ', 'Nama'), 'Nama wajib diisi.');
      expect(FormValidators.requiredField(null, 'Nama'), 'Nama wajib diisi.');
      expect(FormValidators.requiredField('Budi', 'Nama'), isNull);
    });

    test('email validator checks format properly', () {
      expect(FormValidators.email(''), 'Email wajib diisi.');
      expect(FormValidators.email('invalid-email'), 'Format email tidak valid.');
      expect(FormValidators.email('user@bsi.ac.id'), isNull);
    });

    test('nim validator enforces numeric and length', () {
      expect(FormValidators.nim(''), 'NIM wajib diisi.');
      expect(FormValidators.nim('12ABC'), 'NIM hanya boleh berisi angka.');
      expect(FormValidators.nim('123'), 'NIM harus antara 6 hingga 12 digit.');
      expect(FormValidators.nim('12210123'), isNull);
    });

    test('password and confirmPassword validate match', () {
      expect(FormValidators.password('123'), 'Kata sandi minimal 6 karakter.');
      expect(FormValidators.password('secret123'), isNull);
      expect(
        FormValidators.confirmPassword('secret456', 'secret123'),
        'Kata sandi konfirmasi tidak cocok.',
      );
      expect(
        FormValidators.confirmPassword('secret123', 'secret123'),
        isNull,
      );
    });
  });

  group('UserProfile Model Unit Tests', () {
    test('isAdmin property parses correctly', () {
      const user = UserProfile(
        id: 'user-1',
        fullName: 'Mahasiswa',
        role: 'user',
      );
      expect(user.isAdmin, isFalse);

      const admin = UserProfile(
        id: 'admin-1',
        fullName: 'Administrator',
        role: 'admin',
      );
      expect(admin.isAdmin, isTrue);
    });

    test('parses jurusan and avatarUrl fromJson, toJson, copyWith', () {
      final profile = UserProfile.fromJson({
        'id': 'user-99',
        'full_name': 'Rian Pratama',
        'nim': '12210892',
        'email': '12210892@bsi.ac.id',
        'avatar_url': 'https://example.com/avatars/user-99/avatar.jpg',
        'jurusan': 'Teknologi Informasi (S1)',
        'role': 'user',
      });

      expect(profile.jurusan, 'Teknologi Informasi (S1)');
      expect(profile.jurusanShort, 'Teknologi Informasi (S1)');
      expect(
        profile.avatarUrl,
        'https://example.com/avatars/user-99/avatar.jpg',
      );
      expect(profile.toJson()['jurusan'], 'Teknologi Informasi (S1)');

      final updated = profile.copyWith(jurusan: 'Sistem Informasi (S1)');
      expect(updated.jurusan, 'Sistem Informasi (S1)');
    });
  });

  group('ReportModel Unit Tests', () {
    test('Parses report model and helper getters correctly', () {
      final now = DateTime.now();
      final report = ReportModel(
        id: 'rep-1',
        reportCode: 'FND-2026-0001',
        userId: 'user-1',
        reportType: 'found',
        itemName: 'Kunci Motor Honda',
        location: 'Kantin Kaliabang',
        incidentAt: now,
        description: 'Ditemukan di meja kantin nomor 4.',
        status: 'pending',
        images: [
          ReportImageModel(
            id: 'img-1',
            reportId: 'rep-1',
            storagePath: 'rep-1/image1.jpg',
            isPrimary: true,
          ),
        ],
      );

      expect(report.isFound, isTrue);
      expect(report.isLost, isFalse);
      expect(report.isPending, isTrue);
      expect(report.isActive, isFalse);
      expect(report.primaryImagePath, 'rep-1/image1.jpg');
    });

    test('ReportUpdateModel parses status tracking', () {
      final update = ReportUpdateModel(
        id: 'up-1',
        reportId: 'rep-1',
        oldStatus: 'pending',
        newStatus: 'active',
        note: 'Laporan diverifikasi oleh admin.',
        createdAt: DateTime.now(),
      );

      expect(update.newStatus, 'active');
      expect(update.oldStatus, 'pending');
      expect(update.note, contains('admin'));
    });
  });

  group('ClaimModel Unit Tests', () {
    test('Parses claim getters and statuses correctly', () {
      final now = DateTime.now();
      final claim = ClaimModel(
        id: 'clm-1',
        reportId: 'rep-1',
        claimantId: 'user-2',
        proofDescription: 'Ada stiker Batman di bagian belakang.',
        proofStoragePath: 'user-2/proof.jpg',
        status: 'pending',
        createdAt: now,
        updatedAt: now,
      );

      expect(claim.isPending, isTrue);
      expect(claim.isApproved, isFalse);
      expect(claim.statusDisplay, 'Menunggu Pemeriksaan');
      expect(claim.proofStoragePath, 'user-2/proof.jpg');

      final approvedClaim = ClaimModel(
        id: 'clm-2',
        reportId: 'rep-1',
        claimantId: 'user-2',
        proofDescription: 'Ada stiker Batman.',
        status: 'approved',
        createdAt: now,
        updatedAt: now,
      );
      expect(approvedClaim.isApproved, isTrue);
      expect(approvedClaim.statusDisplay, 'Disetujui');
    });

    test('ClaimModel handles fromJson and toJson', () {
      final now = DateTime.now();
      final json = {
        'id': 'clm-100',
        'report_id': 'rep-50',
        'claimant_id': 'user-10',
        'proof_description': 'Wallpaper foto kucing putih.',
        'proof_storage_path': 'user-10/photo.jpg',
        'status': 'completed',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      };

      final model = ClaimModel.fromJson(json);
      expect(model.id, 'clm-100');
      expect(model.isCompleted, isTrue);
      expect(model.statusDisplay, 'Selesai');

      final serialized = model.toJson();
      expect(serialized['id'], 'clm-100');
      expect(serialized['status'], 'completed');
    });
  });

  group('AdminStatsModel Unit Tests', () {
    test('AdminStatsModel handles empty defaults and custom counts', () {
      final emptyStats = AdminStatsModel.empty();
      expect(emptyStats.pendingReportsCount, 0);
      expect(emptyStats.activeReportsCount, 0);
      expect(emptyStats.pendingClaimsCount, 0);
      expect(emptyStats.pendingRewardsCount, 0);

      const customStats = AdminStatsModel(
        pendingReportsCount: 5,
        activeReportsCount: 12,
        pendingClaimsCount: 3,
        pendingRewardsCount: 2,
      );
      expect(customStats.pendingReportsCount, 5);
      expect(customStats.activeReportsCount, 12);
      expect(customStats.pendingClaimsCount, 3);
      expect(customStats.pendingRewardsCount, 2);
    });
  });

  group('UserPoints & CategoryModel Unit Tests', () {
    test('UserPoints handles balance and defaults', () {
      const points = UserPoints(
        userId: 'user-1',
        balance: 50,
        lifetimeEarned: 50,
      );

      expect(points.balance, 50);
      expect(points.lifetimeEarned, 50);

      final fromJson = UserPoints.fromJson({'user_id': 'user-2'});
      expect(fromJson.balance, 0);
      expect(fromJson.lifetimeEarned, 0);
    });

    test('CategoryModel handles category JSON', () {
      final cat = CategoryModel.fromJson({
        'id': 'cat-1',
        'name': 'Elektronik',
        'icon_name': 'devices',
        'is_active': true,
      });

      expect(cat.name, 'Elektronik');
      expect(cat.isActive, isTrue);
      expect(cat.iconName, 'devices');
    });
  });

  group('RewardModel Unit Tests', () {
    test('isAvailable and stockDisplay compute correctly', () {
      final now = DateTime.now();
      final outOfStockReward = RewardModel(
        id: 'rwd-1',
        name: 'Gantungan Kunci BSI',
        pointsCost: 30,
        stock: 0,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );
      expect(outOfStockReward.isAvailable, isFalse);
      expect(outOfStockReward.stockDisplay, 'Stok Habis');

      final lowStockReward = RewardModel(
        id: 'rwd-2',
        name: 'Tumbler Custom',
        pointsCost: 75,
        stock: 3,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );
      expect(lowStockReward.isAvailable, isTrue);
      expect(lowStockReward.stockDisplay, 'Sisa 3 pcs');

      final ampleStockReward = RewardModel(
        id: 'rwd-3',
        name: 'Voucher Kantin Rp 10.000',
        pointsCost: 50,
        stock: 25,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      );
      expect(ampleStockReward.isAvailable, isTrue);
      expect(ampleStockReward.stockDisplay, 'Tersedia (25 pcs)');

      final inactiveReward = RewardModel(
        id: 'rwd-4',
        name: 'Hadiah Nonaktif',
        pointsCost: 50,
        stock: 10,
        isActive: false,
        createdAt: now,
        updatedAt: now,
      );
      expect(inactiveReward.isAvailable, isFalse);
    });

    test('RewardModel parses fromJson and serializes toJson', () {
      final now = DateTime.now();
      final json = {
        'id': 'rwd-10',
        'name': 'Buku Catatan Kampus',
        'description': 'Buku catatan bersampul hard cover BSI',
        'image_path': 'rewards/notebook.png',
        'points_cost': 40,
        'stock': 15,
        'is_active': true,
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
      };

      final reward = RewardModel.fromJson(json);
      expect(reward.id, 'rwd-10');
      expect(reward.name, 'Buku Catatan Kampus');
      expect(reward.pointsCost, 40);
      expect(reward.stock, 15);
      expect(reward.isAvailable, isTrue);

      final serialized = reward.toJson();
      expect(serialized['id'], 'rwd-10');
      expect(serialized['name'], 'Buku Catatan Kampus');
      expect(serialized['points_cost'], 40);
      expect(serialized['stock'], 15);
    });
  });

  group('RewardRedemptionModel Unit Tests', () {
    test('RewardRedemptionModel status and helpers', () {
      final now = DateTime.now();
      final redemption = RewardRedemptionModel(
        id: 'rdm-1',
        redemptionCode: 'RWD-A1B2C3',
        userId: 'user-1',
        rewardId: 'rwd-1',
        pointsSpent: 30,
        status: 'pending',
        createdAt: now,
        updatedAt: now,
      );

      expect(redemption.isPending, isTrue);
      expect(redemption.isFulfilled, isFalse);
      expect(redemption.isCancelled, isFalse);
      expect(redemption.statusDisplay, 'Siap Diambil');

      final fulfilled = RewardRedemptionModel(
        id: 'rdm-2',
        redemptionCode: 'RWD-D4E5F6',
        userId: 'user-1',
        rewardId: 'rwd-1',
        pointsSpent: 30,
        status: 'fulfilled',
        processedBy: 'admin-1',
        processedAt: now,
        createdAt: now,
        updatedAt: now,
      );
      expect(fulfilled.isFulfilled, isTrue);
      expect(fulfilled.statusDisplay, 'Sudah Diambil');

      final cancelled = RewardRedemptionModel(
        id: 'rdm-3',
        redemptionCode: 'RWD-G7H8I9',
        userId: 'user-1',
        rewardId: 'rwd-1',
        pointsSpent: 30,
        status: 'cancelled',
        createdAt: now,
        updatedAt: now,
      );
      expect(cancelled.isCancelled, isTrue);
      expect(cancelled.statusDisplay, 'Dibatalkan');
    });

    test('RewardRedemptionModel fromJson with relations', () {
      final now = DateTime.now();
      final json = {
        'id': 'rdm-10',
        'redemption_code': 'RWD-999XYZ',
        'user_id': 'usr-88',
        'reward_id': 'rwd-5',
        'points_spent': 50,
        'status': 'pending',
        'created_at': now.toIso8601String(),
        'updated_at': now.toIso8601String(),
        'rewards': {
          'id': 'rwd-5',
          'name': 'Kaos FindIt BSI',
          'points_cost': 50,
          'stock': 8,
          'created_at': now.toIso8601String(),
          'updated_at': now.toIso8601String(),
        },
        'profiles': {
          'id': 'usr-88',
          'full_name': 'Ahmad Fauzi',
          'nim': '12210101',
          'role': 'user',
        },
      };

      final model = RewardRedemptionModel.fromJson(json);
      expect(model.id, 'rdm-10');
      expect(model.redemptionCode, 'RWD-999XYZ');
      expect(model.pointsSpent, 50);
      expect(model.reward?.name, 'Kaos FindIt BSI');
      expect(model.user?.fullName, 'Ahmad Fauzi');
    });
  });

  group('PointTransactionModel Unit Tests', () {
    test('isPositive and formattedPoints handle earn and redeem', () {
      final now = DateTime.now();
      final earnTx = PointTransactionModel(
        id: 'tx-1',
        userId: 'user-1',
        transactionType: 'earn_returned',
        points: 20,
        createdAt: now,
      );
      expect(earnTx.isPositive, isTrue);
      expect(earnTx.formattedPoints, '+20');
      expect(earnTx.typeDisplay, 'Barang Berhasil Dikembalikan');

      final redeemTx = PointTransactionModel(
        id: 'tx-2',
        userId: 'user-1',
        transactionType: 'redeem',
        points: -30,
        createdAt: now,
      );
      expect(redeemTx.isPositive, isFalse);
      expect(redeemTx.formattedPoints, '-30');
      expect(redeemTx.typeDisplay, 'Penukaran Hadiah');

      final refundTx = PointTransactionModel(
        id: 'tx-3',
        userId: 'user-1',
        transactionType: 'refund',
        points: 30,
        createdAt: now,
      );
      expect(refundTx.typeDisplay, 'Pengembalian Poin (Refund)');
    });
  });

  group('LeaderboardEntryModel Unit Tests', () {
    test('displayName formats long and short names properly', () {
      const entryLong = LeaderboardEntryModel(
        rank: 1,
        userId: 'usr-1',
        fullName: 'Muhammad Rizky Pratama',
        returnedCount: 5,
        points: 120,
      );
      expect(entryLong.displayName, 'Muhammad Rizky');

      const entryShort = LeaderboardEntryModel(
        rank: 2,
        userId: 'usr-2',
        fullName: 'Siti Sarah',
        returnedCount: 3,
        points: 75,
      );
      expect(entryShort.displayName, 'Siti Sarah');
    });

    test('fromJson assigns rank and points accurately', () {
      final json = {
        'user_id': 'usr-3',
        'full_name': 'Budi Santoso',
        'nim': '12210555',
        'returned_count': 2,
        'lifetime_earned': 60,
      };

      final entry = LeaderboardEntryModel.fromJson(json, 3);
      expect(entry.rank, 3);
      expect(entry.userId, 'usr-3');
      expect(entry.fullName, 'Budi Santoso');
      expect(entry.nim, '12210555');
      expect(entry.returnedCount, 2);
      expect(entry.points, 60);
    });
  });

  group('AppTheme Button Layout Widget Tests', () {
    testWidgets(
      'OutlinedButton and ElevatedButton inside unconstrained Row render without layout errors',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ListView(
                children: [
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Tolak'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {},
                        child: const Text('Setujui'),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () {},
                        icon: const Icon(Icons.arrow_forward_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Tolak'), findsOneWidget);
        expect(find.text('Setujui'), findsOneWidget);
      },
    );
  });

  group('HomeLeaderboardCard & ReportProgressBar Widget Tests', () {
    testWidgets(
      'HomeLeaderboardCard renders Top 3 vertical bars and Rank 4-5 horizontal bars',
      (tester) async {
        final entries = [
          const LeaderboardEntryModel(
            rank: 1,
            userId: 'u1',
            fullName: 'Andi Pratama',
            returnedCount: 5,
            points: 150,
          ),
          const LeaderboardEntryModel(
            rank: 2,
            userId: 'u2',
            fullName: 'Budi Santoso',
            returnedCount: 3,
            points: 100,
          ),
          const LeaderboardEntryModel(
            rank: 3,
            userId: 'u3',
            fullName: 'Citra Dewi',
            returnedCount: 2,
            points: 80,
          ),
          const LeaderboardEntryModel(
            rank: 4,
            userId: 'u4',
            fullName: 'Dian Lestari',
            returnedCount: 1,
            points: 50,
          ),
          const LeaderboardEntryModel(
            rank: 5,
            userId: 'u5',
            fullName: 'Eko Wijaya',
            returnedCount: 1,
            points: 30,
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              leaderboardListProvider.overrideWith((ref) async => entries),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: HomeLeaderboardCard(),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Top 5 Pahlawan Kejujuran'), findsOneWidget);
        expect(find.text('#1'), findsOneWidget);
        expect(find.text('#2'), findsOneWidget);
        expect(find.text('#3'), findsOneWidget);
        expect(find.text('#4'), findsOneWidget);
        expect(find.text('#5'), findsOneWidget);
        expect(find.text('Andi Pratama'), findsOneWidget);
        expect(find.text('Eko Wijaya'), findsOneWidget);
      },
    );

    testWidgets(
      'ReportProgressBar shows lost report steps and matched guidance',
      (tester) async {
        final lostReport = ReportModel(
          id: 'r-lost-1',
          reportCode: 'LST-2026-0001',
          userId: 'u1',
          reportType: 'lost',
          itemName: 'KTM Mahasiswa',
          location: 'Gedung A',
          incidentAt: DateTime.now(),
          description: 'Hilang di tangga lantai 2.',
          status: 'matched',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ReportProgressBar(report: lostReport),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Diajukan'), findsOneWidget);
        expect(find.text('Dicari'), findsOneWidget);
        expect(find.text('Ditemukan'), findsOneWidget);
        expect(find.text('Selesai'), findsOneWidget);
        expect(find.textContaining('Loket BAAK'), findsOneWidget);
      },
    );

    testWidgets(
      'Neo-Brutalist LoginScreen renders LIVE SYNC, FindItLogo, role badges, and CTA',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const LoginScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('LIVE SYNC'), findsOneWidget);
        expect(find.text('V2.4'), findsOneWidget);
        expect(find.text('Selamat Datang Kembali!'), findsOneWidget);
        expect(find.text('MAHASISWA'), findsOneWidget);
        expect(find.text('DOSEN / STAF'), findsOneWidget);
        expect(find.text('SATPAM'), findsOneWidget);
        expect(find.text('MASUK SEKARANG'), findsOneWidget);
      },
    );

    testWidgets(
      'ProfileScreen renders KTM Digital with jurusan and photo edit affordances',
      (tester) async {
        const mockProfile = UserProfile(
          id: 'u-1',
          fullName: 'Rian Pratama',
          nim: '12210892',
          email: '12210892@bsi.ac.id',
          jurusan: 'Teknologi Informasi (S1)',
          role: 'user',
        );
        const mockPoints = UserPoints(
          userId: 'u-1',
          balance: 120,
          lifetimeEarned: 150,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentUserProfileProvider.overrideWith((ref) async => mockProfile),
              currentUserPointsProvider.overrideWith((ref) async => mockPoints),
              userReportsProvider.overrideWith((ref) async => []),
              myClaimsProvider.overrideWith((ref) async => []),
              leaderboardListProvider.overrideWith((ref) async => []),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ProfileScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Rian Pratama'), findsOneWidget);
        expect(find.text('NIM 12210892'), findsOneWidget);
        expect(find.text('Teknologi Informasi (S1)'), findsOneWidget);
        expect(find.byIcon(Icons.camera_alt_rounded), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Edit Profil, Foto & Jurusan'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Edit Profil, Foto & Jurusan'), findsOneWidget);
      },
    );

    testWidgets(
      'EditProfileScreen renders photo picker, NIM, and JURUSAN / PRODI dropdown',
      (tester) async {
        const mockProfile = UserProfile(
          id: 'u-1',
          fullName: 'Rian Pratama',
          nim: '12210892',
          jurusan: 'Sistem Informasi (S1)',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentUserProfileProvider.overrideWith((ref) async => mockProfile),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const EditProfileScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('EDIT PROFIL'), findsOneWidget);
        expect(find.text('Ubah Foto Profil (Maks 5MB)'), findsOneWidget);
        expect(find.text('JURUSAN / PRODI'), findsOneWidget);
        expect(find.text('Sistem Informasi (S1)'), findsOneWidget);
        expect(find.text('SIMPAN PERUBAHAN'), findsOneWidget);
      },
    );

    test('Share link and message generator produces valid report link', () {
      final report = ReportModel(
        id: 'rep-share-1',
        reportCode: 'FND-2026-8812',
        userId: 'u-1',
        reportType: 'found',
        itemName: 'KTM BSI & Dompet',
        location: 'Lab 3',
        incidentAt: DateTime(2026, 11, 29, 9, 30),
        description: 'Ditemukan di Lab 3.',
        status: 'active',
      );

      final link = buildReportShareLink(report.id);
      final msg = buildReportShareMessage(report);

      expect(link, contains('/report/rep-share-1'));
      expect(msg, contains('KTM BSI & Dompet'));
      expect(msg, contains('FND-2026-8812'));
      expect(msg, contains(link));
    });

    testWidgets(
      'ReportDetailScreen renders Neo-Brutalist layout with progress bar and validation card',
      (tester) async {
        final foundReport = ReportModel(
          id: 'rep-det-1',
          reportCode: 'FND-2026-8542',
          userId: 'finder-1',
          reportType: 'found',
          itemName: 'KTM BSI & Dompet Kulit',
          categoryName: 'Dokumen & Kartu',
          location: 'Pos Satpam Gedung A',
          incidentAt: DateTime(2026, 11, 29, 9, 30),
          description: 'Ditemukan tertinggal di bangku baris ketiga.',
          status: 'active',
          authorProfile: const UserProfile(
            id: 'finder-1',
            fullName: 'Mahasiswa TI',
            nim: '12220199',
            jurusan: 'Teknologi Informasi (S1)',
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentAuthUserProvider.overrideWith((ref) => null),
              reportDetailProvider('rep-det-1')
                  .overrideWith((ref) async => foundReport),
              claimForReportProvider('rep-det-1')
                  .overrideWith((ref) async => null),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ReportDetailScreen(reportId: 'rep-det-1'),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Detail Barang'), findsOneWidget);
        expect(find.text('TERVERIFIKASI KAMPUS'), findsOneWidget);
        expect(find.text('#FND-2026-8542'), findsOneWidget);
        expect(find.text('KTM BSI & Dompet Kulit'), findsOneWidget);
        expect(find.text('PENEMU'), findsOneWidget);
        expect(find.text('Ajukan Klaim'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Uji Validasi Kepemilikan'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Uji Validasi Kepemilikan'), findsOneWidget);
      },
    );

    testWidgets(
      'ExploreScreen renders Neo-Brutalist header, filters, and report list cards',
      (tester) async {
        final sampleReports = [
          ReportModel(
            id: 'r-exp-1',
            reportCode: 'LST-2026-2960',
            userId: 'u-2',
            reportType: 'lost',
            itemName: 'Tas Ransel Eiger Hitam',
            categoryName: 'Tas',
            location: 'Gedung A Lantai 4',
            incidentAt: DateTime(2026, 11, 29),
            description: 'Ada gantungan kunci BSI.',
            status: 'active',
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              publicReportsProvider.overrideWith((ref) async => sampleReports),
              categoriesProvider
                  .overrideWith((ref) async => defaultCampusCategories),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ExploreScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('JELAJAHI LAPORAN'), findsOneWidget);
        expect(find.text('Tas Ransel Eiger Hitam'), findsOneWidget);
        expect(find.text('LST-2026-2960'), findsOneWidget);
        expect(find.text('Saya Menemukan'), findsOneWidget);
      },
    );

    testWidgets(
      'ProfileScreen does not render Portal Administrator menu card',
      (tester) async {
        const mockAdminProfile = UserProfile(
          id: 'admin-1',
          fullName: 'Petugas BAAK',
          nim: '999001',
          email: 'admin@bsi.ac.id',
          role: 'admin',
        );
        const mockPoints = UserPoints(
          userId: 'admin-1',
          balance: 0,
          lifetimeEarned: 0,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentUserProfileProvider
                  .overrideWith((ref) async => mockAdminProfile),
              currentUserPointsProvider.overrideWith((ref) async => mockPoints),
              userReportsProvider.overrideWith((ref) async => []),
              myClaimsProvider.overrideWith((ref) async => []),
              leaderboardListProvider.overrideWith((ref) async => []),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ProfileScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('Portal Administrator'), findsNothing);
      },
    );

    testWidgets(
      'AdminDashboardScreen renders latest Neo-Brutalist Pos BAAK layout',
      (tester) async {
        const mockAdminStats = AdminStatsModel(
          pendingReportsCount: 2,
          activeReportsCount: 5,
          pendingClaimsCount: 3,
          pendingRewardsCount: 1,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              adminStatsProvider.overrideWith((ref) async => mockAdminStats),
              pendingClaimsQueueProvider.overrideWith((ref) async => []),
              pendingReportsQueueProvider.overrideWith((ref) async => []),
              adminActiveReportsProvider.overrideWith((ref) async => []),
              leaderboardListProvider.overrideWith((ref) async => []),
              adminRecentHandoversProvider.overrideWith((ref) async => []),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AdminDashboardScreen(),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('POSKO BAAK KALIABANG'), findsOneWidget);
        expect(find.text('INPUT TEMUAN POS'), findsOneWidget);
        expect(find.text('VALIDASI KLAIM'), findsOneWidget);
        expect(find.text('Pahlawan Kejujuran'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Antrean Verifikasi Pos'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Antrean Verifikasi Pos'), findsOneWidget);
      },
    );

    testWidgets(
      'routerProvider sends logged-in admin straight to /admin AdminDashboardScreen',
      (tester) async {
        const fakeAdminUser = User(
          id: 'admin-1',
          appMetadata: {'role': 'admin'},
          userMetadata: {'role': 'admin'},
          aud: 'authenticated',
          createdAt: '2026-11-30T00:00:00Z',
        );
        const mockAdminProfile = UserProfile(
          id: 'admin-1',
          fullName: 'Petugas BAAK',
          nim: '999001',
          email: 'admin@bsi.ac.id',
          role: 'admin',
        );
        const mockAdminStats = AdminStatsModel(
          pendingReportsCount: 1,
          activeReportsCount: 4,
          pendingClaimsCount: 2,
          pendingRewardsCount: 0,
        );

        dynamic routerRef;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentAuthUserProvider.overrideWith((ref) => fakeAdminUser),
              currentUserProfileProvider
                  .overrideWith((ref) async => mockAdminProfile),
              adminStatsProvider.overrideWith((ref) async => mockAdminStats),
              pendingClaimsQueueProvider.overrideWith((ref) async => []),
              pendingReportsQueueProvider.overrideWith((ref) async => []),
              adminActiveReportsProvider.overrideWith((ref) async => []),
              leaderboardListProvider.overrideWith((ref) async => []),
              adminRecentHandoversProvider.overrideWith((ref) async => []),
            ],
            child: Consumer(
              builder: (context, ref, _) {
                final router = ref.watch(routerProvider);
                routerRef = router;
                return MaterialApp.router(
                  theme: AppTheme.lightTheme,
                  routerConfig: router,
                );
              },
            ),
          ),
        );

        // Wait a frame so currentUserProfileProvider resolves, navigate to /login,
        // settle the transition so SplashScreen unmounts before its 1500ms timer fires
        await tester.pump();
        routerRef.go('/login');
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        expect(
          routerRef.routerDelegate.currentConfiguration.uri.path,
          '/admin',
        );
        expect(find.byType(AdminDashboardScreen), findsOneWidget);
        expect(find.text('POSKO BAAK KALIABANG'), findsOneWidget);
        expect(find.text('KELOLA'), findsOneWidget);
        expect(find.text('LAPORAN'), findsOneWidget);
        expect(find.text('POIN'), findsOneWidget);
        expect(find.text('PROFIL'), findsOneWidget);

        // Even if routed to student /home, admin is redirected back to /admin
        routerRef.go('/home');
        await tester.pumpAndSettle();
        expect(find.byType(AdminDashboardScreen), findsOneWidget);
      },
    );

    test('ReportModel parses locker_code, secret_note, and linked_report_id',
        () {
      final report = ReportModel.fromJson({
        'id': 'rep-900',
        'report_code': 'FND-2026-9001',
        'user_id': 'user-1',
        'report_type': 'found',
        'item_name': 'Kunci Motor Honda',
        'description': 'Ditemukan di parkiran barat',
        'location': 'Parkiran Barat',
        'incident_at': '2026-11-30T10:00:00.000Z',
        'status': 'matched',
        'locker_code': 'BOX 03',
        'secret_note': 'Gantungan kelinci cokelat',
        'linked_report_id': 'rep-lost-1',
      });

      expect(report.lockerCode, 'BOX 03');
      expect(report.secretNote, 'Gantungan kelinci cokelat');
      expect(report.linkedReportId, 'rep-lost-1');
      expect(report.isMatched, isTrue);
      expect(
        extractLockerCode('[Loker: BOX 01] • note', lockerCodeColumn: 'BOX 03'),
        'BOX 03',
      );
      expect(extractLockerCode('[Loker: box 05] • note'), 'BOX 05');
    });

    testWidgets('EditProfileScreen hides NIM field for admin accounts',
        (tester) async {
      final adminUser = User(
        id: 'admin-edit-1',
        appMetadata: const {},
        userMetadata: const {},
        aud: 'authenticated',
        createdAt: DateTime(2026, 1, 1).toIso8601String(),
        email: 'admin.pos@bsi.ac.id',
      );
      const adminProfile = UserProfile(
        id: 'admin-edit-1',
        fullName: 'Petugas BAAK',
        email: 'admin.pos@bsi.ac.id',
        role: 'admin',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentAuthUserProvider.overrideWith((ref) => adminUser),
            currentUserProfileProvider
                .overrideWith((ref) async => adminProfile),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const EditProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DATA PETUGAS POSKO BAAK'), findsOneWidget);
      expect(find.text('DATA CIVITAS'), findsNothing);
      expect(find.text('NAMA PETUGAS'), findsOneWidget);
      expect(find.text('Admin Posko BAAK • Kampus Kaliabang'), findsOneWidget);
      expect(find.text('JURUSAN / PRODI'), findsNothing);
      expect(find.text('NIM'), findsNothing);
      expect(find.text('Nomor Induk Mahasiswa'), findsNothing);
      expect(
        find.text(
          'Email terhubung dengan akun Petugas Posko BAAK dan tidak dapat diubah di sini.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
        'AdminManageReportsScreen exposes Match, Walk-In Handover, and Locker controls',
        (tester) async {
      final now = DateTime(2026, 11, 30, 9, 0);
      final activeFound = ReportModel(
        id: 'fnd-1',
        reportCode: 'FND-2026-1001',
        userId: 'u-1',
        reportType: 'found',
        itemName: 'Dompet Kulit Hitam',
        description: 'Ditemukan di Lab 3',
        location: 'Lab 3',
        incidentAt: now,
        status: 'active',
        lockerCode: 'BOX 02',
      );
      final activeLost = ReportModel(
        id: 'lst-1',
        reportCode: 'LST-2026-2002',
        userId: 'u-2',
        reportType: 'lost',
        itemName: 'Kunci Motor Vario',
        description: 'Hilang di parkiran',
        location: 'Parkiran Barat',
        incidentAt: now,
        status: 'active',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserProfileProvider.overrideWith(
              (ref) async => const UserProfile(
                id: 'adm-1',
                fullName: 'Admin Pos',
                role: 'admin',
              ),
            ),
            adminAnalyticsReportsProvider
                .overrideWith((ref) async => [activeFound, activeLost]),
            pendingClaimsQueueProvider.overrideWith((ref) async => []),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AdminManageReportsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to 'SIAP DIAMBIL' tab to inspect active found & lost cards
      await tester.tap(find.text('SIAP DIAMBIL'));
      await tester.pumpAndSettle();

      expect(find.text('Disimpan di BOX 02'), findsOneWidget);
      expect(find.text('SERAH TERIMA WALK-IN (TANPA KLAIM)'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('COCOKKAN TEMUAN'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('COCOKKAN TEMUAN'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('KELOLA LOKER BAAK (BOX 01–08)'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('KELOLA LOKER BAAK (BOX 01–08)'), findsOneWidget);
    });

    test('ReportModel preserves exact instant via UTC ISO-8601 serialization',
        () {
      final localTime = DateTime(2026, 12, 6, 14, 30);
      final report = ReportModel(
        id: 'rep-tz-1',
        reportCode: 'LST-2026-3001',
        userId: 'u-1',
        reportType: 'lost',
        itemName: 'Flashdisk',
        description: 'Tertinggal di Lab 1',
        location: 'Lab 1',
        incidentAt: localTime,
      );

      final json = report.toJson();
      final iso = json['incident_at'] as String;
      expect(iso.endsWith('Z'), isTrue);

      final parsed = ReportModel.fromJson(json);
      expect(parsed.incidentAt.isUtc, isFalse);
      expect(parsed.incidentAt.millisecondsSinceEpoch,
          localTime.millisecondsSinceEpoch);
      expect(parsed.incidentAt.hour, localTime.hour);
      expect(parsed.incidentAt.minute, localTime.minute);
    });

    testWidgets(
        'AdminManageRewardsScreen shows RewardImageBox, stock controls, and Add button',
        (tester) async {
      final now = DateTime(2026, 12, 6, 10, 0);
      final mockRewards = [
        RewardModel(
          id: 'rew-1',
          name: 'Tumbler FindIt',
          description: 'Tumbler stainless 500ml',
          pointsCost: 200,
          stock: 12,
          isActive: true,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminRewardsListProvider.overrideWith((ref) async => mockRewards),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AdminManageRewardsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(RewardImageBox), findsOneWidget);
      expect(find.text('Tumbler FindIt'), findsOneWidget);
      expect(find.text('12 pcs'), findsOneWidget);
      expect(find.text('Tambah Hadiah'), findsOneWidget);
      expect(find.text('Edit / Foto'), findsOneWidget);
    });

    testWidgets(
        'AdminReportDetailScreen displays location, incident date, reported date, and category',
        (tester) async {
      final incident = DateTime(2026, 12, 6, 9, 45);
      final created = DateTime(2026, 12, 6, 10, 15);
      final report = ReportModel(
        id: 'rep-detail-1',
        reportCode: 'FND-2026-5512',
        userId: 'u-1',
        reportType: 'found',
        itemName: 'KTM BSI & Dompet',
        categoryName: 'Dokumen & Kartu',
        description: 'Ditemukan di Lab 3',
        location: 'Lab Komputer 3 Lt. 2',
        incidentAt: incident,
        createdAt: created,
        status: 'pending',
        authorProfile: const UserProfile(
          id: 'u-1',
          fullName: 'Rafi Alamsyah',
          nim: '12210892',
          email: 'rafi@bsi.ac.id',
        ),
      );

      final mockPendingClaim = ClaimModel(
        id: 'claim-rev-1',
        reportId: 'rep-detail-1',
        claimantId: 'u-claim-1',
        proofDescription: 'Ada foto KTM atas nama Andi di dalam dompet.',
        status: 'pending',
        createdAt: created,
        updatedAt: created,
        claimant: const UserProfile(
          id: 'u-claim-1',
          fullName: 'Andi Saputra',
          nim: '12210999',
          email: 'andi@bsi.ac.id',
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportDetailProvider('rep-detail-1').overrideWith((ref) async => report),
            reportUpdatesProvider('rep-detail-1').overrideWith((ref) async => []),
            pendingClaimsQueueProvider
                .overrideWith((ref) async => [mockPendingClaim]),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AdminReportDetailScreen(reportId: 'rep-detail-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Detail Verifikasi Laporan'), findsOneWidget);
      expect(find.textContaining('Lab Komputer 3 Lt. 2'), findsOneWidget);
      expect(find.textContaining('Waktu Kejadian:'), findsOneWidget);
      expect(find.textContaining('Waktu Dilaporkan:'), findsOneWidget);
      expect(find.textContaining('09:45 WIB'), findsOneWidget);
      expect(find.textContaining('10:15 WIB'), findsOneWidget);
      expect(find.text('Kategori: Dokumen & Kartu'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Tinjau & Verifikasi Klaim'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Pengajuan Klaim Masuk (1)'), findsOneWidget);
      expect(find.text('Tinjau & Verifikasi Klaim'), findsOneWidget);
    });
  });

  group('FindIt Neo-Brutalism & Flow Updates Tests', () {
    test('sortCategoriesWithLainnyaLast places Lainnya at the very end', () {
      const unsorted = [
        CategoryModel(id: '1', name: 'Lainnya', iconName: 'more_horiz'),
        CategoryModel(id: '2', name: 'Elektronik', iconName: 'laptop'),
        CategoryModel(id: '3', name: 'Kunci', iconName: 'key'),
        CategoryModel(id: '4', name: 'Aksesoris', iconName: 'watch'),
      ];

      final sorted = sortCategoriesWithLainnyaLast(unsorted);
      expect(sorted.map((c) => c.name).toList(), [
        'Aksesoris',
        'Elektronik',
        'Kunci',
        'Lainnya',
      ]);
    });

    test('LocalNotificationService.buildStatusCopy produces natural FindIt Indonesian',
        () {
      final lostActive = LocalNotificationService.buildStatusCopy(
        reportCode: 'LST-01',
        itemName: 'Dompet Kulit',
        reportType: 'lost',
        newStatus: 'active',
      );
      expect(lostActive.title, 'Laporan Kehilangan Aktif • LST-01');
      expect(lostActive.body, contains('Dompet Kulit'));

      final foundMatched = LocalNotificationService.buildStatusCopy(
        reportCode: 'FND-02',
        itemName: 'KTM BSI',
        reportType: 'found',
        newStatus: 'matched',
      );
      expect(foundMatched.title, 'Ada Pengaju Klaim / Kecocokan • FND-02');
      expect(foundMatched.body, contains('KTM BSI'));

      final completed = LocalNotificationService.buildStatusCopy(
        reportCode: 'LST-03',
        itemName: 'Kunci Motor',
        reportType: 'lost',
        newStatus: 'completed',
      );
      expect(completed.title, 'Barang Kembali & Kasus Selesai • LST-03');
      expect(completed.body, contains('Kunci Motor'));

      final rejected = LocalNotificationService.buildStatusCopy(
        reportCode: 'FND-04',
        itemName: 'Botol Minum',
        reportType: 'found',
        newStatus: 'rejected',
      );
      expect(rejected.title, 'Laporan Perlu Perbaikan • FND-04');
      expect(rejected.body, contains('Botol Minum'));
    });

    testWidgets(
        'CaseHistoryScreen renders Neo-Brutalist header, single-line pills, and case cards',
        (tester) async {
      final cases = [
        ReportModel(
          id: 'case-1',
          reportCode: 'LST-2026-101',
          userId: 'u-1',
          reportType: 'lost',
          itemName: 'Charger Laptop',
          categoryName: 'Elektronik',
          description: 'Tertinggal di Ruang 305',
          location: 'Ruang 305',
          incidentAt: DateTime(2026, 12, 2, 10, 0),
          status: 'completed',
        ),
        ReportModel(
          id: 'case-2',
          reportCode: 'FND-2026-102',
          userId: 'u-2',
          reportType: 'found',
          itemName: 'Payung Lipat',
          categoryName: 'Lainnya',
          description: 'Ditemukan di Lobi Utama',
          location: 'Lobi Utama',
          incidentAt: DateTime(2026, 12, 6, 8, 30),
          status: 'active',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            caseHistoryReportsProvider.overrideWith((ref) async => cases),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CaseHistoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Riwayat Kasus Kampus'), findsOneWidget);
      expect(find.text('Transparansi Penyelesaian Kasus'), findsOneWidget);
      expect(find.text('Berhasil Ketemu'), findsOneWidget);
      expect(find.text('Belum Ketemu'), findsOneWidget);
      expect(find.text('Charger Laptop'), findsOneWidget);
      expect(find.text('Payung Lipat'), findsOneWidget);
      expect(find.text('Berhasil Ditemukan & Kembali'), findsOneWidget);
    });

    testWidgets(
        'RewardCatalogScreen renders Neo-Brutalist saldo header, full title, and rewards',
        (tester) async {
      final now = DateTime(2026, 12, 6, 10, 0);
      final rewards = [
        RewardModel(
          id: 'r-1',
          name: 'Gantungan Kunci FindIt',
          description: 'Aksesoris resmi FindIt UBSI Kaliabang',
          pointsCost: 30,
          stock: 15,
          isActive: true,
          createdAt: now,
          updatedAt: now,
        ),
        RewardModel(
          id: 'r-2',
          name: 'Totebag Canvas Kaliabang',
          description: 'Totebag kanvas tebal edisi Kaliabang',
          pointsCost: 120,
          stock: 8,
          isActive: true,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentUserPointsProvider.overrideWith(
              (ref) async => const UserPoints(
                userId: 'u-1',
                balance: 90,
                lifetimeEarned: 150,
              ),
            ),
            rewardCatalogProvider.overrideWith((ref) async => rewards),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const RewardCatalogScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Katalog Hadiah Kampus'), findsOneWidget);
      expect(find.text('SALDO POIN KEJUJURAN'), findsOneWidget);
      expect(find.text('90 Poin'), findsOneWidget);
      expect(find.text('Pilihan Cinderamata'), findsOneWidget);
      expect(find.text('Kupon Saya'), findsOneWidget);
      expect(find.text('Gantungan Kunci FindIt'), findsOneWidget);
      expect(find.text('Poin Cukup'), findsOneWidget);
      expect(find.text('Tukarkan Sekarang'), findsOneWidget);
      expect(find.text('Butuh 30 Poin Lagi'), findsOneWidget);
    });

    testWidgets(
        'LeaderboardScreen renders Neo-Brutalist hero, Top 3 podium, and Civitas list',
        (tester) async {
      const entries = [
        LeaderboardEntryModel(
          rank: 1,
          userId: 'u-1',
          fullName: 'Rafi Alamsyah',
          returnedCount: 5,
          points: 150,
        ),
        LeaderboardEntryModel(
          rank: 2,
          userId: 'u-2',
          fullName: 'Siti Aminah',
          returnedCount: 3,
          points: 90,
        ),
        LeaderboardEntryModel(
          rank: 3,
          userId: 'u-3',
          fullName: 'Maulana Riski',
          returnedCount: 3,
          points: 90,
        ),
        LeaderboardEntryModel(
          rank: 4,
          userId: 'u-4',
          fullName: 'Atha Pratama',
          returnedCount: 0,
          points: 0,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            leaderboardListProvider.overrideWith((ref) async => entries),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LeaderboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Peringkat Kejujuran Civitas'), findsOneWidget);
      expect(find.text('Pahlawan Kejujuran UBSI'), findsOneWidget);
      expect(find.text('#1'), findsOneWidget);
      expect(find.text('#2'), findsOneWidget);
      expect(find.text('#3'), findsOneWidget);
      expect(find.text('Peringkat Civitas'), findsOneWidget);
      expect(find.text('4 - 4'), findsOneWidget);
      expect(find.text('Atha Pratama'), findsOneWidget);
    });

    test('AppNotificationModel parses JSON and normalizes report status type',
        () {
      final model = AppNotificationModel.fromJson({
        'id': 'notif-1',
        'user_id': 'u-1',
        'title': 'Kabar Baik! Barang Anda Ditemukan • LST-01',
        'body': 'Sudah ditemukan oleh civitas.',
        'type': 'report_matched',
        'related_report_id': 'rep-1',
        'is_read': false,
        'created_at': '2026-12-06T10:30:00.000Z',
      });

      expect(model.id, 'notif-1');
      expect(model.normalizedStatus, 'matched');
      expect(model.isRead, isFalse);
      expect(model.relatedReportId, 'rep-1');
      expect(model.copyWith(isRead: true).isRead, isTrue);
    });

    testWidgets(
        'NotificationsScreen displays FindIt notifications, filters unread, and marks all read',
        (tester) async {
      final now = DateTime(2026, 12, 6, 18, 0);
      final mockItems = [
        AppNotificationModel(
          id: 'n-1',
          userId: 'u-1',
          title: 'Kabar Baik! Barang Anda Ditemukan • LST-2026-01',
          body: '"Dompet Hitam" sudah ditemukan dan diamankan di Pos BAAK.',
          type: 'report_matched',
          relatedReportId: 'rep-1',
          isRead: false,
          createdAt: now,
        ),
        AppNotificationModel(
          id: 'n-2',
          userId: 'u-1',
          title: 'Laporan Kehilangan Aktif • LST-2026-01',
          body: 'Laporan "Dompet Hitam" telah diverifikasi Pos BAAK.',
          type: 'report_active',
          relatedReportId: 'rep-1',
          isRead: true,
          createdAt: now.subtract(const Duration(hours: 2)),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rawUserNotificationsProvider.overrideWith((ref) async => mockItems),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const NotificationsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Notifikasi'), findsOneWidget);
      expect(find.text('Pusat Pemberitahuan'), findsOneWidget);
      expect(find.text('1 Baru'), findsOneWidget);
      expect(find.text('Semua (2)'), findsOneWidget);
      expect(find.text('Belum Dibaca (1)'), findsOneWidget);
      expect(find.text('BARU'), findsOneWidget);
      expect(
        find.text('Kabar Baik! Barang Anda Ditemukan • LST-2026-01'),
        findsOneWidget,
      );

      // Filter to unread only
      await tester.tap(find.text('Belum Dibaca (1)'));
      await tester.pumpAndSettle();
      expect(
        find.text('Laporan Kehilangan Aktif • LST-2026-01'),
        findsNothing,
      );

      // Mark all as read -> local state clears unread count
      await tester.tap(find.text('Tandai Dibaca'));
      await tester.pumpAndSettle();
      expect(find.text('Terbaca Semua'), findsOneWidget);
      expect(find.text('Tidak Ada Notifikasi Baru'), findsOneWidget);
    });

    test('LocalNotificationService.tryAcquireDedupKey prevents duplicate popups',
        () {
      expect(LocalNotificationService.tryAcquireDedupKey('rep-99_matched'),
          isTrue);
      expect(LocalNotificationService.tryAcquireDedupKey('rep-99_matched'),
          isFalse);
      expect(LocalNotificationService.tryAcquireDedupKey('rep-99_completed'),
          isTrue);
    });

    testWidgets(
        'ClaimDetailScreen Kembali button navigates safely when stack cannot pop',
        (tester) async {
      final claim = ClaimModel(
        id: 'claim-nav-1',
        reportId: 'rep-1',
        claimantId: 'u-1',
        proofDescription: 'Ada stiker kucing di dalam dompet',
        status: 'pending',
        createdAt: DateTime(2026, 12, 21, 9, 18),
        updatedAt: DateTime(2026, 12, 21, 9, 18),
      );

      final testRouter = GoRouter(
        initialLocation: '/claim-detail/claim-nav-1',
        routes: [
          GoRoute(
            path: '/claim-detail/:id',
            builder: (context, state) => ClaimDetailScreen(
              claimId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: '/my-reports',
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('Halaman Laporan Saya')),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            claimDetailProvider('claim-nav-1').overrideWith((ref) async => claim),
          ],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: testRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Detail Status Klaim'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Kembali'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Kembali'));
      await tester.pumpAndSettle();

      expect(find.text('Halaman Laporan Saya'), findsOneWidget);
    });

    testWidgets(
        'LeaderboardScreen limits display to Top 10 sorted by returnedCount descending',
        (tester) async {
      final entries = List.generate(
        12,
        (i) => LeaderboardEntryModel(
          rank: i + 1,
          userId: 'u-${i + 1}',
          fullName: 'Mahasiswa ${i + 1}',
          returnedCount: i + 1, // Mahasiswa 12 has most (12)
          points: (12 - i) * 10,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            leaderboardListProvider.overrideWith((ref) async => entries),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const LeaderboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mahasiswa 12'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('4 - 10'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('4 - 10'), findsOneWidget);
      expect(find.text('Mahasiswa 1'), findsNothing);
      expect(find.text('Mahasiswa 2'), findsNothing);
    });
  });
}
