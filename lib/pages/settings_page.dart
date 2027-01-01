import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/key_bindings.dart';
import '../services/storage_service.dart';
import 'sources_page.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _storage = StorageService.instance;
  late final TextEditingController _cookieController;
  late bool _useExhentai;
  late KeyBindings _bindings;

  @override
  void initState() {
    super.initState();
    _cookieController = TextEditingController(text: _storage.cookie);
    _useExhentai = _storage.useExhentai;
    _bindings = _storage.keyBindings;
  }

  @override
  void dispose() {
    _cookieController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await _storage.setCookie(_cookieController.text);
    await _storage.setUseExhentai(_useExhentai);
    await _storage.setKeyBindings(_bindings);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('设置已保存')));
  }

  Future<void> _rebind(String label, ValueChanged<int> apply) async {
    final keyId = await showDialog<int>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('为「$label」绑定按键'),
          content: Focus(
            autofocus: true,
            onKeyEvent: (node, event) {
              if (event is KeyDownEvent) {
                Navigator.of(dialogContext).pop(event.logicalKey.keyId);
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('按下任意键…（Esc 也可绑定）'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('取消'),
            ),
          ],
        );
      },
    );
    if (keyId == null) return;
    setState(() => apply(keyId));
  }

  Widget _bindingRow(String label, int keyId, ValueChanged<int> apply) {
    return ListTile(
      title: Text(label),
      trailing: OutlinedButton(
        onPressed: () => _rebind(label, apply),
        child: Text(KeyBindings.labelOf(keyId)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (defaultTargetPlatform == TargetPlatform.android)
            ListTile(
              leading: const Icon(Icons.extension_outlined),
              title: const Text('扩展源'),
              subtitle: const Text('EH / 禁漫天堂 / picACG'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SourcesPage()),
              ),
            ),
          const Text('外观', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: _storage.themeModeNotifier,
            builder: (context, mode, _) => SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined),
                    label: Text('浅色')),
                ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined),
                    label: Text('深色')),
              ],
              selected: {mode},
              onSelectionChanged: (selection) =>
                  _storage.setThemeMode(selection.first),
            ),
          ),
          const SizedBox(height: 24),
          const Text('站点', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          SwitchListTile(
            title: const Text('使用 ExHentai（需要登录 Cookie）'),
            value: _useExhentai,
            onChanged: (value) => setState(() => _useExhentai = value),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cookieController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Cookie',
              hintText: 'ipb_member_id=...; ipb_pass_hash=...; igneous=...',
            ),
          ),
          const SizedBox(height: 24),
          const Text('阅读器键盘绑定',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          _bindingRow('下一页', _bindings.nextPage,
              (id) => _bindings = _bindings.copyWith(nextPage: id)),
          _bindingRow('上一页', _bindings.prevPage,
              (id) => _bindings = _bindings.copyWith(prevPage: id)),
          _bindingRow('向下翻页', _bindings.scrollDown,
              (id) => _bindings = _bindings.copyWith(scrollDown: id)),
          _bindingRow('向上翻页', _bindings.scrollUp,
              (id) => _bindings = _bindings.copyWith(scrollUp: id)),
          _bindingRow('第一页', _bindings.home,
              (id) => _bindings = _bindings.copyWith(home: id)),
          _bindingRow('最后一页', _bindings.end,
              (id) => _bindings = _bindings.copyWith(end: id)),
          _bindingRow('返回', _bindings.back,
              (id) => _bindings = _bindings.copyWith(back: id)),
          const SizedBox(height: 8),
          const Text('空格固定为下一页。绑定后点下方保存生效。'),
          const SizedBox(height: 20),
          FilledButton(onPressed: _save, child: const Text('保存设置')),
        ],
      ),
    );
  }
}
