# Glowbom Remix MCP for Solo Founder

Give a local coding agent the game's instructions and templates. The agent can make a small customization ZIP in memory. You still review and apply it in the game.

If you use a hosted assistant that cannot connect to your computer, download **Solo Founder Starter.zip** on the game page and attach it to the conversation. Ask the assistant to read `START_HERE.md`, make your changes and return a ZIP.

## Set up a local agent

Use Go 1.25 or newer. The first run downloads the dependencies pinned in `go.mod` and `go.sum`. Extract the whole helper download with its original folder layout. In a source checkout, run `python3 build.py --packs-only` from `apps/solo-founder` first.

Open a terminal in `tools/remix_mcp`. The helper expects the original starter at `../../dist/Solo Founder Starter.zip`. To choose another trusted build, append `-starter "/absolute/path/to/Solo Founder Starter.zip"` to the server command.

Choose **one** connection method.

### Standard input and output

For a local agent with stdio support, set the command to `go` and the arguments to `-C`, the absolute path to this directory, `run`, and `.`. Replace the example path with the real one. A client that accepts `mcpServers` JSON can use this entry.

```json
{
  "mcpServers": {
    "glowbom-remix": {
      "command": "go",
      "args": ["-C", "/absolute/path/to/tools/remix_mcp", "run", "."]
    }
  }
}
```

The agent starts the process. No listening port is required.

### Local HTTP

For a Streamable HTTP client on this computer, start the helper in the terminal.

```sh
go run . -http
```

Register `http://127.0.0.1:8462/mcp` in the client. Keep the terminal open. Test it from another terminal in this directory with `go run . -probe`. Stop it with Ctrl+C. This address only works on the same computer. Opening it in a browser does not connect an agent.

The server listens only on IPv4 loopback. It rejects other hosts and requests with a browser Origin header. It has no login, so use stdio on shared computers. The server can read only the starter selected at launch. It never reads a player's saves, applies a pack, writes a ZIP to disk or sends the data to a remote service. The agent may have its own storage and data policies.

## Try a remix

Paste this into the connected agent.

> Call glowbom_remix_guide and read CHARACTERS.txt with glowbom_read_template. Use the woman model for my founder and give her a teal hoodie. Use glowbom_make_remix and return the ZIP as a file. If your client cannot save attachments, create a standard ZIP with your own file tools. Preserve everything else.

- `glowbom_remix_guide` returns the built-in `START_HERE.md` and available file names. Use `{"includeStarter":true}` for the original ZIP attachment, or read the MCP resource `glowbom://solo-founder/starter.zip`.
- `glowbom_read_template` accepts `{"name":"scene.json"}` or another exact file name. For a large file, repeat with the next `offset` shown in the second result block. Concatenate only the first text block of each result.
- `glowbom_make_remix` takes a title and JSON documents. It adds the version 1 manifest automatically. It returns a ZIP as an embedded resource in the tool result. Here is one complete input.

```json
{
  "name": "Teal hoodie",
  "files": {
    "scene.json": {
      "models": {"founder": "models/woman.json"},
      "founder": {"hoodie": "#177B76"}
    }
  }
}
```

The small pack relies on the game's built-in defaults. Most settings accept partial objects. Arrays replace entire lists. Use full models for new files under `models/`. The helper checks archive limits, file names and ordinary settings against the starter. The game checks the actual rules, models and references during preview.

To edit an **existing** custom world or use personal images or fonts, give the agent your exported current ZIP and use its own file tools. The helper cannot merge private assets into the result. Share only material you intend to provide to the agent.

Download the result. Import it from the game page or press **K** in the game and choose **Import ZIP to preview**. Review the changes before choosing **Apply pack**.

## Verify or build the helper

Run these commands in this directory. The example writes binary ZIP data to standard output. The shell redirection saves it to a file.

```sh
go test -count=1 ./...
go build -o glowbom-remix .
./glowbom-remix -example > example.zip
```

`main.go` selects the transport. `server.go` registers the tools and starter resource with the [official Go SDK](https://github.com/modelcontextprotocol/go-sdk). `pack.go` reads the starter and writes ZIP data in memory. `server_test.go` checks the real stdio flow, local HTTP restrictions and invalid input. Restart the helper after replacing the starter.
