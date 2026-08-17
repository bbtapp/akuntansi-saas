export interface HistoryState<T = unknown> {
  past: T[];
  present: T | null;
  future: T[];
}
