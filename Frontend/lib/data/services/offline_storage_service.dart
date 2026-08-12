import 'package:hive_flutter/hive_flutter.dart';

class PendingRemark {
  final String sessionId;
  final String prn;
  final String remark;
  final String calledAtIso;

  PendingRemark({
    required this.sessionId,
    required this.prn,
    required this.remark,
    required this.calledAtIso,
  });

  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'prn': prn,
      'remark': remark,
      'calledAtIso': calledAtIso,
    };
  }

  factory PendingRemark.fromMap(Map<dynamic, dynamic> map) {
    return PendingRemark(
      sessionId: map['sessionId'].toString(),
      prn: map['prn'].toString(),
      remark: map['remark'].toString(),
      calledAtIso: map['calledAtIso'].toString(),
    );
  }
}

class OfflineStorageService {
  static const String _boxName = 'pending_remarks_box';

  static Future<void> initialize() async {
    await Hive.initFlutter();
    await Hive.openBox(_boxName);
  }

  Box get _box => Hive.box(_boxName);

  Future<void> savePendingRemark(PendingRemark remark) async {
    final key = '${remark.sessionId}_${remark.prn}';
    await _box.put(key, remark.toMap());
  }

  List<PendingRemark> getPendingRemarks() {
    final list = <PendingRemark>[];
    for (final value in _box.values) {
      if (value is Map) {
        list.add(PendingRemark.fromMap(value));
      }
    }
    return list;
  }

  Future<void> removePendingRemark(String sessionId, String prn) async {
    final key = '${sessionId}_$prn';
    await _box.delete(key);
  }

  Future<void> clearAll() async {
    await _box.clear();
  }
}
