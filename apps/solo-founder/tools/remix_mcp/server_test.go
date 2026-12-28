package main

import (
	"archive/zip"
	"bytes"
	"context"
	"encoding/json"
	"io"
	"net/http/httptest"
	"os"
	"os/exec"
	"strings"
	"testing"
	"time"

	"github.com/modelcontextprotocol/go-sdk/mcp"
)

// The client launches the actual command and verifies the MCP handshake,
// guide, exact starter bytes, pagination, refusal and generated attachment.
func TestStdio(t *testing.T) {
	source, err := loadStarter(defaultStarter)
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(t.Context(), 45*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, "go", "run", ".", "-starter", defaultStarter)
	cmd.Stderr = os.Stderr
	client := mcp.NewClient(&mcp.Implementation{Name: "remix-test", Version: "1.0.0"}, nil)
	session, err := client.Connect(ctx, &mcp.CommandTransport{Command: cmd}, nil)
	if err != nil {
		t.Fatal(err)
	}
	defer session.Close()
	got, err := session.ReadResource(ctx, &mcp.ReadResourceParams{URI: starterURI})
	if err != nil || len(got.Contents) != 1 || !bytes.Equal(got.Contents[0].Blob, source.zip) {
		t.Fatalf("starter resource mismatch: %v", err)
	}
	call := func(tool string, args map[string]any, wantError bool) []mcp.Content {
		t.Helper()
		result, err := session.CallTool(ctx, &mcp.CallToolParams{Name: tool, Arguments: args})
		if err != nil {
			t.Fatal(err)
		}
		if result.IsError != wantError {
			t.Fatalf("unexpected %s result: %v", tool, result.Content[0])
		}
		return result.Content
	}
	guide := call("glowbom_remix_guide", map[string]any{"includeStarter": true}, false)
	if !strings.Contains(guide[0].(*mcp.TextContent).Text, source.files["START_HERE.md"]) ||
		!bytes.Equal(guide[1].(*mcp.EmbeddedResource).Resource.Blob, source.zip) {
		t.Fatal("guide did not contain current starter instructions and bytes")
	}
	for _, name := range []string{"GAMEPLAY.txt", "profile.json", "models/cat.json"} {
		var text []rune
		for {
			part := call("glowbom_read_template", map[string]any{"name": name, "offset": len(text)}, false)
			text = append(text, []rune(part[0].(*mcp.TextContent).Text)...)
			if len(part) == 1 {
				break
			}
		}
		if string(text) != source.files[name] {
			t.Fatalf("mismatch reading %s", name)
		}
	}
	call("glowbom_read_template", map[string]any{"name": "../go.mod"}, true)
	call("glowbom_read_template", map[string]any{"name": "profile.json", "offset": -1}, true)
	call("glowbom_make_remix", map[string]any{"name": "Invalid", "files": map[string]any{"script.gd": map[string]any{}}}, true)
	result := call("glowbom_make_remix", map[string]any{"name": "New founder", "files": map[string]any{"profile.json": map[string]any{"founder": "Rae"}}}, false)
	content := result[1].(*mcp.EmbeddedResource).Resource
	if content.MIMEType != "application/zip" || content.URI != remixURI {
		t.Fatal("expected a ZIP resource")
	}
	reader, err := zip.NewReader(bytes.NewReader(content.Blob), int64(len(content.Blob)))
	if err != nil {
		t.Fatal(err)
	}
	if len(reader.File) != 2 {
		t.Fatal("unexpected archive contents")
	}
	expected := map[string]string{"manifest.json": "New founder", "profile.json": "Rae"}
	for _, entry := range reader.File {
		part, err := entry.Open()
		if err != nil {
			t.Fatal(err)
		}
		body, err := io.ReadAll(part)
		part.Close()
		if err != nil || !json.Valid(body) || expected[entry.Name] == "" || !strings.Contains(string(body), expected[entry.Name]) {
			t.Fatalf("incorrect %s: %s", entry.Name, body)
		}
	}
}

func TestRejectUnsafeOrInvalidFiles(t *testing.T) {
	s, err := loadStarter(defaultStarter)
	if err != nil {
		t.Fatal(err)
	}
	for _, files := range []map[string]map[string]any{
		{}, {"manifest.json": {}}, {"models/../x.json": {}}, {"models/a.json": {}, "models/A.json": {}},
		{"profile.json": {"unknown": true}}, {"profile.json": {"founder": 42}},
		{"models/test.json": {"name": strings.Repeat("x", maxDoc)}},
	} {
		if _, err := s.pack(remix{Name: "Test", Files: files}); err == nil {
			t.Error("accepted invalid files")
		}
	}
}

func TestLocalEndpoint(t *testing.T) {
	s, err := loadStarter(defaultStarter)
	if err != nil {
		t.Fatal(err)
	}
	handler := localHandler(s.server())
	const request = `{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}`
	for _, tc := range []struct {
		host, origin string
		code         int
	}{
		{address, "", 200}, {"other.invalid", "", 403}, {"localhost:8462", "", 403},
		{address, "https://other.invalid", 403}, {address, "null", 403},
	} {
		req := httptest.NewRequest("POST", endpoint, strings.NewReader(request))
		req.Host = tc.host
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Accept", "application/json, text/event-stream")
		if tc.origin != "" {
			req.Header.Set("Origin", tc.origin)
		}
		w := httptest.NewRecorder()
		handler.ServeHTTP(w, req)
		if w.Code != tc.code || w.Header().Get("Access-Control-Allow-Origin") != "" ||
			(w.Code == 200 && !strings.Contains(w.Body.String(), "glowbom_make_remix")) {
			t.Fatalf("request for host %s origin %s returned %d: %s", tc.host, tc.origin, w.Code, w.Body.String())
		}
	}
}
