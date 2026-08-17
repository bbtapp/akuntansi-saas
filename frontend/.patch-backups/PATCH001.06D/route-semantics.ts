/**
 * Canonical navigation path semantics.
 *
 * A path is active when:
 *
 * 1. pathname exactly equals path, or
 * 2. pathname is a descendant separated by "/".
 *
 * This intentionally prevents prefix collisions:
 *
 * /sales        -> /sales/orders   true
 * /sales        -> /sales-report   false
 * /inventory    -> /inventory/x    true
 * /              -> /anything      false
 */

export function isNavigationPathActive(
  pathname: string,
  path: string,
): boolean {
  if (pathname === path) {
    return true
  }

  if (path === "/") {
    return false
  }

  return pathname.startsWith(
    `${path}/`,
  )
}
