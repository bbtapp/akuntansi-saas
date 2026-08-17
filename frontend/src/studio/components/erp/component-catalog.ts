export interface StudioComponentDefinition {
  type: string
  name: string
  category: string
  description: string
  defaultProps: Record<string, unknown>
}

export const studioComponentCatalog: StudioComponentDefinition[] = [
  {
    type: "Section",
    name: "Section",
    category: "Layout",
    description: "Responsive layout section",
    defaultProps: {
      columns: 1,
      gap: 16,
      padding: 16,
    },
  },

  {
    type: "TextBlock",
    name: "Text",
    category: "Content",
    description: "Text content",
    defaultProps: { text: "Teks baru" },
  },
  {
    type: "Badge",
    name: "Badge",
    category: "Content",
    description: "Status badge",
    defaultProps: { text: "Active" },
  },
  {
    type: "Divider",
    name: "Divider",
    category: "Layout",
    description: "Section divider",
    defaultProps: {},
  },
  {
    type: "CustomerSelector",
    name: "Customer",
    category: "Transaction",
    description: "Customer selector",
    defaultProps: {
      label: "Pelanggan",
      value: "Pilih pelanggan...",
    },
  },
  {
    type: "TransactionInfo",
    name: "Transaction Info",
    category: "Transaction",
    description: "Transaction metadata",
    defaultProps: {
      date: "12 Agustus 2026",
      warehouse: "Gudang Utama",
    },
  },
  {
    type: "ProductTable",
    name: "Product Table",
    category: "Transaction",
    description: "Transaction items",
    defaultProps: {
      title: "Detail Barang",
    },
  },
  {
    type: "PaymentPanel",
    name: "Payment",
    category: "Transaction",
    description: "Payment panel",
    defaultProps: {
      method: "Transfer Bank",
    },
  },
  {
    type: "TransactionSummary",
    name: "Summary",
    category: "Transaction",
    description: "Transaction totals",
    defaultProps: {
      total: "Rp0",
    },
  },
  {
    type: "ActionBar",
    name: "Action Bar",
    category: "Action",
    description: "Page actions",
    defaultProps: {
      primary: "Simpan",
    },
  },
]
