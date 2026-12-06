package main

import (
	"fmt"
	"os"
	"os/exec"
)

func gitApply(patch string, args ...string) *exec.Cmd {
	command := append([]string{"-C", "Clash.Meta", "apply"}, args...)
	return exec.Command("git", append(command, "../patches/"+patch)...)
}

func apply(patch string) error {
	if _, err := os.Stat("Clash.Meta/.git"); err != nil {
		return fmt.Errorf("run from core/ after git submodule update --init --recursive: %w", err)
	}
	applied := func() bool { return gitApply(patch, "--reverse", "--check").Run() == nil }
	if applied() {
		return nil
	}
	if out, err := gitApply(patch).CombinedOutput(); err != nil && !applied() {
		return fmt.Errorf("cannot apply %s to Clash.Meta; check the pinned revision and local edits: %w\n%s", patch, err, out)
	}
	return nil
}

func main() {
	for _, patch := range []string{"usage-quota.patch", "local-destinations.patch"} {
		if err := apply(patch); err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
	}
}
