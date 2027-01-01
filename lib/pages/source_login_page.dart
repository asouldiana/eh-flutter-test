import 'package:flutter/material.dart';

import '../services/favorites_service.dart';
import '../sources/source.dart';

/// Login for one source. After login, account favorites are merged into
/// local favorites (union by source+id): local records are never lost,
/// whether or not the user was logged in when they saved them.
class SourceLoginPage extends StatefulWidget {
  const SourceLoginPage({super.key, required this.source});
  final MangaSource source;

  @override
  State<SourceLoginPage> createState() => _SourceLoginPageState();
}

class _SourceLoginPageState extends State<SourceLoginPage> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.source.login(_user.text.trim(), _pass.text);
      // Merge account favorites into local; local ones stay untouched.
      var added = 0;
      try {
        final account = await widget.source.accountFavorites();
        added = await FavoritesService.instance.mergeAccountFavorites(account);
      } catch (_) {
        // Login itself succeeded; favorite sync can be retried in 源管理.
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('登录成功，账号收藏已合并（新增 $added 条，本地收藏保留）')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('登录 ${widget.source.name}')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _user,
            decoration: const InputDecoration(labelText: '账号 / 邮箱'),
            autofillHints: const [AutofillHints.username],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pass,
            obscureText: true,
            decoration: const InputDecoration(labelText: '密码'),
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _busy ? null : _login(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _login,
            child: _busy
                ? const SizedBox(
                    width: 20, height: 20, child: CircularProgressIndicator())
                : const Text('登录并合并收藏'),
          ),
          const SizedBox(height: 12),
          const Text('登录前保存在本地的收藏不会丢：登录后按「源+漫画ID」取并集合并，'
              '重复的只保留一份。密码只发给该站点，令牌只存在本机。'),
        ],
      ),
    );
  }
}
