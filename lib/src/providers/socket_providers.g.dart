// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'socket_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$socketConnectionHash() => r'289f0a418fb8518f2db99564b3e51fbb6c8a8bd3';

/// Socket connection state provider
///
/// Copied from [SocketConnection].
@ProviderFor(SocketConnection)
final socketConnectionProvider =
    AutoDisposeNotifierProvider<
      SocketConnection,
      SocketConnectionState
    >.internal(
      SocketConnection.new,
      name: r'socketConnectionProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$socketConnectionHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$SocketConnection = AutoDisposeNotifier<SocketConnectionState>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
