import { createFileRoute } from "@tanstack/react-router";
import { PageManager } from "../../studio/pages/PageManager";

export const Route = createFileRoute("/page-manager/")({
  component: PageManager,
});
