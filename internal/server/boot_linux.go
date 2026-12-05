package server

import (
	"syscall"
	"time"
)

// bootTime is when the host booted, for the info panel's uptime. It uses
// sysinfo(2) rather than /proc/uptime, which the NixOS module's ProcSubset=pid
// hardening hides.
func bootTime() time.Time {
	var si syscall.Sysinfo_t
	if syscall.Sysinfo(&si) != nil {
		return time.Time{}
	}
	return time.Now().Add(-time.Duration(si.Uptime) * time.Second).Truncate(time.Minute)
}
