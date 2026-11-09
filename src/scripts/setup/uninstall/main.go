// Remove the user-level Glacé Shell installation.
// This is the Go port of src/scripts/setup/uninstall.sh.
package main

import (
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
)

func main() {
	if os.Getenv("HOME") == "" {
		fmt.Fprintln(os.Stderr, "HOME must be set.")
		os.Exit(1)
	}

	execPath, err := os.Executable()
	if err != nil {
		fmt.Fprintf(os.Stderr, "cannot get executable path: %v\n", err)
		os.Exit(1)
	}
	execDir := filepath.Dir(execPath)
	// execDir = <repo>/src/scripts/setup/uninstall
	// Subir 4 niveles: uninstall -> setup -> scripts -> src -> <repo>
	rootDir := filepath.Dir(filepath.Dir(filepath.Dir(filepath.Dir(execDir))))

	configHome := os.Getenv("XDG_CONFIG_HOME")
	if configHome == "" {
		configHome = filepath.Join(os.Getenv("HOME"), ".config")
	}
	dataHome := os.Getenv("XDG_DATA_HOME")
	if dataHome == "" {
		dataHome = filepath.Join(os.Getenv("HOME"), ".local", "share")
	}
	sddmThemeRoot := os.Getenv("SDDM_THEME_ROOT")
	if sddmThemeRoot == "" {
		sddmThemeRoot = filepath.Join(dataHome, "sddm", "themes")
	}

	installRoot := filepath.Join(configHome, "glace-sddm")
	serviceDir := filepath.Join(configHome, "systemd", "user")
	themeDir := filepath.Join(sddmThemeRoot, "glace-sddm")

	fileExists := func(path string) bool {
		_, err := os.Stat(path)
		return err == nil
	}

	skipService := os.Getenv("GLACE_SHELL_SKIP_SERVICE") != "1"
	if skipService {
		if _, err := exec.LookPath("systemctl"); err == nil {
			exec.Command("systemctl", "--user", "disable", "--now", "glace-ipc.service").Run()
			exec.Command("systemctl", "--user", "daemon-reload").Run()
		}
	}

	os.Remove(filepath.Join(serviceDir, "glace-ipc.service"))

	marker := filepath.Join(installRoot, ".kxkbrc-installed")
	if fileExists(marker) {
		os.Remove(filepath.Join(configHome, "kxkbrc"))
	}

	os.RemoveAll(installRoot)
	os.RemoveAll(themeDir)

	fmt.Println("Glacé Shell user configuration and SDDM theme removed.")
	_ = rootDir
	_ = err
}
