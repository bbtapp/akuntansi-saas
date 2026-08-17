import type {
  StudioWindow,
  WindowState,
} from "./window.types";

export class WindowService {

  focusWindow(
    state: WindowState,
    windowId: string,
  ): WindowState {

    return {

      ...state,

      activeWindowId: windowId,

      windows: state.windows.map((window) => ({

        ...window,

        focused: window.id === windowId,

      })),

    };

  }

  addWindow(
    state: WindowState,
    window: StudioWindow,
  ): WindowState {

    return {

      ...state,

      windows: [...state.windows, window],

      activeWindowId: window.id,

    };

  }

  removeWindow(
    state: WindowState,
    windowId: string,
  ): WindowState {

    return {

      ...state,

      windows: state.windows.filter(
        (window) => window.id !== windowId,
      ),

      activeWindowId:
        state.activeWindowId === windowId
          ? null
          : state.activeWindowId,

    };

  }

}
