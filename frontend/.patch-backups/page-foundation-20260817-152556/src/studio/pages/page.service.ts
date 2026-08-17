import type { ERPTemplate } from "../templates/erp-templates";
import { clonePreviewTree } from "./page-clone.service";
import type { StudioPage } from "./page.types";

function slugify(value: string): string {
  return value
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "");
}

export interface CreateBlankPageInput {
  name: string;
  slug?: string;
  module?: string;
  icon?: string;
  status?: string;
}

export interface CreateTemplatePageInput extends CreateBlankPageInput {
  template: ERPTemplate;
}

export function createBlankPage(
  input: CreateBlankPageInput,
): StudioPage {
  const name = input.name.trim();

  if (!name) {
    throw new Error("Page name is required");
  }

  return {
    id: crypto.randomUUID(),
    name,
    slug: input.slug?.trim() || slugify(name),
    module: input.module ?? "",
    icon: input.icon ?? "",
    status: input.status ?? "active",
    creationMode: "blank",
    templateId: null,
    componentTree: [],
  };
}

export function createPageFromTemplate(
  input: CreateTemplatePageInput,
): StudioPage {
  const name = input.name.trim();

  if (!name) {
    throw new Error("Page name is required");
  }

  return {
    id: crypto.randomUUID(),
    name,
    slug: input.slug?.trim() || slugify(name),
    module: input.module ?? "",
    icon: input.icon ?? "",
    status: input.status ?? "active",
    creationMode: "template",
    templateId: input.template.id,
    componentTree: clonePreviewTree(input.template.components),
  };
}
