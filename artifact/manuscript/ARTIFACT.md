# Dealerless NTRU Trapdoors in an Authenticated Arithmetic Hybrid

LAMB-E v1.1 · private research artifact · 17 December 2026 Central

See the [revision record](REVISION.md) for the scope of the changes,
the frozen v1 comparison and the separate checks on this edition.
Start with the [paper](LAMB-E.pdf). The [source](LAMB-E.typ) uses Typst 0.15.2
with bundled fonts and no external packages. From the extracted root, the
optional command `typst compile manuscript/LAMB-E.typ manuscript/rebuilt.pdf`
typesets a second copy. The manifest covers the shipped bytes. Compiler versions,
fonts and PDF metadata can affect byte equality.

The evaluator handles only synthetic inputs, in the clear. Its secret handles
have no physical protection. Keep it isolated from production systems, wallets,
keys and credentials. It supplies no networking, preprocessing generator, secure
random source for deployment or signing implementation.

## Offline replay

Use CPython 3.12, NumPy 2.1.1 and enabled assertions. For the full
replay provide a C++17 compiler (`clang++` or `g++`) on the search
path with strict IEEE 754 binary64 arithmetic. Files other than the PDF
are UTF-8 with LF line endings. No repository history or remote service is needed.
Extract the ZIP and run from the directory containing `SHA256SUMS`.

```sh
python manuscript/artifact.py --verify
python manuscript/artifact.py --verify --fresh
```

The first command checks all listed inputs against the manifest. The second
repeats that check and copies the verified bytes to a new temporary tree.
The outer driver runs the following commands sequentially. The port test
uses a process pool for the independent seeds and vectors. Pool defaults,
native numerical libraries and Lean compilation respect the positive integer
in `ANY_CHECK_JOBS`, with a fallback of four on a standalone machine.
The pool subdivides the allocation between workers. On a shared router,
leave the assignment to the router. On an independent host, setting this
variable to one gives a single worker.

The driver discards its temporary copy and finishes with `REPLAY MATCH`
on success. A failure exits nonzero. During the full replay, certificate and
port commands run only in the temporary tree. To retain individual logs,
use a separate, clean extracted copy. The port test must finish before
examining the records in `run-replay`.

```sh
python experiments/tent_prereqs.py
python experiments/tent_bounds.py --run impl/validate/run-tent
python experiments/recovery_bounds.py
python experiments/availability.py
python experiments/stopped_bounds.py
python experiments/pad_profile.py
python experiments/exact_public.py
python experiments/parent_denominator.py
python experiments/proposal_transfer.py
python experiments/uniform_short.py
python experiments/proposal_mass.py
python experiments/gaussian_pair.py
python experiments/discrete_pair.py
python experiments/site_pair.py
python experiments/grant_budget.py
python experiments/late_law.py
python experiments/residual_rows.py
python experiments/triple_bits.py
python experiments/likelihood_grid.py
python experiments/inverse_tail.py
python experiments/range_verify.py
python experiments/range_consequences.py
python experiments/public_fibres.py
python experiments/discrete_moments.py
python experiments/jacobi_family.py
python experiments/spectral_gap.py
python experiments/fibre_round.py
python experiments/two_classes.py
python experiments/second_class.py
python experiments/norm_gap.py
python experiments/log_units.py
python experiments/norm_upper.py
python experiments/shifted_sums.py
python experiments/prime_budget.py
python experiments/quotient_bias.py
python experiments/cube_comparison.py
python experiments/shifted_family.py
python experiments/two_roots.py
python experiments/public_opening.py
python experiments/single_edge.py
python experiments/rate_audit.py
python experiments/crossing_witness.py
python experiments/count_pair.py
python impl/test_lamb.py --seeds 6 --kat 6 --save-run impl/validate/run-replay
python experiments/tent_bounds.py --run impl/validate/run-replay
python impl/validate/real_boundary.py
python impl/validate/s11_paper_check.py --keys 6 --noncoprime 2 --out impl/validate/run-replay/s11.txt
python impl/validate/tent_cases.py
python impl/validate/recovery_cases.py
python impl/validate/pad_cases.py
```

Only the driver additionally compares all deterministic JSON fields, both
sets of output digests and the eight scalar outcomes. The build command
`python manuscript/artifact.py --build` is for preparing a fresh archive
from trusted source files. Building a new manifest cannot establish the
authenticity of those files.

## Fast release inspection

The optional inspection command looks only at release files and imports no
protocol or certificate modules. The first form uses the standard library.
The second additionally requires PyMuPDF (tested with 1.28.2).

```sh
python -I manuscript/check_release.py
python -I manuscript/check_release.py --pdf
```

These commands check raw SHA-256 digests, the complete manual command list,
the 35 subsidiary range steps, the port source fingerprint, the two Lean
module inventories and the numbered results and bibliography. The PDF pass
also checks the title, page text, printable region, all 107 result destinations
and the presence of the cited URLs. It does not access those URLs. The
inspection is a consistency check. It cannot authenticate an untrusted
archive, replace a numerical replay or check a mathematical proof.

## Which evidence supports the main theorem?

| Statement in the paper | What to inspect |
|---|---|
| Exact completion on accepted inputs | §§2, 5–7 and Theorem 2. The differential cases cover endpoint ties. The Lean section below specifies the formal hypotheses. |
| Straight-line security of the stopped interaction | Theorems 3 and 18 give the first comparison. Theorem 36 gives `2^(-140.10)` for any admissible solver and `2^(-140.47)` for the exact solver without a rate bound. Theorem 46 and the refined totals in Corollary 47 and Theorems 51 and 53 additionally use Appendix AA’s three-test lower bound 0.08739. `tent_bounds` checks the initial bound below `2^-133.80`. `grant_budget` checks the refined costs, including the three distinct solver profiles. The proofs connecting disclosures to these costs are in the paper. |
| Exact conditional law with recovery | Theorem 18 keeps the first successful proposal even on exhaustion of the public solver. `recovery_cases` forces each fallback. `late_law` checks the numerical bias and exceptional-work bounds for Theorem 48 and Corollary 50. No frequency estimate is used to prove equality. |
| Acceptance and delivery | Theorems 43 and 57, Corollary 60. `site_pair`, `likelihood_grid`, `inverse_tail`, `range_verify` and `range_consequences` cover the finite calculation. The analytic reductions, including the argument at zero frequency, require the paper. |
| Security with ideal correlations | Theorems 12, 51 and 53, with their respective ideal services. `residual_rows` and `triple_bits` check the arithmetic of the two reductions. No implementation of the ideal services is given. |

## What to check

| Question | Evidence and scope |
|---|---|
| Are the arithmetic ranges and fixed-point recurrences sufficient? | `tent_prereqs.py` calls the shared analytic, support and public-acceptance checks. It also checks Appendix F's lower bound on dependence in the joint law including the hidden full key. |
| How small is the change of the interaction? | `tent_bounds.py` verifies both T2 estimates, finite-cell and record bounds, the two operation ceilings and the conditional transfers with integer or rational comparisons. The log values printed alongside are diagnostic. |
| Can the constants be tightened? | `stopped_bounds.py` checks the refinements in Appendices W and X, including the two-sided honest law, expected work over malicious schedules, the ideal online conversion alternatives and the lower bound including the hidden key. Its pricing of online conversions uses the analytic early-pass certificate in Appendix O. |
| What changes when some reservations cannot recur? | `grant_budget.py` verifies the moment prices, log-free comparisons, roundoff and work counts of Appendix AB. It exhausts 380 small sets of scalar parameters. The new constant for the early tests comes from `site_pair.py`. It uses no estimate of the fifth test. |
| Which checks work under rushing? | `residual_rows.py` checks the one-row acceptance equation, the marginal of the extra sharing, best replies in five finite examples, binary packing at all 36 width endpoints, examples of encoding and decoding and the online arithmetic including 64/P. The lower bound in Proposition 52 assumes a common affine encoding. |
| What do the large representatives cost? | `likelihood_grid.py` checks Lemma 56 by parity-aware convolution. `inverse_tail.py` checks the Gaussian bounds and the older power transfer in Theorem 55 at 128, 126 and 124. Its final table also combines the bounds with Lemma 56. It uses the elementary arithmetic in Max’s `direct_check.py`, shipped in `reviews/tent-submission/alternative-acceptance/`. The program checks the spectral gate, angular tilt, common ideal, trigonometric coefficients, row and energy polynomials and the final finite sums. The reductions require the proofs in Appendix AF. An integer carry can still cause a range failure below every listed cutoff. |
| What is needed in the one-field model? | `triple_bits.py` tests the optimal single-triple sign on nine small primes, checks consumption against the reference parameters and prices natural shortages and authentication. Theorem 53 assumes ideal authenticated prime-field triples, agreed phase records, serial checks with retirement and ideal controllers. For two parties the supply alone has a ceiling of 97,897,830,896 ideal triples. Neither a benchmark nor a working MPC backend is claimed. |
| How much selection does discard introduce? | `late_law.py` verifies Appendix AC's late-success interval, per-key relative and variation bounds and the probability intervals for the private circuits. The uniform calculation prices every possible list length, including an early pair success. It also checks small tapes, zero tuples in the divisor sum and 2,176 small kept points with one- and two-pass floors. |
| How close is a short-word pad to optimal? | `pad_profile.py` checks the finite constants of Theorem 38a and Corollary 38b. It tests the unequal-word multiplicities by small exhaustive sums and the dyadic thresholds at all small test indices and selected large ones. The Decimal cross-check is diagnostic. `pad_cases.py` also passes the actual bounded operands through a clear opening and subtraction on fixed discard and recovery traces, including an interrupted grant. No authenticated backend is included. |
| Is exact conditional delivery possible? | Appendix K proves the claim for `Enrollment(recover=True)`. `recovery_bounds.py` checks widths, branch bounds and costs. `recovery_cases.py` forces real exhaustion at both limits, checks preimages and S8x, and exercises a negative case. The interpreter evaluates integer functions with public Boolean gate ceilings. It does not execute trillions of individual gates. |
| Which keys are covered? | `exact_public.py` and `parent_denominator.py` verify polynomial identities and the two support witnesses. `proposal_transfer.py` checks the table-to-Gaussian comparison. `uniform_short.py` checks the constants in two uniform-ratio counting arguments. `proposal_mass.py` certifies shortness, invertibility and resultant estimates together. It does not estimate the other two tests. |
| Are the new masks implemented as specified? | `tent_cases.py` tests the raw tapes, secret scales, endpoint behaviour, counter semantics and check deletion. The S11 differential compares with a separate direct integer formula. `real_boundary.py` covers both half-integer ties. |
| Which acceptance rate suffices for delivery? | `availability.py` checks the uniform scalar estimate of Appendix A and Corollary 21a. It uses the proved ring bound and the two-sided error in §11. Theorem 57 supplies the premise. Corollary 60 and `range_consequences.py` sharpen this bound. |
| What does the frozen availability experiment establish? | `rate_audit.py` replays the 32,768-row experiment from the original public file in `rate-coins.txt`. It can take substantially longer than the other checks. The committed plan is `T2-RATE-PLAN.md`. Do not redraw coins. Appendix M gives a false acceptance probability over uniform independent source bits. Replay proves neither the source hypothesis nor a deterministic success rate. |
| What if coefficients were continuous Gaussians? | `gaussian_pair.py` certifies an interval in that separate distribution by outward integer rounding of the bivariate Fourier calculation. |
| What is the sharpest four-predicate bound? | `site_pair.py` checks Theorem 43 using `site_nodes.py`, `site_transform.py` and `site_envelope.py`. It verifies the individual shifted sums, the table support correction, both prime charges and both the full and printed intervals by outward integer and rational arithmetic. It also uses Appendix L's progression tail, higher degree and large-prime estimates in `proposal_mass.py`. These results concern the first four tests only. |
| Do the two norm tests pass jointly on the actual table? | `discrete_pair.py` and `discrete_tail.py` check the Appendix O minorant, interval transforms, lattice charges, parity-restricted tails and change of measure. This analytic certificate uses no rate sample and needs no SciPy. The canonical coefficient bound uses the additional range argument in AG–AN. |
| Can there be many keys over one ratio? | The proof of Theorem 13b is analytic. `spectral_gap.py` gives an additional check in the fixed degree and the mass calculation for a short seed. `public_fibres.py` verifies two complete public fibres with coprime reduced weights. `fibre_round.py` checks the 511 cases from one known preimage. `two_classes.py` is a separate example without the coefficient table. |
| Are the first openings and the ratio exactly independent? | Appendix Z proves a public separation despite exact conditional keys. `public_opening.py` checks the one-polynomial bound, list and blinder constants, edge disjointness and final comparisons. It depends on the four-orbit result. `single_edge.py` adds the 25-root factorial moment, an independent count of prime multipliers, and a toy exhaustive check of the valuation identity on both interval boundaries. The public test may be intractable. |
| What excludes a short-seed public law? | `jacobi_family.py` certifies the orbit and mass of a family with a known canonical completion. Theorem 16b proves public min-entropy above 1,505 bits. Appendix Y and `shifted_family.py` raise this to 1,805 bits by four disjoint orbits and a monomial moment calculation. `two_roots.py` uses both signs of the Fourier coefficients from Appendix O to price one- and two-root events, giving a separate upper bound on acceptance. This is an information-theoretic separation only. |
| How often can a second class occur? | Appendix P and `second_class.py` give an upper bound for an event under the proposal law using all 511 possible determinants. To condition on a parent key, divide by the full acceptance mass. |
| How is the upper bound on the norm tests transferred? | `discrete_moments.py` compares restricted likelihood moments using the coefficient recurrence, including the contributions at magnitude 16. Appendix O covers the Gaussian lattice comparison and the cost of invertibility. |
| How can the inverse comparison fail? | Appendix Q and `norm_gap.py` control the small-resultant tail and the support of the inverse at a fixed first polynomial. This does not give the acceptance probability of the scalar range test. |
| How are repeated and multiple prime factors treated? | `log_units.py` and `norm_upper.py` check the Gaussian and resultant estimates of Appendix R. `prime_budget.py` verifies the recursion in Appendix T. `shifted_sums.py` checks shell counts and exceptional masses, with a small illustration of the local sums. |
| Which tests of the quotient are certified? | `quotient_bias.py` checks a single specified input and low harmonics including the smooth part. `cube_comparison.py` checks the one-sided tail in an independent continuous cube and the accuracy needed for a transfer. Appendices AG–AN instead bound failures under the actual proposal. |
| Does the file decide dyadicity? | Theorem 58 establishes the obstruction independently of this file. A separate retrospective test in `rate_screen.py` is invoked by `rate_audit.py` on the same rows. The script also computes a separate range screen after exact classification of ten complete rows. Its error calculation is over the declared source distribution. It cannot prove a deterministic count. |
| What remains assumed? | All malicious simulation proofs are mathematical arguments. No script supplies a proof of a network protocol, a hardness estimate, or the security of a signing continuation. Theorem 57 gives the five-test interval under the stated finite law. |

## Verifying the canonical range estimate

To check Theorem 57 in isolation, start with the first-four-test
certificate `site_pair.py`, then `likelihood_grid.py` and
`inverse_tail.py`. Run the following from the extracted root.

```sh
python -B -u experiments/range_verify.py
python -B -u experiments/range_consequences.py
```

The first command checks the input estimates in separate processes.
It invokes the C++ enclosure code in a temporary directory, with
fast math and contraction disabled. Appendix AL states the binary64
assumptions. The integer calculations use arbitrary precision or
the stated bounds on signed 64-bit arrays. Do not enable assertion
removal. Stored trial parameters are inputs. The replay checks the
inequalities they give. Searches for alternative parameters and the
optional design functions used during development are outside this
archive. No optimizer, random data or network service is involved
in these bounds.

| Part of proof | What to inspect |
|---|---|
| AG | `site_clip` subtracts the supported failed mass. `site_excess` upper bounds the actual failed mass. The two transfers have different hypotheses. |
| AH and AI | The guide computations use integer trigonometric coefficients, conditional moments and projection residuals. They import arithmetic from the supplied `direct_check.py` and `fourier_zero.py` by Max. The low and high components are rounded separately to reproduce the total on the same grid. |
| AJ and AK | The shift calculations check the rates, trace and counting constants. The proof requires a common extension on nonunits before the Fourier expansion. |
| AL | Radial enclosures bound all 465 panels and all three frequency bands. The width checks recompute the corresponding planes and test simultaneous residuals. |
| AM | The shape, divisor and moment programs check the exceptions on the original integer lattice, including joint restrictions with the partner. |
| AN | `width_subbands` checks the eight-band assignment and all six contributions at the specified thresholds. `width_revisit` makes a second traversal with another log grid and a different cut assignment. It uses the same plane and harmonic tables, scalar shift estimates and printed zero and omission inputs. `guide_floor` bounds the cost of the four fixed squares from below after filling the omitted pairs. It gives no lower bound on rejection. |

The first traversal prints 18,481,408, 1,209,491 and 570,031 in
units of 10⁻⁹. These round the subtotals. Adding the separately
rounded components as printed in the paper gives 20,260,935 units.
Both calculations are below 0.020261. This proves an upper bound
for the joint Gaussian mass on the integer lattice under the reductions
of the paper. It is not a bound on a conditional failure rate among
passing proposals. The second command checks the conversion and
the consequences for the public law and honest sessions. No separate
0.00415 bound on crossings is used or inferred.

## Crossings and a source test

```sh
python -B -u experiments/crossing_witness.py
python -B -u experiments/count_pair.py
```

Appendix AO inspects the five complete failures on the frozen rows.
The first command checks both quotients on each input, the integer
corrections, the absence of ties and all five orbit sizes. The row
numbers are matched separately by `rate_audit.py`. The conditional
test at 0.00415 is retrospective. The second command verifies the
explicit count distribution, the matching polynomial and a second
evaluation by forward differences. Optional `--search` reconstructs
the nodes for this example. Only the final integer checks are used.
The extremum applies to a class of 160-wise independent indicators.
It provides no unconditional upper bound on the proposal failure rate.

## Provenance and comparison

The archived T2 records in `impl/validate/run-tent` and the eight scalar cases
come from `0a10925e1336f0edae7bb91c1cf6c749a513d21a` on `independent-mac-host`.
The T2 source ID there is `278e2022f2cf`. The first expanded source set with
recovery had fingerprint `d1365e1c375d`. The driver now pins
`c06502e8c2cb` for the same cryptographic code with a worker budget in
three test entry points and the new `worker_budget.py` dependency. The original uniform records
in `run-compact` have source ID `66e033b6d78f` from
`d11466346fc1b94107b4fb628fb630810ddf8ac1` on the same host. Each historical
record is evidence for its own source. A successful replay supplies new evidence
on the extracted files. Elapsed times and the independently checked source IDs
are the only JSON fields excluded from pairwise equality between the T2 runs.

The six T1 counts are 70,835, 110,987, 93,139, 77,136, 96,553 and 86,404. The
sum is 535,054, compared with 517,636 on the uniform baseline. Each S8x execution
uses 35,528 products and 17,960 converted words, with no public correction bit.
Test group T2 checks six preselected known-answer digests (1, 2, 3, 5, 6, 8).
That historical group name is independent of the T2 kernel name. Selection by
first-candidate agreement cannot estimate a rejection probability. Likewise
no empirical mean is used in the strict enrolment ceiling.

The old `results-params121.txt` and `results-e7.txt` are inputs of the
validation driver. `real_check.py` and `public_acceptance.py` also contain
historical estimates for the uniform case. The replay imports only their shared
lemmas. Current security budgets come from `tent_bounds.py`,
`recovery_bounds.py`, `stopped_bounds.py`, `pad_profile.py`, `grant_budget.py` and `late_law.py`. In the original online theorem all correlations, the commitment
resource and counters are ideal. `residual_rows.py` and `triple_bits.py` check the extra
online terms. Theorem 51 replaces simultaneous
commitment by residual checks. Theorem 53 uses only prime-field
triples for the correlations. Both still need an agreed channel and
ideal controllers. Even under these assumptions the Boolean
solution circuit has an enormous worst case. Proposition 19 includes noncoprime inputs. It excludes conversion gadgets, mask generation and public work.

### An auxiliary median comparison

The archive keeps a third scratch calculation in `pad_profile.py` for
comparison. Corollary 38b uses three unequal words and does not need
this circuit. Let X be the median of five independent uniforms on the
unit interval. Its density by the binomial formula is 30 x²(1−x)².
With M = 2^k use floor(M X) capped at M−3. For simulation use
floor(M X + 1/2) capped at M−2 with independent coins. Taking a
median commutes with a monotone map. Thus the first sample needs
five k-bit words. The second can take the median j of five
(k+1)-bit words and use floor((j+1)/2) before capping.

The square root of the density extended by zero has squared derivative
norm 10. By integrating the derivative and applying Cauchy–Schwarz,
a shift by 1/(2M) has squared amplitude distance at most 2.5/M².
Use opposite signs of this shift for the two carries, then apply the
same bins. Grouping outcomes increases affinity by Cauchy–Schwarz.
Each cap moves at most 80/M³ of the mass by integrating the density
within 2/M of one. Its amplitude distance costs at most the square
root of 160/M³. Thus the final squared distance is at most 2.500001/M²
at either width.

Seven compare-exchanges suffice. The first five sort four words,
the sixth takes the smaller of the upper middle word and the fifth
input, and the seventh takes the larger of this minimum and the
lower middle word. Each comparator uses k ANDs for the borrow
chain and k for the swap. Each borrow is the majority of three
bits u,v,w, computed as u XOR ((u XOR v) AND (u XOR w)).
The final cap uses k−1 ANDs to recognise the upper two values
and set the last two bits to 01. This adds 15k−1 triples and k
matching-bit returns, or 31k−2 serial Boolean openings for the
high word. The unequal-word sampler avoids those openings.

## Optional Lean check

For the finite, arithmetic and probability lemmas use a separate installation of Lean 4.36.0
(Lean commit `611c117bfaf7b7ae1cfcf246ce6fba31e8f509e9`)
and compiled Mathlib. The reference toolchain manifest names Mathlib
`fc4f59e577feb1a4956671bc04ac18aaaf8cd842`. Both contributing builds used
an environment with Lake manifest SHA-256
`d3fab4e847a7a17c22e4b66ebb9515629a8078eba160ecbc0a1d7653f3541acc`.
The checker reports the Lean version and, when using the reference cache,
the hash of its Lake manifest if present. It trusts the supplied libraries
and does no downloads.
Point `LAMBE_LEAN` at the absolute path to the Lean executable and
`LAMBE_LEAN_PATH` at the absolute search path for Mathlib and its compiled
dependencies, with the usual platform separator. In a matching Mathlib
checkout the paths emitted by `lake env printenv LEAN_PATH` can be used
after making relative components absolute. The two variables can be
omitted on a machine with the reference cache.

```sh
python manuscript/artifact.py --verify --lean
```

This verifies the input bytes, then copies them to a fresh directory.
In another temporary directory the checker compiles 66 proof modules
and a separate audit. It checks a list of 48 statements in `LambeTent`
and the aggregate audit imports all 66 modules. It checks transitive
axioms of theorems, definitions, opaque declarations and inductive types
against the list `propext`, `Classical.choice` and `Quot.sound`.
It also rejects unsafe declarations and external implementations, with
an exception for generated constructor-index code. Private auxiliary
results are checked. The printed count of public theorems uses a name
filter and includes existing lemmas and wrappers. On the pinned inputs
this yields 471 public theorems among 1,289 theorem objects, 485
definitions and no opaque declarations. The driver tests the
report parser, then compiles two separate controls and requires audit
failure on a custom axiom and on `sorryAx`. The compiler, external
library installation and audit code are trusted. The checksum manifest
detects changes relative to the supplied files and has no signature.

* Theorem 1 uses the commutative-ring fibre identity, the finite abelian
  group convolution bound and a sum over equal-sized offset sets. The
  concrete exact-rounding statements are described below. The transfer
  to finite arithmetic and interaction uses the written argument.
* Theorems 3, 5 and 18 use the censoring and finite classical stopping
  bounds, the normalisation inequalities and the recovery recursion.
  `memo_power` verifies the exact rational comparison with the original
  133.80-bit target. It does not certify that the protocol incurs only
  these charges. That implication is proved in the paper.
* The separate arithmetic handoff extends the original identities
  for masked openings, grid disagreement and the high digit. In
  `LambeFormal`, the quotient ring has the power basis of the
  negacyclic polynomial of degree 512. `resultant_eq_embedding_product`
  identifies the nine-level scalar with the product of evaluations.
  `canonical_completion_of_coprime_resultants` proves existence and
  uniqueness under the sufficient resultant test. The abstract
  `trapdoor_kernel_basis` gives unique coordinates in the kernel
  when the determinant is nonzero and the first residue is a unit.
* `theorem2_exact_correction` starts with a generating pair, squared
  norm sum at most 16,822, the strict orthogonal inequality, a
  solution for 12,289 and center coefficients of magnitude below 3/2.
  The proof includes the 27 reciprocal steps, residual estimate,
  eight-factor numerator and centered quotient correction. It derives
  the error and digit bounds used by `CorrectionCircuit`. See
  `fusedCorrection_from_positions` for the Euclidean carry identity.
  The remaining arithmetic premises of this theorem can also be derived
  for an accepted public solution, as follows.
* `CertifiedOpenings.ofFiniteMasks` uses both finite input boxes, rational
  thresholds in [0,1), the energy and orthogonal predicates, the exact
  Bézout identity on two open combinations and the joint ℓ₁ bound
  2⁴⁸ on the public coefficients. It derives generation and the two
  kernel-coordinate bounds 2¹⁰⁴ + 4,151. This deterministic range
  argument has a looser intermediate allowance than the statistical
  coupling and cannot replace its probability bound.
* `CertifiedOpenings.integerCompletion_correct` proves the determinant
  identity and unique half-open completion. `threeReductions_bound`
  takes the initial spectral bound 2¹⁷⁰ (proved for those openings) and
  bounds the final centre coefficientwise by 1/2 + 257 · 2⁻¹⁵⁴.
  Pass one floors at 2⁶⁴ and rounds at 2¹²³. Passes two and three round
  at 2¹⁸⁷. The proof covers an accepted pair. It does not show how often
  the public search finds one.
* `finiteMaskFieldCompletion_correct` takes those same inputs and
  proves that the split field output is the residue of that unique
  canonical integer pair. `PrimeCertificate`, `CorrectionField` and
  `CorrectionTransforms` give the field and twisted evaluation and
  interpolation maps. `TowerBounds`, `SplitAdjugate`,
  `LimbRepresentation`, `FieldCarries` and `SplitCorrection` cover
  the four limb products (22, 25, 27 and 28 digits), the raw product
  and the carries through the folded high digit. The proof takes
  encodings of the mathematical tower, reciprocal and numerator.
  It models signed truncation and sign tests on centred representatives.
  The Python butterfly loops, table generation, integer orthogonal-test
  implementation, production of these encodings inside a field service,
  private comparisons and operation counts need separate arguments.
* Appendix W uses the likelihood increment and the affinity inequality
  for a split of a history. The stopping-time estimates, quantum
  extension, circuits and authenticated opening simulation have separate
  proofs. There is no formal end-to-end implementation theorem.
* Appendix AA uses the marked-site inequality, product sandwich, shifted
  quadratic estimate and two-term inclusion and exclusion. The theorem
  `site_prices` checks all six strict comparisons using the rounded
  endpoints printed in the paper. The Gaussian, transform and lattice
  estimates and the enumeration of splitting primes require the paper
  and its exact arithmetic scripts.
* For Appendix AB, `entry_price` bounds exposure given the conditional
  failure inequality, `paired_lift` handles the floor for either sign,
  and `triangle_price` bounds the normalized fourth-degree polynomial.
* For Appendix AC, `prefix_mixture` proves the two-counter formula for
  every keep and rejection limit using the remaining-budget recursion.
  `prefix_early` allows the first passing pair to stop that recursion.
  Applying it at a fixed kept tape and then averaging needs independence
  of the keep sequence as proved in the paper. `grid_floor` removes a
  scalar intermediate floor, and `grid_projection` averages a marginal
  of a finite group given a surjective homomorphism. The proof that the
  actual class maps are surjective, the prime and frequency estimates
  and the costs of finite perturbations are in the manuscript.

* For AD and AE, `residual_unique` verifies uniqueness of the hidden
  factor on a faulty residual row. The three triple lemmas verify
  the fibre equation, the unique possible fixed point under the
  nonsquare hypothesis, and the complementary-bit identity.
* For AG–AN the six original range lemmas cover the conditional
  square, monotonicity, interval selection, submeasure transfer and
  an earlier numerical comparison. `selected_mean` and `four_prices`
  check the disjoint selection and the four separate budgets of
  Lemma 93. `range_sum` checks the printed breakdown including
  multiplicities. `range_thresholds` checks all three final
  comparisons in Theorem 57 given the analytic hypotheses. The
  Fourier and moment estimates are written and executable proofs,
  outside the scope of this kernel check.

### Finite probability and security comparisons

The ten `LambeProbability` modules use the same `LambeTent` as the
other checks. Here is what one can infer from their statements. All
distributional applications below take nonnegative masses normalised to
one, even where the algebraic equality uses fewer assumptions.

| Module and declaration | Inputs and conclusion | Further argument in the paper |
| --- | --- | --- |
| `Proposal.both_odd_tape_weight` | The signed table sums to 65,536 with each parity of mass 32,768. Substitute 511 for the number of preceding sites in the parity recurrence to obtain 2¹⁶³⁸² for two odd vectors. | §2 identifies this recurrence with the proposal before testing. |
| `CellRepresentatives.mask_cell_card` | For a homomorphism A and coordinates satisfying F(z + Av) = F(z) + v, the half-open cell maps bijectively to the quotient. The count assumes finiteness. | The concrete shift and index are now derived in the additional modules listed below. |
| `Sampling.recoveryCoprime_iff` | The first norm is odd and the gcd of the norms divides the gcd of the public keeps. The stated decision then agrees with coprimality, including the zero-gcd fallback. | `LambeNext.Sampling` derives divisibility. Appendix K describes the bounded private solver. Its realisation on the proposal and blinder tapes remains a written argument. |
| `Sampling.recovery_key_law` | A live attempt has fresh rational mass uμ(k) at key k with u positive. For positive caps and normalised μ the conditional output is μ. The separate and total-start conventions use (fuel, early, late) = (80,64,16) or (64,64,16). | Theorem 18 proves that each good proposal gives the same canonical result through the public and private branches and explains the independent blinder gate. |
| `Sampling.discard_support_of_likelihood`, `Discard.discard_pointwise_bound` and `discard_pointwise_bound_of_law` | Positive lower success weights preserve support under the likelihood bounds. If all weights p(k) differ from p₀ by at most H with 0 ≤ H < p₀, the normalised difference is bounded by 2H/(p₀ − H) times either law. | Appendix AC proves the uniform search estimate. Substitution for the relative and total variation guarantees of Theorem 48 is outside this formal statement. |
| `RadialExp` | The real degree-20 Taylor error is below 2⁻⁷⁴ at x/1024 for −640 ≤ x ≤ 8. Exact rescaling, the bound 2⁻⁹⁰⁰ below −640, and exp(0.08) < 1.083287068 are checked. | Appendix AL details the outward rounding, binary64, compiler and processor assumptions. The C++ evaluations and their conversion into the panel bounds have no Lean refinement. |
| `Acceptance.AcceptanceTests.finite_acceptance_transfer` | The event partitions and finite inequalities give 0.06401 < p_g < 0.09912, ρ < 0.023089 and p_b < 0.023736. They assume the four-test upper bound, nonnegative Gaussian mass below 0.020261, two comparison inequalities and coprimality loss at most 0.000647. | Appendices AA and AG–AN supply these hypotheses. The analytic probability estimates for the actual law and the link from the integrals to the range event are outside Lean. |
| `Competing.competing_counter_bounds` and `DeliveryBudget` | With e + b + u = 1 and fuel at least the sum of both caps, delivery is between 1 − (e/(e+u))⁶⁴ − (b/(b+u))¹⁶ and 1 − (e/(e+u))⁶⁴ at the stated caps. Separate rational expressions check the endpoints and expected-work ceilings. | Corollary 60 identifies the transition probabilities and bounds their ratios and expectations. Its delivery table is for the separate counters. |
| `Stopped.StoppedModel.run_distance` | For two nonnegative normalised rational draw kernels on a finite alphabet and common scheduling and successor functions, a Boolean final event has gap at most the reference expectation of accumulated local variation. | §8 and Appendix W identify the simulator and account for hidden proposals, prefix releases, reservations and aborts. The quantum-instrument argument and resource realisations are unformalised. |
| `SecurityBudget` | For the Appendix AB sums at (24,0), (3,0.9829) and (3,1), integer power tests bound the charges by `2^(-141.04)`, `2^(-141.35)` and `2^(-141.36)` respectively. | Theorem 46 uses the three-test estimate in its moment bounds and must still bound the protocol by those sums. The code uses 8739/100000 and 8500 directly. The authenticated online reductions and network security do not follow from the numerical comparisons. |

In this table the first component is the source file, followed by the
declaration within namespace `LambeProbability`. The power tests mean
2^a · charge^b < 1 for (a,b) = (3526,25), (2827,20), (3534,25).
The proof in §12.5 concerns mathematical field operations on integer
encodings. There is no end-to-end formal verification of the generator,
the five-test rate, the malicious-security theorem or the clear evaluator.

### Additional proof modules in v1.1

Seven `LambeNext` modules and twelve `LambeClosure` modules extend the
same sources. Their separate handoffs shared dependencies. The aggregate
audit compiles one copy of each proof source. File headers referring to
earlier drafts record development history. The statements and hypotheses
below refer to §§3–8, 12.5–12.7 and the cited appendices of this edition.

| Paper | Source and formal conclusion | What the application still needs |
| --- | --- | --- |
| Theorem 1 | `LambeNext.Residue`, `Inverse` and `FirstBox` connect inverse rows, the floor shift, half-open representatives, a uniform first box and independent weights. `LambeClosure.RingMask`, `RingNorm` and `CountableMask` give the degree-512 residue identity for a fixed threshold and arbitrary discrete second weights, including countable support. The inputs are a Bézout witness, the shortness inequality, 1,024 thresholds in [0,1) and a point in the retained box. The first margin 4,151 and cell count equal to the positive Gram resultant are derived. | Supply the witnesses and weights for each use. Probabilistic interpretation requires total mass one. The statement for a point in the box concerns its unconditional mass at that threshold. |
| §§4–5 | `LambeClosure.CosetCount`, `RingHalf`, `GramWidth` and `RingObservation` prove the two-sided half-box count, the width bound below 6,083,256 and `manuscript_ring_censored_error`. Both halves have 2¹⁰⁴ choices per coefficient. The comparison includes all kept points and one rejection symbol. | This is the local exact-rounding observation. Passing from the fixed-threshold identity to actual finite commands, the weighted collision improvements of Appendix W and the late-success estimate of Appendix AC requires further argument. |
| §7 | `LambeClosure.scalar_fixed_threshold_discrete` in `ScalarMask.lean` takes positive integers f,g with a Bézout witness, first width W > 0 and margin at least f+g. The cell has f²+g² offsets. | This scalar identity does not instantiate the entire finite scalar sampler or the probability of a successful certificate. |
| §3 and §8 | `LambeNext.Controllers.enrolment_limits` bounds starts by 4,176 and grants by 16 for the specified interleaved machine. `LambeNext.reservation_key_replacement` in `Reservation.lean` is a finite sum identity with nonzero good mass, a common prefix tape law on good inputs and any continuation depending on that tape and an optional key. The bad contribution is unchanged. | Connect the command trace, hidden tag, buffered openings, erasure and scheduler to these abstract machines. Prove the required prefix independence and the quantum extension. |
| Appendix K | `LambeNext.Sampling` derives gcd divisibility for signed combinations. The scalar decision assumes oddness of the first input. `tapeRecovery_exact` separates partial completion from an independent gate with finite rational weights, two nonnegative failure masses, positive gate and accepted weights, total transition mass at most one and positive fuel and caps. | Identify the tapes with the actual sampler, show each branch has the specified transition mass, and justify exhaustion and output independence in the uninterrupted session. |
| Appendix K | `LambeClosure.DivisorTest` proves the difference-of-floors test with 1 < m, 0 ≤ x < Q and a modular inverse, and the odd inverse lemma. `RecoveryLoop` proves two steps per input bit suffice for the padded loop on positive inputs below the bit bound, the first odd. `CanonicalRecovery` identifies the selected completion given coprime resultants and the NTRU equation and canonicality on the selected branch. | Show the private circuits satisfy the input bounds and postconditions. This includes signed division, the private completion, public search caps and correctness of the implementation. |
| Appendices AG–AN | `LambeNext.Acceptance` gives the full failure partition and real exponential enclosures at rational endpoints ≤ 8 using the scaled Taylor polynomial or the tail below −640. `LambeClosure.weighted_panel_upper` in `RangeReplay.lean` propagates supplied panel data with nonnegative weights. `appendixAN_charges` needs a covering inequality and three upper bounds with numerators 570033, 1209492, 18481410 over 10⁹. Their sum is 0.020260935. | Neither the panel data nor coverage of the actual event follows from this addition. The Lemma 82 constants, Lemma 84 envelopes, quadrature, compiler and processor assumptions, charge bounds and transfer to the table law rely on the paper and numerical files. |

In the table a file name can precede a declaration for navigation.
For example the last theorem is `LambeClosure.appendixAN_charges`
in `LambeClosure/RangeReplay.lean`. The namespaces in the aggregate
`#print axioms` requests are the fully qualified Lean names.

## Editions of the nearest constructions

The reference numbers here are those of the paper. The following
SHA-256 digests identify the PDF copies used for the comparisons on
17 December 2026. The source manuscripts are separate works. An author
or publisher may update a preprint or supply a different cover page.
No external PDF is required to run the computational checks.

| Source and location | SHA-256 of consulted PDF |
|---|---|
| [1 · Garg et al.](https://eprint.iacr.org/2026/1300), pp. 3 and 17, Figure 6 on p. 19 and implementation on p. 20 | `89f6da7268331a8f758388a2791a26ff35c3a6223a34550800879f5364fc5487` |
| [2 · Hough et al.](https://eprint.iacr.org/2026/1854), §§3–4, DKG on p. 18, Theorem 4 on p. 20 | `15eb1961f4cccf1d1092b9dd73b4cbcbe8e879d778db472f64fc782233ae57ad` |
| [3 · Abou Haidar et al.](https://eprint.iacr.org/2026/2288), §2.6.1 on pp. 7–8, Theorems 1 and 2 | `3563db9154292634e6efd6a47f7f86b4a51dababc3178414f5260a5aa3ee99c5` |
| [4 · Bendlin et al.](https://eprint.iacr.org/2013/419), §3, Figure 1 and gadget functionality | `8bfd4c97e4be257a7850bbb6338d3a05b5b08ee293127e0ad5e183fa40ee2b7d` |
| [6 · Pornin and Prest](https://eprint.iacr.org/2019/015), Algorithms 3 and 4 | `2447c746a97eaa6bcc6c7ca935720c3b14c55b3905e66693dd84fa1a2609975b` |
| [7 · Pornin](https://eprint.iacr.org/2025/1239), version of 3 July 2025, pp. 2–3 | `544fcb87f4a7c0354b678a9cf367b667ca9d6ab01b421319d287408025f7c838` |
| [9 · Espitau et al.](https://eprint.iacr.org/2023/1335), §§3.1–3.3, copy with HAL cover | `2d66419e5ba7e6cdd8fc865797e368661f570429c4707b33ab8552adac58195c` |
| [13 · De Almeida Braga et al.](https://eprint.iacr.org/2026/1531), Algorithm 2, p. 19 | `f9bd6b64f3a0f030e8970e999356a93ec3df436c4872371a64d4a88b0410c7dd` |

## Source and interpretation

The coefficient table and published-vector digests trace to Thomas Pornin’s
[rust-fn-dsa at 0629bb118ebf](https://github.com/pornin/rust-fn-dsa/tree/0629bb118ebf077857e78c1bd067c704a37795ed/fn-dsa-kgen/src),
`gauss.rs` and `lib.rs`, including the KAT_KG512 data credited there to
`falcon.py` in ntrugen. The Rust executable is neither bundled nor run.
The clear evaluator has no claim to implement the seeded reference distribution.
The public fallback and the mathematical protocol are specified in the paper.
The scripts certify finite calculations. They do not mechanise proofs of
simulation, malicious security or the lattice counting arguments.
