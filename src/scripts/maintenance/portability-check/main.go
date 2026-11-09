// Portability check verifies that dotfiles do not depend on a developer's
// home or checkout path. It scans the repository for hardcoded user or
// installation paths and reports them as failures.
package main

import (
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
)

// prohibitedPatterns are substrings that must not appear in repository files.
// Kernel-provided interfaces and localhost endpoints are valid dependencies;
// they are not paths to a checkout or a particular user.
var prohibitedPatterns = []string{
	"file:///usr/",
	"file:///home/",
	"/home/",
	"/root/",
	"/Users/",
	"/opt/",
	"/usr/local/",
	"/usr/share/sddm/themes/glace-sddm/",
	"~/",
}

// excludedNames are file or directory names to skip during the scan.
var excludedNames = map[string]bool{
	".git": true,
}

// pycPatterns matches generated Python bytecode files that must not be stored.
var pycPatterns = []string{".pyc", ".pyo"}

func main() {
	root := "."
	if len(os.Args) > 1 {
		root = os.Args[1]
	}

	// Resolve to an absolute path for consistent reporting.
	absRoot, err := filepath.Abs(root)
	if err != nil {
		fmt.Fprintf(os.Stderr, "portability check: cannot resolve root %q: %v\n", root, err)
		os.Exit(1)
	}

	failed := false

	// 1. Scan for prohibited path patterns.
	if err := scanForProhibitedPaths(absRoot, &failed); err != nil {
		fmt.Fprintf(os.Stderr, "portability check: %v\n", err)
		os.Exit(1)
	}

	// 2. Check for generated Python bytecode.
	if err := checkBytecode(absRoot, &failed); err != nil {
		fmt.Fprintf(os.Stderr, "portability check: %v\n", err)
		os.Exit(1)
	}

	if failed {
		fmt.Fprintln(os.Stderr, "Portability check failed: remove hardcoded user or installation paths.")
		os.Exit(1)
	}

	fmt.Println("Portability check passed: no personal or fixed installation paths found.")
}

func scanForProhibitedPaths(root string, failed *bool) error {
	err := filepath.WalkDir(root, func(path string, d os.DirEntry, err error) error {
		if err != nil {
			return err
		}

		// Skip .git directory entirely.
		if d.IsDir() {
			if excludedNames[d.Name()] {
				return filepath.SkipDir
			}
			return nil
		}

		// Skip generated Python bytecode.
		name := d.Name()
		for _, ext := range pycPatterns {
			if strings.HasSuffix(name, ext) {
				return nil
			}
		}

		// Read file content and search for prohibited patterns.
		data, err := os.ReadFile(path)
		if err != nil {
			// If we cannot read a file, report it but do not fail the check.
			fmt.Fprintf(os.Stderr, "portability check: could not inspect %s: %v\n", path, err)
			*failed = true
			return nil
		}

		content := string(data)
		relPath, _ := filepath.Rel(root, path)

		for _, pattern := range prohibitedPatterns {
			if strings.Contains(content, pattern) {
				fmt.Fprintf(os.Stderr, "portability check: %s contains non-portable path %q\n", relPath, pattern)
				*failed = true
				break
			}
		}

		return nil
	})
	return err
}

func checkBytecode(root string, failed *bool) error {
	var found []byte
	err := filepath.WalkDir(root, func(path string, d os.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if d.IsDir() {
			if excludedNames[d.Name()] {
				return filepath.SkipDir
			}
			return nil
		}
		name := d.Name()
		for _, ext := range pycPatterns {
			if strings.HasSuffix(name, ext) {
				found = append(found, []byte(path+"\n")...)
				return nil
			}
		}
		return nil
	})
	if err != nil {
		return err
	}

	if len(found) > 0 {
		fmt.Fprintf(os.Stderr, "Generated Python bytecode must not be stored in the dotfiles:\n%s", string(found))
		*failed = true
	}
	return nil
}

var _ = regexp.MustCompile // placeholder para futura mejora con regex si es necesario
