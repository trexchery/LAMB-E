"""The arithmetic black box that LAMB is written over: the interface, and an instrumented reference back end.

This file is the contract between LAMB (key generation, this stream) and an MPC back end (the Wings MPC stream).
`lamb.py` uses ONLY the public methods of class `Abb` below. A real back end implements the same methods on
authenticated shares. The reference back end here executes every command ideally, counts what a real back end
would have to provide, and checks every precondition against the true value, so a run of the protocol is also
a test of the paper's bound table (paper/05-costs.md, sections 5.2 and 5.11).

Research code. Not constant time, not a secure implementation of anything: there are no parties.

Conventions
-----------
* Field: F_P, P = (2^228 - 31) 2^228 + 1, the 456-bit prime of the LAMB-E/121 set (paper/05-costs.md, section
  5.11; the MPC stream's 456-bit candidate). A Proth number: 7 is a witness, 7^((P-1)/2) = -1 mod P, so P is
  prime; 2^228 divides P - 1. A shared value represents a signed integer through its centred residue in
  (-P/2, P/2); centred means |x| <= (P-1)/2. Unmasked bounded inputs are below 2^307. (The port ran at P = (2^192 - 49) 2^192 + 1,
  kappa = 80, until task lamb-port-121, 2026-12-05.)
* Handles: a `Shared` is an opaque handle. Protocol code never reads a value except through `open`.
  (`test_lamb.py` checks that `lamb.py`, `limbs.py` and `ringops.py` contain no access to a handle's value.)
* Vectors: commands take and return Python lists of handles and act element-wise; one call is one batch (one
  round of multiplications or openings, whatever its length).
* Local commands (`add`, `sub`, `scale`, `scale_each`, `add_const`, `lin`, `linear`) cost nothing: a real back
  end applies them to every party's shares.
* Preconditions: a derived command takes `bits`, a PUBLIC bound with |x| < 2^bits for every input, and needs
  bits + 1 + kappa <= 455, kappa = 147 (the statistical masking of its realisation). The reference back end
  raises `BoundViolation` if the true value breaks the bound: bounds must come from public parameters only.

Rules E9 and E9-d (paper/06-security-model.md, section 6.2; the order of checks a real back end must keep)
----------------------------------------------------------------------------------------------------------
* Rule E9: `open` returns the stored value or the session aborts. Before an honest party sends its share of a
  value LAMB opens, a passed MAC check covers every earlier opening of the instance; the opened value itself
  is checked before it is returned (check, open, check, release).
* Rule E9-d (task lamb-port-121, 2026-12-05; it REPLACES E9's former permission to check the masked openings
  inside multiplications and derived commands "in batches, before the next key-dependent opening"): an honest
  party sends its share of any statistically masked opening (a mask shorter than P: the openings inside
  truncations, comparisons, bit decompositions) or binary masked opening (a value masked by random bits and
  opened, as in a conversion from the Boolean domain) only after a passed check covering every earlier opening
  of the instance, in both domains (arithmetic and Boolean). Exempt from that preceding check, though inside the
  window of the next one: openings of values that depend only on fresh random inputs not yet used, namely Beaver
  openings (epsilon, delta and their Boolean analogues), coin bits and predicates of fresh random bits (the threshold of `trunc_th`, the
  accept bits of `rand_nonzero_mod`) and the openings of the preprocessing edaBit check.
  Why: an unchecked deviation e in a Beaver opening turns a stored z = x y into z + e y with consistent MACs;
  a statistically masked opening of z + e y before the next check reveals y (LAMBS finding K2:
  research/wings-mpc, mpc-nparty-keygen/notes/01-design.md section 2.5 at c188d4b; confirmed by that stream's
  independent review REVIEW-1 at d4d526a). The check that follows fails, but y is already known.
* The reference back end keeps this order and records it (`Abb.schedule`, if `log_schedule`): every opening is
  an event of kind "beaver", "coin", "masked" or "open"; a check is inserted before every "masked" and "open"
  event whose window is not empty, and after every "open". `e9d_violations(schedule)` checks any back end's
  schedule in that format. `Abb(e9d=False)` keeps the former batching schedule (checks only around `open`):
  a negative control, never for real use.

Counting (class Meter)
----------------------
triples            one per secret-by-secret multiplication in F_P
opened             field elements opened by the protocol itself
masked_openings    one per truncation, comparison, bit decomposition and conversion word (N_open of delta_ABB)
rand_bits[purpose] shared uniform bits consumed
rand_ints[k]       shared uniform integers below 2^k (a back end may serve them as edaBits)
trunc[m], trunc_th[m]   exact / threshold truncations by m bits
cmp[b]             sign tests on values below 2^b
bitdec_bits        bits produced by bit decompositions;  bool_and: AND gates of Boolean sub-circuits
and_equiv()        the paper's unit: m per truncation by m bits, b per sign test of a b-bit value, 1 per
                   decomposed bit and per Boolean AND
checks[reason]     MAC checks in the order the commands are issued (one check per derived call, excluding internal checks; independent commands issued
                   one after the other could share a check): "E9-d" before a masked opening, "E9 before open",
                   "E9 release" after an `open`
Rounds: three clocks per handle. `depth_c` charges 1 per multiplication or opening batch and 2 per derived
command (a constant-round realisation); `depth_l` charges 1 + ceil(log2(width)) per derived command (a
logarithmic-depth Boolean circuit). Anything created after an opening starts no earlier than that opening.
`depth_d` counts LAYERS of masked openings: a derived command (or a conversion, or an `open`) is in the layer
after the last layer its inputs depend on, and after the last `open`; one E9-d check before each layer is what a
realisation that batches independent commands needs (a lower count beside `checks`; `rounds_d` is the number of
layers).
"""
from __future__ import annotations

import math
import random
from collections import Counter

P = (2 ** 228 - 31) * 2 ** 228 + 1
assert pow(7, (P - 1) // 2, P) == P - 1          # Proth witness 7: P is prime (2^228 > (2^228 - 31))
assert P.bit_length() == 456 and (P - 1) % (1 << 228) == 0
HALF_P = P // 2
KAPPA = 147
FIELD_BITS = 455
assert HALF_P >> FIELD_BITS == 0 and HALF_P >> (FIELD_BITS - 1) == 1   # centred residues: |x| < 2^455

KINDS = ("beaver", "coin", "masked", "open")     # opening events; "check" is the fifth kind of a schedule entry


class BoundViolation(AssertionError):
    """a value given to a derived command exceeds the public bound the protocol declared for it"""


class Aborted(RuntimeError):
    """the session was aborted"""


class Shared:
    """opaque handle to a value inside the black box"""
    __slots__ = ("_Shared__v", "depth_c", "depth_l", "depth_d")

    def __init__(self, v, depth_c, depth_l, depth_d=0):
        self.__v = v
        self.depth_c = depth_c
        self.depth_l = depth_l
        self.depth_d = depth_d


def _raw(h: Shared) -> int:
    return h._Shared__v           # back-end use only


class Meter:
    def __init__(self):
        self.triples = 0
        self.opened = 0
        self.masked_openings = 0
        self.rand_bits = Counter()
        self.rand_ints = Counter()
        self.trunc = Counter()
        self.trunc_th = Counter()
        self.cmp = Counter()
        self.bitdec_bits = 0
        self.bool_and = 0
        self.b2a = 0
        self.rounds_c = 0
        self.rounds_l = 0
        self.rounds_d = 0
        self.calls = Counter()
        self.checks = Counter()
        self.beaver_openings = 0      # epsilon and delta: 2 per triple, 2 per Boolean AND (exempt from E9-d)
        self.coin_openings = 0        # public coins (thresholds, accept bits; exempt from E9-d)

    def and_equiv(self) -> int:
        return (sum(m * c for m, c in self.trunc.items()) + sum(m * c for m, c in self.trunc_th.items())
                + sum(b * c for b, c in self.cmp.items()) + self.bitdec_bits + self.bool_and)

    def n_trunc(self) -> int:
        return sum(self.trunc.values()) + sum(self.trunc_th.values())

    def n_cmp(self) -> int:
        return sum(self.cmp.values())

    def n_checks(self) -> int:
        return sum(self.checks.values())

    def summary(self) -> dict:
        return dict(triples=self.triples, truncations=self.n_trunc(), comparisons=self.n_cmp(),
                    and_equiv=self.and_equiv(), opened=self.opened, masked_openings=self.masked_openings,
                    rand_bits=sum(self.rand_bits.values()),
                    rand_int_bits=sum(k * c for k, c in self.rand_ints.items()),
                    rounds_const=self.rounds_c, rounds_log=self.rounds_l, layers=self.rounds_d,
                    checks=self.n_checks(), checks_e9d=self.checks["E9-d"])

    def snapshot(self) -> dict:
        """a deep copy of every counter, for per-stage differences"""
        return dict(triples=self.triples, opened=self.opened, masked_openings=self.masked_openings,
                    rand_bits=Counter(self.rand_bits), rand_ints=Counter(self.rand_ints),
                    trunc=Counter(self.trunc), trunc_th=Counter(self.trunc_th), cmp=Counter(self.cmp),
                    bitdec_bits=self.bitdec_bits, bool_and=self.bool_and, b2a=self.b2a,
                    and_equiv=self.and_equiv(), truncations=self.n_trunc(), comparisons=self.n_cmp(),
                    checks=Counter(self.checks), layers=self.rounds_d)


def centred(x: int) -> int:
    x %= P
    return x - P if x > HALF_P else x


def e9d_violations(schedule):
    """Rules E9 and E9-d on a schedule: a list of (kind, label, n) with kind in KINDS or "check", in the order a
    back end sent them. Returns the entries that break the rules: a "masked" or "open" event sent while an
    earlier opening is not covered by a passed check, an "open" not followed at once by a check (its value
    would be used unchecked), and an unknown kind. "beaver" and "coin" events need no preceding check."""
    bad = []
    pending = 0
    last = None
    for i, (kind, label, n) in enumerate(schedule):
        if last == "open" and kind != "check":
            bad.append((i, "open not followed by its check", schedule[i - 1][1]))
        last = kind
        if kind == "check":
            pending = 0
            continue
        if kind not in KINDS:
            bad.append((i, "unknown kind", kind))
            continue
        if kind in ("masked", "open") and pending:
            bad.append((i, kind, label, pending))
        pending += n
    if last == "open":
        bad.append((len(schedule), "open not followed by its check", schedule[-1][1]))
    return bad


class Abb:
    """Reference back end. `coins` supplies the black box's randomness (an object with getrandbits(k));
    a seeded random.Random makes a run reproducible. `poly_source`, if given, is a callable returning the next
    sampled polynomial for `sample_poly` (tests use the reference's candidate stream so that the protocol sees
    exactly the candidates the reference sees). `e9d=False` keeps the former batching schedule (negative
    control only); `log_schedule=True` records every opening and check in `self.schedule`."""

    def __init__(self, coins=None, poly_source=None, e9d=True, log_schedule=False):
        self._coins = coins if coins is not None else random.SystemRandom()
        self._poly_source = poly_source
        self.meter = Meter()
        self._floor_c = 0             # nothing created now can be available earlier than the last opening
        self._floor_l = 0
        self._floor_d = 0             # the layer of the last `open`: later layers come after it
        self.transcript = []          # everything a corrupt party sees: ("open", label, values), ("coins", ..)
        self.aborted = False
        self._linear_checked = set()
        self.e9d = e9d
        self._pending = 0             # openings since the last passed check (every kind)
        self.schedule = [] if log_schedule else None

    # ------------------------------------------------------------------ internals (not part of the interface)
    def _new(self, value: int, dc: int, dl: int, dd: int = 0) -> Shared:
        dc, dl, dd = max(dc, self._floor_c), max(dl, self._floor_l), max(dd, self._floor_d)
        if dc > self.meter.rounds_c:
            self.meter.rounds_c = dc
        if dl > self.meter.rounds_l:
            self.meter.rounds_l = dl
        if dd > self.meter.rounds_d:
            self.meter.rounds_d = dd
        return Shared(value % P, dc, dl, dd)

    @staticmethod
    def _val(h: Shared) -> int:
        return centred(_raw(h))

    @staticmethod
    def _d(hs):
        dc = dl = dd = 0
        for h in hs:
            if h.depth_c > dc:
                dc = h.depth_c
            if h.depth_l > dl:
                dl = h.depth_l
            if h.depth_d > dd:
                dd = h.depth_d
        return dc, dl, dd

    def _checked(self, h: Shared, bits: int, what: str) -> int:
        if bits + 1 + KAPPA > FIELD_BITS:
            raise BoundViolation("%s: declared bound 2^%d leaves no room for kappa in the field" % (what, bits))
        v = self._val(h)
        if abs(v) >= 1 << bits:
            raise BoundViolation("%s: value of %d bits exceeds the declared bound 2^%d"
                                 % (what, abs(v).bit_length(), bits))
        return v

    def _check(self, reason: str):
        """a passed MAC check of every opening so far (the reference back end has no adversary: it passes)"""
        self.meter.checks[reason] += 1
        if self.schedule is not None:
            self.schedule.append(("check", reason, self._pending))
        self._pending = 0

    def _window(self, kind: str, label: str, n: int):
        """an opening event of n elements enters the window of the next check; Rules E9 and E9-d first"""
        if n <= 0:
            return
        if self._pending and (kind == "open" or (kind == "masked" and self.e9d)):
            self._check("E9-d" if kind == "masked" else "E9 before open")
        if kind == "beaver":
            self.meter.beaver_openings += n
        elif kind == "coin":
            self.meter.coin_openings += n
        if self.schedule is not None:
            self.schedule.append((kind, label, n))
        self._pending += n

    def debug_reveal(self, hs):
        """TESTS ONLY: the true values. Protocol code must not call this."""
        return [self._val(h) for h in hs]

    # ------------------------------------------------------------------ primitive commands
    def const(self, values):
        """public constants as shared values"""
        return [self._new(int(v), 0, 0) for v in values]

    def rand_bits(self, n: int, purpose: str = "bits"):
        self.meter.rand_bits[purpose] += n
        return [self._new(self._coins.getrandbits(1), 0, 0) for _ in range(n)]

    def rand_ints(self, k: int, n: int, purpose: str = "ints"):
        """n shared integers, uniform in [0, 2^k)"""
        self.meter.rand_ints[k] += n
        self.meter.calls["rand_ints:" + purpose] += n
        return [self._new(self._coins.getrandbits(k), 0, 0) for _ in range(n)]

    def lin(self, terms, const: int = 0):
        """one value: const + sum c_i * x_i for (c_i, x_i) in terms, public integers c_i"""
        dc, dl, dd = self._d([x for _, x in terms])
        return self._new(const + sum(int(c) * _raw(x) for c, x in terms), dc, dl, dd)

    def add(self, xs, ys):
        return [self._new(_raw(x) + _raw(y), max(x.depth_c, y.depth_c), max(x.depth_l, y.depth_l),
                          max(x.depth_d, y.depth_d)) for x, y in zip(xs, ys)]

    def sub(self, xs, ys):
        return [self._new(_raw(x) - _raw(y), max(x.depth_c, y.depth_c), max(x.depth_l, y.depth_l),
                          max(x.depth_d, y.depth_d)) for x, y in zip(xs, ys)]

    def scale(self, c: int, xs):
        c = int(c)
        return [self._new(c * _raw(x), x.depth_c, x.depth_l, x.depth_d) for x in xs]

    def scale_each(self, cs, xs):
        return [self._new(int(c) * _raw(x), x.depth_c, x.depth_l, x.depth_d) for c, x in zip(cs, xs)]

    def add_const(self, xs, cs):
        return [self._new(_raw(x) + int(c), x.depth_c, x.depth_l, x.depth_d) for x, c in zip(xs, cs)]

    def linear(self, fn, xs, key=None):
        """apply a PUBLIC F_P-linear map `fn: list[int] -> list[int]` (integers modulo P) to a shared vector.
        Local in a real back end (applied to every party's share and MAC vectors). `key` names the map; the
        reference back end tests each named map once for linearity on random vectors."""
        vals = [_raw(x) for x in xs]
        if key is not None and (key, len(xs)) not in self._linear_checked:
            rnd = random.Random(0x1A3B)
            u = [rnd.randrange(P) for _ in xs]
            w = [rnd.randrange(P) for _ in xs]
            a = rnd.randrange(P)
            lhs = fn([(a * s + t) % P for s, t in zip(u, w)])
            rhs = [(a * s + t) % P for s, t in zip(fn(u), fn(w))]
            if [z % P for z in lhs] != rhs:
                raise AssertionError("map %r is not linear over F_P" % (key,))
            self._linear_checked.add((key, len(xs)))
        dc, dl, dd = self._d(xs)
        return [self._new(v, dc, dl, dd) for v in fn(vals)]

    def mul(self, xs, ys):
        """element-wise products: one triple each, one round for the whole batch. Its Beaver openings
        (epsilon, delta) are uniform whatever the operands: exempt from E9-d, inside the next check's window."""
        assert len(xs) == len(ys)
        self.meter.triples += len(xs)
        dc, dl, dd = self._d(xs)
        dc2, dl2, dd2 = self._d(ys)
        dc, dl, dd = max(dc, dc2) + 1, max(dl, dl2) + 1, max(dd, dd2)
        self._window("beaver", "mul", 2 * len(xs))
        return [self._new(_raw(x) * _raw(y), dc, dl, dd) for x, y in zip(xs, ys)]

    def open(self, xs, label: str):
        """centred integers. One round; after it nothing is available earlier. Rule E9: a passed check of every
        earlier opening before the shares are sent, and a check of this opening before the values return."""
        if self.aborted:
            raise Aborted()
        self.meter.opened += len(xs)
        dc, dl, dd = self._d(xs)
        self._window("open", label, len(xs))
        self._floor_c, self._floor_l = max(self._floor_c, dc + 1), max(self._floor_l, dl + 1)
        self._floor_d = max(self._floor_d, dd) + 1          # the opening occupies a layer of its own
        self.meter.rounds_c = max(self.meter.rounds_c, self._floor_c)
        self.meter.rounds_l = max(self.meter.rounds_l, self._floor_l)
        self.meter.rounds_d = max(self.meter.rounds_d, self._floor_d)
        out = [self._val(x) for x in xs]
        self.transcript.append(("open", label, out))
        self._check("E9 release")
        return out

    def public_coins(self, label: str, values):
        """record coins that the realisation makes public (thresholds, accept bits); returns them. Openings of
        fresh random bits: exempt from E9-d, inside the next check's window."""
        self.transcript.append(("coins", label, list(values)))
        self._window("coin", label, len(values))
        return list(values)

    # ------------------------------------------------------------------ derived commands
    def _derived(self, hs, width: int):
        """clocks of a derived command's outputs; its masked openings are in the layer after its inputs' and
        after the last `open`"""
        dc, dl, dd = self._d(hs)
        return dc + 2, dl + 1 + max(1, math.ceil(math.log2(max(2, width)))), max(dd, self._floor_d) + 1

    def trunc(self, xs, m: int, bits: int):
        """exact floor(x / 2^m) for |x| < 2^bits"""
        self.meter.trunc[m] += len(xs)
        self.meter.masked_openings += len(xs)
        dc, dl, dd = self._derived(xs, m)
        self._window("masked", "trunc", len(xs))
        return [self._new(self._checked(x, bits, "trunc") >> m, dc, dl, dd) for x in xs]

    def trunc_th(self, xs, m: int, bits: int, label: str = "tau"):
        """threshold truncation: floor((x + t) / 2^m) with t uniform in [0, 2^m), made PUBLIC (tau = t / 2^m).
        Returns (results, thresholds). This is what probabilistic truncation computes: t = 2^m - 1 - c' for the
        opened low part c'. The threshold is a public coin drawn after x is fixed; the masked opening of the
        truncation follows a check that covers it (E9-d)."""
        self.meter.trunc_th[m] += len(xs)
        self.meter.masked_openings += len(xs)
        dc, dl, dd = self._derived(xs, m)
        ts = [self._coins.getrandbits(m) for _ in xs]
        self.public_coins(label, ts)
        self._window("masked", "trunc_th", len(xs))
        return [self._new((self._checked(x, bits, "trunc_th") + t) >> m, dc, dl, dd) for x, t in zip(xs, ts)], ts

    def ltz(self, xs, bits: int):
        """shared bits [x < 0] for |x| < 2^bits"""
        self.meter.cmp[bits] += len(xs)
        self.meter.masked_openings += len(xs)
        dc, dl, dd = self._derived(xs, bits)
        self._window("masked", "ltz", len(xs))
        return [self._new(1 if self._checked(x, bits, "ltz") < 0 else 0, dc, dl, dd) for x in xs]

    def bitdec(self, xs, k: int):
        """k shared bits (least significant first) of each 0 <= x < 2^k"""
        self.meter.bitdec_bits += k * len(xs)
        self.meter.masked_openings += len(xs)
        dc, dl, dd = self._derived(xs, k)
        self._window("masked", "bitdec", len(xs))
        out = []
        for x in xs:
            v = self._checked(x, k, "bitdec")
            if v < 0:
                raise BoundViolation("bitdec of a negative value")
            out.append([self._new((v >> i) & 1, dc, dl, dd) for i in range(k)])
        return out

    def bool_gate(self, kind: str, xs, ys=None):
        """element-wise Boolean gates on shared bits: 'and', 'or', 'xor', 'not'. AND and OR cost one Boolean
        AND each (two Boolean Beaver openings, exempt from E9-d); XOR and NOT are free."""
        vals = [self._val(x) for x in xs]
        if any(v not in (0, 1) for v in vals):
            raise BoundViolation("bool_gate on a non-bit")
        if kind == "not":
            return [self._new(1 - v, x.depth_c, x.depth_l, x.depth_d) for v, x in zip(vals, xs)]
        vy = [self._val(y) for y in ys]
        if any(v not in (0, 1) for v in vy):
            raise BoundViolation("bool_gate on a non-bit")
        f = {"and": lambda a, b: a & b, "or": lambda a, b: a | b, "xor": lambda a, b: a ^ b}[kind]
        step = 0 if kind == "xor" else 1
        if step:
            self.meter.bool_and += len(xs)
            self._window("beaver", "bool " + kind, 2 * len(xs))
        dc, dl, dd = self._d(list(xs) + list(ys))
        return [self._new(f(a, b), dc + step, dl + step, dd) for a, b in zip(vals, vy)]


    # ------------------------------------------------- Appendix K. Ideal-box word emulation.
    # Model the fixed private Boolean networks by their integer functions,
    # including the two conversion boundaries and padded AND ceilings. These
    # are fixed upper bounds, not measured gate counts or round estimates.
    def _boolean_words(self, xs, width):
        rows = self.bitdec(xs, width)
        return [sum(self._val(bit) << i for i, bit in enumerate(row)) for row in rows]

    def _boolean_return(self, values, width, label, gates, sources):
        size = len(values)*width
        self.meter.bool_and += gates
        self._window("beaver", label + " Boolean ceiling", 2*gates)
        self.meter.b2a += size
        self.meter.masked_openings += size
        self._window("masked", label + " bit conversions", size)
        dc, dl, dd = self._d(sources)
        if any(not (0 <= v <= 1 if width == 1 else -(1 << (width-1)) <= v < (1 << (width-1)))
               for v in values):
            raise BoundViolation("recovery output word")
        return [self._new(v, dc+gates+3, dl+gates+3, max(dd, self._floor_d)+2) for v in values]

    def coprime_test(self, limbs_a, limbs_b):
        import recovery
        assert len(limbs_a) == len(limbs_b) == 29
        def unpack(xs):
            return sum(t << (128*i) for i,t in enumerate(self._boolean_words(xs,128)))
        ok = recovery.binary_test(unpack(limbs_a),unpack(limbs_b))
        return self._boolean_return([ok], 1, "binary gcd", recovery.BINARY_AND, limbs_a+limbs_b)[0]

    def private_completion(self, f, g):
        import recovery
        xs = f+g
        words = self._boolean_words(self.add_const(xs,[32]*len(xs)),6)
        A = [v-32 for v in words]
        n = recovery.N
        sol = recovery.completion(A[:n], A[n:])
        out = self._boolean_return(sol, 12, "private solution", recovery.SOLVE_AND, xs)
        return out[:n],out[n:]

    def prefix_or(self, bits_msb_first):
        """prefix OR of shared bits, most significant first: p_i = b_0 | .. | b_i (k Boolean ANDs)"""
        k = len(bits_msb_first)
        self.meter.bool_and += k
        self._window("beaver", "prefix_or", 2 * k)
        dc, dl, dd = self._d(bits_msb_first)
        dc, dl = dc + 2, dl + 1 + max(1, math.ceil(math.log2(max(2, k))))
        out, acc = [], 0
        for b in bits_msb_first:
            v = self._val(b)
            if v not in (0, 1):
                raise BoundViolation("prefix_or on a non-bit")
            acc |= v
            out.append(self._new(acc, dc, dl, dd))
        return out

    def sample_poly(self, n: int, table):
        """n shared coefficients distributed as the FN-DSA proposal for one polynomial: the table law T^n
        conditioned on an odd coefficient sum. Realisation (03, step S1): per coefficient 15 shared random bits
        and a sign bit, magnitude = #{j : v < table[j]} by comparisons with public constants in a Boolean
        circuit; for the last coefficient one sample of T | even and one of T | odd, selected by the secret
        parity of the others; conversion of each value to F_P. Counted: 16 (n + 1) random bits,
        15 * len(table) Boolean ANDs per sample (n + 1 samples), one conversion word per coefficient (a binary
        masked opening: E9-d). The reference back end takes the polynomial from `poly_source` when one is given
        (the reference's own sampler), else samples the law directly."""
        self.meter.rand_bits["S1"] += 16 * (n + 1)
        self.meter.bool_and += 15 * len(table) * (n + 1)
        self.meter.b2a += n
        self.meter.masked_openings += n
        self._window("beaver", "S1 circuit", 2 * 15 * len(table) * (n + 1))
        self._window("masked", "S1 conversion", n)
        coeffs = list(self._poly_source()) if self._poly_source is not None else self._sample_proposal(n, table)
        assert len(coeffs) == n and sum(coeffs) % 2 == 1
        dl = 1 + math.ceil(math.log2(15 * len(table)))
        layer = self._floor_d + 1
        return [self._new(c, 2, dl, layer) for c in coeffs]

    def _sample_proposal(self, n, table):
        def one():
            u = self._coins.getrandbits(16)
            v = u >> 1
            a = sum(1 for t in table if v < t)
            return -a if (u & 1) else a
        coeffs = [one() for _ in range(n - 1)]
        # Fixed parity table. Each parity class has mass 32768/65536.
        # This is an ideal-box sampler, with no timing/security claim for Python.
        def conditional(parity):
            u = self._coins.getrandbits(16)
            count = u >> 1
            rows = [1 << 15, *table, 0]
            for a in range(parity, len(rows) - 1, 2):
                count -= 2 * (rows[a] - rows[a + 1])
                if count < 0:
                    return -a if u & 1 else a
            raise ValueError("unbalanced proposal table")
        ends = [conditional(0), conditional(1)]
        return coeffs + [ends[1 - sum(coeffs) % 2]]

    def rand_nonzero_mod(self, q: int, n: int, max_trials=None):
        """n shared integers uniform in [1, q - 1] (rejection from uniform integers of the bit length of q; the
        accept bits are public, recorded in the transcript as coins, and independent of everything else; the
        conversion of the candidates is a binary masked opening: E9-d).
        On exhaustion return None, releasing only the public acceptance pattern."""
        k = (q - 1).bit_length()
        out = []
        trials = 0
        while len(out) < n:
            need = n - len(out)
            if max_trials is not None:
                need = min(need, max_trials - trials)
                if need <= 0:
                    return None
            trials += need
            self.meter.rand_ints[k] += need
            self.meter.cmp[k] += 2 * need
            self.meter.masked_openings += need
            cand = [self._coins.getrandbits(k) for _ in range(need)]
            acc = [1 if 1 <= v <= q - 1 else 0 for v in cand]
            self.public_coins("rand_nonzero_mod accept", acc)
            self._window("masked", "rand_nonzero_mod conversion", need)
            layer = self._floor_d + 1
            for v, a in zip(cand, acc):
                if a:
                    out.append(self._new(v, 2, 1 + math.ceil(math.log2(k)), layer))
        return out

    def abort(self):
        self.aborted = True
