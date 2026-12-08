import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'host.dart';
import 'kernel.dart';

sealed class ServerState {
  const ServerState();
}

class ServerIdle extends ServerState {
  const ServerIdle();
}

class ServerPreparing extends ServerState {
  const ServerPreparing(this.message, this.progress);
  final String message;
  final int progress;
}

class ServerBooting extends ServerState {
  const ServerBooting(this.message);
  final String message;
}

class ServerRunning extends ServerState {
  const ServerRunning(this.port, this.version);
  final int port;
  final String version;
}

class ServerFailed extends ServerState {
  const ServerFailed(this.message, this.logTail);
  final String message;
  final String logTail;
}

/// 把 flora 层拉起来：解包 → 起 Node → 等健康检查。
/// 失败必须落到 ServerFailed，不允许"看起来在跑其实没起来"。
class ServerController extends ChangeNotifier {
  ServerController(this.kernel);

  final KernelManager kernel;

  ServerState _state = const ServerIdle();
  ServerState get state => _state;

  bool _launched = false;

  void _set(ServerState next) {
    _state = next;
    notifyListeners();
  }

  Future<void> start() async {
    if (_launched) return;
    _launched = true;
    try {
      await Host.loadNode();

      final core = await kernel.ensure(onProgress: (msg, p) => _set(ServerPreparing(msg, p)));
      final port = await _pickPort(8000);

      final logFile = File('${kernel.logDir.path}/node.log');
      if (logFile.existsSync() && logFile.lengthSync() > 2 * 1024 * 1024) logFile.deleteSync();

      _set(ServerBooting('启动 Node 运行时…'));

      final argv = <String>[
        'node',
        'server.js',
        '--port',
        '$port',
        '--listen',
        'false',
        '--dataRoot',
        kernel.dataDir.path,
        '--browserLaunchEnabled',
        'false',
      ];
      final env = <String, String>{
        'NODE_ENV': 'production',
        'HOME': kernel.appRoot.path,
        'TMPDIR': Directory.systemTemp.path,
        'AEROFLORA_LOG': logFile.path,
      };

      final rc = await Host.startNode(argv: argv, cwd: core.path, env: env);
      if (rc != 0) {
        throw StateError('Node 启动失败，原生返回码 $rc（-1 参数/权限，-2 chdir 失败，-3 线程创建失败）');
      }

      _set(ServerBooting('酒馆正在编译前端，首次启动需要一会儿…'));
      await _waitHealthy(port, logFile, const Duration(minutes: 6));
      _set(ServerRunning(port, kernel.installedVersion() ?? 'unknown'));
    } catch (e) {
      _set(ServerFailed(e.toString(), _tail()));
    }
  }

  Future<int> _pickPort(int preferred) async {
    for (var p = preferred; p < preferred + 20; p++) {
      try {
        final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, p);
        await socket.close();
        return p;
      } on SocketException {
        // 端口被占用是正常流程，继续试下一个
        continue;
      }
    }
    throw StateError('${preferred}-${preferred + 19} 端口全部被占用，无法启动酒馆');
  }

  Future<void> _waitHealthy(int port, File logFile, Duration timeout) async {
    final deadline = DateTime.now().add(timeout);
    var last = '未知';
    while (DateTime.now().isBefore(deadline)) {
      try {
        final client = HttpClient()..connectionTimeout = const Duration(seconds: 2);
        final req = await client.getUrl(Uri.parse('http://127.0.0.1:$port/'));
        final res = await req.close();
        final code = res.statusCode;
        await res.drain<void>();
        client.close();
        if (code >= 200 && code < 400) return;
        last = 'HTTP $code';
      } catch (e) {
        last = e.toString();
      }
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
    throw StateError('等待酒馆就绪超时（$last）。最后日志：\n${_tail()}');
  }

  String _tail({int lines = 40}) {
    final f = File('${kernel.logDir.path}/node.log');
    if (!f.existsSync()) {
      return '（暂无日志：node.log 未生成，Node 可能在写出第一行前就退出了）';
    }
    final all = f.readAsLinesSync();
    return all.sublist(all.length > lines ? all.length - lines : 0).join('\n');
  }
}
