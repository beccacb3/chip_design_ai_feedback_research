"""LLM call logic: resolves the OpenRouter API key and sends chat completion requests.

API key lookup order:
  1. `OPENROUTER_API_KEY` environment variable.
  2. `OPENROUTER_TOKEN_FILE` environment variable, or `model.token_file`
     (can be a JSON file, a plain-text file, or a directory like `~/.tokens`
     or `~` to search for any JSON file containing `openrouter.api_key`).
"""

import http.client
import json
from datetime import datetime, timezone
import os
import re
import time
import urllib.error
import urllib.request
from pathlib import Path

from framework.models import LLMCall, ModelConfig

OPENROUTER_URL = "https://openrouter.ai/api/v1/chat/completions"

CODE_BLOCK_RE = re.compile(
    r"^[ \t]*```(?:systemverilog|verilog|sv|v)?(?:[ \t]+[^\r\n]*)?[ \t]*\r?\n(.*?)^[ \t]*```[ \t]*\r?$",
    re.DOTALL | re.IGNORECASE | re.MULTILINE,
)


def _read_key_from_file(path: Path) -> str | None:
    """Extract an OpenRouter key from a JSON or plain-text file, if present."""
    try:
        text = path.read_text().strip()
    except OSError:
        return None
    if not text:
        return None
    if path.suffix.lower() == ".json":
        try:
            data = json.loads(text)
        except json.JSONDecodeError:
            return None
        if not isinstance(data, dict):
            return None
        key = (
            data.get("openrouter", {}).get("api_key")
            if isinstance(data.get("openrouter"), dict)
            else data.get("api_key")
        )
        return str(key).strip() if key else None
    return text


def get_api_key(token_file: str | None = "~/.tokens") -> str:
    """Resolve the OpenRouter API key from env var, file, or directory search."""
    env_key = os.environ.get("OPENROUTER_API_KEY", "").strip()
    if env_key:
        return env_key

    target = os.environ.get("OPENROUTER_TOKEN_FILE") or token_file or "~"
    path = Path(target).expanduser()

    if path.is_file():
        key = _read_key_from_file(path)
        if key:
            return key

    search_dirs = []
    if path.is_dir():
        search_dirs.append(path)
        if (path / ".tokens").is_dir():
            search_dirs.insert(0, path / ".tokens")

    for directory in search_dirs:
        for candidate in sorted(directory.glob("*.json")):
            key = _read_key_from_file(candidate)
            if key:
                return key

    raise RuntimeError(
        "OpenRouter API key not found. Set OPENROUTER_API_KEY or place a token JSON in ~/.tokens/."
    )


def extract_code_block(response: str) -> str:
    """Extract Verilog/SystemVerilog code from markdown fences if present."""
    matches = CODE_BLOCK_RE.findall(response)
    if matches:
        return matches[-1].strip() + "\n"
    return response.strip() + "\n"


# Estimated pricing per 1M tokens (input_usd, output_usd) for pre-flight budget checks.
MODEL_PRICING_PER_M: dict[str, tuple[float, float]] = {
    "google/gemini-2.5-flash-lite": (0.10, 0.40),
    "google/gemini-2.5-flash": (0.15, 0.60),
    "google/gemini-2.5-pro": (1.25, 10.00),
    "google/gemini-2.5-pro-preview": (1.25, 10.00),
    "deepseek/deepseek-v4-flash-0731": (0.0456, 0.27),
    "deepseek/deepseek-v4-pro": (0.483, 1.585),
    "deepseek/deepseek-chat": (0.14, 0.28),
    "openai/gpt-4o-2024-08-06": (2.50, 10.00),
    "openai/gpt-4o": (2.50, 10.00),
    "openai/gpt-4o-mini": (0.15, 0.60),
    "anthropic/claude-sonnet-5.5": (2.00, 10.00),
    "anthropic/claude-opus-5.5": (4.00, 20.00),
    "anthropic/claude-sonnet-4.5": (3.00, 15.00),
    "anthropic/claude-3.5-sonnet": (3.00, 15.00),
    "anthropic/claude-3-5-sonnet-20241022": (3.00, 15.00),
}


def _estimate_call_cost(model: ModelConfig, messages: list[dict[str, str]]) -> float:
    """Conservative pre-flight cost estimate for an LLM call in USD."""
    rate_in, rate_out = MODEL_PRICING_PER_M.get(
        model.model_id,
        (3.00, 15.00)  # Conservative upper bound default
    )
    raw_bytes = len(json.dumps(messages, ensure_ascii=False).encode("utf-8"))
    estimated_input_tokens = (raw_bytes // 3) + 1024
    return (estimated_input_tokens * rate_in + model.max_tokens * rate_out) / 1_000_000


def call_llm(
    model: ModelConfig,
    prompt: str | list[dict[str, str]],
    seed: int | None = None,
    retry_delays: tuple[float, ...] | None = None,
    max_retries: int | None = None,
    initial_backoff_s: float = 2.0,
) -> LLMCall:
    """Send a prompt (or message list) to OpenRouter and return an LLMCall record with retry logic."""
    api_key = get_api_key(model.token_file)

    if isinstance(prompt, str):
        messages = [{"role": "user", "content": prompt}]
        prompt_record = prompt
    else:
        messages = prompt
        prompt_record = "\n\n".join(f"[{m['role']}]\n{m['content']}" for m in messages)

    payload: dict = {
        "model": model.model_id,
        "messages": messages,
        "temperature": model.temperature,
        "max_tokens": model.max_tokens,
    }
    if model.model_id == "google/gemini-2.5-flash-lite":
        payload["reasoning"] = {"max_tokens": 0}
    elif model.model_id in {
        "deepseek/deepseek-v4-flash-0731",
        "deepseek/deepseek-v4-pro",
    }:
        payload["reasoning"] = {"enabled": False}
    elif model.model_id in {
        "anthropic/claude-sonnet-5.5",
        "anthropic/claude-opus-5.5",
    }:
        # OpenRouter enforces mandatory reasoning on Claude 5.5 endpoints;
        # cap to low effort so reasoning cannot starve output tokens.
        payload["reasoning"] = {"effort": "low"}

    if seed is not None:
        payload["seed"] = seed

    # Conservative local estimate for budget safeguards.
    # The provider-side key limit is the authoritative budget restriction.
    budget = os.environ.get("LLM_BUDGET_USD")
    log_path = Path(os.environ.get("LLM_USAGE_LOG", "runs/api_usage.jsonl"))
    log_path.parent.mkdir(parents=True, exist_ok=True)
    if budget is not None:
        if model.model_id not in MODEL_PRICING_PER_M:
            raise RuntimeError(
                f"Budget estimate not configured for {model.model_id}"
            )
        spent = 0.0
        if log_path.exists():
            for line in log_path.read_text().splitlines():
                if not line.strip():
                    continue
                record = json.loads(line)
                if record.get("cost_usd") is None:
                    raise RuntimeError("Unresolved API cost in usage log; reconcile before continuing")
                spent += float(record["cost_usd"])
        estimate = _estimate_call_cost(model, messages)
        if spent + estimate > float(budget):
            raise RuntimeError(f"Local budget check: spent ${spent:.6f}, estimated next call ${estimate:.6f}, limit ${budget}")

    request_data = json.dumps(payload).encode("utf-8")
    transient_status_codes = {408, 429, 500, 502, 503, 504}
    body = None
    wall_time_s = 0.0

    if retry_delays is not None:
        delays = list(retry_delays)
    elif max_retries is not None:
        delays = [initial_backoff_s * (2 ** i) for i in range(max_retries)]
    else:
        delays = [15.0, 30.0, 60.0, 120.0, 120.0]

    num_attempts = len(delays) + 1

    for attempt in range(num_attempts):
        request = urllib.request.Request(
            OPENROUTER_URL,
            data=request_data,
            headers={
                "Authorization": f"Bearer {api_key}",
                "Content-Type": "application/json",
            },
            method="POST",
        )
        start = time.monotonic()
        try:
            with urllib.request.urlopen(request, timeout=120) as resp:
                body = json.loads(resp.read().decode("utf-8"))
            wall_time_s = round(time.monotonic() - start, 4)
            _choices = body.get("choices") or []
            _finish = _choices[0].get("finish_reason") if _choices else None
            if _finish == "error" and attempt < len(delays):
                backoff = delays[attempt]
                print(
                    f"[WARN] OpenRouter returned finish_reason=error; "
                    f"retrying in {backoff:.1f}s (attempt {attempt + 1}/{len(delays)})..."
                )
                time.sleep(backoff)
                continue
            break
        except urllib.error.HTTPError as exc:
            err_body = exc.read().decode("utf-8", errors="replace")
            is_transient = exc.code in transient_status_codes
            if attempt < len(delays) and is_transient:
                backoff = delays[attempt]
                print(f"[WARN] OpenRouter HTTP {exc.code} ({err_body[:100]}); retrying in {backoff:.1f}s (attempt {attempt + 1}/{len(delays)})...")
                time.sleep(backoff)
                continue
            raise RuntimeError(f"OpenRouter HTTP {exc.code}: {err_body}") from exc
        except (
            urllib.error.URLError,
            TimeoutError,
            ConnectionResetError,
            http.client.RemoteDisconnected,
            http.client.IncompleteRead,
            json.JSONDecodeError,
        ) as exc:
            if attempt < len(delays):
                backoff = delays[attempt]
                print(f"[WARN] OpenRouter network error ({exc}); retrying in {backoff:.1f}s (attempt {attempt + 1}/{len(delays)})...")
                time.sleep(backoff)
                continue
            raise RuntimeError(f"OpenRouter connection failed after {num_attempts} attempts: {exc}") from exc

    usage = body.get("usage", {}) or {}
    choices = body.get("choices") or []
    choice = choices[0] if choices else {}
    cost = usage.get("cost")
    with log_path.open("a", encoding="utf-8") as log:
        log.write(json.dumps({
            "timestamp": datetime.now(timezone.utc).isoformat(),
            "model": model.model_id,
            "generation_id": body.get("id"),
            "prompt_tokens": usage.get("prompt_tokens"),
            "completion_tokens": usage.get("completion_tokens"),
            "reasoning_tokens": (
                usage.get("completion_tokens_details") or {}
            ).get("reasoning_tokens"),
            "response_chars": len(
                (choice.get("message") or {}).get("content") or ""
            ),
            "requested_reasoning": payload.get("reasoning"),
            "cost_usd": cost,
            "finish_reason": choice.get("finish_reason"),
        }) + "\n")
        log.flush()
        os.fsync(log.fileno())
    if cost is None and budget is not None:
        raise RuntimeError("API response omitted cost; reconcile usage before continuing")
    if choice.get("finish_reason") != "stop":
        raise RuntimeError(f"Incomplete model response: {choice.get('finish_reason')}")
    content = (choice.get("message") or {}).get("content")
    if not isinstance(content, str) or not content.strip():
        raise RuntimeError("Empty model response")

    return LLMCall(
        model=model.model_id,
        prompt=prompt_record,
        response=content,
        prompt_tokens=int(usage.get("prompt_tokens", 0)),
        completion_tokens=int(usage.get("completion_tokens", 0)),
        cost_usd=float(usage.get("cost", 0.0) or 0.0),
        wall_time_s=wall_time_s,
    )
