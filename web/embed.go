// Package web contiene los recursos públicos del servidor.
package web

import "embed"

// files incluye solo los recursos públicos enumerados.
//
//go:embed index.html style.css
var files embed.FS

// Files devuelve una vista de solo lectura de los recursos públicos.
func Files() embed.FS { return files }
