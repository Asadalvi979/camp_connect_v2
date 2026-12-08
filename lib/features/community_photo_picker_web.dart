import 'package:file_selector/file_selector.dart' show XFile, XTypeGroup;
import 'package:file_selector_web/file_selector_web.dart';

export 'package:file_selector/file_selector.dart' show XFile, XTypeGroup;

// A running Flutter web session can still have the startup plugin list from
// before photo selection was added. Open the browser picker on the button tap.
final _picker = FileSelectorWeb();

Future<List<XFile>> openFiles({required List<XTypeGroup> acceptedTypeGroups}) =>
    _picker.openFiles(acceptedTypeGroups: acceptedTypeGroups);
