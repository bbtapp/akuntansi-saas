import {
  Component,
  type ErrorInfo,
  type ReactNode,
} from "react";

export interface PanelErrorBoundaryProps {
  children: ReactNode;
  fallback?: ReactNode;
}

interface State {
  hasError: boolean;
}

export class PanelErrorBoundary
  extends Component<
    PanelErrorBoundaryProps,
    State
  > {

  state: State = {
    hasError: false,
  };

  static getDerivedStateFromError(): State {
    return {
      hasError: true,
    };
  }

  componentDidCatch(
    error: Error,
    info: ErrorInfo,
  ): void {

    console.error(
      "[Panel Error]",
      error,
      info,
    );

  }

  render() {

    if (this.state.hasError) {

      return (
        this.props.fallback ??
        <>Panel failed to render.</>
      );

    }

    return this.props.children;

  }

}
