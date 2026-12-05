import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:recpy/services/storage_service.dart';
import 'dart:io';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<String> _savedIps = [];
  String _selectedIp = '';
  String? _revealedIpForButtons;
  final _newIpController = TextEditingController();
  final _portController = TextEditingController();
  final _listenPortController = TextEditingController();
  final _downloadPathController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final ips = await StorageService.getAllIps();
    final selectedIp = await StorageService.getReceiverIp();
    final port = await StorageService.getReceiverPort();
    final listenPort = await StorageService.getListenPort();
    final downloadPath = await StorageService.getDownloadPath();

    setState(() {
      _savedIps = ips;
      _selectedIp = selectedIp;
      _portController.text = port.toString();
      _listenPortController.text = listenPort.toString();
      _downloadPathController.text = downloadPath;
      _isLoading = false;
    });
  }

  Future<void> _addIp() async {
    final ip = _newIpController.text.trim();
    if (ip.isEmpty) return;
    if (!_isValidIp(ip)) {
      _showSnackbar('Enter a valid IP address', Colors.orangeAccent);
      return;
    }
    await StorageService.addIp(ip);
    setState(() {
      _savedIps = List.from(_savedIps)..add(ip);
      _newIpController.clear();
    });
    _showSnackbar('IP added', Colors.greenAccent);
  }

  Future<void> _removeIp(String ip) async {
    await StorageService.removeIp(ip);
    final newSelected = await StorageService.getReceiverIp();
    setState(() {
      _savedIps = _savedIps.where((i) => i != ip).toList();
      _selectedIp = newSelected;
    });
    _showSnackbar('IP removed', Colors.greenAccent);
  }

  Future<void> _selectIp(String ip) async {
    await StorageService.selectIp(ip);
    setState(() => _selectedIp = ip);
    _showSnackbar('Selected IP: $ip', Colors.greenAccent);
  }

  void _showIpActions(String ip) {
    setState(() => _revealedIpForButtons = ip);
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(
              leading: const Icon(Icons.edit, color: Colors.indigoAccent),
              title: const Text('Edit IP', style: TextStyle(color: Colors.white)),
              onTap: () { Navigator.pop(ctx); _editIp(ip); },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: const Text('Delete IP', style: TextStyle(color: Colors.redAccent)),
              onTap: () { Navigator.pop(ctx); _removeIp(ip); },
            ),
          ]),
        ),
      ),
    ).whenComplete(() {
      if (mounted) setState(() => _revealedIpForButtons = null);
    });
  }

  Future<void> _editIp(String oldIp) async {
    final controller = TextEditingController(text: oldIp);
    final newIp = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text('Edit IP', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            labelText: 'IP Address',
            labelStyle: const TextStyle(color: Colors.grey),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.indigoAccent),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save', style: TextStyle(color: Colors.indigoAccent)),
          ),
        ],
      ),
    );
    if (newIp == null || newIp.isEmpty || newIp == oldIp) return;
    if (!_isValidIp(newIp)) {
      _showSnackbar('Enter a valid IP address', Colors.orangeAccent);
      return;
    }
    await StorageService.removeIp(oldIp);
    await StorageService.addIp(newIp);
    if (_selectedIp == oldIp) {
      await StorageService.selectIp(newIp);
      setState(() => _selectedIp = newIp);
    }
    setState(() {
      _savedIps = _savedIps.map((i) => i == oldIp ? newIp : i).toList();
    });
    _showSnackbar('IP updated', Colors.greenAccent);
  }

  Future<void> _savePort() async {
    final port = int.tryParse(_portController.text);
    if (port != null) await StorageService.setReceiverPort(port);
  }

  Future<void> _saveListenPort() async {
    final port = int.tryParse(_listenPortController.text);
    if (port != null) await StorageService.setListenPort(port);
  }

  Future<void> _saveDownloadPath() async {
    final path = _downloadPathController.text.trim();
    if (path.isNotEmpty) await StorageService.setDownloadPath(path);
  }

  bool _isValidIp(String value) {
    final regExp = RegExp(
      r'^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$',
    );
    return regExp.hasMatch(value) || value == 'localhost';
  }

  void _showSnackbar(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: color,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  Future<void> _pickDirectory() async {
    final String? selectedDirectory = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Select Download Folder',
    );
    if (selectedDirectory != null) {
      // Reject content:// URIs — they are SAF URIs, not real paths.
      // file_picker on Android < 13 may return one; we need a real path.
      if (selectedDirectory.startsWith('content://')) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Please type the folder path manually (e.g. /storage/emulated/0/Downloads)',
              ),
              backgroundColor: Colors.orange[800],
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
        return;
      }

      // Verify the directory actually exists / is writable before saving
      final dir = Directory(selectedDirectory);
      final exists = await dir.exists();
      if (!exists) {
        try {
          await dir.create(recursive: true);
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Cannot access "$selectedDirectory". Try a different folder.'),
                backgroundColor: Colors.redAccent,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          }
          return;
        }
      }

      setState(() {
        _downloadPathController.text = selectedDirectory;
      });
      // Save immediately — don't make the user remember to hit Save
      await StorageService.setDownloadPath(selectedDirectory);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.greenAccent),
                const SizedBox(width: 8),
                Expanded(child: Text('Download folder set to $selectedDirectory')),
              ],
            ),
            backgroundColor: const Color(0xFF1E293B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  void _resetDownloadPath() {
    setState(() {
      _downloadPathController.text = StorageService.defaultDownloadPath;
    });
  }

  @override
  void dispose() {
    _newIpController.dispose();
    _portController.dispose();
    _listenPortController.dispose();
    _downloadPathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.indigoAccent),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),

            // Glassmorphic Card — Sender Settings
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Sender Settings',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.indigoAccent,
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text(
                    'Saved IP Addresses',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_savedIps.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'No IPs saved yet. Add one below.',
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                    )
                  else
                    ...List.generate(_savedIps.length, (i) {
                      final ip = _savedIps[i];
                      final isSelected = ip == _selectedIp;
                      final isRevealed = _revealedIpForButtons == ip;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.indigoAccent.withValues(alpha: 0.15)
                              : Colors.white.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isRevealed
                                ? Colors.indigoAccent
                                : isSelected
                                    ? Colors.indigoAccent.withValues(alpha: 0.5)
                                    : Colors.white.withValues(alpha: 0.06),
                            width: isRevealed ? 1.5 : 1.0,
                          ),
                        ),
                        child: ListTile(
                          dense: true,
                          leading: Icon(
                            isSelected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            color: isSelected ? Colors.indigoAccent : Colors.grey,
                            size: 20,
                          ),
                          title: Text(
                            ip,
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.grey[300],
                              fontFamily: 'monospace',
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              fontSize: 14,
                            ),
                          ),
                          trailing: isRevealed
                              ? Icon(Icons.more_horiz, size: 18, color: Colors.indigoAccent)
                              : null,
                          onTap: () => _selectIp(ip),
                          onLongPress: () => _showIpActions(ip),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      );
                    }),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _newIpController,
                          style: const TextStyle(color: Colors.white, fontFamily: 'monospace'),
                          decoration: InputDecoration(
                            hintText: '192.168.1.42',
                            hintStyle: TextStyle(color: Colors.grey[600], fontSize: 13),
                            prefixIcon: const Icon(Icons.add, color: Colors.grey, size: 20),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Colors.indigoAccent),
                            ),
                            contentPadding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          onSubmitted: (_) => _addIp(),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: _addIp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.indigoAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          child: const Text('Add', style: TextStyle(color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Target Port field
                  TextFormField(
                    controller: _portController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Receiver Port',
                      labelStyle: const TextStyle(color: Colors.grey),
                      prefixIcon: const Icon(Icons.settings_ethernet, color: Colors.grey),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.indigoAccent),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Port cannot be empty';
                      }
                      final port = int.tryParse(value);
                      if (port == null || port < 1024 || port > 65535) {
                        return 'Port must be between 1024 and 65535';
                      }
                      return null;
                    },
                    onChanged: (_) => _savePort(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),

            // Receiver listener card
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Receiver Settings',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.blueAccent,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Listening port
                  TextFormField(
                    controller: _listenPortController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Local Listening Port',
                      labelStyle: const TextStyle(color: Colors.grey),
                      prefixIcon: const Icon(Icons.hearing, color: Colors.grey),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.blueAccent),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Port cannot be empty';
                      }
                      final port = int.tryParse(value);
                      if (port == null || port < 1024 || port > 65535) {
                        return 'Port must be between 1024 and 65535';
                      }
                      return null;
                    },
                    onChanged: (_) => _saveListenPort(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),

            // ── Storage card ─────────────────────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B).withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Card header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.tealAccent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.folder_open_rounded,
                          color: Colors.tealAccent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Storage Settings',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.tealAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Choose where received files will be saved on this device.',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                  const SizedBox(height: 20),

                  // Download path field
                  TextFormField(
                    controller: _downloadPathController,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontFamily: 'monospace',
                    ),
                    maxLines: 2,
                    minLines: 1,
                    decoration: InputDecoration(
                      labelText: 'Download Folder Path',
                      labelStyle: const TextStyle(color: Colors.grey),
                      hintText: StorageService.defaultDownloadPath,
                      hintStyle: TextStyle(color: Colors.grey[700], fontSize: 12),
                      prefixIcon: const Icon(Icons.folder_rounded, color: Colors.grey),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.tealAccent),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.redAccent),
                      ),
                      focusedErrorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.redAccent),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Download path cannot be empty';
                      }
                      return null;
                    },
                    onChanged: (_) => _saveDownloadPath(),
                  ),
                  const SizedBox(height: 12),

                  // Action buttons row
                  Row(
                    children: [
                      // Browse button
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickDirectory,
                          icon: const Icon(Icons.folder_open, size: 16),
                          label: const Text('Browse', style: TextStyle(fontSize: 13)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.tealAccent,
                            side: BorderSide(color: Colors.tealAccent.withValues(alpha: 0.4)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Reset to default button
                      OutlinedButton.icon(
                        onPressed: _resetDownloadPath,
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Reset', style: TextStyle(fontSize: 13)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey[400],
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                      ),
                    ],
                  ),

                  // Current path hint
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, size: 13, color: Colors.grey[600]),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Default: ${StorageService.defaultDownloadPath}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 11,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
    );
  }
}
