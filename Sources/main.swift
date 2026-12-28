// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Gonzalo Valenzuela

import Foundation

// ES: El mismo ejecutable sirve de agente (sin interfaz) y de app con ventana.
// EN: The same executable works as the agent (no interface) and as the windowed app.
if CommandLine.arguments.contains("--agent") {
    exit(Agent.run())
}
NoSpotlightApp.main()
