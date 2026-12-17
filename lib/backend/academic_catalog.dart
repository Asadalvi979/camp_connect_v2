import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import 'campus_backend.dart';

extension type const CatalogId(String value) {}

enum CatalogKind {
  department('Departments', 'Department'),
  program('Degree programs', 'Degree program'),
  semester('Semesters', 'Semester'),
  course('Courses', 'Course'),
  offering('Course offerings', 'Course offering'),
  category('Categories', 'Category'),
  session('Admission sessions', 'Admission session');

  const CatalogKind(this.plural, this.label);
  final String plural, label;
}

const categoryDomains = ['resource', 'project', 'community', 'mentorship'];

class CatalogItem {
  CatalogItem.fromJson(Map<String, dynamic> json)
    : id = CatalogId(json['id']),
      kind = CatalogKind.values.byName(json['kind']),
      name = json['name'],
      parent = json['parentId'] == null ? null : CatalogId(json['parentId']),
      course = json['courseId'] == null ? null : CatalogId(json['courseId']),
      domain = json['domain'] ?? '',
      code = json['code'] ?? '',
      cmsCode = json['cmsCode'] ?? '',
      admissionYear = json['admissionYear'],
      description = json['description'] ?? '',
      parentName = json['parentName'] ?? '',
      source = json['provenance'] ?? '',
      active = json['active'] ?? true,
      available = json['available'] ?? true,
      revision = json['revision'] ?? 0,
      order = json['order'] ?? 0,
      ordinal = json['ordinal'];
  final CatalogId id;
  final CatalogId? parent, course;
  final CatalogKind kind;
  final String name, code, domain, description, parentName, source;
  final bool active, available;
  final int revision, order;
  final int? ordinal, admissionYear;
  final String cmsCode;
}

class AcademicSelection {
  const AcademicSelection({
    this.department,
    this.program,
    this.semester,
    this.offering,
  });
  factory AcademicSelection.recorded(List<dynamic> rows) {
    final records = <CatalogKind, CatalogItem>{};
    for (final raw in rows) {
      final item = CatalogItem.fromJson(Map<String, dynamic>.from(raw));
      records[item.kind] = item;
    }
    return AcademicSelection(
      department: records[CatalogKind.department],
      program: records[CatalogKind.program],
      semester: records[CatalogKind.semester],
      offering: records[CatalogKind.offering],
    );
  }
  final CatalogItem? department, program, semester, offering;
  AcademicSelection choose(CatalogItem item) => switch (item.kind) {
    CatalogKind.department =>
      department?.id == item.id ? this : AcademicSelection(department: item),
    CatalogKind.program =>
      program?.id == item.id
          ? this
          : AcademicSelection(department: department, program: item),
    CatalogKind.semester =>
      semester?.id == item.id
          ? this
          : AcademicSelection(
              department: department,
              program: program,
              semester: item,
            ),
    CatalogKind.offering => AcademicSelection(
      department: department,
      program: program,
      semester: semester,
      offering: item,
    ),
    _ => throw ArgumentError('Expected an academic selection'),
  };
  Map<String, dynamic> get ids => {
    'departmentId': department?.id.value,
    'programId': program?.id.value,
    if (semester != null) 'semesterId': semester!.id.value,
  };
}

typedef CatalogPage = ({List<CatalogItem> items, bool more});

class CatalogRepository {
  const CatalogRepository({this.requestTimeout});
  final Duration? requestTimeout;
  Future<dynamic> rpc(String method, Map<String, dynamic> params) async {
    try {
      if (!campusInitialized) {
        throw const CampusException(
          'offline',
          'Catalog unavailable. Check your connection and retry.',
        );
      }
      final request = campusClient.rpc(method, params: params);
      final timeout = requestTimeout;
      if (timeout == null) return await request;
      return await request.retry(enabled: false, requestTimeout: timeout);
    } on PostgrestException catch (e) {
      throw CampusException(e.code ?? 'catalog', switch (e.code) {
        '23505' =>
          'That name, code or relationship already exists in this scope.',
        '23503' ||
        '23514' ||
        '23502' => 'Check the required fields and selected relationships.',
        '42501' => 'You do not have permission to perform this action.',
        '40003' => 'The record changed. Refresh and review the latest version.',
        '22023' => e.message,
        _ => 'Catalog request failed. Refresh and retry.',
      });
    }
  }

  Future<CatalogPage> list(
    CatalogKind kind, {
    CatalogId? parent,
    String domain = '',
    String search = '',
    bool manage = false,
    String state = 'all',
    int offset = 0,
  }) async {
    final data = await rpc('campus_catalog', {
      'kind_name': kind.name,
      'parent': parent?.value,
      'category_type': domain,
      'search_text': search,
      'management': manage,
      'state_filter': state,
      'page_offset': offset,
    });
    return (
      items: [
        for (final row in data['items'])
          CatalogItem.fromJson(Map<String, dynamic>.from(row)),
      ],
      more: data['more'] as bool,
    );
  }

  Future<void> write(
    String command,
    Map<String, dynamic> item,
    String reason,
  ) async {
    await rpc('campus_catalog_write', {
      'command': command,
      'item': item,
      'reason': reason,
    });
  }
}

class RegistrationCatalog extends CatalogRepository {
  static const deadline = Duration(seconds: 8);
  const RegistrationCatalog({this.historical = false})
    : super(requestTimeout: deadline);
  final bool historical;
  @override
  Future<CatalogPage> list(
    CatalogKind kind, {
    CatalogId? parent,
    String domain = '',
    String search = '',
    bool manage = false,
    String state = 'all',
    int offset = 0,
  }) async {
    if (kind == CatalogKind.semester) {
      return super.list(kind, parent: parent, search: search, offset: offset);
    }
    final data = await rpc('campus_cms_options', {
      'kind_name': kind.name,
      'parent': parent?.value,
      'historical': historical,
      'search_text': search,
      'page_offset': offset,
    });
    return (
      items: [
        for (final row in data['items'])
          CatalogItem.fromJson(Map<String, dynamic>.from(row)),
      ],
      more: data['more'] as bool,
    );
  }
}
