// lib/src/socket_config.dart - Configuration class
import 'package:flutter/foundation.dart';

class SocketConfig {
  final String url;
  final String token;
  final String path;
  final String currentUserID;
  final Map<String, String> headers;
  final List<String> transports;
  final int maxReconnectionAttempts;
  final Duration reconnectionDelay;
  final bool enableLogging;
  
  const SocketConfig({
    required this.url,
required this.token,
    required this.currentUserID,
    this.path = '/socket.io',
    this.headers = const {},
    this.transports = const ['websocket'],
    this.maxReconnectionAttempts = 5,
    this.reconnectionDelay = const Duration(seconds: 1),
    this.enableLogging = kDebugMode,
  });

  SocketConfig copyWith({
    String? url,
    String? token,
    String? currentUserID,
    String? path,
    Map<String, String>? headers,
    List<String>? transports,
    int? maxReconnectionAttempts,
    Duration? reconnectionDelay,
    bool? enableLogging,
  }) {
    return SocketConfig(
      url: url ?? this.url,
currentUserID:currentUserID??this.currentUserID,
      token: token ?? this.token,
      path: path ?? this.path,
      headers: headers ?? this.headers,
      transports: transports ?? this.transports,
      maxReconnectionAttempts: maxReconnectionAttempts ?? this.maxReconnectionAttempts,
      reconnectionDelay: reconnectionDelay ?? this.reconnectionDelay,
      enableLogging: enableLogging ?? this.enableLogging,
    );
  }
}

