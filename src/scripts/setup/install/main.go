// Install the user-level Glacé Shell dotfiles without embedding a home path.
// This is the Go port of src/scripts/setup/install.sh.
package main

import (
	"fmt"
	"io/fs"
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
	// execDir = <repo>/src/scripts/setup/install
	// Subir 4 niveles: install -> setup -> scripts -> src -> <repo>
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
		sddmThemeRoot = "/usr/share/sddm/themes"
	}

	installRoot := filepath.Join(configHome, "glace-sddm")
	serviceDir := filepath.Join(configHome, "systemd", "user")
	themeDir := filepath.Join(sddmThemeRoot, "glace-sddm")
	systemdServiceDir := "/usr/lib/systemd/user"
	sddmConfPath := "/etc/sddm.conf"
	binInstallPath := "/usr/bin/glace-ipc"

	copyTree := func(src, dst string) error {
		info, err := os.Stat(src)
		if err != nil {
			if os.IsNotExist(err) {
				return nil
			}
			return err
		}
		if !info.IsDir() {
			return nil
		}
		if err := os.MkdirAll(dst, 0o755); err != nil {
			return err
		}
		return filepath.WalkDir(src, func(path string, d fs.DirEntry, err error) error {
			if err != nil {
				return err
			}
			rel, err := filepath.Rel(src, path)
			if err != nil {
				return err
			}
			target := filepath.Join(dst, rel)
			if d.IsDir() {
				return os.MkdirAll(target, 0o755)
			}
			data, err := os.ReadFile(path)
			if err != nil {
				return err
			}
			return os.WriteFile(target, data, 0o644)
		})
	}

	copyFile := func(src, dst string) error {
		data, err := os.ReadFile(src)
		if err != nil {
			return err
		}
		return os.WriteFile(dst, data, 0o644)
	}

	fileExists := func(path string) bool {
		_, err := os.Stat(path)
		return err == nil
	}

	os.MkdirAll(installRoot, 0o755)
	os.MkdirAll(serviceDir, 0o755)

	fmt.Printf("Installing Glacé Shell dotfiles in %s\n", installRoot)

	// src/ contains the installable assets (metadata.desktop, theme.conf,
	// kxkbrc, systemd/, scripts/, quickshell/, sddm/, etc.)
	copyTree(filepath.Join(rootDir, "src"), installRoot)

	// Systemd user service.
	srcService := filepath.Join(rootDir, "src", "systemd", "glace-ipc.service")
	dstService := filepath.Join(serviceDir, "glace-ipc.service")
	if err := copyFile(srcService, dstService); err != nil {
		fmt.Fprintf(os.Stderr, "could not install systemd service: %v\n", err)
		os.Exit(1)
	}

	// XKB layout configuration: preserve existing user config instead of
	// overwriting it.
	srcKxkbrc := filepath.Join(rootDir, "src", "kxkbrc")
	dstKxkbrc := filepath.Join(configHome, "kxkbrc")
	if fileExists(srcKxkbrc) && !fileExists(dstKxkbrc) {
		if err := copyFile(srcKxkbrc, dstKxkbrc); err != nil {
			fmt.Fprintf(os.Stderr, "could not install kxkbrc: %v\n", err)
			os.Exit(1)
		}
		if err := os.WriteFile(filepath.Join(installRoot, ".kxkbrc-installed"), []byte{}, 0o644); err != nil {
			fmt.Fprintf(os.Stderr, "could not write kxkbrc marker: %v\n", err)
			os.Exit(1)
		}
		fmt.Println("XKB layout configuration installed.")
	}

	// SDDM theme.
	os.MkdirAll(themeDir, 0o755)
	copyTree(filepath.Join(rootDir, "src", "sddm"), filepath.Join(themeDir, "sddm"))
	if err := copyFile(filepath.Join(rootDir, "src", "metadata.desktop"), filepath.Join(themeDir, "metadata.desktop")); err != nil {
		fmt.Fprintf(os.Stderr, "could not install metadata.desktop: %v\n", err)
		os.Exit(1)
	}
	if err := copyFile(filepath.Join(rootDir, "src", "theme.conf"), filepath.Join(themeDir, "theme.conf")); err != nil {
		fmt.Fprintf(os.Stderr, "could not install theme.conf: %v\n", err)
		os.Exit(1)
	}

	// System-level installation: backend binary, systemd service, and SDDM config.
	// These require root privileges; if the user is not root, we warn but continue.
	binSrc := filepath.Join(rootDir, "src", "scripts", "modules", "ipc", "target", "release", "glace-ipc")
	if err := runSudoCmd("install", "-m", "0755", binSrc, binInstallPath); err != nil {
		fmt.Fprintf(os.Stderr, "warning: could not install %s to %s (run with sudo): %v\n", binSrc, binInstallPath, err)
	} else {
		fmt.Printf("Installed backend IPC binary to %s\n", binInstallPath)
	}

	if err := runSudoCmd("install", "-m", "0644",
		filepath.Join(rootDir, "src", "systemd", "glace-ipc.service"),
		filepath.Join(systemdServiceDir, "glace-ipc.service"),
	); err != nil {
		fmt.Fprintf(os.Stderr, "warning: could not install systemd service: %v\n", err)
	} else {
		fmt.Printf("Installed systemd service to %s\n", systemdServiceDir)
	}

	sddmConf := fmt.Sprintf("[Theme]\nThemeDir=%s\nCurrent=glace-sddm\n", sddmThemeRoot)
	if err := runSudoWriteFile(sddmConfPath, []byte(sddmConf), 0o644); err != nil {
		fmt.Fprintf(os.Stderr, "warning: could not write %s: %v\n", sddmConfPath, err)
	} else {
		fmt.Printf("Wrote SDDM configuration to %s\n", sddmConfPath)
	}

	skipService := os.Getenv("GLACE_SHELL_SKIP_SERVICE") == "1"
	if skipService {
		fmt.Println("Service activation skipped.")
	} else if _, err := exec.LookPath("systemctl"); err == nil {
		exec.Command("systemctl", "--user", "daemon-reload").Run()
		if err := exec.Command("systemctl", "--user", "enable", "--now", "glace-ipc.service").Run(); err != nil {
			fmt.Fprintln(os.Stderr, "Could not start the IPC service; enable it from your user session later.")
		} else {
			fmt.Println("Glacé Shell IPC service enabled.")
		}
	} else {
		fmt.Fprintln(os.Stderr, "systemd user services are unavailable; install the service manually if needed.")
	}
		
	postInstall := filepath.Join(execDir, "post-install.sh")
	if fileExists(postInstall) {
		if err := exec.Command("sh", postInstall).Run(); err != nil {
			fmt.Fprintf(os.Stderr, "warning: post-install script failed: %v\n", err)
		} else {
			fmt.Println("Post-installation job completed.")
		}
	} else {
		fmt.Fprintln(os.Stderr, "warning: post-install script is not present at", postInstall)
	}

	fmt.Printf("SDDM theme installed in %s\n", themeDir)
	fmt.Println("Set ThemeDir=$SDDM_THEME_ROOT and Current=glace-sddm in the SDDM configuration.")
}

// runSudoCmd executes a command with sudo. If sudo is not available or the
// command fails, it returns the error so the caller can decide how to handle it.
func runSudoCmd(args ...string) error {
	cmd := exec.Command("sudo", args...)
	cmd.Stdout = nil
	cmd.Stderr = nil
	return cmd.Run()
}

// runSudoWriteFile writes content to a path requiring root privileges.
// It writes to a temporary file first, then uses sudo to move it into place.
func runSudoWriteFile(path string, content []byte, perm os.FileMode) error {
	tmpFile, err := os.CreateTemp("", "glace-install-*")
	if err != nil {
		return err
	}
	tmpPath := tmpFile.Name()
	if err := tmpFile.Chmod(perm); err != nil {
		tmpFile.Close()
		os.Remove(tmpPath)
		return err
	}
	if _, err := tmpFile.Write(content); err != nil {
		tmpFile.Close()
		os.Remove(tmpPath)
		return err
	}
	if err := tmpFile.Close(); err != nil {
		os.Remove(tmpPath)
		return err
	}
	defer os.Remove(tmpPath)

	if err := runSudoCmd("mv", tmpPath, path); err != nil {
		return err
	}
	return nil
}
