import Mathlib.Algebra.BigOperators.Field
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Data.Nat.Choose.Basic
import Mathlib.Algebra.Order.Floor.Ring
import Mathlib.Data.Rat.Floor
import Mathlib.Data.Fintype.Card
import Mathlib.Tactic.GCongr
import Mathlib.Tactic.LinearCombination
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Positivity

open Finset

namespace LambeTent

/- Theorem 1: algebraic part of the kept fibre. The symbols fs and gs
   can be any two ring elements. In the manuscript they are adjoints.
   This does not assume that D is a unit or use division in R. -/
theorem kept_fiber {R : Type*} [CommRing R]
    (f g fs gs u v e₁ e₂ w₁ w₂ c : R) (bez : f * u + g * v = 1) :
    (∃ r l : R, f * r + g * l = c ∧ w₁ = f * r + g * l + e₁ ∧
      w₂ = fs * l - gs * r + e₂) ↔
    w₁ = c + e₁ ∧ ∃ k : R,
      w₂ = e₂ + (fs * v - gs * u) * c + (f * fs + g * gs) * k := by
  constructor
  · rintro ⟨r, l, hc, h₁, h₂⟩
    refine ⟨by rw [h₁, hc], u * l - v * r, ?_⟩
    rw [h₂, ← hc]
    linear_combination -(fs * l - gs * r) * bez
  · rintro ⟨h₁, k, h₂⟩
    refine ⟨c * u - k * g, c * v + k * f, ?_, ?_, ?_⟩
    · linear_combination c * bez
    · rw [h₁]
      linear_combination -c * bez
    · rw [h₂]
      ring

section Quotient

variable {G : Type*} [AddCommGroup G] [Fintype G]

def volume (G : Type*) [Fintype G] : ℚ := Fintype.card G

theorem volume_pos (G : Type*) [AddCommGroup G] [Fintype G] :
    0 < volume G := by
  unfold volume
  exact_mod_cast Fintype.card_pos

theorem sum_reflect (p : G → ℚ) (a : G) : ∑ t, p (a - t) = ∑ t, p t := by
  let e : G ≃ G := ⟨fun t => a - t, fun t => a - t,
    fun t => sub_sub_cancel a t, fun t => sub_sub_cancel a t⟩
  exact Fintype.sum_equiv e _ _ (fun _ => rfl)

def tent (p : G → ℚ) (a : G) : ℚ := ∑ t, p t * p (a - t)

def collision (p : G → ℚ) : ℚ := volume G * (∑ t, (p t)^2) - 1

def fluctuation (p : G → ℚ) (t : G) : ℚ := volume G * p t - 1

theorem fluctuation_product (p : G → ℚ) (hp : ∑ t, p t = 1) (a : G) :
    ∑ t, fluctuation p t * fluctuation p (a - t) =
      volume G * (volume G * tent p a - 1) := by
  have hs : ∑ _t : G, (1 : ℚ) = volume G := by simp [volume]
  calc
    _ = ∑ t, ((volume G)^2 * (p t * p (a - t)) -
        volume G * p t - volume G * p (a - t) + 1) := by
      apply sum_congr rfl
      intro t _
      unfold fluctuation
      ring
    _ = _ := by
      simp only [sum_add_distrib, sum_sub_distrib, ← mul_sum, sum_reflect p a, hp, hs]
      unfold tent
      ring

omit [AddCommGroup G] in
theorem fluctuation_square (p : G → ℚ) (hp : ∑ t, p t = 1) :
    ∑ t, (fluctuation p t)^2 = volume G * collision p := by
  have hs : ∑ _t : G, (1 : ℚ) = volume G := by simp [volume]
  calc
    _ = ∑ t, ((volume G)^2 * (p t)^2 - (2 * volume G) * p t + 1) := by
      apply sum_congr rfl
      intro t _
      unfold fluctuation
      ring
    _ = _ := by
      rw [sum_add_distrib, sum_sub_distrib, ← mul_sum, ← mul_sum, hp, hs]
      unfold collision
      ring

/-- The pointwise error after convolution is at most the collision excess
    of one half. Holds on any finite additive abelian group. -/
theorem tent_error (p : G → ℚ) (hp : ∑ t, p t = 1) (a : G) :
    |volume G * tent p a - 1| ≤ collision p := by
  let z := fluctuation p
  have h₁ : 0 ≤ ∑ t, ((z t)^2 + (z (a - t))^2 + 2 * (z t * z (a - t))) := by
    apply sum_nonneg
    intro t _
    nlinarith only [sq_nonneg (z t + z (a - t))]
  have h₂ : 0 ≤ ∑ t, ((z t)^2 + (z (a - t))^2 - 2 * (z t * z (a - t))) := by
    apply sum_nonneg
    intro t _
    nlinarith only [sq_nonneg (z t - z (a - t))]
  have hs : ∑ t, z (a - t)^2 = ∑ t, z t^2 := sum_reflect (fun t => (z t)^2) a
  have hv := volume_pos G
  rw [sum_add_distrib, sum_add_distrib, hs, ← mul_sum] at h₁
  rw [sum_sub_distrib, sum_add_distrib, hs, ← mul_sum] at h₂
  dsimp only [z] at h₁ h₂
  rw [fluctuation_square p hp, fluctuation_product p hp a] at h₁ h₂
  apply le_of_mul_le_mul_left _ hv
  rw [← abs_of_pos hv, ← abs_mul]
  rw [abs_of_pos hv]
  exact abs_le.mpr ⟨by linarith only [h₁], by linarith only [h₂]⟩

theorem collision_of_pointwise (p : G → ℚ) (hp : ∑ t, p t = 1)
    (δ : ℚ) (h : ∀ t, |volume G * p t - 1| ≤ δ) :
    collision p ≤ δ^2 := by
  apply le_of_mul_le_mul_left _ (volume_pos G)
  rw [← fluctuation_square p hp]
  have hc : ∑ _t : G, δ^2 = volume G * δ^2 := by simp [volume]
  rw [← hc]
  apply sum_le_sum
  intro t _
  have hu : |fluctuation p t| ≤ δ := h t
  rw [← sq_abs, sq, sq]
  exact mul_self_le_mul_self (abs_nonneg _) hu

/-- The fixed-threshold map can have coincident second coordinates. Only
    the cardinality of the offset cell is required for this step. -/
theorem tent_offsets {E : Type*} [Fintype E] (f : E → G)
    (p : G → ℚ) (hp : ∑ t, p t = 1) (he : Fintype.card E = Fintype.card G) :
    |(∑ e, tent p (f e)) - 1| ≤ collision p := by
  have hv := volume_pos G
  have hx : volume G * ((∑ e, tent p (f e)) - 1) =
      ∑ e, (volume G * tent p (f e) - 1) := by
    rw [mul_sub, mul_one, sum_sub_distrib, ← mul_sum]
    simp [volume, he]
  apply le_of_mul_le_mul_left _ hv
  rw [← abs_of_pos hv, ← abs_mul, abs_of_pos hv, hx]
  calc
    _ ≤ ∑ e, |volume G * tent p (f e) - 1| := abs_sum_le_sum_abs _ _
    _ ≤ ∑ _e : E, collision p := sum_le_sum (fun e _ => tent_error p hp (f e))
    _ = _ := by simp [volume, he]

end Quotient

/-- The rejection symbol and the kept points of one censored release. -/
theorem censor_bound {A : Type*} [Fintype A] (p q : A → ℚ) (ε : ℚ)
    (point : ∀ i, |p i - q i| ≤ q i * ε) :
    ((∑ i, |p i - q i|) + |(1 - ∑ i, p i) - (1 - ∑ i, q i)|) / 2 ≤
      (∑ i, q i) * ε := by
  have hr : |(1 - ∑ i, p i) - (1 - ∑ i, q i)| ≤ ∑ i, |p i - q i| := by
    have hs : (1 - ∑ i, p i) - (1 - ∑ i, q i) = -(∑ i, (p i - q i)) := by
      rw [sum_sub_distrib]
      ring
    rw [hs, abs_neg]
    exact abs_sum_le_sum_abs _ _
  have hk : ∑ i, |p i - q i| ≤ (∑ i, q i) * ε := by
    rw [sum_mul]
    exact sum_le_sum (fun i _ => point i)
  linarith only [hr, hk]

/- Finite classical stopping lemma. A node can include a complete vector
   and its private update, even if the observer sees only a prefix. -/
def localTV {A : Type*} [Fintype A] (p q : A → ℚ) : ℚ :=
  (∑ i, |p i - q i|) / 2

inductive Comparison : ℚ → ℚ → ℚ → Prop where
  | stop (x : ℚ) (hx : 0 ≤ x) (hx' : x ≤ 1) : Comparison x x 0
  | branch {A : Type} [Fintype A] (p q x y c : A → ℚ)
      (hp : ∀ i, 0 ≤ p i) (hq : ∀ i, 0 ≤ q i)
      (mp : ∑ i, p i = 1) (mq : ∑ i, q i = 1)
      (h : ∀ i, Comparison (x i) (y i) (c i)) :
      Comparison (∑ i, p i * x i) (∑ i, q i * y i)
        (localTV p q + ∑ i, q i * c i)

/-- The charge uses q-reach probabilities. No assumption about independence
    of decisions at successive nodes is needed. -/
theorem stopped_loss {x y c : ℚ} (tree : Comparison x y c) :
    0 ≤ x ∧ x ≤ 1 ∧ |x - y| ≤ c := by
  induction tree with
  | stop x lo hi => exact ⟨lo, hi, by simp⟩
  | @branch A _ p q x y c hp hq mp mq _ ih =>
    refine ⟨sum_nonneg (fun i _ => mul_nonneg (hp i) (ih i).1), ?_, ?_⟩
    · calc
        _ ≤ ∑ i, p i * 1 :=
          sum_le_sum (fun i _ => mul_le_mul_of_nonneg_left (ih i).2.1 (hp i))
        _ = 1 := by simpa only [mul_one] using mp
    · let d := fun i => p i * x i - q i * y i - (p i - q i) / 2
      have hs : (∑ i, p i * x i) - (∑ i, q i * y i) = ∑ i, d i := by
        simp only [d, sum_sub_distrib, ← sum_div, mp, mq, sub_self, zero_div, sub_zero]
      rw [hs]
      calc
        _ ≤ ∑ i, |d i| := abs_sum_le_sum_abs _ _
        _ ≤ ∑ i, (|p i - q i| / 2 + q i * c i) := by
          apply sum_le_sum
          intro i _
          have h : |x i - 1/2| ≤ (1:ℚ)/2 :=
            abs_le.mpr ⟨by linarith only [(ih i).1], by linarith only [(ih i).2.1]⟩
          have hd : d i = (p i - q i) * (x i - 1/2) + q i * (x i - y i) := by
            dsimp [d]
            ring
          rw [hd]
          apply le_trans (abs_add_le _ _)
          rw [abs_mul, abs_mul, abs_of_nonneg (hq i)]
          apply add_le_add
          · simpa only [mul_one_div] using
              mul_le_mul_of_nonneg_left h (abs_nonneg (p i - q i))
          · exact mul_le_mul_of_nonneg_left (ih i).2.2 (hq i)
        _ = _ := by rw [sum_add_distrib, ← sum_div]; rfl

/-- One increment of the stopped likelihood calculation in Appendix W. -/
theorem likelihood_increment {A : Type*} [Fintype A] (q r : A → ℚ) (l : ℚ)
    (mq : ∑ i, q i = 1) (mp : ∑ i, q i * r i = 1) :
    (∑ i, q i * (l * r i)^2) - l^2 =
    l^2 * ∑ i, q i * (r i - 1)^2 := by
  have h : (∑ i, q i * (r i - 1)^2) =
      (∑ i, q i * (r i)^2) - 1 := by
    calc
      _ = ∑ i, (q i * (r i)^2 - 2 * (q i * r i) + q i) := by
        apply sum_congr rfl
        intro i _
        ring
      _ = _ := by
        rw [sum_add_distrib, sum_sub_distrib, ← mul_sum, mp, mq]
        ring
  rw [h, mul_sub, mul_one, mul_sum]
  congr 1
  apply sum_congr rfl
  intro i _
  ring


/- Theorem 18. At a live prefix the immediate delivery probabilities
   have a common factor u. Each i is one possible kind of failure and
   retains its own continuation. Counter exhaustion is a dead leaf.
   All probabilities and histories are finite. -/
inductive Recovery {K : Type} (μ : K → ℚ) : (K → ℚ) → ℚ → Prop where
  | dead : Recovery μ (fun _ => 0) 0
  | live {I : Type} [Fintype I] (p : I → ℚ) (u : ℚ)
      (r : I → K → ℚ) (t : I → ℚ)
      (hp : ∀ i, 0 ≤ p i) (hu : 0 ≤ u) (hm : u + ∑ i, p i ≤ 1)
      (h : ∀ i, Recovery μ (r i) (t i)) :
      Recovery μ (fun k => u * μ k + ∑ i, p i * r i k)
        (u + ∑ i, p i * t i)

theorem recovery_factor {K : Type} {μ r : K → ℚ} {z : ℚ}
    (tree : Recovery μ r z) :
    0 ≤ z ∧ z ≤ 1 ∧ ∀ k, r k = z * μ k := by
  induction tree with
  | dead => simp
  | @live I _ p u r t hp hu hm _ ih =>
    refine ⟨add_nonneg hu (sum_nonneg fun i _ => mul_nonneg (hp i) (ih i).1), ?_, ?_⟩
    · apply le_trans _ hm
      exact add_le_add le_rfl (sum_le_sum fun i _ =>
        mul_le_of_le_one_right (hp i) (ih i).2.1)
    · intro k
      change u * μ k + (∑ i, p i * r i k) = _
      rw [add_mul, sum_mul]
      congr 1
      apply sum_congr rfl
      intro i _
      rw [(ih i).2.2 k, mul_assoc]

theorem recovery_exact {K : Type} [Fintype K] {μ r : K → ℚ} {z : ℚ}
    (tree : Recovery μ r z) (norm : ∑ k, μ k = 1) (pos : 0 < z) :
    (∑ k, r k) = z ∧ ∀ k, r k / (∑ j, r j) = μ k := by
  have hr := (recovery_factor tree).2.2
  have mass : ∑ k, r k = z := by simp_rw [hr]; rw [← mul_sum, norm, mul_one]
  refine ⟨mass, fun k => ?_⟩
  rw [mass, hr, mul_comm, mul_div_cancel_right₀ _ pos.ne']

/-- Theorem 5 after the pointwise path comparison. No lower bound for
    the (possibly extremely small) reference probability b is needed. -/
theorem discard_bounds {K : Type} [Fintype K] (μ p : K → ℚ) (a b : ℚ)
    (hμ : ∀ k, 0 ≤ μ k) (norm : ∑ k, μ k = 1) (ha : 0 < a) (hb : 0 < b)
    (lo : ∀ k, a * b ≤ p k) (hi : ∀ k, a * p k ≤ b) :
    let z := ∑ k, μ k * p k
    0 < z ∧ ∀ k, a^2 * μ k ≤ μ k * p k / z ∧ a^2 * (μ k * p k / z) ≤ μ k := by
  let z := ∑ k, μ k * p k
  have lower : a * b ≤ z := by
    calc
      _ = ∑ k, μ k * (a * b) := by rw [← sum_mul, norm, one_mul]
      _ ≤ _ := sum_le_sum fun k _ => mul_le_mul_of_nonneg_left (lo k) (hμ k)
  have upper : a * z ≤ b := by
    unfold z
    calc
      _ = ∑ k, μ k * (a * p k) := by
        rw [mul_sum]
        apply sum_congr rfl
        intro k _
        ring
      _ ≤ ∑ k, μ k * b := sum_le_sum fun k _ => mul_le_mul_of_nonneg_left (hi k) (hμ k)
      _ = b := by rw [← sum_mul, norm, one_mul]
  have hz := lt_of_lt_of_le (mul_pos ha hb) lower
  refine ⟨hz, fun k => ⟨(le_div_iff₀ hz).mpr ?_, ?_⟩⟩
  · calc
      _ = μ k * (a * (a * z)) := by ring
      _ ≤ μ k * p k := mul_le_mul_of_nonneg_left
        (le_trans (mul_le_mul_of_nonneg_left upper ha.le) (lo k)) (hμ k)
  · rw [← mul_div_assoc, div_le_iff₀ hz]
    calc
      _ = μ k * (a * (a * p k)) := by ring
      _ ≤ μ k * z := mul_le_mul_of_nonneg_left
        (le_trans (mul_le_mul_of_nonneg_left (hi k) ha.le) lower) (hμ k)

/-- Appendix W. The amplitudes can be real. No division by an amplitude or
    condition on a nonzero prefix is needed. -/
theorem hellinger_split {R : Type*} [Field R] [LinearOrder R] [IsStrictOrderedRing R]
    {A : Type*} [Fintype A] (p q : R) (u v : A → R)
    (hu : ∑ i, u i ^ 2 = 1) (hv : ∑ i, v i ^ 2 = 1) :
    (∑ i, (p * u i - q * v i)^2) =
      (p - q)^2 + p * q * ∑ i, (u i - v i)^2 ∧
    p * q * (∑ i, (u i - v i)^2) ≤
      ((p^2 + q^2) / 2) * ∑ i, (u i - v i)^2 := by
  constructor
  · calc
      _ = ∑ i, ((p^2 - p * q) * u i^2 + (q^2 - p * q) * v i^2 +
          p * q * (u i - v i)^2) := by
        apply sum_congr rfl
        intro i _
        ring
      _ = _ := by
        rw [sum_add_distrib, sum_add_distrib, ← mul_sum, ← mul_sum, ← mul_sum, hu, hv]
        ring
  · apply mul_le_mul_of_nonneg_right _ (sum_nonneg fun i _ => sq_nonneg _)
    nlinarith only [sq_nonneg (p - q)]

/- The numerical test for the submitted 133.80-bit inequality.
   A rational majorant keeps the kernel from having to power a 53,248-bit
   denominator. All exponents below are exact natural numbers. -/
theorem linear_majorant (x : ℚ) (hx : 0 ≤ x) (n : ℕ) :
    (1 + x)^n * (1 - n * x) ≤ 1 := by
  induction n with
  | zero => simp
  | succ n ih =>
    have t : (1 + x) * (1 - ((n:ℚ) + 1) * x) ≤ 1 - n * x := by
      have h : 0 ≤ ((n:ℚ) + 1) * x^2 := by positivity
      linarith only [h]
    rw [pow_succ, Nat.cast_succ, mul_assoc]
    exact (mul_le_mul_of_nonneg_left t (by positivity)).trans ih

def tRing : ℚ := 6083256 / 2^104

def ringMajor : ℚ := (512 * tRing / (1 - 512 * tRing))^2

theorem ring_majorant : ((1 + tRing)^512 - 1)^2 ≤ ringMajor := by
  have hn : 0 ≤ tRing := by norm_num [tRing]
  have hd : 0 < 1 - 512 * tRing := by norm_num [tRing]
  have ht := linear_majorant tRing hn 512
  norm_num only [Nat.cast_ofNat] at ht
  have h₁ : 0 ≤ (1 + tRing)^512 - 1 :=
    sub_nonneg.mpr (one_le_pow₀ (le_add_of_nonneg_right hn))
  have h₂ : (1 + tRing)^512 - 1 ≤ 512 * tRing / (1 - 512 * tRing) := by
    apply (le_div_iff₀ hd).mpr
    rw [sub_mul, one_mul]
    linarith only [ht]
  unfold ringMajor
  rw [sq, sq]
  exact mul_self_le_mul_self h₁ h₂

def memoCost (er : ℚ) : ℚ :=
  let dr : ℚ := 1024 * (512 * (1 / 2^308 + 1 / 2^166) * (1 + 1 / 2^43) + 1 / 2^187)
  let ds : ℚ := 2 * (3 / 2^150 + 2 / 2^192)
  let l : ℚ := 2935 * (12289 - 1)
  16 * (24 * (dr + er) + 12 * (ds + 1 / 2^148)) +
    512 * l * (80 / 2^175 + 16 * 12289 / 2^188)

set_option exponentiation.threshold 1024 in
set_option maxHeartbeats 1600000 in
theorem major_power : 2^669 * (memoCost ringMajor)^5 < 1 := by
  norm_num [memoCost, ringMajor, tRing]

theorem memo_power : 2^669 * (memoCost (((1 + tRing)^512 - 1)^2))^5 < 1 := by
  have le : memoCost (((1 + tRing)^512 - 1)^2) ≤ memoCost ringMajor := by
    unfold memoCost
    dsimp only
    gcongr
    exact ring_majorant
  have nn : 0 ≤ memoCost (((1 + tRing)^512 - 1)^2) := by
    unfold memoCost
    dsimp only
    positivity
  calc
    _ ≤ 2^669 * (memoCost ringMajor)^5 := by gcongr
    _ < 1 := major_power

/- Appendix AA. These are algebraic steps at fixed sites, frequencies and
   dual points. The estimates on the transforms are separate hypotheses in
   the paper. The ordered field may in particular be the real numbers. -/
section Sites

variable {K : Type*} [Field K] [LinearOrder K] [IsStrictOrderedRing K]

/-- The set s consists of the marked sites. The missing mass has to
    be paid only once, even when there is more than one such site. -/
theorem marked_sites {A : Type*} (s : Finset A) (hs : s.Nonempty)
    (L : K) (y : A → K) (hm : ∀ i ∈ s, 1 + y i = L) :
    max 0 L ≤ (s.card : K) * max 0 L ∧
    (s.card : K) * max 0 L ≤ (11 / 10) * s.card + (∑ i ∈ s, y i ^ 2) / (2 / 5) := by
  have hc : (1 : K) ≤ s.card := by
    exact_mod_cast (show 1 ≤ s.card from card_pos.mpr hs)
  refine ⟨le_mul_of_one_le_left (le_max_left _ _) hc, ?_⟩
  calc
    _ = ∑ _i ∈ s, max 0 L := by simp
    _ ≤ ∑ i ∈ s, ((11 / 10 : K) + y i ^ 2 / (2 / 5)) := by
      apply sum_le_sum
      intro i hi
      apply max_le
      · positivity
      · rw [← hm i hi]
        nlinarith only [sq_nonneg (y i - 1 / 5)]
    _ = _ := by
      have hsquare : (∑ i ∈ s, y i ^ 2 / (2 / 5)) = (∑ i ∈ s, y i ^ 2) / (2 / 5) := by
        rw [sum_div]
      rw [sum_add_distrib, hsquare, sum_const, nsmul_eq_mul, mul_comm (s.card : K)]

/-- The two lower interpolants need not be positive. Both negative
    parts can be paid for with one copy of the product of the errors. -/
theorem product_sandwich {x y a b u v : K} (hx : 0 ≤ x) (hy : 0 ≤ y)
    (ha : x - u ≤ a) (ha' : a ≤ x) (hb : y - v ≤ b) (hb' : b ≤ y) :
    a * b - u * v ≤ x * y ∧ x * y ≤ (a + u) * (b + v) := by
  have hu : 0 ≤ u := by linarith only [ha, ha']
  have hv : 0 ≤ v := by linarith only [hb, hb']
  have hn := mul_nonneg hu hv
  constructor
  · rcases le_total 0 a with h | h
    · exact (sub_le_self _ hn).trans (mul_le_mul_of_nonneg_left hb' h |>.trans
        (mul_le_mul_of_nonneg_right ha' hy))
    rcases le_total 0 b with k | k
    · exact (sub_le_self _ hn).trans (mul_le_mul_of_nonneg_right ha' k |>.trans
        (mul_le_mul_of_nonneg_left hb' hx))
    have hp : (-a) * (-b) ≤ u * v :=
      mul_le_mul (by linarith only [ha, hx]) (by linarith only [hb, hy])
        (neg_nonneg.mpr k) hu
    rw [neg_mul_neg] at hp
    exact (sub_nonpos.mpr hp).trans (mul_nonneg hx hy)
  · exact mul_le_mul (by linarith only [ha]) (by linarith only [hb])
      hy (by linarith only [ha, hx])

/-- A coordinate is a real component after the unitary transform.
    Repeated weights permit complex coordinates and two polynomials. -/
def energy {A : Type*} [Fintype A] (w x : A → K) : K := ∑ i, w i * x i ^ 2

omit [LinearOrder K] [IsStrictOrderedRing K] in
theorem energy_segment {A : Type*} [Fintype A] (w x y : A → K) (t : K) :
    energy w (fun i => x i + t * y i) = (1 - t) * energy w x +
      t * energy w (fun i => x i + y i) - t * (1 - t) * energy w y := by
  unfold energy
  rw [mul_sum, mul_sum, mul_sum, ← sum_add_distrib, ← sum_sub_distrib]
  apply sum_congr rfl
  intro i _
  ring

/-- Both endpoint estimates must hold outside the principal terms.
    No condition is imposed on a nearest point at the interior shift. -/
theorem energy_lower {A : Type*} [Fintype A] (w x y : A → K) (t c d : K)
    (ht : 0 ≤ t) (ht' : t ≤ 1) (hx : c ≤ energy w x)
    (hx' : c ≤ energy w (fun i => x i + y i))
    (hd : 0 ≤ d) (hy : energy w y ≤ d) :
    c - d / 4 ≤ energy w (fun i => x i + t * y i) := by
  rw [energy_segment]
  have hl := mul_le_mul_of_nonneg_left hx (sub_nonneg.mpr ht')
  have hr := mul_le_mul_of_nonneg_left hx' ht
  have he : t * (1 - t) * energy w y ≤ (1 / 4) * d :=
    (mul_le_mul_of_nonneg_left hy (mul_nonneg ht (sub_nonneg.mpr ht'))).trans
      (mul_le_mul_of_nonneg_right (by nlinarith only [sq_nonneg (t - 1 / 2)]) hd)
  linarith only [hl, hr, he]

/-- This is used both for the number of vanishing roots and for the
    number of marked sites. The integer restriction on n is essential. -/
theorem hit_sandwich (n : ℕ) :
    (n : K) - n * ((n : K) - 1) / 2 ≤ (if n = 0 then 0 else 1 : K) ∧
    (if n = 0 then 0 else 1 : K) ≤ (n : K) := by
  cases n with
  | zero => simp
  | succ n =>
    simp only [Nat.succ_ne_zero, ↓reduceIte, Nat.cast_succ]
    cases n with
    | zero => norm_num
    | succ k =>
      rw [Nat.cast_succ]
      have h : (0 : K) ≤ k := by positivity
      constructor
      · nlinarith only [h, sq_nonneg (k : K)]
      · linarith only [h]

end Sites

/- All six rational endpoint comparisons at the end of Theorem 43.
    Inputs are the rounded principal and remainder bounds, not a proof
    of the Fourier or prime estimates that supply them. -/
set_option maxHeartbeats 2400000 in
theorem site_prices :
    let q : ℚ := 12289
    let l : ℚ := 9296760 / 10^8
    let u : ℚ := 10141691 / 10^8
    let m : ℚ := 104059 / 10^8
    let v : ℚ := 113839 / 10^8
    let e : ℚ := 1500 * 200 / 10^14 + 1 / 10^25
    let e' : ℚ := 1500 * 200 / 10^19 + 1 / 10^25
    let em : ℚ := 1500 * 4000 / 10^14 + 1 / 10^25
    let D : ℚ := 606420 / 10^8
    let J : ℚ := 513062 / 1000
    let K : ℚ := 79167488
    let tail : ℚ := 19528 / 10^9
    let pair := D * u + J * e + K * e'
    let s₀ := l - e - 11 / 10 * (v + em) - 94 / 10^6
    let s₁ := s₀ - 512 * (u / q + e)
    let s₂ := s₁ - pair - tail
    let bad := pair + 136 / 10^5 * D + 2 / 10^14 * J + K / 10^27 + tail
    let t₀ := u + e + 136 / 10^5
    let hits := m - em - 512 * (v / q + em) - 120 / 10^6 - 4 / 10^6
    let t₁ := t₀ - 512 * (l / q - e) +
      (512 * 511 / 2) * (101431 / 10^5 / q^2 + 1 / 10^25) - 4 / 5 * hits
    9162 / 10^5 < s₀ ∧ t₀ < 10278 / 10^5 ∧
    8739 / 10^5 < s₁ ∧ t₁ < 9912 / 10^5 ∧
    8675 / 10^5 < s₂ ∧ bad < 647 / 10^6 := by
  norm_num


/- Appendix AC. Imagine first fixing all the kept values and then
   exposing independent keep/reject coins. Once a pair passes, no
   longer prefix can fail. A short prefix need not be a failure. -/
section Race

/-- Probability of stopping with i keeps when the r-th rejection wins.
    A race with no remaining rejections ends immediately. -/
def rejectWins (p : ℚ) (r i : ℕ) : ℚ :=
  match r with
  | 0 => if i = 0 then 1 else 0
  | r + 1 => (↑((r+i).choose i) : ℚ) * (1-p)^(r+1) * p^i

theorem reject_zero (p : ℚ) (r : ℕ) :
    rejectWins p (r+1) 0 = (1-p) * rejectWins p r 0 := by
  cases r with
  | zero => simp [rejectWins]
  | succ r => simp [rejectWins, pow_succ]; ring

theorem reject_step (p : ℚ) (r i : ℕ) :
    rejectWins p (r+1) (i+1) =
    p * rejectWins p (r+1) i + (1-p) * rejectWins p r (i+1) := by
  cases r with
  | zero => simp [rejectWins, pow_succ]; ring
  | succ r =>
    simp only [rejectWins, Nat.add_succ, Nat.succ_add, Nat.choose_succ_succ,
      Nat.cast_add, pow_succ]
    ring

/-- The dynamic program has two boundaries, with the same failure
    profile on each. k is the number kept so far, m and r the remaining
    numbers until the keep and rejection limits, respectively. -/
theorem prefix_mixture (p : ℚ) (P : ℕ → ℚ) (V : ℕ → ℕ → ℕ → ℚ)
    (full : ∀ k r, V k 0 r = P k) (out : ∀ k m, V k m 0 = P k)
    (step : ∀ k m r, V k (m+1) (r+1) =
      p * V (k+1) m (r+1) + (1-p) * V k (m+1) r) (k m r : ℕ) :
    V k m r = P (k+m) + ∑ i ∈ range m,
      rejectWins p r i * (P (k+i) - P (k+m)) := by
  induction m generalizing k r with
  | zero => simp [full]
  | succ m ih =>
    induction r with
    | zero =>
      rw [out, sum_range_succ']
      simp [rejectWins]
    | succ r ihr =>
      rw [step, ih, ihr, sum_range_succ', sum_range_succ']
      simp only [Nat.add_zero, Nat.succ_add, Nat.add_succ, reject_step, reject_zero,
        add_mul, sum_add_distrib, mul_assoc, ← mul_sum]
      ring

/-- No assumption of independence between passing pairs, or of an
    identical failure probability at every short prefix. For a fixed
    kept tape, P is its zero/one failure profile. A stopped state has
    value zero once an earlier pair passes. -/
theorem prefix_early (p : ℚ) (P : ℕ → ℚ) (V : ℕ → ℕ → ℕ → ℚ)
    (closed : ∀ k, P k = 0 → P (k+1) = 0)
    (won : ∀ k m r, P k = 0 → V k m r = 0)
    (full : ∀ k r, V k 0 r = P k) (out : ∀ k m, V k m 0 = P k)
    (live : ∀ k m r, P k ≠ 0 → V k (m+1) (r+1) =
      p * V (k+1) m (r+1) + (1-p) * V k (m+1) r) (m r : ℕ) :
    V 0 m r = (1 - ∑ i ∈ range m, rejectWins p r i) * P m +
      ∑ i ∈ range m, rejectWins p r i * P i := by
  have step : ∀ k m' r', V k (m'+1) (r'+1) =
      p * V (k+1) m' (r'+1) + (1-p) * V k (m'+1) r' := by
    intro k m' r'
    by_cases h : P k = 0
    · rw [won k _ _ h, won (k+1) _ _ (closed k h), won k _ _ h]
      ring
    · exact live k m' r' h
  rw [prefix_mixture p P V full out step]
  simp only [Nat.zero_add, mul_sub, sum_sub_distrib, ← sum_mul]
  ring

end Race


/- Appendices AB and AC. Finite identities used before any of the
   estimates on spectral norms, primes or lattice probabilities. -/
section Marginals

variable {K : Type*} [Field K] [LinearOrder K] [IsStrictOrderedRing K]

/-- t is the square root of the conditional good mass. -/
theorem entry_price (m h t : K) (ht : 0 ≤ t) (hu : t ≤ 1) (hh : h ≤ 1)
    (hm : m ≤ 64 + 16 * (1 - h * t ^ 2)) :
    m * t ≤ 80 - 16 * h := by
  have hs : t ^ 2 ≤ 1 := by nlinarith only [mul_le_mul_of_nonneg_left hu ht, hu]
  have hb : h * (1 + t + t ^ 2) ≤ 3 :=
    (mul_le_mul_of_nonneg_right hh (by positivity : 0 ≤ 1 + t + t ^ 2)).trans
      (by linarith only [hs, hu])
  have hi : 0 ≤ (1 - t) * (80 - 16 * h * (1 + t + t ^ 2)) :=
    mul_nonneg (sub_nonneg.mpr hu) (by linarith only [hb])
  nlinarith only [hi, mul_le_mul_of_nonneg_right hm ht]

/-- w = 1/D², t = min(r,D-r)/D. The case D=2 has t=0. -/
theorem triangle_price (t w : K) (ht : 0 ≤ t) (hu : t ≤ 1 / 2)
    (hw : w ≤ 1 / 100 ∨ t = 0) :
    16 * (2 * t ^ 3 / 3 - t ^ 4 + t * w / 3) ≤ 36 / 100 := by
  rcases hw with h | h
  · have hh : 0 ≤ (1 - 2*t)^2 * (12*t^2 + 4*t + 1) :=
      mul_nonneg (sq_nonneg _) (by positivity)
    nlinarith only [hh, mul_le_mul_of_nonneg_left h ht, hu]
  · rw [h]
    norm_num

/-- In the paired last lift, s = b_j t_j and z = r_j/q. The floor
    convention works for either sign and when the value is integral. -/
theorem paired_lift (s : ℤ) (z : ℚ) (hz : 0 ≤ z) (hu : z ≤ 1) :
    |⌊(s : ℚ) * z⌋| + |⌊(s : ℚ) * z⌋ - s| = |s| := by
  rcases le_total 0 s with hs | hs
  · have hs' : (0 : ℚ) ≤ s := by exact_mod_cast hs
    have h := Int.floor_mono (mul_le_of_le_one_right hs' hu)
    rw [Int.floor_intCast] at h
    rw [abs_of_nonneg (Int.floor_nonneg.mpr (mul_nonneg hs' hz)),
      abs_of_nonpos (sub_nonpos.mpr h), abs_of_nonneg hs]
    ring
  · have hs' : (s : ℚ) ≤ 0 := by exact_mod_cast hs
    have h := Int.floor_mono (show (s : ℚ) ≤ s * z from by
      nlinarith only [mul_le_mul_of_nonpos_left hu hs'])
    rw [Int.floor_intCast] at h
    have h' := Int.floor_mono (mul_nonpos_of_nonpos_of_nonneg hs' hz)
    rw [Int.floor_zero] at h'
    rw [abs_of_nonpos h', abs_of_nonneg (sub_nonneg.mpr h), abs_of_nonpos hs]
    ring

/-- At a grid threshold the extra floor can be dropped, even at a
    negative tie. This is an exact identity for the integrated scalar law. -/
theorem grid_floor (x : ℚ) (i T : ℤ) (h : 0 < T) :
    ⌊((⌊x*T⌋ : ℚ)+i)/T⌋ = ⌊x+(i : ℚ)/T⌋ := by
  have ht : (T : ℚ) ≠ 0 := by exact_mod_cast h.ne'
  have hq : x+(i : ℚ)/T = (x*T+i)/T := by rw [add_div, mul_div_cancel_right₀ _ ht]
  rw [hq, Int.floor_div_cast_of_nonneg h.le, Int.floor_div_cast_of_nonneg h.le,
    Int.floor_add_intCast, Int.floor_intCast, Int.floor_add_intCast]

/-- The average of any one shifted marginal is the grid average.
    No product distribution across coordinates is required. -/
theorem grid_projection {A H : Type*} [Fintype A] [Fintype H]
    [AddCommGroup A] [AddCommGroup H] (f : A →+ H) (hf : Function.Surjective f)
    (u : H) (p : H → ℚ) :
    (Fintype.card H : ℚ) * (∑ a, p (f a + u)) =
      (Fintype.card A : ℚ) * ∑ b, p b := by
  have all (b : H) : (∑ a, p (f a + b)) = ∑ a, p (f a + u) := by
    obtain ⟨x,hx⟩ := hf (b-u)
    let e : A ≃ A := ⟨fun a => a+x, fun a => a-x, fun a => by simp, fun a => by simp⟩
    apply Fintype.sum_equiv e
    intro a
    change p (f a + b) = p (f (a+x) + u)
    rw [map_add, hx, add_assoc, sub_add_cancel]
  have row (a : A) : (∑ b, p (f a + b)) = ∑ b, p b := by
    let e : H ≃ H := ⟨fun b => f a+b, fun b => -f a+b,
      fun b => by simp, fun b => by simp⟩
    exact Fintype.sum_equiv e _ _ (fun b => rfl)
  calc
    _ = ∑ b : H, ∑ a, p (f a + b) := by simp only [all, sum_const, card_univ, nsmul_eq_mul]
    _ = _ := by rw [sum_comm]; simp only [row, sum_const, card_univ, nsmul_eq_mul]

end Marginals

/- The range argument. All assertions use the original, fixed test.
   These are identities and comparison results for arbitrary finite
   distributions, independent of the spectral and arithmetic estimates. -/
section Range

variable {K : Type*} [Field K] [LinearOrder K] [IsStrictOrderedRing K]

/-- Conditional on the proposal, the guide's low variable is fixed.
    The law of the high variable may depend on the entire proposal. -/
theorem guide_square {A : Type*} [Fintype A] (p y : A → K)
    (x z D C : K) (hp : ∀ i, 0 ≤ p i) (hm : ∑ i, p i = 1)
    (hc : 0 ≤ C) (hd : 0 ≤ D + (z-x)*C)
    (h : z ≤ x + ∑ i, p i * y i) :
    1 ≤ ∑ i, p i * (1 + (x + y i - z) * (D + y i*C))^2 := by
  have h0 : 0 ≤ ∑ i, p i * (x + y i - z) := by
    simp only [mul_sub, mul_add, sum_sub_distrib, sum_add_distrib, ← sum_mul, hm, one_mul]
    exact sub_nonneg.mpr h
  have h1 (i : A) : 1 + 2*(D+(z-x)*C)*(x+y i-z) ≤
      (1+(x+y i-z)*(D+y i*C))^2 := by
    nlinarith only [sq_nonneg ((x+y i-z)*(D+y i*C)),
      mul_nonneg hc (sq_nonneg (x+y i-z))]
  calc
    _ ≤ 1 + 2*(D+(z-x)*C) * ∑ i, p i * (x+y i-z) :=
      le_add_of_nonneg_right (mul_nonneg (mul_nonneg (by norm_num) hd) h0)
    _ = ∑ i, p i * (1 + 2*(D+(z-x)*C)*(x+y i-z)) := by
      simp only [mul_add, mul_one, sum_add_distrib, hm]
      rw [mul_sum]
      exact congrArg (1 + ·) (sum_congr rfl fun i _ => by ring)
    _ ≤ _ := sum_le_sum fun i _ => mul_le_mul_of_nonneg_left (h1 i) (hp i)

/-- Rank the four guides 4, 3, 5, 0 in that order. All thresholds
    compare actual real values, including ties. -/
def guideRank (w g a b c : K) : ℕ :=
  if w ≤ a then 0 else if w ≤ b then 1 else if c ≤ g then 2 else 3

omit [Field K] [IsStrictOrderedRing K] in
theorem guide_progress (w g a b c a' b' c' : K)
    (ha : a' ≤ a) (hb : b' ≤ b) (hc : c ≤ c') :
    guideRank w g a b c ≤ guideRank w g a' b' c' := by
  by_cases i : w ≤ a
  · simp [guideRank, i]
  have i' : ¬w ≤ a' := fun h => i (le_trans h ha)
  by_cases j : w ≤ b
  · unfold guideRank
    rw [ite_eq_right i, ite_eq_left j, ite_eq_right i']
    split
    · exact le_rfl
    · split <;> decide
  have j' : ¬w ≤ b' := fun h => j (le_trans h hb)
  by_cases k : c' ≤ g
  · simp [guideRank, i, i', j, j', k, le_trans hc k]
  · simp only [guideRank, ite_eq_right i, ite_eq_right i', ite_eq_right j, ite_eq_right j', ite_eq_right k]
    split <;> decide

omit [Field K] [IsStrictOrderedRing K] in
/-- An order-convex preimage stays order-convex after intersecting
    the high-G cutoff and a lower and an upper energy cut. -/
theorem guide_interval {I : Type*} [LinearOrder I]
    (r : I → ℕ) (d : I → K) (x : K) (l u : I) (b : ℕ)
    (hr : Monotone r) (hd : Monotone d) (i j k : I)
    (hij : i ≤ j) (hjk : j ≤ k)
    (hi : l ≤ i ∧ x < d i ∧ r i = b)
    (hk : k ≤ u ∧ r k = b) :
    l ≤ j ∧ j ≤ u ∧ x < d j ∧ r j = b :=
  ⟨le_trans hi.1 hij, le_trans hjk hk.1, lt_of_lt_of_le hi.2.1 (hd hij),
   le_antisymm ((hr hjk).trans_eq hk.2) (hi.2.2.symm.trans_le (hr hij))⟩

/-- Positive-part subtraction for a single supported point. e is
    the total removed by clipping the site scores. -/
theorem clip_majorant (a e t : K) (he : 0 ≤ e) (ht : 0 ≤ t) :
    max 0 (1+a+e) ≤ 1 + t + e + max 0 (a-t) := by
  apply max_le
  · exact add_nonneg (by positivity) (le_max_left _ _)
  · linarith only [le_max_right (0 : K) (a-t)]

/-- On the four-test support, subtract the restricted submeasure
    from its own total. The original mass of the removed points may
    exceed the amount subtracted. -/
theorem supported_loss {A : Type*} [Fintype A] (p n : A → K)
    (bad : A → Prop) [DecidablePred bad] (b r : K) (hn : ∀ i, n i ≤ p i)
    (hm : b < ∑ i, n i)
    (hl : (∑ i, if bad i then n i else 0) ≤ r) :
    b-r < ∑ i, if bad i then 0 else p i := by
  have h : ∑ i, n i ≤ (∑ i, if bad i then n i else 0) +
      (∑ i, if bad i then 0 else p i) := by
    rw [← sum_add_distrib]
    apply sum_le_sum
    intro i _
    by_cases hi : bad i
    · simp [hi]
    · simpa [hi] using hn i
  linarith only [hm,hl,h]

/-- The aggregate implication. The four real bounds are inputs. -/
theorem range_floor (g z e n : K)
    (hz : z ≤ 19580 / 1000000) (he : e ≤ 1307767 / 1000000000)
    (hn : n ≤ 620312 / 1000000000)
    (hg : 8675 / 100000 - (43 / 40 * (z+e+n) + 957314 / 1000000000) < g) :
    1 / 16 < g ∧ 6267 / 100000 < g := by
  constructor <;> linarith only [hz, he, hn, hg]
/-- Lemma 93. The selector can use the whole first input, but it
    cannot increase the integral by more than the sum of the plain
    budgets. Use weights already divided by n_p times their means. -/
theorem selected_mean {A I : Type*} [Fintype A] [Fintype I]
    (p : A → K) (w : I → A → K) (pick : A → I) (b : I → K)
    (hp : ∀ a, 0 ≤ p a) (hw : ∀ i a, 0 ≤ w i a)
    (hb : ∀ i, ∑ a, p a * w i a ≤ b i) (h : ∑ i, b i ≤ 1) :
    ∑ a, p a * w (pick a) a ≤ 1 := by
  classical
  calc
    _ ≤ ∑ a, ∑ i, p a * w i a := by
      apply sum_le_sum
      intro a _
      exact single_le_sum (f := fun i => p a * w i a)
        (fun i _ => mul_nonneg (hp a) (hw i a)) (mem_univ (pick a))
    _ = ∑ i, ∑ a, p a * w i a := sum_comm
    _ ≤ ∑ i, b i := sum_le_sum fun i _ => hb i
    _ ≤ 1 := h

/-- Four distinct suprema. A late contribution is bounded separately
    for each index and count weight, including absent terms at zero. -/
theorem four_prices (q d y e : K) (late : Fin 1390 → K)
    (hd : d ≤ q) (hy : y ≤ q) (he : e ≤ q)
    (hl : ∀ i, late i ≤ q / 1390) :
    d + y + e + ∑ i, late i ≤ 4 * q := by
  have h : ∑ i, late i ≤ ∑ _i : Fin 1390, q / 1390 := sum_le_sum fun i _ => hl i
  rw [sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul] at h
  push_cast at h
  linarith only [hd,hy,he,h]

/-- Separately rounded charges of Appendix AN, including the
    orientation multiplicities. The zero term includes normalization. -/
theorem range_sum (D z e n : K)
    (hs : D ≤ z + e + n)
    (hz : z ≤ 18481410 / 10^9)
    (he : e ≤ 6881854 / 10^10 + 2 * (24547 / 10^10) +
          2 * (182688930 / 10^12) + (94280 + 56739) / 10^9)
    (hn : n ≤ (47066+178908+320622+5769+9982+7686) / 10^9) :
    D < 20261 / 10^6 := by
  linarith only [hs,hz,he,hn]

/-- Theorem 57. The analytic facts about the submeasure and the
    clipped logarithm enter as two separate hypotheses. -/
theorem range_thresholds (D g r b : K) (h : D < 20261 / 10^6)
    (hg : 8675 / 10^5 - 1075 / 1000 * D - 957314 / 10^9 < g)
    (hr : r ≤ 1083287068 / 10^9 * D + (772378 + 367276) / 10^9)
    (hb : b ≤ r + 647 / 10^6) :
    6401 / 10^5 < g ∧ 1 / 16 < g ∧ r < 23089 / 10^6 ∧ b < 23736 / 10^6 := by
  refine ⟨?_,?_,?_,?_⟩ <;> linarith only [h,hg,hr,hb]


end Range

section Openings
variable {K : Type*} [Field K]

/-- Appendix AD. On a faulty row, fixed messages can pass for at
    most one value of the unrevealed second factor. -/
theorem residual_unique (A δ u w B B' : K) (hd : δ ≠ 0)
    (h : A*B+w=(A+δ)*(B+u)) (h' : A*B'+w=(A+δ)*(B'+u)) : B = B' := by
  apply sub_eq_zero.mp
  apply (mul_eq_zero.mp (show δ * (B-B') = 0 by linear_combination h' - h)).resolve_left hd

/-- Lemma 54. Equal public openings determine a two-point fibre up
    to swapping the two summands of the second opening. -/
theorem triple_fibre (a b x y l : K) (hl : l ≠ 0)
    (hc : a*b = x*y) (hs : a+l*b = x+l*y) :
    (x = a ∧ y = b) ∨ (x = l*b ∧ l*y = a) := by
  have h : (x-a)*(x-l*b) = 0 := by
    linear_combination l*hc - x*hs
  rcases mul_eq_zero.mp h with hx | hx
  · left
    have e := sub_eq_zero.mp hx
    rw [e] at hs
    exact ⟨e, (mul_left_cancel₀ hl (add_left_cancel hs)).symm⟩
  · right
    have e := sub_eq_zero.mp hx
    exact ⟨e, by linear_combination -hs - e⟩

/-- An adaptive slope removes every fixed point but the origin.
    The nonsquare condition is stated homogeneously. -/
theorem triple_fixed [DecidableEq K] (a b g : K) (hg : ∀ x y : K, y ≠ 0 → x^2 ≠ g*y^2)
    (h : a = (if a*b=0 then 1 else g*(a*b))*b) :
    a = 0 ∧ b = 0 := by
  by_cases hc : a*b = 0
  · rw [ite_eq_left hc, one_mul] at h
    rw [h] at hc
    have hb : b = 0 := (mul_eq_zero.mp hc).elim id id
    exact ⟨h.trans hb, hb⟩
  · rw [ite_eq_right hc] at h
    exact (hg a (a*b) hc (by linear_combination a*h)).elim

/-- The paired opening negates the hidden difference, so the two
    returned values sum to one for every public square root. -/
theorem triple_flip (a b l d : K) (ht : (2 : K) ≠ 0) :
    (1+(a-l*b)/d)/2 + (1+(l*b-a)/d)/2 = 1 := by
  rw [← add_div, div_eq_iff ht]
  ring

end Openings

end LambeTent
