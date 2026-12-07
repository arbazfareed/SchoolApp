import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/user_data_model.dart';
import 'package:school_system/data/repositories/auth_repository.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';

class _FakeUser implements User {
  _FakeUser(this.uid, this.email);

  @override
  final String uid;

  @override
  final String? email;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthRepository implements AuthRepository {
  final StreamController<User?> _authEvents =
      StreamController<User?>.broadcast();
  User? activeUser;
  UserDataModel? profile;
  final Map<String, Completer<UserDataModel?>> pendingProfileReads = {};
  bool emitAuthEventDuringSignIn = false;
  AuthResult signInResult = AuthResult.success(
    _FakeUser('test-uid', 'admin@example.com'),
  );
  String? resetEmail;
  int signOutCalls = 0;
  int createUserCalls = 0;

  @override
  Stream<User?> get authStateChanges => _authEvents.stream;

  @override
  User? get currentUser => activeUser;

  @override
  Future<AuthResult> signInUser({
    required String email,
    required String password,
  }) async {
    if (signInResult.isSuccess) {
      activeUser = signInResult.user;
      if (emitAuthEventDuringSignIn) _authEvents.add(activeUser);
    }
    return signInResult;
  }

  @override
  Future<AuthResult> createUser({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) async {
    createUserCalls++;
    activeUser = _FakeUser('test-uid', 'admin@example.com');
    return AuthResult.success(activeUser);
  }

  @override
  Future<UserDataModel?> fetchUserProfile(String uid) {
    final pending = pendingProfileReads[uid];
    return pending == null ? Future.value(profile) : pending.future;
  }

  void emitAuthState(User? user) => _authEvents.add(user);

  @override
  Future<void> signOutUser() async {
    signOutCalls++;
    activeUser = null;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    resetEmail = email;
  }

  Future<void> dispose() => _authEvents.close();
}

void main() {
  group('AuthViewModel repository-injected lifecycle', () {
    late _FakeAuthRepository repository;
    late AuthViewModel viewModel;

    setUp(() {
      repository = _FakeAuthRepository();
      viewModel = AuthViewModel(repository: repository);
    });

    tearDown(() async {
      viewModel.dispose();
      await repository.dispose();
    });


    test('public sign-up rejects teacher role before creating an Auth account', () async {
      final success = await viewModel.signUp(
        email: 'teacher@example.com',
        password: 'not-a-real-password',
        fullName: 'Teacher Example',
        role: 'teacher',
      );

      expect(success, isFalse);
      expect(viewModel.error, contains('Only student accounts'));
      expect(repository.createUserCalls, 0);
    });

    test('sign-in succeeds only after a matching profile is loaded', () async {
      repository.profile = UserDataModel(
        uid: 'test-uid',
        fullName: 'School Admin',
        email: 'admin@example.com',
        role: 'admin',
        createdAt: DateTime(2026),
      );

      final success = await viewModel.signIn(
        email: ' admin@example.com ',
        password: 'not-a-real-password',
      );

      expect(success, isTrue);
      expect(viewModel.isAuthenticated, isTrue);
      expect(viewModel.authenticatedUid, 'test-uid');
      expect(viewModel.userRole, 'admin');
      expect(viewModel.isLoading, isFalse);
      expect(repository.signOutCalls, 0);
    });

    test('auth stream event during explicit sign-in does not cancel verification', () async {
      repository.emitAuthEventDuringSignIn = true;
      repository.profile = UserDataModel(
        uid: 'test-uid',
        fullName: 'School Admin',
        email: 'admin@example.com',
        role: 'admin',
        createdAt: DateTime(2026),
      );

      final success = await viewModel.signIn(
        email: 'admin@example.com',
        password: 'not-a-real-password',
      );

      expect(success, isTrue);
      expect(viewModel.authenticatedUid, 'test-uid');
      expect(viewModel.userRole, 'admin');
      expect(repository.signOutCalls, 0);
    });

    test('new account auth event wins over a stale profile read', () async {
      final firstUser = _FakeUser('first-uid', 'first@example.com');
      final secondUser = _FakeUser('second-uid', 'second@example.com');
      final firstProfile = Completer<UserDataModel?>();
      final secondProfile = Completer<UserDataModel?>();
      repository.pendingProfileReads['first-uid'] = firstProfile;
      repository.pendingProfileReads['second-uid'] = secondProfile;

      repository.activeUser = firstUser;
      repository.emitAuthState(firstUser);
      await Future<void>.delayed(Duration.zero);

      repository.activeUser = secondUser;
      repository.emitAuthState(secondUser);
      await Future<void>.delayed(Duration.zero);

      firstProfile.complete(UserDataModel(
        uid: 'first-uid',
        fullName: 'First User',
        email: 'first@example.com',
        role: 'teacher',
        createdAt: DateTime(2026),
      ));
      secondProfile.complete(UserDataModel(
        uid: 'second-uid',
        fullName: 'Second User',
        email: 'second@example.com',
        role: 'student',
        createdAt: DateTime(2026),
      ));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(viewModel.authenticatedUid, 'second-uid');
      expect(viewModel.authenticatedEmail, 'second@example.com');
      expect(viewModel.userData?.uid, 'second-uid');
      expect(viewModel.userRole, 'student');
      expect(viewModel.isLoading, isFalse);
    });

    test('missing profile fails closed and signs the user back out', () async {
      repository.profile = null;

      final success = await viewModel.signIn(
        email: 'admin@example.com',
        password: 'not-a-real-password',
      );

      expect(success, isFalse);
      expect(viewModel.isAuthenticated, isFalse);
      expect(viewModel.userData, isNull);
      expect(viewModel.error, contains('Missing Firestore profile'));
      expect(repository.signOutCalls, 1);
      expect(viewModel.isLoading, isFalse);
    });

    test('invalid profile role fails closed', () async {
      repository.profile = UserDataModel(
        uid: 'test-uid',
        fullName: 'School Admin',
        email: 'admin@example.com',
        role: 'owner',
        createdAt: DateTime(2026),
      );

      final success = await viewModel.signIn(
        email: 'admin@example.com',
        password: 'not-a-real-password',
      );

      expect(success, isFalse);
      expect(viewModel.isAuthenticated, isFalse);
      expect(viewModel.error, contains('Invalid role'));
      expect(repository.signOutCalls, 1);
    });

    test('authentication failure is surfaced without profile lookup', () async {
      repository.signInResult = AuthResult.error('Invalid credentials');

      final success = await viewModel.signIn(
        email: 'admin@example.com',
        password: 'wrong',
      );

      expect(success, isFalse);
      expect(viewModel.error, 'Invalid credentials');
      expect(repository.signOutCalls, 0);
    });

    test('authenticated user can retry a failed profile read', () async {
      repository.activeUser = _FakeUser('test-uid', 'admin@example.com');
      repository.profile = null;
      repository.emitAuthState(repository.activeUser);
      await Future<void>.delayed(const Duration(milliseconds: 850));

      expect(viewModel.isAuthenticated, isTrue);
      expect(viewModel.userData, isNull);
      expect(viewModel.isLoading, isFalse);

      repository.profile = UserDataModel(
        uid: 'test-uid',
        fullName: 'School Admin',
        email: 'admin@example.com',
        role: 'teacher',
        createdAt: DateTime(2026),
      );
      await viewModel.retryProfileLoad();

      expect(viewModel.isAuthenticated, isTrue);
      expect(viewModel.userData?.uid, 'test-uid');
      expect(viewModel.userRole, 'teacher');
      expect(viewModel.isLoading, isFalse);
    });

    test('sign-out clears the authenticated identity', () async {
      repository.profile = UserDataModel(
        uid: 'test-uid',
        fullName: 'School Admin',
        email: 'admin@example.com',
        role: 'admin',
        createdAt: DateTime(2026),
      );

      expect(
        await viewModel.signIn(
          email: 'admin@example.com',
          password: 'not-a-real-password',
        ),
        isTrue,
      );

      await viewModel.signOut();

      expect(viewModel.isAuthenticated, isFalse);
      expect(viewModel.userData, isNull);
      expect(viewModel.authenticatedUid, isNull);
      expect(repository.signOutCalls, 1);
      expect(viewModel.isLoading, isFalse);
    });
  });
}
