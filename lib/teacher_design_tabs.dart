import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'remote_app_config.dart';

class TeacherDesignTab extends StatefulWidget {
  final RemoteAppConfig config;
  final ValueChanged<RemoteAppConfig> onChanged;

  const TeacherDesignTab({
    super.key,
    required this.config,
    required this.onChanged,
  });

  @override
  State<TeacherDesignTab> createState() => _TeacherDesignTabState();
}

class _TeacherDesignTabState extends State<TeacherDesignTab> {
  static const _palettes = [
    ('Rose Plum', '#C2185B', '#7E57C2', '#FDF7FA'),
    ('Royal Lavender', '#6A1B9A', '#AB47BC', '#F8F4FC'),
    ('Blush Coral', '#D81B60', '#FF7043', '#FFF6F8'),
    ('Emerald Mint', '#00796B', '#26A69A', '#F3FBF9'),
    ('Wine Berry', '#880E4F', '#AD1457', '#FDF5F8'),
    ('Ocean Teal', '#00838F', '#5E35B1', '#F3FAFB'),
    ('Indigo Bloom', '#3949AB', '#8E24AA', '#F5F6FC'),
    ('Peach Gold', '#C62828', '#EF6C00', '#FFF8F4'),
  ];

  late final TextEditingController _nameEn, _nameHi, _annEn, _annHi;
  late final TextEditingController _upi, _doubtUrl, _latestVer, _updUrl;
  late final TextEditingController _tHomeEn, _tHomeHi, _tCutEn, _tCutHi;
  late final TextEditingController _tPracEn, _tPracHi, _tSerEn, _tSerHi;

  @override
  void initState() {
    super.initState();
    final c = widget.config;
    _nameEn = TextEditingController(text: c.appNameEn);
    _nameHi = TextEditingController(text: c.appNameHi);
    _annEn = TextEditingController(text: c.announcementEn);
    _annHi = TextEditingController(text: c.announcementHi);
    _upi = TextEditingController(text: c.upiId);
    _doubtUrl = TextEditingController(text: c.doubtApiUrl);
    _latestVer = TextEditingController(text: c.latestAppVersion);
    _updUrl = TextEditingController(text: c.updateUrl);
    _tHomeEn = TextEditingController(text: c.tabHomeEn);
    _tHomeHi = TextEditingController(text: c.tabHomeHi);
    _tCutEn = TextEditingController(text: c.tabCutoffEn);
    _tCutHi = TextEditingController(text: c.tabCutoffHi);
    _tPracEn = TextEditingController(text: c.tabPracticeEn);
    _tPracHi = TextEditingController(text: c.tabPracticeHi);
    _tSerEn = TextEditingController(text: c.tabSeriesEn);
    _tSerHi = TextEditingController(text: c.tabSeriesHi);
  }

  @override
  void didUpdateWidget(covariant TeacherDesignTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final c = widget.config;
    if (_nameEn.text != c.appNameEn && oldWidget.config.appNameEn != c.appNameEn) _nameEn.text = c.appNameEn;
    if (_nameHi.text != c.appNameHi && oldWidget.config.appNameHi != c.appNameHi) _nameHi.text = c.appNameHi;
    if (_annEn.text != c.announcementEn && oldWidget.config.announcementEn != c.announcementEn) _annEn.text = c.announcementEn;
    if (_annHi.text != c.announcementHi && oldWidget.config.announcementHi != c.announcementHi) _annHi.text = c.announcementHi;
    if (_upi.text != c.upiId && oldWidget.config.upiId != c.upiId) _upi.text = c.upiId;
    if (_doubtUrl.text != c.doubtApiUrl && oldWidget.config.doubtApiUrl != c.doubtApiUrl) _doubtUrl.text = c.doubtApiUrl;
    if (_latestVer.text != c.latestAppVersion && oldWidget.config.latestAppVersion != c.latestAppVersion) _latestVer.text = c.latestAppVersion;
    if (_updUrl.text != c.updateUrl && oldWidget.config.updateUrl != c.updateUrl) _updUrl.text = c.updateUrl;
    if (_tHomeEn.text != c.tabHomeEn && oldWidget.config.tabHomeEn != c.tabHomeEn) _tHomeEn.text = c.tabHomeEn;
    if (_tHomeHi.text != c.tabHomeHi && oldWidget.config.tabHomeHi != c.tabHomeHi) _tHomeHi.text = c.tabHomeHi;
    if (_tCutEn.text != c.tabCutoffEn && oldWidget.config.tabCutoffEn != c.tabCutoffEn) _tCutEn.text = c.tabCutoffEn;
    if (_tCutHi.text != c.tabCutoffHi && oldWidget.config.tabCutoffHi != c.tabCutoffHi) _tCutHi.text = c.tabCutoffHi;
    if (_tPracEn.text != c.tabPracticeEn && oldWidget.config.tabPracticeEn != c.tabPracticeEn) _tPracEn.text = c.tabPracticeEn;
    if (_tPracHi.text != c.tabPracticeHi && oldWidget.config.tabPracticeHi != c.tabPracticeHi) _tPracHi.text = c.tabPracticeHi;
    if (_tSerEn.text != c.tabSeriesEn && oldWidget.config.tabSeriesEn != c.tabSeriesEn) _tSerEn.text = c.tabSeriesEn;
    if (_tSerHi.text != c.tabSeriesHi && oldWidget.config.tabSeriesHi != c.tabSeriesHi) _tSerHi.text = c.tabSeriesHi;
  }

  @override
  void dispose() {
    for (final c in [_nameEn, _nameHi, _annEn, _annHi, _upi, _doubtUrl, _latestVer, _updUrl, _tHomeEn, _tHomeHi, _tCutEn, _tCutHi, _tPracEn, _tPracHi, _tSerEn, _tSerHi]) {
      c.dispose();
    }
    super.dispose();
  }

  void _emit({
    String? primaryHex,
    String? secondaryHex,
    String? bgHex,
    String? fontStyle,
    double? fontScale,
    bool? showCutoffTab,
    bool? showBouncingEmojis,
  }) {
    final c = widget.config;
    widget.onChanged(
      RemoteAppConfig(
        primaryHex: primaryHex ?? c.primaryHex,
        secondaryHex: secondaryHex ?? c.secondaryHex,
        bgHex: bgHex ?? c.bgHex,
        fontStyle: fontStyle ?? c.fontStyle,
        fontScale: fontScale ?? c.fontScale,
        appNameEn: _nameEn.text.trim(),
        appNameHi: _nameHi.text.trim(),
        announcementEn: _annEn.text.trim(),
        announcementHi: _annHi.text.trim(),
        tabHomeEn: _tHomeEn.text.trim(),
        tabHomeHi: _tHomeHi.text.trim(),
        tabCutoffEn: _tCutEn.text.trim(),
        tabCutoffHi: _tCutHi.text.trim(),
        tabPracticeEn: _tPracEn.text.trim(),
        tabPracticeHi: _tPracHi.text.trim(),
        tabSeriesEn: _tSerEn.text.trim(),
        tabSeriesHi: _tSerHi.text.trim(),
        upiId: _upi.text.trim(),
        doubtApiUrl: _doubtUrl.text.trim(),
        latestAppVersion: _latestVer.text.trim(),
        updateUrl: _updUrl.text.trim(),
        showCutoffTab: showCutoffTab ?? c.showCutoffTab,
        showBouncingEmojis: showBouncingEmojis ?? c.showBouncingEmojis,
        customTabs: c.customTabs,
      ),
    );
  }

  Widget _box(TextEditingController ctrl, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextField(
          controller: ctrl,
          onChanged: (_) => _emit(),
          decoration: InputDecoration(
            labelText: label,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = widget.config;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text(
          '1. Pick Student App Theme Color (1 Tap)',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _palettes.map((p) {
            final col = parseHexColor(p.$2, const Color(0xFFC2185B));
            final sel = c.primaryHex.toUpperCase() == p.$2.toUpperCase();
            return ChoiceChip(
              avatar: CircleAvatar(backgroundColor: col, radius: 9),
              label: Text(p.$1, style: const TextStyle(fontSize: 12)),
              selected: sel,
              selectedColor: col.withAlpha(45),
              onSelected: (_) => _emit(
                primaryHex: p.$2,
                secondaryHex: p.$3,
                bgHex: p.$4,
              ),
            );
          }).toList(),
        ),
        const Divider(height: 24),

        const Text(
          '2. Font Style & Text Size',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            ChoiceChip(
              label: const Text('Modern'),
              selected: c.fontStyle == 'default',
              onSelected: (_) => _emit(fontStyle: 'default'),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Serif', style: TextStyle(fontFamily: 'serif')),
              selected: c.fontStyle == 'serif',
              onSelected: (_) => _emit(fontStyle: 'serif'),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Mono', style: TextStyle(fontFamily: 'monospace')),
              selected: c.fontStyle == 'monospace',
              onSelected: (_) => _emit(fontStyle: 'monospace'),
            ),
          ],
        ),
        Row(
          children: [
            Text('Text Size: ${(c.fontScale * 100).round()}%'),
            Expanded(
              child: Slider(
                value: c.fontScale,
                min: 0.85,
                max: 1.25,
                divisions: 8,
                onChanged: (v) => _emit(fontScale: v),
              ),
            ),
          ],
        ),
        const Divider(height: 22),

        const Text(
          '3. AI Bot, App Version, Play Store Link & UPI',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
        ),
        const SizedBox(height: 8),
        _box(_doubtUrl, '✨ AI Bot & Live Doubts URL (Apps Script .../exec)'),
        _box(_latestVer, 'Latest Student App Version (e.g., 6.3 triggers Update Popup)'),
        _box(_updUrl, 'Play Store / Update Download Link'),
        _box(_nameEn, 'App Name (English)'),
        _box(_nameHi, 'App Name (हिंदी)'),
        _box(_annEn, 'Home Announcement Banner (English)'),
        _box(_annHi, 'Home Announcement Banner (हिंदी)'),
        _box(_upi, 'Your UPI ID for Buy Button'),
        const Divider(height: 22),

        const Text(
          '4. Rename Student App Bottom Tabs',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _box(_tHomeEn, 'Tab 1 (EN)')),
          const SizedBox(width: 8),
          Expanded(child: _box(_tHomeHi, 'Tab 1 (हिं)')),
        ]),
        Row(children: [
          Expanded(child: _box(_tCutEn, 'Tab 2 (EN)')),
          const SizedBox(width: 8),
          Expanded(child: _box(_tCutHi, 'Tab 2 (हिं)')),
        ]),
        Row(children: [
          Expanded(child: _box(_tPracEn, 'Tab 3 (EN)')),
          const SizedBox(width: 8),
          Expanded(child: _box(_tPracHi, 'Tab 3 (हिं)')),
        ]),
        Row(children: [
          Expanded(child: _box(_tSerEn, 'Tab 4 (EN)')),
          const SizedBox(width: 8),
          Expanded(child: _box(_tSerHi, 'Tab 4 (हिं)')),
        ]),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show Cut-Off Tab on Home Bar'),
          value: c.showCutoffTab,
          onChanged: (v) => _emit(showCutoffTab: v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Show Bouncing Fishes & Emojis'),
          value: c.showBouncingEmojis,
          onChanged: (v) => _emit(showBouncingEmojis: v),
        ),
      ],
    );
  }
}

class TeacherCustomTabsTab extends StatefulWidget {
  final RemoteAppConfig config;
  final ValueChanged<RemoteAppConfig> onChanged;

  const TeacherCustomTabsTab({
    super.key,
    required this.config,
    required this.onChanged,
  });

  @override
  State<TeacherCustomTabsTab> createState() => _TeacherCustomTabsTabState();
}

class _TeacherCustomTabsTabState extends State<TeacherCustomTabsTab> {
  final _tEn = TextEditingController(), _tHi = TextEditingController();
  final _cEn = TextEditingController(), _cHi = TextEditingController();
  String _iconKey = 'star';

  @override
  void dispose() {
    for (final c in [_tEn, _tHi, _cEn, _cHi]) { c.dispose(); }
    super.dispose();
  }

  Future<void> _pickFileForTab(bool isHi) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['html', 'htm', 'txt'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final text = utf8.decode(bytes, allowMalformed: true);
    if (!mounted) return;
    setState(() {
      if (isHi) {
        _cHi.text = text;
      } else {
        _cEn.text = text;
      }
    });
  }

  RemoteAppConfig _copyWithTabs(List<CustomTabItem> next) {
    final c = widget.config;
    return RemoteAppConfig(
      primaryHex: c.primaryHex,
      secondaryHex: c.secondaryHex,
      bgHex: c.bgHex,
      fontStyle: c.fontStyle,
      fontScale: c.fontScale,
      appNameEn: c.appNameEn,
      appNameHi: c.appNameHi,
      announcementEn: c.announcementEn,
      announcementHi: c.announcementHi,
      tabHomeEn: c.tabHomeEn,
      tabHomeHi: c.tabHomeHi,
      tabCutoffEn: c.tabCutoffEn,
      tabCutoffHi: c.tabCutoffHi,
      tabPracticeEn: c.tabPracticeEn,
      tabPracticeHi: c.tabPracticeHi,
      tabSeriesEn: c.tabSeriesEn,
      tabSeriesHi: c.tabSeriesHi,
      upiId: c.upiId,
      doubtApiUrl: c.doubtApiUrl,
      latestAppVersion: c.latestAppVersion,
      updateUrl: c.updateUrl,
      showCutoffTab: c.showCutoffTab,
      showBouncingEmojis: c.showBouncingEmojis,
      customTabs: next,
    );
  }

  void _addTab() {
    if (_tEn.text.trim().isEmpty || _cEn.text.trim().isEmpty) return;
    final item = CustomTabItem(
      id: 'tab_${DateTime.now().millisecondsSinceEpoch}',
      titleEn: _tEn.text.trim(),
      titleHi: _tHi.text.trim().isEmpty ? _tEn.text.trim() : _tHi.text.trim(),
      iconKey: _iconKey,
      contentEn: _cEn.text.trim(),
      contentHi: _cHi.text.trim(),
    );
    widget.onChanged(_copyWithTabs([...widget.config.customTabs, item]));
    _tEn.clear();
    _tHi.clear();
    _cEn.clear();
    _cHi.clear();
  }

  void _deleteTab(int idx) {
    final next = List<CustomTabItem>.from(widget.config.customTabs)
      ..removeAt(idx);
    widget.onChanged(_copyWithTabs(next));
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.config.customTabs;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        const Text(
          'Create a New Tab in Student App',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _tEn,
              decoration: const InputDecoration(
                labelText: 'New Tab Name (EN)',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _tHi,
              decoration: const InputDecoration(
                labelText: 'Tab Name (हिंदी)',
                isDense: true,
                border: OutlineInputBorder(),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 8),
        DropdownButton<String>(
          isExpanded: true,
          value: _iconKey,
          items: const [
            DropdownMenuItem(value: 'star', child: Text('✨ Star Icon')),
            DropdownMenuItem(value: 'book', child: Text('📚 Book / Notes Icon')),
            DropdownMenuItem(value: 'campaign', child: Text('📢 News / Alerts Icon')),
            DropdownMenuItem(value: 'video', child: Text('🎬 Live Class Icon')),
            DropdownMenuItem(value: 'quiz', child: Text('📝 Quiz Icon')),
            DropdownMenuItem(value: 'calendar', child: Text('📅 Timetable Icon')),
            DropdownMenuItem(value: 'gift', child: Text('🎁 Free Material Icon')),
          ],
          onChanged: (v) => setState(() => _iconKey = v!),
        ),
        const SizedBox(height: 8),
        Row(children: [
          OutlinedButton.icon(
            onPressed: () => _pickFileForTab(false),
            icon: const Icon(Icons.upload_file, size: 16),
            label: const Text('Pick EN File'),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => _pickFileForTab(true),
            icon: const Icon(Icons.upload_file, size: 16),
            label: const Text('Pick हिंदी File'),
          ),
        ]),
        const SizedBox(height: 8),
        TextField(
          controller: _cEn,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Tab Page Content (English)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _cHi,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Tab Page Content (हिंदी — Optional)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _addTab,
          icon: const Icon(Icons.add_circle_outline),
          label: const Text('Add New Tab to Student App'),
        ),
        const Divider(height: 24),
        Text(
          'Your Custom Tabs (${tabs.length})',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        ...tabs.asMap().entries.map(
              (e) => Card(
                child: ListTile(
                  leading: Icon(e.value.iconData, color: const Color(0xFFC2185B)),
                  title: Text('${e.value.titleEn} / ${e.value.titleHi}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _deleteTab(e.key),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
