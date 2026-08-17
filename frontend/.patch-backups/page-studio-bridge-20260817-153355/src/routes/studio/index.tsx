import { createFileRoute } from "@tanstack/react-router";
import { StudioApp } from "../../studio";

export const Route = createFileRoute("/studio/")({
  component: StudioPage,
});

function StudioPage() {
  return <StudioApp />;
}
