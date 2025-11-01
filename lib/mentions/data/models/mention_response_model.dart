import 'mention_model.dart';
import 'mention_user_model.dart';

// Main response wrapper for all API responses
class MentionResponseModel<T> {
  final bool success;
  final String message;
  final T? data;
  final List<MentionApiError>? errors;
  final MentionMetaData? meta;
  final DateTime timestamp;

  const MentionResponseModel({
    required this.success,
    required this.message,
    this.data,
    this.errors,
    this.meta,
    required this.timestamp,
  });

  // Convert JSON to MentionResponseModel
  factory MentionResponseModel.fromJson(
    Map<String, dynamic> json, {
    T Function(dynamic)? fromJsonT,
  }) {
    return MentionResponseModel(
      success: json['success'] as bool? ?? json['status'] == 'success',
      message: json['message'] as String? ?? json['msg'] as String? ?? '',
      data: _parseData(json['data'], fromJsonT),
      errors: _parseErrors(json['errors']),
      meta: json['meta'] != null
          ? MentionMetaData.fromJson(
              Map<String, dynamic>.from(json['meta'] as Map),
            )
          : null,
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
    );
  }

  // Convert MentionResponseModel to JSON
  Map<String, dynamic> toJson({dynamic Function(T)? toJsonT}) {
    return {
      'success': success,
      'message': message,
      if (data != null) 'data': _convertData(data, toJsonT),
      if (errors != null)
        'errors': errors!.map((error) => error.toJson()).toList(),
      if (meta != null) 'meta': meta!.toJson(),
      'timestamp': timestamp.toIso8601String(),
    };
  }

  // Helper method to parse data based on generic type
  static T? _parseData<T>(dynamic data, T Function(dynamic)? fromJsonT) {
    if (data == null) return null;

    if (fromJsonT != null) {
      return fromJsonT(data);
    }

    // Handle common types without converter
    if (T == List<MentionModel>) {
      return _parseMentionList(data) as T;
    } else if (T == MentionModel) {
      return MentionModel.fromJson(Map<String, dynamic>.from(data as Map)) as T;
    } else if (T == List<MentionUserModel>) {
      return _parseUserList(data) as T;
    } else if (T == MentionUserModel) {
      return MentionUserModel.fromJson(Map<String, dynamic>.from(data as Map))
          as T;
    } else if (T == MentionCountData) {
      return MentionCountData.fromJson(Map<String, dynamic>.from(data as Map))
          as T;
    } else if (T == bool || T == String || T == int) {
      return data as T;
    }

    return null;
  }

  // Helper to convert data back to JSON
  static dynamic _convertData<T>(T? data, dynamic Function(T)? toJsonT) {
    if (data == null) return null;

    if (toJsonT != null) {
      return toJsonT(data);
    }

    // Handle common types without converter
    if (data is List<MentionModel>) {
      return data.map((mention) => mention.toJson()).toList();
    } else if (data is MentionModel) {
      return data.toJson();
    } else if (data is List<MentionUserModel>) {
      return data.map((user) => user.toJson()).toList();
    } else if (data is MentionUserModel) {
      return data.toJson();
    } else if (data is MentionCountData) {
      return data.toJson();
    }

    return data;
  }

  // Parse mention list from data
  static List<MentionModel> _parseMentionList(dynamic data) {
    if (data is List) {
      return data.map((item) {
        return MentionModel.fromJson(Map<String, dynamic>.from(item as Map));
      }).toList();
    }
    return [];
  }

  // Parse user list from data
  static List<MentionUserModel> _parseUserList(dynamic data) {
    if (data is List) {
      return data.map((item) {
        return MentionUserModel.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
      }).toList();
    }
    return [];
  }

  // Parse errors from response
  static List<MentionApiError>? _parseErrors(dynamic errorsData) {
    if (errorsData == null) return null;

    if (errorsData is List) {
      return errorsData.map((error) {
        return MentionApiError.fromJson(
          Map<String, dynamic>.from(error as Map),
        );
      }).toList();
    }

    return null;
  }

  // Success response factory
  factory MentionResponseModel.success({
    required String message,
    required T data,
    MentionMetaData? meta,
  }) {
    return MentionResponseModel(
      success: true,
      message: message,
      data: data,
      meta: meta,
      timestamp: DateTime.now(),
    );
  }

  // Error response factory
  factory MentionResponseModel.error({
    required String message,
    List<MentionApiError>? errors,
  }) {
    return MentionResponseModel(
      success: false,
      message: message,
      errors: errors,
      timestamp: DateTime.now(),
    );
  }

  // Check if response has data
  bool get hasData => data != null;

  // Check if response has errors
  bool get hasErrors => errors != null && errors!.isNotEmpty;

  // Get first error message if any
  String? get firstError {
    if (errors != null && errors!.isNotEmpty) {
      return errors!.first.message;
    }
    return null;
  }

  // Get all error messages
  List<String> get errorMessages {
    if (errors == null) return [];
    return errors!.map((error) => error.message).toList();
  }

  // Throw exception if response is not successful
  void throwIfError() {
    if (!success) {
      throw MentionApiException(
        message: message,
        errors: errors,
        statusCode: meta?.statusCode,
      );
    }
  }

  @override
  String toString() {
    return 'MentionResponseModel(success: $success, message: $message, data: $data, errors: $errors)';
  }
}

// Metadata for pagination and response info
class MentionMetaData {
  final int? page;
  final int? limit;
  final int? total;
  final int? totalPages;
  final int? statusCode;
  final String? requestId;
  final DateTime? serverTime;
  final String? version;
  final Map<String, dynamic>? extra;

  const MentionMetaData({
    this.page,
    this.limit,
    this.total,
    this.totalPages,
    this.statusCode,
    this.requestId,
    this.serverTime,
    this.version,
    this.extra,
  });

  factory MentionMetaData.fromJson(Map<String, dynamic> json) {
    return MentionMetaData(
      page: json['page'] as int?,
      limit: json['limit'] as int? ?? json['perPage'] as int?,
      total: json['total'] as int? ?? json['totalCount'] as int?,
      totalPages: json['totalPages'] as int? ?? json['total_pages'] as int?,
      statusCode: json['statusCode'] as int? ?? json['code'] as int?,
      requestId: json['requestId'] as String? ?? json['request_id'] as String?,
      serverTime: json['serverTime'] != null
          ? DateTime.parse(json['serverTime'] as String)
          : null,
      version: json['version'] as String?,
      extra: json['extra'] != null
          ? Map<String, dynamic>.from(json['extra'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (page != null) 'page': page,
      if (limit != null) 'limit': limit,
      if (total != null) 'total': total,
      if (totalPages != null) 'totalPages': totalPages,
      if (statusCode != null) 'statusCode': statusCode,
      if (requestId != null) 'requestId': requestId,
      if (serverTime != null) 'serverTime': serverTime!.toIso8601String(),
      if (version != null) 'version': version,
      if (extra != null) 'extra': extra,
    };
  }

  bool get hasNextPage =>
      page != null && totalPages != null && page! < totalPages!;
  bool get hasPreviousPage => page != null && page! > 1;
  int get currentCount => (page ?? 1) * (limit ?? 20);
  int get remainingCount => (total ?? 0) - currentCount;

  MentionMetaData copyWith({
    int? page,
    int? limit,
    int? total,
    int? totalPages,
    int? statusCode,
    String? requestId,
    DateTime? serverTime,
    String? version,
    Map<String, dynamic>? extra,
  }) {
    return MentionMetaData(
      page: page ?? this.page,
      limit: limit ?? this.limit,
      total: total ?? this.total,
      totalPages: totalPages ?? this.totalPages,
      statusCode: statusCode ?? this.statusCode,
      requestId: requestId ?? this.requestId,
      serverTime: serverTime ?? this.serverTime,
      version: version ?? this.version,
      extra: extra ?? this.extra,
    );
  }

  @override
  String toString() {
    return 'MentionMetaData(page: $page, limit: $limit, total: $total, hasNext: $hasNextPage)';
  }
}

// API Error model
class MentionApiError {
  final String code;
  final String message;
  final String? field;
  final String? details;
  final Map<String, dynamic>? metadata;

  const MentionApiError({
    required this.code,
    required this.message,
    this.field,
    this.details,
    this.metadata,
  });

  factory MentionApiError.fromJson(Map<String, dynamic> json) {
    return MentionApiError(
      code:
          json['code'] as String? ??
          json['errorCode'] as String? ??
          'UNKNOWN_ERROR',
      message:
          json['message'] as String? ??
          json['error'] as String? ??
          'Unknown error occurred',
      field: json['field'] as String? ?? json['param'] as String?,
      details: json['details'] as String? ?? json['description'] as String?,
      metadata: json['metadata'] != null
          ? Map<String, dynamic>.from(json['metadata'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'code': code,
      'message': message,
      if (field != null) 'field': field,
      if (details != null) 'details': details,
      if (metadata != null) 'metadata': metadata,
    };
  }

  bool get isFieldError => field != null;
  bool get isAuthenticationError =>
      code.contains('AUTH') || code.contains('TOKEN');
  bool get isPermissionError =>
      code.contains('PERMISSION') || code.contains('ACCESS');

  @override
  String toString() {
    return 'MentionApiError(code: $code, message: $message, field: $field)';
  }
}

// Specialized response models for common endpoints

// Response for mentions list
class MentionListResponse {
  final List<MentionModel> mentions;
  final MentionMetaData meta;

  const MentionListResponse({required this.mentions, required this.meta});

  factory MentionListResponse.fromResponse(
    MentionResponseModel<List<MentionModel>> response,
  ) {
    return MentionListResponse(
      mentions: response.data ?? [],
      meta: response.meta ?? const MentionMetaData(),
    );
  }

  int get totalCount => meta.total ?? mentions.length;
  bool get hasMore => meta.hasNextPage;
  int get currentPage => meta.page ?? 1;
}

// Response for user search
class UserSearchResponse {
  final List<MentionUserModel> users;
  final MentionMetaData meta;

  const UserSearchResponse({required this.users, required this.meta});

  factory UserSearchResponse.fromResponse(
    MentionResponseModel<List<MentionUserModel>> response,
  ) {
    return UserSearchResponse(
      users: response.data ?? [],
      meta: response.meta ?? const MentionMetaData(),
    );
  }
}

// Response for mention counts
class MentionCountData {
  final int total;
  final int unread;
  final int urgent;
  final Map<String, int>? byType;
  final Map<String, int>? byChannel;

  const MentionCountData({
    required this.total,
    required this.unread,
    required this.urgent,
    this.byType,
    this.byChannel,
  });

  factory MentionCountData.fromJson(Map<String, dynamic> json) {
    return MentionCountData(
      total: json['total'] as int? ?? 0,
      unread: json['unread'] as int? ?? json['unreadCount'] as int? ?? 0,
      urgent: json['urgent'] as int? ?? json['urgentCount'] as int? ?? 0,
      byType: json['byType'] != null
          ? Map<String, int>.from(json['byType'] as Map)
          : null,
      byChannel: json['byChannel'] != null
          ? Map<String, int>.from(json['byChannel'] as Map)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total': total,
      'unread': unread,
      'urgent': urgent,
      if (byType != null) 'byType': byType,
      if (byChannel != null) 'byChannel': byChannel,
    };
  }

  int get readCount => total - unread;
  double get readPercentage => total > 0 ? (readCount / total) * 100 : 0;
  bool get hasUnread => unread > 0;
  bool get hasUrgent => urgent > 0;

  MentionCountData copyWith({
    int? total,
    int? unread,
    int? urgent,
    Map<String, int>? byType,
    Map<String, int>? byChannel,
  }) {
    return MentionCountData(
      total: total ?? this.total,
      unread: unread ?? this.unread,
      urgent: urgent ?? this.urgent,
      byType: byType ?? this.byType,
      byChannel: byChannel ?? this.byChannel,
    );
  }

  @override
  String toString() {
    return 'MentionCountData(total: $total, unread: $unread, urgent: $urgent)';
  }
}

// Response for batch operations
class BatchOperationResult {
  final int successCount;
  final int failureCount;
  final List<String>? successfulIds;
  final List<BatchOperationError>? errors;

  const BatchOperationResult({
    required this.successCount,
    required this.failureCount,
    this.successfulIds,
    this.errors,
  });

  factory BatchOperationResult.fromJson(Map<String, dynamic> json) {
    return BatchOperationResult(
      successCount:
          json['successCount'] as int? ?? json['successful'] as int? ?? 0,
      failureCount: json['failureCount'] as int? ?? json['failed'] as int? ?? 0,
      successfulIds: json['successfulIds'] != null
          ? List<String>.from(json['successfulIds'] as List<dynamic>)
          : null,
      errors: json['errors'] != null
          ? List<BatchOperationError>.from(
              (json['errors'] as List<dynamic>).map(
                (e) => BatchOperationError.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              ),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'successCount': successCount,
      'failureCount': failureCount,
      if (successfulIds != null) 'successfulIds': successfulIds,
      if (errors != null) 'errors': errors!.map((e) => e.toJson()).toList(),
    };
  }

  int get totalOperations => successCount + failureCount;
  double get successRate =>
      totalOperations > 0 ? (successCount / totalOperations) * 100 : 0;
  bool get isCompleteSuccess => failureCount == 0;
  bool get hasFailures => failureCount > 0;
}

class BatchOperationError {
  final String id;
  final String code;
  final String message;

  const BatchOperationError({
    required this.id,
    required this.code,
    required this.message,
  });

  factory BatchOperationError.fromJson(Map<String, dynamic> json) {
    return BatchOperationError(
      id: json['id'] as String,
      code: json['code'] as String? ?? 'BATCH_ERROR',
      message: json['message'] as String? ?? 'Batch operation failed',
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'code': code, 'message': message};
  }
}

// Custom exception for API errors
class MentionApiException implements Exception {
  final String message;
  final List<MentionApiError>? errors;
  final int? statusCode;
  final DateTime timestamp;

  MentionApiException({
    required this.message,
    this.errors,
    this.statusCode,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() {
    return 'MentionApiException: $message (status: $statusCode)';
  }

  String get detailedMessage {
    final buffer = StringBuffer(message);
    if (errors != null && errors!.isNotEmpty) {
      buffer.write(' - ${errors!.map((e) => e.message).join(', ')}');
    }
    return buffer.toString();
  }
}

// Common response type definitions for easier usage
typedef MentionsResponse = MentionResponseModel<List<MentionModel>>;
typedef MentionSingleResponse = MentionResponseModel<MentionModel>;
typedef UserSearchListResponse = MentionResponseModel<List<MentionUserModel>>;
typedef CountResponse = MentionResponseModel<MentionCountData>;
typedef BatchResponse = MentionResponseModel<BatchOperationResult>;
typedef SimpleResponse = MentionResponseModel<Map<String, dynamic>>;
