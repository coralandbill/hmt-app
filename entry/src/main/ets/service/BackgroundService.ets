import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { common, wantAgent } from '@kit.AbilityKit';

export class BackgroundService {
  private static taskId: number = -1;

  static async start(context: common.UIAbilityContext): Promise<void> {
    const info: wantAgent.WantAgentInfo = {
      wants: [
        {
          bundleName: context.abilityInfo.bundleName,
          abilityName: context.abilityInfo.name
        }
      ],
      actionType: wantAgent.OperationType.START_ABILITY,
      requestCode: 0
    };
    const agent = await wantAgent.getWantAgent(info);
    try {
      const request = new backgroundTaskManager.ContinuousTaskRequest();
      request.backgroundTaskModes = [backgroundTaskManager.BackgroundTaskMode.MODE_DATA_TRANSFER];
      request.backgroundTaskSubmodes = [backgroundTaskManager.BackgroundTaskSubmode.SUBMODE_NORMAL_NOTIFICATION];
      request.wantAgent = agent;
      const task = await backgroundTaskManager.startBackgroundRunning(context, request);
      BackgroundService.taskId = task.continuousTaskId ?? -1;
    } catch (e) {
      await backgroundTaskManager.startBackgroundRunning(
        context,
        backgroundTaskManager.BackgroundMode.DATA_TRANSFER,
        agent
      );
      BackgroundService.taskId = -1;
    }
  }

  static update(context: common.UIAbilityContext, percent: number): void {
    if (BackgroundService.taskId < 0) {
      return;
    }
    try {
      backgroundTaskManager.updateDataTransferProgress(context, {
        continuousTaskId: BackgroundService.taskId,
        progressInfo: {
          title: '号源监听',
          fileName: '正在轮询号源',
          progressValue: percent,
          isMute: true
        }
      });
    } catch (e) {
    }
  }

  static async stop(context: common.UIAbilityContext): Promise<void> {
    try {
      if (BackgroundService.taskId >= 0) {
        await backgroundTaskManager.stopBackgroundRunning(context, BackgroundService.taskId);
      } else {
        await backgroundTaskManager.stopBackgroundRunning(context);
      }
    } catch (e) {
    }
    BackgroundService.taskId = -1;
  }
}
