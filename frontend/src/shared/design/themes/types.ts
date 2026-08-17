export interface Theme {
  name: string

  colors: {
    primary: string
    primaryForeground: string

    secondary: string
    secondaryForeground: string

    background: string
    surface: string

    border: string

    success: string
    warning: string
    danger: string
    info: string

    text: {
      primary: string
      secondary: string
      muted: string
    }
  }
}