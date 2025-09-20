// // lib/src/providers/socket_providers.dart - Riverpod providers
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:riverpod_annotation/riverpod_annotation.dart';
// import '../socket_manager.dart';
// import '../socket_config.dart';
// import '../models/socket_state.dart';

// part 'socket_providers.g.dart';

// /// Provider for SocketIOManager instance
// final socketManagerProvider = Provider<SocketIOManager>((ref) {
//   return SocketIOManager.instance;
// });

// /// Provider for current socket configuration
// final socketConfigProvider = StateProvider<SocketConfig?>((ref) => null);

// /// Socket connection state provider
// @riverpod
// class SocketConnection extends _$SocketConnection {
//   @override
//   SocketConnectionState build() {
//     final socketManager = ref.watch(socketManagerProvider);

//     // Setup listener
//     socketManager.addConnectionListener(_onStateChange);

//     // Cleanup when provider is disposed
//     ref.onDispose(() {
//       socketManager.removeConnectionListener(_onStateChange);
//     });

//     return socketManager.state;
//   }

//   void _onStateChange(SocketConnectionState newState) {
    
//       state = newState;
  
//   }

//   Future<void> initialize(
//     SocketConfig config, {
//     HeadersProvider? headersProvider,
//   }) async {
//     final socketManager = ref.read(socketManagerProvider);
//     socketManager.configure(config, headersProvider: headersProvider);
//     await socketManager.initialize();
//   }

//   void disconnect() {
//     ref.read(socketManagerProvider).disconnect();
//   }

//   void sendEvent(String event, dynamic data) {
//     ref.read(socketManagerProvider).sendEvent(event, data);
//   }
// }

// /// Convenience provider for connection status
// final socketConnectionStatusProvider = Provider<bool>((ref) {
//   return ref.watch(socketConnectionProvider).isConnected;
// });
