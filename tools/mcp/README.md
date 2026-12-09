# Prep404 Custom MCP Servers (`tools/mcp/`)

Two production stdio MCP servers built with Python `FastMCP`:

1. **`remote_gpu_mcp.py`** (`remote-gpu-mcp`) — Controls and dispatches inference to the `*.benchly.live` NVIDIA RTX A4000 Ollama cluster:
   - `remote_gpu_health_check`: Parallel `/api/tags` probe returning online nodes, latencies, and loaded models.
   - `remote_code_generate`: Dispatches code generation/transpilation prompts to `qwen2.5-coder:14b` (or fastest online node).
   - `remote_parse_book_scan`: Sends a scanned exam page image to `qwen2.5-vl:7b` for Bangla + LaTeX MCQ extraction.

2. **`bookscan_pipeline_mcp.py`** (`bookscan-pipeline-mcp`) — Automates physical admission book digitization:
   - `preprocess_scan_image`: OpenCV Laplacian blur variance gate, morphological dilation shadow removal, and 2-page spread splitting.
   - `extract_questions_latex`: Calls remote Ollama Vision (`qwen2.5-vl:7b`) to extract structured MCQ JSON with LaTeX `$...$`.
   - `audit_and_sanitize_batch`: Validates MCQ schema, strips control characters, and deduplicates stems.
   - `shard_batch_pipeline`: Splits large scan directories into N balanced worker manifests.

## Setup

```powershell
pip install mcp opencv-python-headless numpy
```

## Run Standalone (stdio)

```powershell
python tools/mcp/remote_gpu_mcp.py
python tools/mcp/bookscan_pipeline_mcp.py
```

## Example MCP Client Config

```json
{
  "mcpServers": {
    "remote-gpu-mcp": {
      "command": "python",
      "args": ["D:/Prep404/tools/mcp/remote_gpu_mcp.py"],
      "env": {
        "AI_FLEET_NODES": "https://labpc26.benchly.live,https://labpc21.benchly.live"
      }
    },
    "bookscan-pipeline-mcp": {
      "command": "python",
      "args": ["D:/Prep404/tools/mcp/bookscan_pipeline_mcp.py"]
    }
  }
}
```
