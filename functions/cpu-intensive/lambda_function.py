import time


def sieve_of_eratosthenes(limit: int) -> list[int]:
    """Find all prime numbers up to `limit` using the Sieve of Eratosthenes."""
    if limit < 2:
        return []

    is_prime = bytearray([1]) * (limit + 1)
    is_prime[0] = 0
    is_prime[1] = 0

    for i in range(2, int(limit**0.5) + 1):
        if is_prime[i]:
            is_prime[i * i :: i] = bytearray(len(is_prime[i * i :: i]))

    return [i for i, v in enumerate(is_prime) if v]


def handler(event, _context):
    limit = int(event.get("n", 100_000))

    start = time.perf_counter()
    primes = sieve_of_eratosthenes(limit)
    elapsed_ms = (time.perf_counter() - start) * 1000

    return {
        "n": limit,
        "prime_count": len(primes),
        "largest_prime": primes[-1] if primes else None,
        "compute_time_ms": round(elapsed_ms, 3),
    }
