import 'package:flutter_test/flutter_test.dart';

import 'package:bad_gym_member_intelligence/studio_editor/studio_ai_copilot.dart';

void main() {
  test('inAppAgentOnline defaults to false and resets with engine state', () {
    final engine = StudioAiCopilotEngine.instance;
    engine.resetForTest();

    expect(engine.inAppAgentOnline, isFalse);
    expect(engine.bridgeOnline, isFalse);
    expect(engine.bridgeProbing, isFalse);

    engine.resetForTest();
    expect(engine.inAppAgentOnline, isFalse);
  });
}
