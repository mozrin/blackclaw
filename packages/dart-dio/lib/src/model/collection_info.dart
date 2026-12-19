//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'collection_info.g.dart';


@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class CollectionInfo {
  /// Returns a new [CollectionInfo] instance.
  CollectionInfo({

    required  this.name,

     this.count,

     this.hidden,

     this.resolveList,

     this.indexes,
  });

  @JsonKey(

    name: r'name',
    required: true,
    includeIfNull: false,
  )


  final String name;



  @JsonKey(

    name: r'count',
    required: false,
    includeIfNull: false,
  )


  final Object? count;



  @JsonKey(

    name: r'hidden',
    required: false,
    includeIfNull: false,
  )


  final Object? hidden;



  @JsonKey(

    name: r'resolve_list',
    required: false,
    includeIfNull: false,
  )


  final List<String>? resolveList;



  @JsonKey(

    name: r'indexes',
    required: false,
    includeIfNull: false,
  )


  final List<List<String>>? indexes;





    @override
    bool operator ==(Object other) => identical(this, other) || other is CollectionInfo &&
      other.name == name &&
      other.count == count &&
      other.hidden == hidden &&
      other.resolveList == resolveList &&
      other.indexes == indexes;

    @override
    int get hashCode =>
        name.hashCode +
        (count == null ? 0 : count.hashCode) +
        (hidden == null ? 0 : hidden.hashCode) +
        resolveList.hashCode +
        indexes.hashCode;

  factory CollectionInfo.fromJson(Map<String, dynamic> json) => _$CollectionInfoFromJson(json);

  Map<String, dynamic> toJson() => _$CollectionInfoToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }

}
