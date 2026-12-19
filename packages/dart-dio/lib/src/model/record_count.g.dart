// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'record_count.dart';

// **************************************************************************
// CopyWithGenerator
// **************************************************************************

abstract class _$RecordCountCWProxy {
  RecordCount count(int? count);

  RecordCount error(String? error);

  RecordCount errorCode(String? errorCode);

  RecordCount errorMessage(String? errorMessage);

  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `RecordCount(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// RecordCount(...).copyWith(id: 12, name: "My name")
  /// ````
  RecordCount call({
    int? count,
    String? error,
    String? errorCode,
    String? errorMessage,
  });
}

/// Proxy class for `copyWith` functionality. This is a callable class and can be used as follows: `instanceOfRecordCount.copyWith(...)`. Additionally contains functions for specific fields e.g. `instanceOfRecordCount.copyWith.fieldName(...)`
class _$RecordCountCWProxyImpl implements _$RecordCountCWProxy {
  const _$RecordCountCWProxyImpl(this._value);

  final RecordCount _value;

  @override
  RecordCount count(int? count) => this(count: count);

  @override
  RecordCount error(String? error) => this(error: error);

  @override
  RecordCount errorCode(String? errorCode) => this(errorCode: errorCode);

  @override
  RecordCount errorMessage(String? errorMessage) =>
      this(errorMessage: errorMessage);

  @override
  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `RecordCount(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// RecordCount(...).copyWith(id: 12, name: "My name")
  /// ````
  RecordCount call({
    Object? count = const $CopyWithPlaceholder(),
    Object? error = const $CopyWithPlaceholder(),
    Object? errorCode = const $CopyWithPlaceholder(),
    Object? errorMessage = const $CopyWithPlaceholder(),
  }) {
    return RecordCount(
      count: count == const $CopyWithPlaceholder()
          ? _value.count
          // ignore: cast_nullable_to_non_nullable
          : count as int?,
      error: error == const $CopyWithPlaceholder()
          ? _value.error
          // ignore: cast_nullable_to_non_nullable
          : error as String?,
      errorCode: errorCode == const $CopyWithPlaceholder()
          ? _value.errorCode
          // ignore: cast_nullable_to_non_nullable
          : errorCode as String?,
      errorMessage: errorMessage == const $CopyWithPlaceholder()
          ? _value.errorMessage
          // ignore: cast_nullable_to_non_nullable
          : errorMessage as String?,
    );
  }
}

extension $RecordCountCopyWith on RecordCount {
  /// Returns a callable class that can be used as follows: `instanceOfRecordCount.copyWith(...)` or like so:`instanceOfRecordCount.copyWith.fieldName(...)`.
  // ignore: library_private_types_in_public_api
  _$RecordCountCWProxy get copyWith => _$RecordCountCWProxyImpl(this);
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

RecordCount _$RecordCountFromJson(Map<String, dynamic> json) =>
    $checkedCreate('RecordCount', json, ($checkedConvert) {
      final val = RecordCount(
        count: $checkedConvert('count', (v) => (v as num?)?.toInt()),
        error: $checkedConvert('error', (v) => v as String?),
        errorCode: $checkedConvert('errorCode', (v) => v as String?),
        errorMessage: $checkedConvert('errorMessage', (v) => v as String?),
      );
      return val;
    });

Map<String, dynamic> _$RecordCountToJson(RecordCount instance) =>
    <String, dynamic>{
      'count': ?instance.count,
      'error': ?instance.error,
      'errorCode': ?instance.errorCode,
      'errorMessage': ?instance.errorMessage,
    };
