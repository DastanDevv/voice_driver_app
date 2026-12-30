import 'package:flutter_test/flutter_test.dart';
import 'package:voice_driver_mobile/core/semantic/command_executor.dart';
import 'package:voice_driver_mobile/core/semantic/semantic_command_runner.dart';
import 'package:voice_driver_mobile/core/voice/voice_command_coordinator.dart';
import 'package:voice_driver_mobile/core/voice/voice_service.dart';
import 'package:voice_driver_mobile/features/tasks/data/task_repository_impl.dart';
import 'package:voice_driver_mobile/features/tasks/presentation/cubit/task_cubit.dart';

class _FakeVoiceService implements VoiceService {
  int startCount = 0;
  void Function()? endWithoutResult;

  @override
  Future<bool> init() async => true;

  @override
  Future<void> startListening(
    void Function(String text) onResult, {
    void Function(String partial)? onPartial,
    void Function()? onEndedWithoutResult,
  }) async {
    startCount++;
    endWithoutResult = onEndedWithoutResult;
  }

  @override
  Future<void> stopListening() async {}

  @override
  Future<void> speak(String text) async {}
}

void main() {
  late _FakeVoiceService voice;
  late VoiceCommandCoordinator coordinator;

  setUp(() {
    voice = _FakeVoiceService();
    coordinator = VoiceCommandCoordinator(
      voice: voice,
      runner: SemanticCommandRunner(
        executor: CommandExecutor(TaskCubit(InMemoryTaskRepository())),
      ),
    );
  });

  tearDown(() => coordinator.dispose());

  Future<void> waitRestart() =>
      Future<void>.delayed(const Duration(milliseconds: 900));

  test('wake-word перезапускается после каждой тишины', () async {
    await coordinator.enableWakeWord();
    expect(voice.startCount, 1);

    voice.endWithoutResult!();
    await waitRestart();
    expect(voice.startCount, 2);

    voice.endWithoutResult!();
    await waitRestart();
    expect(voice.startCount, 3);
  });

  test('выключенный wake-word не перезапускается после тишины', () async {
    await coordinator.enableWakeWord();
    await coordinator.disableWakeWord();
    voice.endWithoutResult!();
    await waitRestart();
    expect(voice.startCount, 1);
  });

  test('тишина при удержании кнопки сбрасывает listening', () async {
    await coordinator.handlePointerDown();
    expect(coordinator.listening.value, isTrue);
    voice.endWithoutResult!();
    expect(coordinator.listening.value, isFalse);
  });
}
