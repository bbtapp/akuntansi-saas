let timer: ReturnType<typeof setTimeout> | null = null;

export function scheduleAutoSave(
  callback: () => Promise<void>,
  delay = 1000,
): void {

  if (timer) {
    clearTimeout(timer);
  }

  timer = setTimeout(async () => {

    timer = null;

    await callback();

  }, delay);

}

export function cancelAutoSave(): void {

  if (!timer) {
    return;
  }

  clearTimeout(timer);

  timer = null;

}
