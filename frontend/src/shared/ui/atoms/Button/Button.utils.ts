export function getButtonDisabled(
  disabled?: boolean,
  loading?: boolean
) {
  return Boolean(disabled || loading)
}