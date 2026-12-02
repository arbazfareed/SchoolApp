import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school_system/data/models/user_data_model.dart';
import 'package:school_system/data/repositories/auth_repository.dart';
import 'package:school_system/presentation/viewmodels/auth_viewmodel.dart';

class _FakeUser implements User {
  @override
  String get uid => 'test-uid';

  @override
  String? get email => 'admin@example.com';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthRepository implements AuthRepository {
  final StreamController<User?> _authEvents =
      StreamController<User?>.broadcast();
  final User user = _FakeUser();

  User? activeUser;
  UserDataModel? profile;
  AuthResult signInResult = AuthResult.success(_FakeUser());
  String? resetEmail;
  int signOutCalls = 0;

  @override
  Stream<User?> get authStateChanges => _authEvents.stream;

  @override
  User? get currentUser => activeUser;

  @override
  Future<AuthResult> signInUser({
    required String email,
    required String password,
  }) async {
    if (signInResult.isSuccess) activeUser = signInResult.user;
    return signInResult;
  }

  @override
  Future<AuthResult> createUser({
    required String email,
    required String password,
    required String fullName,
    required String role,
  }) async {
    activeUser = user;
    return AuthResult.success(user);
  }

  @override
  Future<UserDataModel?> fetchUserProfile(String uid) async => profile;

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
