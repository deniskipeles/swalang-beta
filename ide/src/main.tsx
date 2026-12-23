import { createRoot } from "react-dom/client";

import App from "./App";
import { setupMonaco } from "./lib/monaco";
import "./styles.css";

setupMonaco();

const container = document.getElementById("root");
if (!container) {
  throw new Error("#root element is missing from index.html");
}

createRoot(container).render(<App />);
