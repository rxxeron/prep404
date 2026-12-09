#!/usr/bin/env python3
"""Batch-embed Prep404 RAG curriculum chunks into PostgreSQL (`public.rag_chunks`).

Reads `Prep404_Datasets/Books/ai_training_data/rag_chunks.jsonl` and generates
768-dim embeddings via either:
  - Ollama `nomic-embed-text` on the *.benchly.live RTX A4000 fleet (or local Ollama)
  - Google Gemini `text-embedding-004` (`GEMINI_API_KEY`)

Then upserts rows into PostgreSQL (`DATABASE_URL`) so `prep404-ai-service`
hybrid pgvector + FTS retrieval can ground tutor answers in verified textbooks.

Usage:
  python tools/embed_rag_chunks.py --provider ollama --limit 5000
  python tools/embed_rag_chunks.py --provider gemini --batch-size 50 --limit 10000
  python tools/embed_rag_chunks.py --fts-only --limit 25000
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any, Dict, List, Optional

DEFAULT_JSONL = (
    Path(__file__).resolve().parents[1]
    / "Prep404_Datasets"
    / "Books"
    / "ai_training_data"
    / "rag_chunks.jsonl"
)

DEFAULT_OLLAMA_NODES = [
    "https://labpc26.benchly.live",
    "https://labpc21.benchly.live",
    "https://labpc22.benchly.live",
    "https://labpc23.benchly.live",
    "http://localhost:11434",
]


def _http_post_json(url: str, payload: Dict[str, Any], timeout: int = 30) -> Dict[str, Any]:
    data = json.dumps(payload).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=data,
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return json.loads(resp.read().decode("utf-8"))


def embed_ollama(text: str, base_url: str, model: str = "nomic-embed-text") -> Optional[List[float]]:
    url = f"{base_url.rstrip('/')}/api/embeddings"
    try:
        res = _http_post_json(url, {"model": model, "prompt": text[:2000]}, timeout=25)
        vec = res.get("embedding")
        if isinstance(vec, list) and len(vec) == 768:
            return vec
    except Exception:
        return None
    return None


def embed_gemini_batch(texts: List[str], api_key: str) -> List[Optional[List[float]]]:
    url = (
        "https://generativelanguage.googleapis.com/v1beta/models/"
        f"text-embedding-004:batchEmbedContents?key={api_key}"
    )
    requests_body = [
        {
            "model": "models/text-embedding-004",
            "content": {"parts": [{"text": t[:2000]}]},
        }
        for t in texts
    ]
    try:
        res = _http_post_json(url, {"requests": requests_body}, timeout=45)
        embeddings = res.get("embeddings", [])
        out: List[Optional[List[float]]] = []
        for item in embeddings:
            vals = item.get("values") if isinstance(item, dict) else None
            out.append(vals if isinstance(vals, list) and len(vals) == 768 else None)
        while len(out) < len(texts):
            out.append(None)
        return out
    except Exception as exc:
        print(f"[warn] Gemini batch embed failed: {exc}", file=sys.stderr)
        return [None] * len(texts)


def pick_healthy_ollama_node(candidates: List[str]) -> Optional[str]:
    for base in candidates:
        try:
            req = urllib.request.Request(f"{base.rstrip('/')}/api/tags", method="GET")
            with urllib.request.urlopen(req, timeout=4) as resp:
                if resp.status == 200:
                    return base.rstrip("/")
        except Exception:
            continue
    return None


def to_pg_vector(vec: Optional[List[float]]) -> Optional[str]:
    if not vec:
        return None
    return "[" + ",".join(f"{v:.6f}" for v in vec) + "]"


def upsert_batch(conn: Any, rows: List[Dict[str, Any]], vectors: List[Optional[List[float]]]) -> int:
    sql = """
        INSERT INTO public.rag_chunks (id, book_id, collection, book_title, page_number, content, embedding)
        VALUES (%s, %s, %s, %s, %s, %s, %s::vector)
        ON CONFLICT (id) DO UPDATE SET
          content = EXCLUDED.content,
          embedding = COALESCE(EXCLUDED.embedding, public.rag_chunks.embedding)
    """
    params = []
    for row, vec in zip(rows, vectors):
        params.append(
            (
                str(row.get("id", "")),
                row.get("book_id"),
                str(row.get("collection") or "general"),
                str(row.get("book_title") or "Prep404 Curriculum"),
                row.get("page_number"),
                str(row.get("text") or row.get("content") or ""),
                to_pg_vector(vec),
            )
        )
    with conn.cursor() as cur:
        cur.executemany(sql, params)
    conn.commit()
    return len(params)


def main() -> None:
    parser = argparse.ArgumentParser(description="Batch-embed Prep404 RAG chunks into Postgres pgvector.")
    parser.add_argument("--jsonl", type=Path, default=DEFAULT_JSONL, help="Path to rag_chunks.jsonl")
    parser.add_argument("--provider", choices=["ollama", "gemini"], default="ollama")
    parser.add_argument("--ollama-url", default=os.environ.get("OLLAMA_BASE_URL", ""))
    parser.add_argument("--ollama-model", default=os.environ.get("OLLAMA_EMBED_MODEL", "nomic-embed-text"))
    parser.add_argument("--database-url", default=os.environ.get("DATABASE_URL", ""))
    parser.add_argument("--batch-size", type=int, default=32)
    parser.add_argument("--limit", type=int, default=5000, help="Max chunks to process (0 = all)")
    parser.add_argument("--skip", type=int, default=0, help="Number of leading JSONL lines to skip (resume)")
    parser.add_argument("--fts-only", action="store_true", help="Insert text for Postgres FTS without computing vectors")
    args = parser.parse_args()

    if not args.jsonl.exists():
        sys.exit(f"ERROR: JSONL file not found: {args.jsonl}")
    if not args.database_url:
        sys.exit("ERROR: Set DATABASE_URL env var or pass --database-url")

    try:
        import psycopg  # type: ignore
        conn = psycopg.connect(args.database_url)
    except ImportError:
        try:
            import psycopg2  # type: ignore
            conn = psycopg2.connect(args.database_url)
        except ImportError:
            sys.exit("ERROR: Install psycopg or psycopg2-binary (pip install psycopg[binary])")

    ollama_base: Optional[str] = None
    gemini_key = os.environ.get("GEMINI_API_KEY", "").strip()

    if not args.fts_only:
        if args.provider == "ollama":
            candidates = [args.ollama_url] if args.ollama_url else DEFAULT_OLLAMA_NODES
            ollama_base = pick_healthy_ollama_node([c for c in candidates if c])
            if not ollama_base:
                sys.exit("ERROR: No reachable Ollama node found. Pass --ollama-url or use --provider gemini / --fts-only.")
            print(f"[embed] Using Ollama node {ollama_base} ({args.ollama_model})")
        else:
            if not gemini_key:
                sys.exit("ERROR: GEMINI_API_KEY is required for --provider gemini")
            print("[embed] Using Gemini text-embedding-004")
    else:
        print("[embed] Running in --fts-only mode (embedding column will be NULL)")

    processed = 0
    embedded_ok = 0
    batch: List[Dict[str, Any]] = []
    t_start = time.time()

    with args.jsonl.open("r", encoding="utf-8") as fh:
        for line_no, raw in enumerate(fh):
            if line_no < args.skip:
                continue
            if args.limit and processed >= args.limit:
                break
            raw = raw.strip()
            if not raw:
                continue
            try:
                rec = json.loads(raw)
            except json.JSONDecodeError:
                continue
            if not rec.get("id") or not (rec.get("text") or rec.get("content")):
                continue

            batch.append(rec)
            if len(batch) >= args.batch_size:
                texts = [str(r.get("text") or r.get("content") or "") for r in batch]
                if args.fts_only:
                    vecs: List[Optional[List[float]]] = [None] * len(batch)
                elif args.provider == "gemini":
                    vecs = embed_gemini_batch(texts, gemini_key)
                else:
                    assert ollama_base is not None
                    vecs = [embed_ollama(t, ollama_base, args.ollama_model) for t in texts]

                count = upsert_batch(conn, batch, vecs)
                processed += count
                embedded_ok += sum(1 for v in vecs if v is not None)
                elapsed = max(0.01, time.time() - t_start)
                print(f"[embed] upserted={processed} embedded={embedded_ok} ({processed/elapsed:.1f} chunks/s)")
                batch = []

    if batch:
        texts = [str(r.get("text") or r.get("content") or "") for r in batch]
        if args.fts_only:
            vecs = [None] * len(batch)
        elif args.provider == "gemini":
            vecs = embed_gemini_batch(texts, gemini_key)
        else:
            assert ollama_base is not None
            vecs = [embed_ollama(t, ollama_base, args.ollama_model) for t in texts]
        count = upsert_batch(conn, batch, vecs)
        processed += count
        embedded_ok += sum(1 for v in vecs if v is not None)

    conn.close()
    print(f"[DONE] Total upserted: {processed}, with 768-dim vectors: {embedded_ok}")


if __name__ == "__main__":
    main()
