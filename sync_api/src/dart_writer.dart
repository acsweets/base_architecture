import './schema.dart';
import './utils.dart';

/// 继承信息。
class InheritanceSpec {
  const InheritanceSpec({
    required this.baseClassName,
    required this.baseFields,
  });

  final String baseClassName;
  final List<FieldSpec> baseFields;
}

/// 生成 Freezed 类的顶层代码。
///
/// 使用 Freezed 3.0 的 Classic classes 语法。
/// 当 [inheritanceSpec] 不为空时，生成将父类字段合并到当前类。
void writeFreezedClassTopLevel({
  required StringBuffer buffer,
  required String className,
  required List<FieldSpec> fields,
  InheritanceSpec? inheritanceSpec,
}) {
  final implementsBaseClass = inheritanceSpec != null
      ? ' implements ${inheritanceSpec.baseClassName}'
      : '';

  // 使用 Classic classes 语法生成 Freezed 类。
  // 这里特意禁用了 copyWith 方法，以便实现 freezed 类之间的继承关系。
  buffer.writeln('@Freezed(copyWith: false)');
  buffer.writeln('@JsonSerializable()');
  buffer.writeln(
    'class $className with ${freezedMixinName(className)}$implementsBaseClass {',
  );

  // 合并所有字段：父类字段 + 当前类字段。
  final allFields = inheritanceSpec != null
      ? [...inheritanceSpec.baseFields, ...fields]
      : fields;

  // 生成构造函数。
  _writeClassicConstructor(
    buffer: buffer,
    className: className,
    allFields: allFields,
  );

  // 生成字段声明（都需要 @override）。
  _writeClassicFields(buffer: buffer, fields: allFields);

  buffer.writeln('');
  buffer.writeln('  factory $className.fromJson(Map<String, Object?> json) =>');
  buffer.writeln('      _\$${className}FromJson(json);');
  buffer.writeln('');

  if (inheritanceSpec != null) {
    buffer.writeln('  @override');
  }

  buffer.writeln(
    '  Map<String, Object?> toJson() => _\$${className}ToJson(this);',
  );
  buffer.writeln('}');
  buffer.writeln('');

  // 通过 extension 实现 copyWith 方法，这样可以避免 freezed 类之间的继承冲突。
  if (allFields.isNotEmpty) {
    buffer.writeln('extension ${className}CopyWith on $className {');
    buffer.writeln('  $className copyWith({');

    for (final field in allFields) {
      final type = '${field.dartType}?';
      buffer.writeln('    $type ${field.name},');
    }

    buffer.writeln('  }) {');
    buffer.writeln('    return $className(');

    for (final field in allFields) {
      buffer.writeln(
        '      ${field.name}: ${field.name} ?? this.${field.name},',
      );
    }

    buffer.writeln('    );');
    buffer.writeln('  }');
    buffer.writeln('}');
  }
}

/// 生成 Classic classes 风格的构造函数。
void _writeClassicConstructor({
  required StringBuffer buffer,
  required String className,
  required List<FieldSpec> allFields,
}) {
  // 收集所有构造函数参数。
  final allParams = <String>[];

  // 添加所有字段参数。
  for (final field in allFields) {
    final requiredKeyword =
        field.isRequired && field.defaultValueLiteral == null
        ? 'required '
        : '';
    if (field.defaultValueLiteral != null) {
      allParams.add('    this.${field.name} = ${field.defaultValueLiteral}');
    } else {
      allParams.add('    ${requiredKeyword}this.${field.name}');
    }
  }

  if (allParams.isEmpty) {
    buffer.writeln('  const $className();');
  } else {
    buffer.writeln('  const $className({');
    buffer.writeln('${allParams.join(',\n')},');
    buffer.writeln('  });');
  }
  buffer.writeln('');
}

/// 生成 Classic classes 风格的字段声明。
void _writeClassicFields({
  required StringBuffer buffer,
  required List<FieldSpec> fields,
}) {
  for (final field in fields) {
    // 注释。
    if (field.description != null && field.description!.trim().isNotEmpty) {
      for (final line in field.description!.trim().split('\n')) {
        buffer.writeln('  /// ${line.trim()}');
      }
    }

    // JsonKey 注解。
    final jsonKeyAnnotation = <String, String>{};
    if (field.jsonKey != field.name) {
      jsonKeyAnnotation['name'] = "'${field.jsonKey}'";
    }
    if (field.isEnum) {
      jsonKeyAnnotation['unknownEnumValue'] = '${field.dartType}.\$default';
    }
    if (jsonKeyAnnotation.isNotEmpty) {
      final parts = jsonKeyAnnotation.entries
          .map((e) => "${e.key}: ${e.value}")
          .join(', ');
      buffer.writeln('  @JsonKey($parts)');
    }

    // 字段声明。
    final type = field.dartType + (field.isNullable ? '?' : '');
    buffer.writeln('  @override');
    buffer.writeln('  final $type ${field.name};');
    buffer.writeln('');
  }
}

/// 生成 Freezed union 类的顶层代码。
void writeFreezedUnionClassTopLevel({
  required StringBuffer buffer,
  required UnionSchemaSpec spec,
}) {
  buffer.writeln(
    "@Freezed(unionKey: '${spec.unionKey}', fallbackUnion: '\\\$invalid')",
  );
  buffer.writeln(
    'sealed class ${spec.className} with ${freezedMixinName(spec.className)} {',
  );

  for (final variant in spec.variants) {
    buffer.writeln("  @FreezedUnionValue('${variant.unionValue}')");
    buffer.writeln(
      '  const factory ${spec.className}.${variant.factoryName}({',
    );
    for (final field in variant.fields) {
      writeFieldTopLevel(buffer, field);
    }
    buffer.writeln('  }) = ${variant.className};');
    buffer.writeln('');
  }

  buffer.writeln("  @FreezedUnionValue('\\\\\\\$invalid')");
  buffer.writeln(
    '  const factory ${spec.className}.\$invalid() = ${spec.className}\$Invalid;',
  );
  buffer.writeln('');
  buffer.writeln(
    '  factory ${spec.className}.fromJson(Map<String, Object?> json) =>',
  );
  buffer.writeln('      _\$${spec.className}FromJson(json);');
  buffer.writeln('}');
  buffer.writeln('');
}

/// 生成 Enum 顶层代码。
void writeEnumTopLevel({
  required StringBuffer buffer,
  required EnumSchemaSpec spec,
}) {
  final title = spec.title?.trim() ?? '';
  final description = spec.description?.trim() ?? '';

  if (title.isNotEmpty) {
    buffer.writeln('/// $title');
  }
  if (description.isNotEmpty) {
    for (final line in description.split('\n')) {
      if (line.trim().isEmpty) {
        continue;
      }
      buffer.writeln('/// ${line.trim()}');
    }
  }

  buffer.writeln("@JsonEnum(valueField: 'value')");
  buffer.writeln('enum ${spec.className} {');

  for (final item in spec.values) {
    final comment = _enumValueComment(item);
    if (comment != null) {
      for (final line in comment.split('\n')) {
        if (line.trim().isEmpty) {
          continue;
        }
        buffer.writeln('  /// ${line.trim()}');
      }
    }
    buffer.writeln('  ${item.name}(${dartLiteral(item.value)}),');
  }

  buffer.writeln('  ;');
  buffer.writeln('');
  buffer.writeln('  const ${spec.className}(this.value);');
  buffer.writeln('  final ${spec.valueType} value;');
  buffer.writeln('');
  buffer.writeln(
    '  static const ${spec.className} \$default = '
    '${spec.className}.${spec.defaultMemberName};',
  );
  buffer.writeln('}');
  buffer.writeln('');
}

String? _enumValueComment(EnumValueSpec item) {
  final rawName = item.rawName.trim();
  final description = item.description?.trim() ?? '';
  if (rawName.isEmpty && description.isEmpty) {
    return null;
  }
  if (description.isEmpty) {
    return rawName;
  }
  if (rawName.isEmpty) {
    return description;
  }
  return '$rawName：$description';
}

/// 生成字段定义。
void writeFieldTopLevel(StringBuffer buffer, FieldSpec field) {
  if (field.description != null && field.description!.trim().isNotEmpty) {
    for (final line in field.description!.trim().split('\n')) {
      buffer.writeln('    /// ${line.trim()}');
    }
  }

  final jsonKeyAnnotation = <String, String>{};

  if (field.jsonKey != field.name) {
    jsonKeyAnnotation['name'] = "'${field.jsonKey}'";
  }

  if (field.isEnum) {
    jsonKeyAnnotation['unknownEnumValue'] = '${field.dartType}.\$default';
  }

  if (jsonKeyAnnotation.isNotEmpty) {
    final parts = jsonKeyAnnotation.entries
        .map((e) => "${e.key}: ${e.value}")
        .join(', ');
    buffer.writeln('    @JsonKey($parts)');
  }

  if (field.defaultValueLiteral != null) {
    buffer.writeln('    @Default(${field.defaultValueLiteral})');
  }

  final type = field.dartType + (field.isNullable ? '?' : '');
  final requiredKeyword = field.isRequired && field.defaultValueLiteral == null
      ? 'required '
      : '';
  buffer.writeln('    $requiredKeyword$type ${field.name},');
  buffer.writeln('');
}
