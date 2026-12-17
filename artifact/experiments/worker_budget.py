"""Respect the worker budget assigned to a routed check.

For standalone runs the default is four. A caller may request fewer
workers, including a single worker for serial reproduction.
"""
import os


def budget():
    count = int(os.environ.get("ANY_CHECK_JOBS") or "4")
    if count < 1:
        raise ValueError("ANY_CHECK_JOBS must be positive")
    return count


def workers(requested=None):
    limit = budget()
    if requested is None:
        return limit
    if not 1 <= requested <= limit:
        raise ValueError(f"--workers must be between 1 and {limit}")
    return requested


def native_limits(processes):
    """Share the allocation between outer workers and numerical libraries."""
    limit = budget()
    if not 1 <= processes <= limit:
        raise ValueError("process count is outside the worker budget")
    threads = str(limit // processes)
    for name in ("OPENBLAS_NUM_THREADS", "OMP_NUM_THREADS", "MKL_NUM_THREADS",
                 "VECLIB_MAXIMUM_THREADS", "BLIS_NUM_THREADS", "NUMEXPR_NUM_THREADS"):
        os.environ[name] = threads
