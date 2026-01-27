import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../models/account.dart';
import '../models/transaction.dart';
import 'encryption_service.dart';
import 'database_service.dart';

/// 共享组服务 - 管理虚拟账号和共享组
class SharedGroupService {
  /// 生成虚拟账号名称
  /// 格式: shared_{sorted_usernames}
  /// 例如: shared_alice_bob
  static String generateGroupId(List<String> members) {
    final sorted = List<String>.from(members)..sort();
    return 'shared_${sorted.join('_')}';
  }

  /// 生成随机密码（32字节）
  static String generateRandomPassword() {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// 派生虚拟账号密钥
  /// 使用 PBKDF2，与用户密钥派生方式相同
  static Future<String> deriveVirtualKey(
    String virtualPassword,
    String salt,
  ) async {
    return await EncryptionService.deriveKey(virtualPassword, salt);
  }

  /// 加密虚拟账号密码（用用户的密钥加密）
  static Future<String> encryptVirtualPassword(
    String virtualPassword,
    String userKey,
  ) async {
    final encrypted = await EncryptionService.encrypt(
      {'password': virtualPassword},
      userKey,
    );
    return jsonEncode(encrypted);
  }

  /// 解密虚拟账号密码（用用户的密钥解密）
  static Future<String> decryptVirtualPassword(
    String encryptedPassword,
    String userKey,
  ) async {
    final encrypted = jsonDecode(encryptedPassword);
    final decrypted = await EncryptionService.decrypt(
      encrypted,
      userKey,
    );
    return decrypted['password'] as String;
  }

  /// 发送共享邀请
  static Future<void> sendInvite({
    required String inviter,
    required String invitee,
    String? existingGroupId,
    String? virtualPassword,
  }) async {
    final response = await DatabaseService.post('/shared-groups/invite', {
      'inviter': inviter,
      'invitee': invitee,
      'existingGroupId': existingGroupId,
      'virtualPassword': virtualPassword,
    });

    if (response['success'] != true) {
      throw Exception(response['message'] ?? 'Failed to send invite');
    }
  }

  /// 获取待处理邀请
  static Future<List<PendingInvite>> getPendingInvites(String username) async {
    final response = await DatabaseService.get('/users/$username/pending-invites');
    
    final invites = response['invites'] as List? ?? [];
    return invites.map((i) => PendingInvite.fromJson(i)).toList();
  }

  /// 接受邀请并创建共享组
  static Future<Map<String, dynamic>> acceptInvite({
    required String inviter,
    required String invitee,
    required String inviterKey,
    required String inviteeKey,
    required List<Account> inviterAccounts,
    required List<Transaction> inviterTransactions,
    required List<Account> inviteeAccounts,
    required List<Transaction> inviteeTransactions,
    String? existingGroupId,
  }) async {
    try {
      String groupId;
      String virtualPassword;
      String salt;
      List<Map<String, dynamic>> allAccounts;
      List<Map<String, dynamic>> allTransactions;
      
      if (existingGroupId != null) {
        // === 加入现有组 ===
        debugPrint('Joining existing group: $existingGroupId');
        
        // 1. 获取现有组信息
        final groupInfo = await getGroupInfo(existingGroupId);
        if (groupInfo == null) {
          throw Exception('Group not found');
        }
        
        groupId = existingGroupId;
        salt = groupInfo['salt'] as String;
        
        // 2. 虚拟账号密码将从服务器响应中获取，但我们需要先用一个临时密码来加载现有数据
        // 这里有个问题：我们需要虚拟账号密码来加载现有数据，但密码要从服务器获取
        // 解决方案：让服务器处理数据合并，客户端只提供新成员的数据
        virtualPassword = ''; // 稍后从服务器获取
        
        // 3. 只包含新成员的数据，让服务器处理合并
        allAccounts = [
          ...inviteeAccounts.map((a) => a.toJson()),
        ];
        allTransactions = [
          ...inviteeTransactions.map((t) => t.toJson()),
        ];
        
        debugPrint('Prepared invitee data for server-side merging: ${allAccounts.length} accounts, ${allTransactions.length} transactions');
      } else {
        // === 创建新组 ===
        debugPrint('Creating new group');
        
        // 1. 生成 groupId
        groupId = generateGroupId([inviter, invitee]);
        
        // 2. 生成虚拟账号密码和 salt
        virtualPassword = generateRandomPassword();
        salt = EncryptionService.generateSalt();
        
        // 3. 合并数据
        allAccounts = [
          ...inviterAccounts.map((a) => a.toJson()),
          ...inviteeAccounts.map((a) => a.toJson()),
        ];
        allTransactions = [
          ...inviterTransactions.map((t) => t.toJson()),
          ...inviteeTransactions.map((t) => t.toJson()),
        ];
      }
      
      // 4. 派生虚拟账号密钥
      final virtualKey = await deriveVirtualKey(virtualPassword, salt);
      
      // 5. 用各自的密钥加密虚拟账号密码
      final encryptedForInviter = await encryptVirtualPassword(
        virtualPassword,
        inviterKey,
      );
      final encryptedForInvitee = await encryptVirtualPassword(
        virtualPassword,
        inviteeKey,
      );
      
      // 6. 加密虚拟账号数据
      final virtualData = {
        'accounts': allAccounts,
        'transactions': allTransactions,
      };
      final encryptedVirtualData = await EncryptionService.encrypt(
        virtualData,
        virtualKey,
      );
      
      // 7. 发送到服务器
      final response = await DatabaseService.post('/shared-groups/accept', {
        'inviter': inviter,
        'invitee': invitee,
        'groupId': groupId,
        'salt': salt,
        'encryptedCredentials': {
          inviter: encryptedForInviter,
          invitee: encryptedForInvitee,
        },
        'virtualVaultData': encryptedVirtualData,
        'isJoiningExisting': existingGroupId != null,
      });

      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Failed to accept invite');
      }

      // 8. 如果是加入现有组，从服务器响应中获取虚拟账号密码
      if (existingGroupId != null && response['virtualPassword'] != null) {
        virtualPassword = response['virtualPassword'] as String;
        debugPrint('Got virtual password from server for existing group');
      }

      return {
        'groupId': groupId,
        'virtualPassword': virtualPassword,
        'salt': salt,
        'members': response['members'] ?? [inviter, invitee],
      };
    } catch (e) {
      debugPrint('Accept invite error: $e');
      rethrow;
    }
  }

  /// 拒绝邀请
  static Future<void> rejectInvite({
    required String inviter,
    required String invitee,
  }) async {
    final response = await DatabaseService.post('/shared-groups/reject', {
      'inviter': inviter,
      'invitee': invitee,
    });

    if (response['success'] != true) {
      throw Exception(response['message'] ?? 'Failed to reject invite');
    }
  }

  /// 获取共享组信息
  static Future<Map<String, dynamic>?> getGroupInfo(String groupId) async {
    try {
      final response = await DatabaseService.get('/shared-groups/$groupId');
      return response;
    } catch (e) {
      debugPrint('Get group info error: $e');
      return null;
    }
  }

  /// 加载虚拟账号数据
  static Future<Map<String, dynamic>> loadVirtualVaultData({
    required String groupId,
    required String virtualPassword,
    required String salt,
  }) async {
    try {
      debugPrint('Loading virtual vault for group: $groupId');
      
      // 1. 派生虚拟账号密钥
      final virtualKey = await deriveVirtualKey(virtualPassword, salt);
      debugPrint('Virtual key derived');
      
      // 2. 从服务器加载虚拟账号的 vault
      final vault = await DatabaseService.getVault(groupId);
      
      if (vault == null) {
        debugPrint('No vault found for group $groupId, returning empty data');
        return {'accounts': [], 'transactions': []};
      }
      
      debugPrint('Vault loaded, decrypting...');
      
      // 3. 解密数据
      final decrypted = await EncryptionService.decrypt(
        {'iv': vault['iv'], 'data': vault['data']},
        virtualKey,
      );
      
      debugPrint('Vault decrypted: ${(decrypted['accounts'] as List).length} accounts, ${(decrypted['transactions'] as List).length} transactions');
      
      return decrypted;
    } catch (e) {
      debugPrint('Load virtual vault error: $e');
      debugPrint('Stack trace: ${StackTrace.current}');
      return {'accounts': [], 'transactions': []};
    }
  }

  /// 保存虚拟账号数据
  static Future<void> saveVirtualVaultData({
    required String groupId,
    required String virtualPassword,
    required String salt,
    required List<Account> accounts,
    required List<Transaction> transactions,
  }) async {
    try {
      debugPrint('Saving virtual vault for group: $groupId');
      debugPrint('Accounts: ${accounts.length}, Transactions: ${transactions.length}');
      
      // 1. 派生虚拟账号密钥
      final virtualKey = await deriveVirtualKey(virtualPassword, salt);
      debugPrint('Virtual key derived');
      
      // 2. 准备数据
      final data = {
        'accounts': accounts.map((a) => a.toJson()).toList(),
        'transactions': transactions.map((t) => t.toJson()).toList(),
      };
      
      debugPrint('Data prepared, encrypting...');
      
      // 3. 加密数据
      final encrypted = await EncryptionService.encrypt(
        data,
        virtualKey,
      );
      
      debugPrint('Data encrypted, saving to server...');
      
      // 4. 保存到服务器
      await DatabaseService.saveVault(groupId, encrypted);
      
      debugPrint('Virtual vault saved successfully');
    } catch (e) {
      debugPrint('Save virtual vault error: $e');
      debugPrint('Stack trace: ${StackTrace.current}');
      rethrow;
    }
  }

  /// 添加新成员到现有共享组
  static Future<void> addMemberToGroup({
    required String groupId,
    required String newMember,
    required String inviter,
    required String inviterKey,
    required String newMemberKey,
    required String virtualPassword,
    required List<Account> newMemberAccounts,
    required List<Transaction> newMemberTransactions,
  }) async {
    try {
      // 1. 用新成员的密钥加密虚拟账号密码
      await encryptVirtualPassword(
        virtualPassword,
        newMemberKey,
      );
      
      // 2. 发送邀请
      await sendInvite(
        inviter: inviter,
        invitee: newMember,
        existingGroupId: groupId,
      );
      
      // 注意：实际的加入操作在新成员接受邀请时完成
    } catch (e) {
      debugPrint('Add member error: $e');
      rethrow;
    }
  }
}
