//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//

import 'dart:async';

// ignore: unused_import
import 'dart:convert';
import 'package:blackclaw_census/src/deserialize.dart';
import 'package:dio/dio.dart';


class CensusXMLApi {

  final Dio _dio;

  const CensusXMLApi(this._dio);

  /// Discover collections as XML
  ///
  ///
  /// Parameters:
  /// * [serviceId] - Daybreak service ID without the s: prefix. Use example for casual testing.
  /// * [namespace] - Product and optional platform or version accepted by Daybreak Census.
  /// * [cancelToken] - A [CancelToken] that can be used to cancel the operation
  /// * [headers] - Can be used to add additional headers to the request
  /// * [extras] - Can be used to add flags to the request
  /// * [validateStatus] - A [ValidateStatus] callback that can be used to determine request success based on the HTTP status of the response
  /// * [onSendProgress] - A [ProgressCallback] that can be used to get the send progress
  /// * [onReceiveProgress] - A [ProgressCallback] that can be used to get the receive progress
  ///
  /// Returns a [Future] containing a [Response] with a [String] as data
  /// Throws [DioException] if API call or serialization fails
  Future<Response<String>> discoverCollectionsXml({
    required String serviceId,
    required String namespace,
    CancelToken? cancelToken,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? extra,
    ValidateStatus? validateStatus,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    final _path = r'/s:{serviceId}/xml/get/{namespace}/'.replaceAll('{' r'serviceId' '}', Uri.encodeComponent(serviceId)).replaceAll('{' r'namespace' '}', Uri.encodeComponent(namespace));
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

    String? _responseData;

    try {
final rawData = _response.data;
_responseData = rawData == null ? null : deserialize<String, String>(rawData, 'String', growable: true);

    } catch (error, stackTrace) {
      throw DioException(
        requestOptions: _response.requestOptions,
        response: _response,
        type: DioExceptionType.unknown,
        error: error,
        stackTrace: stackTrace,
      );
    }

    return Response<String>(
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

  /// Read a record as XML by its upstream identifier
  ///
  ///
  /// Parameters:
  /// * [serviceId] - Daybreak service ID without the s: prefix. Use example for casual testing.
  /// * [namespace] - Product and optional platform or version accepted by Daybreak Census.
  /// * [collection] - A collection name returned by listCollections for this namespace.
  /// * [identifier] - Opaque Census identifier. Some collections require an indexed filter instead.
  /// * [query] - Send each entry as a separate query parameter. Use collection field names for filters and Census command names such as c:start, c:limit, c:show, c:hide, c:sort, c:lang, c:join, c:resolve or c:tree for commands. Support varies by collection. Leave projections out to receive the record Census normally returns. Some filters use repeated keys, such as level=]10&level=[50. This exploded map describes the single value form. Clients that accept ordered pairs can send repeated keys verbatim on the same operation.
  /// * [cancelToken] - A [CancelToken] that can be used to cancel the operation
  /// * [headers] - Can be used to add additional headers to the request
  /// * [extras] - Can be used to add flags to the request
  /// * [validateStatus] - A [ValidateStatus] callback that can be used to determine request success based on the HTTP status of the response
  /// * [onSendProgress] - A [ProgressCallback] that can be used to get the send progress
  /// * [onReceiveProgress] - A [ProgressCallback] that can be used to get the receive progress
  ///
  /// Returns a [Future] containing a [Response] with a [String] as data
  /// Throws [DioException] if API call or serialization fails
  Future<Response<String>> lookupRecordXml({
    required String serviceId,
    required String namespace,
    required String collection,
    required String identifier,
    Map<String, String>? query,
    CancelToken? cancelToken,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? extra,
    ValidateStatus? validateStatus,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    final _path = r'/s:{serviceId}/xml/get/{namespace}/{collection}/{identifier}'.replaceAll('{' r'serviceId' '}', Uri.encodeComponent(serviceId)).replaceAll('{' r'namespace' '}', Uri.encodeComponent(namespace)).replaceAll('{' r'collection' '}', Uri.encodeComponent(collection)).replaceAll('{' r'identifier' '}', Uri.encodeComponent(identifier));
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
      ...?query,
    };

    final _response = await _dio.request<Object>(
      _path,
      options: _options,
      queryParameters: _queryParameters,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );

    String? _responseData;

    try {
final rawData = _response.data;
_responseData = rawData == null ? null : deserialize<String, String>(rawData, 'String', growable: true);

    } catch (error, stackTrace) {
      throw DioException(
        requestOptions: _response.requestOptions,
        response: _response,
        type: DioExceptionType.unknown,
        error: error,
        stackTrace: stackTrace,
      );
    }

    return Response<String>(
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

  /// Query or count records using XML
  ///
  ///
  /// Parameters:
  /// * [serviceId] - Daybreak service ID without the s: prefix. Use example for casual testing.
  /// * [namespace] - Product and optional platform or version accepted by Daybreak Census.
  /// * [collection] - A collection name returned by listCollections for this namespace.
  /// * [verb]
  /// * [query] - Send each entry as a separate query parameter. Use collection field names for filters and Census command names such as c:start, c:limit, c:show, c:hide, c:sort, c:lang, c:join, c:resolve or c:tree for commands. Support varies by collection. Leave projections out to receive the record Census normally returns. Some filters use repeated keys, such as level=]10&level=[50. This exploded map describes the single value form. Clients that accept ordered pairs can send repeated keys verbatim on the same operation.
  /// * [cancelToken] - A [CancelToken] that can be used to cancel the operation
  /// * [headers] - Can be used to add additional headers to the request
  /// * [extras] - Can be used to add flags to the request
  /// * [validateStatus] - A [ValidateStatus] callback that can be used to determine request success based on the HTTP status of the response
  /// * [onSendProgress] - A [ProgressCallback] that can be used to get the send progress
  /// * [onReceiveProgress] - A [ProgressCallback] that can be used to get the receive progress
  ///
  /// Returns a [Future] containing a [Response] with a [String] as data
  /// Throws [DioException] if API call or serialization fails
  Future<Response<String>> readCollectionXml({
    required String serviceId,
    required String namespace,
    required String collection,
    required String verb,
    Map<String, String>? query,
    CancelToken? cancelToken,
    Map<String, dynamic>? headers,
    Map<String, dynamic>? extra,
    ValidateStatus? validateStatus,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    final _path = r'/s:{serviceId}/xml/{verb}/{namespace}/{collection}/'.replaceAll('{' r'serviceId' '}', Uri.encodeComponent(serviceId)).replaceAll('{' r'namespace' '}', Uri.encodeComponent(namespace)).replaceAll('{' r'collection' '}', Uri.encodeComponent(collection)).replaceAll('{' r'verb' '}', verb.toString());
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
      ...?query,
    };

    final _response = await _dio.request<Object>(
      _path,
      options: _options,
      queryParameters: _queryParameters,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );

    String? _responseData;

    try {
final rawData = _response.data;
_responseData = rawData == null ? null : deserialize<String, String>(rawData, 'String', growable: true);

    } catch (error, stackTrace) {
      throw DioException(
        requestOptions: _response.requestOptions,
        response: _response,
        type: DioExceptionType.unknown,
        error: error,
        stackTrace: stackTrace,
      );
    }

    return Response<String>(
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
