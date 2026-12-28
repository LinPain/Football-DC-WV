import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

const _webGameUrl = String.fromEnvironment(
  'DC_WEB_URL',
  defaultValue: 'https://footbal.deeplearn.vn/',
);

class FootballDcWvView extends StatefulWidget {
  const FootballDcWvView({super.key, this.url = _webGameUrl});
  final String url;
  @override
  State<FootballDcWvView> createState() => _FootballDcWvViewState();
}

class _FootballDcWvViewState extends State<FootballDcWvView> {
  late WebViewController _controller;
  Timer? _timeout;
  final _progress = ValueNotifier<int>(0);
  bool _failed = false;
  bool _goingBack = false;
  bool get vi =>
      View.of(context).platformDispatcher.locale.languageCode == 'vi';

  @override
  void initState() {
    super.initState();

    _load();
  }

  @override
  void dispose() {
    _timeout?.cancel();
    _progress.dispose();
    super.dispose();
  }

  void _watch() {
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 25), _fail);
  }

  void _fail() {
    _timeout?.cancel();
    if (mounted && !_failed) setState(() => _failed = true);
  }

  Future<void> _load() async {
    // A fresh controller isolates retry callbacks from a timed-out request.
    final c = WebViewController();
    _controller = c;
    bool active() => mounted && identical(c, _controller) && !_failed;
    _watch();
    try {
      // Configure independent platform settings before requesting the page.
      await Future.wait<void>([
        c.setJavaScriptMode(JavaScriptMode.unrestricted),
        c.setBackgroundColor(const Color(0xff071512)),
        c.setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (_) {
              if (!active()) return;
              _watch();
              _progress.value = 0;
            },
            onProgress: (p) {
              if (active() && _timeout?.isActive == true) _progress.value = p;
            },
            onPageFinished: (_) {
              if (!active()) return;
              _timeout?.cancel();
              _progress.value = 100;
            },
            onWebResourceError: (e) {
              if (active() && e.isForMainFrame == true) _fail();
            },
          ),
        ),
      ]);
      if (active()) await c.loadRequest(Uri.parse(widget.url));
    } catch (_) {
      if (active()) _fail();
    }
  }

  Future<void> _back() async {
    if (_goingBack) return;
    _goingBack = true;
    try {
      final c = _controller;
      final back = !_failed && await c.canGoBack();
      if (!mounted || c != _controller) return;
      if (back) {
        await c.goBack();
      } else {
        await SystemNavigator.pop();
      }
    } finally {
      _goingBack = false;
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
          body: SafeArea(
            child: _failed
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset('assets/crest.png',
                              width: 110, cacheWidth: 330),
                          const SizedBox(height: 16),
                          Text(
                            vi
                                ? 'Không tải được trang. Kiểm tra kết nối và thử lại.'
                                : 'Page unavailable. Check your connection and try again.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: () {
                              setState(() {
                                _failed = false;
                                _progress.value = 0;
                              });
                              _load();
                            },
                            icon: const Icon(Icons.refresh),
                            label: Text(vi ? 'Thử lại' : 'Try again'),
                          ),
                        ],
                      ),
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      WebViewWidget(
                        key: ObjectKey(_controller),
                        controller: _controller,
                      ),
                      // Keep platform view updates independent of load progress.
                      ValueListenableBuilder<int>(
                        valueListenable: _progress,
                        builder: (_, progress, child) => progress >= 100
                            ? const SizedBox.shrink()
                            : IgnorePointer(
                                child: Align(
                                alignment: Alignment.topCenter,
                                child: LinearProgressIndicator(
                                  minHeight: 2,
                                  value: progress == 0 ? null : progress / 100,
                                ),
                              )),
                      ),
                    ],
                  ),
          ),
        ),
      );
}
