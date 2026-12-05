package main

import (
	"fmt"
	"os"
	"os/exec"
)

func gitApply(args ...string) *exec.Cmd {
	command := append([]string{"-C", "Clash.Meta", "apply"}, args...)
	return exec.Command("git", append(command, "../patches/usage-quota.patch")...)
}

func apply() error {
	if _, err := os.Stat("Clash.Meta/.git"); err != nil {
		return fmt.Errorf("run from core/ after git submodule update --init --recursive: %w", err)
	}
	applied := func() bool { return gitApply("--reverse", "--check").Run() == nil }
	if applied() {
		return nil
	}
	if out, err := gitApply().CombinedOutput(); err != nil && !applied() {
		return fmt.Errorf("cannot apply usage-quota.patch to Clash.Meta; check the pinned revision and local edits: %w\n%s", err, out)
	}
	return nil
}

func main() {
	if err := apply(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
