import { StrictMode } from "react"
import { createRoot } from "react-dom/client"
import "./styles/index.css"
import { App } from "./app"
import { createApp } from "./create-app"

createRoot(document.getElementById("root")!).render(
  <StrictMode>
    <App app={createApp()} />
  </StrictMode>
)
