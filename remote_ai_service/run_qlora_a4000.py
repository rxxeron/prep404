#!/usr/bin/env python3
"""Prep404 16GB RTX A4000 QLoRA Fine-Tuning Script (Unsloth + TRL SFTTrainer).

Specifically tuned to fit comfortably inside a single 16 GB GDDR6 NVIDIA RTX A4000
workstation GPU (unlike Gemma 4 E4B which OOM'd on an 8 GB RTX 4060 Laptop).

Default base model: `unsloth/Qwen2.5-7B-Instruct-bnb-4bit` (fits ~5.5 GB VRAM in 4-bit,
leaving ~10.5 GB for LoRA activations/optimizer with gradient checkpointing).
Alternative: `--model-name unsloth/gemma-2-9b-it-bnb-4bit`

Reads:
  Prep404_Datasets/Books/ai_training_data/sft_train.jsonl (30,142 pairs)
  Prep404_Datasets/Books/ai_training_data/sft_val.jsonl   (1,239 pairs)

Exports:
  1. LoRA adapter (`--output-dir`)
  2. Optional Q4_K_M GGUF (`--export-gguf`) ready for:
       ollama create prep404-socratic -f remote_ai_service/Modelfile.prep404-socratic

Install on A4000 machine:
  pip install "unsloth[colab-new]" trl datasets accelerate bitsandbytes
"""

from __future__ import annotations

import argparse
import os
from pathlib import Path


def main() -> None:
    repo_root = Path(__file__).resolve().parents[1]
    default_data = repo_root / "Prep404_Datasets" / "Books" / "ai_training_data"
    default_out = repo_root / "Prep404_Datasets" / "Books" / "ai_models" / "prep404_socratic_a4000_lora"

    parser = argparse.ArgumentParser(description="QLoRA fine-tuning for Prep404 Socratic Tutor on 16GB RTX A4000")
    parser.add_argument("--data-dir", type=Path, default=default_data)
    parser.add_argument(
        "--model-name",
        default="unsloth/Qwen2.5-7B-Instruct-bnb-4bit",
        help="4-bit base model (e.g., unsloth/Qwen2.5-7B-Instruct-bnb-4bit or unsloth/gemma-2-9b-it-bnb-4bit)",
    )
    parser.add_argument("--output-dir", type=Path, default=default_out)
    parser.add_argument("--epochs", type=int, default=2)
    parser.add_argument("--max-seq-len", type=int, default=1536)
    parser.add_argument("--batch-size", type=int, default=2)
    parser.add_argument("--grad-accum", type=int, default=8)
    parser.add_argument("--lr", type=float, default=1.5e-4)
    parser.add_argument("--lora-r", type=int, default=16)
    parser.add_argument("--export-gguf", action="store_true", help="Export Q4_K_M GGUF for Ollama deployment")
    args = parser.parse_args()

    # Import unsloth BEFORE trl/transformers/peft so all kernel patches apply cleanly
    from unsloth import FastLanguageModel, is_bfloat16_supported  # type: ignore
    import torch  # type: ignore
    from datasets import load_dataset  # type: ignore
    from transformers import EarlyStoppingCallback  # type: ignore
    from trl import SFTConfig, SFTTrainer  # type: ignore

    train_path = args.data_dir / "sft_train.jsonl"
    val_path = args.data_dir / "sft_val.jsonl"
    if not train_path.exists() or not val_path.exists():
        raise FileNotFoundError(f"Missing SFT datasets in {args.data_dir}")

    if not torch.cuda.is_available():
        raise RuntimeError("CUDA GPU required (NVIDIA RTX A4000 16GB recommended).")

    vram_gb = torch.cuda.get_device_properties(0).total_memory / (1024**3)
    free_gb = torch.cuda.mem_get_info(0)[0] / (1024**3)
    print(f"[A4000-QLoRA] GPU VRAM={vram_gb:.1f} GB (free={free_gb:.2f} GB) | model={args.model_name}")

    model, tokenizer = FastLanguageModel.from_pretrained(
        model_name=args.model_name,
        max_seq_length=args.max_seq_len,
        dtype=None,
        load_in_4bit=True,
    )

    model = FastLanguageModel.get_peft_model(
        model,
        r=args.lora_r,
        target_modules=[
            "q_proj",
            "k_proj",
            "v_proj",
            "o_proj",
            "gate_proj",
            "up_proj",
            "down_proj",
        ],
        lora_alpha=args.lora_r * 2,
        lora_dropout=0.0,
        bias="none",
        use_gradient_checkpointing="unsloth",
        random_state=42,
    )

    dataset = load_dataset("json", data_files={"train": str(train_path), "validation": str(val_path)})

    def format_chat(batch):
        texts = [
            tokenizer.apply_chat_template(msgs, tokenize=False, add_generation_prompt=False)
            for msgs in batch["messages"]
        ]
        return {"text": texts}

    dataset = dataset.map(
        format_chat,
        batched=True,
        num_proc=min(4, os.cpu_count() or 1),
        remove_columns=dataset["train"].column_names,
    )

    args.output_dir.mkdir(parents=True, exist_ok=True)
    train_args = SFTConfig(
        output_dir=str(args.output_dir),
        per_device_train_batch_size=args.batch_size,
        per_device_eval_batch_size=args.batch_size,
        gradient_accumulation_steps=args.grad_accum,
        warmup_ratio=0.05,
        num_train_epochs=args.epochs,
        learning_rate=args.lr,
        fp16=not is_bfloat16_supported(),
        bf16=is_bfloat16_supported(),
        logging_steps=25,
        eval_strategy="steps",
        eval_steps=500,
        save_strategy="steps",
        save_steps=500,
        save_total_limit=2,
        load_best_model_at_end=True,
        metric_for_best_model="eval_loss",
        greater_is_better=False,
        optim="adamw_8bit",
        lr_scheduler_type="cosine",
        weight_decay=0.01,
        dataset_text_field="text",
        max_length=args.max_seq_len,
        packing=True,
        seed=42,
        report_to="none",
    )

    trainer = SFTTrainer(
        model=model,
        processing_class=tokenizer,
        train_dataset=dataset["train"],
        eval_dataset=dataset["validation"],
        args=train_args,
        callbacks=[EarlyStoppingCallback(early_stopping_patience=3)],
    )

    trainer.train()
    model.save_pretrained(str(args.output_dir))
    tokenizer.save_pretrained(str(args.output_dir))
    print(f"[DONE] Saved LoRA adapter to {args.output_dir}")

    if args.export_gguf:
        gguf_dir = Path(str(args.output_dir) + "_gguf")
        model.save_pretrained_gguf(str(gguf_dir), tokenizer, quantization_method="q4_k_m")
        print(f"[DONE] Exported Q4_K_M GGUF to {gguf_dir}")
        print("[NEXT] Deploy to Ollama: ollama create prep404-socratic -f remote_ai_service/Modelfile.prep404-socratic")


if __name__ == "__main__":
    main()
