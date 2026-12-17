# LAMB-E v1.1 · changes since the frozen manuscript

17 December 2026 · Research use only

This edition supersedes the presentation of v1. It leaves the law,
program, acceptance predicates, limits and mathematical targets
unchanged. Read [the paper](LAMB-E.pdf) with its [guide](ARTIFACT.md).
The two releases have separate unsigned manifests.

## Which security guarantee needs which computation?

| Quantity | Premises and argument |
| --- | --- |
| Interaction over the whole enrolment | With no quantitative lower bound on acceptance, Theorem 3 gives a direct bound below `2^(-133.80)` for discard. Theorem 36 gives a gap below `2^(-140.10)` for any admissible public routine and below `2^(-140.47)` with the exact solver, including recovery. |
| Sharper stopped comparison | Appendix AA supplies the computer-assisted three-test inequality p_E > 0.08739. Appendix AB uses it for the conditional moments and the scalar rounding term. Theorem 46 gives `2^(-141.04)` for an admissible solver and `2^(-141.35)`, `2^(-141.36)` for exact discard and recovery. The refined online totals also use AA. The separate online loss of Theorem 53 assumes its specified ideal resources. |
| Conditional distribution on honest delivery | Appendix K keeps the first valid proposal through public search exhaustion. Appendix AC gives a uniform-in-key late-success comparison for discard. Neither uses the three-test estimate. Both require the stated honest stopping and output conventions. |
| Five tests and availability | Appendices AA and AG–AN combine the table comparisons with a Gaussian estimate for the range event. The numerical model in AL matters here. The support and entropy consequences in Theorems 58–59 and the delivery bounds in Corollary 60 inherit the corresponding inputs. |

The first two rows concern statistical simulation with abort in the
authenticated arithmetic hybrid. The parties supply no arithmetic
inputs. Ideal randomness, private computation, agreement and durable
state are substantive resources. Neither the port nor the simulation
is an implementation of those resources. Theorem 4's network transfer
requires an additional residual-error premise.

## Response to the independent reading of v1

Fable recommended major revision of the frozen text. The review was
made before its complete replay receipt was available. It checked
selected arguments and spot calculations and explicitly excluded the
acceptance certificates, Lean execution and parts of the appendices.
The report stays attached to v1. It gives no verdict on this edition.

* The abstract, main result, reading guide, §12.6, §14 and Appendices
  AB, AD and AE now distinguish the first two rows above. The paper
  gives extra digits for small margins. Comparisons use the unrounded
  inputs. The estimate for the five-test lower endpoint is 0.064012111
  before the final weakening to 0.06401.
* Section 3.4 specifies enabled transitions, the private tag, public
  buffers, refusal, interruption and irrevocable delivery. Section 8
  ties the tag to reaching S12 in the precomputed continuation and
  specifies the failed tape even on a good proposal. Theorems 1
  and 2 now state the input restrictions used by the proofs locally.
* Reference 24 points to the May edition, Algorithm 2 on p. 12 and
  Heuristic 1 on p. 13. Reference 51 uses the printed title on p. 1
  of version 2. Reference 56 identifies a dated copy of the paper.
  The provenance names refer to project contributions. Authorship
  and external submission remain decisions for the research owner.
* The acceptance proof stays in separately navigable appendices.
  The main security bound without a rate estimate can be read without
  them. Older working papers outside the ZIP are excluded from the
  reproducibility claim.

## Formal source comparison

The frozen v1 source and artifact are at
`183e9cedd1b47f7d2876bdae9017d86b19ab0ffe`.
The archive SHA-256 is
`c9028b4b15d8eabe60476d06cedbd59642faa24eaa842974b8344e07cd4f9454`.
The v1 Typst source SHA-256 is
`c08d0bb0b44d9ec18645be5b790117f2cde1b3d9d25ec208285a3c46ca9d3fc9`.

| Sol checkpoint | SHA-256 of the supplied source receipt | Use in this edition |
| --- | --- | --- |
| `field-20261217` | `64305b5d5f0112fccca9698bb16f6bef27ff08d3d2af5cc9895b0d3428d94315` | Unchanged arithmetic sources from v1 |
| `20261217T154353Z-probability.txt` | `bdc004d46d2299c1d0d6645a44a50540c58788c239ce1fbad2ed09d15fe3c038` | Unchanged finite probability sources from v1 |
| `20261217T155802Z-next.txt` | `4d49bf5306c86dcc795cb73834d28b11207deb02377ef46faa9a85eac1a12869` | Seven modules extending the finite proofs |
| `20261217T161712Z-closure.txt` | `f13392c52af28a326c7175a21eca0c93431394f2b6dd24d74577953282ddf362` | Twelve more modules for the concrete statements |

The second extension reused 24 proof modules from v1 and all seven
from the first extension. It also contained a separate audit helper.
We checked every listed digest in both new handoffs (23 and 50 files)
and retained one aggregate audit. Each of the twelve supplied
`LambeClosure` files contains a single CRLF at the very end. The archive
and Git use LF. Replacing only that last LF by CRLF recovers the
original digests. All 47 original proof modules are
unchanged. The 66 distinct proof modules, aggregate checker, build
order and declaration names are in this ZIP. The combined kernel audit
counts 471 public theorems by its name filter, 1,289 theorem objects,
485 definitions and zero opaque declarations. The checks cover the
statements under the assumptions in §§12.5–12.7. They do not verify every
lemma of the paper or the correspondence of every protocol step to
code.

## Scope of the replay

The routed v1 run at the named commit executed the 50 commands in the
guide, including all 35 range stages, and the original 47-module Lean
audit. All 181 payloads outside `manuscript/` are identical between
the two releases. They include the numerical programs and data, port,
test vectors and expected outputs. The replay commands and comparison
logic are unchanged. We reuse the evidence for these exact inputs
on the original host. The v1 receipt remains evidence for v1 alone.

The new release changes the paper, PDF, guide, package inventory,
structural checker, aggregate Lean audit and module list. It adds this
record and 19 proof modules. A new Lean run and PDF check apply to this
edition. Run the [guide](ARTIFACT.md) commands from an extracted copy
to repeat either or both kinds of check. Receipts and the comparison
of the two archives are kept separately so that each receipt can
identify a fixed archive by its digest.
