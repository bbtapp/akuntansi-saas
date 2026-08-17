import type { EngineManifest } from "../manifests"

export class EngineCatalog {

  private readonly manifests =
    new Map<string, EngineManifest>()

  register(
    manifest: EngineManifest
  ): void {

    this.manifests.set(
      manifest.id,
      manifest
    )
  }

  registerMany(
    manifests: EngineManifest[]
  ): void {

    for (const manifest of manifests) {
      this.register(manifest)
    }
  }

  unregister(
    id: string
  ): void {

    this.manifests.delete(id)
  }

  get(
    id: string
  ): EngineManifest | undefined {

    return this.manifests.get(id)
  }

  has(
    id: string
  ): boolean {

    return this.manifests.has(id)
  }

  getAll(): EngineManifest[] {

    return [...this.manifests.values()]
  }

  clear(): void {

    this.manifests.clear()
  }
}
