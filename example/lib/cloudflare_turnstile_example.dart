import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:desktop_webview_window/desktop_webview_window.dart';

class CloudflareTurnstileExample extends StatefulWidget {
  const CloudflareTurnstileExample({super.key});

  @override
  State<CloudflareTurnstileExample> createState() =>
      _CloudflareTurnstileExampleState();
}

class _CloudflareTurnstileExampleState
    extends State<CloudflareTurnstileExample> {
  Webview? _webview;
  String? _turnstileToken;
  bool _isLoading = false;
  String _statusMessage = 'Click "Open Turnstile" to start verification';

  static const String _turnstileHtml = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Cloudflare Turnstile Demo</title>
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      min-height: 100vh;
      margin: 0;
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
    }
    .container {
      background: white;
      padding: 40px;
      border-radius: 16px;
      box-shadow: 0 10px 40px rgba(0,0,0,0.2);
      text-align: center;
    }
    h1 { color: #333; margin-bottom: 10px; }
    p { color: #666; margin-bottom: 30px; }
    #turnstile-widget { margin-bottom: 20px; }
    #token-display {
      background: #f5f5f5;
      padding: 15px;
      border-radius: 8px;
      margin-top: 20px;
      word-break: break-all;
      max-width: 400px;
      display: none;
    }
    .success { color: #4caf50; }
  </style>
  <script src="https://challenges.cloudflare.com/turnstile/v0/api.js" async defer></script>
</head>
<body>
  <div class="container">
    <h1>🛡️ Turnstile Verification</h1>
    <p>Complete the challenge to get your token</p>
    <div id="turnstile-widget"
         class="cf-turnstile"
         data-sitekey="0x4AAAAAAAVrOwQWPlm3Bnr5"
         data-theme="light"
         data-callback="onTurnstileSuccess"
         data-expired-callback="onTurnstileExpired">
    </div>
    <div id="token-display"></div>
  </div>
  <script>
    function onTurnstileSuccess(token) {
      console.log('Turnstile success, token:', token);
      
      // Send token to Flutter via multiple methods for cross-platform compatibility
      
      // Method 1: Using webkit.messageHandlers (works on Windows via injected script)
      if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.turnstileToken) {
        window.webkit.messageHandlers.turnstileToken.postMessage({ token: token });
      }
      
      // Method 2: Using window.chrome.webview (Windows native)
      if (window.chrome && window.chrome.webview) {
        window.chrome.webview.postMessage(JSON.stringify({
          name: 'turnstileToken',
          body: { token: token }
        }));
      }
      
      // Method 3: Using FlutterChannel (Linux)
      if (window.FlutterChannel) {
        window.FlutterChannel.postMessage(JSON.stringify({ token: token }));
      }
      
      // Display token on page
      document.getElementById('token-display').style.display = 'block';
      document.getElementById('token-display').innerHTML = 
        '<strong class="success">✓ Verified!</strong><br><code>' + token + '</code>';
    }
    
    function onTurnstileExpired() {
      console.log('Turnstile token expired');
      document.getElementById('token-display').style.display = 'none';
      
      if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.turnstileExpired) {
        window.webkit.messageHandlers.turnstileExpired.postMessage({ expired: true });
      }
    }
  </script>
</body>
</html>
''';

  @override
  void dispose() {
    _webview?.close();
    super.dispose();
  }

  Future<void> _openTurnstileWebView() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Creating WebView...';
    });

    final isAvailable = await WebviewWindow.isWebviewAvailable();
    if (!isAvailable) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'WebView is not available on this system';
      });
      return;
    }

    try {
      _webview = await WebviewWindow.create(
        configuration: const CreateConfiguration(
          windowHeight: 600,
          windowWidth: 500,
          title: 'Cloudflare Turnstile Verification',
          titleBarHeight: 40,
        ),
      );

      _webview!.registerJavaScriptMessageHandler(
        'turnstileToken',
        (name, body) {
          debugPrint('Received turnstile token: $body');
          if (body is Map && body['token'] != null) {
            setState(() {
              _turnstileToken = body['token'] as String;
              _statusMessage = 'Verification successful!';
            });
          } else if (body is String) {
            setState(() {
              _turnstileToken = body;
              _statusMessage = 'Verification successful!';
            });
          }
        },
      );

      _webview!.registerJavaScriptMessageHandler(
        'turnstileExpired',
        (name, body) {
          debugPrint('Turnstile token expired');
          setState(() {
            _turnstileToken = null;
            _statusMessage = 'Token expired, please verify again';
          });
        },
      );

      _webview!.addOnWebMessageReceivedCallback((message) {
        debugPrint('Web message received: $message');
        try {
          final decoded = jsonDecode(message);
          if (decoded is Map && decoded['token'] != null) {
            setState(() {
              _turnstileToken = decoded['token'] as String;
              _statusMessage = 'Verification successful!';
            });
          }
        } catch (_) {}
      });

      final htmlBase64 = base64Encode(utf8.encode(_turnstileHtml));
      _webview!.launch('data:text/html;base64,$htmlBase64');

      _webview!.onClose.then((_) {
        setState(() {
          _webview = null;
          _isLoading = false;
          _statusMessage = 'WebView closed';
        });
      });

      setState(() {
        _isLoading = false;
        _statusMessage = 'WebView opened, complete the verification';
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'Error: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cloudflare Turnstile Example'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'About This Example',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'This demonstrates JS interaction for Cloudflare Turnstile verification.\n\n'
                      'Key features:\n'
                      '• Cross-platform JS message handling\n'
                      '• Windows: Uses chrome.webview.postMessage\n'
                      '• Linux: Uses WebKitGTK message handlers\n'
                      '• macOS: Uses WKWebView message handlers',
                      style: TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _openTurnstileWebView,
              icon: _isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.security),
              label: Text(
                  _isLoading ? 'Loading...' : 'Open Turnstile Verification'),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Status',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(_statusMessage),
                  ],
                ),
              ),
            ),
            if (_turnstileToken != null) ...[
              const SizedBox(height: 16),
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green),
                          SizedBox(width: 8),
                          Text(
                            'Turnstile Token',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SelectableText(
                        _turnstileToken!,
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const Spacer(),
            const Divider(),
            const Text(
              'Note: This uses a test sitekey. In production, replace with your own sitekey.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
