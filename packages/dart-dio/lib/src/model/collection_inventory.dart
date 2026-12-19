//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:blackclaw_census/src/model/collection_info.dart';
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'collection_inventory.g.dart';


@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class CollectionInventory {
  /// Returns a new [CollectionInventory] instance.
  CollectionInventory({

     this.datatypeList,

     this.returned,

     this.error,

     this.errorCode,

     this.errorMessage,
  });

  @JsonKey(

    name: r'datatype_list',
    required: false,
    includeIfNull: false,
  )


  final List<CollectionInfo>? datatypeList;



  @JsonKey(

    name: r'returned',
    required: false,
    includeIfNull: false,
  )


  final int? returned;



  @JsonKey(

    name: r'error',
    required: false,
    includeIfNull: false,
  )


  final String? error;



  @JsonKey(

    name: r'errorCode',
    required: false,
    includeIfNull: false,
  )


  final String? errorCode;



  @JsonKey(

    name: r'errorMessage',
    required: false,
    includeIfNull: false,
  )


  final String? errorMessage;





    @override
    bool operator ==(Object other) => identical(this, other) || other is CollectionInventory &&
      other.datatypeList == datatypeList &&
      other.returned == returned &&
      other.error == error &&
      other.errorCode == errorCode &&
      other.errorMessage == errorMessage;

    @override
    int get hashCode =>
        datatypeList.hashCode +
        returned.hashCode +
        error.hashCode +
        errorCode.hashCode +
        errorMessage.hashCode;

  factory CollectionInventory.fromJson(Map<String, dynamic> json) => _$CollectionInventoryFromJson(json);

  Map<String, dynamic> toJson() => _$CollectionInventoryToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }

}
