import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/config/app_env.dart';

/// Embedded interactive Google Map for selecting a property's pin location.
class HostLocationMapWebView extends StatefulWidget {
  final double latitude;
  final double longitude;
  final void Function(double lat, double lng) onPinMoved;

  const HostLocationMapWebView({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.onPinMoved,
  });

  @override
  State<HostLocationMapWebView> createState() => _HostLocationMapWebViewState();
}

class _HostLocationMapWebViewState extends State<HostLocationMapWebView> {
  WebViewController? _controller;
  bool _isReady = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  void _initController() {
    try {
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..addJavaScriptChannel(
          'PinChannel',
          onMessageReceived: (JavaScriptMessage msg) {
            try {
              final data = jsonDecode(msg.message);
              if (data is Map) {
                final lat = (data['lat'] as num?)?.toDouble();
                final lng = (data['lng'] as num?)?.toDouble();
                if (lat != null && lng != null) {
                  widget.onPinMoved(lat, lng);
                }
              }
            } catch (_) {}
          },
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {
              if (mounted) {
                setState(() => _isReady = true);
              }
            },
          ),
        )
        ..loadHtmlString(
          _buildHtml(widget.latitude, widget.longitude),
          baseUrl: 'https://maps.googleapis.com',
        );
      _controller = controller;
    } catch (_) {
      // Allows widget tests without a platform WebView implementation to render cleanly.
    }
  }

  @override
  void didUpdateWidget(HostLocationMapWebView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.latitude - oldWidget.latitude).abs() > 1e-6 ||
        (widget.longitude - oldWidget.longitude).abs() > 1e-6) {
      _controller?.runJavaScript(
        'if (window.updatePin) { window.updatePin(${widget.latitude}, ${widget.longitude}); }',
      );
    }
  }

  String _buildHtml(double lat, double lng) {
    final apiKey = AppEnv.googleMapsApiKey;
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <style>
    html, body, #map { height: 100%; width: 100%; margin: 0; padding: 0; }
  </style>
  <script src="https://maps.googleapis.com/maps/api/js?key=$apiKey"></script>
</head>
<body>
  <div id="map"></div>
  <script>
    var map, marker;
    function initMap() {
      var pos = { lat: $lat, lng: $lng };
      map = new google.maps.Map(document.getElementById('map'), {
        center: pos,
        zoom: 15,
        disableDefaultUI: true,
        zoomControl: true
      });
      marker = new google.maps.Marker({
        position: pos,
        map: map,
        draggable: true
      });
      marker.addListener('dragend', function(e) {
        PinChannel.postMessage(JSON.stringify({ lat: e.latLng.lat(), lng: e.latLng.lng() }));
      });
      map.addListener('click', function(e) {
        marker.setPosition(e.latLng);
        map.panTo(e.latLng);
        PinChannel.postMessage(JSON.stringify({ lat: e.latLng.lat(), lng: e.latLng.lng() }));
      });
    }
    window.updatePin = function(newLat, newLng) {
      if (!map || !marker) return;
      var pos = { lat: newLat, lng: newLng };
      marker.setPosition(pos);
      map.panTo(pos);
    };
    window.onload = initMap;
  </script>
</body>
</html>
''';
  }

  @override
  Widget build(BuildContext context) {
    if (_controller == null) {
      return const Center(
        child: Icon(Icons.map_outlined, color: Color(0xFF6B53B5), size: 32),
      );
    }
    return Stack(
      children: [
        WebViewWidget(controller: _controller!),
        if (!_isReady)
          const Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
      ],
    );
  }
}
