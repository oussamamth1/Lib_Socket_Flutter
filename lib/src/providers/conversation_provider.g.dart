// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'conversation_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$conversationsNotifierHash() =>
    r'c958a1d4d465966860578dbd4f574b8295014039';

/// Conversations state notifier
///
/// Copied from [ConversationsNotifier].
@ProviderFor(ConversationsNotifier)
final conversationsNotifierProvider =
    AutoDisposeNotifierProvider<
      ConversationsNotifier,
      ConversationsState
    >.internal(
      ConversationsNotifier.new,
      name: r'conversationsNotifierProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$conversationsNotifierHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ConversationsNotifier = AutoDisposeNotifier<ConversationsState>;
String _$conversationLoadingStatesHash() =>
    r'2d34942320e166c2f2cb21f860e44f8f25816aea';

/// Loading state provider for conversation list operations
///
/// Copied from [ConversationLoadingStates].
@ProviderFor(ConversationLoadingStates)
final conversationLoadingStatesProvider =
    AutoDisposeNotifierProvider<
      ConversationLoadingStates,
      Map<String, bool>
    >.internal(
      ConversationLoadingStates.new,
      name: r'conversationLoadingStatesProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$conversationLoadingStatesHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ConversationLoadingStates = AutoDisposeNotifier<Map<String, bool>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
