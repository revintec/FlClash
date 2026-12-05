//go:build !(darwin || linux) || android

package core

import "os"

func shareUsageFile(*os.File) error { return nil }

func initOwnership(homeDir string) {}

func scheduleReclaimOwnership() {}

func reclaimDirOwnership(path string) {}
