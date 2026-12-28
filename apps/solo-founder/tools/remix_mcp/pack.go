package main

import (
	"archive/zip"
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"maps"
	"os"
	"reflect"
	"regexp"
	"slices"
	"strings"
	"unicode"
	"unicode/utf8"
)

// Keep these limits aligned with pack_archive.gd. No ZIP is extracted to disk.
const (
	maxArchive  = 3 << 20
	maxExpanded = 6 << 20
	maxDoc      = 256 << 10
	maxEntries  = 144
)

var modelName = regexp.MustCompile(`^models/[a-zA-Z0-9_-]{1,64}\.json$`)
var document = regexp.MustCompile(`^([a-z]+\.json|[A-Z_]+\.txt|START_HERE\.md)$`)

type starter struct {
	zip   []byte
	files map[string]string
}

func loadStarter(path string) (*starter, error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer file.Close()
	data, err := io.ReadAll(io.LimitReader(file, maxArchive+1))
	if err != nil || len(data) > maxArchive {
		return nil, fmt.Errorf("use the original starter ZIP (up to 3 MiB)")
	}
	reader, err := zip.NewReader(bytes.NewReader(data), int64(len(data)))
	if err != nil || len(reader.File) > maxEntries {
		return nil, fmt.Errorf("invalid starter ZIP")
	}
	s := &starter{zip: data, files: make(map[string]string)}
	total := 0
	for _, entry := range reader.File {
		key := entry.Name
		if _, seen := s.files[key]; seen || !(document.MatchString(key) || modelName.MatchString(key)) ||
			!entry.Mode().IsRegular() || entry.UncompressedSize64 > maxDoc {
			return nil, fmt.Errorf("unexpected entry in starter ZIP: %q", key)
		}
		part, err := entry.Open()
		if err != nil {
			return nil, err
		}
		body, err := io.ReadAll(io.LimitReader(part, maxDoc+1))
		part.Close()
		total += len(body)
		if err != nil || total > maxExpanded || len(body) > maxDoc || !utf8.Valid(body) ||
			(strings.HasSuffix(key, ".json") && !json.Valid(body)) {
			return nil, fmt.Errorf("invalid starter contents in %q", key)
		}
		s.files[key] = string(body)
	}
	var manifest struct {
		Format  string
		Version int
		Name    string
	}
	if json.Unmarshal([]byte(s.files["manifest.json"]), &manifest) != nil ||
		manifest.Format != "solo-founder" || manifest.Version != 1 || manifest.Name != "Solo Founder Starter" ||
		s.files["START_HERE.md"] == "" || s.files["profile.json"] == "" {
		return nil, fmt.Errorf("expected the built-in Solo Founder Starter.zip")
	}
	return s, nil
}

type remix struct {
	Name  string                    `json:"name" jsonschema:"Pack title with 1 to 60 characters"`
	Files map[string]map[string]any `json:"files" jsonschema:"Map of starter JSON filenames to the requested JSON objects, for example profile.json with founder Rae. Omit manifest.json. Use complete new or replacement models in models/."`
}

// Match CustomPack._merge for ordinary settings. Arrays replace the original
// list. The game checks gameplay constraints and referenced assets in Preview.
func checkPatch(path string, base, patch map[string]any) error {
	for key, v := range patch {
		want, ok := base[key]
		if !ok || reflect.TypeOf(v) != reflect.TypeOf(want) {
			return fmt.Errorf("check the field name and type of %s.%s against the starter", path, key)
		}
		if child, ok := v.(map[string]any); ok {
			if err := checkPatch(path+"."+key, want.(map[string]any), child); err != nil {
				return err
			}
		}
	}
	return nil
}

func (s *starter) pack(input remix) ([]byte, error) {
	if strings.TrimSpace(input.Name) == "" || utf8.RuneCountInString(input.Name) > 60 ||
		strings.IndexFunc(input.Name, unicode.IsControl) >= 0 {
		return nil, fmt.Errorf("use a single line of 1 to 60 characters for the pack name")
	}
	if len(input.Files) == 0 || len(input.Files) >= maxEntries {
		return nil, fmt.Errorf("include 1 to %d JSON files", maxEntries-1)
	}
	var buf bytes.Buffer
	writer := zip.NewWriter(&buf)
	total := 0
	write := func(key string, obj map[string]any) error {
		body, err := json.Marshal(obj)
		total += len(body)
		if err != nil || len(body) > maxDoc || total > maxExpanded {
			return fmt.Errorf("check %s and keep each JSON document within 256 KiB, 6 MiB total", key)
		}
		part, err := writer.Create(key)
		if err != nil {
			return err
		}
		_, err = part.Write(body)
		return err
	}
	if err := write("manifest.json", map[string]any{"format": "solo-founder", "version": 1, "name": input.Name}); err != nil {
		return nil, err
	}
	seen := map[string]bool{"manifest.json": true}
	for _, key := range slices.Sorted(maps.Keys(input.Files)) {
		doc := input.Files[key]
		model := modelName.MatchString(key)
		fold := strings.ToLower(key)
		if seen[fold] || doc == nil || (!model && (s.files[key] == "" || !strings.HasSuffix(key, ".json"))) {
			return nil, fmt.Errorf("use a distinct starter JSON path or models/name.json, excluding manifest.json: %q", key)
		}
		seen[fold] = true
		if !model && key != "animations.json" {
			var defaults map[string]any
			if err := json.Unmarshal([]byte(s.files[key]), &defaults); err != nil {
				return nil, err
			}
			if err := checkPatch(key, defaults, doc); err != nil {
				return nil, err
			}
		}
		if err := write(key, doc); err != nil {
			return nil, err
		}
	}
	if err := writer.Close(); err != nil {
		return nil, err
	}
	if buf.Len() > maxArchive {
		return nil, fmt.Errorf("the compressed ZIP must fit in 3 MiB")
	}
	return buf.Bytes(), nil
}
