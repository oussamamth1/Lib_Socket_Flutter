// lib/src/models/socket_state.dart - State models
class SocketConnectionState {
  final bool isConnected;
  final bool isReconnecting;
  final String? error;
  final int reconnectionAttempts;
  final String? socketId;

  const SocketConnectionState({
    this.isConnected = false,
    this.isReconnecting = false,
    this.error,
    this.reconnectionAttempts = 0,
    this.socketId,
  });

  SocketConnectionState copyWith({
    bool? isConnected,
    bool? isReconnecting,
    String? error,
    int? reconnectionAttempts,
    String? socketId,
  }) {
    return SocketConnectionState(
      isConnected: isConnected ?? this.isConnected,
      isReconnecting: isReconnecting ?? this.isReconnecting,
      error: error,
      reconnectionAttempts: reconnectionAttempts ?? this.reconnectionAttempts,
      socketId: socketId ?? this.socketId,
    );
  }

  @override
  String toString() {
    return 'SocketConnectionState(isConnected: $isConnected, isReconnecting: $isReconnecting, error: $error, attempts: $reconnectionAttempts, socketId: $socketId)';
  }
}
