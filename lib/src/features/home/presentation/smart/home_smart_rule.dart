import 'home_smart_action.dart';
import 'home_smart_context.dart';

abstract class HomeSmartRule {
  const HomeSmartRule();

  /// A unique identifier for the rule.
  String get id;

  /// Lower numbers are higher priority (evaluated first).
  int get priority;

  /// Evaluates the context and returns a [HomeSmartAction] if the rule applies,
  /// or null if the rule does not apply.
  HomeSmartAction? evaluate(HomeSmartContext context);
}
