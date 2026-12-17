import Mathlib.Data.List.Basic
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Ring

/- Exact Section 2 table data.  The list is indexed by magnitudes 0,...,17.
   A nonzero magnitude occurs with both signs, while zero occurs once. -/
namespace LambeProbability

def tableNumerators : List ℕ :=
  [6450, 6257, 5712, 4905, 3963, 3014, 2157, 1452, 919,
   549, 307, 162, 81, 37, 17, 7, 3, 1]

theorem tableNumerators_sum : tableNumerators.sum = 35993 := by
  decide

theorem signed_table_total :
    tableNumerators.headD 0 + 2 * (tableNumerators.tail.sum) = 65536 := by
  decide

theorem signed_table_even_mass :
    tableNumerators.headD 0 +
      2 * ((tableNumerators.tail.zipIdx 1).filter (fun z => z.2 % 2 == 0)).unzip.1.sum
      = 32768 := by
  decide

theorem signed_table_odd_mass :
    2 * ((tableNumerators.tail.zipIdx 1).filter (fun z => z.2 % 2 == 1)).unzip.1.sum
      = 32768 := by
  decide

private def evenSiteWeight : ℕ :=
  tableNumerators.headD 0 +
    2 * ((tableNumerators.tail.zipIdx 1).filter (fun z => z.2 % 2 == 0)).unzip.1.sum

private def oddSiteWeight : ℕ :=
  2 * ((tableNumerators.tail.zipIdx 1).filter (fun z => z.2 % 2 == 1)).unzip.1.sum

/-- Fold the one-site tape counts over independent coordinates. The
boolean denotes the parity of the sum of the selected coefficients. -/
def parityWeight : ℕ → Bool → ℕ
  | 0, odd => if odd then 0 else 1
  | n + 1, odd => evenSiteWeight * parityWeight n odd +
      oddSiteWeight * parityWeight n (!odd)

private theorem evenSiteWeight_eq : evenSiteWeight = 32768 := signed_table_even_mass
private theorem oddSiteWeight_eq : oddSiteWeight = 32768 := signed_table_odd_mass

theorem product_parity_mass (n : ℕ) (b : Bool) :
    parityWeight (n + 1) b = 32768 * 65536 ^ n := by
  induction n generalizing b with
  | zero =>
    cases b <;> simp [parityWeight, evenSiteWeight_eq, oddSiteWeight_eq]
  | succ n ih =>
    rw [parityWeight]
    simp only [evenSiteWeight_eq, oddSiteWeight_eq, ih, pow_succ]
    ring

/-- The total integer tape weight of the two odd parities before applying
the five predicates. For 512 coordinates the exponent is 16382. -/
theorem both_odd_tape_weight (n : ℕ) :
    parityWeight (n + 1) true ^ 2 = 2 ^ ((15 + 16 * n) * 2) := by
  have ha : (32768 : ℕ) = 2 ^ 15 := by decide
  have hb : (65536 : ℕ) = 2 ^ 16 := by decide
  rw [product_parity_mass, ha, hb, ← pow_mul, ← pow_add, ← pow_mul]

end LambeProbability
