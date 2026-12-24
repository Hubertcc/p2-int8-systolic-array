"""Bit-exact signed INT8 GEMM reference."""
import numpy as np

def wrap(x):
    return (x + 2**31) % 2**32 - 2**31

def gemm(a, b):
    x, y = np.asarray(a), np.asarray(b)
    if x.ndim != 2 or y.shape != (x.shape[1], x.shape[0]) or not 1 <= x.shape[1] <= 256:
        raise ValueError("Expected D x K and K x D, K in 1..256")
    for z in (x, y):
        if z.dtype.kind not in 'iu' or z.min() < -128 or z.max() > 127:
            raise ValueError("INT8 inputs required")
    result = [[wrap(sum(int(p)*int(q) for p,q in zip(row,col)))
               for col in y.T] for row in x]
    np.testing.assert_array_equal(result, x.astype(np.int64) @ y.astype(np.int64))
    return result

A = [[1,-2,3],[-4,5,-6]]
B = [[7,-8],[9,10],[-11,12]]

def verify():
    cases = [(A,B,[[-44,8],[83,10]]), ([[-128]],[[127]],[[-16256]]),
             ([[-128]*256],[[-128]]*256,[[4194304]]),
             ([[0]],[[127]],[[0]]), ([[127]],[[127]],[[16129]])]
    for a,b,c in cases:
        np.testing.assert_array_equal(gemm(a,b),c)
    for v,target in [(2147483648,-2147483648),(-2147483649,2147483647)]:
        np.testing.assert_equal(wrap(v),target)
        np.testing.assert_equal(np.int64(v).astype(np.int32),target)
    for k in (0,257):
        try:
            gemm([[1]*k],[[1]]*k)
        except ValueError:
            continue
        raise AssertionError("invalid K accepted")
    print("PASS golden: 5 matrices, 2 wrap boundaries, 2 invalid K")
