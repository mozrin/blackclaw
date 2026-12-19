//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

import 'dart:async';

// ignore: unused_import
import 'dart:convert';
import 'package:blackclaw_census/src/deserialize.dart';
import 'package:dio/dio.dart';

import 'package:blackclaw_census/src/model/collection_inventory.dart';
import 'package:blackclaw_census/src/model/record_count.dart';

class CensusApi {

  final Dio _dio;

  const CensusApi(this._dio);

  /// Count records matching a query
  /// Count availability depends on the collection.
  ///
  /// Parameters:
  /// * [serviceId] - Daybreak service ID without the s: prefix. Use example for casual testing.
  /// * [namespace] - EverQuest II uses eq2. PlanetSide 2 uses ps2:v2 (PC), ps2ps4us:v2 (US PlayStation), or ps2ps4eu:v2 (EU PlayStation). DC Universe Online uses dcuo:v1. Magic: The Gathering Online uses mtgo:v1. The unversioned aliases follow Daybreak's current default version.
  /// * [collection] - A collection name returned by listCollections for this namespace.
  /// * [filters] - Collection-specific field names and string values, serialized as individual query parameters.
  /// * [cancelToken] - A [CancelToken] that can be used to cancel the operation
  /// * [headers] - Can be used to add additional headers to the request
  /// * [extras] - Can be used to add flags to the request
  /// * [validateStatus] - A [ValidateStatus] callback that can be used to determine request success based on the HTTP status of the response
  /// * [onSendProgress] - A [ProgressCallback] that can be used to get the send progress
  /// * [onReceiveProgress] - A [ProgressCallback] that can be used to get the receive progress
  ///
  /// Returns a [Future] containing a [Response] with a [RecordCount] as data
  /// Throws [DioException] if API call or serialization fails
  Future<Response<RecordCount>> countRecords({
    required String serviceId,
    required String namespace,
    required String collection,
    Map<String, String>? filters,
    CancelToken? cancelToken,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? extra,
    ValidateStatus? validateStatus,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    final _path = r'/s:{serviceId}/count/{namespace}/{collection}/'.replaceAll('{' r'serviceId' '}', Uri.encodeComponent(serviceId)).replaceAll('{' r'namespace' '}', Uri.encodeComponent(namespace)).replaceAll('{' r'collection' '}', Uri.encodeComponent(collection));
    final _options = Options(
      method: r'GET',
      headers: <String, dynamic>{
        ...?headers,
      },
      extra: <String, dynamic>{
        'secure': <Map<String, String>>[],
        ...?extra,
      },
      validateStatus: validateStatus,
    );

    final _queryParameters = <String, dynamic>{
      ...?filters,
    };

    final _response = await _dio.request<Object>(
      _path,
      options: _options,
      queryParameters: _queryParameters,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );

    RecordCount? _responseData;

    try {
final rawData = _response.data;
_responseData = rawData == null ? null : deserialize<RecordCount, RecordCount>(rawData, 'RecordCount', growable: true);

    } catch (error, stackTrace) {
      throw DioException(
        requestOptions: _response.requestOptions,
        response: _response,
        type: DioExceptionType.unknown,
        error: error,
        stackTrace: stackTrace,
      );
    }

    return Response<RecordCount>(
      data: _responseData,
      headers: _response.headers,
      isRedirect: _response.isRedirect,
      requestOptions: _response.requestOptions,
      redirects: _response.redirects,
      statusCode: _response.statusCode,
      statusMessage: _response.statusMessage,
      extra: _response.extra,
    );
  }

  /// Get matching records from a collection
  /// Read the results from the collection-specific list, such as achievement_list. Census can return an error message in an HTTP 200 response.
  ///
  /// Parameters:
  /// * [serviceId] - Daybreak service ID without the s: prefix. Use example for casual testing.
  /// * [namespace] - EverQuest II uses eq2. PlanetSide 2 uses ps2:v2 (PC), ps2ps4us:v2 (US PlayStation), or ps2ps4eu:v2 (EU PlayStation). DC Universe Online uses dcuo:v1. Magic: The Gathering Online uses mtgo:v1. The unversioned aliases follow Daybreak's current default version.
  /// * [collection] - A collection name returned by listCollections for this namespace.
  /// * [filters] - Collection-specific field names and string values, serialized as individual query parameters.
  /// * [cColonLimit] - Maximum number of records to return.
  /// * [cColonStart] - Zero-based offset into the matching records.
  /// * [cColonShow] - Comma-separated fields to include in the response.
  /// * [cColonSort] - Comma-separated field and direction pairs using 1 for ascending and -1 for descending.
  /// * [cColonLang] - Language code for localized fields where the product supports it.
  /// * [cancelToken] - A [CancelToken] that can be used to cancel the operation
  /// * [headers] - Can be used to add additional headers to the request
  /// * [extras] - Can be used to add flags to the request
  /// * [validateStatus] - A [ValidateStatus] callback that can be used to determine request success based on the HTTP status of the response
  /// * [onSendProgress] - A [ProgressCallback] that can be used to get the send progress
  /// * [onReceiveProgress] - A [ProgressCallback] that can be used to get the receive progress
  ///
  /// Returns a [Future] containing a [Response] with a [Map<String, Object?>] as data
  /// Throws [DioException] if API call or serialization fails
  Future<Response<Map<String, Object?>>> getRecords({
    required String serviceId,
    required String namespace,
    required String collection,
    Map<String, String>? filters,
    int? cColonLimit,
    int? cColonStart,
    String? cColonShow,
    String? cColonSort,
    String? cColonLang,
    CancelToken? cancelToken,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? extra,
    ValidateStatus? validateStatus,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    final _path = r'/s:{serviceId}/get/{namespace}/{collection}/'.replaceAll('{' r'serviceId' '}', Uri.encodeComponent(serviceId)).replaceAll('{' r'namespace' '}', Uri.encodeComponent(namespace)).replaceAll('{' r'collection' '}', Uri.encodeComponent(collection));
    final _options = Options(
      method: r'GET',
      headers: <String, dynamic>{
        ...?headers,
      },
      extra: <String, dynamic>{
        'secure': <Map<String, String>>[],
        ...?extra,
      },
      validateStatus: validateStatus,
    );

    final _queryParameters = <String, dynamic>{
      ...?filters,
      if (cColonLimit != null) r'c:limit': cColonLimit,
      if (cColonStart != null) r'c:start': cColonStart,
      if (cColonShow != null) r'c:show': cColonShow,
      if (cColonSort != null) r'c:sort': cColonSort,
      if (cColonLang != null) r'c:lang': cColonLang,
    };

    final _response = await _dio.request<Object>(
      _path,
      options: _options,
      queryParameters: _queryParameters,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );

    Map<String, Object?>? _responseData;

    try {
final rawData = _response.data;
_responseData = rawData == null ? null : Map<String, Object?>.from(rawData as Map);

    } catch (error, stackTrace) {
      throw DioException(
        requestOptions: _response.requestOptions,
        response: _response,
        type: DioExceptionType.unknown,
        error: error,
        stackTrace: stackTrace,
      );
    }

    return Response<Map<String, Object?>>(
      data: _responseData,
      headers: _response.headers,
      isRedirect: _response.isRedirect,
      requestOptions: _response.requestOptions,
      redirects: _response.redirects,
      statusCode: _response.statusCode,
      statusMessage: _response.statusMessage,
      extra: _response.extra,
    );
  }

  /// Discover available collections
  ///
  ///
  /// Parameters:
  /// * [serviceId] - Daybreak service ID without the s: prefix. Use example for casual testing.
  /// * [namespace] - EverQuest II uses eq2. PlanetSide 2 uses ps2:v2 (PC), ps2ps4us:v2 (US PlayStation), or ps2ps4eu:v2 (EU PlayStation). DC Universe Online uses dcuo:v1. Magic: The Gathering Online uses mtgo:v1. The unversioned aliases follow Daybreak's current default version.
  /// * [cancelToken] - A [CancelToken] that can be used to cancel the operation
  /// * [headers] - Can be used to add additional headers to the request
  /// * [extras] - Can be used to add flags to the request
  /// * [validateStatus] - A [ValidateStatus] callback that can be used to determine request success based on the HTTP status of the response
  /// * [onSendProgress] - A [ProgressCallback] that can be used to get the send progress
  /// * [onReceiveProgress] - A [ProgressCallback] that can be used to get the receive progress
  ///
  /// Returns a [Future] containing a [Response] with a [CollectionInventory] as data
  /// Throws [DioException] if API call or serialization fails
  Future<Response<CollectionInventory>> listCollections({
    required String serviceId,
    required String namespace,
    CancelToken? cancelToken,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? extra,
    ValidateStatus? validateStatus,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    final _path = r'/s:{serviceId}/get/{namespace}/'.replaceAll('{' r'serviceId' '}', Uri.encodeComponent(serviceId)).replaceAll('{' r'namespace' '}', Uri.encodeComponent(namespace));
    final _options = Options(
      method: r'GET',
      headers: <String, dynamic>{
        ...?headers,
      },
      extra: <String, dynamic>{
        'secure': <Map<String, String>>[],
        ...?extra,
      },
      validateStatus: validateStatus,
    );

    final _response = await _dio.request<Object>(
      _path,
      options: _options,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );

    CollectionInventory? _responseData;

    try {
final rawData = _response.data;
_responseData = rawData == null ? null : deserialize<CollectionInventory, CollectionInventory>(rawData, 'CollectionInventory', growable: true);

    } catch (error, stackTrace) {
      throw DioException(
        requestOptions: _response.requestOptions,
        response: _response,
        type: DioExceptionType.unknown,
        error: error,
        stackTrace: stackTrace,
      );
    }

    return Response<CollectionInventory>(
      data: _responseData,
      headers: _response.headers,
      isRedirect: _response.isRedirect,
      requestOptions: _response.requestOptions,
      redirects: _response.redirects,
      statusCode: _response.statusCode,
      statusMessage: _response.statusMessage,
      extra: _response.extra,
    );
  }

}
