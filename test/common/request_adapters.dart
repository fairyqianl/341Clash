part of 'request_test.dart';

class _Probe extends Fake implements HttpClient {
  _Probe(this.reply);

  final Future<int> Function() reply;
  final requests = <Uri>[];
  bool closed = false;
  bool? followed;

  @override
  Future<HttpClientRequest> headUrl(Uri url) async {
    requests.add(url);
    return _Head(this);
  }

  @override
  void close({bool force = false}) => closed = force;
}

class _Head extends Fake implements HttpClientRequest {
  _Head(this.client);

  final _Probe client;

  @override
  bool followRedirects = true;

  @override
  Future<HttpClientResponse> close() async {
    client.followed = followRedirects;
    return _Reply(await client.reply());
  }
}

class _Reply extends Fake implements HttpClientResponse {
  _Reply(this.statusCode);

  @override
  final int statusCode;

  @override
  bool get isRedirect => statusCode == HttpStatus.found;
}
