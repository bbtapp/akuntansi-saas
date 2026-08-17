# Selection Engine v1.0

Status:
- FROZEN

## Single Source of Truth

Selection Engine adalah satu-satunya sumber data untuk objek yang sedang dipilih.

Engine lain TIDAK BOLEH lagi memiliki logika seleksi sendiri.

## Allowed

SelectionState.current
SelectionState.previous
SelectionState.items
SelectionState.mode
SelectionState.source

## Deprecated

Explorer.selectedId
Preview.selectedComponentId

Status:
Compatibility Layer

## Migration Rule

Semua komponen baru WAJIB menggunakan:

useSelection()

dan TIDAK BOLEH membaca:

explorer.selectedId

atau

preview.selectedComponentId

secara langsung.

## Future

Compatibility Layer akan dihapus pada Phase berikutnya
setelah seluruh Studio selesai dimigrasikan.

