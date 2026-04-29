
import 'package:flutter/material.dart';
import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'cloudflare_turnstile_example.dart';
import 'web_message_example.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Desktop WebView Window Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Desktop WebView Window Demo'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Desktop Webview Window Examples',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 30),
            _buildExampleButton(
              context,
              'Basic WebView',
              'Open a simple webview window',
              () => _openBasicWebview(context),
            ),
            const SizedBox(height: 16),
            _buildExampleButton(
              context,
              'Cloudflare Turnstile',
              'JS interaction for Turnstile verification',
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CloudflareTurnstileExample()),
              ),
            ),
            const SizedBox(height: 16),
            _buildExampleButton(
              context,
              'Web Message Bridge',
              'Two-way communication with JavaScript',
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WebMessageExample()),
              ),
            ),
            const SizedBox(height: 30),
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text(
                'Platform Support:\n'
                '• Windows (x64 & ARM64)\n'
                '• Linux (WebKitGTK)\n'
                '• macOS (WKWebView)',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExampleButton(
    BuildContext context,
    String title,
    String subtitle,
    VoidCallback onPressed,
  ) {
    return SizedBox(
      width: 300,
      child: Card(
        elevation: 2,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openBasicWebview(BuildContext context) async {
    final isAvailable = await WebviewWindow.isWebviewAvailable();
    if (!isAvailable) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WebView is not available on this system')),
        );
      }
      return;
    }

    final webview = await WebviewWindow.create(
      configuration: CreateConfiguration(
        windowHeight: 800,
        windowWidth: 1200,
        title: 'Basic WebView Example',
        titleBarHeight: 40,
      ),
    );

    webview.launch('https://flutter.dev');

    webview.onClose.then((_) {
      debugPrint('WebView closed');
    });
  }
}
