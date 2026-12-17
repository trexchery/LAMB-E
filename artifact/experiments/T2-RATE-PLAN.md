# A single public test of proposal acceptance

Prospective design for the acceptance handoff, 16 December 2026 Central. The
test concerns only the exact mathematical table in the LAMB-E manuscript.
There is no external reference program or operational key material.

## Targets and sampling rule

Freeze this plan and @rate_coins.py@ in Git before drawing any randomness.
Generate one public file with @python experiments/rate_coins.py --draw@.
Keep the first file, including after any interruption. No draw is needed
for replay. This is a research sample from the OS random source. The
mathematical confidence statement assumes independent uniform source bits.
The public file allows verification of the arithmetic, not of the source.

* Use 160 independent uniform field elements modulo 65537 in increasing
  degree order for each of 1025 independent polynomials. Evaluate on the
  same 32768 roots @9^i mod 65537@ in increasing order of i starting at 0.
  For each row read words in increasing column order. Drop the value 65536,
  consume the first 1024 other values and ignore surplus. Count a short
  row as unknown.
* Map the first 511 words of each half to the 35 signed table entries
  in increasing order by the cumulative weights in §2. Use the low 15
  bits of the last word with just the entries of the required parity
  in increasing order and their original weights. The resulting polynomials
  are independent with odd sums. Rows are 160-wise independent.
* Classify a row as G only after certifying all five predicates with
  integer arithmetic. Classify a row as E only with proof that at least
  one of invertibility, shortness and the orthogonal norm fails.
  Count **every** other row, including any undecided row, as U.
  Exact verifiers may use floating point suggestions. Do not use a
  floating point test for a verdict. Report all three counts and keep
  the sample regardless of outcome. If computation fails, fix and rerun
  on the same file only.
* Pass the joint test only for at least **2650 G** and at most **128 U**.
  The tested assertion is @p_g > 3/50@ and @p_b < 1/50@ where @p_b@
  is the mass that passes the early predicates but fails the full test.
  Ignore blinder shortage when defining those two probabilities.

## Interpretation

Complete each short row with independent uniform missing words in the
analysis only. The true number of good proposals dominates G, and U
dominates the number of true late failures. Under a violated lower (upper)
claim the event of interest is increasing (decreasing) in the corresponding
indicators. Independently raise (thin) each Bernoulli variable to equality
with the null value. This preserves 160-wise independence. The 160th
central moment of the resulting count therefore equals the binomial
moment. Divide by the 160th power of the distance from the corresponding
null mean and sum the two bounds. Verify by exact integers. The target
false acceptance probability is below @2^-150@. This is a probability over
fresh uniform public coins for this prespecified experiment. It is neither
a deterministic lower bound nor a posterior probability given the file.
It is never used to pay for any security term.
