#!/bin/bash
# Claude Code -> Qwen4-35B-A3B (IQ3_XXS, Strata) on the Windows PC on the home network. 262k context, no key needed.
# The PC must be awake. After a wake the model loads on the first request (takes a few seconds).
export ANTHROPIC_BASE_URL="${QWEN_URL:-http://pc:8080}"
export ANTHROPIC_AUTH_TOKEN="sk-local"
export ANTHROPIC_MODEL="qwen4-35b-a3b"
export ANTHROPIC_DEFAULT_OPUS_MODEL="qwen4-35b-a3b"
export ANTHROPIC_DEFAULT_SONNET_MODEL="qwen4-35b-a3b"
export ANTHROPIC_DEFAULT_HAIKU_MODEL="qwen4-35b-a3b"
export CLAUDE_CODE_SUBAGENT_MODEL="qwen4-35b-a3b"
export CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
export API_TIMEOUT_MS=3600000
export CLAUDE_CODE_MAX_CONTEXT_TOKENS=200000
# --strict-mcp-config: no MCP servers, so the prompt stays small and the server's cache keeps working.
exec claude --strict-mcp-config "$@"
