//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

// ignore_for_file: unused_element
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';

part 'record_count.g.dart';


@CopyWith()
@JsonSerializable(
  checked: true,
  createToJson: true,
  disallowUnrecognizedKeys: false,
  explicitToJson: true,
)
class RecordCount {
  /// Returns a new [RecordCount] instance.
  RecordCount({

     this.count,

     this.error,

     this.errorCode,

     this.errorMessage,
  });

      /// Match count, or a negative sentinel when Census cannot provide a count.
  @JsonKey(

    name: r'count',
    required: false,
    includeIfNull: false,
  )


  final int? count;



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
    bool operator ==(Object other) => identical(this, other) || other is RecordCount &&
      other.count == count &&
      other.error == error &&
      other.errorCode == errorCode &&
      other.errorMessage == errorMessage;

    @override
    int get hashCode =>
        count.hashCode +
        error.hashCode +
        errorCode.hashCode +
        errorMessage.hashCode;

  factory RecordCount.fromJson(Map<String, dynamic> json) => _$RecordCountFromJson(json);

  Map<String, dynamic> toJson() => _$RecordCountToJson(this);

  @override
  String toString() {
    return toJson().toString();
  }

}
