import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

typedef UiIssue = ({String rule, int offset, int length});

void main() {
  final sources = Directory('lib').listSync(recursive: true).whereType<File>().where((file) {
    final path = file.path.replaceAll('\\', '/');
    return path.endsWith('.dart') &&
        !path.endsWith('.g.dart') &&
        !path.endsWith('.freezed.dart') &&
        !path.contains('/generated/');
  }).toList()..sort((left, right) => left.path.compareTo(right.path));

  for (final file in sources) {
    final parsed = parseString(content: file.readAsStringSync(), path: file.path);
    for (final issue in checkUi(file.path, parsed.unit)) {
      final location = parsed.lineInfo.getLocation(issue.offset);
      stderr.writeln('${file.path}:${location.lineNumber}:${location.columnNumber} ${issue.rule}');
      exitCode = 1;
    }
  }
}

List<UiIssue> checkUi(String path, CompilationUnit unit) {
  final widgets = unit.declarations.whereType<ClassDeclaration>().where((declaration) {
    final parent = declaration.extendsClause?.superclass.name.lexeme;
    return declaration.abstractKeyword == null && (parent == 'Widget' || parent?.endsWith('Widget') == true);
  }).toList();
  final visitor = _UiVisitor();
  for (final widget in widgets.skip(1)) {
    visitor.report('one_widget_per_file', widget);
  }

  final normalizedPath = path.replaceAll('\\', '/');
  if (widgets.isNotEmpty || normalizedPath.contains('/presentation/') || normalizedPath.endsWith('/app/router.dart')) {
    unit.accept(visitor);
  }
  return visitor.issues;
}

class _UiVisitor extends RecursiveAstVisitor<void> {
  static const _typography = {'fontSize', 'letterSpacing', 'wordSpacing'};
  static const _spacing = {'spacing', 'runSpacing', 'mainAxisSpacing', 'crossAxisSpacing'};
  static const _insets = {'EdgeInsets', 'EdgeInsetsDirectional'};
  static const _identifiers = {'Key', 'ValueKey', 'ObjectKey', 'PageStorageKey', 'SemanticsIdentifier'};
  static final _route = RegExp(r'^/[a-z0-9_/:.-]*$');
  static final _copy = RegExp(r'[\p{L}\p{N}]', unicode: true);

  final issues = <UiIssue>[];

  void report(String rule, AstNode node) => issues.add((rule: rule, offset: node.offset, length: node.length));

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    final text = node.value;
    if (!_identifiers.contains(_enclosingCall(node)) &&
        _copy.hasMatch(text) &&
        !(_route.hasMatch(text) &&
            const {'GoRouter', 'GoRoute', 'go', 'push', 'pushReplacement'}.contains(_enclosingCall(node))) &&
        !const {'X', 'O'}.contains(text) &&
        node.thisOrAncestorOfType<Directive>() == null &&
        node.thisOrAncestorOfType<Annotation>() == null) {
      report('localize_ui_copy', node);
    }
    super.visitSimpleStringLiteral(node);
  }

  @override
  void visitStringInterpolation(StringInterpolation node) {
    if (!_identifiers.contains(_enclosingCall(node)) &&
        node.elements.whereType<InterpolationString>().any((element) => _copy.hasMatch(element.value))) {
      report('localize_ui_copy', node);
    }
    super.visitStringInterpolation(node);
  }

  @override
  void visitNamedArgument(NamedArgument node) {
    final label = node.name.lexeme;
    final expression = node.argumentExpression;
    if (_isNumericConstant(expression)) {
      if (_typography.contains(label)) {
        report('use_typography_token', expression);
      }
      final constructor = _enclosingCall(node);
      if (_spacing.contains(label) ||
          _insets.contains(constructor) ||
          (constructor == 'SizedBox' && const {'width', 'height', 'dimension'}.contains(label))) {
        report('use_spacing_token', expression);
      }
    }
    super.visitNamedArgument(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final type = _constructorName(node);
    _checkSpacingArguments(type, node.argumentList);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    _checkSpacingArguments(_invocationName(node), node.argumentList);
    super.visitMethodInvocation(node);
  }

  void _checkSpacingArguments(String type, ArgumentList arguments) {
    if (!_insets.contains(type) && type != 'Gap') return;
    for (final argument in arguments.arguments) {
      // Named arguments are covered by visitNamedArgument.
      if (argument is Expression && _isNumericConstant(argument)) report('use_spacing_token', argument);
    }
  }

  String? _enclosingCall(AstNode node) => switch (node.thisOrAncestorOfType<ArgumentList>()?.parent) {
    final InstanceCreationExpression expression => _constructorName(expression),
    final MethodInvocation invocation => _invocationName(invocation),
    _ => null,
  };

  String _constructorName(InstanceCreationExpression node) {
    final type = node.constructorName.type;
    final prefix = type.importPrefix?.name.lexeme;
    return _insets.contains(prefix) || prefix == 'SizedBox' ? prefix! : type.name.lexeme;
  }

  String _invocationName(MethodInvocation node) {
    final target = node.target;
    final name = target is SimpleIdentifier ? target.name : null;
    return _insets.contains(name) || name == 'SizedBox' ? name! : node.methodName.name;
  }

  bool _isNumericConstant(Expression expression) => switch (expression) {
    IntegerLiteral() || DoubleLiteral() => true,
    PrefixExpression(:final operand) => _isNumericConstant(operand),
    ParenthesizedExpression(:final expression) => _isNumericConstant(expression),
    BinaryExpression(:final leftOperand, :final rightOperand) =>
      _isNumericConstant(leftOperand) && _isNumericConstant(rightOperand),
    _ => false,
  };
}
