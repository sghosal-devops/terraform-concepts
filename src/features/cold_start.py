"""
Feature: Cold Start vs Hot Start

Cold Start: Lambda spins up a NEW execution environment.
  - Downloads code, starts runtime, runs module-level code, then calls handler()
  - Slower first invocation

Hot Start: Lambda REUSES an existing execution environment.
  - Skips initialization, jumps straight to handler()
  - Faster, and module-level variables (like invocation_count) persist

Key tip: Put expensive init (DB connections, config loads) at module level
so they only run once on cold start, not on every invocation.
"""

import time

# Module-level code — runs ONCE on cold start, persists across hot starts
cold_start_time = time.time()
invocation_count = 0


def run(context):
    global invocation_count
    invocation_count += 1

    uptime = round(time.time() - cold_start_time, 2)
    is_cold = invocation_count == 1

    return {
        "feature": "cold_start",
        "invocation_count": invocation_count,   # resets to 1 on cold start
        "container_uptime_seconds": uptime,      # small = cold start, large = hot start
        "is_cold_start": is_cold,
        "tip": "Put DB connections at module level to avoid reconnecting on every invocation"
    }
