import 'utils.dart';

/// 统一管理组件 schema，并提供字段收集与引用追踪能力。
class SchemaRegistry {
  SchemaRegistry(this.schemas);

  final Map<String, dynamic> schemas;
  final Map<String, InheritanceSchemaSpec?> _inheritanceSpecCache = {};

  Map<String, dynamic>? getSchema(String name) {
    final schema = schemas[name];
    if (schema is Map) {
      return schema.cast<String, dynamic>();
    }
    return null;
  }

  /// 判断是否为“别名 schema”。
  ///
  /// 允许以下形式：
  /// 1) 仅包含 $ref/title/description
  /// 2) allOf/anyOf/oneOf 仅包含一个 $ref，且 schema 自身只带 title/description
  bool isAliasSchema(Map<String, dynamic> schema) {
    final ref = schema['\$ref'];
    if (ref is! String) {
      return _isAliasByComposition(schema);
    }

    for (final key in schema.keys) {
      if (key != '\$ref' && key != 'title' && key != 'description') {
        return false;
      }
    }
    return true;
  }

  /// 返回别名 schema 的目标名称。
  String? aliasTargetName(Map<String, dynamic> schema) {
    final ref = schema['\$ref'];
    if (ref is String) {
      return refToName(ref);
    }
    return _aliasTargetNameFromComposition(schema);
  }

  /// 若存在指向目标的别名 schema，返回更“优先”的别名名称。
  ///
  /// 规则：
  /// - 优先选择以 Api 开头的别名；
  /// - 否则按名称排序取第一个。
  String? preferredAliasName(String targetName) {
    final aliases = <String>[];
    for (final entry in schemas.entries) {
      final value = entry.value;
      if (value is! Map) {
        continue;
      }
      final schema = value.cast<String, dynamic>();
      if (!isAliasSchema(schema)) {
        continue;
      }
      final target = aliasTargetName(schema);
      if (target == targetName) {
        aliases.add(entry.key);
      }
    }
    if (aliases.isEmpty) {
      return null;
    }
    aliases.sort();
    final apiAliases = aliases.where((name) => name.startsWith('Api')).toList();
    if (apiAliases.isNotEmpty) {
      return apiAliases.first;
    }
    return aliases.first;
  }

  bool _isAliasByComposition(Map<String, dynamic> schema) {
    for (final key in ['allOf', 'anyOf', 'oneOf']) {
      final list = schema[key];
      if (list is List && list.length == 1) {
        final item = list.first;
        if (item is Map && item['\$ref'] is String) {
          for (final schemaKey in schema.keys) {
            if (schemaKey != key &&
                schemaKey != 'title' &&
                schemaKey != 'description') {
              return false;
            }
          }
          return true;
        }
      }
    }
    return false;
  }

  String? _aliasTargetNameFromComposition(Map<String, dynamic> schema) {
    for (final key in ['allOf', 'anyOf', 'oneOf']) {
      final list = schema[key];
      if (list is List && list.length == 1) {
        final item = list.first;
        if (item is Map && item['\$ref'] is String) {
          return refToName(item['\$ref'] as String);
        }
      }
    }
    return null;
  }

  /// 收集引用到的组件 schema。
  void collectRefs(Map<String, dynamic> schema, Set<String> usedSchemas) {
    final visiting = <String>{};
    final ref = schema['\$ref'];
    if (ref is String) {
      final rawName = refToName(ref);
      if (rawName != null) {
        final aliasName = preferredAliasName(rawName);
        final name = aliasName ?? rawName;
        usedSchemas.add(name);
        final refSchema = getSchema(name) ?? getSchema(rawName);
        if (refSchema != null) {
          if (isAliasSchema(refSchema)) {
            final aliasTarget = aliasTargetName(refSchema);
            _collectRefsInternal(
              refSchema,
              usedSchemas,
              visiting,
              skipRegisterRefName: aliasTarget,
            );
          } else {
            _collectRefsInternal(refSchema, usedSchemas, visiting);
          }
        }
      }
      return;
    }

    _collectRefsInternal(schema, usedSchemas, visiting);
  }

  void _collectRefsInternal(
    Map<String, dynamic> schema,
    Set<String> usedSchemas,
    Set<String> visiting, {
    String? skipRegisterRefName,
  }) {
    final ref = schema['\$ref'];
    if (ref is String) {
      final name = refToName(ref);
      if (name != null) {
        if (visiting.contains(name)) {
          return;
        }
        if (name != skipRegisterRefName) {
          usedSchemas.add(name);
        }
        visiting.add(name);
        final refSchema = getSchema(name);
        if (refSchema != null) {
          _collectRefsInternal(refSchema, usedSchemas, visiting);
        }
        visiting.remove(name);
      }
      return;
    }

    for (final key in ['allOf', 'anyOf', 'oneOf']) {
      final list = schema[key];
      if (list is List) {
        for (final item in list) {
          if (item is Map) {
            _collectRefsInternal(
              item.cast<String, dynamic>(),
              usedSchemas,
              visiting,
            );
          }
        }
      }
    }

    final items = schema['items'];
    if (items is Map) {
      _collectRefsInternal(
        items.cast<String, dynamic>(),
        usedSchemas,
        visiting,
      );
    }

    final properties = schema['properties'];
    if (properties is Map) {
      for (final value in properties.values) {
        if (value is Map) {
          _collectRefsInternal(
            value.cast<String, dynamic>(),
            usedSchemas,
            visiting,
          );
        }
      }
    }
  }

  /// 将 schema 转为字段列表。
  List<FieldSpec> buildFieldsForClass(
    Map<String, dynamic> schema, {
    required bool expandRefInProperties,
  }) {
    final collector = FieldCollector(this, expandRefInProperties);
    collector.collect(schema, forceRequired: false);
    return collector.fields.values.toList();
  }

  /// 构建 union schema 的描述信息，若不符合 union 规则则返回 null。
  UnionSchemaSpec? buildUnionSpec(String schemaName) {
    final schema = getSchema(schemaName);
    if (schema == null) {
      return null;
    }

    final allOfUnionSpec = _buildAllOfComposedUnionSpec(
      schemaName: schemaName,
      schema: schema,
    );
    if (allOfUnionSpec != null) {
      return allOfUnionSpec;
    }

    final resolved = _resolveObjectSchema(schema, visiting: <String>{});
    if (resolved == null) {
      return null;
    }

    final unionFieldEntries = <MapEntry<String, Map<String, dynamic>>>[];
    for (final entry in resolved.properties.entries) {
      final unionItems = _extractUnionItems(entry.value);
      if (unionItems.isNotEmpty) {
        if (_isNullableUnionItems(unionItems)) {
          continue;
        }
        unionFieldEntries.add(entry);
      }
    }

    if (unionFieldEntries.isEmpty) {
      return null;
    }

    if (unionFieldEntries.length != 1) {
      throw StateError(
        'Union schema "$schemaName" must have exactly one non-null anyOf field.',
      );
    }

    final unionFieldEntry = unionFieldEntries.single;
    final unionFieldName = unionFieldEntry.key;
    final unionItems = _extractUnionItems(unionFieldEntry.value);
    if (unionItems.isEmpty) {
      return null;
    }

    if (unionItems.any(_isNullSchema)) {
      throw StateError(
        'Union schema "$schemaName" has unexpected null in anyOf/oneOf for "$unionFieldName".',
      );
    }

    final enumCandidates = <String, List<String>>{};
    for (final entry in resolved.properties.entries) {
      final propSchema = entry.value;
      final typeValue = propSchema['type'];
      final enumValue = propSchema['enum'];
      final isStringType = normalizeType(typeValue) == 'string';
      if (isStringType && enumValue is List) {
        final values = <String>[];
        for (final item in enumValue) {
          if (item is String) {
            values.add(item);
          }
        }
        if (values.isNotEmpty) {
          enumCandidates[entry.key] = values;
        }
      }
    }

    if (enumCandidates.length != 1) {
      throw StateError(
        'Union schema "$schemaName" must have exactly one string enum field as union key.',
      );
    }

    final unionKeyName = enumCandidates.keys.single;
    final unionValues = enumCandidates[unionKeyName]!;

    if (unionValues.length != unionItems.length) {
      throw StateError(
        'Union schema "$schemaName" has enum length mismatch with anyOf/oneOf length.',
      );
    }

    final className = toPascalCase(schemaName);
    final variants = <UnionVariantSpec>[];
    for (int i = 0; i < unionValues.length; i++) {
      final unionValue = unionValues[i];
      if (!_isValidDartIdentifier(unionValue)) {
        throw StateError(
          'Union schema "$schemaName" has invalid union value "$unionValue".',
        );
      }

      final variantFields = <FieldSpec>[];
      for (final entry in resolved.properties.entries) {
        final rawName = entry.key;
        final propSchema = entry.value;
        if (rawName == unionKeyName) {
          continue;
        }

        final isRequired = resolved.required.contains(rawName);
        if (rawName == unionFieldName) {
          final itemSchema = unionItems[i];
          final field = buildFieldSpec(
            registry: this,
            rawName: rawName,
            schema: propSchema,
            isRequired: isRequired,
            typeSchemaOverride: itemSchema,
          );
          variantFields.add(field);
          continue;
        }

        final field = buildFieldSpec(
          registry: this,
          rawName: rawName,
          schema: propSchema,
          isRequired: isRequired,
        );
        variantFields.add(field);
      }

      variants.add(
        UnionVariantSpec(
          unionValue: unionValue,
          factoryName: _buildUnionFactoryName(unionValue),
          className: '$className${_buildUnionClassSuffix(unionValue)}',
          fields: variantFields,
        ),
      );
    }

    return UnionSchemaSpec(
      className: className,
      unionKey: unionKeyName,
      variants: variants,
    );
  }

  UnionSchemaSpec? _buildAllOfComposedUnionSpec({
    required String schemaName,
    required Map<String, dynamic> schema,
  }) {
    final allOf = schema['allOf'];
    if (allOf is! List || allOf.isEmpty) {
      return null;
    }

    final unionContainers = <Map<String, dynamic>>[];
    for (final item in allOf) {
      if (item is! Map) {
        continue;
      }
      final mapItem = item.cast<String, dynamic>();
      final unionItems = _extractUnionItems(mapItem);
      if (unionItems.isEmpty || _isNullableUnionItems(unionItems)) {
        continue;
      }
      unionContainers.add(mapItem);
    }

    if (unionContainers.isEmpty) {
      return null;
    }

    if (unionContainers.length != 1) {
      throw StateError(
        'Union schema "$schemaName" must have exactly one non-null anyOf/oneOf item inside allOf.',
      );
    }

    final unionItems = _extractUnionItems(unionContainers.single);
    if (unionItems.any(_isNullSchema)) {
      throw StateError(
        'Union schema "$schemaName" has unexpected null in allOf.anyOf/oneOf.',
      );
    }

    final commonResolved = _resolveObjectSchema(schema, visiting: <String>{});
    final commonProperties =
        commonResolved?.properties ?? <String, Map<String, dynamic>>{};
    final commonRequired = commonResolved?.required ?? <String>{};

    final mergedPropertiesList = <Map<String, Map<String, dynamic>>>[];
    final mergedRequiredList = <Set<String>>[];
    final variantSchemaNames = <String?>[];

    for (final item in unionItems) {
      final variantResolved = _resolveObjectSchema(item, visiting: <String>{});
      if (variantResolved == null) {
        throw StateError(
          'Union schema "$schemaName" has variant that cannot resolve to object schema.',
        );
      }

      final mergedProperties = <String, Map<String, dynamic>>{
        ...commonProperties,
        ...variantResolved.properties,
      };
      final mergedRequired = <String>{
        ...commonRequired,
        ...variantResolved.required,
      };

      mergedPropertiesList.add(mergedProperties);
      mergedRequiredList.add(mergedRequired);
      variantSchemaNames.add(_extractSchemaNameFromRef(item));
    }

    final keyResolution = _resolveAllOfUnionKeyAndValues(
      schemaName: schemaName,
      commonProperties: commonProperties,
      variantProperties: mergedPropertiesList,
      variantSchemaNames: variantSchemaNames,
    );

    if (keyResolution == null) {
      throw StateError(
        'Union schema "$schemaName" cannot resolve union key/value for allOf anyOf/oneOf.',
      );
    }

    final className = toPascalCase(schemaName);
    final variants = <UnionVariantSpec>[];
    for (int i = 0; i < keyResolution.unionValues.length; i++) {
      final unionValue = keyResolution.unionValues[i];
      if (!_isValidDartIdentifier(unionValue)) {
        throw StateError(
          'Union schema "$schemaName" has invalid union value "$unionValue".',
        );
      }

      final properties = mergedPropertiesList[i];
      final required = mergedRequiredList[i];
      final variantFields = <FieldSpec>[];

      for (final entry in properties.entries) {
        final rawName = entry.key;
        if (rawName == keyResolution.unionKey) {
          continue;
        }

        final field = buildFieldSpec(
          registry: this,
          rawName: rawName,
          schema: entry.value,
          isRequired: required.contains(rawName),
        );
        variantFields.add(field);
      }

      variants.add(
        UnionVariantSpec(
          unionValue: unionValue,
          factoryName: _buildUnionFactoryName(unionValue),
          className: '$className${_buildUnionClassSuffix(unionValue)}',
          fields: variantFields,
        ),
      );
    }

    return UnionSchemaSpec(
      className: className,
      unionKey: keyResolution.unionKey,
      variants: variants,
    );
  }

  _UnionKeyResolution? _resolveAllOfUnionKeyAndValues({
    required String schemaName,
    required Map<String, Map<String, dynamic>> commonProperties,
    required List<Map<String, Map<String, dynamic>>> variantProperties,
    required List<String?> variantSchemaNames,
  }) {
    final candidateKeys = <String>[];

    if (commonProperties.containsKey('type')) {
      candidateKeys.add('type');
    }

    for (final entry in commonProperties.entries) {
      if (entry.key == 'type') {
        continue;
      }
      if (normalizeType(entry.value['type']) == 'string') {
        candidateKeys.add(entry.key);
      }
    }

    if (candidateKeys.isEmpty && variantProperties.isNotEmpty) {
      final firstVariant = variantProperties.first;
      if (firstVariant.containsKey('type')) {
        candidateKeys.add('type');
      }
      for (final entry in firstVariant.entries) {
        if (entry.key == 'type') {
          continue;
        }
        if (normalizeType(entry.value['type']) == 'string') {
          candidateKeys.add(entry.key);
        }
      }
    }

    for (final key in candidateKeys) {
      final values = <String>[];
      var failed = false;

      for (int i = 0; i < variantProperties.length; i++) {
        final propertySchema = variantProperties[i][key];
        if (propertySchema == null) {
          failed = true;
          break;
        }

        final directValue = _extractSingleStringLiteral(propertySchema);
        if (directValue != null) {
          values.add(directValue);
          continue;
        }

        final variantSchemaName = variantSchemaNames[i];
        final fallbackValue = key == 'type' && variantSchemaName != null
            ? _deriveUnionValueFromSchemaName(
                schemaName: schemaName,
                variantSchemaName: variantSchemaName,
              )
            : null;

        if (fallbackValue == null || fallbackValue.isEmpty) {
          failed = true;
          break;
        }

        values.add(fallbackValue);
      }

      if (failed || values.isEmpty || values.toSet().length != values.length) {
        continue;
      }

      return _UnionKeyResolution(unionKey: key, unionValues: values);
    }

    return null;
  }

  String? _extractSchemaNameFromRef(Map<String, dynamic> schema) {
    final ref = schema['\$ref'];
    if (ref is! String) {
      return null;
    }
    return refToName(ref);
  }

  String? _extractSingleStringLiteral(Map<String, dynamic> schema) {
    final enumValue = schema['enum'];
    if (enumValue is List &&
        enumValue.length == 1 &&
        enumValue.first is String) {
      return enumValue.first as String;
    }

    final constValue = schema['const'];
    if (constValue is String && constValue.isNotEmpty) {
      return constValue;
    }

    final defaultValue = schema['default'];
    if (defaultValue is String && defaultValue.isNotEmpty) {
      return defaultValue;
    }

    return null;
  }

  String _deriveUnionValueFromSchemaName({
    required String schemaName,
    required String variantSchemaName,
  }) {
    final prefixLength = _commonPrefixLength(schemaName, variantSchemaName);
    final rawTail =
        prefixLength <= 0 || prefixLength >= variantSchemaName.length
        ? variantSchemaName
        : variantSchemaName.substring(prefixLength);
    final normalizedTail = rawTail.trim();
    if (normalizedTail.isEmpty) {
      return toSnakeCase(variantSchemaName).toUpperCase();
    }
    return toSnakeCase(normalizedTail).toUpperCase();
  }

  int _commonPrefixLength(String left, String right) {
    final maxLength = left.length < right.length ? left.length : right.length;
    var index = 0;
    while (index < maxLength && left[index] == right[index]) {
      index++;
    }
    return index;
  }

  String _buildUnionFactoryName(String unionValue) {
    final normalized = toCamelCase(unionValue.toLowerCase());
    if (normalized.isNotEmpty && _isValidDartIdentifier(normalized)) {
      return normalized;
    }
    return unionValue;
  }

  String _buildUnionClassSuffix(String unionValue) {
    final normalized = toPascalCase(unionValue.toLowerCase());
    if (normalized.isNotEmpty) {
      return normalized;
    }
    return toPascalCase(unionValue);
  }

  /// 构建 enum schema 的描述信息，若不符合 enum 规则则返回 null。
  EnumSchemaSpec? buildEnumSpec(String schemaName) {
    final schema = getSchema(schemaName);
    if (schema == null) {
      return null;
    }

    final enumValues = schema['enum'];
    if (enumValues is! List || enumValues.isEmpty) {
      return null;
    }

    final type = normalizeType(schema['type']);
    if (type != 'integer' && type != 'string') {
      throw StateError(
        'Enum schema "$schemaName" has unsupported type "$type".',
      );
    }

    final apifoxEnum = schema['x-apifox-enum'];
    if (apifoxEnum is! List || apifoxEnum.isEmpty) {
      throw StateError(
        'Enum schema "$schemaName" must define non-empty x-apifox-enum.',
      );
    }

    final defaultValue = schema['default'];
    if (defaultValue == null) {
      throw StateError(
        'Enum schema "$schemaName" must define a default value.',
      );
    }
    if (!enumValues.contains(defaultValue)) {
      throw StateError(
        'Enum schema "$schemaName" has default value not in enum list.',
      );
    }

    final values = <EnumValueSpec>[];
    final usedNames = <String>{};
    final usedValues = <Object?>{};

    for (final item in apifoxEnum) {
      if (item is! Map) {
        throw StateError(
          'Enum schema "$schemaName" has invalid x-apifox-enum item.',
        );
      }

      final mapItem = item.cast<String, dynamic>();
      final rawName = mapItem['name']?.toString().trim() ?? '';
      if (rawName.isEmpty) {
        throw StateError('Enum schema "$schemaName" has empty enum item name.');
      }

      final value = mapItem['value'];
      if (!enumValues.contains(value)) {
        throw StateError(
          'Enum schema "$schemaName" has value missing in enum list.',
        );
      }

      if (type == 'integer') {
        if (value is! int) {
          throw StateError(
            'Enum schema "$schemaName" expects int enum values.',
          );
        }
      } else if (type == 'string') {
        if (value is! String) {
          throw StateError(
            'Enum schema "$schemaName" expects string enum values.',
          );
        }
      }

      final memberName = _normalizeEnumMemberName(
        rawName: rawName,
        value: value,
      );
      if (!usedNames.add(memberName)) {
        throw StateError(
          'Enum schema "$schemaName" has duplicate enum name "$memberName".',
        );
      }
      if (!usedValues.add(value)) {
        throw StateError(
          'Enum schema "$schemaName" has duplicate enum value "$value".',
        );
      }

      final description = mapItem['description']?.toString();
      values.add(
        EnumValueSpec(
          name: memberName,
          rawName: rawName,
          description: description?.trim().isEmpty == true
              ? null
              : description?.trim(),
          value: value,
        ),
      );
    }

    if (values.isEmpty) {
      throw StateError('Enum schema "$schemaName" has no enum values.');
    }

    if (usedValues.length != enumValues.length) {
      throw StateError(
        'Enum schema "$schemaName" has enum values missing in x-apifox-enum.',
      );
    }

    final defaultItem = values.where((item) => item.value == defaultValue);
    if (defaultItem.isEmpty) {
      throw StateError(
        'Enum schema "$schemaName" has default value not in x-apifox-enum.',
      );
    }

    return EnumSchemaSpec(
      className: toPascalCase(schemaName),
      valueType: type == 'integer' ? 'int' : 'String',
      title: schema['title']?.toString(),
      description: schema['description']?.toString(),
      values: values,
      defaultValue: defaultValue,
      defaultMemberName: defaultItem.first.name,
    );
  }

  ResolvedObjectSchema? _resolveObjectSchema(
    Map<String, dynamic> schema, {
    required Set<String> visiting,
  }) {
    if (isAliasSchema(schema)) {
      final targetName = aliasTargetName(schema);
      if (targetName != null && !visiting.contains(targetName)) {
        visiting.add(targetName);
        final targetSchema = getSchema(targetName);
        final resolved = targetSchema == null
            ? null
            : _resolveObjectSchema(targetSchema, visiting: visiting);
        visiting.remove(targetName);
        return resolved;
      }
    }

    final ref = schema['\$ref'];
    if (ref is String) {
      final name = refToName(ref);
      if (name == null || visiting.contains(name)) {
        return null;
      }
      visiting.add(name);
      final refSchema = getSchema(name);
      final resolved = refSchema == null
          ? null
          : _resolveObjectSchema(refSchema, visiting: visiting);
      visiting.remove(name);
      return resolved;
    }

    final properties = <String, Map<String, dynamic>>{};
    final required = <String>{};

    final allOf = schema['allOf'];
    if (allOf is List) {
      for (final item in allOf) {
        if (item is Map) {
          final resolved = _resolveObjectSchema(
            item.cast<String, dynamic>(),
            visiting: visiting,
          );
          if (resolved != null) {
            properties.addAll(resolved.properties);
            required.addAll(resolved.required);
          }
        }
      }
    }

    final ownProps = schema['properties'];
    if (ownProps is Map) {
      for (final entry in ownProps.entries) {
        final value = entry.value;
        if (value is Map) {
          properties[entry.key.toString()] = value.cast<String, dynamic>();
        }
      }
    }

    final requiredList = schema['required'];
    if (requiredList is List) {
      for (final item in requiredList) {
        if (item is String) {
          required.add(item);
        }
      }
    }

    if (properties.isEmpty) {
      return null;
    }

    return ResolvedObjectSchema(properties: properties, required: required);
  }

  /// 构建 allOf 继承关系描述，若不符合继承规则则返回 null。
  InheritanceSchemaSpec? buildInheritanceSpec(String schemaName) {
    if (_inheritanceSpecCache.containsKey(schemaName)) {
      return _inheritanceSpecCache[schemaName];
    }

    final schema = getSchema(schemaName);
    if (schema == null) {
      _inheritanceSpecCache[schemaName] = null;
      return null;
    }

    if (buildEnumSpec(schemaName) != null) {
      _inheritanceSpecCache[schemaName] = null;
      return null;
    }

    if (buildUnionSpec(schemaName) != null) {
      _inheritanceSpecCache[schemaName] = null;
      return null;
    }

    final baseSchemaName = _findAllOfBaseSchemaName(schema);
    if (baseSchemaName == null || baseSchemaName == schemaName) {
      _inheritanceSpecCache[schemaName] = null;
      return null;
    }

    final baseSchema = getSchema(baseSchemaName);
    if (baseSchema == null) {
      _inheritanceSpecCache[schemaName] = null;
      return null;
    }

    if (buildEnumSpec(baseSchemaName) != null) {
      _inheritanceSpecCache[schemaName] = null;
      return null;
    }

    if (buildUnionSpec(baseSchemaName) != null) {
      _inheritanceSpecCache[schemaName] = null;
      return null;
    }

    final spec = InheritanceSchemaSpec(
      baseSchemaName: baseSchemaName,
      baseClassName: toPascalCase(baseSchemaName),
    );
    _inheritanceSpecCache[schemaName] = spec;
    return spec;
  }

  String? _findAllOfBaseSchemaName(Map<String, dynamic> schema) {
    final allOf = schema['allOf'];
    if (allOf is! List) {
      return null;
    }

    String? baseName;
    var hasExtra = false;
    for (final item in allOf) {
      if (item is! Map) {
        continue;
      }
      final ref = item['\$ref'];
      if (ref is String) {
        final rawName = refToName(ref);
        if (rawName != null) {
          baseName ??= preferredAliasName(rawName) ?? rawName;
        }
        continue;
      }
      if (_schemaHasExtraProperties(item.cast<String, dynamic>())) {
        hasExtra = true;
      }
    }

    if (!hasExtra && _schemaHasExtraProperties(schema)) {
      hasExtra = true;
    }

    if (baseName == null || !hasExtra) {
      return null;
    }
    return baseName;
  }

  bool _schemaHasExtraProperties(Map<String, dynamic> schema) {
    final properties = schema['properties'];
    if (properties is Map && properties.isNotEmpty) {
      return true;
    }
    final requiredList = schema['required'];
    if (requiredList is List && requiredList.isNotEmpty) {
      return true;
    }
    return false;
  }
}

/// 负责根据 schema 组合字段信息。
class FieldCollector {
  FieldCollector(this.registry, this.expandRefInProperties);

  final SchemaRegistry registry;
  final bool expandRefInProperties;
  final Map<String, FieldSpec> fields = {};

  void collect(Map<String, dynamic> schema, {required bool forceRequired}) {
    final ref = schema['\$ref'];
    if (ref is String) {
      final name = refToName(ref);
      final refSchema = name == null ? null : registry.getSchema(name);
      if (refSchema != null) {
        collect(refSchema, forceRequired: forceRequired);
      }
      return;
    }

    for (final key in ['allOf', 'anyOf', 'oneOf']) {
      final list = schema[key];
      if (list is List) {
        for (final item in list) {
          if (item is Map) {
            collect(item.cast<String, dynamic>(), forceRequired: forceRequired);
          }
        }
      }
    }

    final properties = schema['properties'];
    if (properties is! Map) {
      return;
    }

    final required = <String>{};
    final requiredList = schema['required'];
    if (requiredList is List) {
      for (final item in requiredList) {
        if (item is String) {
          required.add(item);
        }
      }
    }

    for (final entry in properties.entries) {
      final rawName = entry.key.toString();
      final propSchema = entry.value;
      if (propSchema is! Map) {
        continue;
      }

      final isRequired = forceRequired || required.contains(rawName);
      final mapSchema = propSchema.cast<String, dynamic>();

      if (expandRefInProperties && _canExpandSchema(mapSchema)) {
        collect(mapSchema, forceRequired: isRequired);
        continue;
      }

      final field = buildFieldSpec(
        registry: registry,
        rawName: rawName,
        schema: mapSchema,
        isRequired: isRequired,
        existingFields: fields,
      );
      // allOf/anyOf/oneOf 合并时，后出现的字段应覆盖先出现的字段。
      fields[field.name] = field;
    }
  }

  bool _canExpandSchema(Map<String, dynamic> schema) {
    if (schema['\$ref'] is String) {
      // 属性引用应保留字段本身，不做展开。
      return false;
    }

    final listTypes = schema['type'];
    if (listTypes is String && listTypes == 'array') {
      return false;
    }

    if (schema['allOf'] is List) {
      return true;
    }

    return false;
  }
}

/// Union schema 描述信息。
class UnionSchemaSpec {
  const UnionSchemaSpec({
    required this.className,
    required this.unionKey,
    required this.variants,
  });

  final String className;
  final String unionKey;
  final List<UnionVariantSpec> variants;
}

/// Union variant 描述信息。
class UnionVariantSpec {
  const UnionVariantSpec({
    required this.unionValue,
    required this.factoryName,
    required this.className,
    required this.fields,
  });

  final String unionValue;
  final String factoryName;
  final String className;
  final List<FieldSpec> fields;
}

/// Enum schema 描述信息。
class EnumSchemaSpec {
  const EnumSchemaSpec({
    required this.className,
    required this.valueType,
    required this.title,
    required this.description,
    required this.values,
    required this.defaultValue,
    required this.defaultMemberName,
  });

  final String className;
  final String valueType;
  final String? title;
  final String? description;
  final List<EnumValueSpec> values;
  final Object defaultValue;
  final String defaultMemberName;
}

/// Enum 取值描述信息。
class EnumValueSpec {
  const EnumValueSpec({
    required this.name,
    required this.rawName,
    required this.description,
    required this.value,
  });

  final String name;
  final String rawName;
  final String? description;
  final Object value;
}

/// allOf 继承关系描述信息。
class InheritanceSchemaSpec {
  const InheritanceSchemaSpec({
    required this.baseSchemaName,
    required this.baseClassName,
  });

  final String baseSchemaName;
  final String baseClassName;
}

class _UnionKeyResolution {
  const _UnionKeyResolution({
    required this.unionKey,
    required this.unionValues,
  });

  final String unionKey;
  final List<String> unionValues;
}

/// 解析后的对象 schema 描述。
class ResolvedObjectSchema {
  const ResolvedObjectSchema({
    required this.properties,
    required this.required,
  });

  final Map<String, Map<String, dynamic>> properties;
  final Set<String> required;
}

/// 字段描述信息。
class FieldSpec {
  const FieldSpec({
    required this.name,
    required this.jsonKey,
    required this.dartType,
    required this.isNullable,
    required this.isRequired,
    required this.description,
    required this.defaultValueLiteral,
    required this.referencedSchemas,
    required this.isEnum,
  });

  final String name;
  final String jsonKey;
  final String dartType;
  final bool isNullable;
  final bool isRequired;
  final String? description;
  final String? defaultValueLiteral;
  final Set<String> referencedSchemas;
  final bool isEnum;
}

/// 类型信息。
class TypeInfo {
  const TypeInfo({
    required this.dartType,
    required this.isNullable,
    required this.referencedSchemas,
    required this.isEnum,
  });

  final String dartType;
  final bool isNullable;
  final Set<String> referencedSchemas;
  final bool isEnum;
}

/// 解析 schema 对应的 Dart 类型。
TypeInfo resolveType(Map<String, dynamic> schema, SchemaRegistry registry) {
  final anyOfNonNull = _extractNullableAnyOf(schema['anyOf']);
  if (anyOfNonNull != null) {
    final info = resolveType(anyOfNonNull, registry);
    return TypeInfo(
      dartType: info.dartType,
      isNullable: true,
      referencedSchemas: info.referencedSchemas,
      isEnum: info.isEnum,
    );
  }

  final oneOfNonNull = _extractNullableAnyOf(schema['oneOf']);
  if (oneOfNonNull != null) {
    final info = resolveType(oneOfNonNull, registry);
    return TypeInfo(
      dartType: info.dartType,
      isNullable: true,
      referencedSchemas: info.referencedSchemas,
      isEnum: info.isEnum,
    );
  }

  final nullable = schemaNullable(schema);
  final referenced = <String>{};

  final ref = schema['\$ref'];
  if (ref is String) {
    final rawName = refToName(ref);
    if (rawName != null) {
      final aliasName = registry.preferredAliasName(rawName);
      final resolvedName = aliasName ?? rawName;
      referenced.add(resolvedName);
      final refSchema =
          registry.getSchema(resolvedName) ?? registry.getSchema(rawName);
      final isEnum = refSchema == null
          ? false
          : registry.buildEnumSpec(resolvedName) != null ||
                registry.buildEnumSpec(rawName) != null;
      return TypeInfo(
        dartType: toPascalCase(resolvedName),
        isNullable: nullable,
        referencedSchemas: referenced,
        isEnum: isEnum,
      );
    }
  }

  final typeValue = schema['type'];
  final type = normalizeType(typeValue);

  switch (type) {
    case 'string':
      return TypeInfo(
        dartType: 'String',
        isNullable: nullable,
        referencedSchemas: referenced,
        isEnum: false,
      );
    case 'integer':
      return TypeInfo(
        dartType: 'int',
        isNullable: nullable,
        referencedSchemas: referenced,
        isEnum: false,
      );
    case 'number':
      return TypeInfo(
        dartType: 'double',
        isNullable: nullable,
        referencedSchemas: referenced,
        isEnum: false,
      );
    case 'boolean':
      return TypeInfo(
        dartType: 'bool',
        isNullable: nullable,
        referencedSchemas: referenced,
        isEnum: false,
      );
    case 'array':
      final items = schema['items'];
      if (items is Map) {
        final itemType = resolveType(items.cast<String, dynamic>(), registry);
        referenced.addAll(itemType.referencedSchemas);
        return TypeInfo(
          dartType: 'List<${itemType.dartType}>',
          isNullable: nullable,
          referencedSchemas: referenced,
          isEnum: false,
        );
      }
      return TypeInfo(
        dartType: 'List<Object?>',
        isNullable: nullable,
        referencedSchemas: referenced,
        isEnum: false,
      );
    case 'object':
      final additionalProperties = schema['additionalProperties'];
      if (additionalProperties is Map) {
        final valueInfo = resolveType(
          additionalProperties.cast<String, dynamic>(),
          registry,
        );
        referenced.addAll(valueInfo.referencedSchemas);
        final valueType = valueInfo.isNullable
            ? '${valueInfo.dartType}?'
            : valueInfo.dartType;
        return TypeInfo(
          dartType: 'Map<String, $valueType>',
          isNullable: nullable,
          referencedSchemas: referenced,
          isEnum: false,
        );
      }
      if (additionalProperties == true) {
        return TypeInfo(
          dartType: 'Map<String, Object?>',
          isNullable: nullable,
          referencedSchemas: referenced,
          isEnum: false,
        );
      }
      return TypeInfo(
        dartType: 'Object',
        isNullable: nullable,
        referencedSchemas: referenced,
        isEnum: false,
      );
    default:
      break;
  }

  for (final key in ['allOf', 'anyOf', 'oneOf']) {
    final list = schema[key];
    if (list is List && list.isNotEmpty) {
      for (final item in list) {
        if (item is Map) {
          final info = resolveType(item.cast<String, dynamic>(), registry);
          referenced.addAll(info.referencedSchemas);
        }
      }
      return TypeInfo(
        dartType: 'Map<String, Object?>',
        isNullable: nullable,
        referencedSchemas: referenced,
        isEnum: false,
      );
    }
  }

  return TypeInfo(
    dartType: 'Object',
    isNullable: nullable,
    referencedSchemas: referenced,
    isEnum: false,
  );
}

/// 构建字段描述信息。
FieldSpec buildFieldSpec({
  required SchemaRegistry registry,
  required String rawName,
  required Map<String, dynamic> schema,
  required bool isRequired,
  Map<String, dynamic>? typeSchemaOverride,
  Map<String, FieldSpec>? existingFields,
}) {
  final title = schema['title']?.toString();
  final description = schema['description']?.toString();
  final hasDefault = schema.containsKey('default') && schema['default'] != null;
  final defaultValue = hasDefault ? schema['default'] : null;
  final jsonKey = rawName;
  final dartName = toCamelCase(rawName);
  final typeInfo = resolveType(typeSchemaOverride ?? schema, registry);

  final nullable = !hasDefault ? typeInfo.isNullable || !isRequired : false;

  return FieldSpec(
    name: dartName,
    jsonKey: jsonKey,
    dartType: typeInfo.dartType,
    isNullable: nullable,
    isRequired: isRequired,
    description: switch ((title, description)) {
      (final t?, final d?) => '$t，$d',
      (final t?, null) => t,
      (null, final d?) => d,
      _ => existingFields?[dartName]?.description,
    },
    defaultValueLiteral: defaultValue == null
        ? null
        : dartLiteral(defaultValue),
    referencedSchemas: typeInfo.referencedSchemas,
    isEnum: typeInfo.isEnum,
  );
}

/// 统一处理 type 数组/字符串。
String normalizeType(Object? typeValue) {
  if (typeValue is String) {
    return typeValue;
  }

  if (typeValue is List) {
    for (final item in typeValue) {
      if (item is String && item != 'null') {
        return item;
      }
    }
  }

  return 'object';
}

/// 判定 schema 是否可空。
bool schemaNullable(Map<String, dynamic> schema) {
  if (schema['nullable'] == true) {
    return true;
  }

  final typeValue = schema['type'];
  if (typeValue is List) {
    return typeValue.contains('null');
  }

  return false;
}

List<Map<String, dynamic>> _extractAnyOfItems(Object? anyOf) {
  if (anyOf is! List) {
    return const [];
  }
  return anyOf
      .whereType<Map>()
      .map((item) => item.cast<String, dynamic>())
      .toList();
}

List<Map<String, dynamic>> _extractUnionItems(Map<String, dynamic> schema) {
  final anyOf = _extractAnyOfItems(schema['anyOf']);
  if (anyOf.isNotEmpty) {
    return anyOf;
  }
  return _extractAnyOfItems(schema['oneOf']);
}

bool _isNullableUnionItems(List<Map<String, dynamic>> items) {
  if (items.length != 2) {
    return false;
  }
  final nullCount = items.where(_isNullSchema).length;
  return nullCount == 1;
}

Map<String, dynamic>? _extractNullableAnyOf(Object? anyOf) {
  final items = _extractAnyOfItems(anyOf);
  if (items.length != 2) {
    return null;
  }

  final nullItems = items.where(_isNullSchema).toList();
  if (nullItems.length != 1) {
    return null;
  }

  for (final item in items) {
    if (!_isNullSchema(item)) {
      return item;
    }
  }

  return null;
}

bool _isNullSchema(Map<String, dynamic> schema) {
  final typeValue = schema['type'];
  if (typeValue is String) {
    return typeValue == 'null';
  }
  if (typeValue is List) {
    return typeValue.contains('null') && typeValue.length == 1;
  }
  return false;
}

bool _isValidDartIdentifier(String value) {
  final regex = RegExp(r'^[a-zA-Z_$][a-zA-Z0-9_$]*$');
  return regex.hasMatch(value);
}

String _normalizeEnumMemberName({
  required String rawName,
  required Object value,
}) {
  final trimmed = rawName.trim();
  if (trimmed.isEmpty) {
    return 'value${value.toString()}';
  }

  if (_looksLikeDartIdentifier(trimmed)) {
    return trimmed;
  }

  final camel = toCamelCase(trimmed);
  if (camel.isNotEmpty && _isValidDartIdentifier(camel)) {
    return camel;
  }

  final fallback = toCamelCase(value.toString());
  if (fallback.isNotEmpty && _isValidDartIdentifier(fallback)) {
    return fallback;
  }

  return 'value${value.toString()}';
}

bool _looksLikeDartIdentifier(String value) {
  if (value.isEmpty) {
    return false;
  }
  if (RegExp(r'^\d').hasMatch(value)) {
    return false;
  }
  if (RegExp(r'[\s\-\./]').hasMatch(value)) {
    return false;
  }
  return true;
}
