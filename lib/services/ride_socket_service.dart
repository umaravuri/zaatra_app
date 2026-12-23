import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'api_service.dart';

/// Manages the Socket.IO connection for real-time updates across rides and chat.
class RideSocketService {
  static io.Socket? _socket;
  static io.Socket? get socket => _socket;
  static String? _joinedRideId;

  /// Ensures a Socket.IO connection is initialized and authenticated via `join_user`
  /// so host and customer chat screens receive `chat:new_message` / `chat:offer_updated`.
  static Future<void> ensureConnected() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('authToken') ?? '';
    final userId = prefs.getString('userId') ?? prefs.getString('hostId') ?? '';
    final phone = prefs.getString('userPhone') ?? prefs.getString('hostPhone') ?? '';
    if (token.isEmpty && userId.isEmpty && phone.isEmpty) return;

    final hostUrl = ApiService.baseUrl.replaceAll(RegExp(r'/api/?$'), '');

    if (_socket == null) {
      _socket = io.io(
        hostUrl,
        io.OptionBuilder()
            .setTransports(['websocket', 'polling'])
            .setAuth({if (token.isNotEmpty) 'token': token})
            .enableAutoConnect()
            .build(),
      );
      _socket!.onConnect((_) {
        debugPrint('[RideSocketService] Connected to $hostUrl');
        _socket?.emit('join_user', {
          if (token.isNotEmpty) 'token': token,
          if (userId.isNotEmpty) 'userId': userId,
          if (phone.isNotEmpty) 'phone': phone,
        });
        if (_joinedRideId != null && _joinedRideId!.isNotEmpty) {
          _socket?.emit('join_ride', {'rideId': _joinedRideId});
        }
        if (_joinedConversationId != null && _joinedConversationId!.isNotEmpty) {
          _socket?.emit('join_room', {'conversationId': _joinedConversationId});
        }
      });
      _socket!.on('rooms_joined', (data) {
        debugPrint('[RideSocketService] rooms_joined: $data');
      });
      _socket!.on('ride_join_denied', (data) {
        debugPrint('[RideSocketService] ride_join_denied: $data');
      });
      _socket!.on('notification_new', (data) {
        debugPrint('[RideSocketService] notification_new: $data');
      });
      _socket!.onConnectError((err) {
        debugPrint('[RideSocketService] Connect error: $err');
      });
    } else if (!_socket!.connected) {
      _socket!.connect();
    }
  }

  static String? _joinedConversationId;

  /// Joins a conversation room so real-time chat/offer events reach this client.
  static Future<void> joinConversation(String conversationId) async {
    final cid = conversationId.trim();
    if (cid.isEmpty) return;
    _joinedConversationId = cid;
    await ensureConnected();
    if (_socket != null && _socket!.connected) {
      _socket!.emit('join_room', {'conversationId': cid});
    }
  }

  /// Leaves a conversation room when the chat screen is disposed.
  static void leaveConversation(String conversationId) {
    final cid = conversationId.trim();
    if (cid.isEmpty) return;
    if (_joinedConversationId == cid) _joinedConversationId = null;
    if (_socket != null && _socket!.connected) {
      _socket!.emit('leave_room', {'conversationId': cid});
    }
  }

  static Future<void> connectAndJoinRide({
    required String rideId,
    void Function(Map<String, dynamic> payload)? onLocationRequested,
    void Function(Map<String, dynamic> payload)? onLocationTerminated,
  }) async {
    await ensureConnected();
    if (_socket == null) return;

    _socket!.off('passenger:location_requested');
    if (onLocationRequested != null) {
      _socket!.on('passenger:location_requested', (data) {
        debugPrint('[RideSocketService] passenger:location_requested: $data');
        if (data is Map) {
          onLocationRequested(Map<String, dynamic>.from(data));
        }
      });
    }

    _socket!.off('passenger:location_terminated');
    _socket!.off('booking:boarded');
    if (onLocationTerminated != null) {
      _socket!.on('passenger:location_terminated', (data) {
        if (data is Map) {
          onLocationTerminated(Map<String, dynamic>.from(data));
        }
      });
      _socket!.on('booking:boarded', (data) {
        if (data is Map) {
          onLocationTerminated(Map<String, dynamic>.from(data));
        }
      });
    }

    final cleanRideId = rideId.trim();
    if (cleanRideId.isNotEmpty && _joinedRideId != cleanRideId) {
      _joinedRideId = cleanRideId;
      if (_socket!.connected) {
        _socket!.emit('join_ride', {'rideId': cleanRideId});
      } else {
        _socket!.onConnect((_) {
          _socket?.emit('join_ride', {'rideId': cleanRideId});
        });
      }
    }
  }

  static void emitPassengerLocation({
    required String bookingId,
    required double lat,
    required double lng,
    double? heading,
    double? accuracyMeters,
  }) {
    if (_socket == null || !_socket!.connected) return;
    _socket!.emit('passenger:location_update', {
      'bookingId': bookingId,
      'lat': lat,
      'lng': lng,
      if (heading != null) 'heading': heading,
      if (accuracyMeters != null) 'accuracyMeters': accuracyMeters,
    });
  }

  static const List<String> bookingEventNames = [
    'booking:otp_triggered',
    'booking:otp_verified',
    'booking:payment_requested',
    'booking:payment_updated',
    'booking:status_updated',
  ];

  /// Registers a listener for Stay/Event booking real-time events delivered to
  /// `user:<customerId>` (joined automatically by [ensureConnected]).
  static Future<void> listenBookingEvent(
    String eventName,
    void Function(dynamic data) handler,
  ) async {
    await ensureConnected();
    _socket?.off(eventName, handler);
    _socket?.on(eventName, handler);
  }

  /// Removes a previously registered booking event listener.
  static void offBookingEvent(
    String eventName,
    void Function(dynamic data) handler,
  ) {
    _socket?.off(eventName, handler);
  }

  static void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _joinedRideId = null;
    _joinedConversationId = null;
  }
}
