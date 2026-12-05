import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _keyReceiverIp = 'receiver_ip';
  static const String _keyReceiverIps = 'receiver_ips';
  static const String _keySelectedIp = 'selected_receiver_ip';
  static const String _keyReceiverPort = 'receiver_port';
  static const String _keyListenPort = 'listen_port';
  static const String _keyDownloadPath = 'download_path';
  static const String _defaultDownloadPath = '/storage/emulated/0/Downloads';

  static Future<String> getReceiverIp() async {
    final prefs = await SharedPreferences.getInstance();
    final selected = prefs.getString(_keySelectedIp);
    if (selected != null) return selected;
    final oldIp = prefs.getString(_keyReceiverIp);
    if (oldIp != null && oldIp.isNotEmpty) {
      await prefs.setString(_keySelectedIp, oldIp);
      return oldIp;
    }
    return '127.0.0.1';
  }

  static Future<void> setReceiverIp(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySelectedIp, value);
    final ips = await getAllIps();
    if (!ips.contains(value)) {
      ips.add(value);
      await prefs.setString(_keyReceiverIps, jsonEncode(ips));
    }
  }

  static Future<List<String>> getAllIps() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_keyReceiverIps);
    if (json != null) {
      final list = (jsonDecode(json) as List).cast<String>();
      if (list.isNotEmpty) return list;
    }
    final oldIp = prefs.getString(_keyReceiverIp);
    if (oldIp != null && oldIp.isNotEmpty) {
      final ips = [oldIp];
      await prefs.setString(_keyReceiverIps, jsonEncode(ips));
      return ips;
    }
    return ['127.0.0.1'];
  }

  static Future<void> addIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    final ips = await getAllIps();
    if (!ips.contains(ip)) {
      ips.add(ip);
      await prefs.setString(_keyReceiverIps, jsonEncode(ips));
    }
  }

  static Future<void> removeIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    var ips = await getAllIps();
    ips = ips.where((i) => i != ip).toList();
    if (ips.isEmpty) ips = ['127.0.0.1'];
    await prefs.setString(_keyReceiverIps, jsonEncode(ips));
    final selected = await getReceiverIp();
    if (selected == ip) {
      await prefs.setString(_keySelectedIp, ips.first);
    }
  }

  static Future<void> selectIp(String ip) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keySelectedIp, ip);
  }

  static Future<int> getReceiverPort() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyReceiverPort) ?? 12345;
  }

  static Future<void> setReceiverPort(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyReceiverPort, value);
  }

  static Future<int> getListenPort() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyListenPort) ?? 12345;
  }

  static Future<void> setListenPort(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyListenPort, value);
  }

  static Future<String> getDownloadPath() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyDownloadPath) ?? _defaultDownloadPath;
  }

  static Future<void> setDownloadPath(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDownloadPath, value);
  }

  static String get defaultDownloadPath => _defaultDownloadPath;
}
