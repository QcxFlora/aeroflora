import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';

import '../theme/fluent.dart';
import '../theme/tokens.g.dart';

/// 酒馆页面：整页由渲染层接管（tokens.css + fluent.css + fluent.js 在文档开始前注入）。
/// 注入必须在 DOM 构建前完成，否则用户会先看到酒馆自己的样式闪一下。
class TavernScreen extends StatefulWidget {
  const TavernScreen({super.key, required this.port});

  final int port;

  @override
  State<TavernScreen> createState() => _TavernScreenState();
}

class _TavernScreenState extends State<TavernScreen> {
  String? _userScript;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _prepareInjection();
  }

  Future<void> _prepareInjection() async {
    try {
      final css = (await rootBundle.loadString('assets/skin/tokens.css')) +
          '\n' +
          (await rootBundle.loadString('assets/skin/fluent.css'));
      final js = await rootBundle.loadString('assets/skin/fluent.js');

      // 先挂样式再跑标注；documentElement 还不存在时用观察器补挂
      final styleScript = '''
(function(){
  var css = ${jsonEncode(css)};
  function apply(){
    if (!document.documentElement) return false;
    if (document.getElementById('aeroflora-skin')) return true;
    var s = document.createElement('style');
    s.id = 'aeroflora-skin';
    s.textContent = css;
    (document.head || document.documentElement).appendChild(s);
    return true;
  }
  if (!apply()) {
    var mo = new MutationObserver(function(){
      if (apply()) mo.disconnect();
    });
    mo.observe(document, { childList: true, subtree: true });
  }

  // 主题与透明度开关：默认深色（酒馆自身是深色），由外壳设置覆盖
  var root = document.documentElement;
  if (root) {
    if (!root.hasAttribute('data-fl-theme')) root.setAttribute('data-fl-theme', 'dark');
    if (!root.hasAttribute('data-fl-transparency')) root.setAttribute('data-fl-transparency', 'on');
  }

  // 酒馆的样式表在 head 里靠后，加载完成后把我们的样式挪到最末，
  // 保证同权重规则我们赢，而不是靠满屏 !important。
  window.addEventListener('DOMContentLoaded', function(){
    var s = document.getElementById('aeroflora-skin');
    var head = document.head || document.documentElement;
    if (s && head.lastElementChild !== s) head.appendChild(s);
  });
})();
''';
      if (!mounted) return;
      setState(() => _userScript = '$styleScript\n$js');
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadError = '皮肤资源缺失：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = FluentScope.of(context).tokens;

    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(FluentDim.spaceXl),
          child: Text(_loadError!, style: typeStyle(typoBody).copyWith(color: t.critical)),
        ),
      );
    }
    if (_userScript == null) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }

    return InAppWebView(
      initialUrlRequest: URLRequest(url: WebUri('http://127.0.0.1:${widget.port}/')),
      initialUserScripts: UnmodifiableListView<UserScript>([
        UserScript(
          source: _userScript!,
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
        ),
      ]),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        domStorageEnabled: true,
        databaseEnabled: true,
        useWideViewPort: true,
        loadWithOverviewMode: true,
        mediaPlaybackRequiresUserGesture: false,
        transparentBackground: false,
        allowFileAccess: true,
        allowContentAccess: true,
        mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
        supportZoom: false,
      ),
      onDownloadStartRequest: (controller, request) => _download(request),
    );
  }

  /// 导出聊天/备份走下载。不能装作成功：失败要明确告诉用户，并指出原因。
  Future<void> _download(DownloadStartRequest request) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final uri = Uri.parse(request.url.toString());
      if (uri.scheme != 'http' && uri.scheme != 'https') {
        throw UnsupportedError(
            '暂不支持 ${uri.scheme}: 下载（blob/data 需要额外的 JS 桥，见 README 已知限制）');
      }
      final dir = await getApplicationDocumentsDirectory();
      final out = Directory('${dir.path}/Downloads')..createSync(recursive: true);
      final name = (request.suggestedFilename?.isNotEmpty ?? false)
          ? request.suggestedFilename!
          : 'aeroflora-${DateTime.now().millisecondsSinceEpoch}';
      final file = File('${out.path}/$name');

      final client = HttpClient();
      final res = await (await client.getUrl(uri)).close();
      if (res.statusCode != 200) {
        throw HttpException('HTTP ${res.statusCode}', uri: uri);
      }
      await res.pipe(file.openWrite());
      client.close();
      messenger?.showSnackBar(SnackBar(content: Text('已保存：${file.path}')));
    } catch (e) {
      messenger?.showSnackBar(SnackBar(content: Text('下载失败：$e')));
    }
  }
}
