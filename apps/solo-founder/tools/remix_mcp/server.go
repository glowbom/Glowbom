package main

import (
	"context"
	"fmt"
	"maps"
	"net/http"
	"slices"
	"strings"
	"time"

	"github.com/modelcontextprotocol/go-sdk/mcp"
)

const (
	starterURI = "glowbom://solo-founder/starter.zip"
	remixURI   = "glowbom://solo-founder/remix.zip"
	address    = "127.0.0.1:8462"
	endpoint   = "http://" + address + "/mcp"
	maxRequest = 8 << 20
)

type guideRequest struct {
	IncludeStarter bool `json:"includeStarter,omitempty" jsonschema:"Include the starter ZIP attachment for clients that support binary resources."`
}

type templateRequest struct {
	Name   string `json:"name" jsonschema:"Exact member name from glowbom_remix_guide, including extension and case."`
	Offset int    `json:"offset,omitempty" jsonschema:"Zero-based character offset for continuing a large template."`
}

func tool(name, description string) *mcp.Tool {
	openWorld := false
	return &mcp.Tool{Name: name, Description: description, Annotations: &mcp.ToolAnnotations{
		ReadOnlyHint: true, IdempotentHint: true, OpenWorldHint: &openWorld,
	}}
}

func message(text string) *mcp.CallToolResult {
	return &mcp.CallToolResult{Content: []mcp.Content{&mcp.TextContent{Text: text}}}
}

func attachment(uri string, data []byte) *mcp.ResourceContents {
	return &mcp.ResourceContents{URI: uri, MIMEType: "application/zip", Blob: data}
}

func (s *starter) server() *mcp.Server {
	server := mcp.NewServer(&mcp.Implementation{Name: "glowbom-remix", Version: "1.0.0"}, &mcp.ServerOptions{
		Instructions: "For Solo Founder use glowbom_remix_guide first. Only game templates are available. ZIP attachments require preview and explicit approval in the game.",
	})
	server.AddResource(&mcp.Resource{URI: starterURI, Name: "Solo Founder Starter.zip", MIMEType: "application/zip"},
		func(context.Context, *mcp.ReadResourceRequest) (*mcp.ReadResourceResult, error) {
			return &mcp.ReadResourceResult{Contents: []*mcp.ResourceContents{attachment(starterURI, s.zip)}}, nil
		})
	mcp.AddTool(server, tool("glowbom_remix_guide", "Read Solo Founder's START_HERE.md and its exact starter file index. Optionally attach the original ZIP."),
		func(_ context.Context, _ *mcp.CallToolRequest, in guideRequest) (*mcp.CallToolResult, any, error) {
			result := message(s.files["START_HERE.md"] + "\n\n## Available through glowbom_read_template\n\n" + strings.Join(slices.Sorted(maps.Keys(s.files)), "\n"))
			if in.IncludeStarter {
				result.Content = append(result.Content, &mcp.EmbeddedResource{Resource: attachment(starterURI, s.zip)})
			}
			return result, nil, nil
		})
	mcp.AddTool(server, tool("glowbom_read_template", "Read a built-in guide or JSON template such as CHARACTERS.txt, scene.json or models/cat.json. Large files paginate in 16000-character parts."),
		func(_ context.Context, _ *mcp.CallToolRequest, in templateRequest) (*mcp.CallToolResult, any, error) {
			text, ok := s.files[in.Name]
			if !ok {
				return nil, nil, fmt.Errorf("choose an exact file from glowbom_remix_guide")
			}
			chars := []rune(text)
			if in.Offset < 0 || in.Offset >= len(chars) {
				return nil, nil, fmt.Errorf("offset must be between 0 and %d", len(chars)-1)
			}
			end := min(in.Offset+16000, len(chars))
			result := message(string(chars[in.Offset:end]))
			if end < len(chars) {
				result.Content = append(result.Content, &mcp.TextContent{Text: fmt.Sprintf("Continue %s with offset %d (%d characters total).", in.Name, end, len(chars))})
			}
			return result, nil, nil
		})
	mcp.AddTool(server, tool("glowbom_make_remix", "Return a small JSON-only Solo Founder ZIP with an automatic version 1 manifest. This does not include a prior user pack or check game-specific rules. For photos or prior packs use your own file tools."),
		func(_ context.Context, _ *mcp.CallToolRequest, in remix) (*mcp.CallToolResult, any, error) {
			data, err := s.pack(in)
			if err != nil {
				return nil, nil, err
			}
			result := message("Return the attached remix.zip to the player. Use Import ZIP to preview in the game for full validation. No settings have been changed.")
			result.Content = append(result.Content, &mcp.EmbeddedResource{Resource: attachment(remixURI, data)})
			return result, nil, nil
		})
	return server
}

// No browser integration is necessary. Use the loopback endpoint from an MCP client.
func localHandler(server *mcp.Server) http.Handler {
	handler := mcp.NewStreamableHTTPHandler(func(*http.Request) *mcp.Server { return server }, &mcp.StreamableHTTPOptions{Stateless: true, JSONResponse: true})
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Host != address || len(r.Header.Values("Origin")) > 0 {
			http.Error(w, "Local MCP clients only", http.StatusForbidden)
			return
		}
		if r.URL.Path != "/mcp" {
			http.NotFound(w, r)
			return
		}
		r.Body = http.MaxBytesReader(w, r.Body, maxRequest)
		handler.ServeHTTP(w, r)
	})
}

func probe() error {
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	client := mcp.NewClient(&mcp.Implementation{Name: "glowbom-probe", Version: "1.0.0"}, nil)
	conn, err := client.Connect(ctx, &mcp.StreamableClientTransport{Endpoint: endpoint, DisableStandaloneSSE: true, MaxRetries: -1}, nil)
	if err != nil {
		return err
	}
	defer conn.Close()
	result, err := conn.CallTool(ctx, &mcp.CallToolParams{Name: "glowbom_remix_guide", Arguments: map[string]any{}})
	if err != nil {
		return err
	}
	if !result.IsError && len(result.Content) > 0 {
		if guide, ok := result.Content[0].(*mcp.TextContent); ok && strings.Contains(guide.Text, "START_HERE.md") {
			fmt.Println("Received Solo Founder guide and file index from", endpoint)
			return nil
		}
	}
	return fmt.Errorf("missing Solo Founder guide")
}
