// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'collection_inventory.dart';

// **************************************************************************
// CopyWithGenerator
// **************************************************************************

abstract class _$CollectionInventoryCWProxy {
  CollectionInventory datatypeList(List<CollectionInfo>? datatypeList);

  CollectionInventory returned(int? returned);

  CollectionInventory error(String? error);

  CollectionInventory errorCode(String? errorCode);

  CollectionInventory errorMessage(String? errorMessage);

  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `CollectionInventory(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// CollectionInventory(...).copyWith(id: 12, name: "My name")
  /// ````
  CollectionInventory call({
    List<CollectionInfo>? datatypeList,
    int? returned,
    String? error,
    String? errorCode,
    String? errorMessage,
  });
}

/// Proxy class for `copyWith` functionality. This is a callable class and can be used as follows: `instanceOfCollectionInventory.copyWith(...)`. Additionally contains functions for specific fields e.g. `instanceOfCollectionInventory.copyWith.fieldName(...)`
class _$CollectionInventoryCWProxyImpl implements _$CollectionInventoryCWProxy {
  const _$CollectionInventoryCWProxyImpl(this._value);

  final CollectionInventory _value;

  @override
  CollectionInventory datatypeList(List<CollectionInfo>? datatypeList) =>
      this(datatypeList: datatypeList);

  @override
  CollectionInventory returned(int? returned) => this(returned: returned);

  @override
  CollectionInventory error(String? error) => this(error: error);

  @override
  CollectionInventory errorCode(String? errorCode) =>
      this(errorCode: errorCode);

  @override
  CollectionInventory errorMessage(String? errorMessage) =>
      this(errorMessage: errorMessage);

  @override
  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `CollectionInventory(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// CollectionInventory(...).copyWith(id: 12, name: "My name")
  /// ````
  CollectionInventory call({
    Object? datatypeList = const $CopyWithPlaceholder(),
    Object? returned = const $CopyWithPlaceholder(),
    Object? error = const $CopyWithPlaceholder(),
    Object? errorCode = const $CopyWithPlaceholder(),
    Object? errorMessage = const $CopyWithPlaceholder(),
  }) {
    return CollectionInventory(
      datatypeList: datatypeList == const $CopyWithPlaceholder()
          ? _value.datatypeList
          // ignore: cast_nullable_to_non_nullable
          : datatypeList as List<CollectionInfo>?,
      returned: returned == const $CopyWithPlaceholder()
          ? _value.returned
          // ignore: cast_nullable_to_non_nullable
          : returned as int?,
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

extension $CollectionInventoryCopyWith on CollectionInventory {
  /// Returns a callable class that can be used as follows: `instanceOfCollectionInventory.copyWith(...)` or like so:`instanceOfCollectionInventory.copyWith.fieldName(...)`.
  // ignore: library_private_types_in_public_api
  _$CollectionInventoryCWProxy get copyWith =>
      _$CollectionInventoryCWProxyImpl(this);
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CollectionInventory _$CollectionInventoryFromJson(Map<String, dynamic> json) =>
    $checkedCreate('CollectionInventory', json, ($checkedConvert) {
      final val = CollectionInventory(
        datatypeList: $checkedConvert(
          'datatype_list',
          (v) => (v as List<dynamic>?)
              ?.map((e) => CollectionInfo.fromJson(e as Map<String, dynamic>))
              .toList(),
        ),
        returned: $checkedConvert('returned', (v) => (v as num?)?.toInt()),
        error: $checkedConvert('error', (v) => v as String?),
        errorCode: $checkedConvert('errorCode', (v) => v as String?),
        errorMessage: $checkedConvert('errorMessage', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'datatypeList': 'datatype_list'});

Map<String, dynamic> _$CollectionInventoryToJson(
  CollectionInventory instance,
) => <String, dynamic>{
  'datatype_list': ?instance.datatypeList?.map((e) => e.toJson()).toList(),
  'returned': ?instance.returned,
  'error': ?instance.error,
  'errorCode': ?instance.errorCode,
  'errorMessage': ?instance.errorMessage,
};
