// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'collection_info.dart';

// **************************************************************************
// CopyWithGenerator
// **************************************************************************

abstract class _$CollectionInfoCWProxy {
  CollectionInfo name(String name);

  CollectionInfo count(Object? count);

  CollectionInfo hidden(Object? hidden);

  CollectionInfo resolveList(List<String>? resolveList);

  CollectionInfo indexes(List<List<String>>? indexes);

  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `CollectionInfo(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// CollectionInfo(...).copyWith(id: 12, name: "My name")
  /// ````
  CollectionInfo call({
    String name,
    Object? count,
    Object? hidden,
    List<String>? resolveList,
    List<List<String>>? indexes,
  });
}

/// Proxy class for `copyWith` functionality. This is a callable class and can be used as follows: `instanceOfCollectionInfo.copyWith(...)`. Additionally contains functions for specific fields e.g. `instanceOfCollectionInfo.copyWith.fieldName(...)`
class _$CollectionInfoCWProxyImpl implements _$CollectionInfoCWProxy {
  const _$CollectionInfoCWProxyImpl(this._value);

  final CollectionInfo _value;

  @override
  CollectionInfo name(String name) => this(name: name);

  @override
  CollectionInfo count(Object? count) => this(count: count);

  @override
  CollectionInfo hidden(Object? hidden) => this(hidden: hidden);

  @override
  CollectionInfo resolveList(List<String>? resolveList) =>
      this(resolveList: resolveList);

  @override
  CollectionInfo indexes(List<List<String>>? indexes) => this(indexes: indexes);

  @override
  /// This function **does support** nullification of nullable fields. All `null` values passed to `non-nullable` fields will be ignored. You can also use `CollectionInfo(...).copyWith.fieldName(...)` to override fields one at a time with nullification support.
  ///
  /// Usage
  /// ```dart
  /// CollectionInfo(...).copyWith(id: 12, name: "My name")
  /// ````
  CollectionInfo call({
    Object? name = const $CopyWithPlaceholder(),
    Object? count = const $CopyWithPlaceholder(),
    Object? hidden = const $CopyWithPlaceholder(),
    Object? resolveList = const $CopyWithPlaceholder(),
    Object? indexes = const $CopyWithPlaceholder(),
  }) {
    return CollectionInfo(
      name: name == const $CopyWithPlaceholder()
          ? _value.name
          // ignore: cast_nullable_to_non_nullable
          : name as String,
      count: count == const $CopyWithPlaceholder()
          ? _value.count
          // ignore: cast_nullable_to_non_nullable
          : count as Object?,
      hidden: hidden == const $CopyWithPlaceholder()
          ? _value.hidden
          // ignore: cast_nullable_to_non_nullable
          : hidden as Object?,
      resolveList: resolveList == const $CopyWithPlaceholder()
          ? _value.resolveList
          // ignore: cast_nullable_to_non_nullable
          : resolveList as List<String>?,
      indexes: indexes == const $CopyWithPlaceholder()
          ? _value.indexes
          // ignore: cast_nullable_to_non_nullable
          : indexes as List<List<String>>?,
    );
  }
}

extension $CollectionInfoCopyWith on CollectionInfo {
  /// Returns a callable class that can be used as follows: `instanceOfCollectionInfo.copyWith(...)` or like so:`instanceOfCollectionInfo.copyWith.fieldName(...)`.
  // ignore: library_private_types_in_public_api
  _$CollectionInfoCWProxy get copyWith => _$CollectionInfoCWProxyImpl(this);
}

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CollectionInfo _$CollectionInfoFromJson(Map<String, dynamic> json) =>
    $checkedCreate('CollectionInfo', json, ($checkedConvert) {
      $checkKeys(json, requiredKeys: const ['name']);
      final val = CollectionInfo(
        name: $checkedConvert('name', (v) => v as String),
        count: $checkedConvert('count', (v) => v),
        hidden: $checkedConvert('hidden', (v) => v),
        resolveList: $checkedConvert(
          'resolve_list',
          (v) => (v as List<dynamic>?)?.map((e) => e as String).toList(),
        ),
        indexes: $checkedConvert(
          'indexes',
          (v) => (v as List<dynamic>?)
              ?.map(
                (e) => (e as List<dynamic>).map((e) => e as String).toList(),
              )
              .toList(),
        ),
      );
      return val;
    }, fieldKeyMap: const {'resolveList': 'resolve_list'});

Map<String, dynamic> _$CollectionInfoToJson(CollectionInfo instance) =>
    <String, dynamic>{
      'name': instance.name,
      'count': ?instance.count,
      'hidden': ?instance.hidden,
      'resolve_list': ?instance.resolveList,
      'indexes': ?instance.indexes,
    };
