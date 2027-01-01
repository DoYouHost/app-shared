/// Saved self-hosted servers and the addresses they answer on.
///
/// The application supplies the storage ([RegistryStore]), the network
/// ([NetworkSource]) and the probe, and installs [ServerHttpOverrides] and
/// [AddressInterceptor].
library;

export 'src/address_interceptor.dart';
export 'src/address_selector.dart';
export 'src/models.dart';
export 'src/network.dart';
export 'src/registry.dart';
export 'src/transport.dart';
