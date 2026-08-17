import type { PreviewComponent } from "../types";

export type ERPTemplateId =
  | "sales-transaction"
  | "sales-return"
  | "purchase-transaction"
  | "master-data"
  | "report";

export interface ERPTemplate {
  id: ERPTemplateId;
  name: string;
  description: string;
  category: string;
  components: PreviewComponent[];
}

function node(
  id: string,
  type: string,
  props: Record<string, unknown> = {},
  children: PreviewComponent[] = [],
): PreviewComponent {
  return {
    id,
    type,
    props,
    children,
  };
}

const sales: PreviewComponent[] = [
  node(
    "sales-page",
    "ERPPage",
    {
      title: "Transaksi Penjualan",
      subtitle: "Sales Transaction",
    },
    [
      node("sales-header", "TransactionHeader", {
        title: "Transaksi Penjualan",
        number: "INV-2026-000125",
        status: "Draft",
      }),

      node("sales-customer", "CustomerSelector", {
        label: "Pelanggan",
        value: "PT Maju Jaya",
        creditLimit: "Rp50.000.000",
        receivable: "Rp12.500.000",
      }),

      node("sales-info", "TransactionInfo", {
        date: "12 Agustus 2026",
        warehouse: "Gudang Utama",
        salesman: "Salesman",
        paymentTerm: "30 Hari",
      }),

      node("sales-items", "ProductTable", {
        title: "Detail Barang",
        columns: [
          "Barang",
          "Qty",
          "Harga",
          "Diskon",
          "Pajak",
          "Total",
        ],
        items: [
          {
            product: "Laptop ASUS",
            qty: 2,
            price: "Rp8.500.000",
            discount: "5%",
            tax: "PPN 11%",
            total: "Rp17.000.000",
          },
          {
            product: "Monitor 24\"",
            qty: 1,
            price: "Rp1.750.000",
            discount: "0%",
            tax: "PPN 11%",
            total: "Rp1.750.000",
          },
        ],
      }),

      node("sales-payment", "PaymentPanel", {
        method: "Transfer Bank",
        paid: "Rp0",
        due: "Rp18.750.000",
      }),

      node("sales-summary", "TransactionSummary", {
        subtotal: "Rp18.750.000",
        discount: "Rp850.000",
        tax: "Rp1.969.000",
        total: "Rp19.869.000",
      }),

      node("sales-actions", "ActionBar", {
        primary: "Simpan Transaksi",
        secondary: "Simpan Draft",
        cancel: "Batal",
      }),
    ],
  ),
];

const purchase: PreviewComponent[] = [
  node(
    "purchase-page",
    "ERPPage",
    {
      title: "Transaksi Pembelian",
      subtitle: "Purchase Transaction",
    },
    [
      node("purchase-header", "TransactionHeader", {
        title: "Transaksi Pembelian",
        number: "PUR-2026-000041",
        status: "Draft",
      }),

      node("purchase-supplier", "CustomerSelector", {
        label: "Supplier",
        value: "PT Supplier Indonesia",
        creditLimit: "Rp100.000.000",
        receivable: "Rp0",
      }),

      node("purchase-info", "TransactionInfo", {
        date: "12 Agustus 2026",
        warehouse: "Gudang Utama",
        salesman: "Purchasing",
        paymentTerm: "30 Hari",
      }),

      node("purchase-items", "ProductTable", {
        title: "Detail Barang",
        columns: [
          "Barang",
          "Qty",
          "Harga",
          "Diskon",
          "Pajak",
          "Total",
        ],
        items: [
          {
            product: "Laptop ASUS",
            qty: 10,
            price: "Rp7.900.000",
            discount: "3%",
            tax: "PPN 11%",
            total: "Rp79.000.000",
          },
        ],
      }),

      node("purchase-summary", "TransactionSummary", {
        subtotal: "Rp79.000.000",
        discount: "Rp2.370.000",
        tax: "Rp8.429.300",
        total: "Rp85.059.300",
      }),

      node("purchase-actions", "ActionBar", {
        primary: "Simpan Pembelian",
        secondary: "Simpan Draft",
        cancel: "Batal",
      }),
    ],
  ),
];

const master: PreviewComponent[] = [
  node(
    "master-page",
    "ERPPage",
    {
      title: "Master Data Barang",
      subtitle: "Reusable Master Data",
    },
    [
      node("master-header", "TransactionHeader", {
        title: "Master Data Barang",
        number: "MASTER",
        status: "Active",
      }),

      node("master-filter", "FilterBar", {
        search: "Cari barang...",
        filters: [
          "Kategori",
          "Merk",
          "Status",
          "Gudang",
        ],
      }),

      node("master-table", "ProductTable", {
        title: "Daftar Barang",
        columns: [
          "Kode",
          "Barang",
          "Kategori",
          "Stok",
          "Harga",
          "Status",
        ],
        items: [
          {
            product: "BRG-001",
            qty: 120,
            price: "Rp8.500.000",
            discount: "-",
            tax: "-",
            total: "Aktif",
          },
          {
            product: "BRG-002",
            qty: 45,
            price: "Rp1.750.000",
            discount: "-",
            tax: "-",
            total: "Aktif",
          },
        ],
      }),

      node("master-actions", "ActionBar", {
        primary: "+ Tambah Data",
        secondary: "Import",
        cancel: "Export",
      }),
    ],
  ),
];

const report: PreviewComponent[] = [
  node(
    "report-page",
    "ERPPage",
    {
      title: "Laporan Penjualan",
      subtitle: "Sales Report",
    },
    [
      node("report-filter", "FilterBar", {
        search: "Cari...",
        filters: [
          "Tanggal",
          "Pelanggan",
          "Salesman",
          "Gudang",
        ],
      }),

      node("report-summary", "TransactionSummary", {
        subtotal: "Rp425.000.000",
        discount: "Rp12.500.000",
        tax: "Rp45.375.000",
        total: "Rp457.875.000",
      }),

      node("report-table", "ProductTable", {
        title: "Data Penjualan",
        columns: [
          "Tanggal",
          "Invoice",
          "Pelanggan",
          "Qty",
          "Total",
        ],
        items: [
          {
            product: "12/08/2026 • INV-00125",
            qty: 12,
            price: "PT Maju Jaya",
            discount: "-",
            tax: "-",
            total: "Rp19.869.000",
          },
          {
            product: "12/08/2026 • INV-00124",
            qty: 8,
            price: "CV Sentosa",
            discount: "-",
            tax: "-",
            total: "Rp12.450.000",
          },
        ],
      }),
    ],
  ),
];

const salesReturn: PreviewComponent[] = [
  node("sales-return-page", "ERPPage", { title: "Retur Penjualan", subtitle: "Sales Return" }, [
    node("sales-return-header", "TransactionHeader", { title: "Retur Penjualan", number: "RET-2026-000001", status: "Draft" }),
    node("sales-return-customer", "CustomerSelector", { label: "Pelanggan", value: "PT Maju Jaya", creditLimit: "Rp50.000.000", receivable: "Rp12.500.000" }),
    node("sales-return-info", "TransactionInfo", { date: "17 Agustus 2026", warehouse: "Gudang Utama", salesman: "Salesman", paymentTerm: "Referensi Invoice", reason: "Barang rusak / tidak sesuai", reference: "INV-2026-000125" }),
    node("sales-return-items", "ProductTable", { title: "Barang Retur", columns: ["Barang", "Qty Retur", "Harga", "Diskon", "Pajak", "Total Retur"], items: [{ product: "Laptop ASUS", qty: 1, price: "Rp8.500.000", discount: "5%", tax: "PPN 11%", total: "Rp8.075.000" }, { product: "Monitor ASUS", qty: 1, price: "Rp2.500.000", discount: "-", tax: "PPN 11%", total: "Rp2.500.000" }] })
  ])
];

export const erpTemplates: ERPTemplate[] = [
  {
    id: "sales-transaction",
    name: "Sales Transaction",
    description: "Template transaksi penjualan lengkap.",
    category: "Transaction",
    components: sales,
  },
  {
    id: "sales-return",
    name: "Sales Return",
    description: "Template retur penjualan.",
    category: "Transaction",
    components: salesReturn,
  },
  {
    id: "purchase-transaction",
    name: "Purchase Transaction",
    description: "Template transaksi pembelian.",
    category: "Transaction",
    components: purchase,
  },
  {
    id: "master-data",
    name: "Master Data",
    description: "Template reusable untuk master data.",
    category: "Master",
    components: master,
  },
  {
    id: "report",
    name: "Report",
    description: "Template laporan dengan filter.",
    category: "Report",
    components: report,
  },
];

export function getERPTemplate(
  id: ERPTemplateId,
): ERPTemplate {
  return (
    erpTemplates.find(
      (template) => template.id === id,
    ) ?? erpTemplates[0]
  );
}
