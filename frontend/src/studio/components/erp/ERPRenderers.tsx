import type {
  ComponentType,
  ReactNode,
} from "react";

import { RenderNode } from "../preview/RenderNode";

import type {
  PreviewRendererProps,
} from "../preview/registry/component-registry";

function Card({
  children,
  className = "",
}: {
  children: ReactNode;
  className?: string;
}) {
  return (
    <div
      className={`rounded-xl border bg-card p-4 shadow-sm ${className}`}
    >
      {children}
    </div>
  );
}

function Label({
  children,
}: {
  children: ReactNode;
}) {
  return (
    <div className="mb-1 text-xs font-medium text-muted-foreground">
      {children}
    </div>
  );
}

export function ERPPageRenderer({
  node,
}: PreviewRendererProps) {
  return (
    <div className="min-h-full space-y-4 rounded-2xl bg-muted/30 p-5">
      <div>
        <div className="text-xl font-bold tracking-tight">
          {String(node.props.title ?? "ERP Page")}
        </div>

        <div className="text-xs text-muted-foreground">
          {String(node.props.subtitle ?? "")}
        </div>
      </div>

      <div className="space-y-4">
        {node.children.map((child) => (
          <RenderNode
            key={child.id}
            node={child}
          />
        ))}
      </div>
    </div>
  );
}

export function TransactionHeaderRenderer({
  node,
}: PreviewRendererProps) {
  return (
    <Card>
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <div className="text-sm font-semibold">
            {String(node.props.title ?? "Transaksi")}
          </div>

          <div className="text-xs text-muted-foreground">
            {String(node.props.number ?? "-")}
          </div>
        </div>

        <span className="rounded-full bg-amber-500/10 px-3 py-1 text-xs font-medium text-amber-700 dark:text-amber-300">
          {String(node.props.status ?? "Draft")}
        </span>
      </div>
    </Card>
  );
}

export function CustomerSelectorRenderer({
  node,
}: PreviewRendererProps) {
  return (
    <Card>
      <Label>
        {String(node.props.label ?? "Pelanggan")}
      </Label>

      <div className="flex items-center justify-between rounded-lg border bg-background px-3 py-2">
        <span className="text-sm font-medium">
          {String(node.props.value ?? "Pilih...")}
        </span>

        <span className="text-muted-foreground">
          ⌄
        </span>
      </div>

      <div className="mt-3 grid grid-cols-2 gap-3 text-xs">
        <div className="rounded-lg bg-muted/50 p-2">
          <div className="text-muted-foreground">
            Limit Kredit
          </div>

          <div className="mt-1 font-semibold">
            {String(node.props.creditLimit ?? "-")}
          </div>
        </div>

        <div className="rounded-lg bg-muted/50 p-2">
          <div className="text-muted-foreground">
            Piutang
          </div>

          <div className="mt-1 font-semibold">
            {String(node.props.receivable ?? "-")}
          </div>
        </div>
      </div>
    </Card>
  );
}

export function TransactionInfoRenderer({
  node,
}: PreviewRendererProps) {
  const fields = [
    ["Tanggal", node.props.date],
    ["Gudang", node.props.warehouse],
    ["Salesman", node.props.salesman],
    ["Termin", node.props.paymentTerm],
  ];

  return (
    <Card>
      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        {fields.map(([label, value]) => (
          <div key={String(label)}>
            <Label>{String(label)}</Label>

            <div className="rounded-lg border bg-background px-3 py-2 text-sm">
              {String(value ?? "-")}
            </div>
          </div>
        ))}
      </div>
    </Card>
  );
}

export function ProductTableRenderer({
  node,
}: PreviewRendererProps) {
  const columns = Array.isArray(node.props.columns)
    ? node.props.columns.map(String)
    : [];

  const items = Array.isArray(node.props.items)
    ? node.props.items as Array<Record<string, unknown>>
    : [];

  return (
    <Card className="overflow-hidden p-0">
      <div className="flex items-center justify-between border-b px-4 py-3">
        <div className="text-sm font-semibold">
          {String(node.props.title ?? "Detail")}
        </div>

        <button
          type="button"
          className="rounded-lg bg-primary px-3 py-2 text-xs font-medium text-primary-foreground"
        >
          + Tambah
        </button>
      </div>

      <div className="overflow-x-auto">
        <table className="w-full min-w-[700px] text-xs">
          <thead>
            <tr className="border-b bg-muted/40">
              {columns.map((column) => (
                <th
                  key={column}
                  className="px-3 py-2 text-left font-semibold"
                >
                  {column}
                </th>
              ))}
            </tr>
          </thead>

          <tbody>
            {items.map((item, index) => (
              <tr
                key={index}
                className="border-b last:border-0"
              >
                <td className="px-3 py-3 font-medium">
                  {String(item.product ?? "-")}
                </td>

                <td className="px-3 py-3">
                  {String(item.qty ?? "-")}
                </td>

                <td className="px-3 py-3">
                  {String(item.price ?? "-")}
                </td>

                <td className="px-3 py-3">
                  {String(item.discount ?? "-")}
                </td>

                <td className="px-3 py-3">
                  {String(item.tax ?? "-")}
                </td>

                <td className="px-3 py-3 font-semibold">
                  {String(item.total ?? "-")}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </Card>
  );
}

export function PaymentPanelRenderer({
  node,
}: PreviewRendererProps) {
  return (
    <Card>
      <div className="mb-3 text-sm font-semibold">
        Pembayaran
      </div>

      <div className="grid gap-3 sm:grid-cols-2">
        <div>
          <Label>Metode Pembayaran</Label>

          <div className="rounded-lg border bg-background px-3 py-2 text-sm">
            {String(node.props.method ?? "-")}
          </div>
        </div>

        <div>
          <Label>Sudah Dibayar</Label>

          <div className="rounded-lg border bg-background px-3 py-2 text-sm">
            {String(node.props.paid ?? "Rp0")}
          </div>
        </div>
      </div>
    </Card>
  );
}

export function TransactionSummaryRenderer({
  node,
}: PreviewRendererProps) {
  return (
    <Card>
      <div className="ml-auto max-w-sm space-y-2 text-sm">
        <div className="flex justify-between">
          <span className="text-muted-foreground">
            Subtotal
          </span>
          <span>
            {String(node.props.subtotal ?? "-")}
          </span>
        </div>

        <div className="flex justify-between">
          <span className="text-muted-foreground">
            Diskon
          </span>
          <span>
            {String(node.props.discount ?? "-")}
          </span>
        </div>

        <div className="flex justify-between">
          <span className="text-muted-foreground">
            Pajak
          </span>
          <span>
            {String(node.props.tax ?? "-")}
          </span>
        </div>

        <div className="flex justify-between border-t pt-3 text-base font-bold">
          <span>Grand Total</span>
          <span>
            {String(node.props.total ?? "-")}
          </span>
        </div>
      </div>
    </Card>
  );
}

export function ActionBarRenderer({
  node,
}: PreviewRendererProps) {
  return (
    <div className="flex flex-wrap justify-end gap-2">
      <button
        type="button"
        className="rounded-lg border px-4 py-2 text-sm"
      >
        {String(node.props.cancel ?? "Batal")}
      </button>

      <button
        type="button"
        className="rounded-lg border px-4 py-2 text-sm"
      >
        {String(node.props.secondary ?? "Draft")}
      </button>

      <button
        type="button"
        className="rounded-lg bg-primary px-4 py-2 text-sm font-medium text-primary-foreground"
      >
        {String(node.props.primary ?? "Simpan")}
      </button>
    </div>
  );
}

export function FilterBarRenderer({
  node,
}: PreviewRendererProps) {
  const filters = Array.isArray(node.props.filters)
    ? node.props.filters.map(String)
    : [];

  return (
    <Card>
      <div className="flex flex-wrap gap-2">
        <div className="min-w-[220px] flex-1 rounded-lg border bg-background px-3 py-2 text-sm text-muted-foreground">
          🔎 {String(node.props.search ?? "Cari...")}
        </div>

        {filters.map((filter) => (
          <button
            key={filter}
            type="button"
            className="rounded-lg border bg-background px-3 py-2 text-sm"
          >
            {filter} ▾
          </button>
        ))}
      </div>
    </Card>
  );
}



export function TextBlockRenderer({
  node,
}: PreviewRendererProps) {
  return (
    <Card>
      <div className="text-sm leading-6">
        {String(node.props.text ?? "Teks")}
      </div>
    </Card>
  );
}

export function BadgeRenderer({
  node,
}: PreviewRendererProps) {
  return (
    <Card>
      <span className="inline-flex rounded-full bg-primary/10 px-3 py-1 text-xs font-semibold text-primary">
        {String(node.props.text ?? "Active")}
      </span>
    </Card>
  );
}

export function DividerRenderer() {
  return (
    <div className="px-1 py-2">
      <div className="border-t" />
    </div>
  );
}

import { SectionRenderer, ColumnRenderer } from "./LayoutRenderer";

export const rendererMap: Record<
  string,
  ComponentType<PreviewRendererProps>
> = {
  Section: SectionRenderer,
  Column: ColumnRenderer,

  ERPPage: ERPPageRenderer,
  TextBlock: TextBlockRenderer,
  Badge: BadgeRenderer,
  Divider: DividerRenderer,
  TransactionHeader: TransactionHeaderRenderer,
  CustomerSelector: CustomerSelectorRenderer,
  TransactionInfo: TransactionInfoRenderer,
  ProductTable: ProductTableRenderer,
  PaymentPanel: PaymentPanelRenderer,
  TransactionSummary: TransactionSummaryRenderer,
  ActionBar: ActionBarRenderer,
  FilterBar: FilterBarRenderer,
};
