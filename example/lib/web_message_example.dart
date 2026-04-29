import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:desktop_webview_window/desktop_webview_window.dart';

class WebMessageExample extends StatefulWidget {
  const WebMessageExample({super.key});

  @override
  State<WebMessageExample> createState() => _WebMessageExampleState();
}

class _WebMessageExampleState extends State<WebMessageExample> {
  Webview? _webview;
  final List<String> _messageLog = [];
  final TextEditingController _messageController = TextEditingController();

  static const String _demoHtml = '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Web Message Bridge Demo</title>
  <style>
    * { box-sizing: border-box; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
      padding: 20px;
      background: #f5f5f5;
    }
    .container {
      max-width: 600px;
      margin: 0 auto;
      background: white;
      padding: 20px;
      border-radius: 12px;
      box-shadow: 0 2px 8px rgba(0,0,0,0.1);
    }
    h1 { color: #333; margin-top: 0; }
    .section { margin-bottom: 20px; }
    .section h3 { color: #666; margin-bottom: 10px; }
    input[type="text"] {
      width: 100%;
      padding: 10px;
      border: 1px solid #ddd;
      border-radius: 6px;
      font-size: 14px;
    }
    button {
      background: #2196F3;
      color: white;
      border: none;
      padding: 10px 20px;
      border-radius: 6px;
      cursor: pointer;
      font-size: 14px;
      margin-top: 10px;
    }
    button:hover { background: #1976D2; }
    #log {
      background: #f9f9f9;
      border: 1px solid #eee;
      padding: 10px;
      border-radius: 6px;
      max-height: 200px;
      overflow-y: auto;
      font-family: monospace;
      font-size: 12px;
    }
    .log-item { padding: 4px 0; border-bottom: 1px solid #eee; }
    .log-item:last-child { border-bottom: none; }
    .from-flutter { color: #4CAF50; }
    .to-flutter { color: #2196F3; }
  </style>
</head>
<body>
  <div class="container">
    <h1>🔗 Web Message Bridge</h1>
    
    <div class="section">
      <h3>Send Message to Flutter</h3>
      <input type="text" id="messageInput" placeholder="Type a message..." />
      <button onclick="sendToFlutter()">Send to Flutter</button>
    </div>
    
    <div class="section">
      <h3>Message Log</h3>
      <div id="log"></div>
    </div>
    
    <div class="section">
      <h3>Actions</h3>
      <button onclick="getSystemInfo()">Get System Info</button>
      <button onclick="clearLog()" style="background: #9e9e9e; margin-left: 10px;">Clear Log</button>
    </div>
  </div>

  <script>
    function log(message, type) {
      const logDiv = document.getElementById('log');
      const item = document.createElement('div');
      item.className = 'log-item ' + type;
      item.textContent = (type === 'from-flutter' ? '← ' : '→ ') + message;
      logDiv.appendChild(item);
      logDiv.scrollTop = logDiv.scrollHeight;
    }

    function sendToFlutter() {
      const input = document.getElementById('messageInput');
      const message = input.value.trim();
      if (!message) return;
      
      const payload = JSON.stringify({ type: 'user_message', data: message });
      
      // Cross-platform message sending
      if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.flutterChannel) {
        window.webkit.messageHandlers.flutterChannel.postMessage({ data: message });
      }
      
      if (window.chrome && window.chrome.webview) {
        window.chrome.webview.postMessage(JSON.stringify({
          name: 'flutterChannel',
          body: { data: message }
        }));
      }
      
      log(message, 'to-flutter');
      input.value = '';
    }

    function getSystemInfo() {
      const info = {
        userAgent: navigator.userAgent,
        platform: navigator.platform,
        language: navigator.language,
        screenWidth: screen.width,
        screenHeight: screen.height
      };
      
      const payload = JSON.stringify({ type: 'system_info', data: info });
      
      if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.flutterChannel) {
        window.webkit.messageHandlers.flutterChannel.postMessage({ data: info });
      }
      
      if (window.chrome && window.chrome.webview) {
        window.chrome.webview.postMessage(JSON.stringify({
          name: 'flutterChannel',
          body: { data: info }
        }));
      }
      
      log('System info sent', 'to-flutter');
    }

    function clearLog() {
      document.getElementById('log').innerHTML = '';
    }

    // Listen for messages from Flutter via window message event
    window.addEventListener('message', function(event) {
      log(JSON.stringify(event.data), 'from-flutter');
    });
  </script>
</body>
</html>
''';

  @override
  void dispose() {
    _webview?.close();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _openWebView() async {
    final isAvailable = await WebviewWindow.isWebviewAvailable();
    if (!isAvailable) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WebView is not available')),
        );
      }
      return;
    }

    _webview = await WebviewWindow.create(
      configuration: const CreateConfiguration(
        windowHeight: 700,
        windowWidth: 700,
        title: 'Web Message Bridge Demo',
        titleBarHeight: 40,
      ),
    );

    _webview!.registerJavaScriptMessageHandler(
      'flutterChannel',
      (name, body) {
        debugPrint('Received from JS: $body');
        setState(() {
          _messageLog.add('← From JS: ${jsonEncode(body)}');
        });
      },
    );

    _webview!.addOnWebMessageReceivedCallback((message) {
      debugPrint('Web message: $message');
      try {
        final decoded = jsonDecode(message);
        setState(() {
          _messageLog.add('← Web Message: ${jsonEncode(decoded)}');
        });
      } catch (_) {
        setState(() {
          _messageLog.add('← Web Message: $message');
        });
      }
    });

    final htmlBase64 = base64Encode(utf8.encode(_demoHtml));
    _webview!.launch('data:text/html;base64,$htmlBase64');

    _webview!.onClose.then((_) {
      if (mounted) {
        setState(() {
          _webview = null;
        });
      }
    });
  }

  Future<void> _sendMessageToWebView() async {
    final message = _messageController.text.trim();
    if (message.isEmpty || _webview == null) return;

    try {
      await _webview!.postWebMessageAsJson(jsonEncode({
        'type': 'flutter_message',
        'data': message,
        'timestamp': DateTime.now().toIso8601String(),
      }));

      setState(() {
        _messageLog.add('→ To JS: $message');
      });
      _messageController.clear();
    } catch (e) {
      debugPrint('Error sending message: $e');
    }
  }

  Future<void> _evaluateJavaScript() async {
    if (_webview == null) return;

    try {
      final result = await _webview!.evaluateJavaScript('navigator.userAgent');
      setState(() {
        _messageLog.add('← UserAgent: $result');
      });
    } catch (e) {
      debugPrint('Error evaluating JS: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Web Message Bridge Example'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Two-way communication between Flutter and WebView JavaScript.\n\n'
                  'Methods:\n'
                  '• registerJavaScriptMessageHandler - Receive messages from JS\n'
                  '• postWebMessageAsString/postWebMessageAsJson - Send to JS\n'
                  '• evaluateJavaScript - Execute JS and get results\n'
                  '• addOnWebMessageReceivedCallback - Listen to web messages',
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_webview == null)
              ElevatedButton.icon(
                onPressed: _openWebView,
                icon: const Icon(Icons.open_in_new),
                label: const Text('Open WebView'),
              )
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _messageController,
                              decoration: const InputDecoration(
                                labelText: 'Message to WebView',
                                border: OutlineInputBorder(),
                              ),
                              onSubmitted: (_) => _sendMessageToWebView(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: _sendMessageToWebView,
                            icon: const Icon(Icons.send),
                            tooltip: 'Send',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _evaluateJavaScript,
                            icon: const Icon(Icons.code),
                            label: const Text('Get UserAgent'),
                          ),
                          ElevatedButton.icon(
                            onPressed: () {
                              _webview?.close();
                            },
                            icon: const Icon(Icons.close),
                            label: const Text('Close WebView'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            const Text(
              'Message Log',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Card(
                child: ListView.builder(
                  itemCount: _messageLog.length,
                  itemBuilder: (context, index) {
                    final message = _messageLog[index];
                    final isFromFlutter = message.startsWith('→');
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        isFromFlutter ? Icons.arrow_forward : Icons.arrow_back,
                        color: isFromFlutter ? Colors.blue : Colors.green,
                      ),
                      title: Text(
                        message,
                        style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
