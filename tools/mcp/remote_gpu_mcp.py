#!/usr/bin/env python3
"""Prep404 Remote GPU Fleet MCP Server (FastMCP / stdio).

Exposes 3 tools for managing and running inference on the *.benchly.live
NVIDIA RTX A4000 Ollama cluster:
  1. remote_gpu_health_check
  2. remote_code_generate
  3. remote_parse_book_scan

Run:
  pip install mcp
  python tools/mcp/remote_gpu_mcp.py
"""

from __future__ import annotations

import base64
import json
import os
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
from typing import Any, Dict, List, Optional

from mcp.server.fastmcp import FastMCP  # type: ignore

mcp = FastMCP("remote-gpu-mcp")

DEFAULT_FLEET_NODES = [
    "https://labpc26.benchly.live",
    "https://labpc1.benchly.live",
    "https://labpc2.benchly.live",
    "https://labpc10.benchly.live",
    "https://labpc11.benchly.live",
    "https://labpc21.benchly.live",
    "https://labpc22.benchly.live",
    "https://labpc23.benchly.live",
    "https://labpc24.benchly.live",
    "https://labpc25.benchly.live",
    "https://labpc27.benchly.live",
    "https://labpc28.benchly.live",
    "https://labpc30.benchly.live",
    "https://labpc31.benchly.live",
]


def _get_nodes(nodes_csv: Optional[str] = None) -> List[str]:
    raw = (nodes_csv or os.environ.get("AI_FLEET_NODES") or "").strip()
    if raw:
        return [u.strip().rstrip("/") for u in raw.split(",") if u.strip()]
    return list(DEFAULT_FLEET_NODES)


def _probe_node(base_url: str, timeout: float = 4.0) -> Dict[str, Any]:
    t0 = time.time()
    try:
        req = urllib.request.Request(f"{base_url}/api/tags", method="GET")
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        models = [m.get("name") or m.get("model") for m in data.get("models", []) if isinstance(m, dict)]
        return {
            "base_url": base_url,
            "online": True,
            "latency_ms": round((time.time() - t0) * 1000),
            "models": [m for m in models if m],
        }
    except Exception as exc:
        return {
            "base_url": base_url,
            "online": False,
            "latency_ms": round((time.time() - t0) * 1000),
            "models": [],
            "error": str(exc)[:140],
        }


def _select_node_for_model(preferred_prefix: str, nodes_csv: Optional[str] = None) -> Optional[Dict[str, Any]]:
    nodes = _get_nodes(nodes_csv)
    results: List[Dict[str, Any]] = []
    with ThreadPoolExecutor(max_workers=min(10, max(1, len(nodes)))) as ex:
        futs = [ex.submit(_probe_node, n) for n in nodes]
        for fut in as_completed(futs):
            res = fut.result()
            if res["online"]:
                results.append(res)
    if not results:
        return None
    results.sort(key=lambda r: r["latency_ms"])
    for r in results:
        for m in r["models"]:
            if preferred_prefix.lower() in m.lower():
                return {"base_url": r["base_url"], "model": m}
    return {"base_url": results[0]["base_url"], "model": results[0]["models"][0]}


def _ollama_generate(base_url: str, payload: Dict[str, Any], timeout: int = 90) -> Dict[str, Any]:
    req = urllib.request.Request(
        f"{base_url.rstrip('/')}/api/generate",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


@mcp.tool()
def remote_gpu_health_check(nodes_csv: str = "") -> str:
    """Check health, latency, and loaded Ollama models across the *.benchly.live RTX A4000 cluster."""
    nodes = _get_nodes(nodes_csv or None)
    results: List[Dict[str, Any]] = []
    with ThreadPoolExecutor(max_workers=min(12, max(1, len(nodes)))) as ex:
        futs = {ex.submit(_probe_node, n): n for n in nodes}
        for fut in as_completed(futs):
            results.append(fut.result())
    results.sort(key=lambda r: (not r["online"], r["latency_ms"]))
    online = [r for r in results if r["online"]]
    return json.dumps(
        {
            "total_probed": len(results),
            "online_count": len(online),
            "nodes": results,
        },
        indent=2,
    )


@mcp.tool()
def remote_code_generate(
    prompt: str,
    model: str = "qwen2.5-coder:14b",
    system_prompt: str = "You are an expert TypeScript, Dart/Flutter, and Python engineer. Return clean, production-ready code.",
    node_url: str = "",
) -> str:
    """Run code generation or transpilation on a remote RTX A4000 Ollama GPU node."""
    chosen_url = node_url.strip().rstrip("/")
    chosen_model = model.strip()
    if not chosen_url:
        picked = _select_node_for_model(chosen_model.split(":")[0])
        if not picked:
            return json.dumps({"error": "No online RTX A4000 Ollama nodes available."})
        chosen_url = picked["base_url"]
        chosen_model = picked["model"]

    try:
        res = _ollama_generate(
            chosen_url,
            {
                "model": chosen_model,
                "system": system_prompt,
                "prompt": prompt,
                "stream": False,
                "options": {"temperature": 0.2, "num_predict": 2048},
            },
            timeout=120,
        )
        return json.dumps(
            {
                "node": chosen_url,
                "model": chosen_model,
                "response": res.get("response", ""),
                "eval_count": res.get("eval_count"),
            },
            indent=2,
        )
    except Exception as exc:
        return json.dumps({"error": str(exc), "node": chosen_url, "model": chosen_model})


@mcp.tool()
def remote_parse_book_scan(
    image_path: str,
    model: str = "qwen2.5-vl:7b",
    instruction: str = "Extract all MCQs from this Bangladeshi admission exam page as clean JSON with stem, options (A-D), correct_option, and LaTeX math ($...$).",
    node_url: str = "",
) -> str:
    """Send a scanned exam book page image to a remote Vision-Language model (qwen2.5-vl:7b) for LaTeX/Bangla OCR."""
    path = Path(image_path)
    if not path.exists() or not path.is_file():
        return json.dumps({"error": f"Image file not found: {image_path}"})

    img_b64 = base64.b64encode(path.read_bytes()).decode("ascii")
    chosen_url = node_url.strip().rstrip("/")
    chosen_model = model.strip()
    if not chosen_url:
        picked = _select_node_for_model("vl")
        if not picked:
            return json.dumps({"error": "No online Vision-Language Ollama nodes available."})
        chosen_url = picked["base_url"]
        chosen_model = picked["model"]

    try:
        res = _ollama_generate(
            chosen_url,
            {
                "model": chosen_model,
                "prompt": instruction,
                "images": [img_b64],
                "stream": False,
                "options": {"temperature": 0.1, "num_predict": 2048},
            },
            timeout=120,
        )
        return json.dumps(
            {
                "node": chosen_url,
                "model": chosen_model,
                "image": str(path),
                "extracted": res.get("response", ""),
            },
            indent=2,
            ensure_ascii=False,
        )
    except Exception as exc:
        return json.dumps({"error": str(exc), "node": chosen_url, "model": chosen_model})


if __name__ == "__main__":
    mcp.run(transport="stdio")
