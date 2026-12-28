// Glowbom Remix serves a trusted Solo Founder starter ZIP over MCP.
package main

import (
	"context"
	"flag"
	"log"
	"net/http"
	"os"
	"time"

	"github.com/modelcontextprotocol/go-sdk/mcp"
)

const defaultStarter = "../../dist/Solo Founder Starter.zip"

func main() {
	path := flag.String("starter", defaultStarter, "path to the trusted Solo Founder Starter.zip")
	example := flag.Bool("example", false, "write an example remix to stdout instead of starting MCP")
	useHTTP := flag.Bool("http", false, "serve only "+endpoint+" instead of stdio")
	check := flag.Bool("probe", false, "ask the running local HTTP server for its guide and exit")
	flag.Parse()
	if *check {
		if err := probe(); err != nil {
			log.Fatal(err)
		}
		return
	}
	source, err := loadStarter(*path)
	if err != nil {
		log.Fatalf("Open Solo Founder starter: %v", err)
	}
	if *example {
		data, err := source.pack(remix{
			Name: "Teal hoodie",
			Files: map[string]map[string]any{
				"scene.json": {"founder": map[string]any{"hoodie": "#177B76"}, "models": map[string]any{"founder": "models/woman.json"}},
			},
		})
		if err != nil {
			log.Fatal(err)
		}
		if _, err := os.Stdout.Write(data); err != nil {
			log.Fatal(err)
		}
		return
	}
	if *useHTTP {
		srv := &http.Server{Addr: address, Handler: localHandler(source.server()), ReadTimeout: 15 * time.Second, WriteTimeout: 30 * time.Second, IdleTimeout: 30 * time.Second, MaxHeaderBytes: 32768}
		log.Print("Glowbom Remix MCP on ", endpoint)
		log.Fatal(srv.ListenAndServe())
	}
	if err := source.server().Run(context.Background(), &mcp.StdioTransport{MaxLineLength: maxRequest}); err != nil {
		log.Fatal(err)
	}
}
