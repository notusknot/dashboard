//go:build !linux

package server

import "time"

// bootTime is unknown off Linux; the info panel then omits uptime.
func bootTime() time.Time { return time.Time{} }
