"""
Feature: General Configuration

Covers what you see under Configuration > General configuration in console:
  - Memory (128MB to 10240MB) — CPU scales proportionally
  - Timeout (1s to 900s)      — Lambda kills function if exceeded
  - Ephemeral storage         — /tmp directory size (512MB to 10240MB)
  - Architecture              — x86_64 or arm64 (Graviton)
"""

import os
import time


def run(context):
    # demonstrate /tmp ephemeral storage — write and read a file
    tmp_file = "/tmp/test.txt"
    write_time = time.time()
    with open(tmp_file, "w") as f:
        f.write("Lambda ephemeral storage test")
    read_content = open(tmp_file).read()
    tmp_latency_ms = round((time.time() - write_time) * 1000, 2)

    return {
        "feature": "general_config",

        # MEMORY — how much RAM this invocation has
        # CPU is NOT a separate setting — it scales with memory automatically
        # 128MB  = ~0.08 vCPU
        # 1769MB = 1 full vCPU
        # 3538MB = 2 vCPUs
        "memory_allocated_mb": context.memory_limit_in_mb,

        # TIMEOUT — how much time is left before Lambda kills this invocation
        # If remaining_ms hits 0, you get: Task timed out after X seconds
        "timeout_remaining_ms": context.get_remaining_time_in_millis(),

        # EPHEMERAL STORAGE — /tmp is the only writable directory in Lambda
        # Files written here persist across hot starts in the same container
        # But wiped on cold start — don't rely on it for persistent storage
        "tmp_write_read_ms": tmp_latency_ms,
        "tmp_content": read_content,

        # ARCHITECTURE — x86_64 or arm64
        # arm64 (Graviton2) is ~20% cheaper and often faster for most workloads
        "architecture": os.environ.get("AWS_EXECUTION_ENV", "unknown"),

        "tips": [
            "More memory = more CPU = faster execution (and higher cost)",
            "Set timeout just above your expected max duration — not 900s by default",
            "/tmp persists across hot starts — useful for caching files between invocations",
            "arm64 is cheaper than x86_64 for same memory — switch unless you need x86"
        ]
    }
