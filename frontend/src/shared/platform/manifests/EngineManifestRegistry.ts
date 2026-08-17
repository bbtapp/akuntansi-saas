import type { EngineManifest } from "./EngineManifest"

export class EngineManifestRegistry {

  private readonly manifests =
    new Map<string, EngineManifest>()

  register(manifest: EngineManifest): void {
    this.manifests.set(manifest.id, manifest)
  }

  unregister(id: string): void {
    this.manifests.delete(id)
  }

  get(id: string): EngineManifest | undefined {
    return this.manifests.get(id)
  }

  getAll(): EngineManifest[] {
    return [...this.manifests.values()]
  }

  has(id: string): boolean {
    return this.manifests.has(id)
  }

  clear(): void {
    this.manifests.clear()
  }
}
