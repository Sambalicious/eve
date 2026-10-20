import { StrictMode } from "react"
import { createRoot } from "react-dom/client"
import "@fontsource-variable/geist"
import "@fontsource-variable/bricolage-grotesque/opsz.css"
import "./styles/index.css"
import { App } from "./app"
import { createApp } from "./create-app"

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <App app={createApp()} />
  </StrictMode>
)
