// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$chatMessagesHash() => r'9825d5eefc0ddef631d5eb997ac4d3112d405c56';

/// See also [ChatMessages].
@ProviderFor(ChatMessages)
final chatMessagesProvider =
    AutoDisposeNotifierProvider<
      ChatMessages,
      Map<String, List<ChatMessage>>
    >.internal(
      ChatMessages.new,
      name: r'chatMessagesProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$chatMessagesHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ChatMessages = AutoDisposeNotifier<Map<String, List<ChatMessage>>>;
String _$chatLoadingStatesHash() => r'ca9c874972c755ef53e6d19295c8f0c2f14d153b';

/// See also [ChatLoadingStates].
@ProviderFor(ChatLoadingStates)
final chatLoadingStatesProvider =
    AutoDisposeNotifierProvider<ChatLoadingStates, Map<String, bool>>.internal(
      ChatLoadingStates.new,
      name: r'chatLoadingStatesProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$chatLoadingStatesHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ChatLoadingStates = AutoDisposeNotifier<Map<String, bool>>;
String _$typingUsersHash() => r'97e5f8088b39506aa0a07b55fdf05ec72acc5b26';

/// See also [TypingUsers].
@ProviderFor(TypingUsers)
final typingUsersProvider =
    AutoDisposeNotifierProvider<
      TypingUsers,
      Map<String, List<ChatUser>>
    >.internal(
      TypingUsers.new,
      name: r'typingUsersProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$typingUsersHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$TypingUsers = AutoDisposeNotifier<Map<String, List<ChatUser>>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
