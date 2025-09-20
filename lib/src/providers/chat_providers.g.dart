// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$conversationMessagesHash() =>
    r'8e57d18f3116c4ae27985fe5c8663c28dedca5a1';

/// Copied from Dart SDK
class _SystemHash {
  _SystemHash._();

  static int combine(int hash, int value) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + value);
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
    return hash ^ (hash >> 6);
  }

  static int finish(int hash) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    // ignore: parameter_assignments
    hash = hash ^ (hash >> 11);
    return 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
  }
}

/// See also [conversationMessages].
@ProviderFor(conversationMessages)
const conversationMessagesProvider = ConversationMessagesFamily();

/// See also [conversationMessages].
class ConversationMessagesFamily extends Family<AsyncValue<List<ChatMessage>>> {
  /// See also [conversationMessages].
  const ConversationMessagesFamily();

  /// See also [conversationMessages].
  ConversationMessagesProvider call(String conversationId) {
    return ConversationMessagesProvider(conversationId);
  }

  @override
  ConversationMessagesProvider getProviderOverride(
    covariant ConversationMessagesProvider provider,
  ) {
    return call(provider.conversationId);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'conversationMessagesProvider';
}

/// See also [conversationMessages].
class ConversationMessagesProvider
    extends AutoDisposeFutureProvider<List<ChatMessage>> {
  /// See also [conversationMessages].
  ConversationMessagesProvider(String conversationId)
    : this._internal(
        (ref) => conversationMessages(
          ref as ConversationMessagesRef,
          conversationId,
        ),
        from: conversationMessagesProvider,
        name: r'conversationMessagesProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$conversationMessagesHash,
        dependencies: ConversationMessagesFamily._dependencies,
        allTransitiveDependencies:
            ConversationMessagesFamily._allTransitiveDependencies,
        conversationId: conversationId,
      );

  ConversationMessagesProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.conversationId,
  }) : super.internal();

  final String conversationId;

  @override
  Override overrideWith(
    FutureOr<List<ChatMessage>> Function(ConversationMessagesRef provider)
    create,
  ) {
    return ProviderOverride(
      origin: this,
      override: ConversationMessagesProvider._internal(
        (ref) => create(ref as ConversationMessagesRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        conversationId: conversationId,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<List<ChatMessage>> createElement() {
    return _ConversationMessagesProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is ConversationMessagesProvider &&
        other.conversationId == conversationId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, conversationId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin ConversationMessagesRef
    on AutoDisposeFutureProviderRef<List<ChatMessage>> {
  /// The parameter `conversationId` of this provider.
  String get conversationId;
}

class _ConversationMessagesProviderElement
    extends AutoDisposeFutureProviderElement<List<ChatMessage>>
    with ConversationMessagesRef {
  _ConversationMessagesProviderElement(super.provider);

  @override
  String get conversationId =>
      (origin as ConversationMessagesProvider).conversationId;
}

String _$unreadMessagesCountHash() =>
    r'4155e57ba2d6cca7a11fd29f89c8cfe545779509';

/// See also [unreadMessagesCount].
@ProviderFor(unreadMessagesCount)
const unreadMessagesCountProvider = UnreadMessagesCountFamily();

/// See also [unreadMessagesCount].
class UnreadMessagesCountFamily extends Family<int> {
  /// See also [unreadMessagesCount].
  const UnreadMessagesCountFamily();

  /// See also [unreadMessagesCount].
  UnreadMessagesCountProvider call(String conversationId) {
    return UnreadMessagesCountProvider(conversationId);
  }

  @override
  UnreadMessagesCountProvider getProviderOverride(
    covariant UnreadMessagesCountProvider provider,
  ) {
    return call(provider.conversationId);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'unreadMessagesCountProvider';
}

/// See also [unreadMessagesCount].
class UnreadMessagesCountProvider extends AutoDisposeProvider<int> {
  /// See also [unreadMessagesCount].
  UnreadMessagesCountProvider(String conversationId)
    : this._internal(
        (ref) =>
            unreadMessagesCount(ref as UnreadMessagesCountRef, conversationId),
        from: unreadMessagesCountProvider,
        name: r'unreadMessagesCountProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$unreadMessagesCountHash,
        dependencies: UnreadMessagesCountFamily._dependencies,
        allTransitiveDependencies:
            UnreadMessagesCountFamily._allTransitiveDependencies,
        conversationId: conversationId,
      );

  UnreadMessagesCountProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.conversationId,
  }) : super.internal();

  final String conversationId;

  @override
  Override overrideWith(int Function(UnreadMessagesCountRef provider) create) {
    return ProviderOverride(
      origin: this,
      override: UnreadMessagesCountProvider._internal(
        (ref) => create(ref as UnreadMessagesCountRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        conversationId: conversationId,
      ),
    );
  }

  @override
  AutoDisposeProviderElement<int> createElement() {
    return _UnreadMessagesCountProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is UnreadMessagesCountProvider &&
        other.conversationId == conversationId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, conversationId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin UnreadMessagesCountRef on AutoDisposeProviderRef<int> {
  /// The parameter `conversationId` of this provider.
  String get conversationId;
}

class _UnreadMessagesCountProviderElement
    extends AutoDisposeProviderElement<int>
    with UnreadMessagesCountRef {
  _UnreadMessagesCountProviderElement(super.provider);

  @override
  String get conversationId =>
      (origin as UnreadMessagesCountProvider).conversationId;
}

String _$conversationTypingUsersHash() =>
    r'2715d13ef9b7a4259723df9f7bd4fd824486d475';

/// See also [conversationTypingUsers].
@ProviderFor(conversationTypingUsers)
const conversationTypingUsersProvider = ConversationTypingUsersFamily();

/// See also [conversationTypingUsers].
class ConversationTypingUsersFamily extends Family<List<ChatUser>> {
  /// See also [conversationTypingUsers].
  const ConversationTypingUsersFamily();

  /// See also [conversationTypingUsers].
  ConversationTypingUsersProvider call(String conversationId) {
    return ConversationTypingUsersProvider(conversationId);
  }

  @override
  ConversationTypingUsersProvider getProviderOverride(
    covariant ConversationTypingUsersProvider provider,
  ) {
    return call(provider.conversationId);
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'conversationTypingUsersProvider';
}

/// See also [conversationTypingUsers].
class ConversationTypingUsersProvider
    extends AutoDisposeProvider<List<ChatUser>> {
  /// See also [conversationTypingUsers].
  ConversationTypingUsersProvider(String conversationId)
    : this._internal(
        (ref) => conversationTypingUsers(
          ref as ConversationTypingUsersRef,
          conversationId,
        ),
        from: conversationTypingUsersProvider,
        name: r'conversationTypingUsersProvider',
        debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
            ? null
            : _$conversationTypingUsersHash,
        dependencies: ConversationTypingUsersFamily._dependencies,
        allTransitiveDependencies:
            ConversationTypingUsersFamily._allTransitiveDependencies,
        conversationId: conversationId,
      );

  ConversationTypingUsersProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.conversationId,
  }) : super.internal();

  final String conversationId;

  @override
  Override overrideWith(
    List<ChatUser> Function(ConversationTypingUsersRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: ConversationTypingUsersProvider._internal(
        (ref) => create(ref as ConversationTypingUsersRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        conversationId: conversationId,
      ),
    );
  }

  @override
  AutoDisposeProviderElement<List<ChatUser>> createElement() {
    return _ConversationTypingUsersProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is ConversationTypingUsersProvider &&
        other.conversationId == conversationId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, conversationId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin ConversationTypingUsersRef on AutoDisposeProviderRef<List<ChatUser>> {
  /// The parameter `conversationId` of this provider.
  String get conversationId;
}

class _ConversationTypingUsersProviderElement
    extends AutoDisposeProviderElement<List<ChatUser>>
    with ConversationTypingUsersRef {
  _ConversationTypingUsersProviderElement(super.provider);

  @override
  String get conversationId =>
      (origin as ConversationTypingUsersProvider).conversationId;
}

String _$chatMessagesHash() => r'4f4e5390b3df0ed214d6eeb29d9a1fd56f01f7f6';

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
String _$chatLoadingStatesHash() => r'e0c30031b4f94093b9eb634e537f5db49f60b5c2';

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
String _$typingUsersHash() => r'979db658d08dda2361d4b480dfc151d64c0cc791';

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
