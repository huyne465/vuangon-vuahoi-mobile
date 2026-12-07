import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';

void main() {
  // The bundled fonts are SIL OFL: their licence ships with the app (Settings > Licences).
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in [
      ('Be Vietnam Pro', 'OFL-BeVietnamPro.txt'),
      ('Bricolage Grotesque', 'OFL-BricolageGrotesque.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([family], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
  runApp(const VnvhApp());
}
