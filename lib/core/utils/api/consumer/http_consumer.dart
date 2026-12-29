import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../error/exceptions/app_exceptions.dart';
import 'api_consumer.dart';

class HttpConsumer implements ApiConsumer {
  HttpConsumer({http.Client? client, Duration? timeout})
      : _client = client ?? http.Client(),
        _timeout = timeout ?? _defaultTimeout;

  static const Duration _defaultTimeout = Duration(seconds: 20);
  final http.Client _client;
  final Duration _timeout;

  Uri _buildUri(String url, Map<String, dynamic>? params) {
    final uri = Uri.parse(url);
    if (params == null || params.isEmpty) return uri;
    final merged = <String, String>{
      ...uri.queryParameters,
      for (final entry in params.entries)
        if (entry.value != null) entry.key: entry.value.toString(),
    };
    return uri.replace(queryParameters: merged);
  }

  @override
  Future delete(String url, {Map<String, dynamic>? params}) async {
    final response =
        await _client.delete(_buildUri(url, params)).timeout(_timeout);
    return _handleResponseAsJson(response);
  }

  @override
  Future get(
    String url, {
    Map<String, dynamic>? params,
    bool convertToJson = false,
  }) async {
    final response =
        await _client.get(_buildUri(url, params)).timeout(_timeout);
    if (convertToJson) {
      return _handleResponseAsJson(response);
    }
    return response;
  }

  @override
  Future post(
    String url, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? params,
  }) async {
    final response = await _client
        .post(_buildUri(url, params), body: body)
        .timeout(_timeout);
    return _handleResponseAsJson(response);
  }

  @override
  Future put(
    String url, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? params,
  }) async {
    final response = await _client
        .put(_buildUri(url, params), body: body)
        .timeout(_timeout);
    return _handleResponseAsJson(response);
  }

  dynamic _handleResponseAsJson(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ServerException('HTTP request failed (${response.statusCode})');
    }
    return json.decode(response.body);
  }

  @override
  Future<http.StreamedResponse> getStream(
    String url, {
    Map<String, dynamic>? params,
  }) async {
    final request = http.Request('GET', _buildUri(url, params));
    return _client.send(request).timeout(_timeout);
  }
}
