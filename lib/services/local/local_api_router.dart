import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:sqflite/sqflite.dart';

import '../api_exception.dart';
import 'local_database.dart';

class LocalApiRouter {
  LocalApiRouter({required LocalDatabase database}) : _database = database;

  static const _userRoles = ['admin', 'worker', 'user'];
  static const _ticketStatuses = ['pending', 'in_progress', 'completed'];
  static const _ticketPriorities = ['low', 'medium', 'high'];

  final LocalDatabase _database;

  Future<dynamic> handle(
    String method,
    String path, {
    required Map<String, String> headers,
    Object? body,
  }) async {
    final normalizedMethod = method.toUpperCase();
    final parsedUri = Uri.parse(path.startsWith('/') ? path : '/$path');
    final segments = parsedUri.pathSegments.where((segment) => segment.isNotEmpty).toList();

    if (segments.isEmpty) {
      throw ApiException('Not found.', statusCode: 404);
    }

    return switch (segments.first) {
      'auth' => _handleAuth(normalizedMethod, segments, headers, body),
      'me' => _handleMe(normalizedMethod, headers, body),
      'dashboard' => _handleDashboard(normalizedMethod, segments, headers),
      'users' => _handleUsers(normalizedMethod, segments, headers, body),
      'tickets' => _handleTickets(normalizedMethod, segments, headers, body),
      'hire-requests' => _handleHireRequests(normalizedMethod, segments, headers, body),
      'notifications' => _handleNotifications(normalizedMethod, segments, headers, body),
      'admin-activities' => _handleAdminActivities(normalizedMethod, headers),
      'locations' => const <dynamic>[],
      'activity' => {'items': const <dynamic>[], 'total': 0, 'page': 1, 'limit': 25},
      'worker' => const <dynamic>[],
      'workers' => _handleWorkerLocal(normalizedMethod, headers, body),
      'admin' => _handleAdminLocal(segments),
      _ => throw ApiException('Not found.', statusCode: 404),
    };
  }

  Future<Map<String, dynamic>> _handleWorkerLocal(
    String method,
    Map<String, String> headers,
    Object? body,
  ) async {
    final session = await _requireSession(headers);
    if (method == 'PUT') {
      final map = _mapBody(body);
      if (map.containsKey('online')) {
        return {'user': {...session.user, 'workerOnline': map['online'] == true}};
      }
    }
    return {'ok': true};
  }

  dynamic _handleAdminLocal(List<String> segments) {
    if (segments.length >= 2 && segments[1] == 'worker-locations') {
      return {'workers': const <dynamic>[], 'updatedAt': _nowIso()};
    }
    return const <dynamic>[];
  }

  Future<dynamic> _handleAuth(
    String method,
    List<String> segments,
    Map<String, String> headers,
    Object? body,
  ) async {
    if (segments.length < 2) {
      throw ApiException('Not found.', statusCode: 404);
    }

    return switch (segments[1]) {
      'login' when method == 'POST' => _login(body),
      'worker-login' when method == 'POST' => _login(body),
      'admin-login' when method == 'POST' => _login(body),
      'signup' when method == 'POST' => _signup(body),
      'complete-signup' when method == 'POST' => _login(body),
      'forgot-password' when method == 'POST' => _forgotPassword(body),
      'reset-password' when method == 'POST' => _resetPassword(body),
      'google' when method == 'POST' => _googleLogin(body),
      'firebase' when method == 'POST' => _firebaseLogin(body),
      'firebase-login' when method == 'POST' => _firebaseLogin(body),
      'logout' when method == 'POST' => _logout(headers),
      _ => throw ApiException('Not found.', statusCode: 404),
    };
  }

  Future<Map<String, dynamic>> _handleMe(String method, Map<String, String> headers, Object? body) async {
    final session = await _requireSession(headers);
    final db = _database.db;

    if (method == 'GET') {
      return session.user;
    }

    if (method == 'DELETE') {
      if (session.role == 'admin') {
        throw ApiException('Admins cannot delete their account from profile.', statusCode: 403);
      }

      final userId = session.userId;
      await db.transaction((txn) async {
        await txn.delete('users', where: 'id = ?', whereArgs: [userId]);
        await txn.delete('tickets', where: 'userId = ?', whereArgs: [userId]);
        await txn.update(
          'tickets',
          {'workerId': null, 'updatedAt': _nowIso()},
          where: 'workerId = ?',
          whereArgs: [userId],
        );
        await txn.delete('hire_requests', where: 'userId = ?', whereArgs: [userId]);
        await txn.update(
          'hire_requests',
          {
            'assignedWorkerId': null,
            'status': 'pending',
            'assignedByAdminId': null,
            'assignedAt': null,
            'completedAt': null,
            'updatedAt': _nowIso(),
          },
          where: "assignedWorkerId = ? AND status = 'assigned'",
          whereArgs: [userId],
        );
        await txn.delete('notifications', where: 'userId = ?', whereArgs: [userId]);
        await txn.delete('notification_reads', where: 'userId = ?', whereArgs: [userId]);
        await txn.delete('sessions', where: 'userId = ?', whereArgs: [userId]);
      });

      return {'message': 'Account deleted.'};
    }

    if (method != 'PUT') {
      throw ApiException('Not found.', statusCode: 404);
    }

    final payload = _mapBody(body);
    final now = _nowIso();

    await db.update(
      'users',
      {
        'firstName': _asString(payload['firstName'] ?? session.user['firstName']),
        'lastName': _asString(payload['lastName'] ?? session.user['lastName']),
        'gender': _asString(payload['gender'] ?? session.user['gender']),
        'mobile': _asString(payload['mobile'] ?? session.user['mobile']),
        'address': _asString(payload['address'] ?? session.user['address']),
        'profileImage': payload.containsKey('profileImage') ? payload['profileImage'] : session.user['profileImage'],
        'updatedAt': now,
      },
      where: 'id = ?',
      whereArgs: [session.userId],
    );

    final updatedRow = await _getUserRowById(session.userId);
    if (updatedRow == null) {
      throw ApiException('User not found.', statusCode: 404);
    }

    final updatedUser = _sanitizeUser(updatedRow);

    if (session.role == 'admin') {
      await _createAdminActivity(
        adminUser: updatedUser,
        sessionLabel: session.sessionLabel,
        action: 'Profile Updated',
        targetType: 'admin',
        targetId: session.userId,
        summary: 'Updated admin profile details.',
      );
    }

    return updatedUser;
  }

  Future<Map<String, dynamic>> _handleDashboard(String method, List<String> segments, Map<String, String> headers) async {
    if (segments.length < 2 || segments[1] != 'summary' || method != 'GET') {
      throw ApiException('Not found.', statusCode: 404);
    }

    await _requireSession(headers);
    final db = _database.db;

    final totalUsers = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM users')) ?? 0;
    final totalWorkers = Sqflite.firstIntValue(
          await db.rawQuery("SELECT COUNT(*) FROM users WHERE role = 'worker'"),
        ) ??
        0;
    final totalTickets = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM tickets')) ?? 0;
    final pendingTickets = Sqflite.firstIntValue(
          await db.rawQuery("SELECT COUNT(*) FROM tickets WHERE status = 'pending'"),
        ) ??
        0;

    return {
      'totalUsers': totalUsers,
      'totalWorkers': totalWorkers,
      'totalTickets': totalTickets,
      'pendingTickets': pendingTickets,
    };
  }

  Future<dynamic> _handleUsers(
    String method,
    List<String> segments,
    Map<String, String> headers,
    Object? body,
  ) async {
    final session = await _requireSession(headers);
    if (session.role != 'admin') {
      throw ApiException('Insufficient permissions', statusCode: 403);
    }

    final db = _database.db;

    if (segments.length == 1) {
      if (method == 'GET') {
        final rows = await db.query('users', orderBy: 'createdAt DESC');
        return rows.map((row) => _sanitizeUser(row)).toList();
      }

      if (method == 'POST') {
        final payload = _mapBody(body);
        final firstName = _asString(payload['firstName']).trim();
        final lastName = _asString(payload['lastName']).trim();
        final gender = _asString(payload['gender'] ?? 'Other').trim();
        final mobile = _asString(payload['mobile']).trim();
        final email = _normalizeEmail(payload['email']);
        final password = _asString(payload['password']);
        final role = _asString(payload['role']).trim();
        final address = _asString(payload['address']).trim();
        final profileImage = payload['profileImage'];

        if (firstName.isEmpty || lastName.isEmpty || mobile.isEmpty || email.isEmpty || password.isEmpty || role.isEmpty || address.isEmpty) {
          throw ApiException('Missing required user fields.', statusCode: 400);
        }

        if (!_userRoles.contains(role)) {
          throw ApiException('Invalid role.', statusCode: 400);
        }

        final existing = await db.query('users', columns: ['id'], where: 'email = ?', whereArgs: [email], limit: 1);
        if (existing.isNotEmpty) {
          throw ApiException('Email already exists.', statusCode: 409);
        }

        final id = await _database.nextId('users');
        final now = _nowIso();

        await db.insert('users', {
          'id': id,
          'firstName': firstName,
          'lastName': lastName,
          'gender': gender.isEmpty ? 'Other' : gender,
          'mobile': mobile,
          'email': email,
          'passwordHash': _hashPassword(password),
          'role': role,
          'address': address,
          'profileImage': profileImage,
          'createdAt': now,
          'updatedAt': now,
          'lastLoginAt': null,
        });

        final createdRow = await _getUserRowById(id);
        if (createdRow == null) {
          throw ApiException('Unable to create user.', statusCode: 500);
        }

        final createdUser = _sanitizeUser(createdRow);
        await _createAdminActivity(
          adminUser: session.user,
          sessionLabel: session.sessionLabel,
          action: 'Account Created',
          targetType: role,
          targetId: id,
          summary: 'Created $role account for $firstName $lastName.',
        );

        return createdUser;
      }

      throw ApiException('Not found.', statusCode: 404);
    }

    final userId = _parseId(segments[1]);
    if (userId == null) {
      throw ApiException('Invalid user id.', statusCode: 400);
    }

    final existingRow = await _getUserRowById(userId);
    if (existingRow == null) {
      throw ApiException('User not found.', statusCode: 404);
    }

    if (method == 'PUT') {
      final payload = _mapBody(body);
      final previousRole = _asString(existingRow['role'] ?? 'user');
      final nextRole = _asString(payload['role'] ?? existingRow['role']);
      if (!_userRoles.contains(nextRole)) {
        throw ApiException('Invalid role.', statusCode: 400);
      }

      final nextEmail = _normalizeEmail(payload['email'] ?? existingRow['email']);
      final duplicate = await db.query(
        'users',
        columns: ['id'],
        where: 'email = ? AND id != ?',
        whereArgs: [nextEmail, userId],
        limit: 1,
      );
      if (duplicate.isNotEmpty) {
        throw ApiException('Email already exists.', statusCode: 409);
      }

      final now = _nowIso();
      await db.update(
        'users',
        {
          'firstName': _asString(payload['firstName'] ?? existingRow['firstName']),
          'lastName': _asString(payload['lastName'] ?? existingRow['lastName']),
          'gender': _asString(payload['gender'] ?? existingRow['gender']),
          'mobile': _asString(payload['mobile'] ?? existingRow['mobile']),
          'email': nextEmail,
          'role': nextRole,
          'address': _asString(payload['address'] ?? existingRow['address']),
          'profileImage': payload.containsKey('profileImage') ? payload['profileImage'] : existingRow['profileImage'],
          'updatedAt': now,
        },
        where: 'id = ?',
        whereArgs: [userId],
      );

      final updatedRow = await _getUserRowById(userId);
      if (updatedRow == null) {
        throw ApiException('User not found.', statusCode: 404);
      }

      final updatedUser = _sanitizeUser(updatedRow);

      await _createAdminActivity(
        adminUser: session.user,
        sessionLabel: session.sessionLabel,
        action: 'Account Updated',
        targetType: nextRole,
        targetId: userId,
        summary:
            'Updated ${updatedUser['firstName']} ${updatedUser['lastName']} account. Role $previousRole to $nextRole.',
      );

      return updatedUser;
    }

    if (method == 'DELETE') {
      if (userId == session.userId) {
        throw ApiException('You cannot delete your own account.', statusCode: 400);
      }

      await db.transaction((txn) async {
        await txn.delete('users', where: 'id = ?', whereArgs: [userId]);

        await txn.delete('tickets', where: 'userId = ?', whereArgs: [userId]);
        await txn.update(
          'tickets',
          {'workerId': null, 'updatedAt': _nowIso()},
          where: 'workerId = ?',
          whereArgs: [userId],
        );

        await txn.delete('hire_requests', where: 'userId = ?', whereArgs: [userId]);
        await txn.update(
          'hire_requests',
          {
            'assignedWorkerId': null,
            'status': 'pending',
            'assignedByAdminId': null,
            'assignedAt': null,
            'completedAt': null,
            'updatedAt': _nowIso(),
          },
          where: "assignedWorkerId = ? AND status = 'assigned'",
          whereArgs: [userId],
        );

        await txn.delete('notifications', where: 'userId = ?', whereArgs: [userId]);
      });

      final sanitized = _sanitizeUser(existingRow);
      await _createAdminActivity(
        adminUser: session.user,
        sessionLabel: session.sessionLabel,
        action: 'Account Deleted',
        targetType: _asString(sanitized['role']),
        targetId: userId,
        summary:
            'Deleted ${sanitized['role']} account for ${sanitized['firstName']} ${sanitized['lastName']}.',
      );

      return {'message': 'User deleted.'};
    }

    throw ApiException('Not found.', statusCode: 404);
  }

  Future<dynamic> _handleTickets(
    String method,
    List<String> segments,
    Map<String, String> headers,
    Object? body,
  ) async {
    final session = await _requireSession(headers);
    final db = _database.db;

    if (segments.length == 1) {
      if (method == 'GET') {
        if (session.role == 'user') {
          final rows = await db.query('tickets', where: 'userId = ?', whereArgs: [session.userId], orderBy: 'updatedAt DESC');
          return rows.map(_ticketRowToJson).toList();
        }

        if (session.role == 'worker') {
          final busy = await db.query(
            'hire_requests',
            columns: ['id'],
            where: "assignedWorkerId = ? AND status = 'assigned'",
            whereArgs: [session.userId],
            limit: 1,
          );
          if (busy.isNotEmpty) {
            return <Map<String, dynamic>>[];
          }

          await _assignUnassignedTicketsToWorker(session.userId, maxToAssign: 10);
          final rows = await db.query('tickets', where: 'workerId = ?', whereArgs: [session.userId], orderBy: 'updatedAt DESC');
          return rows.map(_ticketRowToJson).toList();
        }

        final rows = await db.query('tickets', orderBy: 'updatedAt DESC');
        return rows.map(_ticketRowToJson).toList();
      }

      if (method == 'POST') {
        if (session.role != 'user') {
          throw ApiException('Only users can create tickets.', statusCode: 403);
        }

        final payload = _mapBody(body);
        final wasteType = _asString(payload['wasteType']).trim();
        final description = _asString(payload['description']).trim();
        final locationAddress = _asString(payload['locationAddress']).trim();
        final priority = _asString(payload['priority'] ?? 'medium').trim();
        final mediaData = payload['mediaData'];

        if (wasteType.isEmpty || description.isEmpty || locationAddress.isEmpty) {
          throw ApiException('Missing ticket fields.', statusCode: 400);
        }

        final now = _nowIso();
        final id = await _database.nextId('tickets');
        final ticketCode = 'SWM-${id.toString().padLeft(4, '0')}';

        final workerId = await _pickFreeWorkerIdForTicket();

        await db.insert('tickets', {
          'id': id,
          'ticketCode': ticketCode,
          'userId': session.userId,
          'workerId': workerId,
          'wasteType': wasteType,
          'description': description,
          'mediaData': mediaData,
          'locationAddress': locationAddress,
          'status': 'pending',
          'priority': _ticketPriorities.contains(priority) ? priority : 'medium',
          'createdAt': now,
          'updatedAt': now,
        });

        await _createNotification(
          userId: session.userId,
          title: 'New Ticket Created',
          message: workerId == null
              ? '$ticketCode created. Waiting for worker assignment.'
              : '$ticketCode created. Assigned to Worker #$workerId.',
        );

        if (workerId != null) {
          await _createNotification(
            userId: workerId,
            title: 'New Ticket Assigned',
            message: '$ticketCode | $wasteType | $locationAddress | Priority: ${_ticketPriorities.contains(priority) ? priority : 'medium'}',
          );
        } else {
          final admins = await db.query('users', columns: ['id'], where: "role = 'admin'");
          for (final admin in admins) {
            await _createNotification(
              userId: (admin['id'] as num).toInt(),
              title: 'Ticket Awaiting Worker',
              message: '$ticketCode | $wasteType | $locationAddress | Waiting: no free worker available.',
            );
          }
        }

        final created = await db.query('tickets', where: 'id = ?', whereArgs: [id], limit: 1);
        return _ticketRowToJson(created.first);
      }

      throw ApiException('Not found.', statusCode: 404);
    }

    final ticketId = _parseId(segments[1]);
    if (ticketId == null) {
      throw ApiException('Invalid ticket id.', statusCode: 400);
    }

    final ticketRows = await db.query('tickets', where: 'id = ?', whereArgs: [ticketId], limit: 1);
    if (ticketRows.isEmpty) {
      throw ApiException('Ticket not found.', statusCode: 404);
    }

    final ticketRow = ticketRows.first;

    if (method == 'PUT') {
      final isAdmin = session.role == 'admin';
      final isWorker = session.role == 'worker';
      final isOwner = (ticketRow['userId'] as num?)?.toInt() == session.userId;

      if (isAdmin) {
        throw ApiException('Admin can only review or delete tickets.', statusCode: 403);
      }

      if (!isWorker && !isOwner) {
        throw ApiException('No permission to update ticket.', statusCode: 403);
      }

      final payload = _mapBody(body);

      if (isWorker) {
        final busy = await db.query(
          'hire_requests',
          columns: ['id'],
          where: "assignedWorkerId = ? AND status = 'assigned'",
          whereArgs: [session.userId],
          limit: 1,
        );
        if (busy.isNotEmpty) {
          throw ApiException('Worker is currently assigned to a hired task.', statusCode: 403);
        }

        final assignedWorkerId = (ticketRow['workerId'] as num?)?.toInt();
        if (assignedWorkerId != session.userId) {
          throw ApiException('This ticket is not assigned to you.', statusCode: 403);
        }

        if (!payload.containsKey('status')) {
          throw ApiException('Status is required.', statusCode: 400);
        }

        final status = _asString(payload['status']);
        if (!_ticketStatuses.contains(status)) {
          throw ApiException('Invalid status.', statusCode: 400);
        }

        if (status != 'completed') {
          throw ApiException('Workers can only mark tickets as completed.', statusCode: 400);
        }

        final now = _nowIso();
        await db.update(
          'tickets',
          {'status': status, 'updatedAt': now},
          where: 'id = ?',
          whereArgs: [ticketId],
        );

        await _createNotification(
          userId: (ticketRow['userId'] as num).toInt(),
          title: 'Ticket Status Updated',
          message: '${ticketRow['ticketCode']} is now ${status.replaceAll('_', ' ')}.',
        );

        final updated = await db.query('tickets', where: 'id = ?', whereArgs: [ticketId], limit: 1);
        return _ticketRowToJson(updated.first);
      }

      if (payload.containsKey('status')) {
        throw ApiException('Only workers can update ticket status.', statusCode: 403);
      }

      if (payload.containsKey('workerId')) {
        throw ApiException('Ticket assignment is automatic.', statusCode: 403);
      }

      final now = _nowIso();
      await db.update(
        'tickets',
        {
          'wasteType': _asString(payload['wasteType'] ?? ticketRow['wasteType']),
          'description': _asString(payload['description'] ?? ticketRow['description']),
          'mediaData': payload.containsKey('mediaData') ? payload['mediaData'] : ticketRow['mediaData'],
          'locationAddress': _asString(payload['locationAddress'] ?? ticketRow['locationAddress']),
          'priority': _ticketPriorities.contains(payload['priority'])
              ? _asString(payload['priority'])
              : _asString(ticketRow['priority'] ?? 'medium'),
          'updatedAt': now,
        },
        where: 'id = ?',
        whereArgs: [ticketId],
      );

      final updated = await db.query('tickets', where: 'id = ?', whereArgs: [ticketId], limit: 1);
      return _ticketRowToJson(updated.first);
    }

    if (method == 'DELETE') {
      final isAdmin = session.role == 'admin';
      final isOwner = (ticketRow['userId'] as num?)?.toInt() == session.userId;
      if (!isAdmin && !isOwner) {
        throw ApiException('No permission to delete ticket.', statusCode: 403);
      }

      await db.delete('tickets', where: 'id = ?', whereArgs: [ticketId]);

      if (isAdmin) {
        await _createAdminActivity(
          adminUser: session.user,
          sessionLabel: session.sessionLabel,
          action: 'Ticket Deleted',
          targetType: 'ticket',
          targetId: ticketId,
          summary: 'Deleted ticket ${ticketRow['ticketCode']} with status ${ticketRow['status']}.',
        );
      }

      return {'message': 'Ticket deleted.'};
    }

    throw ApiException('Not found.', statusCode: 404);
  }

  Future<dynamic> _handleHireRequests(
    String method,
    List<String> segments,
    Map<String, String> headers,
    Object? body,
  ) async {
    final session = await _requireSession(headers);
    final db = _database.db;

    if (segments.length == 1) {
      if (method == 'GET') {
        List<Map<String, Object?>> rows;
        if (session.role == 'admin') {
          rows = await db.query('hire_requests', orderBy: 'updatedAt DESC');
        } else if (session.role == 'user') {
          rows = await db.query('hire_requests', where: 'userId = ?', whereArgs: [session.userId], orderBy: 'updatedAt DESC');
        } else {
          rows = await db.query(
            'hire_requests',
            where: 'assignedWorkerId = ?',
            whereArgs: [session.userId],
            orderBy: 'updatedAt DESC',
          );
        }

        final workerIds = rows
            .map((row) => _intOrNull(row['assignedWorkerId']))
            .whereType<int>()
            .toSet()
            .toList();

        final Map<int, Map<String, dynamic>> workerMap = {};
        if (workerIds.isNotEmpty) {
          final placeholders = List.filled(workerIds.length, '?').join(',');
          final workerRows = await db.rawQuery(
            "SELECT * FROM users WHERE role = 'worker' AND id IN ($placeholders)",
            workerIds,
          );
          for (final row in workerRows) {
            workerMap[(row['id'] as num).toInt()] = _sanitizeUser(row);
          }
        }

        return rows.map((row) {
          final record = _hireRequestRowToJson(row);
          final assignedWorkerId = _intOrNull(row['assignedWorkerId']);
          return {
            ...record,
            'assignedWorker': assignedWorkerId != null && workerMap.containsKey(assignedWorkerId) ? workerMap[assignedWorkerId] : null,
          };
        }).toList();
      }

      if (method == 'POST') {
        if (session.role != 'user') {
          throw ApiException('Insufficient permissions', statusCode: 403);
        }

        final payload = _mapBody(body);
        final title = _asString(payload['title']).trim();
        final purpose = _asString(payload['purpose']).trim();
        final workAddress = _asString(payload['workAddress'] ?? session.user['address'] ?? '').trim();

        if (title.isEmpty) {
          throw ApiException('Title is required.', statusCode: 400);
        }

        if (purpose.isEmpty) {
          throw ApiException('Purpose is required.', statusCode: 400);
        }

        final id = await _database.nextId('hireRequests');
        final requestCode = 'HIRE-${id.toString().padLeft(4, '0')}';
        final now = _nowIso();

        final requesterName =
            '${session.user['firstName'] ?? ''} ${session.user['lastName'] ?? ''}'.trim().isEmpty
                ? 'User #${session.userId}'
                : '${session.user['firstName']} ${session.user['lastName']}'.trim();

        await db.insert('hire_requests', {
          'id': id,
          'requestCode': requestCode,
          'userId': session.userId,
          'requesterName': requesterName,
          'requesterMobile': _asString(session.user['mobile']).trim(),
          'requesterEmail': _normalizeEmail(session.user['email']),
          'requesterAddress': _asString(session.user['address']).trim(),
          'title': title,
          'purpose': purpose,
          'workAddress': workAddress.isEmpty ? _asString(session.user['address']).trim() : workAddress,
          'status': 'pending',
          'assignedWorkerId': null,
          'assignedByAdminId': null,
          'assignedAt': null,
          'completedAt': null,
          'createdAt': now,
          'updatedAt': now,
        });

        final admins = await db.query('users', columns: ['id'], where: "role = 'admin'");
        for (final admin in admins) {
          await _createNotification(
            userId: (admin['id'] as num).toInt(),
            title: 'New Worker Hire Request',
            message: '$requestCode "$title" from $requesterName (${session.user['mobile']}). Purpose: $purpose.',
          );
        }

        final created = await db.query('hire_requests', where: 'id = ?', whereArgs: [id], limit: 1);
        return _hireRequestRowToJson(created.first);
      }

      throw ApiException('Not found.', statusCode: 404);
    }

    final requestId = _parseId(segments[1]);
    if (requestId == null) {
      throw ApiException('Invalid request id.', statusCode: 400);
    }

    final requestRows = await db.query('hire_requests', where: 'id = ?', whereArgs: [requestId], limit: 1);
    if (requestRows.isEmpty) {
      throw ApiException('Hire request not found.', statusCode: 404);
    }

    final requestRow = requestRows.first;

    if (segments.length >= 3 && segments[2] == 'assign' && method == 'PUT') {
      if (session.role != 'admin') {
        throw ApiException('Insufficient permissions', statusCode: 403);
      }

      final payload = _mapBody(body);
      final workerId = _parseId(payload['workerId']);
      if (workerId == null) {
        throw ApiException('Valid worker id is required.', statusCode: 400);
      }

      final workerRows = await db.query('users', where: 'id = ? AND role = ?', whereArgs: [workerId, 'worker'], limit: 1);
      if (workerRows.isEmpty) {
        throw ApiException('Worker not found.', statusCode: 400);
      }

      final workerBusy = await db.query(
        'hire_requests',
        columns: ['id'],
        where: "assignedWorkerId = ? AND status = 'assigned' AND id != ?",
        whereArgs: [workerId, requestId],
        limit: 1,
      );
      if (workerBusy.isNotEmpty) {
        throw ApiException('Worker is already assigned.', statusCode: 400);
      }

      final now = _nowIso();
      await db.transaction((txn) async {
        await txn.update(
          'hire_requests',
          {
            'assignedWorkerId': workerId,
            'assignedByAdminId': session.userId,
            'assignedAt': now,
            'completedAt': null,
            'status': 'assigned',
            'updatedAt': now,
          },
          where: 'id = ?',
          whereArgs: [requestId],
        );

        await txn.update(
          'tickets',
          {'workerId': null, 'updatedAt': now},
          where: "workerId = ? AND status != 'completed'",
          whereArgs: [workerId],
        );
      });

      final workerName =
          '${workerRows.first['firstName'] ?? ''} ${workerRows.first['lastName'] ?? ''}'.trim().isEmpty
              ? 'Worker #$workerId'
              : '${workerRows.first['firstName']} ${workerRows.first['lastName']}'.trim();

      await _createNotification(
        userId: (requestRow['userId'] as num).toInt(),
        title: 'Worker Assigned',
        message: '${requestRow['requestCode']} assigned to $workerName.',
      );
      await _createNotification(
        userId: workerId,
        title: 'Hired Task Assigned',
        message: '${requestRow['requestCode']} assigned to you. "${requestRow['title'] ?? 'Personal Work'}".',
      );

      await _createAdminActivity(
        adminUser: session.user,
        sessionLabel: session.sessionLabel,
        action: 'Hire Request Assigned',
        targetType: 'hire-request',
        targetId: requestId,
        summary: 'Assigned ${requestRow['requestCode']} to $workerName.',
      );

      final updated = await db.query('hire_requests', where: 'id = ?', whereArgs: [requestId], limit: 1);
      final record = _hireRequestRowToJson(updated.first);
      return {
        ...record,
        'assignedWorker': _sanitizeUser(workerRows.first),
      };
    }

    if (segments.length >= 3 && segments[2] == 'complete' && method == 'PUT') {
      if (session.role != 'worker') {
        throw ApiException('Insufficient permissions', statusCode: 403);
      }

      final assignedWorkerId = _intOrNull(requestRow['assignedWorkerId']);
      if (assignedWorkerId != session.userId) {
        throw ApiException('This hire request is not assigned to you.', statusCode: 403);
      }

      if (_asString(requestRow['status']).trim() != 'assigned') {
        throw ApiException('Only assigned requests can be completed.', statusCode: 400);
      }

      final now = _nowIso();
      await db.update(
        'hire_requests',
        {'status': 'completed', 'completedAt': now, 'updatedAt': now},
        where: 'id = ?',
        whereArgs: [requestId],
      );

      await _assignUnassignedTicketsToWorker(session.userId, maxToAssign: 10);

      await _createNotification(
        userId: (requestRow['userId'] as num).toInt(),
        title: 'Hire Request Completed',
        message: '${requestRow['requestCode']} marked completed by Worker #${session.userId}.',
      );

      final updated = await db.query('hire_requests', where: 'id = ?', whereArgs: [requestId], limit: 1);
      return _hireRequestRowToJson(updated.first);
    }

    if (method == 'DELETE') {
      final status = _asString(requestRow['status']);
      final isAdmin = session.role == 'admin';
      final isOwner = session.role == 'user' && (requestRow['userId'] as num?)?.toInt() == session.userId;
      if (!isAdmin && !(isOwner && status == 'pending')) {
        throw ApiException('Insufficient permissions', statusCode: 403);
      }

      await db.delete('hire_requests', where: 'id = ?', whereArgs: [requestId]);

      if (isAdmin) {
        await _createAdminActivity(
          adminUser: session.user,
          sessionLabel: session.sessionLabel,
          action: 'Hire Request Deleted',
          targetType: 'hire-request',
          targetId: requestId,
          summary: 'Deleted hire request ${requestRow['requestCode']}.',
        );
      } else {
        final admins = await db.query('users', columns: ['id'], where: "role = 'admin'");
        for (final admin in admins) {
          await _createNotification(
            userId: (admin['id'] as num).toInt(),
            title: 'Hire Request Deleted',
            message: '${requestRow['requestCode']} deleted by ${requestRow['requesterName']} (${requestRow['requesterMobile']}).',
          );
        }
      }

      return {'message': 'Hire request deleted.'};
    }

    throw ApiException('Not found.', statusCode: 404);
  }

  Future<dynamic> _handleNotifications(
    String method,
    List<String> segments,
    Map<String, String> headers,
    Object? body,
  ) async {
    final session = await _requireSession(headers);
    final db = _database.db;

    if (segments.length == 1) {
      if (method == 'GET') {
        final rows = await db.rawQuery(
          '''
SELECT 
  n.id as id,
  n.userId as userId,
  n.title as title,
  n.message as message,
  n.createdAt as createdAt,
  CASE WHEN r.userId IS NULL THEN 0 ELSE 1 END as read
FROM notifications n
LEFT JOIN notification_reads r
  ON r.notificationId = n.id AND r.userId = ?
WHERE (n.userId IS NULL OR n.userId = ?)
ORDER BY n.createdAt DESC
LIMIT 50
''',
          [session.userId, session.userId],
        );

        return rows.map((row) {
          return {
            'id': (row['id'] as num).toInt(),
            'userId': _intOrNull(row['userId']),
            'title': (row['title'] as String?) ?? '',
            'message': (row['message'] as String?) ?? '',
            'createdAt': (row['createdAt'] as String?) ?? '',
            'read': (row['read'] as int?) == 1,
          };
        }).toList();
      }

      if (method == 'POST') {
        if (session.role != 'admin') {
          throw ApiException('Insufficient permissions', statusCode: 403);
        }

        final payload = _mapBody(body);
        final title = _asString(payload['title']).trim();
        final message = _asString(payload['message']).trim();
        final userId = _parseId(payload['userId']);

        if (title.isEmpty || message.isEmpty) {
          throw ApiException('Title and message are required.', statusCode: 400);
        }

        await _createNotification(userId: userId, title: title, message: message);

        await _createAdminActivity(
          adminUser: session.user,
          sessionLabel: session.sessionLabel,
          action: 'Notification Sent',
          targetType: userId == null ? 'broadcast-notification' : 'targeted-notification',
          targetId: userId,
          summary: 'Sent notification "$title"${userId == null ? ' to all users' : ' to user #$userId'}.',
        );

        return {'message': 'Notification sent.'};
      }

      throw ApiException('Not found.', statusCode: 404);
    }

    if (segments.length == 2 && segments[1] == 'read-all' && method == 'PUT') {
      final rows = await db.rawQuery(
        '''
SELECT n.id as id
FROM notifications n
WHERE (n.userId IS NULL OR n.userId = ?)
  AND NOT EXISTS (
    SELECT 1 FROM notification_reads r
    WHERE r.notificationId = n.id AND r.userId = ?
  )
''',
        [session.userId, session.userId],
      );

      final ids = rows.map((row) => (row['id'] as num).toInt()).toList();
      if (ids.isNotEmpty) {
        await db.transaction((txn) async {
          for (final id in ids) {
            await txn.insert(
              'notification_reads',
              {'notificationId': id, 'userId': session.userId},
              conflictAlgorithm: ConflictAlgorithm.ignore,
            );
          }
        });
      }

      return {'message': 'All notifications marked as read.', 'updated': ids.length};
    }

    final notificationId = _parseId(segments[1]);
    if (notificationId == null) {
      throw ApiException('Invalid notification id.', statusCode: 400);
    }

    if (segments.length == 3 && segments[2] == 'read' && method == 'PUT') {
      final rows = await db.query(
        'notifications',
        where: 'id = ? AND (userId IS NULL OR userId = ?)',
        whereArgs: [notificationId, session.userId],
        limit: 1,
      );
      if (rows.isEmpty) {
        throw ApiException('Notification not found.', statusCode: 404);
      }

      await db.insert(
        'notification_reads',
        {'notificationId': notificationId, 'userId': session.userId},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );

      final row = rows.first;
      return {
        'id': (row['id'] as num).toInt(),
        'userId': _intOrNull(row['userId']),
        'title': (row['title'] as String?) ?? '',
        'message': (row['message'] as String?) ?? '',
        'createdAt': (row['createdAt'] as String?) ?? '',
        'read': true,
      };
    }

    throw ApiException('Not found.', statusCode: 404);
  }

  Future<List<dynamic>> _handleAdminActivities(String method, Map<String, String> headers) async {
    final session = await _requireSession(headers);
    if (session.role != 'admin') {
      throw ApiException('Insufficient permissions', statusCode: 403);
    }

    if (method != 'GET') {
      throw ApiException('Not found.', statusCode: 404);
    }

    final db = _database.db;
    final rows = await db.query('admin_activities', orderBy: 'createdAt DESC', limit: 100);

    return rows.map((row) {
      return {
        'id': (row['id'] as num).toInt(),
        'adminId': (row['adminId'] as num?)?.toInt() ?? 0,
        'adminName': (row['adminName'] as String?) ?? '',
        'sessionLabel': row['sessionLabel'] as String?,
        'action': (row['action'] as String?) ?? '',
        'targetType': row['targetType'] as String?,
        'targetId': _intOrNull(row['targetId']),
        'summary': (row['summary'] as String?) ?? '',
        'createdAt': (row['createdAt'] as String?) ?? '',
      };
    }).toList();
  }

  Future<Map<String, dynamic>> _login(Object? body) async {
    final payload = _mapBody(body);
    final email = _normalizeEmail(payload['email']);
    final password = _asString(payload['password']);

    if (email.isEmpty || password.isEmpty) {
      throw ApiException('Email and password are required.', statusCode: 400);
    }

    final db = _database.db;
    final rows = await db.query('users', where: 'email = ?', whereArgs: [email], limit: 1);
    if (rows.isEmpty) {
      throw ApiException('Invalid email or password.', statusCode: 401);
    }

    final row = rows.first;
    final passwordHash = _asString(row['passwordHash']);
    if (passwordHash != _hashPassword(password)) {
      throw ApiException('Invalid email or password.', statusCode: 401);
    }

    final userId = (row['id'] as num).toInt();
    final now = _nowIso();
    await db.update('users', {'lastLoginAt': now}, where: 'id = ?', whereArgs: [userId]);

    final token = _generateToken(userId);
    final sessionLabel = _buildSessionLabel(userId);
    await db.insert(
      'sessions',
      {'token': token, 'userId': userId, 'sessionLabel': sessionLabel, 'createdAt': now},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    final user = _sanitizeUser(row);

    if (_asString(user['role']) == 'admin') {
      await _createAdminActivity(
        adminUser: user,
        sessionLabel: sessionLabel,
        action: 'Admin Login',
        targetType: 'session',
        summary: 'Signed in to the Smart Waste admin portal.',
      );
    }

    return {'token': token, 'user': user};
  }

  Future<Map<String, dynamic>> _signup(Object? body) async {
    final payload = _mapBody(body);
    final firstName = _asString(payload['firstName']).trim();
    final lastName = _asString(payload['lastName']).trim();
    final gender = _asString(payload['gender'] ?? 'Other').trim();
    final mobile = _asString(payload['mobile']).trim();
    final email = _normalizeEmail(payload['email']);
    final password = _asString(payload['password']);
    final address = _asString(payload['address']).trim();
    final profileImage = payload['profileImage'];

    if (firstName.isEmpty || lastName.isEmpty || mobile.isEmpty || email.isEmpty || password.isEmpty || address.isEmpty) {
      throw ApiException('Please fill all mandatory fields.', statusCode: 400);
    }

    if (!_isValidEmail(email)) {
      throw ApiException('Invalid email format.', statusCode: 400);
    }

    if (password.length < 6) {
      throw ApiException('Password must be at least 6 characters.', statusCode: 400);
    }

    final db = _database.db;
    final existing = await db.query('users', columns: ['id'], where: 'email = ?', whereArgs: [email], limit: 1);
    if (existing.isNotEmpty) {
      throw ApiException('Email already registered.', statusCode: 409);
    }

    final id = await _database.nextId('users');
    final now = _nowIso();

    await db.insert('users', {
      'id': id,
      'firstName': firstName,
      'lastName': lastName,
      'gender': gender.isEmpty ? 'Other' : gender,
      'mobile': mobile,
      'email': email,
      'passwordHash': _hashPassword(password),
      'role': 'user',
      'address': address,
      'profileImage': profileImage,
      'createdAt': now,
      'updatedAt': now,
      'lastLoginAt': now,
    });

    final token = _generateToken(id);
    final sessionLabel = _buildSessionLabel(id);
    await db.insert(
      'sessions',
      {'token': token, 'userId': id, 'sessionLabel': sessionLabel, 'createdAt': now},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    await _createNotification(
      userId: id,
      title: 'Account Created',
      message: 'Welcome to Smart Waste Management System.',
    );

    final createdRow = await _getUserRowById(id);
    if (createdRow == null) {
      throw ApiException('Unable to create user.', statusCode: 500);
    }

    return {'token': token, 'user': _sanitizeUser(createdRow)};
  }

  Future<Map<String, dynamic>> _forgotPassword(Object? body) async {
    final payload = _mapBody(body);
    final email = _normalizeEmail(payload['email']);
    if (email.isEmpty) {
      throw ApiException('Email is required.', statusCode: 400);
    }

    final db = _database.db;
    final users = await db.query('users', columns: ['id'], where: 'email = ?', whereArgs: [email], limit: 1);
    if (users.isNotEmpty) {
      final userId = (users.first['id'] as num).toInt();
      await _createNotification(
        userId: userId,
        title: 'Password Reset Requested',
        message: 'Password reset requested. Check your email inbox and spam folder.',
      );
    }

    return {'message': 'If email exists, reset instructions were sent.'};
  }

  Future<Map<String, dynamic>> _resetPassword(Object? body) async {
    final payload = _mapBody(body);
    final email = _normalizeEmail(payload['email']);
    final password = _asString(payload['password']);
    if (email.isEmpty) {
      throw ApiException('Email is required.', statusCode: 400);
    }
    if (password.isEmpty) {
      throw ApiException('Password is required.', statusCode: 400);
    }
    if (password.length < 6) {
      throw ApiException('Password must be at least 6 characters.', statusCode: 400);
    }

    final db = _database.db;
    final users = await db.query('users', columns: ['id'], where: 'email = ?', whereArgs: [email], limit: 1);
    if (users.isEmpty) {
      throw ApiException('Account not found.', statusCode: 404);
    }

    final userId = (users.first['id'] as num).toInt();
    final now = _nowIso();
    await db.update(
      'users',
      {'passwordHash': _hashPassword(password), 'updatedAt': now},
      where: 'id = ?',
      whereArgs: [userId],
    );

    await db.delete('sessions', where: 'userId = ?', whereArgs: [userId]);
    await _createNotification(
      userId: userId,
      title: 'Password Updated',
      message: 'Your password was reset successfully.',
    );

    return {'message': 'Password updated successfully.'};
  }

  Future<Map<String, dynamic>> _googleLogin(Object? body) async {
    final payload = _mapBody(body);
    final email = _normalizeEmail(payload['email']);
    final displayName = _asString(payload['displayName']);
    if (email.isEmpty) {
      throw ApiException('Email is required.', statusCode: 400);
    }

    final db = _database.db;
    final existing = await db.query('users', where: 'email = ?', whereArgs: [email], limit: 1);
    final now = _nowIso();
    int userId;

    if (existing.isEmpty) {
      final nameParts = displayName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
      final firstName = nameParts.isNotEmpty ? nameParts.first : 'Google';
      final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : 'User';
      userId = await _database.nextId('users');
      await db.insert('users', {
        'id': userId,
        'firstName': firstName,
        'lastName': lastName,
        'gender': '',
        'mobile': '',
        'email': email,
        'passwordHash': _hashPassword('google:$email:$now'),
        'role': 'user',
        'address': '',
        'profileImage': null,
        'createdAt': now,
        'updatedAt': now,
        'lastLoginAt': now,
      });

      await _createNotification(
        userId: userId,
        title: 'Account Created',
        message: 'Google account linked to Smart Waste.',
      );
    } else {
      userId = (existing.first['id'] as num).toInt();
      await db.update('users', {'lastLoginAt': now, 'updatedAt': now}, where: 'id = ?', whereArgs: [userId]);
    }

    final token = _generateToken(userId);
    final sessionLabel = _buildSessionLabel(userId);
    await db.insert(
      'sessions',
      {'token': token, 'userId': userId, 'sessionLabel': sessionLabel, 'createdAt': now},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );

    final row = await _getUserRowById(userId);
    if (row == null) {
      throw ApiException('Unable to load user.', statusCode: 500);
    }

    return {'token': token, 'user': _sanitizeUser(row)};
  }

  Future<Map<String, dynamic>> _firebaseLogin(Object? body) async {
    return _googleLogin(body);
  }

  Future<Map<String, dynamic>> _logout(Map<String, String> headers) async {
    final session = await _requireSession(headers);
    final db = _database.db;

    if (session.role == 'admin') {
      await _createAdminActivity(
        adminUser: session.user,
        sessionLabel: session.sessionLabel,
        action: 'Admin Logout',
        targetType: 'session',
        targetId: session.userId,
        summary: 'Signed out from the Smart Waste admin portal.',
      );
    }

    await db.delete('sessions', where: 'token = ?', whereArgs: [session.token]);
    return {'message': 'Logged out successfully.'};
  }

  Map<String, dynamic> _mapBody(Object? body) {
    if (body == null) return <String, dynamic>{};
    if (body is Map<String, dynamic>) return body;
    if (body is Map) return body.cast<String, dynamic>();
    throw ApiException('Invalid request body.', statusCode: 400);
  }

  Future<_Session> _requireSession(Map<String, String> headers) async {
    final authHeader = headers['Authorization'] ?? headers['authorization'];
    if (authHeader == null || !authHeader.startsWith('Bearer ')) {
      throw ApiException('Missing auth token', statusCode: 401);
    }

    final token = authHeader.substring('Bearer '.length).trim();
    if (token.isEmpty) {
      throw ApiException('Missing auth token', statusCode: 401);
    }

    final db = _database.db;
    final sessions = await db.query('sessions', where: 'token = ?', whereArgs: [token], limit: 1);
    if (sessions.isEmpty) {
      throw ApiException('Invalid auth token', statusCode: 401);
    }

    final sessionRow = sessions.first;
    final userId = (sessionRow['userId'] as num?)?.toInt();
    if (userId == null || userId <= 0) {
      throw ApiException('Invalid auth token', statusCode: 401);
    }

    final userRow = await _getUserRowById(userId);
    if (userRow == null) {
      throw ApiException('Invalid auth token', statusCode: 401);
    }

    final user = _sanitizeUser(userRow);

    return _Session(
      token: token,
      userId: userId,
      role: _asString(user['role'] ?? 'user'),
      user: user,
      sessionLabel: sessionRow['sessionLabel'] as String?,
    );
  }

  Future<Map<String, Object?>?> _getUserRowById(int userId) async {
    final rows = await _database.db.query('users', where: 'id = ?', whereArgs: [userId], limit: 1);
    return rows.isEmpty ? null : rows.first;
  }

  String _hashPassword(String value) {
    return crypto.sha256.convert(utf8.encode(value)).toString();
  }

  String _normalizeEmail(Object? value) => _asString(value).trim().toLowerCase();

  bool _isValidEmail(String value) {
    final parts = value.trim().split('@');
    if (parts.length != 2) return false;
    return parts[0].isNotEmpty && parts[1].isNotEmpty;
  }

  int? _parseId(Object? value) {
    final parsed = int.tryParse(_asString(value).trim());
    return parsed != null && parsed > 0 ? parsed : null;
  }

  int? _intOrNull(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  Map<String, dynamic> _sanitizeUser(Map<String, Object?> row) {
    return {
      'id': (row['id'] as num).toInt(),
      'firstName': (row['firstName'] as String?) ?? '',
      'lastName': (row['lastName'] as String?) ?? '',
      'gender': (row['gender'] as String?) ?? '',
      'mobile': (row['mobile'] as String?) ?? '',
      'email': (row['email'] as String?) ?? '',
      'role': (row['role'] as String?) ?? 'user',
      'address': (row['address'] as String?) ?? '',
      'profileImage': row['profileImage'] as String?,
      'createdAt': (row['createdAt'] as String?) ?? '',
      'updatedAt': (row['updatedAt'] as String?) ?? '',
    };
  }

  Map<String, dynamic> _ticketRowToJson(Map<String, Object?> row) {
    return {
      'id': (row['id'] as num).toInt(),
      'ticketCode': (row['ticketCode'] as String?) ?? '',
      'userId': (row['userId'] as num?)?.toInt() ?? 0,
      'workerId': _intOrNull(row['workerId']),
      'wasteType': (row['wasteType'] as String?) ?? '',
      'description': (row['description'] as String?) ?? '',
      'mediaData': row['mediaData'] as String?,
      'locationAddress': (row['locationAddress'] as String?) ?? '',
      'status': (row['status'] as String?) ?? 'pending',
      'priority': (row['priority'] as String?) ?? 'medium',
      'createdAt': (row['createdAt'] as String?) ?? '',
      'updatedAt': (row['updatedAt'] as String?) ?? '',
    };
  }

  Map<String, dynamic> _hireRequestRowToJson(Map<String, Object?> row) {
    return {
      'id': (row['id'] as num).toInt(),
      'requestCode': (row['requestCode'] as String?) ?? '',
      'userId': (row['userId'] as num?)?.toInt() ?? 0,
      'requesterName': (row['requesterName'] as String?) ?? '',
      'requesterMobile': (row['requesterMobile'] as String?) ?? '',
      'requesterEmail': (row['requesterEmail'] as String?) ?? '',
      'requesterAddress': (row['requesterAddress'] as String?) ?? '',
      'title': row['title'] as String?,
      'purpose': (row['purpose'] as String?) ?? '',
      'workAddress': (row['workAddress'] as String?) ?? '',
      'status': (row['status'] as String?) ?? 'pending',
      'assignedWorkerId': _intOrNull(row['assignedWorkerId']),
      'assignedByAdminId': _intOrNull(row['assignedByAdminId']),
      'assignedAt': row['assignedAt'] as String?,
      'completedAt': row['completedAt'] as String?,
      'createdAt': (row['createdAt'] as String?) ?? '',
      'updatedAt': (row['updatedAt'] as String?) ?? '',
    };
  }

  Future<Map<String, dynamic>> _createNotification({
    required String title,
    required String message,
    int? userId,
  }) async {
    final id = await _database.nextId('notifications');
    final now = _nowIso();

    await _database.db.insert('notifications', {
      'id': id,
      'userId': userId,
      'title': title,
      'message': message,
      'createdAt': now,
    });

    return {
      'id': id,
      'userId': userId,
      'title': title,
      'message': message,
      'createdAt': now,
    };
  }

  Future<void> _createAdminActivity({
    required Map<String, dynamic> adminUser,
    required String? sessionLabel,
    required String action,
    String? targetType,
    int? targetId,
    required String summary,
  }) async {
    if (_asString(adminUser['role']) != 'admin') return;

    final id = await _database.nextId('adminActivities');
    final now = _nowIso();

    final adminName = '${adminUser['firstName'] ?? ''} ${adminUser['lastName'] ?? ''}'.trim().isEmpty
        ? 'Admin #${adminUser['id']}'
        : '${adminUser['firstName']} ${adminUser['lastName']}'.trim();

    await _database.db.insert('admin_activities', {
      'id': id,
      'adminId': (adminUser['id'] as num?)?.toInt() ?? 0,
      'adminName': adminName,
      'sessionLabel': sessionLabel,
      'action': action,
      'targetType': targetType,
      'targetId': targetId,
      'summary': summary,
      'createdAt': now,
    });
  }

  Future<int?> _pickFreeWorkerIdForTicket() async {
    final db = _database.db;
    final workers = await db.query('users', columns: ['id'], where: "role = 'worker'", orderBy: 'id ASC');
    if (workers.isEmpty) return null;

    int? bestWorkerId;
    int bestOpenTickets = 1 << 30;

    for (final worker in workers) {
      final workerId = (worker['id'] as num).toInt();

      final busy = await db.query(
        'hire_requests',
        columns: ['id'],
        where: "assignedWorkerId = ? AND status = 'assigned'",
        whereArgs: [workerId],
        limit: 1,
      );
      if (busy.isNotEmpty) continue;

      final openTickets = Sqflite.firstIntValue(
            await db.rawQuery(
              "SELECT COUNT(*) FROM tickets WHERE workerId = ? AND status != 'completed'",
              [workerId],
            ),
          ) ??
          0;

      if (openTickets < bestOpenTickets) {
        bestOpenTickets = openTickets;
        bestWorkerId = workerId;
      }
    }

    return bestWorkerId;
  }

  Future<void> _assignUnassignedTicketsToWorker(int workerId, {required int maxToAssign}) async {
    if (maxToAssign <= 0) return;
    final db = _database.db;

    final openCount = Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM tickets WHERE workerId = ? AND status != 'completed'",
            [workerId],
          ),
        ) ??
        0;

    if (openCount >= maxToAssign) return;

    final remainingSlots = maxToAssign - openCount;
    final rows = await db.query(
      'tickets',
      columns: ['id'],
      where: "workerId IS NULL AND status = 'pending'",
      orderBy: 'createdAt ASC',
      limit: remainingSlots,
    );
    if (rows.isEmpty) return;

    final now = _nowIso();
    await db.transaction((txn) async {
      for (final row in rows) {
        final id = (row['id'] as num).toInt();
        await txn.update(
          'tickets',
          {'workerId': workerId, 'updatedAt': now},
          where: 'id = ? AND workerId IS NULL',
          whereArgs: [id],
        );
      }
    });
  }

  String _generateToken(int userId) {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return 'local-$userId-${base64UrlEncode(bytes)}';
  }

  String _buildSessionLabel(int userId) => 'SESSION-$userId-${DateTime.now().millisecondsSinceEpoch}';

  String _nowIso() => DateTime.now().toUtc().toIso8601String();

  String _asString(Object? value) => value == null ? '' : value.toString();
}

class _Session {
  const _Session({
    required this.token,
    required this.userId,
    required this.role,
    required this.user,
    required this.sessionLabel,
  });

  final String token;
  final int userId;
  final String role;
  final Map<String, dynamic> user;
  final String? sessionLabel;
}
