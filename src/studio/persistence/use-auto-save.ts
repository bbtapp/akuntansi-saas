import {
  scheduleAutoSave,
  cancelAutoSave,
} from "./auto-save.service";

export function useAutoSave() {

  return {

    schedule: scheduleAutoSave,

    cancel: cancelAutoSave,

  };

}
