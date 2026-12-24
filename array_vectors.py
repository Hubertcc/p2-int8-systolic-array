"""Generate independent, reproducible stimuli and Python GEMM answers."""
import hashlib
import random
from pathlib import Path

from golden import gemm

SEED = 20261223
def write_cases(path, count, D=4, start=0, seen=None):
    if seen is None:
        seen = set()
    coverage = {"K=1..4": 0, "K=5..65": 0, "K=66..256": 0}
    stalled_in = stalled_out = 0

    def emit(handle, a, b, gaps, stalls):
        k = len(b)
        expected = gemm(a, b)
        print(k, file=handle)
        for index in range(k):
            a_word = bytes(a[row][index] & 255 for row in reversed(range(D))).hex()
            b_word = bytes(value & 255 for value in reversed(b[index])).hex()
            print(a_word, b_word, gaps[index], file=handle)
        for index in range(D*D):
            print(expected[index//D][index%D], stalls[index], file=handle)

    with path.open("w", encoding="ascii", newline="\n") as handle:
        print(count, file=handle)
        if not count:
            directed = [(1, 0, 0), (3, -128, 127), (256, -128, -128), (64, 127, 127)]
            for k, a_value, b_value in directed:
                emit(handle, [[a_value]*k for _ in range(D)],
                     [[b_value]*D for _ in range(k)], [0]*k, [0]*(D*D))
            k = 5
            a = [[0]*k for _ in range(D)]
            b = [[0]*D for _ in range(k)]
            a[-1][4], b[4][-1] = -128, 127
            stalls = [0]*(D*D)
            stalls[0], stalls[len(stalls)//2], stalls[-1] = 2, 3, 1
            emit(handle, a, b, [2, 0, 1, 0, 3], stalls)
        for index in range(start, start+count):
            rng = random.Random((SEED << 32) + index)
            low, high = [(1,4), (5,65), (66,256)][index % 3]
            k = rng.randint(low, high)
            a = [[rng.randint(-128,127) for _ in range(k)] for _ in range(D)]
            b = [[rng.randint(-128,127) for _ in range(D)] for _ in range(k)]
            digest = hashlib.sha256(bytes(value & 255 for row in a+b for value in row)).digest()
            if digest in seen:
                raise AssertionError(f"duplicate input case {index}")
            seen.add(digest)
            gaps = [rng.randrange(1+(index % 4)) for _ in range(k)]
            stalls = [rng.randrange(1+((index//4) % 4)) for _ in range(D*D)]
            stalled_in += any(gaps)
            stalled_out += any(stalls)
            coverage[f"K={low}..{high}"] += 1
            emit(handle, a, b, gaps, stalls)
    print(f"vectors={path.name} seed={SEED} random={count} case_start={start} coverage={coverage} "
          f"input_bubbles={stalled_in} output_stalls={stalled_out} "
          f"sha256={hashlib.sha256(path.read_bytes()).hexdigest()}")
