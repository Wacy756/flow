import 'package:flutter_web_plugins/url_strategy.dart';

// Web: use clean path URLs (useabode.co.uk/contractors) instead of the
// default hash URLs (useabode.co.uk/#/contractors).
void configureUrlStrategy() => usePathUrlStrategy();
