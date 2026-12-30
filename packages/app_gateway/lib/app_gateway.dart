/// A login gateway in front of a self-hosted server.
///
/// The application keeps the credential, installs [GatewayHttpClient] through
/// its `HttpOverrides`, and shows the user what [GatewayProbe] found.
library;

export 'src/gateway_check.dart';
export 'src/gateway_cookie.dart';
export 'src/gateway_credential.dart';
export 'src/gateway_http_client.dart';
export 'src/gateway_probe.dart';
export 'src/gateway_request.dart';
