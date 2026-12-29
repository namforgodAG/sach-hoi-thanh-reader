import 'package:church_reading_app/models/resource_models.dart';
import 'package:church_reading_app/services/local_storage_service.dart';
import 'package:flutter/foundation.dart';

/// Hợp đồng đồng bộ đám mây (sẵn sàng gắn Supabase hoặc Firebase về sau).
abstract class SyncTransport {
  Future<bool> pushAndPull(String payloadJson);
}

class LocalLoopbackSyncTransport implements SyncTransport {
  const LocalLoopbackSyncTransport();

  @override
  Future<bool> pushAndPull(String payloadJson) async {
    await Future<void>.delayed(const Duration(milliseconds: 450));
    return payloadJson.isNotEmpty;
  }
}

class SyncService extends ChangeNotifier {
  SyncService({
    required LocalStorageService storage,
    SyncTransport transport = const LocalLoopbackSyncTransport(),
  })  : _storage = storage,
        _transport = transport;

  final LocalStorageService _storage;
  final SyncTransport _transport;

  SyncStatusInfo _status = const SyncStatusInfo();
  UserProfile _profile = const UserProfile();

  SyncStatusInfo get status => _status;
  UserProfile get profile => _profile;

  Future<void> init() async {
    _profile = await _storage.loadProfile();
    notifyListeners();
  }

  Future<void> updateProfile(UserProfile profile) async {
    _profile = profile;
    await _storage.saveProfile(profile);
    markLocalChange();
  }

  void markLocalChange() {
    _status = SyncStatusInfo(
      status: SyncStateStatus.pendingOffline,
      lastSyncedIso: _status.lastSyncedIso,
      pendingChanges: _status.pendingChanges + 1,
      message:
          'Đã lưu cục bộ (${_status.pendingChanges + 1} thay đổi chờ đồng bộ)',
    );
    notifyListeners();
  }

  Future<bool> syncNow() async {
    _status = SyncStatusInfo(
      status: SyncStateStatus.syncing,
      lastSyncedIso: _status.lastSyncedIso,
      pendingChanges: _status.pendingChanges,
      message: 'Đang đồng bộ dữ liệu đa thiết bị...',
    );
    notifyListeners();

    try {
      final snapshot = await _storage.exportPersonalBackupJson();
      final ok = await _transport.pushAndPull(snapshot);
      if (ok) {
        final now = DateTime.now().toIso8601String();
        _status = SyncStatusInfo(
          status: SyncStateStatus.synced,
          lastSyncedIso: now,
          pendingChanges: 0,
          message: 'Đã đồng bộ an toàn lúc ${now.substring(11, 16)}',
        );
        notifyListeners();
        return true;
      }
      throw Exception('Sync failed');
    } catch (_) {
      _status = SyncStatusInfo(
        status: SyncStateStatus.pendingOffline,
        lastSyncedIso: _status.lastSyncedIso,
        pendingChanges: _status.pendingChanges,
        message: 'Đang ở chế độ ngoại tuyến — dữ liệu vẫn an toàn trên máy',
      );
      notifyListeners();
      return false;
    }
  }
}
