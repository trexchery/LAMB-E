#set document(title: "Dealerless NTRU Trapdoors in an Authenticated Arithmetic Hybrid", date: none)
#let ink = rgb("#172434")
#let teal = rgb("#006461")
#set page(paper: "a4", margin: (x: 25mm, top: 24mm, bottom: 23mm),
 header: context if counter(page).get().first() > 1 {
  set text(size: 8.4pt, fill: teal)
  [#link(<toc>)[LAMB-E  /  CONTENTS] #h(1fr) #link(<result-index>)[INDEX OF RESULTS]]
  line(length: 100%, stroke: 0.4pt + teal)
 }, footer: context [
  #set text(size: 8.6pt, fill: ink)
  LAMB-E v1.1 · Anonymous research manuscript · 17 December 2026 #h(1fr) #counter(page).display("1")
 ])
#set text(font: "Libertinus Serif", size: 11.2pt, fill: ink, lang: "en")
#set par(justify: true, leading: 0.49em, spacing: 0.72em)
#set heading(numbering: "1.1")
#show heading.where(level: 1): set text(size: 17pt, fill: teal)
#show heading.where(level: 2): set text(size: 12pt, fill: ink)
#show math.equation: set text(size: 11pt)
#show raw: set text(size: 8.8pt)
#let result-link(id, body: none) = context {
  let found = query(metadata).filter(m => m.value.starts-with(id + " · "))
  assert.eq(found.len(), 1, message: id)
  link(found.first().location(), if body == none { id } else { body })
}
#let results(first, last) = context {
  let rows = query(metadata)
  assert.eq(rows.len(), 107)
  set text(size: 10.9pt)
  set par(leading: 0.48em, justify: false, spacing: 0.48em)
  for m in rows.slice(first, last) {
    let parts = m.value.split(" · ")
    let loc = m.location()
    let pg = counter(page).at(loc).first()
    block(width: 100%, breakable: false, above: 8.6pt, below: 8.6pt)[
      #link(loc)[#box(width: 89pt)[#text(fill: teal, weight: "bold")[#parts.at(0)]]#parts.at(1)#h(1fr)#pg]
    ]
  }
}
#let claim(title, body) = block(breakable:false, width: 100%, inset: (left: 10pt, y: 4pt), stroke: (left: 1.4pt + teal))[
  #text(fill: teal, weight: "bold")[#metadata(title)#title.] #body
]
#let tab(cols, ..xs) = block(breakable:false, width: 100%)[
 #set text(size: 9.9pt)
 #table(columns: cols, stroke: (x: none, y: 0.35pt + rgb("#c4d1d0")), inset: 5pt,
 fill: (x,y) => if y == 0 {rgb("#e6f2f0")}, ..xs)
]
#let rnd = math.op("round")
#let nm = math.op("N")
#let sp = math.op("sp")
#let tv = math.op("TV")
#let pr = math.op("Pr")
#let gcdop = math.op("gcd")
#text(size: 10pt, fill: teal, weight: "bold", tracking: 1pt)[LAMB-E  /  LATTICE ADJOINT MASKED BÉZOUT  /  v1.1]
#v(8pt)
#text(size: 23pt, weight: "bold")[Dealerless NTRU Trapdoors \ in an Authenticated Arithmetic Hybrid]
#v(3pt)
#text(size: 14pt, fill: teal)[Exact conditional sampling and statistical simulation with abort]
#v(10pt)
#line(length: 100%, stroke: 0.7pt + teal)
#v(3pt)
*Abstract.* Can parties solve the NTRU equation jointly without revealing the short inputs? We give two dealerless generation procedures for a fixed finite Falcon-type law in degree 512. An ideal authenticated arithmetic service supplies private randomness and computes on hidden values. The parties solve a masked Bézout equation publicly and correct the answer privately, including rounding ties.

At each fixed rounding threshold we express disclosure through a residue modulo a secret Gram ideal. Convolving two half-width masks squares a pointwise error bound. With the exact public solver, the simulation error is below $2^(-140.47)$ across 64 interleaved sessions sharing 16 reservations, even if all but one party collude from the start and can abort after seeing the public key. A computer-assisted bound on three early tests sharpens this to $2^(-141.35)$.

One procedure discards a proposal on search failure. Bounded private recovery instead retains it and samples the specified law exactly conditional on delivery in one uninterrupted honest session. A separate calculation treats the modular inverse and rounding jointly. Under the stated numerical assumptions, five-test acceptance lies between 0.06401 and 0.09912 and honest delivery with recovery exceeds 0.98694. Realising the service over a network remains open.

= The question
Can parties generate a public ratio $h=g/f mod q$ and private access to a short basis satisfying $f G-g F=q$ without a dealer? For example, the threshold signing protocol of Garg et al. \[1\] permits a generic private evaluation of key generation. At the other extreme, the dedicated NTRU protocol of Hough et al. \[2\] distributes a decryption key constructed from a product of public ratios. Here the required output includes a *canonical* completion of the very pair drawn from a fixed proposal, and every failed attempt may leave a public record.

Our approach is to expose the expensive search for a Bézout relation. We sample a point in output coordinates, pull it back through an adjoint matrix and round. One coordinate determines the public information. The other lies along the kernel of the equation and hides the rounding error. The key question is whether seeing a sequence of such openings, including censored draws and incomplete releases, lets a party select a key in a way that an ideal generator cannot reproduce.

The distinction between two kinds of failure is essential. Failure of a mathematical predicate defines the desired key law. Failure of the public search on an otherwise valid input can bias that law. Recovery removes this second source of selection by retaining the same proposal.

#pagebreak()
== Main result
Write $mu$ for the distribution of the two secret polynomials in §2 conditioned on the five tests, together with their unique completion and public ratio. A *reservation* is an irrevocable permission for one proposal to enter the masked computation. The ideal service in §3 spends a reservation even if the adversary stops before delivery. On a sampled reservation it draws a fresh key from $mu$ and allows the adversary to see the ratio before deciding whether to let the parties receive it.

#claim("Main theorem · Generation with a bounded disclosure policy")[
Take $n=512$, $q=12289$, $N>=2$ parties, the strict profile of Appendix C and the exact public solver of Appendix A. Allow 64 early failures per session as in §3. The two protocols return failure or a public ratio and private handles to a basis of its NTRU lattice.

In the arithmetic hybrid, for every static coalition of at most $N-1$ parties there is a straight-line simulator. The gap for any event in the interaction, including aborted attempts, is bounded as follows. The limits are 64 interleaved sessions and 16 grants *in total*. The honest columns concern one uninterrupted session with fresh counters.
#tab((24%,23%,21%,32%),
 [Protocol],[Interaction gap],[Delivery],[Key law on delivery],
 [T2, discard],[$<2^(-141.35)$],[$>0.9859745$],[Relative error $<2^(-171)$ in either direction],
 [T2, recovery],[$<2^(-141.36)$],[$>0.9869438$],[Exactly $mu$])
Observers may keep quantum state independent of the fresh tapes and use a classical interface. Both gaps use $p_E>0.08739$ for the first three tests (Appendix AA). Without any rate estimate both are below $2^(-140.47)$ by #result-link("Theorem 36"). Delivery uses separate counters and Appendices AA and AG–AN, including the numerical assumptions of AL. Neither key-law assertion needs a rate estimate.
]

*Proof from the component results.* Section 2 identifies the lattice kernel. #result-link("Theorem 1", body:[Theorems 1])–#result-link("Theorem 2", body:[2]) give the residue formula and correction. #result-link("Theorem 3") simulates discard. By #result-link("Theorem 18") every honest good grant with recovery succeeds. #result-link("Theorem 46") uses #result-link("Theorem 43") to price both simulations. #result-link("Theorem 48") bounds discard bias. #result-link("Theorem 57") counts good proposals and #result-link("Corollary 60") applies the two counters. $square$

*What does relative error mean?* Write $nu$ for the conditional law on honest delivery. Both laws have the same support. For discard the table bounds $max(nu(k)/mu(k),mu(k)/nu(k))-1$ at every key $k$ in it. Recovery gives equality of the complete key laws, hence also of their public marginals. In either protocol a mathematical rejection consumes work and can leave public information.

*What does the simulator need?* It reproduces failures and partial releases using §3’s reservation and reveal interface. A malicious party can filter on the ratio. The ideal world permits the same choice, so the honest columns cannot describe the result of such a filter. Section 14 gives an example.

*What is private?* The public solver sees only masked inputs. Under honest recovery the probability of invoking the private completion is below $(1+2^(-31))2^(-68)$ per grant (#result-link("Corollary 50")). Appendix AE reduces the online correlations to authenticated prime-field triples, given shared authentication keys, agreed communication, irreversible controllers and serial checks. The worst-case circuit is large. We prove neither a speedup over a matched private solver nor security of a signing protocol.
#pagebreak()
#block(width:100%)[
 #set text(size: 9.92pt)
 #set par(leading: 0.385em, spacing: 0.38em)
 #outline(title: [Contents], depth: 1, indent: 0pt) <toc>
]
#pagebreak()
#text(fill: teal, size: 15pt, weight: "bold")[Notation and reading paths]
#v(4pt)
The notation below is for the protocol and its proof. The analytic appendices define their variables locally. In particular, from Appendix AA onwards $H$ can denote the set that passes four tests. In the range proof $G$ without an argument can denote a geometric mean.
#tab((22%,78%),
 [Symbol],[Meaning],
 [$n,q,R$],[Degree 512, modulus 12,289 and integer negacyclic ring. The arithmetic service uses a separate field of order $P$.],
 [$nm(a), sp(a)$],[Product of embeddings and maximum embedding magnitude. The other norms apply to coefficients.],
 [$D, E, H$],[Gram polynomial, scaled reciprocal and positive square root of the Gram norm in the correction. The scalar certificate uses $D_s,E_s$.],
 [$mu,nu$],[Full mathematical parent law and honest finite key law conditional on delivery.],
 [$p_g,p(k),p_0$],[Good proposal mass, late success at a fixed good key, and late success with uniform censored masks.],
 [$J,U$],[Exact rounding with idealised lifts, and the additional replacement by uniform censored masks, on good proposals only.],
 [$d_r,d_s,epsilon_r,epsilon_s$],[Rounding and residue errors for ring and scalar observations.],
 [$M,N$],[Session count in the security bounds and number of participating parties. Matrix symbols in §4 are local.])

#heading(level:2,numbering:none)[Which results depend on the numerical proof?]
*Security.* For any admissible solver #result-link("Theorem 36") gives a gap below $2^(-140.10)$ without a rate estimate, and below $2^(-140.47)$ for the exact solver. The sharper prices of Appendix AB use the integer and rational certificate for $p_E>0.08739$ in AA. They do not use the range analysis. Recovery is exact by Appendix K. Appendix AC bounds discard bias at a fixed good input.

*Acceptance.* Appendix AA gives the four-test interval. Appendix AG states the five-test result, reduces it to an estimate on Gaussian samples, and derives the consequences. The derivation of that estimate in Appendices AH–AN uses exact integer computations and enclosures of real integrals. In this argument the discrete law is never replaced by a continuous limit. The frozen sample in Appendices M and AO serves a separate statistical test. Neither that sample nor its random-source hypothesis enters the deterministic acceptance bounds.

*Applications.* The entropy bound concerns the specified ratio law. It implies a statistical separation from every law with a sufficiently small support. Neither that bound nor a bound on the simulation error establishes the cost of any particular computational search. Appendix I states precisely which base distributions and interfaces are needed for reductions.

#heading(level:2,numbering:none)[Where to find the proofs]
#tab((38%,62%),
 [Question],[Reading path],
 [What is the base guarantee?],[§§2–8 and Appendices A–C. Appendix F handles a different reservation policy.],
 [Where do the sharper constants enter?],[Appendices W and AB for the interaction, E and AC for the honest law. Appendix K gives recovery.],
 [Which online resources suffice?],[§§9–10, Appendix G for the original correlation model, AD–AE for serial checking with field triples.],
 [How often is a key available?],[Appendix AA for the first four tests, AG for the five-test bound and its consequences, AH–AN for its proof.],
 [What else follows about the law?],[Appendices H, J, P, Y and AG on support and entropy. Appendices D, X and Z on observable dependence.])
#pagebreak()
= What distribution should a dealer sample?
Write $n=512$, $q=12289$, $R=ZZ[X]\/(X^n+1)$ and $K=QQ[X]\/(X^n+1)$. The involution $a^*$ substitutes $X^(-1)$. Here $X^n+1$ is irreducible by Eisenstein at 2 after translating by 1. Write $nm(a)$ for the product of the complex embeddings and $sp(a)$ for their maximum absolute value. Multiplication in the coefficient basis is negacyclic convolution. Fourier inversion and Parseval give
$ norm(a)_infinity <= sp(a) <= norm(a)_1, quad sum_z abs(a(z))^2=n norm(a)_2^2, $
where $z$ runs over the complex roots. Norms of nonzero ring elements are positive integers. Modulo $q$ the polynomial splits into distinct linear factors since $2n$ divides $q-1$.

== Proposal and predicates
For magnitudes $0,...,17$ take the following weights, divided by 65,536, for *each signed integer* (count zero once).
#align(center)[
  6450, 6257, 5712, 4905, 3963, 3014, 2157, 1452, 919, \
  549, 307, 162, 81, 37, 17, 7, 3, 1.
]
Sample $f,g$ independently from the product law conditioned separately on odd coefficient sum. Each parity has mass one half by addition. Thus the first $n-1$ coefficients can be sampled independently and the last from the required parity class. The coefficient law uses 16 uniform bits by table lookup. In the parity class the denominator is 32,768. Put $D=f f^*+g g^*$ and $c(F,G)=(F f^*+G g^*)/D$. Define $mu$ as this proposal conditioned on all the following tests, augmented with the canonical completion and public key.

#tab((23%,77%),
 [Test],[Condition],
 [Invertibility],[$f$ is a unit modulo $q$.],
 [Shortness],[$norm(f)_2^2+norm(g)_2^2 <= 16822$.],
 [Orthogonal norm],[$q^2 [X^0]D^(-1) < 72107278641426 / 2^32$.],
 [Resultants],[$gcdop(nm(f),nm(g))=1$.],
 [Range],[All coefficients of the canonical $F,G$ lie in $[-127,127]$.])
Here $[X^0]$ extracts the constant coefficient in the reduced representative. Coprime resultants imply $f R+g R=R$ because $nm(f) in f R$ by the integral adjugate of multiplication, and likewise for $g$. Pick $u,v$ with $f u+g v=1$. Then $(-q v,q u)$ solves the equation. All solutions differ by $k(f,g)$, as the kernel calculation in §4 shows. This translation adds $k$ to $c$. Hence exactly one solution has every coefficient of $c$ in $[-1/2,1/2)$. This defines canonical even at a tie. The public key is $h=g/f$ modulo $q$.

The two basis rows $(g,-f),(G,-F)$ generate the kernel of $(a,b) mapsto a+b h mod q$. They lie in it by the equation and have index $q^n$ by their determinant, equal to the index of this surjective map’s kernel. This is an algebraic trapdoor statement. It provides no signing-security reduction.

*A probability on keys.* Let $T$ denote the two-polynomial proposal, $A$ the intersection of the five tests and $p_g=T(A)$. A full key $k$ records the ordered pair $(f,g)$, its canonical $(F,G)$ and $h$. Thus on the support
$ mu(k) = T(f,g)/p_g, quad mu_h(h_0) = sum_(k : h(k)=h_0) mu(k). $
Section 12 supplies an accepted witness, so division by $p_g$ is legitimate even without the quantitative estimate. The first formula never divides by the number of completions. The second sums the weights of *all* inputs above a ratio. The bound on their number in Appendix H uses an inequality for the mean modulus of a ring element. It requires no algorithm for finding a preimage of a given ratio.

#pagebreak()
= The experiment and the generator
== Private computation and scheduling
There are $N>=2$ participants. Any fixed proper subset may be malicious. The ideal arithmetic service stores secret handles in isolated session namespaces, supplies independent secret randomness and evaluates the specified commands correctly. The common program fixes every command and its inputs. Corrupt parties can stop a session, observe public outputs and schedule permitted messages. They cannot replace inputs, query private handles, fork a session, or observe secret-dependent timing. An opening is visible to the adversary before delivery. A stop erases undelivered handles. Work on delivered handles uses the same service in both experiments. Observers may keep quantum state independent of the fresh tapes and use a classical interface.

One enrolment admits at most 64 sessions. A session ends after 64 early failures, an abort, a refused reservation or success. Every candidate passing the early tests needs a distinct atomic durable reservation before its first late test. There are 16 in total, including failures and aborts. A refusal ends that session. Delivery, stopping and counter updates are irrevocable. One pending candidate per session suffices. Concurrent sessions share only the counters and public parameters.

*Ideal generation.* The simulator describes early failures, requests either a failed or a sampled reservation, and can stop at the same public boundaries. A granted reservation is consumed immediately. On a sampled reservation the functionality draws an independent key from $mu$ in private. Only at reveal is $h$ released to the adversary. It may stop or allow delivery of $h$ and private access to the matching key. Failed reservations allow another attempt. A sampled reservation bars *every* later reservation in that session. On reaching the failure limit without a sample, a session reports honest exhaustion with no further grant. Delivery ends the session and leaves the enrolment open. A joint start under a fresh name is required to open another session. All honest parties agree on these outcomes. No fairness is promised.

== One attempt
+ Draw $f$. At each root of $X^n+1$ modulo $q$, let $s$ be its integer evaluation using least nonnegative representatives of the powers. Draw $r$ uniformly from $1,...,q-1$ and $m$ uniformly below $2^175$. Open $y=r s+q m$. Reject if any residue is zero. Otherwise sample $g$. Open only the shortness and orthogonal-norm bits in order, stopping on failure. These are the early tests.
+ Compute the reciprocal of §5 and reserve. Use §4’s ring masks until a public pair passes §6. Stop this attempt on a ninth rejection or after 16 kept masks without a pair. Compute and correct the completion privately. Open the range test. On success run §7’s scalar certificate. Failure at either step spends the reservation.
+ For each root let $t$ evaluate $g$ as above. Open $z=(y^(-1) mod q) r t+q m'$ with fresh $m'$ uniform below $2^188$ and the inverse represented in $[1,q-1]$. Interpolate the residues to get $h$. Keep $f,g,F,G$ secret. The inverse cancels the same blinder used before, so the residue is precisely $g/f$.

All threshold coins and the accept bits of fresh blinder rejection sampling are visible. No quotient sign, correction flag or secret-dependent count inside an arithmetic command is revealed. In the strict profile use the parity table and stop the blinder trials at 1,024 per attempt as in Appendix C. A shortage costs one early failure before any root is opened. The reference controller interleaves sessions at attempt boundaries. The proof also permits interruptions within messages.



*Recovery in brief.* The rules above specify T2 with discard. In the recovery variant, a grant first triggers the scalar certificate, with a private binary gcd if unresolved. Only a coprime pair goes to the ring search. A second cap ensures a private completion if the public search does not finish. Both routes give the same canonical pair before the range bit is opened. Appendix K gives the exact order, caps and fallback tests. A late failure still consumes the grant.
#pagebreak()
== A public trace and its stopping rules
The table gives the discard order. Recovery moves S11 ahead of S5 and replaces the caps and fallback rules as specified in Appendix K. A stage label identifies a computation in the evaluator. All polynomial coefficients in a private computation remain behind handles except for the specified disclosures. Timing inside a command is excluded. The counter state and the position of any interruption are public.

#tab((18%,41%,41%),
 [Stage],[Public information],[Effect on the session],
 [S1–S2],[Blinder acceptance pattern and masked evaluations of $f$. Their residues determine invertibility.],[A nonunit costs one early failure. Draw $g$ only after success.],
 [S3–S4],[Two predicate bits, stopping at the first failure. No reciprocal is opened.],[A failed test costs one early failure. Otherwise request a grant.],
 [Reservation],[Agreement on the grant or refusal and the global slot number.],[Refusal ends the session. A grant is spent immediately.],
 [S5–S6],[Thresholds, keep bits, kept combinations and the public solver’s trace.],[Stop at the first verified pair. If either cap ends the search, discard the attempt.],
 [S7–S8x],[No opening, including at a tie.],[Form the solution, reduce three times, then correct every coefficient.],
 [S9],[A single range bit.],[Discard on failure.],
 [S11],[Thresholds, keep bits and kept integers. Their gcd is public.],[Discard if seven rejections occur first, or if six kept values have gcd other than one.],
 [S12],[Lifted ratios in a fixed public order. A prefix may be released before an interruption.],[Complete all releases and deliver, or abort. Erase any undelivered handles.])

A discarded attempt after a grant starts afresh in the same session. It does not spend an early failure. Neither kind of failure resets a counter. An adversarial abort ends the session whatever the stage. For example, a session can lose its first grant on a failed certificate and its second on an abort after one ratio coordinate. Two slots have then been spent even though no key was delivered. Every later session in that enrolment shares the fourteen remaining slots, assuming no other grants.

One can instead impose a cap of *64 total starts* per session, counting even late failures. A 64th unsuccessful attempt then produces honest exhaustion, barring any abort or refusal. This is a common stopping rule on prefixes of the first protocol. All upper bounds below hold for either convention. The distinction between the discarded computation and its recorded history is essential. The simulator must reproduce the failed certificate and partial release as well as any earlier openings. An ideal grant’s private type, failed or sampled, never appears as a message at reservation time.


#pagebreak()
== Interfaces of the two experiments
We give the transition rules used in §8. Fix the variant and the counter convention before the first start. A name identifies one session of this enrolment. Public state consists of used names, the grant count $j$, and for each name its stage, counters, released record, cursor and terminal status. Initially there are no names and $j=0$. Secret state, including unreleased buffer entries, is local to a name. There are no party-supplied arithmetic inputs. The external observer sees the public state and the deliveries to its coalition. The observer never sees the simulator’s private channel to the ideal generator.

*Common controller.* A joint #smallcaps[Start] creates a fresh name with zeroed counters only if fewer than 64 have been used. Starting an attempt increments its start count. Only one can be live per name. At each boundary the scheduler may advance one live name, leave it pending or stop it. An advance performs just the next enabled transition. An opening fixes an ordered buffer and releases only the requested next prefix, recording the new cursor. No dependent step for this name is enabled until the buffer is drained. Public decisions and counter changes are atomic. An interrupted run can be observed at any prefix. Stopping terminates that name, erases its undelivered state and preserves its public record. A terminal name cannot be resumed. An out-of-order request has no effect.

*Arithmetic experiment.* On a fresh attempt the arithmetic service draws private independent tapes. The enabled steps and the openings are those of §§3.2–3.3, with Appendix C’s sampler. The public program fixes the command lengths, branch order and deterministic solver. For recovery substitute the list in Appendix K. In particular, reserve before any late test. Run S11 first with its new caps, opened divisibility bits and final coprimality bit when needed. A pass enables S5–S6 and, on exhaustion, private completion. S9 then controls access to S12. No command exports a share. In either order the next early failure increments just the early count. A late failure has already spent its grant. Restart after a failure unless the selected limit requires exhaustion.

*Ideal generator.* The simulator supplies the public record in order, including failed traces (§8). The generator sees no proposals. An early pass enables one reservation request per attempt.
#tab((23%,77%),
 [Request],[Transition],
 [Early failure],[Close this attempt before a grant. Apply the same counter update and exhaustion rule.],
 [Reserve$(d)$],[If $j=16$, publish refusal and terminate. Otherwise publish grant $j+1$, increment $j$ and store the private tag $d$. For a sample, draw a private key $K$ independently from $mu$. For a failure, store no key.],
 [Late failure],[Enabled only for a failed grant. Close it without refund and apply the restart rule.],
 [Reveal],[Enabled once for a sampled grant. Give only $h(K)$ to the simulator, which forms the S12 buffer. This name can never retry after a sample.],
 [Deliver],[After reveal and full release, publish $h(K)$ and jointly issue matching private handles. Terminate the name.])

The tag is never public. A stop is possible even after the final opening and before delivery. In particular a sample can be lost without a reveal. Successful handles persist for identical subsequent uses in both experiments. The simulator of §8 chooses the tag *before* learning any key and forwards decisions as they occur. The arithmetic service never receives the tag. Thus the scheduling powers in §8 include selection on a released ratio and exclude queries to any unreleased coordinate.

= What a masked combination reveals
Put $I(W)=[-W,W) ∩ ZZ$, $W_1=2^26$, $W_2=2^104$, $b=4151$, $beta=norm(f)_1+norm(g)_1$ and $d=norm(D)_1$. Shortness gives $beta<=sqrt(2n dot 16822)<b$ and $d<= n dot 16822$. Define
$ L=mat(f,g;-g^*,f^*), quad M=L^(-1)=D^(-1) mat(f^*,-g;g^*,f). $
Draw $w_1$ uniformly from $I(W_1)^n$. Independently draw $u_2,v_2$ uniformly from $I(W_2/2)^n$ and set $w_2=u_2+v_2$. This is the *tent kernel* of the T2 protocol. Each coefficient has mass $(W_2-abs(j+1))/W_2^2$ at $-W_2<=j<=W_2-2$. The old outer bound holds. The sum is never reduced modulo $W_2$.

In the exact experiment put $x=(r,lambda)=floor(M w+tau)$ coefficientwise and $(gamma,omega)=L x$. Thresholds are fresh independent uniform grid entries $j/2^187$, $0<=j<2^187$. Release $[gamma in C]$ for $C=I(W_1-b)^n$, then $gamma$ only on a keep. The censored uniform comparison draws uniformly from $I(W_1)^n$ and releases the same predicate and value on a keep.

#claim("Theorem 1 · A residue formula at fixed thresholds")[Let $f R+g R=R$ and assume the shortness test of §2. Allow any law of $w_2$ independent of $w_1$ and fix any $tau in [0,1)^(2n)$ independently of the draws. Write $G_D=R/D R$, $V=abs(G_D)=nm(D)$ and $p_2 (j)=pr[w_2 mod D R=j]$. Choose $f u+g v=1$ and set $phi=f^* v-g^* u mod D R$. For every $c in C$,
$ (2W_1)^n pr[gamma=c ∣ tau]=sum_(e in cal(E)_tau) p_2 (e_2+phi c), $
$ cal(E)_tau=ZZ^(2n) ∩ L([0,1)^(2n)-tau), quad abs(cal(E)_tau)=V. $
The same holds for positive coprime integers in dimension one with trivial involution and any first margin $b>=beta$.]

*Proof.* Under the embeddings the determinant of $L$ is the product of the $D(z)$. Multiplication by $D$ has the same determinant. In particular the half-open cell contains one integer representative per class modulo $L ZZ^(2n)$, even on its boundary. Explicitly, each integer $w$ has the unique decomposition $w=L x+e$ obtained by taking the displayed floor. Thus there are $V$ offsets. Every offset satisfies $norm(e_1)_infinity < beta$ since the input to $L$ has all coefficients strictly between $-1$ and $1$.

== From offsets to an observation
If $f r+g lambda=0$, put $k=u lambda-v r$. Then $(r,lambda)=k(-g,f)$. All solutions above $c$ are therefore $c(u,v)+k(-g,f)$, with second image coordinate $phi c+D k$. This also proves that $phi$ is independent of the chosen solution modulo $D R$.

For a given $e$ the necessary and sufficient conditions on the draw are
$ w_1=c+e_1, quad w_2 in e_2+phi c+D R. $
The first point is in the first box by the integral margin, including at its negative endpoint. The events for distinct offsets are disjoint by uniqueness of the floor. Independence and summation prove the formula. The scalar proof uses the same two rows over $ZZ$. $square$

If $abs(V p_2 (j)-1)<=epsilon$ throughout the quotient, the theorem gives the same relative bound at each kept value. These are *unconditional* point masses at the fixed threshold, before conditioning on keep. Put $pi=(1-b/W_1)^n$. The sum of absolute discrepancies over the kept points is at most $pi epsilon$. The single rejection symbol contributes at most as much. Thus the total variation of the observation is at most $pi epsilon$, and the relative error of a rejection is at most $pi epsilon/(1-pi)$. No distributional bound on a non-generating pair is required.

== Why two halves suffice
For independent inputs with quotient laws $p,p'$ write $z=V p-1$ and $z'=V p'-1$. Their sums over the group vanish. Expanding convolution cancels all linear terms, giving
$ V(p ast p')(j)-1=1/V sum_(t in G_D) z(t) z'(j-t). $
For identical laws the absolute value is at most $sum_t z(t)^2/V$ by Cauchy–Schwarz, hence at most $norm(z)_infinity^2$. It is immaterial where the two intervals start. The construction requires fresh independent halves for each observation.

For one ring half, count the points of any coset of $D R$ in the half-open cube of side $W_2$. Tile about those coset points by translates of $D[-1/2,1/2)^n$. Every tile has volume $V$ and maximum-norm radius at most $d/2$, by the absolute row sum of negacyclic multiplication. The selected tiles cover the concentric cube of side $W_2-d$ up to its boundary and fit inside the cube of side $W_2+d$. Comparing volumes yields
$ (1-d/W_2)^n <= V p(j) <= (1+d/W_2)^n. $

== Uniformity over all admissible proposals
The conjugate pairs improve the row sum bound. Put $h_0=n/2$, $s_0=norm(f)_2^2+norm(g)_2^2$. The nonnegative values of $D$ in one half of the embeddings sum to $h_0 s_0$. Squaring and using Parseval gives $norm(D)_2^2<=h_0 s_0^2$. Since $D_0=s_0$ and $D_(h_0)=0$, Cauchy–Schwarz on the remaining $2(h_0-1)$ entries gives
$ d<=(1+(h_0-1)sqrt(2))s_0 <6083256. $
The lower-side discrepancy is no larger than the upper one by the binomial expansion. Hence the tent kernel satisfies Theorem 1 with
$ epsilon_r=((1+6083256/2^104)^512-1)^2 < 2^(-144.927). $
This argument applies to every generating pair of the indicated size. There is no exceptional content class to remove from the proposal distribution.

#tab((29%,33%,38%),
 [Input to the mask],[Random words per coefficient],[Role of the width],
 [First coordinate],[One 27-bit word, centred],[Contains the first coordinate for every admissible offset.],
 [Second coordinate],[Two 104-bit words, added before shifting by $2^104$],[Each is uniform on $2^104$ consecutive integers. The sum has the squared residue error.],
 [Rounding],[One public 187-bit word per coordinate of the two rows],[The residue proof holds for each choice. Finite rounding also uses randomness of the grid.])

*Why the kernel is the relevant direction.* If one samples the multipliers first, the probability of a public value depends on how its entire solution set intersects the sampling region. Here the uniform first coordinate removes the first constraint separately for each rounding offset. It is enough to make the other coordinate smooth modulo a single ideal. The proof does not require the second offsets to be equidistributed. In the scalar case they can be concentrated on a very short arc, as Appendix D shows.

The identities in this section concern exact rounding. Section 5 bounds the error of implementing it. A later public choice of pairs can be arbitrary within the stated solver rule because the proof in §8 replaces the entire observations on which it acts.

= Exact predicates and finite masks
== Descent and the reciprocal
Set $B_0=D,A_0=1$. At each level split $B=B_e (Y)+X B_o (Y)$ with $Y=X^2$, and similarly for $A$. Replace the pair by
$ B'=B_e^2-Y B_o^2, quad A'=A_e B_e-Y A_o B_o $
in half the degree. The first is $B(X) B(-X)$, the second is the even part of $A(X)B(-X)$. Their ratio averages $A/B$ over the two square roots. After nine levels $B_9=nm(D)>0$ and $A_9/B_9$ averages $1/D$ over all embeddings, extracting exactly its constant coefficient. The orthogonal test therefore compares $q^2 2^32 A_9$ and $72107278641426 B_9$ over integers.

For an embedding write $D_z=D(z)$. Conjugate pairs coincide, so $D_z<=S=256 dot 16822$ by Parseval. The orthogonal test gives $sum 1/D_z<C=256 dot 72107278641426/(q^2 2^32)$ over one root of each pair. By Cauchy–Schwarz the other 255 contribute at least $255^2/S$ to this reciprocal sum and at least $255^2/C$ to the direct sum. Thus
$ 1/D_z < C-255^2/S < 1/70, quad D_z < S-255^2/C < 2^21. $
Some intermediate bounds below use the weaker lower bound 35.1. Put $p=187$. From $E_0=2^(p-23)$ take 27 steps
$ E_(j+1)=E_j+floor(E_j (2^p-D E_j)/2^p). $
For $e_j=1-D E_j/2^p$, the floor residual has spectral norm at most $n$, so $sp(e_(j+1))<=sp(e_j)^2+n S 2^(-p)$. To verify the constants using integer arithmetic start at $u_0=1-70/2^23$ and iterate $u_(j+1)=2^(-256) ceil(2^256 (u_j^2+n S 2^(-p)))$. All 27 upper bounds are below one. For $j>=23$ they are below $2^(-99)$ and for $j>=24$ at most $2^(-154)$. This finite recurrence is also checked in the accompanying certificate. Write $E=E_27$ and $e=e_27$.

== Coupling finite rounding to the exact experiment
Compute $Y=D M w$ without division. Set $x_1=floor(E Y / 2^p)$ and use
$ x=x_1+floor(E(Y-D x_1)/2^p+tau). $
Because $x_1$ is integral, this is $floor(M w+xi+tau)$ with $xi=-e(M w-x_1)$. Each component of $M w$ has spectral norm at most $n W_2 sqrt(2/35.1)<2^111$ by Cauchy–Schwarz in each embedding. Thus $norm(M w-x_1)_infinity <=1+2^(-43)$. The last Newton floor has coefficient error of Euclidean norm at most $sqrt(n)$. Its image under multiplication by $D/2^p$ has Euclidean norm at most $sqrt(n)2^(-166)$ by Parseval. The remaining residual $e_26^2$ has spectral norm at most $2^(-308)$. Use $norm(e)_1<=sqrt(n) norm(e)_2$ and convolution to get
$ norm(xi)_infinity <= n (2^(-308)+2^(-166))(1+2^(-43))=:eta. $

For a real $v$ and integer $T>0$, summing $floor(v+j/T)$ over $0<=j<T$ gives $floor(T v)$ by counting the carries of the fractional part. Two arguments at distance $a<1$ therefore round differently on at most $T a+1$ grid points by monotonicity. A union bound couples the entire rounded vector, public thresholds included, with failure probability
$ d_r=2 n(eta+2^(-187)). $
This comparison precedes conditioning on success. Even outside the coupling, $norm(L x-w)_infinity < beta(1+eta)<b+1$, so the actual kernel coordinate is bounded by $W_2+b$.



= A short solution with exact rounding
Inspect pairs in order of arrival, breaking ties by the earlier index. For a pair of kept openings with coprime norms, find public $x,y$ with $x gamma_i+y gamma_j=1$. Verify the identity in $R$ and require $norm(x)_1+norm(y)_1<=2^48$. Failure simply advances the public search. Any fixed public procedure with those checks works. For instance obtain a solution by extended gcd on the norms and the two integral adjugates. Reduce its size by subtracting multiples of $(gamma_j,-gamma_i)$ using nearest-integer projection. A bounded public routine can skip pairs on exceptions. We specify the deterministic fallback in Appendix A. The T2 port uses this exact routine for every eligible pair. Its refusals, including any size failure, are public.

Put $u=x r_i+y r_j$, $v=x lambda_i+y lambda_j$. Then $f u+g v=1$. Initialise $(F,G)=(-q v,q u)$. Each update subtracts $k(f,g)$ and preserves the equation. Write $U=F f^*+G g^*$, $c=U/D$, and $rnd(a)=floor(a+1/2)$ coefficientwise, with $rnd$ denoting nearest rounding towards the larger integer at ties.

== Three approximate updates
First use $k=rnd(E floor(U/2^64)/2^(p-64))$. Recompute $U$ and use $k=rnd(E U/2^p)$ twice more. For the initial quotient,
$ c_0=-q(x omega_i+y omega_j)/D, quad sp(c_0)<=q n 2^48 (W_2+b)/35.1<2^170. $
The first floor drops a polynomial $l$ with coefficients in $[0,2^64)$ before scaling. Thus $c_1=e c_0+(1-e)l/D-r_1$, where all rounding offsets $r_i$ have coefficient magnitude at most $1/2$. Subsequently $c_i=e c_(i-1)-r_i$. Consequently
$ sp(c_1)<2^69, quad sp(c_2)<257, quad norm(c_3)_infinity<=1/2+257 dot 2^(-154). $
For the first inequality use $2^16+1.01 n 2^64 /35.1+n/2$. These bounds hold on every accepted public pair, irrespective of how often the public algorithm succeeds.

== Removing the duplicate conjugate factor
#claim("Theorem 2 · Exact correction")[Suppose $f R+g R=R$, both norm tests of §2 pass, $f G-g F=q$ in $R$ and $norm(c)_infinity < 3/2$. With the reciprocal of §5 the private correction below returns the unique canonical solution. It needs neither a public guard nor a full norm denominator.]

*Proof.* View $B_j$ in $R$ by substituting $X^(2^j)$ for its variable. Write $B_j^-$ for substitution of $-X^(2^j)$. Then $B_j B_j^-=B_(j+1)$. At level eight the subfield is $QQ(i)$. The polynomial $B_8$ is fixed by conjugation since its factors are real at every embedding. Explicitly the 256 roots mapping to $i$ are conjugate to the 256 mapping to $-i$, with equal products. Hence $B_8=H$ is a positive integer and $B_9=H^2$. Set
$ a=U product_(j=0)^7 B_j^-=H c, quad s_i=[(E U)_i<0]. $
The sign may be wrong near zero. But $norm(E U/2^p-c)_infinity <=2^(-154) sp(c)<768 dot 2^(-154)$, so it is correct whenever $abs(c_i)>=1/2$.

== One boundary per coefficient
Set
$ X_i=2a_i+(2s_i-1)H, quad k_i=1-s_i-[X_i<0]. $
If $s_i=0$, this gives $[c_i>=1/2]$. If $s_i=1$, it gives $-[c_i< -1/2]$. Either gives zero inside the open central interval. At $-1/2$ it gives zero and at $+1/2$ it gives one. These are exactly $floor(c_i+1/2)$ throughout the stated domain. Subtracting $k(f,g)$ proves the theorem. $square$

The test sign is computed privately on the numerator *after* the three passes. The approximation above gives $norm(E U)_infinity<2^188$ when $norm(c)_infinity<3/2$, within the 213-bit comparison used in the evaluator. All paths execute the same circuit. In particular an observer learns neither which boundary was tested nor how often the approximate reduction required correction.

== A circuit without the full adjugate
Use radix $B=2^128$ with nonnegative low digits and signed top. The tail $P_j=product_(i=j)^7 B_i^-$ is built from $P_7=B_7^-$ down to $P_3$. A level-$j$ output lives in degree $512/2^j$. Lift the preceding tail by inserting zeros in odd positions before multiplying. The first tail uses the signed digits obtained by negating odd coefficients, without carries.

For a root $z$, the factors of $P_j (z)$ are the values $D(w)$ for $w^256=z^256$ excluding those with $w^(2^j)=z^(2^j)$. Indeed the disjoint classes are distinguished by the first level where the powers agree. No class contains conjugate partners, since conjugation exchanges the two level-eight roots. Their sum is at most $S$. The arithmetic–geometric mean inequality bounds every coefficient by $(S/t)^t$ for $t=256-2^j$. In particular $H<=16822^256 < 2^3594$.
#tab((1fr,1fr,1fr,1fr,1fr,1fr),
 [Level $j$],[Degree],[$t$],[Bits],[Input limbs],[Output],
 [6],[8],[192],[2775],[9 × 17],[22],
 [5],[16],[224],[3188],[5 × 22],[25],
 [4],[32],[240],[3392],[3 × 25],[27],
 [3],[64],[248],[3493],[2 × 27],[28])
The bit entries certify $S^t < 2^("bits") t^t$. Each digit convolution position has at most 128 terms, each of magnitude at most $B^2$. Including the incoming carry its absolute value is below $2^264$. Propagate by signed floor division by $B$. Fold unused positions linearly into the final digit using the total magnitude bound.

Form $V=U B_0^- B_1^- B_2^-=c B_3$ directly in the field. Each partial product is $c B_j$ for $j<=3$. At each embedding $abs(B_3)<= (S/8)^8 < 2^153$ by the same distinct-pair argument, and earlier levels satisfy the weaker common bound as well. Hence $sp(V)<768 dot 2^153$. Multiply $V$ by the 28 lifted digit polynomials of $P_3$. The result is a signed, unnormalised representation of $a$. The next page gives the precise carry and cost analysis.



== Fusing the carry with the comparison
For each coefficient double these 28 positions, append a zero, then add $(2s_i-1)$ times each of the 29 base-$B$ digits of $H$. Since $H$ is a positive scalar below $2^3594$, any higher digits in the stored tower are zero. If the incoming carry has magnitude at most $2^173$, the next position including this carry has magnitude bounded by
$ 2 n dot 768 dot 2^153 B+B+2^173 < 2^301. $
Floor division by $B$ therefore preserves the carry invariant even for negative inputs. Start at carry zero and propagate only 27 times. If the remaining positions are $v_27,v_28$ and the last carry is $l$, then
$ v_27+B v_28+l=floor(X_i/B^27). $
This follows inductively from Euclidean division with remainder in $[0,B)$. The right side is negative exactly when $X_i$ is negative. Its magnitude is below $2^141$ since $abs(X_i)<4H$ and $B^27=2^3456$. The left side can be formed modulo the field before interpreting it as a centred integer. Only the result requires the bound. No comparison depends on a wrapped intermediate.

== Counting products and conversions
A degree-$m$ product of polynomials with $l,r$ limbs takes $m(l+r-1)$ field multiplications. Evaluate the digit variable at $l+r-1$ distinct field points, perform negacyclic multiplication by the length-$m$ twisted Fourier transform and interpolate. The field below has all required roots and more than enough points. The transforms are linear and local in the model. Normalising to $d$ limbs takes $m(d-1)$ exact truncations. In the main product a high digit can be signed. Evaluation and interpolation are over the field and require no signed interpretation until extraction of the bounded positions.
#tab((1fr,23%,23%,17%),
 [Operation],[Products],[Truncations],[Signs],
 [Four tail levels],[3,272],[3,112],[0],
 [Three low factors],[1,536],[0],[0],
 [Final product],[14,336],[0],[0],
 [Boundary selection],[512],[0],[512],
 [Signed denominator and carry],[14,848],[13,824],[512],
 [Subtract $k(f,g)$],[1,024],[0],[0],
 [*Total*],[*35,528*],[*16,936*],[*1,024*])
The last two columns sum to 17,960 derived calls. The earlier circuit used the product down from $B_8^-$, normalised both the adjugate and its product with $U$, and compared against both boundaries with 57 limbs. Its corresponding counts were 87,196 products, 142,452 truncations and 1,024 signs. The replacement is pointwise identical on the full input domain of Theorem 2. It consumes no public randomness and adds no public opening. Under the ideal interface the two programs therefore have identical key and specified leakage laws, apart from the publicly fixed command schedule.


= Testing the two resultants
The public Bézout identity certifies that $f,g$ generate the unit ideal. This alone does not enforce coprime integer norms. Distinct prime ideals above one rational prime can divide the two inputs separately. For example in $ZZ[i]$ the inputs $2+i,2-i$ generate the unit ideal but both have norm five. We enforce the stronger predicate defining $mu$.

Compute $a=nm(f), b'=nm(g)$ privately by the same norm descent. They are positive by parity and irreducibility and each is at most $16822^256<2^3594$ by Parseval and arithmetic–geometric mean. Write $D_s=a^2+(b')^2$, choose the secret $s$ with $2^7188<=2^s D_s<2^7189$, and write $D'=2^s D_s$. Obtain $2^s$ by decomposing $D_s$ into bits and selecting its highest one by prefix OR. No index is released.

*Sampling.* Use §4 over the integers with $a,b'$, first half-width $2^3600$ and margin $2^3595 > a+b'$. Write $H_s=2^(7262-s)$. The kernel is the sum of two independent uniforms on $I(H_s/2)$. To obtain it at the secret scale, take fresh independent $U_s,V_s$ uniform below $2^7262$ and compute
$ 2^s w_2=(2^s U_s mod 2^7262)+(2^s V_s mod 2^7262)-2^7262. $
Each residue divided by $2^s$ is uniform below $H_s$ since $0<=s<=7187$. The reductions precede addition. Compute $2^s Y$ as in §5. Reveal only thresholds, keep bits and kept combinations. Require six keeps before a seventh rejection, then require their gcd to equal one.

*Soundness and law.* Every opening belongs to $a ZZ+b' ZZ$ even with finite rounding, so acceptance implies coprimality. On coprime inputs use Theorem 1 with $phi=a (b')^(-1) mod D_s$. Write $H_s/D_s=Q+lambda_0$ with integer part $Q>=2^73$. Each half has $Q$ or $Q+1$ points per residue. The larger count occurs on a fraction $lambda_0$ of the residues. The mean squared relative error and hence the bound for the sum are
$ lambda_0 (1-lambda_0)/(Q+lambda_0)^2 <= 2^(-148)=:epsilon_s. $
The uniform comparison keeps with probability $31/32$. Thus the full exact observation costs at most $(31/32)epsilon_s$ in variation.

*Finite computation.* Use $p_s=3819$, $J=7189+p_s=11008$. From $E_s=2^(p_s)$ iterate $E_s arrow.r E_s+floor(E_s (2^J-D'E_s)/2^J)$ twelve times. The residual $1-D'E_s/2^J$ starts in $[0,1/2]$, stays nonnegative and is at most its preceding square plus $2^(-3819)$. Iteration gives at most $3 dot 2^(-3819)$ (round the upper recurrence upward to multiples of $2^(-3900)$ at each step).

Keep 192 fractional bits by flooring $E_s 2^s Y/2^(J-192)$, divide by $2^192$ and round with independent public thresholds on that grid. Each exact quotient has magnitude at most $2^3600+2^74 max(a,b')<2^3669$. The first term uses $a,b'<=D_s$, the second $2^(7262-s)<=2^74 D_s$. Thus the two-coordinate grid argument of §5 gives coupling failure at most
$ d_s=2(3 dot 2^(-150)+2 dot 2^(-192)). $



= Joint security across stopped sessions
A *good proposal* means one satisfying all five tests in §2, whether or not the public search and certificate would succeed. This is a mathematical classification. The parties never open it. A proposal outside this set cannot deliver a key. The early tests are exact, the certificate is perfectly sound, and any pair reaching the range test has been corrected to its canonical representative. This observation lets us leave every bad proposal unchanged in the simulation.

#claim("Theorem 3 · Simulation of the entire stopped interaction")[In the arithmetic hybrid of §3, for any static malicious coalition of up to $N-1$ parties there is a straight-line simulator such that for every observer and final event $W$,
$ abs(pr_"hyb" (W)-pr_"ideal" (W)) <= epsilon_"int" < 2^(-133.80). $
With the exact public solver the bound improves to $2^(-135.79)$. This includes all 64 sessions and 16 grants, aborted attempts, partial releases, delivery decisions and subsequent identical permitted uses of the delivered keys. The observer may have quantum state independent of the fresh classical randomness, with a classical interface throughout. The theorem gives no security guarantee for the subsequent operations themselves.]

== First comparison · couple before selection
*Proof.* Imagine independent proposal pairs drawn in advance, including unused $g$ values. Let $A=64 dot 65+16=4176$. There are at most $64 dot 64$ early failures, 16 granted reservations, and at most one additional attempt per session stopped or refused before reserving. Thus at most $A$ starts and at most 80 candidates computing the reciprocal. In particular a scheduler that stops after seeing the last early bit cannot force an unbounded number of reciprocals.

Modify good proposals only. Replace their ring and scalar roundings by the exact experiments and replace the integer lifts at the two root openings by standard representatives plus $q$ times fresh masks of the same lengths. Leave residues unchanged. For each root of a good proposal the first residue is independent uniform nonzero since $s$ in §3 is nonzero modulo $q$. The sequence of accept bits in rejection sampling is independent of the accepted values by conditioning on each success pattern. The second residue is precisely the public key at that root.

Write $L_0=2935(q-1)$. On a good proposal both evaluations have magnitude at most $L_0$ since $sqrt(n dot 16822)<2935$. An integer $d$ replaced by its least residue shifts the progression of possible masked values by $floor(d/q)$ steps. Uniform intervals of length $T$ shifted by $j$ have variation distance $min(1,abs(j)/T)$ by their overlap. At the first opening $abs(floor(r s/q))<=L_0$, including negative shifts. At the second, the extra factor is at most $q-1$, giving at most $q L_0$. Couple the lifts conditional on their residues, retaining the same blinder. Fresh masks permit this sequentially.

Each reservation uses at most 24 ring and 12 scalar draws, including a terminal rejection. A stop within a draw is covered by coupling the complete draw before applying the stopping rule. Only good proposals pay a lift charge. Such a proposal reaching its first lift must proceed to a grant or consume one terminal stop or refusal, since all its early tests pass. Hence at most 80 good first vectors need coupling, including interrupted ones. All bad proposals keep their original lifts. The union bound along identical prefixes gives a distance to the modified process $J$ of at most
$ delta=16(24 d_r+12 d_s)+n L_0 (80/2^175+16q/2^188). $
No division by the probability of acceptance, or of an adversary’s selection event, occurs.


== Second comparison · replace a complete observation
Starting from $J$, on good proposals replace each exact ring observation by an independent uniform point of $I(W_1)^n$ censored outside $C$. This means emitting a rejection symbol there and otherwise the kept point. Replace scalar observations analogously. Sample the public thresholds independently as before. Follow the public search, limits and gcd test exactly. On a good proposal any successful public search produces the same canonical completion. Therefore it suffices to emit the passing range bit and use the proposal’s canonical key if delivery is reached. No private mask values need to be constructed. Call the resulting experiment $U$.

*Stopping lemma.* Suppose two classical services start in the same state. At a common history, including the semantic private state, they jointly generate the next private update and the next disclosure, of conditional variation at most $a(h)$. A disclosure can be a whole vector buffered for release. Pauses, partial release and other actions on this buffer are identical operations given its contents. The variation of the interaction is at most
$ bb(E)_U sum_("reached " h) a(h), $
where $U$ denotes the reference service. Indeed couple the next draws maximally while the histories agree. The probability of the first disagreement at a history is at most the common prefix mass times the local error. That mass is at most the reference prefix mass. Summation proves the claim. The statement allows the bound to depend on hidden proposals. For indistinguishable private representations it suffices to retain the state that determines all later interface laws.

Here this last condition needs proof. Keep the proposals, current counters, all public data, blinders needed for the last lift, retained public mask values and the delivered keys. A good proposal needs no private mask data in this state. Pair selection, public traces, stopping and the certificate gcd use only the observations. For either choice of private multipliers yielding a verified pair the private path has fixed command lengths, the range bit is one and the key is the same by Theorem 2. A failed search erases its private data. A scalar multiplier is never used again. A partially released observation can be generated privately at once since no later choice changes how it is computed. Bad proposals keep their complete actual state in both worlds.

In particular a threshold vector, keep bit and potential kept value form *one* observation. Its two fresh halves have no separate disclosures. Conditional on any past, §4 and §7 bound its exact distance by $epsilon_r$ or $epsilon_s$, even at fixed thresholds. Hence
$ tv(J,U)<=16(24 epsilon_r+12 epsilon_s). $
Finite rounding uses the joint threshold law before release. Its error bound need not hold after conditioning on a selected threshold.

== Why the new experiment is ideal
The simulator draws a dummy proposal per attempt and classifies it privately. This is feasible without a conditional sampler. Compute the two resultants and use integer extended gcd and adjugates for an exact solution when coprime, then reduce with the rational inverse of $D$ and apply the range test. The computations have polynomial bit size by the determinant bounds. The dummy proposal is independent of past sessions.

On a bad dummy run the actual attempt, which cannot succeed. If it needs a reservation, request a failed one and emit the genuine late trace on a grant. On a good dummy use $U$’s public experiment. Its pre-reveal tape is independent of the value of the good dummy. The range bit, if reached, is one and the scalar observations have their independent comparison law. Before requesting a grant, precompute the local continuation under uninterrupted service. Request a sample exactly if it reaches S12. Otherwise request a failed grant and use that same tape. No rejection sampling of traces is needed. Refusal discards the tape. On a grant release it incrementally and forward any stop, even before a prospective success. Precomputation is invisible because the adversary supplies no arithmetic inputs.

== Delivery and quantum observers
Conditional on a good dummy, its value has law $mu$. Since the public tape before reveal is independent of this value, an independent ideal key may replace it on a sampled reservation. At reveal the simulator uses the ideal $h$ for the fresh lifts. The same key stays behind the delivered handles. Replacement holds jointly by independence of the dummy streams and isolation of the sessions, including sessions whose release was prevented. It does not condition on which key the adversary ultimately retains. This proves equality of the simulated ideal view with $U$.

For a quantum observer, maintain a classical history and its subnormalised positive observer state. On identical histories the next observer instrument, including any private quantum channel between messages, is common. Couple only classical service choices. Send the common mass of each outcome through this instrument, retaining identical subnormalised states on the common part. The unmatched trace at a service transition is at most its local variation times the trace still matched there. It never increases under later instruments when their outcomes are retained. Induction gives the stopping lemma with the reference history probabilities obtained by tracing the states. A measurement can distinguish the final states by at most the total unmatched mass. This argument copies no quantum register and does not rewind. Equivalently, telescope the difference of classical transition kernels using trace-norm contraction of their common continuations. For countably many coin trials truncate first and pass to the limit by almost sure termination.

Combining the comparisons gives
$ epsilon_"int"=delta+16(24 epsilon_r+12 epsilon_s)<2^(-133.80). $
To improve it, apply the stopping lemma *directly* from finite to uniform. At each reached mask the triangle inequality costs $d_r+epsilon_r$ or $d_s+epsilon_s$. The reference expectations and a joint estimate of the lifts are proved in Appendix B. They give the second bound. $square$


== Where the error is spent
#tab((1fr,26%,28%),
 [Mechanism],[Maximum charge],[Base-two log],
 [Ring rounding],[384 draws],[−138.4150],
 [Scalar rounding],[192 draws],[−139.8301],
 [Both integer lifts],[80 and 16],[−134.1954],
 [Ring tent residue],[384 draws],[−136.3422],
 [Scalar tent residue],[192 draws],[−140.4150],
 [*Sum under these caps*],[one enrolment],[*−133.8025*],
 [Both lifts by Appendix B],[80 and 16],[−136.0554],
 [*Sum with exact solver*],[one enrolment],[*−135.7950*])
The entries are rounded for display. The last row uses the expected numbers of masks in the reference process. All comparisons with stated decimal exponents are made by integer powers in the certificate. For instance $x<2^(-133.80)$ is equivalent for nonnegative rational $x$ to $2^669 x^5<1$.

*Selection.* For a predicate of a single key the probability that any sampled ideal key satisfies it is at most 16 times its $mu$-probability by a union bound over fresh reservations. Thus the probability of delivering such a key in the hybrid is at most $16 mu(W)+epsilon_"int"$. Appendix I treats a search game with a specified continuation interface. Conditioning on a rare delivery event can amplify an additive error. No equality with $mu$ after malicious selection is asserted.
*Scope.* The finite hybrid protocol has exact support containment and exact completion. The ideal generator draws exactly from $mu$ at each sampled reservation. Finite windows, rounding and aborts are accounted for by the joint inequalities. Matching a particular implementation’s floating-point tests, solver restarts or seeded output distribution is a different claim.



= The arithmetic contract
This section checks that the ideal circuit fits the stated interface. Use $P=(2^228-31)2^228+1$. Modular exponentiation gives $7^((P-1)/2)=-1 mod P$. Indeed this is a primality certificate. For any prime divisor the order of seven must contain the full factor $2^228$, so that divisor exceeds $sqrt(P)$. The unit group thus supports the required power-of-two transforms. Interpret a decoded residue in $[-(P-1)/2,(P-1)/2]$.

A bounded operation on $abs(x)<2^b$ requests $b+1+147<=455$. These operations return a signed floor, a threshold floor, a comparison, or a decomposition of a nonnegative input. This interface precondition needs a separate proof of error for each conversion protocol. Products and sums may be formed modulo $P$ by linearity and reduction. Values receiving an integer interpretation must have the bounds below.

== Ring computations
The early norms are at most $1024 dot 17^2$. Root lifts have magnitude below $2^203$ even with the second mask. For the descent, $B_j$ is a product of $l=2^j$ embedded values and $A_j$ is an average of products omitting one factor. Each is bounded by $(2 S/l)^l$ by arithmetic–geometric mean, using $(2S/(l-1))^(l-1)<(2S/l)^l$ for $l>=2$. For the single-input norm descent use $(2S/l)^(l/2)$ on squared moduli. The first splits therefore fit 161 and 289 bits at levels three and five.

The first Newton update is local because its numerator divides exactly by the scaling power. It gives $2^(p-22)-2^(p-46)D$. For the middle steps $3<=j<=22$ split $r=2^p-D E_j=2^89 r_h+r_l$ by signed floor with $0<=r_l<2^89$. The increment is
$ floor((E_j r_h+floor(E_j r_l/2^89))/2^98). $
This is exact by integer division with remainder, including negative positions. Since $sp(E_j)<2^(p+1)/35.1$, $sp(r)<2^p$ and $sp(r_l)<n 2^89$, the two products entering truncation fit 281 bits using $sp(r_h)<=2^98+n$ and including the carry. The split itself fits 188 bits.

At $j=1$ both $E_1$ and $2^p-D E_1$ are divisible by $2^141$. At $j=2$ both corresponding quantities are divisible by $2^95$ since $2 dot 141-187=95$. Since $2 dot 95>=187$, use multiplication by the field inverse of $2^p$ for these two exact integer quotients. For $23<=j<=26$ use one direct truncation since $sp(E_j r)<2^(2p+1-99)/70<2^270$. The same 27 iterates result.

For ring masks $E Y=2^p (1-e) M w$, hence $sp(E Y)<2^307$ by §5. The second product is $2^p (1-e)(M w-x_1)$ and fits 214 bits. The keep comparisons fit 27 bits since $abs(gamma_i)<=W_1+b$ and the tested interval uses $W_1-b$. Before the first coarse update each numerator coefficient is at most $q 2^48 (W_2+b)<2^166$. The shifted product before rounding is bounded by
$ (1+2^(-154))(2^170+n 2^64 /35.1) 2^(p-64) $
before adding the half unit. For a strict 293-bit bound, use the unrounded $q n 2^48 (W_2+b)/35.1$ in place of $2^170$, which gives less than $2^293$ including $2^122$. Subsequent products are $2^p (1-e)c_i$ and fit 272 and 213 bits by §6, including rounding.

== Range, digits and exact shifts
The equation and the quotient imply
$ (F,G)=c(f,g)+q(-g^*,f^*)/D. $
After correction each coefficient thus has magnitude at most $4151/2+q/sqrt(35.1)$, so the range comparisons with offsets up to 128 fit 13 bits. No integer interpretation of a large unreduced basis element is needed between public linear formation and exact evaluation of the bounded numerator. The signed correction bounds were proved in §6.

For the trace descent use 2, 3, 5, 9, 17, 31 and 57 limbs from level 3 through 9. For each norm descent use 3, 5, 9, 16 and 29 limbs from level 5 through 9. These follow by rounding the bit bounds upward with one sign bit. A negative top limb can have magnitude up to the radix. In a product whose input degree is $m$ and length $l$, even and odd halves contribute together at most $m l$ digit products per position. The displayed lists give $m l<=128$. In the trace comparison the constants $q^2 2^32$ and $72107278641426$ multiply individual digits, with 57 digits sufficient for the difference by the bound on $B_9,A_9$. Carry propagation uses signed floor throughout.

In §7 the scaled denominator has 57 digits, the reciprocal 30, and the nonnegative Newton residual numerator $2^J-D'E_s$ fits 86 unsigned digits. Its product with the reciprocal plus the shifted previous iterate fits 116 digits since the updated value is below $2^(3819+2)$. The normalization power has at most 57 digits. The scaled first box coordinate has magnitude at most $2^10787$ and the second at most $2^7262$ by construction. The scaled numerator has magnitude below $2^10857$ because $2^s max(a,b')<=D'$ and $max(a,b')<2^3594$. Thus 85 digits suffice. The product with the reciprocal fits 115 digits. To round, the low 86 digits yield the fractional part. Keep the highest 192 of these 11,008 bits. Add the threshold carry at digit 86 before finishing propagation. The rounded coordinates have magnitude below $2^3669$ using the strict slack in $2^3600+2^74 16822^256$.

Let $a_s=3 dot 2^(-150)+2^(-192)$. After both approximation and rounding the first scalar image moves by at most $(a+b')(1+a_s)<=2 dot 16822^256 (1+a_s)<2^3595$. This bounds the *total* displacement. The contribution $(a+b')a_s$ alone may exceed one. In particular the scalar has magnitude below $2^3601$.


== The extra product in the scalar kernel
Use radix $B=2^128$. Each 7,262-bit integer for §7 has 56 full digits and 94 high bits. Multiply each separately by the 57-digit shared power of two, reduce each product separately with 56 carries and a final 94-bit cut, then add corresponding digits. Subtract $2^94$ from the sum of the two high digits. The low digits can now be as large as $2B-2$. The top digit is in $[-2^94,2^94-2]$. There is no carry pass after addition.

In a scaled numerator, one product has a 29-digit factor and ordinary digits, the other a 29-digit factor and these double digits. Hence each output position is bounded by $87 B^2$ in magnitude. A product for forming the scaled masks needs at most 57 ordinary terms. Other scalar products need at most 57 or $2 dot 29$ ordinary terms per position. Local digit shifts fit the same overall allowance of 128 terms. The induction for a signed carry is
$ ceil((128 B^2+129 B)/B)<=129 B, quad 128 B^2+129 B<2^264. $
Like the other signed truncations this works for negative coefficients, since the quotient is the floor and the remainder lies in $[0,B)$. The folded high digit uses the bound on the represented integer. Interpolation and any folding prior to a bounded interpretation are field computations. Neither the sum of the low digits nor a partially folded value is interpreted prematurely as an ordinary 128-bit digit.

In the keep test both endpoints are multiples of $2^3584$, so the signed top digit suffices. Each test of $l<=x<=h$ for a ring keep, coefficient range or scalar keep can use the complement of $[(x-l)(h-x)<0]$. The two factors have magnitude at most $2^b$, at least one strictly smaller, for $b=27,13,19$ respectively. In the last case the top digit has magnitude at most $2^17$ and the endpoint magnitude is 63,488. One product and one sign at width $2b$ suffice, including endpoints. This changes no opened value.

The only 307-bit request is the first ring-mask product. Every bound concerns the specified layout. Smaller fields or different masking overheads require a new check.



= From commands to a conditional security budget
Count one call per converted word, truncation, sign test or bit decomposition. Multiplications and private generation of shared random words use separate resources. In particular the ring kernel takes $512(208-105)=52736$ extra private random bits per mask, and the scalar kernel $14524-7263=7261$. Section 12 reports measurements on test inputs. Here all bounds cover an entire enrolment, irrespective of the rate of successful proposals.

#tab((1fr,21%,43%),
 [Stage],[Calls],[Derivation],
 [Two proposal polynomials],[1,024],[One conversion per coefficient],
 [Blinder draws],[2,048/3],[Mean of 512 geometric waits],
 [Norm and trace],[930],[One norm bit, 928 carries, one sign],
 [Ring reciprocal],[32,768],[$20 dot 3n+4n$ floors],
 [One ring mask],[2,561],[$4n$ floors and $n+1$ signs],
 [Three updates],[2,048],[$4n$ floors],
 [Exact correction],[17,960],[§6],
 [Range],[1,025],[$2n+1$ signs],
 [Scalar setup],[2,877],[Norms, scaling and reciprocal],
 [One scalar mask],[627],[Both scaled halves and the threshold carries])
For the trace sum $2 sum m(l-1)$ over the seven degree and limb pairs from §9, starting at degree 64 and halving each time. Add 56 carries for the final comparison. This gives 928. The norm descents similarly give 308 from degree 16. Scalar setup adds $2 dot 56$ carries, 57 decompositions and $12(85+115)$ carries. Blinders have 12,288 successful words among 16,384. Each trial uses one conversion, both predicates on bits.

The scalar mask costs $84+2 dot 57$ for the scaled coordinates, $2 dot 84$ for the numerators, $2 dot 114$ for the rounded products, four threshold truncations, 28 carries and one sign. The total is 627. Compared with a single 95-bit high cut and one 57-digit kernel product, this adds 57 converted words and $57+57-1=113$ products by evaluation and interpolation. The per-mask product count is
$ 85+2 dot 113+2 dot 113+2 dot 85+2 dot 114+2 dot 57+1=1050. $


== A whole-enrolment bound
Pad each possible start with fresh geometric waits. Aborting or running out of trials can only shorten them. By linearity of expectation, with the maxima in §8, the expected count is at most
$ C=4176(1024+2048/3+930)+80 dot 32768 $
$ quad +16(24 dot 2561+2048+17960+1025+2877+12 dot 627)=15118528. $
It includes failures, refusals, interrupted sessions and all reservations. With the blinder cap Appendix C gives a deterministic bound of 16,543,936. No mean measured on completed keys is used in either bound.

#claim("Theorem 4 · Conditional implementation transfer")[Assume an emulation with a common simulator and residual distinguishing error $epsilon_0$ per enrolment. In addition, for each counted call assume at most $b in {1,2}$ statistical replacements, each with conditional error $2^(-147)$ or less at every reachable ideal prefix, including side information. With $C$ the expected upper bound just derived,
$ abs(pr_"net" (W)-pr_"ideal" (W)) <= epsilon_"int"+b C 2^(-147)+epsilon_0. $]

*Proof.* Replace operations in chronological order, comparing experiments with a common ideal prefix and the same remaining interactive machine. The conditional loss at the next transition is bounded by the assumed error times its probability of being reached under that prefix. Equivalently telescope the transition kernels from the first event onwards, using contraction for the remaining computation. Sum reach probabilities to obtain the expected count, first with a finite truncation and then by convergence of the finite mean. Include the residual error by triangle inequality and apply Theorem 3 last. For quantum side information the assumption must hold in trace distance on the joint state at each transition. $square$

For a strict sufficient test take the deterministic bound, $b=2$ and $epsilon_0<=2^(-123)$. Substitution gives a total below $2^(-121.42)$. The quantity $epsilon_0$ must cover every other loss, including preprocessing, authentication, correlations across sessions, random word generation, counter enforcement and setup emulation. These are assumptions for a network theorem. Appendix G calculates a separate loss in an online model with specified ideal resources. No estimate of an actual backend’s residual error is inferred.


== Ordering of checked openings
The hiding calculation for an honest integer input is simple. Shifting a fresh uniform interval of length $T$ by $d$ changes its law by at most $abs(d)/T$. A protocol using that calculation must prove the shift bound, freshness and absence of wrap or handle wrap explicitly, including conditioning on earlier public low bits. The arithmetic contract alone does not establish those hypotheses.

For example, in multiplication using a triple $(a,b,a b)$, altering the opening of $x-a$ by $e$ changes the computed result to $x y+e y$. Even if the computed sharing has consistent authentication, its magnitude need no longer satisfy the next statistical mask’s premise. A delayed check of the earlier opening does not retract information already released.

We therefore require Rule E9-d. Before an honest participant sends a share for a statistically masked or binary masked opening, a passed check must cover every earlier opening of that instance in both arithmetic and Boolean domains. Apply the rule inside compound commands. Check pending openings before a protocol opening and authenticate its value before use or release. Beaver differences, independent fresh coin disclosures and predicates on unused fresh coins, and the preprocessing edaBit check have their specified exemptions from the preceding check. They remain subject to their own integrity obligations. No exemption licenses an unchecked dependency on a key. A proof using a first failed check per authentication key must also serialize the decisions for that key and retire it on every non-pass, including interruption after partial disclosure. These requirements extend across sessions and any subsequent uses of the same authentication key.

The reference implementation records order at command boundaries. A conversion doing an arithmetic opening followed by Boolean work and another conversion can require another internal check. Neither the number of checks nor Boolean integrity follows from the boundary trace. The theorem assumes a simulated implementation of the entire interface, including hidden conversions and the required scheduling. A signing protocol or a framework for authenticated sharing cannot supply that theorem merely by being named.



= The honest key law at finite precision
The additive coupling in Theorem 3 would be expensive if divided by a very small success probability. For an honest run we can instead count the *perturbed* rounding cells. The public pair routine here uses only kept points and their order, never thresholds. Honest control flow ignores the integer lifts except for residues and does not select on the key. Consider a single session with fresh counters.

#claim("Theorem 5 · Pointwise honest law")[Suppose the public routine accepts the pair of constant polynomials $(1,1)$, for which $(x,y)=(1,0)$ suffices. Conditional on honest delivery the finite protocol has exactly the support of $mu$. The ratio to the parent at every such key lies between $1/R_0$ and $R_0$, with $R_0-1<2^(-134.98)$. No proposal or solver success frequency is assumed.]

*Proof.* Use dimension $m=512$ or 1 and put $l=2m$. Write the implemented rounding as $floor(M w+xi(w)+tau)$ with $norm(xi(w))_infinity<=a_0<1/4$ and threshold denominator $T$. Fix a kept value $c$. In the residue count of Theorem 1 replace the half-open cell by
$ cal(E)^-_tau=ZZ^l ∩ L([a_0,1-a_0)^l-tau), $
$ cal(E)^+_tau=ZZ^l ∩ L([-a_0,1+a_0)^l-tau). $
The sum over the smaller set gives a lower bound on $(2W_1)^m pr[gamma=c ∣ tau]$ and the larger an upper bound. Indeed the perturbation cannot change the designated floor for an inner offset, so the lower events are disjoint. Every actual inverse image occurs in the upper sum, where overcounting is harmless. The first coordinate fits because $4150(1+eta)<4151$ in the ring and §9 gives the corresponding scalar inequality. For a fixed offset the weight is still the probability of a full kernel residue. This avoids assigning equal mass to different points of a tent.

To count offsets, apply $M$ and decompose $M ZZ^l$ into its $V$ classes modulo $ZZ^l$. In each coordinate of a class a contracted interval contains zero or one representative and an enlarged interval one or two. Translation by a uniform threshold puts a specified fractional part in an arc of length $2a_0$ with probability at most $z=2a_0+2/T$, allowing both endpoints. Independence of the thresholds in this bounding count gives
$ bb(E) abs(cal(E)^-_tau)>=V(1-z)^l, quad bb(E) abs(cal(E)^+_tau)<=V(1+z)^l. $


== Normalisation without estimating a success rate
Let $epsilon$ be the relevant tent residue bound. Each weight lies in $(1 plus.minus epsilon)/V$. Averaging the two counts gives
$ (1-epsilon)(1-z)^l <= (2W_1)^m pr[gamma=c] <= (1+epsilon)(1+z)^l. $
For the scalar calculation $W_1$ here means $2^3600$. Take $a_0=eta$, $T=2^187$ in the ring and $a_0=a_s$, $T=2^192$ for scalars. In both cases $l z$ equals twice the corresponding rounding error bound of §§5 and 7. For a sum $v<1$ of nonnegative errors, products of their lower factors are at least $1-v$ and products of their upper factors are at most $1/(1-v)$. Thus define
$ v_i=epsilon_i+2 d_i, quad u'_i=v_i/(1-v_i), quad i in {r,s}. $
These bound the relative errors for each kept point. For rejections use $32u'_r$ and $31u'_s$, since $pi<32/33$ by integer powers and the scalar keep probability under censoring is $31/32$.
For a fixed good proposal the public success event is a set of kept values and rejection symbols. In particular neither range nor a secret numerical failure can prune that event further. For each successful path, at most eight ring and six scalar rejections occur. Summing the relative errors gives
$ w_0=(16+8 dot 32)u'_r+(6+6 dot 31)u'_s, quad R_0=(1-w_0)^(-2). $
Hence its likelihood relative to the uniform experiment is between $1-w_0$ and $1/(1-w_0)$. Sum over the same success set for every good key. Its uniform probability $p_0$ is positive. Choose the very first two ring points to be the constant one. Both lie inside the keep box, have norm one, and form the first pair inspected. The identity $(1,0)$ has size one. Six immediate scalar ones are inside their box and have gcd one. This successful path spends a single reservation and the lower likelihood bound preserves positivity. If $p(k)$ is the actual late success probability for key $k$, we have the exact expression
$ nu(k)=mu(k) p(k) / (sum_j mu(j) p(j)), quad (1-w_0)p_0 <= p(k)<=p_0/(1-w_0). $
Indeed the event of reaching any fresh proposal depends only on earlier draws. For a good proposal all key-dependent early tests pass and it can start the late computation whenever there is a free reservation. The blinder pattern is independent of the proposal. The sum of the reach probabilities, including non-exhaustion of blinders, cancels in the conditional law. The bounds apply to numerator and denominator separately, proving the claim. $square$

This argument proves a relative guarantee even for keys of extremely small probability. It does not prove equality. It also explains why the threshold coins cannot simply be discarded from a malicious transcript proof. A stopping rule that selects a particular threshold can invalidate the grid average for that selection.

*Reference distributions.* A seeded implementation may approximate the orthogonal test, reject during an internal solver or choose a different completion. Even in an independent proposal model with common proposal mass $p$, acceptance sets $A,B$ and coinciding full outputs on $C subset.eq A ∩ B$, the common mass guaranteed by this coupling is only $p(C)/max(p(A),p(B))$. This follows by summing the smaller of the two conditioned masses on each shared input. A separate comparison is needed to draw any conclusion for a particular implementation.



= Certificates and measured evidence
== A compact support witness
Here is a certificate that $mu$ is well defined. It avoids an assumption about the acceptance probability of random keys. Work in $ZZ[Y]\/(Y^16+1)$, embedded by $Y=X^32$. Starting with the two lists $(1),(1)$, repeat $(a,b) arrow.r (a || b,a || (-b))$ four times, with $||$ denoting concatenation. Multiply both lists by 17 and change both constant terms to 16. Use the results for $f,g$. The odd sums and the squared norm sum $30 dot 17^2+2 dot 16^2=9182$ verify the proposal and norm conditions. The small-ring norms are
#align(center)[
  20807314492703920765969199041, \
  19871084939178594731558009953.
]
They are coprime and the first is prime to $q$. In degree 512 each norm becomes its 32nd power. The following two coefficient rows are a canonical completion.
#align(center)[
  $F=$ (−20, 22, −59, 19, 22, 31, −4, −10, −33, 24, −20, 32, 64, −7, 10, 27) \
  $G=$ (16, 5, −8, 36, 39, 14, −21, −61, −16, 7, 31, −19, −21, 10, −41, 10)
]
To verify, reduce products by $Y^16=-1$. For each norm iterate $b(Y) b(-Y)$ in the variable $Y^2$ four times. For $D$ retain the product $J$ of the four negative-argument factors in the original variable. With $H=D J$ a positive integer, direct multiplication gives $f G-g F=q$, $2^32 q^2 J_0<72107278641426 H$ and $-H<=2((F f^*+G g^*)J)_i<H$ for every coefficient. Embedding leaves the constant term unchanged and inserts zeros between coefficients. The certificate script checks these identities with integers.

== Differential tests
At revision #raw("0a10925") the T2 arithmetic port passed tests T0–T7 on the Mac mini. Six fixed proposal streams and six selected vector checks gave the same twelve output digests as the uniform-mask reference. One test deliberately moves the solution by a secret-basis multiple before correction. Another forces rejection by both optional hooks, which are excluded from the main theorem. For eight separate scalar inputs the limb implementation and direct integer formulas agreed on all 49 masks, including two inputs with a nontrivial common divisor. Both of those inputs were rejected.

The additional comparison at #raw("0a10925") uses the nonconstant $D=2(64+X)(64+X^*)$. It constructs artificial numerators $D k/2+j$ for a repeating coefficient pattern $k=(-1,0,1,...)$ and $j=-1,0,1$. Both implementations agree with integer division using the exact adjugate, including both ties, the interior and both exterior regions. This checks rounding independently of the prevalence of near ties. It is not a distribution test.


== What the measurements cover
#tab((31%,17%,22%,30%),
 [Stage on six test streams],[Calls],[Products per call],[Converted words per call],
 [Ring mask],[20],[6,656],[2,561],
 [Correction],[6],[35,528],[17,960],
 [Scalar setup],[6],[4,986],[2,877],
 [Scalar mask],[36],[1,050],[627],
 [All stages],[57 starts],[894,212 total],[535,054 total])

These runs measure arithmetic with simulated handles. The mean number of converted words is 89,176 per delivered key, rounded to the nearest word. The uniform-mask runs on the same six streams totalled 517,636. The change includes different numbers of draws. Only the fixed per-operation differences can be attributed directly to the new circuit. The per-enrolment bounds in §10 make no extrapolation from the six keys.

At #raw("bbdba86") the endpoint tests covered 96 scaled draws across both laws and 12 shifts including $s=7187$, four full ring-mask comparisons for $f=90+X,g=89$, exhaustion of the blinder counter, and a strict session. Controlled attempt outcomes exercised refusal at 16 grants, 4,112 starts, abort and the prohibition on second delivery. A negative control deleted checks. At #raw("e9f6b2e") the exact solver passed a dense public degree-512 fixture with sum of solution norms 198,962,921,620. An independent schoolbook product checked the identity. None of this measures network security or throughput.

At #raw("cd6a47b") the two witnesses drove recovery with tapes forcing 68 kept ring zeros or 30 rejections. Both completions matched the independent integer calculation. A pair with a common factor three stopped before the ring search. These are deliberate branch tests. They give no frequency estimates.

== Reproduction
The standalone archive includes the sources, fixtures and a manifest. In its extracted root, with Python 3.12, NumPy 2.1.1, a C++17 compiler with strict binary64 arithmetic and assertions enabled, run
#block(fill: rgb("#f0f5f5"), inset: 9pt, width: 100%)[
#raw("python manuscript/artifact.py --verify\npython manuscript/artifact.py --verify --fresh",block:true)
]
The first command checks the bundle. The second runs the suite from a new directory. It compares records and digests, excluding timing. In #raw("experiments/"), #raw("tent_bounds.py") evaluates the joint budget, #raw("proposal_transfer.py") checks Appendix J, and #raw("range_verify.py") recomputes the estimates of Appendices AG–AN. This last check includes a second summation with the same plane and harmonic data. The guide maps each statement to its inputs and commands.

The Lean 4.36.0 audit covers the kernel basis, canonical correction, fixed-threshold mask law and selected probability and security calculations. Two controls require rejection of an admitted proof and of a new axiom. Sections 12.5–12.7 give the scope.

#pagebreak()
== Scope of the machine-checked proof
The strongest arithmetic theorem connects the finite masks to the split correction. We state its interface in the notation of §§2 and 4–6. The archive guide gives the declaration names and library versions.

*Inputs.* Fix $f,g in R$ satisfying the shortness and orthogonal tests of §2. Supply two inputs to the mask of §5. Each has integer vectors $w_1 in I(2^26)^n$ and $w_2 in I(2^104)^n$, and two vectors of rational thresholds in $[0,1)$. Write $(r_i,lambda_i)$ for the two resulting private pairs, $gamma_i=f r_i + g lambda_i$ for their first projections, and give $x,y in R$ satisfying
$ x gamma_1+y gamma_2=1, quad norm(x)_1+norm(y)_1<=2^48. $
No distributional hypothesis on the supplied masks enters this implication. In particular these boxes contain all draws of the tent kernel.

*Arithmetic conclusion.* Form the integer pair by §6, including all three reductions. Let $C$ denote the integer correction and $C_P$ the result of the split calculation in the field of §9. Write $pi_P$ for coefficientwise reduction modulo $P$. The statement #raw("finiteMaskFieldCompletion_correct") gives
$ C_P = pi_P(C), quad f C_2 - g C_1=12289, quad c(C_1,C_2) in [-1/2,1/2)^n, $
with uniqueness of $C$ among integer solutions in this cell. The result concerns the determinant and the canonical cell. The range predicate is still tested on the completion. Coprimality of the two integer resultants remains a separate predicate.

#tab((25%,75%),
 [Step checked],[Connection with the argument],
 [Masks and solve],[The identity implies $f R+g R=R$. The two floors in §5 give kernel coordinates bounded by $2^104+4151$. The initial spectral bound is $2^170$.],
 [Approximation],[The final centre is bounded coefficientwise by #box[$1/2+257 dot 2^(-154)$]. This supplies the strict $3/2$ premise of Theorem 2.],
 [Products],[The prime certificate, roots of unity, twisted transforms and interpolation justify the split products. The successive tails have 22, 25, 27 and 28 digits.],
 [Final sign],[The absolute bounds $2^264$ and $2^301$ cover the tail and final carries before division. The comparison uses the folded high quotient. Signed truncation and comparison act on centred representatives.])

*Two statements.* The formula #raw("splitFieldCompletion_eq") assumes a generating pair, the two norm tests and the centre bound. It compares two algorithms on a supplied pair $(F,G)$. The composed theorem above derives generation and the centre bound. It constructs $(F,G)$ with the right determinant by the public identity and three reductions. The canonicality statement is about an integer solution, even though the last calculation returns field residues.

*Boundary.* The field correction takes encodings of the exact norm-tower entries, the projection numerator and the 27-step reciprocal. Earlier circuits supplying those values are outside this refinement. The result verifies evaluation and interpolation maps. It does not certify the Python butterfly or table-generation loops, the implementation of the sign and truncation services, operation counts or privacy. The next page describes the separate probability checks.

#pagebreak()
== What the probability audit establishes
For each result we distinguish the implication checked in Lean from the work needed to apply it to the generator. Section 12.7 gives examples in detail. The guide names the declarations.

#tab((20%,40%,40%),
 [Claim],[Checked in Lean],[Supplied by the paper],
 [Proposal and acceptance],[The signed weights and parity recurrence give total tape weight $2^16382$. Event partitions and scalar inequalities give the endpoints of #result-link("Theorem 57") from the stated comparisons.],[The actual four-test estimates, transfer inequalities, coprimality loss and Gaussian range bound $cal(D)(A)<0.020261$ in Appendices AA and AG–AN.],
 [Disclosure],[The fixed-threshold identities of #result-link("Theorem 1"), the coset count, and a bound for the concrete censored ring law.],[Finite rounding and averaging over thresholds, scalar error for the specified masks and charges along reachable histories.],
 [Recovery],[Divisibility of signed combinations, the divisor bit, padded binary gcd and uniqueness for a correct selected branch. A finite product tape gives the exact conditional law.],[The bounded private arithmetic, correctness at each cap and the correspondence between the finite model and the actual proposal, blinder and search tapes.],
 [Discard],[Given $abs(p(k)-p_0)<=H<p_0$, the two relative errors are at most $2H/(p_0-H)$.],[Derivation of the uniform $H$ from the mask and search probabilities, hence the numerical conclusion of #result-link("Theorem 48").],
 [Delivery],[The separate-counter inequalities and rational endpoint substitutions in #result-link("Corollary 60").],[The probabilities of the three transitions and their bounds for one fresh, uninterrupted session.],
 [Simulation],[A classical stopping inequality, coarse counter bounds, one-reservation key replacement and arithmetic of #result-link("Theorem 46").],[§3 transitions, independence, local errors, the Appendix AA input $p_E>0.08739$, quantum instruments and online resources.])

*Interpreting the security checks.* Let $x$ be the sum of the lift, likelihood and rounding charges defined in Appendix AB. For the admissible, exact and recovery rows respectively, Lean checks $2^a x^b < 1$ for
$ (a,b)=(3526,25), quad (2827,20), quad (3534,25). $
The sum uses $8739/100000$ in the scalar rounding term and $8500$ for the conditional moment $alpha_f^2$. Appendix AB justifies both using #result-link("Theorem 43"). The power tests alone say nothing about how often a proposal reaches the corresponding command.

*Numerical boundary.* The exponential estimates below do not verify the compiler, floating-point enclosures, quadrature data or the transfer to the canonical range event. Those depend on Appendices AG–AN.

#pagebreak()
== From fixed thresholds to a censored observation
The combined Lean 4.36.0 audit imports 66 proof modules. It checks 1,289 theorem objects and 485 definitions. Its name filter counts 471 public theorems, including auxiliary results. These counts measure declarations. The guide maps the statements below to the #raw("LambeNext") and #raw("LambeClosure") files.

*The residue identity.* Take $f u+g v=1$, shortness as in §2, a fixed $tau in [0,1)^1024$ and the uniform first box of §4. In #raw("manuscript_fixed_threshold_discrete") the second input has arbitrary nonnegative extended-real weights independent of the first. For weights summing to one it gives exactly the point-mass identity of #result-link("Theorem 1"). The shift is derived using the inverse rows. Shortness gives the first margin 4151, and #raw("ringMask_cell_card_resultant") identifies the cell count with the positive resultant of the Gram element $D$. There is a separate identity with count $f^2+g^2$ for positive coprime scalar inputs and margin at least $f+g$.

*Which law is compared?* Use two independent second halves uniform on $I(2^103)^512$. For $k in C$ put $p_k=pr[gamma=k ∣ tau]$ and $q_k=(2 W_1)^(-512)$. These are the masses of the kept outputs before any conditioning on a keep. The remaining outcome is a single reject symbol. At the same fixed threshold #raw("manuscript_ring_censored_error") proves
$ frac(1,2) (sum_(k in C) abs(p_k-q_k)+abs(sum_(k in C) (p_k-q_k))) <= (sum_(k in C) q_k) ((1+6083256/2^104)^512-1)^2. $
This uses a coset count for a half box and the Gram width estimate. It concerns exact rounding. Applying the result inside each reachable history, transferring to the finite arithmetic of §5 and analysing the late search still require the written proof.

*Two probability calculations.* For an independent gate tape and a proposal tape with partial completion, #raw("tapeRecovery_exact") normalises the delivered mass under two failure transitions. The gate and acceptance weights must be positive, the failure masses nonnegative, their sum plus the one-step delivery mass at most one, and both counters and the fuel positive. For a single reservation with positive good mass #raw("reservation_key_replacement") permits any continuation depending on a prefix tape and an optional key. On good inputs the same tape weights must apply to every key. The bad branch is unchanged. Establishing this independence for the comparison experiment is a step of §8.

*What happens at a cap?* For positive operands below $2^m$ with the first odd, #raw("appendixK_binary_gcd") returns two copies of their gcd after $2m$ padded steps. The divisor test uses an odd inverse modulo a power of two and a difference of signed floors. Given coprime resultants, #raw("appendixK_completion_branches") identifies the selected output with the unique witness of §2. It assumes that the selected branch solves the equation and is canonical. The private solver, its widths and the conditions in which it takes over from the public routine still need Appendix K.

*What is counted?* In #raw("enrolment_limits") the start count of a name equals its early failures plus its grants plus one for an outstanding or interrupted start before a grant. For 64 names this gives the limits 4,176 and 16. The counter model permits a retry after a grant. It abstracts away the tag and does not prove that the concrete protocol retries only on failure. Nor does it represent the public buffers or quantum observer.

*What still has to be computed?* The rational exponential enclosure at endpoints up to 8 uses the degree-20 polynomial at $x/1024$ and a tail branch below $-640$. The finite weighted sum takes supplied panel bounds. Given a covering inequality and the three upper charges of Appendix AN, Lean checks
$ (570033+1209492+18481410)/10^9=0.020260935<0.020261. $
This leaves $65/10^9$ of slack. Neither the covering inequality for the actual range event nor those three numerical inputs is produced by this sum.

#pagebreak()
= Relation to prior work
== Which computation is distributed?
Hough, Nguyen, Sandsbråten and Silde #link("https://eprint.iacr.org/2026/1854")[\[2\]] already give a dedicated NTRU distributed key generator. Their two-party construction in §4.1 forms $h=h_1 h_2$ and uses certified multiplicative-to-additive conversion to share $f_1 f_2$. It gives active security with abort. Their Theorem 4 establishes threshold encryption security under NTRU and RLWE assumptions with certified conversion. The product of two locally generated pairs has a product law. The shared denominator serves decryption. The additional task here is to complete a pair from §2, with its original conditioning, to a basis of determinant $q$.

#tab((23%,38%,39%),
 [Construction],[Key material and objective],[Security or computational setting],
 [Hough et al. \[2\]],[Product ratio and shares of the decryption secret],[Two parties, static malicious corruption, certified conversion, abort],
 [Garg et al. \[1\]],[Falcon signing with shared preparation data],[Signing in an arithmetic hybrid, joint seeded KeyGen in Fig. 6],
 [Kettle \[3\]],[HAWK verification key and shared polynomials],[Threshold signing with a one-shot key service],
 [Bendlin et al. \[4\]],[Matrix lattice with shared gadget trapdoor],[Statistical threshold protocols with robustness under their corruption bounds],
 [Pornin–Prest \[6\], Antrag \[9\]],[Solving the equation, or choosing the input pair to control quality],[Algorithms for a single generator],
 [This work],[Ratio and private access to the canonical basis for §2],[Static corruption up to $N-1$, arithmetic hybrid with abort, explicitly bounded retries and disclosures])

In Garg et al. #link("https://eprint.iacr.org/2026/1300")[\[1\]], the ideal signing service includes trusted generation (p. 3). Theorem 2 concerns signing. Figure 6 (p. 19) evaluates KeyGen on the XOR of party seeds. In the measurements a trusted party distributes authenticated shares (p. 20). These are distinct comparisons. The public ratio law in §2 is separated even from an arbitrary deterministic function of a uniform 320-bit seed by Theorem 59. We supply neither their signing preparation data nor a matched performance comparison.

In §2.6.1 of Kettle #link("https://eprint.iacr.org/2026/2288")[\[3\]], Abou Haidar et al. identify the MPC solution of the NTRU equation as a difficulty in instantiating the key service. In a different algebraic setting Bendlin, Krehbiel and Peikert \[4\], §3 and Figure 1, already distribute trapdoors. Their adaptive threshold model and our static abort model have different goals.

*Scope of the comparison.* The technical contributions assessed here are the disclosure law for the masked equation, exact recovery and stopped simulation for this key law, and a finite acceptance proof including canonical rounding. There is no claim of priority for distributed NTRU generation or threshold trapdoors in general.

#pagebreak()
== Which mathematics is inherited?
The Falcon specification’s NTRUGen and Reduce algorithms #link("https://falcon-sign.info/falcon.pdf")[\[5\]] motivate our target. Pornin and Prest’s Algorithms 3–4 #link("https://eprint.iacr.org/2019/015")[\[6\]] give field-norm descent and recursive solution. Pornin’s later analysis #link("https://eprint.iacr.org/2025/1239")[\[7\]] describes the adjoint quotient and Babai subtraction. We use those ideas on the public solver side and to define canonical completion. The level-eight scalar identity follows from conjugation. Our use of this familiar subfield is to obtain the reduced circuit and to select a signed boundary in private.

The numerator and denominator update in §5 is analogous to the even-part recurrence in Bostan and Mori’s coefficient extraction #link("https://arxiv.org/abs/2008.08822")[\[8\]], applied here in successive negacyclic quotient rings. This gives an exact orthogonal predicate and retains the intermediate factors needed by the correction. Methods based on sampling in a spectral annulus change the proposal itself. In particular the GoodPair procedure of Antrag #link("https://eprint.iacr.org/2023/1335")[\[9\]] precedes an NTRU solve. We keep the coefficient proposal and shape auxiliary masks.

Sun, Espitau, Song, Han and Tibouchi \[24\], Algorithm 2 and Heuristic 1, pp. 12–13, also work with the sum and reciprocal sum of spectral masses. They update a Fourier coordinate by a Gibbs step, sample angles, apply inverse transforms and round. Their aim is to produce $f,g$ at a target quality. Here these same two spectral statistics define *tests* on a fixed finite law. We use no mixing assumption. Appendix N computes a continuous diagnostic. Appendices O and AA bound the discrete probability jointly. We adapt one-sided interpolation from Carneiro and Littmann \[25\] and Carneiro and Gonçalves \[45\]. The new calculation combines a single-coordinate correction to the likelihood with a positive radial mixture over all shifted parity cosets.

== Fidelity to a mathematical key
Bros, Celi, Ciadoux and Perlner \[12\] distinguish several effects of numerical instability. Their §4.2.2 treats different key pairs from one seed, and §5.2 studies infinite-precision reference keys. The half-open convention in §2 fixes a particular representative for every accepted input. This lets us prove exact agreement of two integer circuits *on an input*. A statement about the random output also has to control which inputs survive, including failures of a public solver.

De Almeida Braga, Fouque, Lachguel and Prest \[13\] put additional safeguards directly in key generation. In particular their Algorithm 2 tests bounds on Fourier coefficients and a hybrid norm. A restart on such a condition changes the set being conditioned on. None of those additional conditions enters our parent law. The ATMACA presentation \[14\], slides 10, 12 and 17, uses a dealer for Antrag keys and treats distributed generation as future work. Replacing that dealer would also require their annular law and the additional data for their signing sampler.

== The integer range calculation
An independent rounding model gives the comparison in Theorem 35, with an uncontrolled discrepancy for the actual proposal. A bound for a centred modular inverse alone has a different gap. An integer carry can move an initially small representative across the range threshold (Appendices AF and AO). Theorem 57 avoids both substitutions. It majorises a signed output, averages the zero mode and estimates the remaining modes while the inverse and transverse term still depend on the same input.

Several tools have specific roles. The rational character estimate in Cochrane and Pinner \[36\] bounds local sums. Appendix S treats the higher prime powers used here. The heat trace bound of Letwin, Reis and Rothvoss \[50\] applies after the invariant-lattice argument of Lemma 70, related to \[51\]. Lemma 63 uses the Gaussian inequality of Chen, Dafnis and Paouris \[52\] to control mixed moments before transfer to the coefficient lattice. The choices of a majorant, a common extension of the inverse and a disjoint assignment of estimates to inputs across the frequency bands in Appendices AH–AN are needed to sum the errors for all 2,048 signed positions under the same proposal.

#pagebreak()
== Where the masking argument differs
Catalano, Gennaro and Halevi’s shared-modulus inversion #link("https://shaih.github.io/pubs/cgh00.pdf")[\[10\]] is a masking precedent for a different problem. Their basic protocol, pp. 5–6, randomises an integer multiple of a secret modulus by adding a multiple of a public exponent. Public extended gcd coefficients then act on secret shares. Here both polynomial inputs are hidden. An opening is the first projection of a rounded inverse image, and the kernel direction is an ideal lattice whose covolume depends on the key. The determinant in the rounding-cell count cancels this covolume. The finite-grid statement in §11 uses a further averaging argument over residue classes before conditioning on public success.

Our distinctions concern the constructions cited here. They cannot exclude independent work or establish a priority date. The proposal is fully specified here. The implementation comparison uses the provisional Rust FN-DSA key generator at revision #raw("0629bb118ebf") #link("https://github.com/pornin/rust-fn-dsa/tree/0629bb118ebf")[\[11\]] as the source of the table and test-vector lineage. It gives no claim of standards conformance.

== Counting points in a box
Davenport’s Lipschitz principle \[15\] concerns volume approximation by boundary and projection estimates. Weak admissibility in the box count of Technau and Widmer \[16\] excludes nonzero points in coordinate subspaces. An integral lattice of full rank and its dual contain axis vectors. Section 4 instead uses a tile and an independent convolution.

== Smoothing a secret modulus
Gentry, Peikert and Vaikuntanathan \[21\], Corollary 2.8, bound the statistical distance of a discrete Gaussian reduced modulo a sublattice. Debris-Alazard, Ducas, Resch and Tillich \[22\], Theorem 4.17, bound the distance to uniform on a real torus using Euclidean ball noise. These are precedents for smoothing by reduction modulo a lattice. Our input law is a sum of two bounded integer cubes. The quantity required by the rounding argument is a pointwise finite-quotient error for each admissible secret ideal, including each fixed public threshold. Theorem 1 transports this error to the censored observation.

Squaring a centred density under convolution is an elementary finite-group calculation. The application here depends on identifying the exact quotient, translating the inner rounding offsets without a boundary term in the first coordinate and taking two modular cuts at a *secret* scale in the scalar case. A single cut after adding the two scalar inputs would instead return a uniform residue at the dyadic modulus. Appendix D explains how an incomplete period can affect the old comparison.

Bendlin and Damgård \[41\], §4.3, hide a decryption error by adding interval noise. Asharov et al. \[42\], Lemma 1, isolate the comparison with a fixed shift. This also explains the interval bound of Appendix G. In Appendix W a uniform low word reduces every conditional shift of the high word to zero or one. Three unequal word lengths bring the worst squared Hellinger cost within a factor 1.01034 of the minimum for nonwrapping additive pads. Theorem 38a separates the underlying sine calculation from the earlier results in \[43,44\]. For integer lifts an error can persist even *after* averaging over keys at fixed ratio, as Appendix Z shows.

#pagebreak()
== What remains private
Damgård, Pastro, Smart and Zakarias \[17\] give the precedent for a global field authentication key and additive shares of tags. Rotaru and Wood \[18\] study mixed arithmetic and Boolean computation. Escudero et al. \[19\] develop extended doubly authenticated bits and their application to truncations and comparisons. Appendix G takes the correlated primitives as ideal. Its role here is to justify a particular accounting rule for conversions and interrupted openings. The joint projection of shares, order of disclosures and lifetime of a key all matter for that rule. We make no claim to a new means of generating authenticated correlations.

*Rushing and preprocessing.* Two issues remain even with authenticated data. First, a corrupt party can delay its last contribution to a check. Appendix AD fixes an aggregate before the verifier discloses the missing term. This differs from batching openings under a common challenge \[47\]. Second, a finite sampler needs exact random bits or a rule for stopping without biasing the key. Appendix AE obtains a bit by two openings of a multiplication triple, choosing the second linear form after observing the product. The comparison with the root-selection methods in \[47,49\] concerns extraction from given correlations. It supplies no protocol to create those correlations.

== A fully private arithmetic baseline
A direct alternative already exists at the level of computability. Schoenmakers and Segers \[20\], §3, Protocol 1, give secure extended gcd for shared integers using a fixed sequence of division steps. Their §2 assumes passive corruption of a minority. Their theorem cannot simply be imported as a malicious implementation. The integer operation itself illustrates why an exact sampling baseline is available in our arithmetic hybrid.

Indeed write $a=nm(f), b=nm(g)$ and $f J_f=a, g J_g=b$. With integer Bézout coefficients $u a+v b=1$, the pair $(-q v J_g,q u J_f)$ solves the NTRU equation. All these maps, including the test for gcd one, can be evaluated by finite Boolean circuits on the bounded inputs. Reduce by the rational quotient using an integer adjugate for $D$, with ties as in §6. Check the five predicates. Invalid inputs can use fixed dummy operands in any otherwise undefined division.

For $t$ independent proposal tapes privately select the first passing key, returning a failure symbol if none passes. If the probability of passing on one tape is $p_g$, then the probability of returning a given key $k$ is exactly
$ sum_(j=1)^t (1-p_g)^(j-1) p_g mu(k) = (1-(1-p_g)^t)mu(k). $
This is an elementary exact conditional benchmark. An output failure flag is a different specification from guaranteed output on a fixed number of fair bits in Appendix H.

The benchmark keeps the entire private integer solver. T2 exposes a masked equation and pays a distributional error to avoid that private extended gcd. Appendix K uses private recovery only on exhaustion, with a bound on its frequency. A fair performance comparison would require matched security, abort interface and acceptance conditions, and full costs for the private integer operations. No such comparison is implied by the conversion count.

*What is machine-checked?* Hwang \[56\] studies emulated floating-point operations in Falcon and their use in the signing transform. Dao’s VCVio module \[57\] implements a field-norm solver in Lean. Our arithmetic proof follows the integer equations of a masked solve, including the prescribed rounding convention. It takes the public identity and size check as premises. It verifies neither a floating-point implementation nor a hardware execution trace.

#pagebreak()
= Limits and open problems
== What the construction establishes
*Key generation.* The parties jointly obtain a public ratio and private handles for a canonical NTRU basis. The recovery protocol has an exact conditional key law. Neither claim needs a GRACE construction, a signing oracle or a hardness assumption. For this parent law, #result-link("Theorem 59") gives public min-entropy above 3,798 bits. Statistical separation from a short-seed generator does not by itself imply any computational hardness. Appendix I states separate interface requirements for a search reduction.

*Malicious execution.* The proof assumes static corruption, classical interfaces, abort and irrevocable limits on sessions and reservations. It allows interruptions and selection after reveal. The reference program computes in the clear. It cannot enforce enrolment across machines. Adaptive compromise, rollback, secret-dependent timing and other side channels are outside the model.

*Composition.* #result-link("Theorem 53") still assumes authenticated triples and key shares, agreed communication, permanent retirement on the prescribed schedule and ideal controllers. A network implementation needs a separate emulation proof covering setup, hidden openings and every residual term in §10. Signing security and deployment performance remain open. These are prerequisites for stronger applications, independent of the key-generation theorem.

== Optional mathematical questions
#result-link("Theorem 43", body:[Theorems 43]) and #result-link("Theorem 57", body:[57]) give $0.08675<pr_T[H]<0.09912$ for the four tests and $0.06401<p_g<0.09912$ for the five. The following refinements are open. None is used in the main theorem.

+ *Crossings.* On the four-test set $H$, let $B_128$ be the probability mass of actual range failure when both centred representatives have magnitude below 128 (Appendix AF). The original question is whether $B_128<0.00415$. Even $B_128<=0.008547$ would suffice for an alternate proof of $p_g>1/16$. #result-link("Theorem 57") proves this acceptance threshold by bounding total loss. #result-link("Proposition 94") limits one auxiliary estimate. The five witnesses and the retrospective test of Appendix AO give no deterministic upper bound at either target.
+ *Late failure.* The mass $p_b$ of early passes failing a later mathematical predicate is below 0.023736. A bound below 0.02 would improve some sufficient conditions in Appendix M. It is unnecessary for the delivery intervals of #result-link("Corollary 60"). The one-sided discrepancy bounds $epsilon<=2^(-18)$ and $epsilon<=2^(-17)$ of #result-link("Theorem 35") remain unproved.
+ *Independent arithmetic.* Appendix AL states the rounding assumptions used in the computer-assisted proof. Two summations share inputs. A separate integer-only reconstruction of the floating-point tables would reduce reliance on those assumptions. The optional Lean check proves selected lemmas under the hypotheses given in the artifact guide. It does not verify the full analytic proof or a network implementation.

The next page collects the bounds by observable. The distinction between an unconditional event and an event conditioned on delivery is essential.
#pagebreak()
#heading(level:2,numbering:none)[How to read the error bounds]
For one enrolment with §3’s caps, #result-link("Theorem 36") gives $2^(-140.10)$ for any admissible solver and $2^(-140.47)$ for the exact solver without estimating acceptance. *All refined interaction and online totals below* use $p_E>0.08739$ from Appendix AA. Delivery also uses AG–AN. Paired bounds give discard first. The search reduction requires Appendix I’s continuation rules.

#tab((31%,29%,40%),
 [Observable],[Bound],[Required model],
 [Honest delivered key],[Exact conditional law],[Appendix K with recovery, one honest session],
 [Honest delivered key],[Relative excess below $2^(-171)$],[Discard, exact solver, either ratio at every key],
 [Honest delivery],[Above 0.98597],[One uninterrupted session with fresh counters, exact solver],
 [Key or failure],[Variation below $2^(-173)$],[Same delivery probability, one honest session, exact solver],
 [Whole interaction],[$2^(-141.35)$, $2^(-141.36)$],[§3 reservations, exact solver, arithmetic hybrid],
 [Whole interaction],[Gap below $2^(-141.04)$],[§3 arithmetic hybrid, any admissible public routine],
 [Eligible one-key search],[$16$ times base plus $epsilon_"int"$],[Appendix I interface, bounded blinder trials],
 [Online view],[Gap below $2^(-125.20)$],[Appendix G ideal resources, interval pads, strict profile],
 [Online view],[Gap below $2^(-141.02)$],[Same ideal resources, three equal widths, strict profile],
 [Online view],[$2^(-141.34)$, $2^(-141.35)$],[Same with widths $k-2,k-2,k-1$, #result-link("Theorem 46")],
 [Online view],[$2^(-141.35)$, $2^(-141.36)$],[Prime-field triples, serial checks, agreed channel and controllers, #result-link("Theorem 53")])


*A caller who filters.* Fix any observable event $A$, for example delivery in a particular session. If the two probabilities of $A$ are $u,v>0$ and the experiment gap is at most $epsilon$, a test conditioned on $A$ can have gap up to $min(1, epsilon/max(u,v))$. Indeed let $u>=v$, exchange the experiments if necessary and complement the test on $A$ so its first conditional probability $a$ is at least its second $b$. Then $u(a-b)<=u a-v b<=epsilon$ by applying the original bound to joint success. The argument works for a final measurement after a classical flag. There is no positive uniform lower bound on malicious delivery.

*Selection among draws.* For a fixed set $S$ of public ratios, consider a caller retaining one delivery or returning failure. Presample a private list of 16 independent ideal keys and consume an entry only for each sampled grant, in reservation order. The event of retaining a member of $S$ requires a hit on this list. Thus its probability in a model with gap $epsilon$ is at most
$ 1-(1-mu_(h)(S))^16 + epsilon. $
A simpler bound is $16 mu_(h)(S)+epsilon$, with $mu_h$ the public marginal of $mu$. The additive error is paid once. In particular a fixed list of $2^384$ ratios accounts for probability less than $2^(-1417)+epsilon$ by #result-link("Theorem 40"). This conclusion uses the list's independence of the current draw. For a list chosen after seeing the ratio there is no such bound.

An observer allowed to stop after reveal can let delivery proceed only when the ratio belongs to $S$. Conditional on a delivery that observer can therefore obtain a law entirely supported on $S$. Exactness in the first row is a statement about *honest* control flow. Appendix Z gives a separate lower bound even for that case, comparing the public record with an independent ratio.

#pagebreak()
#heading(numbering:none)[References]
#let refitem(num, authors, title, publication, url) = block(breakable:false, width: 100%, above: 10pt)[
 #set text(size:10.6pt)
 #grid(columns:(23pt,1fr), [#text(fill:teal)[#num.]], [
 #authors #link(url)[#emph(title)]. #publication
 ])
]

#refitem(1,[R. Garg, D. Escudero, A. Polychroniadou, A. Takahashi and X. Wang.],[Thresholdizing Standardized FALCON Signatures],[IACR ePrint 2026/1300, pp. 3, 15, 17, 19–20.],"https://eprint.iacr.org/2026/1300")
#refitem(2,[P. Hough, J. Nguyen, C. Sandsbråten and T. Silde.],[Distributed Key Generation for NTRU],[IACR ePrint 2026/1854, §4.1, p. 18 and Theorem 4, p. 20.],"https://eprint.iacr.org/2026/1854")
#refitem(3,[C. Abou Haidar, D. Escudero, T. Espitau, C. Hoffmann, K. Takemure, M. Tibouchi and H. D. Vanegas Madrigal.],[Kettle: Short Post-Quantum Threshold Signatures from the HAWK Signature Scheme],[IACR ePrint 2026/2288, §2.6.1, pp. 7–8.],"https://eprint.iacr.org/2026/2288")
#refitem(4,[R. Bendlin, S. Krehbiel and C. Peikert.],[How to Share a Lattice Trapdoor: Threshold Protocols for Signatures and (H)IBE],[ACNS 2013, full version, pp. 9 and 24.],"https://eprint.iacr.org/2013/419")
#refitem(5,[Falcon team.],[Falcon: Fast-Fourier Lattice-based Compact Signatures over NTRU],[Specification v1.2 (2020), Algorithms 5–7.],"https://falcon-sign.info/falcon.pdf")
#refitem(6,[T. Pornin and T. Prest.],[More Efficient Algorithms for the NTRU Key Generation using the Field Norm],[PKC 2019, IACR ePrint 2019/015, Algorithms 3–4.],"https://eprint.iacr.org/2019/015")
#refitem(7,[T. Pornin.],[Improved (Again) Key Pair Generation for Falcon, BAT and Hawk],[IACR ePrint 2025/1239, 3 July 2025, pp. 1–3.],"https://eprint.iacr.org/2025/1239")
#refitem(8,[A. Bostan and R. Mori.],[A Simple and Fast Algorithm for Computing the N-th Term of a Linearly Recurrent Sequence],[arXiv:2008.08822, Algorithm 1.],"https://arxiv.org/abs/2008.08822")
#refitem(9,[T. Espitau, Thi Thu Quyen Nguyen, C. Sun, M. Tibouchi and A. Wallet.],[Antrag: Annular NTRU Trapdoor Generation],[ASIACRYPT 2023, IACR ePrint 2023/1335, §§3.1–3.3.],"https://eprint.iacr.org/2023/1335")
#refitem(10,[D. Catalano, R. Gennaro and S. Halevi.],[Computing Inverses over a Shared Secret Modulus],[EUROCRYPT 2000, extended version dated 21 March 2000.],"https://shaih.github.io/pubs/cgh00.pdf")
#refitem(11,[T. Pornin.],[Rust implementation of FN-DSA],[Revision #raw("0629bb118ebf"), key-generation sources #raw("gauss.rs"), #raw("lib.rs") and #raw("ntru.rs").],"https://github.com/pornin/rust-fn-dsa/tree/0629bb118ebf/fn-dsa-kgen/src")


#refitem(12,[M. Bros, C. Celi, P. Ciadoux and R. Perlner.],[Black-box validation of Falcon key generation under numerical instability],[IACR ePrint 2026/954, §4.2.2, p. 12 and §5.2, p. 18.],"https://eprint.iacr.org/2026/954")

#refitem(13,[D. De Almeida Braga, P.-A. Fouque, B. Lachguel and T. Prest.],[Toward a Secure Fixed-Point Implementation of the Falcon Signature Scheme],[IACR ePrint 2026/1531, Algorithm 2, p. 19.],"https://eprint.iacr.org/2026/1531")
#refitem(14,[M. Bektaş, E. Alkım, E. Ersoy and M. S. Gündoğan.],[ATMACA. Lattice-Based Threshold Signing for FALCON],[NIST Threshold Call Preview Talks, 6 October 2026, slides 10, 12 and 17.],"https://csrc.nist.gov/csrc/media/presentations/2026/tcpt3-2a1/images-media/tcpt3-2a1-slides-atmaca--m-bektas.pdf")
#refitem(15,[H. Davenport.],[On a Principle of Lipschitz],[Journal of the London Mathematical Society 26 (1951), 179–183.],"https://academic.oup.com/jlms/article-abstract/s1-26/3/179/853512")
#refitem(16,[N. Technau and M. Widmer.],[On a Counting Theorem of Skriganov],[arXiv:1611.02649, p. 1 and Theorem 1.],"https://arxiv.org/abs/1611.02649")
#refitem(17,[I. Damgård, V. Pastro, N. P. Smart and S. Zakarias.],[Multiparty Computation from Somewhat Homomorphic Encryption],[CRYPTO 2012, IACR ePrint 2011/535, representation of values and MACs.],"https://eprint.iacr.org/2011/535")
#pagebreak()
#heading(numbering:none, outlined:false)[References continued]
#refitem(18,[D. Rotaru and T. Wood.],[MArBled Circuits: Mixing Arithmetic and Boolean Circuits with Active Security],[IACR ePrint 2019/207.],"https://eprint.iacr.org/2019/207")
#refitem(19,[D. Escudero, S. Ghosh, M. Keller, R. Rachuri and P. Scholl.],[Improved Primitives for MPC over Mixed Arithmetic-Binary Circuits],[CRYPTO 2020, IACR ePrint 2020/338, §5.],"https://eprint.iacr.org/2020/338")
#refitem(20,[B. Schoenmakers and T. Segers.],[Secure Groups for Threshold Cryptography and Number-Theoretic Multiparty Computation],[Cryptography 7(4), 56 (2023), §§2–3, Protocol 1.],"https://doi.org/10.3390/cryptography7040056")
#refitem(21,[C. Gentry, C. Peikert and V. Vaikuntanathan.],[How to Use a Short Basis: Trapdoors for Hard Lattices and New Cryptographic Constructions],[Full version, Corollary 2.8.],"https://people.csail.mit.edu/cpeikert/pubs/trap_lattice.pdf")
#refitem(22,[T. Debris-Alazard, L. Ducas, N. Resch and J.-P. Tillich.],[Smoothing Codes and Lattices: Systematic Study and New Bounds],[arXiv:2205.10552, Theorem 4.17.],"https://arxiv.org/abs/2205.10552")

#refitem(23,[J. Bi and Q. Cheng.],[Lower bounds of shortest vector lengths in random NTRU lattices],[Theor. Comput. Sci. 560, 121–130 (2014).],"https://doi.org/10.1016/j.tcs.2014.10.011")
#refitem(24,[C. Sun, T. Espitau, J. Song, J. Han and M. Tibouchi.],[Generating Falcon Trapdoors via Gibbs Sampler],[IACR ePrint 2026/116, 12 May, Algorithm 2 and Heuristic 1, pp. 12–13.],"https://opencryptology.org/2026/116/versions/20260512T112848Z.pdf")

#refitem(25,[E. Carneiro and F. Littmann.],[Entire approximations for a class of truncated and odd functions],[arXiv:1309.1527, Theorem 2 and §2.],"https://arxiv.org/pdf/1309.1527")

#refitem(26,[D. J. Katz and C. M. van der Linden.],[Peak Sidelobe Level and Peak Crosscorrelation of Golay–Rudin–Shapiro Sequences],[arXiv:2108.07318, Definition 1.1.],"https://arxiv.org/pdf/2108.07318")
#refitem(27,[I. Benjamini, O. Gurel-Gurevich and R. Peled.],[On K-wise Independent Distributions and Boolean Functions],[arXiv:1201.3261, §6.3.1, equation (22).],"https://arxiv.org/pdf/1201.3261")
#refitem(28,[J. Hoffstein, J. Pipher and J. H. Silverman.],[The NTRU Signature Scheme. Theory and Practice],[p. 4, Remarks 1 and 2.],"https://citeseerx.ist.psu.edu/document?doi=a6b51319d46e56520ab00d57963a7a52b7913f4a&repid=rep1&type=pdf")
#refitem(29,[B. Green and T. Sanders.],[A quantitative version of the idempotent theorem in harmonic analysis],[Annals of Mathematics 168 (2008), 1025–1054, Theorem 1.3.],"https://annals.math.princeton.edu/wp-content/uploads/annals-v168-n3-p09.pdf")
#refitem(30,[T. Sanders.],[Bounds in Cohen’s idempotent theorem],[arXiv:1610.07092, Theorem 1.1.],"https://arxiv.org/pdf/1610.07092")
#refitem(31,[J. Mudge and H. L. Pham.],[Idempotents with small norms],[Journal of Functional Analysis 270 (2016), 4597–4603, Theorem 3.4.],"https://arxiv.org/pdf/1510.03535")
#refitem(32,[J. H. Conway and N. J. A. Sloane.],[Fast Quantizing and Decoding Algorithms for Lattice Quantizers and Codes],[IEEE Transactions on Information Theory 28 (1982), 227–232, §IV.],"https://neilsloane.com/doc/Me83.pdf")
#refitem(33,[J. Bi and L. Han.],[Lattice Attacks on NTRU Revisited],[IEEE Access 9 (2021), 66218–66222, Assumption 1 and Corollary 4.],"https://doi.org/10.1109/ACCESS.2021.3076598")
#refitem(34,[C. Peikert and A. Rosen.],[Lattices that Admit Logarithmic Worst-Case to Average-Case Connection Factors],[2007, Lemma 6.5.],"https://people.csail.mit.edu/cpeikert/pubs/ideal_lattices.pdf")
#refitem(35,[D. Karpuk, A.-M. Ernvall-Hytönen, C. Hollanti and E. Viterbo.],[Probability Estimates for Fading and Wiretap Channels from Ideal Class Zeta Functions],[2014, equations (42)–(44).],"https://arxiv.org/abs/1412.6946")
#pagebreak()
#heading(numbering:none, outlined:false)[References · continued]
#refitem(36,[T. Cochrane and C. Pinner.],[Using Stepanov’s Method for Exponential Sums Involving Rational Functions],[Author version, 2008, equations (1.5)–(1.7) and Theorem 1.1.],"https://www.math.ksu.edu/~cochrane/research/stepmix.pdf")
#refitem(37,[T. Cochrane and Z. Zheng.],[Exponential sums with rational function entries],[Acta Arithmetica 95 (2000), Theorem 3.1.],"https://matwbn.icm.edu.pl/ksiazki/aa/aa95/aa9515.pdf")
#refitem(38,[M. A. Bennett, G. Martin, K. O’Bryant and A. Rechnitzer.],[Explicit bounds for primes in arithmetic progressions],[Illinois Journal of Mathematics 62 (2018), 427–532, Theorem 1.2.],"https://personal.math.ubc.ca/~bennett/BeMaObRe-IJM-2018.pdf")

#refitem(39,[O. Bernard and R. Kučera.],[A short basis of the Stickelberger ideal of a cyclotomic field],[2021 preprint, Proposition 5.1.],"https://arxiv.org/pdf/2109.13329")
#refitem(40,[K. Yasunaga.],[Replacing Probability Distributions in Security Games via Hellinger Distance],[ITC 2021, Lemma 1.],"https://doi.org/10.4230/LIPIcs.ITC.2021.17")

#refitem(41,[R. Bendlin and I. Damgård.],[Threshold Decryption and Zero-Knowledge Proofs for Lattice-Based Cryptosystems],[TCC 2010, §4.3, proof of Theorem 3.],"https://doi.org/10.1007/978-3-642-11799-2_13")
#refitem(42,[G. Asharov, A. Jain, A. López-Alt, E. Tromer, V. Vaikuntanathan and D. Wichs.],[Multiparty Computation with Low Communication, Computation and Interaction via Threshold FHE],[19 January 2012, Lemma 1.],"https://cs-people.bu.edu/tromer/papers/tfhe-mpc.pdf")
#refitem(43,[D. W. Berry and H. M. Wiseman.],[Optimal States and Almost Optimal Adaptive Measurements for Quantum Interferometry],[Author version, equations (6)–(10).],"https://arxiv.org/pdf/quant-ph/0009117")
#refitem(44,[F. Farokhi and H. Sandberg.],[Ensuring Privacy with Constrained Additive Noise by Minimizing Fisher Information],[Author version, Corollary 1.],"https://arxiv.org/pdf/1808.09565")

#refitem(45,[E. Carneiro and F. Gonçalves.],[Extremal problems in de Branges spaces. The case of truncated and odd functions],[2014 author version, Propositions 5–6.],"https://arxiv.org/pdf/1412.1050")

#refitem(46,[R. Bendlin, I. Damgård, C. Orlandi and S. Zakarias.],[Semi-Homomorphic Encryption and Multiparty Computation],[EUROCRYPT 2011, §3.1.],"https://doi.org/10.1007/978-3-642-20465-4_11")
#refitem(47,[I. Damgård, M. Keller, E. Larraia, V. Pastro, P. Scholl and N. P. Smart.],[Practical Covertly Secure MPC for Dishonest Majority – Or: Breaking the SPDZ Limits],[ESORICS 2013, full version, §5.1 and Appendix D.1.],"https://eprint.iacr.org/2012/642")
#refitem(48,[C. Baum, A. J. Malozemoff, M. B. Rosen and P. Scholl.],[Mac’n’Cheese: Zero-Knowledge Proofs for Boolean and Arithmetic Circuits with Nested Disjunctions],[CRYPTO 2021, full version, Figure 1.],"https://eprint.iacr.org/2020/1410")
#refitem(49,[D. Rotaru, N. P. Smart, T. Tanguy, F. Vercauteren and T. Wood.],[Correction to: Actively Secure Setup for SPDZ],[Journal of Cryptology 39 (2026), 22, Figure 5.],"https://doi.org/10.1007/s00145-026-09574-9")

#pagebreak()
#heading(numbering:none, outlined:false)[References and provenance]
#refitem(50,[B. Letwin, V. Reis and T. Rothvoss.],[Strongly log-concave measures and lattices],[2026 preprint, version 2, Corollary 4.4, equation (4.6).],"https://arxiv.org/pdf/2610.29238v2#page=19")
#refitem(51,[R. Coulangeon and G. Nebe.],[Slopes of Euclidean lattices, tensor product and group actions],[arXiv:1806.04984v2, Lemma 1.4 and Theorem 1.5.],"https://arxiv.org/pdf/1806.04984#page=5")
#refitem(52,[W.-K. Chen, N. Dafnis and G. Paouris.],[Improved Hölder and reverse Hölder inequalities for Gaussian random vectors],[Author version, Theorem 1(i).],"https://arxiv.org/pdf/1306.2410")
#refitem(53,[NIST.],[Digital Library of Mathematical Functions],[§5.15, equation 5.15.1, series for the trigamma function.],"https://dlmf.nist.gov/5.15.E1")

#refitem(54,[A. Prékopa.],[Sharp Bounds on Probabilities Using Linear Programming],[Operations Research 38 (1990), 227–239.],"https://doi.org/10.1287/opre.38.2.227")
#refitem(55,[R. Peled, A. Yadin and A. Yehudayoff.],[The Maximal Probability that k-wise Independent Bits are All 1],[Random Structures and Algorithms 38 (2011), 502–525. See also arXiv:0801.0059, Theorem 2.2.],"https://arxiv.org/pdf/0801.0059")

#refitem(56,[V. Hwang.],[Formal Verification of Emulated Floating-Point Arithmetic in Falcon],[IACR ePrint 2024/321, version archived 1 March 2026.],"https://opencryptology.org/2024/321/versions/20260301T024822Z.pdf")
#refitem(57,[Q. Dao.],[NTRU Equation Solver for Falcon Key Generation],[VCVio source, #raw("LatticeCrypto/Falcon/Concrete/NTRUSolver.lean"), consulted 17 December 2026.],"https://github.com/Verified-zkEVM/VCVio/blob/main/LatticeCrypto/Falcon/Concrete/NTRUSolver.lean")

*Source editions.* EPrint and arXiv entries identify preprints. Reference 14 is a presentation and references 11 and 57 identify software. The artifact guide gives the SHA-256 digests of the eight PDFs used for the closest construction comparisons.

*Research provenance.* Fable, Max, Neon and Sol are project labels for AI-assisted research contributions. This account builds on the earlier LAMB-E construction, its reference port and unpublished drafts. The adjoint masks, private correction, exact public solver, Gram estimate, record simulation, share projection and denominator witnesses have earlier versions there. A separate research memorandum by Fable proposed the two tent kernels, the fixed-threshold residue analysis, the scalar obstruction and the first bound of Theorem 3. A second Fable note suggested indexing public search by proposal start and combining two counts by zero sets. A third suggested keeping the key and solving privately at exhaustion. A proposal-rate note suggested the dual ideal and the split into exceptional coordinates. A subsequent note posed the continuous comparison problem in Appendix N and suggested exponential tilting. A per-coordinate fourth moment from that note cannot justify a joint transfer. Appendix O uses an independent estimate based on a truncated exponential and a mixture of Gaussian transforms. The range studies grew out of two further handoffs on the inverse sum and the zero character. They suggested the ordinary local inverse argument, the use of linear modulations and truncating the orthogonal shift in Appendix V. We derive the comparison there from a tilted density bound and lattice moments. A further handoff supplied the four orbits, tilted law, interpolation nodes and two-root comparison of Appendix Y. We verified them using separate ring, integration and interval calculations. Max provided the representative-tail argument in Appendix AF, the square used for the signed output, the two-copy moment construction and the approach by transverse moments. The proof in Appendices AG–AN uses these ideas with a random spectral representation for high modes, a real-frequency shift and a simultaneous bound for the nonconstant terms. Neon independently examined the earlier acceptance targets. Sol contributed the Lean developments in §§12.5–12.7, including the field correction, mask geometry and finite probability comparisons. These extend the finite security and acceptance lemmas in #raw("LambeTent"). This attribution does not establish priority or external peer review.
#pagebreak()
#heading(numbering: none)[Appendix A · Public success without a rate assumption]
The following refinement uses the exact public fallback of the earlier LAMB-E mathematical analysis. It gives a useful lower bound for a *good* proposal. It does not give the overall rate of good proposals. The protocol can run this deterministic routine alone or after a bounded fast path that checks both the identity and the size limit. The T2 reference uses the exact routine alone.

*Exact fallback.* For kept points $a,b$ with coprime norms use integer extended gcd and integral adjugates to obtain $a x_0+b y_0=1$. Put $H=a a^*+b b^*$ and subtract $k(b,-a)$, where
$ k=rnd((x_0 b^*-y_0 a^*)/H). $
Use the norm and adjugate of $H$ and signed integer division. The resulting pair satisfies $x=a^* /H+c b$, $y=b^* /H-c a$ for $norm(c)_infinity<=1/2$, by substitution. If every embedding of $H$ is at least one, the sum of the squared Euclidean norms of the first terms is at most one by Parseval. With $m=2^26-4151$ we therefore have
$ norm(x)_1+norm(y)_1<=sqrt(2n)+n^2 m<2^44. $
The search tests all pairs in arrival order. Pairing by parity below is only a proof device.

#claim("Proposition 6 · Public acceptance")[In the uniform mask experiment with this fallback the ring search succeeds with probability greater than 0.999980. The finite honest late computation succeeds with probability greater than 0.98290 for every good proposal entering it.]

*Proof.* Write $B=2m$. A uniform kept polynomial has independent uniform coefficients in $I(m)$. Its norm is even precisely when the coefficient sum is even, since modulo two the only distinct factor of $X^512+1$ is $X+1$. This parity is fair. Condition separately on the parities of two independent points, at least one odd. We bound the chance of a common odd prime divisor of the norms or an embedding of $H$ below one by $q_0=0.015$.

For odd prime $p$, the roots modulo $p$ in the algebraic closure have order 1024. Their orbits under the Frobenius map have size $f="ord"_1024 (p)$, a power of two at most 256 (square odd residues repeatedly modulo 1024). Indeed the first return occurs when $p^f=1 mod 1024$, and the orbit polynomial is fixed by Frobenius and is minimal. Thus there are $512/f$ distinct irreducible factors. A norm is divisible by $p$ exactly when multiplication in the quotient modulo $p$ is singular, which means at least one such factor divides the point.

For a fixed factor the first $f$ coefficients are determined modulo $p$ by the others. With parity prescribed, the first $f-1$ are still free and the last has $B/2$ choices of stride two. The chance is at most $(1/p+2/B)^f$. Without parity the analogous bound is $(1/p+1/B)^f$. The two points may hit different factors, so square the full single-point union bound.

#heading(level: 2,numbering:none)[Prime sums and disjoint pairs]
For $p<=B$ split the sum by residue degree. All numerical inequalities here use the rational expressions in the accompanying checker.

+ For $f=1$, put $p=1024k+1$, $K=floor(B/1024)$. Sum $(512/p+1024/B)^2$ over primes of this form for $1<=k<=128$ by trial division. Bound the remaining sum by $1/512+10 dot 1024/B+K(1024/B)^2$. The square term in $1/k$ uses the integral from 128 to infinity. Ten dyadic blocks bound the harmonic sum because $K<128 dot 2^10$.
+ For $f=2$ the smallest possible prime is at least 1535 by testing odd integers below that limit. The sum is at most $256^2 3^4/(3 dot 1534^3)$ by integration.
+ For $f=2^r>=4$, take $a_r=2^(10-r)-1$. Factoring $p^(2^r)-1$ into successive differences of squares gives valuation $v_2 (p-1)+v_2 (p+1)+r-1$. One of the first two valuations is one, so $p>=a_r$. Charge four times the unconditional probabilities for the parity conditioning. Summing the decreasing powers from $a_r$ by a first term and integral gives
$ 4 sum_(r=2)^8 (512/2^r)^2 (2/a_r)^(2^(r+1)) (1+a_r/(2^(r+1)-1)). $

For $p>B$ condition first on the point of odd norm. Its norm is nonzero and at most $(512m^2)^256<B^579$ by Parseval. At most 578 such primes can divide it. Given the parity, any single prescribed residue for one coefficient of the second point has probability at most $2/B$. The union charge is at most $578 dot 1024/B$. At a fixed embedding, modulus below one restricts the constant coefficient to an interval of length at most two with open ends. Each point has probability at most $4/B$ even given parity. Add $256(4/B)^2$ for the two points over conjugate pairs. The combined sum is below $q_0$.

Presample the first 16 kept points and condition on their parity vector. With $j$ odd points one can form $min(j,8)$ disjoint pairs each including an odd point. First match odd with even, then pair remaining odds. Distinct pairs remain independent conditional on that vector. Failure of all inspected pairs implies failure on these pairs. Writing $T(l,k,p)=pr["Bin"(l,p)>=k]$, the ring success probability is at least
$ (1-T(24,9,1-pi)) (1-2^(-16)sum_(j=0)^16 binom(16,j) q_0^(min(j,8)))>0.999980. $
This uses independence of the keep coins and the conditional uniform points. If all 16 parities are even, no pair passes the norm test. This alone costs $2^(-16)$ on the presampled points.



#heading(level:2,numbering:none)[Scalar success and the late stage]
There are $L=31 dot 2^3596$ consecutive possible scalar values given a keep. Six independent kept values fail the gcd test only if some prime divides all six, with the all-zero outcome included at two. Any nonzero value has magnitude below $L$. Two contributes $2^(-6)$. For odd primes through 100 use $(1/p+1/L)^6$. The remaining contribution is at most $64/(5 dot 100^5)$ by integrating $(2/x)^6$ from 100. Subtract these three contributions from one and multiply by $1-T(12,7,1/32)$ for the scalar success lower bound. Multiplying by the ring bound and $1-w_0$ from Theorem 5 gives greater than 0.98290. Here $w_0<2^(-134)$ by the two-sided estimate in §11. The rational computation is in #raw("experiments/availability.py"). The calculation concerns late success given a good input. It says nothing about how often the proposal is good. $square$

#heading(numbering:none)[Appendix B · Spending less on the two lifts]
#claim("Proposition 7 · Average before disclosure")[In Theorem 3 with the exact public solver the distance is bounded by
$ 64 L_1+16 L_(12) +16 g_0 < 2^(-135.79), $
where $L_1,L_(12)$ below bound one first lift and two lifts of the same proposal. The late mask charge is $g_0=3(d_r+epsilon_r)+7(d_s+epsilon_s)$.]

*Proof.* Charge reached transitions of the uniform comparison $U$. Per good grant, consecutive disjoint pairs of raw ring draws certify success independently with probability at least $pi^2 (3/4)(1-q_0)>2/3$ by Appendix A. Both keep, at least one norm is odd and the pair passes. Even if consumption ends before such a pair, the number of draws is bounded by twice the first successful pair index on the presampled list. Thus the expectation is at most three. Six scalar keeps take mean $6 dot 32/31<7$ before any other stopping rules. These are bounds conditional on reaching a good grant, before its fresh masks. The stopping lemma gives the term $16 g_0$.

For the lifts consider the integer evaluations $s_j,t_j$ of $f,g$ at the $n$ roots modulo $q$. Each nonconstant column of the evaluation matrix has sum $n q/2$. Indeed for $1<=i<n$ there is an $n$th root of unity $z$ with $z^i=-1$ since $gcdop(i,n)$ divides $n/2$. Multiplication by $z$ permutes the roots and pairs each nonzero column value with its negative. The constant column has sum $n$. Thus
$ sum_j abs(s_j)<=n q norm(f)_1/2, quad sum_j abs(t_j)<=n q norm(g)_1/2. $


#heading(level:2,numbering:none)[The first vector is fresh, the last may be selected]
On entry into the first vector of a good proposal, fix the proposal and the public blinder acceptance pattern. No blinder value has been exposed. At each root $s_j$ is nonzero modulo $q$. As $r$ ranges uniformly through the nonzero residues, so does $r s_j mod q$. The average signed quotient is $(s_j-1)/2$, by subtracting the average residue and dividing by $q$. All quotients have the same weak sign. Their mean absolute value is at most $(abs(s_j)+1)/2$. Apply the interval coupling of §8 to the whole vector *before* the first coordinate. Set
$ A=q/2^177, quad B=(q-1)^2/2^189, quad H=2935. $
The cost is at most $n(A norm(f)_1+2^(-176))<=L_1=n(A H+2^(-176))$.

By the last opening, a scheduler may have selected the proposal using the first vector. Use a bound for every blinder in the second charge. The magnitude of a quotient is at most $(q-1)^2 abs(t_j)/q+1$. Thus the charge is at most $n(B norm(g)_1+2^(-188))<=L_2=n(B H+2^(-188))$.

To combine these estimates, first express the stopping bound as an expectation of the sum of the two displayed proposal-dependent charges, each multiplied by its own reach indicator in $U$. In the first summand we have already integrated over the fresh blinders at entry. We do not condition this integration on reaching the second vector. Inside the upper expectation we can now group the charges pathwise. For any proposal charged twice,
$ norm(f)_1^2+norm(g)_1^2<=n dot 16822<H^2. $
Its combined charge is therefore at most
$ L_(12)=n(H sqrt(A^2+B^2)+2^(-176)+2^(-188)). $
There are at most 80 first charges and at most 16 matched second charges, each with a first. Since $L_(12)>=L_1$ this gives at most $64 L_1+16 L_(12)$, as claimed. $square$

The same proof gives this lift charge with other public solvers if the mask term uses the original 24 and 12 caps. A calculation averaging the second blinder conditional on a late release would need an additional independence argument. None is used here.

#heading(numbering:none)[Appendix C · A strict resource profile]
In §3 limit each attempt to 1,024 blinder trials, consuming an early failure if 512 successes have not occurred. This is a public decision on fresh randomness. Its probability is $T(1024,513,1/4)<2^(-218)$. Both experiments implement this outcome. No statistical error is charged for an identical public stop. It is independent of the eventual blinders and proposal, so the honest law proof is unchanged. Use the exact public solver and the parity table sampler. Each session can start at most 80 attempts. With 64 early failures the session ends and has used at most 16 grants. With at most 63 such failures it can instead use 16 grants and one terminal stop or refusal. The enrolment bound remains 4,176. A further limit of 1,500 per session cannot bind.

The upper bound on converted words is now deterministic,
$ C_"max"=15118528+4176(1024-2048/3)=16543936. $
This conservative ceiling uses the same 4,176-start envelope as §8. One can further bound the starts by $64 dot 64+16=4112$ because a terminal pre-grant stop or refusal excludes a 64th early failure in that session. Subtracting $64(1024+1024+930)$ gives 16,353,344. We use the larger ceiling throughout. With at most two charged openings per word, $33087872<40000000$. Count before release, including concurrent and interrupted commands. Theorem 4 still meets the target at $epsilon_0=2^(-123)$. Messages and MAC checks can be more numerous.

The simulator needs no rejection sample conditioned on a successful attack or a successful public pair. In $U$ it draws the full power-of-two boxes and censors them. Every dummy classification uses bounded integer operations, and all coin loops are bounded. Thus its own work excluding the observer and ideal calls is strictly bounded. The ideal draw from $mu$ remains a functionality call. This distinction matters when an efficient reduction must generate auxiliary ideal keys on its own.



#heading(numbering:none)[Appendix D · What one uniform kernel can reveal]
For comparison replace only the scalar kernel by one uniform draw on $I(2^(7262-s))$. We work with the exact rounding experiment of §7. Put $D_0=a^2+(b')^2$, $Z=2^(7263-s)=Q D_0+R_0'$ by Euclidean division and $lambda_0=R_0'/D_0$. Use $W=2^3600$, $C_s=I(W-2^3595)$, $beta=a+b'$ and $iota=a (b')^(-1) mod D_0$. Assume coprimality. Odd norms give $D_0=2 mod 8$. When $D_0>2$ the period is incomplete and $2^74<=Q<2^75$. When $D_0=2$ the period is complete.

#claim("Lemma 8 · Two levels away from the boundaries")[Let $S$ consist of the $R_0'$ consecutive residues starting at $-Z/2$. For $c in C_s$ and every fixed threshold,
$ 2W pr[gamma=c ∣ tau]-1=(frac(N_tau (c),D_0)-lambda_0)/(Q+lambda_0), $
where $N_tau (c)$ counts offsets $e in cal(E)_tau$ with $e_2+iota c in S$ modulo $D_0$. Except at most $6.15(abs(C_s)/sqrt(D_0)+1)$ points of $C_s$, the count is either zero or $D_0$.]

*Proof.* The residue masses are $(Q+bold(1)_S)/Z$. Substitution in Theorem 1 proves the equality. The second projection of the offset cell has length $beta$ with open ends, since the row $(-b',a)$ has strictly opposite signs. Its integer entries fit in a window of $beta$ consecutive integers. Its translate can meet both arcs only if the window straddles one of two boundaries. For each boundary this confines $iota c$ to an arc of at most $beta-1$ residues.

The pairs $(c,y)$ with $y=iota c mod D_0$ form the image of the integral matrix in §4 by the fibre description. Its columns are orthogonal of length $sqrt(D_0)$. Lift each boundary arc to a single interval. Disjoint open discs of radius $sqrt(D_0)/2$ around the lattice points in the resulting rectangle fit in a rectangle with each side increased by $sqrt(D_0)$. Using $beta<=sqrt(2D_0)$ and dividing by the disc area gives at most
$ (4/pi_"circ")(abs(C_s)/sqrt(D_0)+1)(sqrt(2)+1) $
per arc, where $pi_"circ"$ is the circle constant. Double this and use $8(sqrt(2)+1)/pi_"circ"<6.15$. $square$


#heading(level:2,numbering:none)[Scope of the obstruction]
#claim("Lemma 9 · A conditional lower bound")[If $min(R_0',D_0-R_0')>=2sqrt(2D_0)+1$, the maximum absolute deviation in Lemma 8 is
$ max(lambda_0,1-lambda_0)/(Q+lambda_0) >= 2^(-76). $
For a single censored observation at any fixed thresholds, without the arc-length hypothesis, the variation from censored uniform is at least
$ 31/64 max(0, 1-6.15(1/sqrt(D_0)+1/abs(C_s))) min(lambda_0,1-lambda_0)/(Q+lambda_0). $]

*Proof.* For an arc of length $r$ the integer shifts that place the entire window in it form an interval of $r-beta+1$ consecutive integers, when $r>=beta$. Their span is $r-beta>=sqrt(2D_0)$ under the hypothesis. The span of $C_s$ is also at least $sqrt(2D_0)$ since $D_0<2^7189$. The closed rectangle contains a disc of radius $sqrt(D_0/2)$. The lattice of Lemma 8 has covering radius exactly this value by its orthogonal basis, so a kept integer realises that level. Apply the argument to both arcs. The formula and $Q+1<=2^75$ give the first claim. For the second, sum half the absolute discrepancies at the non-straddling points only. Their fraction is bounded by Lemma 8 and $abs(C_s)/(2W)=31/32$. $square$

In particular, on the first concrete key of §12 the integer inequality for both arc lengths holds and $0.317<lambda_0<0.319$. It suffices to raise the two stated norms to the 32nd power, form $D_0$ and divide $2^(74+"bitlength"(D_0))$ by it. The claim concerns a fixed proposal and the indicated comparison. It does not prove a lower bound averaged over proposals, against every simulator, or after hiding the proposal and releasing only a public key. A pointwise defect at some outputs does not have these implications. No impossibility of obtaining a stronger theorem for another protocol is asserted.


#heading(numbering:none)[Appendix E · Pointwise control after delivery]
#claim("Theorem 10 · Honest law with the exact solver")[For the honest session in §11 with Appendix A’s solver, the key law $nu$ conditional on delivery has exactly the support of $mu$, and at every key there
$ abs(nu(k)/mu(k)-1)<2^(-141.36), quad abs(mu(k)/nu(k)-1)<2^(-141.36). $
Moreover $tv(nu,mu)<2^(-143.36)$. The same bound holds for the key or failure symbol compared with an independent parent key at the actual delivery probability.]

*Proof.* Fix a good proposal $k$ and condition on reaching its late procedure without selection on the masks. The stopping lemma from §8 and the two expected counts from Appendix B give
$ abs(p(k)-p_0)<=g_0=3(d_r+epsilon_r)+7(d_s+epsilon_s)<2^(-142.39). $
No lift charge is needed because honest choices use only their residues. The uniform comparison probability $p_0$ exceeds $p_*=0.982$ by Appendix A. In particular every good proposal has positive probability to finish. With $p_"av"=bb(E)_mu p(K)$, the cancellation identity in §11 gives $nu(k)/mu(k)=p(k)/p_"av"$. Both quantities in the quotient exceed $p_*-g_0$ and their difference is at most $2g_0$. Hence both relative errors are at most $2g_0/(p_*-g_0)$.

For the variation use the second moment around the constant $p_0$,
$ bb(E)_mu abs(p(K)-p_"av") <= sqrt(bb(E)_mu (p(K)-p_0)^2) <= g_0. $
Divide by $2 p_"av"$ and substitute the same lower bound. Mixing the two laws with the same failure atom multiplies the distance by the delivery probability. This proves the last assertion without a lower bound on that probability. $square$

The pointwise result uses the public solver only through a common lower bound and expected counts. It includes all good keys, whatever the odd divisors of their Gram coefficients or the size of their resultants. This is a property of the output law. No key-independent late-success probability is assumed.
#pagebreak()
#heading(numbering:none)[Appendix F · Replaying the successful prefix]
The comparison in §8 charges every granted attempt. Here we prove a second theorem which charges only the first success in a complete local session record. It handles policies under which one reservation can cover many late retries. It also gives a simulator with the *exact marginal law* of the original pre-reveal transcript. The proof never asks this simulator to sample conditioned on success.

#heading(level:2,numbering:none)[Three policies]
Use the arithmetic interface, classical adversarial scheduling and static corruption of §3, the exact public fallback of Appendix A and the blinder cap of Appendix C. Enforce a public limit of 1,500 starts per session, at most 64 sessions, and a stop before exceeding 40,000,000 charged masked openings per enrolment. The last stop uses a counter of fixed public command costs, independent of private data given the public history. Reserve the cost before executing a command. All these stops and delivery decisions must be the same functions of the exposed prefixes and external choices in both worlds. The following policies suffice.

+ Use the rule of §3. Each granted attempt consumes a slot. Both ways of counting the 64 failures are allowed. The limit of 1,500 starts is redundant.
+ Reserve one of 16 slots on the first entry into the ring search of a session. Retain it across retries, never returning it even on abort. Allow up to 64 starts per session. No future success is announced on reservation. At the simulated successful attempt the session can request one private sample. Delivery ends this session only.
+ For a single delivery, sample privately at session start, with at most one private key per session. Before the first key-dependent root disclosure of the last step, atomically check and increment a durable counter allowing at most 17 reveals, including ultimately aborted ones. No root of the public key is disclosed and no delivery is allowed before this check passes. After the first delivery forbid new starts, reveals and deliveries. An aborted session cannot resume. This policy has no reservation before ring search.

In each case use an independent $mu$ key for each ideal sample and admit the corresponding honest resource failures. Honest parties agree on the session name, openings, delivery state and all counter updates. In particular a refused operation cannot leak a partial result. A scheduler may interrupt before or after any allowed message, including between coordinates of a released vector. This rule requires an atomic decision to reveal *before* any such coordinate.

#claim("Theorem 11 · Successful records")[For each policy, any $N>=2$, any fixed proper coalition and any finite session bound $M$, there is a straight-line simulator with interaction distance at most
$ M e_"rec", quad e_"rec"=2(g_0+L_1)/0.982+L_2 <2^(-139.90). $
At $M=64$ this is below $2^(-133.90)$. To vary $M$ change only the session limit. The observer may be quantum with the classical interface of §3. The simulator’s own work is bounded under the caps. A version with unbounded retries and finite mean work is given below.]


#heading(level:2,numbering:none)[A comparison on a single attempt]
*Proof.* First ignore the external controls and run one attempt locally to completion. Record all public data up to but excluding the last root disclosure in $T$, including any public command schedule and success flag. For analysis only include the full proposed key $K$ on good inputs. Condition on a good proposal and enough blinders. This conditioning does not fix a public arrival pattern for the accepted attempts. The blinder acceptance bits have the same independent-of-key distribution under each experiment given enough blinders. The conditional key distribution is $mu$.

Let $P$ be this law of $(K,T)$ in the actual hybrid, $U$ the law with the replacements of §8 and $A$ the event of reaching the final reveal under uninterrupted local execution. Here a subscript $A$ denotes conditioning. By the stopping lemma, Appendix B and the absence of the last lift from the prefix,
$ tv(P,U)<=g_0+L_1. $
Indeed the bound holds for each good proposal before averaging. Both success probabilities exceed $p_*=0.982$ by Appendix A. For any two laws $P,Q$ giving $A$ positive mass,
$ tv(P_A,Q_A) <= tv(P,Q)/max(P(A),Q(A)). $
If $P(A)>=Q(A)$, take an event $B subset.eq A$ on which the positive discrepancy of the conditioned laws is attained. Its difference is bounded by $(P(B)-Q(B))/P(A)$ by decreasing the subtracted probability. Interchange the laws for the other order.

For a law $V$ on $(K,T)$ let $Pi V$ keep the marginal of $T$ and attach an independent $mu$ key. This is a common randomised map. In $U$ the conditional success law satisfies $U_A=Pi U_A$. Therefore
$ tv(P_A,Pi P_A)<=2 tv(P_A,U_A)<=2(g_0+L_1)/p_*. $
The conditioning cost involves only the late-stage lower bound. It has no factor inverse in the probability of a good proposal. In particular we may replace the key in the *actual* successful prefix without a procedure to sample a conditional transcript.

#heading(level:2,numbering:none)[The simulator and the entire enrolment]
Presample independent lists of attempts for every possible session, even those never started. Cut each list at its first local success or its fixed attempt limit. This local operation ignores every reservation, start decision, early-failure cap, delivery rule and opening counter. These controls are applied only during playback. Conditional on the first success index the earlier failures have their own actual law, and the successful record is independent of them with law $P_A$. Indeed if the single-attempt law splits into failure and success subprobabilities $F,S$, the record of first success at $j$ has measure $F^(⊗ (j-1)) ⊗ S$. Both comparisons retain its mass, use the identical normalised failed prefix, and change only the last conditional factor. Only good proposals with enough blinders can succeed, so the prior conditioning used to define $P$ does not change $P_A$. A record with no success needs no substitution.

The simulator simply executes those finite local attempts with dummy inputs from the proposal law, retaining even the last pre-reveal transcript. It discards the dummy key. The ideal private sample is obtained when specified by the policy. For the first policy the failure or sample request is determined from the local attempt under continuation. The simulator makes no disclosure of that decision to the observer before the simulated messages supply it. It forwards any abort and honours all refusals. It uses the ideal public key to generate the last root lifts with fresh uniform quotients. Thus in complete records it implements $Pi P_A$ in place of $P_A$. A sample obtained earlier than needed is independent and unused samples marginalise out. No attempt is resampled. This proves exact simulation of the prefix up to the first release of public-key information, including failed or interrupted sessions.

The final release still needs comparison. Conditional even on the original success record and its blinders, replacing that lift costs at most $L_2$ by Appendix B. After the replacement it is a common operation given the public ratio. Each stack thus costs at most $e_"rec"$. A telescoping replacement of the $M$ independent stacks costs at most $M e_"rec"$. Truncation, interleaving, controllers, all allowed later uses, and the observer’s quantum instruments are common operations on these stacks. In particular precomputing a refused or interrupted record spends no live grant. This proves the distance claim.

The simulator’s finite work follows from the caps, the parity sampler and the deterministic solver. Each integer adjugate has polynomial bit length by the determinant bound, and can be evaluated by exact elimination, with intermediate reduced fractions given by ratios of minors. It never needs a sampler for the success-conditioned public process. An exact private $mu$ draw still belongs to the ideal service. $square$


#heading(level:2,numbering:none)[What can be selected before a reveal?]
There is also a relative statement in the *exact comparison* $J$ of §8. Here the two lifts are idealised and the rounding is exact. For each good key, on any fixed successful transcript including thresholds, multiply the relative bounds of Theorem 1 and §7. There are at most 16 kept ring draws and eight ring rejections, six kept scalars and six scalar rejections. Against the uniform tape the likelihood is in $[1-w,1/(1-w)]$ for
$ w=(16+8 dot 32)epsilon_r+(6+6 dot 31)epsilon_s. $
The public tests are identical on this path. For a fixed successful prefix the conditional key mass divided by $mu(k)$ is the likelihood divided by its average under $mu$. Hence it lies in $[(1-w)^2,(1-w)^(-2)]$.

This applies at the choice to reveal a successful session. Presample the complete records. Conditional on the selected record’s transcript, its failed predecessors and all other stacks, any scheduling or selection event that uses no further information about its key is common. The same bounds survive averaging with the resulting nonnegative weights. This covers arbitrary finite numbers of earlier aborts, and an almost surely finite first selection by summing the disjoint selection indices. It applies only before the selected key’s first public-key disclosure. The finite arithmetic comparison remains additive on the joint event. Conditioning on a very rare choice may magnify that error.

#tab((1fr,29%,31%),
 [Comparison],[Source of its cost],[What may vary],
 [Capped grants, §8],[Every reached good mask],[Any public solver with the checks of §6],
 [Successful records],[At most one success per stack],[Retry and counter rules, with the exact solver],
 [Pre-reveal likelihood],[One exact successful tape],[A selection without the chosen public key])

With a ceiling of 40,000,000 elementary charged openings and $M=64$, Theorem 4’s transfer argument gives
$ M e_"rec"+40000000 dot 2^(-147)+2^(-123)<2^(-121.24). $
The last term is an assumed residual allowance. Count elementary charges before each operation including interruptions. The bound is conditional on the cost controller and emulation guarantee.

#heading(level:2,numbering:none)[Extensions of the record argument]
*One session and unbounded retries.* The proof of Theorem 11 used a fixed local attempt limit to obtain strict simulator time. In the arithmetic hybrid alone one can remove the attempt, blinder and conversion limits. Use the exact public fallback and retain the same mask caps within every attempt. The per-attempt success probability is at least $0.982$ times the proposal probability of the five predicates. This is positive by §12. The probability of no success in $t$ uninterrupted attempts is therefore at most $(1-0.982 p_g)^t$ for this positive proposal probability $p_g$. The geometric blinder sampler terminates almost surely as well.

The first-success factorisation is a countable probability law. For a list cut after $t$ attempts the failed prefix and the single successful factor admit the same comparison. The geometric blinder pattern is a countable independent mixture on good inputs, and conditioning on each completed pattern gives the same estimates. Couple each full stack with its truncation by using the same lists. In either world a change requires that some list have no success through $t$. Its probability is at most $M(1-0.982 p_g)^t$. This tends to zero uniformly over tests, even after the external controls. Passing to the limit gives the same inequalities for any finite $M$, including $M=1$.

Each attempt has finite mean cost $c$ since its only unbounded loop needs at most 512 geometric waits of mean $4/3$ and all other local operations have fixed bounds. Reaching the next attempt is independent of its fresh cost. Summing expected costs over the lists gives at most $M c/(0.982 p_g)$ for the simulator’s local work, up to fixed per-session overhead. This supplies no useful run-time estimate, bounded-time sampler or finite conversion ceiling.

*Sample at session start.* Fix an enrolment identifier, fresh session identifiers and arbitrary public limits $M,R$. On a joint start check that fewer than $M$ sessions began and fewer than $R$ earlier sessions ended after reveal without delivery. When admitted, the ideal service samples from $mu$, announces that a key was sampled, and keeps it private. The simulator emits the unbounded-retry prefix just analysed. Only when the local record is successful and reveal permitted does it ask for $h$. The adversary can still abort. Delivery releases $h$ to the honest parties and places the key under fresh handles. Abort erases any undelivered key. Commands of other sessions cannot address those handles. A session never restarts under the same identifier. This is the same comparison, with the start, sampled, reveal, deliver and abort signals all included. A single-session comparison has cost $e_"rec"$ and any finite collection has cost at most $M e_"rec"$, including when other classical arithmetic commands run concurrently in disjoint namespaces.

For clarity, let $P$ and $Q$ be the hybrid and simulated probabilities of any event on the transcript, private success key and abort point. The private key is included only as a mathematical variable, drawn on the presampled stack when appropriate. Thus for a single session and any $rho>=1$,
$ P<=rho Q+e_"rec", quad Q<=rho P+e_"rec". $
For the full execution these also hold with $rho^M$ and $M e_"rec"$, including earlier failures and the final measurement. One may take $rho=1$ in these additive inequalities. This does not assert equal point probabilities for transcripts. The pre-reveal likelihood estimate above is a separate statement about $J$. All honest parties receive the same checked outputs. The corrupt parties’ only influence in this hybrid is scheduling and abort. Thus the entire adversary and environment can be a single interactive observer, possibly unbounded, in the preceding comparison. No computational assumption is used here.

A start-time test alone can allow all 64 sessions to start while the number of previous revealed aborts is zero and subsequently all to reveal. An atomic reservation or reveal test is essential for any smaller exposure count. The work bound for the unbounded-retry version is in expectation. No strict polynomial-time or finite conversion guarantee for that version follows.


*Additional deterministic tests.* Suppose one adds fixed private predicates of the proposal or its canonical completion, revealing their decision bits in a fixed order and stopping on failure. Assume positive mass of the resulting good set. Tests on the completion run only after exact correction. Replace $mu$ by the parent conditioned on these predicates. On good proposals each additional decision is constant. Bad proposals are replayed exactly and never deliver. Consequently the argument of Theorem 3 goes through without a new mask or likelihood term. For Theorem 11 the conditional successful record again has all extra decision bits fixed, so its proof is unchanged. For unbounded retries use the smaller positive proposal probability and assume finite mean evaluation cost for the predicates. The comparison requires bounded predicates in the strict version. It excludes hidden effects on messages, scheduling, timing or controller state.

Similarly a fixed private computation of auxiliary handles from the delivered key and public coins can be postponed until delivery if its evaluation cannot change any message or decision before then. This is common postprocessing. These statements give no implementation bound for extra gates. They do not verify any proposed signing-specific predicates, hidden-state requirements, or auxiliary outputs.

#heading(level:2,numbering:none)[Exact sampling still leaves dependence]
Take one honest delivery with recovery (Appendix K). Let $P_k$ be the law of its two vectors of integer openings given the full key $k$, including $f,g$. For *any* family of laws $Q_h$ depending only on the public ratio,
$ bb(E)_(k tilde mu) tv(P_k,Q_(h(k))) > 2^(-155.05). $
This lower bound concerns a joint law *including the hidden key*. It gives no positive lower bound for a test seeing only public data.

*Proof.* Negate all four polynomials. This preserves $mu$ and $h$ by Appendix H. The triangle inequality bounds twice the left side below by $bb(E)_mu tv(P_k,P_(-k))$. In this honest comparison delivery does not select the blinder values or lift masks. Condition on the first residues, independent uniform nonzero for either key. If a blinder is $r$ at one root, it is $q-r$ under the negated key. With $b$ the least positive inverse of that residue, the two integer progressions shift by exactly $s$ and $b t$ steps, where $s,t$ are §3's evaluations. The conditional distance is one minus the product of the overlap fractions, since the masks are independent uniform. Distinct conditioning vectors have disjoint supports.

Let $a$ sum $abs(s)2^(-175)+b abs(t)2^(-188)$ over roots. By the first two union terms the distance is at least $a(1-a/2)$, and $a<2^(-139)$ by §8. Average $b$ to $q/2$. Now average over the 1,024 opposite shifts on $f,g$ of Appendix H. At a root, a nonzero residue ranges over a coset of the order-1,024 subgroup. Summing the absolute centred representatives gives at least 2,982,866 per coset by enumeration of the twelve cosets. The ordinary evaluations can only be larger in absolute value. All 512 residues of $f$ and at least 248 of $g$ are nonzero, by the determinant argument of Theorem 17. Hence the left side is at least
$ (1-2^(-140)) 2982866/2048 (512/2^175+248q/2^189)>2^(-155.05). quad square $


#heading(numbering:none)[Appendix G · Accounting with ideal preprocessing]
A bound on the number of conversions needs an implementation model to have a security meaning. We exhibit one deliberately expensive model in which the residual terms can be calculated. The example separates the cost of private computation from the problem of generating its correlations. It neither instantiates the measured backend nor changes the key-generation algorithm.

#heading(level:2,numbering:none)[Resources granted]
Each session has a fresh authentication key in each of two domains. The arithmetic value and tag field is $bb(F)_P$. The Boolean value field is $bb(F)_2$ and tags lie in $bb(F)_(2^256)$ with the usual inclusion of zero and one. Write $F$ for a value field and $K$ for its tag field. The following resources are ideal.

+ A private preprocessing functionality chooses independent uniform authentication key shares $alpha_i in K$ with $alpha=sum_i alpha_i$. For each primitive scalar $x$ it samples the complete vectors of value shares $s_i$ and tag shares $m_i$ independently uniformly subject to
$ sum_i s_i=x, quad sum_i m_i=alpha x. $
  Conditional on the payloads and keys, use independent vectors across coordinates and domains. Parties receive only their own shares. Fresh bundles are mutually independent, with only the specified correlations *inside* a bundle. They are uniform field elements, uniform bits, multiplication triples $(a,b,a b)$ with independent uniform $a,b$, matching random bits in both domains, and a uniform integer together with its bits as specified below. The key shares are independent of the payloads.
+ A common authenticated channel with abort makes every reconstructed scalar identical at all honest parties or stops them all before use. Corrupt parties can see honest value messages before deciding what to send. For residuals the corrupt vector is fixed privately before honest residuals are visible. After seeing them the adversary may withhold its opening, causing irrevocable abort. This is an ideal simultaneous commitment and release resource. No divergent continuation is possible.
+ The resource controller of the chosen policy, agreeing public coins for thresholds, and session namespaces are ideal. Every scalar opening in a session has its own completed residual check before *any* next opening. No two decisions under the same authentication key overlap. Failure, omission, interruption or disagreement retires both keys of the session and stops every operation using them. Other sessions use independent keys.

The model permits an adversary to pause and interleave different sessions. A pause does not release the per-key lock. To obtain a different timing, batching or agreement model one needs another proof.

#heading(level:2,numbering:none)[One authenticated scalar at a time]
Add shares and tags linearly. For a public constant $c$ place the value at a designated party and give party $i$ the tag $alpha_i c$. For an opening, broadcast value shares, reconstruct $y$, then check that the simultaneously committed residuals $m_i-alpha_i y$ sum to zero. Malformed messages abort. For a protocol disclosure the adversary may learn the intended value before the final check, exactly as in §3. Honest release uses the checked value. For an internal masked opening no protocol output is released.

Use fresh triples for products in either domain. Open $x-a$ and $y-b$ separately as $d,e$ and compute $a b+d b+e a+d e$. To convert a bit $x$ to arithmetic, open $d=x+r$ in the Boolean domain using a matching random bit $r$. Return $r+d-2r d$ in arithmetic. Each bit uses a new bundle. For the reverse direction there are two options.

+ *Full pad.* Open $c=x+R mod P$ with a fresh uniform field element $R$ and subtract its supplied binary representative modulo $P$ inside the Boolean circuit. For example subtract as integers and add $P$ on borrow. A conditional subtraction of $P$ after adding two canonical representatives implements modular addition. The centred representative is obtained by comparison with $(P-1)/2$.
+ *Interval pad.* When $abs(x)<2^b$ use $l=b+147$ and open $c=x+2^b+R$ with $R$ uniform below $2^l$ and shared together with its bits. The inequality $2^(b+1)+2^l<P$ follows from $b<=307$. The low $b+1$ bits of $c-R$ give the unsigned encoding $x+2^b$. Replace this opening in simulation by $2^b+R'$ with a new uniform word of the same width. The conditional distance is $abs(x)/2^l<=2^(-147)$ by interval overlap.

All remaining bit operations use Boolean gates with fresh triples for AND. For instance with $x+2^b$ computed, a sign test uses the top bit. Signed division by $2^m$ discards $m<=b$ low bits and subtracts $2^(b-m)$. For a public grid threshold $j/2^m$ add the carry from the low bits plus $j$. Draw $j$ independently after fixing the input. A decomposition of a nonnegative input simply keeps the requested bits. The tent halves are fresh arithmetic sharings of independent uniform words, constructed by linear combinations of independently shared bits. They require no interval pads. Blinder trials and table sampling can start in the Boolean domain. Every return to arithmetic uses the matching-bit rule. Discard all pads. The interval option uses at most one statistical disclosure per bounded conversion in §10. Boolean openings, full pads and residual checks are in the simulated view. They add no interval charge. The cap of 16,543,936 conversions includes interrupted commands. A differently scheduled backend needs its own count.


#heading(level:2,numbering:none)[Simulating the additional view]
#claim("Theorem 12 · Online computation with ideal resources")[Given the full preprocessing law, simultaneous commitment before residual disclosure, serial checks across both domains, retirement on every non-pass and ideal controllers, for up to $N-1$ static corruptions and 64 sessions, the additional distinguishing loss over the arithmetic service is at most $64/2^256$ with full pads. With interval pads add $C_"max" 2^(-147)$ for the capped circuit of Appendix C only. The theorem uses the independent classical setup and interface of Theorem 3. Both bounds include the messages of interrupted sessions. They apply to the online view in this hybrid and to the semantic key behind the delivered handles. They do not grant an export of honest shares.]

*Proof.* In the analysis maintain the shares and tags the corrupt parties would have obtained by following the public computation on their original shares. Call these the prescribed shares, irrespective of local deviations. Until a first accepted error their sums with the honest shares represent the semantic wire. Denote the corrupt sums by $s_C,m_C,alpha_C$.

Choose one honest pivot $h$. Conditional on all payloads and keys, deleting the pivot coordinate leaves independent uniform share coordinates by unique completion. Independence here is conditional on the entire correlated payload bundle. For every nonpivot honest party use the tag offset $g_i=m_i-alpha_i x$. Translation preserves uniformity. Thus the simulator can sample corrupt preprocessing data, honest key shares, and the nonpivot honest value shares and offsets once, without knowing the payloads. This is true jointly, including bundles whose semantic values obey product or cross-domain constraints. For each linear combination it updates these data linearly, with zero offset for public constants. Multiplications and conversions create only such linear combinations with public coefficients after using the fresh primitive wires. It retains this state across all uses. Resampling a fresh sharing for an old wire would generally be wrong.

Suppose the intended scalar to open is $x$. The pivot value share is $x-s_C-sum_(i in H minus {h}) s_i$, where $H$ is the honest set. Complete the vector before exposing any part of it. Once the adversary sends its shares let $y=x+e$ be the reconstruction. The pivot offset and all honest residuals satisfy
$ g_h=alpha_C x-m_C-sum_(i in H minus {h}) g_i, quad m_i-alpha_i y=g_i-alpha_i e. $
These identities follow by adding the tag shares. They remain valid when the pivot is the only honest participant. Use the same sampled key shares even on the failing check. In particular the simulator samples the residuals *before* deciding whether a check passes. It never resamples a key from a distribution that ignores the observed failure.

#heading(level:2,numbering:none)[Freshness and the first erroneous opening]
It remains to supply $x$ in that calculation. For a protocol opening use the value the ideal service gives the adversary, delaying honest release. The two differences of a triple are independent uniform values conditional on prior data because their pads are fresh and independent. The first difference does not use the second pad. The same argument gives a uniform bit for a matching-bit conversion, and a uniform residue for the full pad. The other half of a matching bit need not be simulated as an independent payload. Only its shares and offsets enter future linear updates. Its semantic use gives the correct return bit. Likewise subtracting the bits of a pad gives the correct operand. Fresh uniformity here is conditional on the entire previous interaction, including corrupt setup information. Projection of the primitive sharings proved this independence.

With interval pads first consider a machine that takes the true internal scalar openings and uses the displayed share formulas. It has the real joint view up to a first accepted error. In this machine replace the interval observations one by one, drawing a dummy word as specified. Keep the ideal semantic computations unchanged. Later honest share messages are always computed by the same formulas from the simulated state and the next observation. Thus the distance cost is charged once at the observation, including a prefix that aborts before a check. It does not require an erroneous masked scalar to encode the same secret in both computations.

On prior clean checks $e=0$, the honest residuals reveal only the offsets. They are independent of the honest authentication key shares. The simulator’s history up to the first nonzero $e$ is therefore independent of those shares even if other sessions have failed. The corrupt residual vector is fixed before seeing the current honest residuals. For $e!=0$ their sum contains $-e sum_(i in H) alpha_i$, uniform in $K$. The chance of an accepted error is at most $1/abs(K)$ at that first opportunity. A refusal or failure ends that lifetime. Charge the first accepted error by a union bound over the 64 lifetimes, using the smaller tag field. In both domains only the first nonzero error of their joint serial history needs consideration. This simulation applies to quantum observers by the same classical-history argument as in §8. $square$

Together with §8 the full-pad option still costs below $2^(-133.80)$ including the authentication charge. For interval pads the arithmetic-hybrid error, pad replacements and forgery chance sum to
$ epsilon_"int"+16543936 dot 2^(-147)+64 dot 2^(-256)<2^(-123.01). $
The bound does not pay for implementing the ideal correlations, simultaneous commitments, agreement or controller. A construction that generates these resources is responsible for every additional distinguishing loss. In particular, neither variant implies that the measured conversion backend obeys this check schedule or has this error.


#heading(numbering:none)[Appendix H · What an exact private draw requires]
There is an arithmetic distinction between the ideal draw in Appendix F and the simulator’s local fair bits. Let $N_0$ count the accepted tapes for the five predicates of §2 out of $2^16382$ possible tapes. The parity-indexed proposal uses $2(511 dot 16+15)$ bits. Its weight for a particular accepted full key is the product of the 1,024 signed coefficient weights divided by $N_0$ after conditioning. Its public ratio alone can have a different denominator.

#claim("Proposition 13 · Exact denominator")[The least common denominator of the full parent probabilities is $N_0$, with $1024$ dividing $N_0$ and $N_0>2^12581$. An always-output exact sampler using a bounded number of fair bits exists precisely when $N_0$ is a power of two.]

*Proof.* The witness of §12 has tape count $6450^992 dot 3^2$. For a second witness use the following compact encoding. For each of the ASCII letters #raw("f") and #raw("g") append it to #raw("lamb-e-gcd-witness-v1/1/"). Take 4,608 bytes of SHAKE256 and split them into 512 successive nine-byte records. Sort indices lexicographically by the first eight unsigned bytes, breaking ties by index. Give the first 123 indices magnitude eight and the rest magnitude one. Negate if the last byte of that index’s record is odd. This only specifies constants. No random-oracle assumption is used.

Here are exact reproducible steps for the finite check. Form $a=nm(f), b=nm(g)$ and $J_f,J_g$ by the norm recurrence in §12. Compute $u=a^(-1) mod b$ and $v=(1-u a)/b$. Start with $F=-q v J_g, G=q u J_f$. Form $D J_D=nm(D)$ and round each coefficient of $(F f^*+G g^*)J_D / nm(D)$ with the tie convention of §6. Subtract the resulting multiple of $(f,g)$. Integer evaluation gives
#tab((1fr,1fr),
 [Test],[Value or check],
 [Coefficient sums],[Both odd],
 [Squared norm sum],[16,522],
 [Two gcds],[$gcdop(a,q)=gcdop(a,b)=1$],
 [Orthogonal and range],[$2^32 q^2 (J_D)_0 < 72107278641426 nm(D)$, maximum 81],
 [Equation and cell],[$f G-g F=q$, $-1/2<=c_i<1/2$ for all $i$])
The accompanying #raw("parent_denominator.py") checks the full equalities and inequalities, recomputing both completions by adjugates. This second tape count is $6257^778 dot 919^246$. It is coprime to the first, whose only possible prime divisors are 2, 3, 5 and 43. Therefore the gcd of all accepted tape counts is one. No divisor can be cancelled out of every probability.


#heading(level:2,numbering:none)[Orbit size and the fair-bit condition]
For any monomial $u$ in the order-1,024 group generated by $X$, transform
$ (f,g,F,G) mapsto (u f,u^(-1) g,u F,u^(-1) G). $
Both the equation and quotient are unchanged. The action preserves the five predicates and tape weights, including ties, and is free since $f!=0$ in a domain. This proves divisibility by 1,024.

The sparse certificate has strict inequalities at both ends of the rounding cell. Thus two shifts $u,v$ can act independently by
$ (f,g,F,G) mapsto (u f,v g,v^(-1) F,u^(-1) G). $
The quotient is multiplied by $(u v)^(-1)$, which only permutes and negates coordinates. First also apply any of the 16 automorphisms of the degree-16 subfield, $Y mapsto Y^a$ for odd $1<=a<32$. These preserve the constant coefficient, ring norms, involution and all predicate tests. The images of the first polynomial are all distinct. This can be checked by moving coefficient $i$ to index $a i mod 16$ and multiplying it by $(-1)^floor(a i/16)$ for the sixteen values of $a$. The unique coefficient of magnitude 16 is positive and constant in both input polynomials after each automorphism. Its signed location after a shift identifies the shift in each component. Consequently all $16 dot 1024^2=2^24$ pairs are distinct. Their combined tape count is $2^24 dot 6450^992 dot 3^2>2^12581$.

Finally pad any bounded fair-bit sampler to a common bit length. Its probabilities must have power-of-two denominators. Conversely, when $N_0$ is a power of two, a finite table indexed by $log_2 N_0$ bits can list every valid tape with multiplicity. This proves the equivalence without an efficiency claim. $square$

One cannot infer the truth of either alternative from these two witnesses. A finite seeded implementation has a further size limitation. With $t$ uniform seed bits an always-output implementation has denominator dividing $2^t$, so for $t<=12581$ equality with the full parent is impossible even if $N_0$ happens to be a power of two. This statement excludes neither approximation nor conditional exactness with an explicit failure symbol. If a bounded sampler with a failure symbol delivers on $d$ out of $2^t$ padded tapes and the conditional law is exact, $N_0$ must divide $d$ by the least-denominator property. Appendix K attains conditional exactness. Theorem 58 resolves the alternative and sharpens the necessary bit budget.


#pagebreak()
#heading(level:2,numbering:none)[The public ratio alone]
Could summing over the hidden trapdoor remove the arithmetic obstruction? The next argument identifies the odd part of the denominator exactly, without counting all the keys.

#claim("Theorem 13a · Public denominator")[Write $L_h$ for the least common denominator of all probabilities of $h$ under $mu$. Then
$  N_0/1024 ∣ L_h, quad L_h ∣ N_0/2. $
The public and full laws admit always-output exact samplers using bounded fair bits under exactly the same condition on $N_0$. Even for the public law at least 12,572 bits would be needed.]

*Proof.* Simultaneously negating $f,g,F,G$ leaves $c$ and $h$ fixed, preserves all tests and acts freely. Thus every count for one public value is even. To prove the other divisibility we construct two particular ratios and determine every eligible pair above each.

Use §12’s concatenation recursion for nine steps from singleton lists $(a),(b)$, then replace one positive $b$ in each polynomial by $w$. Positions are zero-based. In the two cases take
#tab((29%,24%,25%,22%),
 [$(a,b,w)$],[Positions],[Max. output],[Lower bound on $norm(c)_2^2$],
 [$(3,3,4)$],[0, 0],[72],[41],
 [$(5,1,8)$],[1, 1],[81],[40])
Here the maximum is over the magnitudes in the two canonical output polynomials. Apply the exact norm, equation and rounding checks of Proposition 13. In both cases all five predicates hold and $abs(c_i)<1/2$ strictly. To verify the final column form the reduced mixed numerator $t=(F f^*+G g^*) J_D$ and check $sum t_i^2$ against the listed bound times $nm(D)^2$. The full replay is in #raw("experiments/public_fibres.py").

The recursion is the Golay–Rudin–Shapiro construction \[26\], Definition 1.1. For the unequal seeds use that definition after the first step, which gives two equal-energy lists. At any unit complex argument, the sum of squared magnitudes doubles at each step by the parallelogram identity. In particular the squared coefficient norms of the pairs before modification are $512(a^2+b^2)$. After modification they are $9230$ and $13438$.

#heading(level:2,numbering:none)[Counting exactly one rotation class]
Theorem 13b and its one-line criterion below apply. Indeed
$ 13438 dot 16822 < (1.27 q)^2 < (4q/pi)^2. $
Hence all eligible pairs above the respective ratios are $l(f,g)$ with $l$ a signed monomial. Conversely for each of the 1,024 such $l$, the pair $l(f,g)$ gives the same ratio and passes all tests. Its canonical completion is $l^(-1)(F,G)$, because the quotient is $l^(-2)c$ and all cell inequalities are strict. The two resulting sets of short pairs have different magnitudes so the ratios are distinct. In both cases the denominator counts the same set of all good tapes. The two public probabilities are
$ frac(1024 A,N_0), quad frac(1024 B,N_0), quad
A=4905^1022 dot 3963^2, quad B=3014^512 dot 6257^510 dot 919^2. $
One has $gcdop(4905 dot 3963,3014 dot 6257 dot 919)=1$. Since $N_0/1024$ is integral, Bézout applied to these two counts proves the first divisibility. The least denominator thus has the same odd part as $N_0$ and exceeds $2^12571$. The fair-bit criterion follows as in Proposition 13. $square$

This is a statement about equality of finite laws. It gives no computational test and no substantial lower bound on statistical distance to a seeded law. Strictness of the two witnesses was essential to include the whole orbit. On the half-open cell in general a signed permutation could reverse a tie.

#pagebreak()
#heading(level:2,numbering:none)[Two rotation classes for any ratio]
Hoffstein, Pipher and Silverman \[28\], p. 4, Remarks 1 and 2, describe rotations of a short NTRU pair and use a Gaussian heuristic to discuss short multiples in their setting. The next result bounds *all* fibres in the stated negacyclic problem. Its assumptions are algebraic and metric. We prove it for a family of degrees. In this subsection let $d$ be any power of two, $R=ZZ[X]\/(X^d+1)$, $K=QQ[X]\/(X^d+1)$, and $q>1$ any odd integer. Write $bb(E)_z$ for the average over the $d$ complex roots of $X^d+1$.

#claim("Theorem 13b · Two rotation classes")[Consider pairs $(f,g)$ of odd coefficient sums generating the unit ideal in $R$, with $f$ a unit modulo $q$. Put $D=f f^*+g g^*$. Suppose
$ bb(E)_z D(z)<sqrt(2) q, quad q^2 bb(E)_z frac(1,D(z))<sqrt(2) q. $
At any fixed public ratio $g/f mod q$ the pairs lie in at most two orbits under simultaneous multiplication by signed monomials. The determinant of representatives of different orbits divided by $q$ is a signed binomial. In particular, at degree 512 the number of full keys of §2 for one ratio is at most 2,048.]

The orbits are taken on integer pairs. Range need not be preserved at a rounding tie. The conclusion for §2 uses containment in the two orbits and uniqueness of the completion. Both numerical thresholds in §2 are less than $1.37q<sqrt(2)q$. Each orbit has at most $2d$ members since a sign is already a power of $X$.

#claim("Lemma 13c · A sharp gap in the mean modulus")[Let $u in R$ and write $m(u)=bb(E)_z abs(u(z))$. If $m(u)<sqrt(2)$, the reduced polynomial has at most two nonzero coefficients, each of magnitude one. Any integral polynomial with at least two nonzero coefficients has $m(u)>=4/pi$. The threshold $sqrt(2)$ is attained by a trinomial.]

*Proof.* Each coefficient has absolute value at most $m(u)$ by Fourier inversion. If a coefficient has magnitude at least two, both lower bounds are automatic. Thus we need only treat signed sums of distinct monomials. For a binomial remove one signed monomial factor. The remaining average is that of $abs(1 plus.minus exp("i" theta))$ on the odd multiples of $pi/D'$ modulo $2pi$, for a power of two $D'>=2$. Indeed divide the degree by its gcd with the difference of exponents. The two signs have the same average by a half-turn. With a minus sign the values are midpoints for the concave function $2 sin(theta/2)$ on $[0,2pi]$. Their mean is at least its integral mean $4/pi$.

#pagebreak()
#heading(level:2,numbering:none)[Proof of the gap]
Split the polynomial into even and odd parts $A(X),B(X)$. Each part after removing a possible $X$ is a polynomial in $X^2$ in degree $d/2$. Averaging at $z,-z$ bounds the mean below by the mean of either part, since
$ M=(abs(A+B)+abs(A-B))/2 >= max(abs(A),abs(B)). $
Descending until there are exactly two terms proves the $4/pi$ assertion for larger supports. More explicitly, a node with more than two terms has a child with at least two, and the degree halves at every step. To prove the stronger bound when the support has at least three elements, induct on the degree. The claim is vacuous at degrees one and two. If a child has at least three terms, apply induction. Otherwise the only possibilities are a pair and a singleton, or two pairs.

Put $P=(abs(A)+abs(B))/2$. Pointwise,
$ (M-P)(M+P)=frac((abs(A)-abs(B))^2,4)+frac(abs(A^2-B^2),2), quad
 M<=sqrt(abs(A)^2+abs(B)^2). $
These follow by expanding the squares. In particular all terms on the right are nonnegative.

*Two pairs.* If two exponents within a part differ by $d/2$, that part has constant magnitude $sqrt(2)$ and we are done. Otherwise the four doubled exponents are distinct modulo $d$. Within a part this is the exclusion just made, and between parts the doubled exponents differ modulo four. Hence $A^2-B^2$, written in $X^2$ in degree $d/2$, has at least four nonzero coefficients. This follows by reduction modulo two, since the cross terms disappear and the four doubled terms survive. By induction its mean modulus is at least $sqrt(2)$. Here $M+P<=2sqrt(2)+2$, so
$ m(u)>=4/pi+frac(sqrt(2),4sqrt(2)+4)>sqrt(2). $

*A pair and a singleton.* Multiply by a signed monomial to put one term of the pair at zero, then substitute an odd power so the singleton is at one. These substitutions permute the roots, and $X mapsto -X$ can fix the last sign. Thus $A=1 plus.minus X^e$, $B=X$ for an even $e$ between 2 and $d-2$. The coefficient of $X^e$ in $A^2-B^2$ has magnitude at least two, except when $A=1+X^2$. In fact $2e$ cannot equal $e$ modulo $d$.

#pagebreak()
#heading(level:2,numbering:none)[The exceptional trinomial and the ratio bound]
Outside that exception $m(A^2-B^2)>=2$. Put $a=m(A)>=4/pi$. The mean of $(abs(A)-1)^2$ is $3-2a$ by Parseval, and $M+P<=sqrt(5)+3/2$. Therefore
$ m(u)>=frac(a+1,2)+frac((3-2a)/4+1,sqrt(5)+3/2)>sqrt(2). $
The last expression increases with $a$.

In the exception $m(u)$ is the mean of $abs(1+2cos theta)$ on the odd grid. The signed mean is one. At $d=4$ the absolute mean is $sqrt(2)$, giving equality in the lemma. At $d=8$ it is $1+(2cos(pi/8)-1)/2>sqrt(2)$. At $d>=16$ use the arc $abs(theta-pi)<=3pi/8$. The grid consists of midpoints on this arc since its endpoints are multiples of $2pi/d$. On writing $x=theta-pi$ the negative part is at least $2cos x-1$ there. This concave function has midpoint sum at least its integral with the same normalisation. Adding twice that lower bound to the signed mean gives
$ m(u)>=1+frac(4sin(3pi/8),pi)-3/4>sqrt(2). $
All the strict numerical comparisons follow already from $pi<22/7$, $1.414<sqrt(2)<1.415$, $sqrt(5)<2.24$ and $sin(3pi/8)=cos(pi/8)>0.92$ by the half-angle identity. $square$

*Proof of Theorem 13b.* On the line $K(f,g) subset K^2$ through an eligible pair, write a second eligible pair as $(x,y)=u(f,g)$ with $u in K$. If $a f+b g=1$ in $R$, then $u=a x+b y in R$. Cauchy–Schwarz gives
$ m(u)^2<=bb(E)_z [abs(u(z))^2 D(z)] bb(E)_z [1/D(z)]<2. $
Both bounds are strict, so the equality case of Lemma 13c is excluded. Evaluating $x=u f$ at one modulo two shows $u$ has odd sum. Thus $u$ is a signed monomial.

For representatives $(f,g),(x,y)$ on two different lines put $f y-g x=q k$ with $k!=0$ integral since the ratios coincide. Then $k$ has even sum since all four inputs have odd sums and $q$ is odd. Let $D_1,D_2$ be the two Gram polynomials. At each embedding, $abs(f y-g x)<=sqrt(D_1 D_2)$. Hence
$ q m(k)<=bb(E)_z sqrt(D_(1)(z) D_(2)(z))<=sqrt(bb(E)_z D_(1)(z) dot bb(E)_z D_(2)(z))<sqrt(2) q. $
Thus $k$ is a signed binomial and the mean absolute determinant is at least $4q/pi$.

Three lines are impossible. Put three representatives at each root in the columns of a two by three matrix $V$. Cauchy–Binet gives the sum of the squared minor magnitudes as $det(V V^*)$. Its square root is at most half the trace by the two eigenvalues. The sum of the three absolute determinants is thus at most $sqrt(3) frac(op("tr")(V V^*),2)$. Averaging would give $12q/pi < 3 sqrt(6) q/2$, a contradiction. This proves the claim. $square$

*When one line suffices.* If one eligible pair has squared norm $C_1$ and all have squared norm at most $C_2$, then $C_1 C_2 < (4q/pi)^2$ rules out even a second line by the displayed inequality. This also requires no hypothesis on random short vectors.

#pagebreak()
#heading(level:2,numbering:none)[Equality at the endpoint]
The same descent classifies the endpoint. A binomial has mean $sqrt(2)$ exactly when its magnitude is constant, by Parseval and strict concavity of the square root. This requires the difference of its exponents to be $d/2$, by squaring at $exp(pi "i"/d)$. In the two-pair case left aside above, let $A$ have constant magnitude $sqrt(2)$. Equality would force $abs(B)<=sqrt(2)$ at all roots. Parseval then forces equality at every root. But $M=abs(A)=abs(B)$ requires $B/A=plus.minus 1$ there by equality in the triangle inequality. This is impossible already at one root by irreducibility and the two parities.

The exceptional trinomial at degree four is a unit since the product of its absolute values is $(sqrt(2)-1)^2(sqrt(2)+1)^2=1$. For $4 ∣ d$, embed it by $X mapsto X^(d/4)$, so the roots map onto the degree-four grid with equal multiplicity. This preserves the unit property and the mean, as do signed shifts and odd-power substitutions. Merely keeping the same exponents in larger degree is different, as the strict bounds above show. Degrees one and two have no trinomial. Inductively, if a child with at least three terms attains equality, it is one of these trinomials up to those operations. View it as $A$ in the larger ring, with a possible monomial factor. Any nonzero other part $B$ would have $abs(B/A)<=1$ at all embeddings. As $A$ is a unit, $B/A$ is integral, so its positive integral norm forces equality throughout. This gives the same impossible equality of the two parts up to sign. This completes the classification.

#heading(level:2,numbering:none)[Relation to small Fourier norms]
Let $u_j$ be the coefficients of $u$ in the power basis. Form an integer-valued function $w$ on $ZZ\/(2d)$ by extending this list by its negative, so $w(j+d)=-w(j)$. With the probability normalisation for Fourier coefficients,
$ hat(w)(k) = (1-(-1)^k)/(2d) dot u(exp(-pi "i" k/d)). $
Only odd $k$ contribute and they give the $d$ roots exactly once. Thus $m(u)=sum_k abs(hat(w)(k))$ is exactly a Fourier algebra norm.

For general integer-valued functions on finite abelian groups, Green and Sanders \[29\], Theorem 1.3, and Sanders \[30\], Theorem 1.1, bound the size of a representation by signed coset indicators in terms of that norm. Since $2d$ is a power of two, every nontrivial subgroup contains $d$. Thus every coset of such a subgroup cancels in the difference $w(j)-w(j+d)$. Only singleton cosets can contribute, so $L$ summands imply $2sum_(j=0)^(d-1) abs(u_j)<=L$. We need a precise small threshold and the possible patterns of signs.

Mudge and Pham \[31\], Theorem 3.4, classify idempotents with norms strictly between one and $4/3$ in the abelian case. A nonzero $w$ above takes both signs, so it cannot itself be such an indicator. Also the threshold needed for the two-class result is larger. Our argument exploits the relation under translation by $d$ and the entire sequence of index-two subgroups. These comparisons concern the stated theorems only.

#pagebreak()
#heading(level:2,numbering:none)[Computing the whole conditional law above a ratio]
The count has an algorithmic consequence for the law of the unrevealed key. Here $d>=2$ is a power of two. The extra numerical slack in §2 is useful.

#claim("Proposition 13d · From one witness to all classes")[Assume Theorem 13b with both upper bounds replaced by $a q$, $a=1.37$. Given one eligible pair $(f,g)$, an integral completion $(F,G)$ with $f G-g F=q$ and its quotient $c$, one can list representatives of all eligible classes over the same ratio with $d-1$ parity roundings followed by exact tests. In particular one can compute the full conditional law of §2 at that ratio from one accepted full key.]

*Proof.* Put $b=14/11<4/pi$. Use the ordinary coefficient inner product and write $D_1=f f^*+g g^*$. If $(x,y)$ belongs to a different class, its determinant divided by $q$ is a signed binomial. After a common signed rotation of $(x,y)$ it equals $k=1-X^j$ for some $1<=j<d$. Indeed absorb the signs into powers modulo $2d$, shift one term to one, and replace $1-X^r$ by $1-X^(-r)$ via multiplication by $-X^(-r)$ if $r>d$. This preserves eligibility for Theorem 13b. We defer any additional range test.

By the kernel identity there exists $t in R$ with
$ (x,y)=k(F,G)+t(f,g), quad s=t+k c. $
Here $t$ has odd sum by reduction at one modulo two. At every root orthogonal decomposition gives
$ abs(x)^2+abs(y)^2=D_1 abs(s)^2 + frac(q^2 abs(k)^2,D_1). $
For any signed binomial $l$ we have
$ bb(E)_z frac(q abs(l)^2,D_1)>=frac(q m(l)^2,bb(E)_z D_1)> b^2/a $
by Cauchy–Schwarz. Hence $bb(E)_z [D_1 abs(s)^2/q]<a-b^2/a$ by the test for $(x,y)$. For distinct coordinates $i,r$, choose the signs in $l=plus.minus X^i plus.minus X^r$ so the coefficient inner product with $s$ gives $abs(s_i)+abs(s_r)$. Switch one sign to obtain $l'$, so $abs(l)^2+abs(l')^2=4$ at every root. The preceding lower bound for $l'$ gives $bb(E)_z [q abs(l)^2/D_1]<4a-b^2/a$. Thus
$ abs(s_i)+abs(s_r)<sqrt((a-b^2/a)(4a-b^2/a))<0.90. $
For just one coordinate the same argument with a monomial gives $abs(s_i)<sqrt(a^2-b^2)<0.51$.

#pagebreak()
#heading(level:2,numbering:none)[One parity decision per determinant]
Round $-k c$ coordinatewise to nearest integers. If their sum is even, change the coordinate with the largest absolute rounding error to its other nearest neighbour, breaking ties arbitrarily. This is the odd translate of the $D_d$ rounding algorithm of Conway and Sloane \[32\], pp. 228–229. Here the spectral tests guarantee recovery of the *particular* $t$.

Indeed if a choice differs from $t$ at some position its true residual has magnitude at least $1/2$. All the others have magnitude below $0.40$. Hence only one choice can differ, by one, and the rounded residual there has magnitude above $0.49$. This is exactly the position the parity rule switches. The argument includes ties. If the first choices already gave $t$, the odd sum prevents a switch. Form the indicated pair and retain it only after testing all conditions. Every required class occurs, and one may discard duplicate classes.

For §2 additionally test the table and the coprime resultants. Enumerate the simultaneous signed shifts of each class, computing every canonical completion and testing its range. Equivalently, for a rotation $l$ start with $l^(-1)(F,G)$. Subtract the multiple of $l(f,g)$ needed to bring $l^(-2)c$ back to the half-open cell, including any new positive half-integers. The same procedure applies separately to the other class. Weight each retained pair by its product of table entries and divide by the sum of those weights. The completion is unique, so this is precisely the conditional law. $square$

The input includes an actual preimage. This is a method of calculating conditional probabilities with exact integer arithmetic. It supplies neither an algorithm for finding the first preimage from a public ratio nor a bounded always-output sampler from fair bits.

*Two classes are possible under the spectral conditions.* Let $Y=X^128$. Give coefficients in order $1,Y,Y^2,Y^3$. Take
$ f=(121,44,1,-1), quad g=(1,0,0,0), $
$ x=(-13,-2,25,-7), quad y=(104,64,-24,9). $
Then $f y-g x=q(1+Y)$, so the pairs have the same ratio and are on distinct lines. In degree four the norms within each pair are $(214626953,1)$ and $(549209,210903713)$. Each first entry is prime to $q$, the entries within each pair are coprime and all four sums are odd. The spectra have the form $c_0+h(Y-Y^3)$ with $(c_0,h)=(16580,5488),(16416,3678)$. Thus the shortness values are $c_0$ and the orthogonal values are $q^2 c_0/(c_0^2-2h^2)$, all passing the §2 bounds. Extension to degree 512 repeats the embeddings, preserving the tests. Both pairs exceed the input table. This example shows sharpness for the algebraic statement alone. The script #raw("experiments/two_classes.py") also reconstructs the second class from the first.

#pagebreak()
#heading(numbering:none)[Appendix I · Search at a chosen reservation]
A reduction using one key as a challenge often has to generate the remaining keys from the parent law. Appendix H explains why a bounded exact sampler would need proof. In the reservation model a successful grant in the uniform comparison already has an independent parent key. At nontarget grants it can be obtained by simply retaining the reduction’s own successful proposal. Neither a lower bound on the good proposal mass nor a success-conditioned sampler is needed.

#heading(level:2,numbering:none)[What the base game must supply]
Take the public counters and bounded blinder rule of Appendix C. The public solver can be any fixed bounded algorithm obeying §6. Number the grants globally in their atomic order, starting at one. A target set $S subset.eq {1,...,16}$ of size $r>=1$ is eligible only if all its grants yield delivered keys. A judge can score a search result for those keys. Its rule may depend on permitted earlier uses and queries. Let $W_S$ denote an eligible win and $W$ the event of any such win, for a fixed $r$.

The base game supplies $r$ independent parent challenges in increasing grant order on $S$. The reduction receives their public ratios and the prescribed oracle access. It must be possible to run the continuation on known keys, and to run it jointly for the designated challenges from that interface alone. Both executions must implement the same experiment, including shared setup, the judge’s query record, freshness tests and all other keys. Matching only the replies seen by the adversary can change a verdict. A continuation that reads out a hidden key generally fails this condition. For classical scores take an ordinary union. For a quantum terminal test require the winning effect to be bounded above by the sum of the specified eligible winning effects on each classical branch.

#claim("Theorem 14 · Direct search transfer")[Under the stated interface there is a reduction $cal(B)_S$ for each target set $S$ with
$ pr_"hyb" (W) <= sum_(abs(S)=r) pr[cal(B)_S " wins"] + epsilon_"int". $
With one target a four-bit uniform guess gives one algorithm $cal(B)$ and the bound $16 pr[cal(B) " wins"]+epsilon_"int"$. The error is paid once before the union. It is below $2^(-133.80)$, or $2^(-135.79)$ with the exact solver. The key-generation part has bounded work and uses no auxiliary parent sampler.]

For instance, fix a public verification predicate on the challenge ratio, message and alleged proof or signature. If the adversary receives no private service beyond key generation, a one-key algorithm can test this predicate directly. The assumption bounding this algorithm under a fresh parent public key is a separate assumption. The theorem supplies a reduction, with no asserted numerical base hardness.


#heading(level:2,numbering:none)[Embedding the challenges]
*Proof.* Use the full comparison to $U$ on $W$ before taking the union over target sets. For fixed $S$ the reduction generates this comparison itself. It samples the ordinary dummy proposals and performs the exact private classification locally. On bad proposals it follows the actual failed path. For every good proposal it uses the independent censored uniform mask observations and public threshold coins. It keeps the actual good proposal for each successful nontarget grant, whose full key is therefore known. It never has to sample the parent law explicitly.

At a successful target evaluate the corresponding challenge ratio at the roots, add fresh uniform quotient masks for the last lifts, and use the required continuation interpreter. The reduction sees a challenge only through its designated interface. It keeps all challenge values hidden from the scheduler until their protocol disclosure. The public counter is advanced before the first mask. No target needs to be identified from a hidden value. Even if a designated grant fails, is aborted, or is never reached, the remaining computation can continue. Missing eligibility forces a loss for this set.

Conditional on the good flag of a proposal, its value has law $mu$. The full prefix of a good proposal before the first public-key coordinate is independent of that value. This includes failure, reservation order and any public control decisions. Thus one may defer the value until the moment it is first used. The public history can interleave many such deferred proposals. Fresh proposals are independent of the earlier history, and any choice among deferred good proposals uses only data independent of their values. Induction at the first use of each value allows the target values to be replaced jointly by fresh challenges, also when reveal order differs from grant order. Partial releases then use the same challenge at every coordinate, including any aborted suffix of the session. This argument does not condition the public-key law on eventual delivery.

The reduction consequently scores with exactly the probability of $W_S$ in $U$. The common joint interpreter preserves the judge’s verdict as well as the adversary’s replies. Sum the eligible winning probabilities or effects, then use uniform averaging for the four-bit claim. $square$

#heading(level:2,numbering:none)[Resource bounds and multiple targets]

*Resource accounting.* The reduction evaluates at most 4,176 dummy proposals, including the exact classification of §8. It has at most 16 granted mask searches. The exact predicates use integer adjugates. All inputs to these maps have fixed bit bounds. In particular the uniform reference tapes use powers of two followed by public censoring. They require no rejection sampler conditioned on a successful attempt. The four-bit reduction has bounded local key-generation work even if the public solver always fails. The running times of the attacker and the specified continuation are additional. The game supplies the one challenge. The charge of Theorem 4 or 12, where applicable, adds once outside the sum since it compares the original event before the reduction.

For several targets the displayed family of algorithms needs no random subset sampler. If one algorithm is required, reduce a 144-bit uniform integer modulo $J_0=binom(16,r)$ and unrank the subset in lexicographic order. Every subset has probability at least $(1-2^(-128))/J_0$ since $J_0<=2^16$. The sum can therefore be replaced by $J_0/(1-2^(-128))$ times the success probability of this algorithm. The designated order is essential if the judge treats permutations differently.

The result applies only to these capped grants. The uncapped extension of Appendix F, different release orders and extra private tests require their own search analysis. No hardness assumption or signing oracle is established. It also does not replace Theorem 3 for arbitrary events. A general transcript event can score on histories where the targeted grants were rejected, and may have no winning position at all.

#heading(level:2,numbering:none)[Two uses of the ideal game]
If the goal is simply to output a previously unknown valid public answer, the judge can be evaluated on the designated public key. For example, take a random oracle independent of every proposal and a fixed public signature verifier. A win supplies a message and an accepting signature under some delivered key, with no signing queries. The bound becomes $16 A^0_mu (cal(B))+epsilon_"int"$ for the success probability $A^0_mu$ in that one-key game. It assumes no way of producing signatures for other keys. When the application grants private queries the joint interpreter requirement above is substantive.

*Arbitrary ideal policy.* In the reservation functionality itself, even a simulator choosing failure, sample or exhaustion by a different permitted rule obeys the factor 16 for one target. Pick the hidden four-bit index before running it. Supply the challenge at that grant if sampled, and supply independent parent keys at all other sampled grants. Reveal only as requested. For each guessed index the distribution is the same, since sampled keys are independent of all earlier choices and none of their values is shown before reveal. Failure, refusal or a missed target gives no eligible win at that index. Averaging the eligible scores therefore gives at least one sixteenth of the probability of any win. With rejection from the proposal law the expected number of *other* proposals used is at most $15/p_g$. This version gives no useful upper bound on the time needed to produce a parent key. Theorem 14 avoids those draws for the actual protocol.

No assumption on $A^0_mu$ is needed for the statistical theorem. The next appendix gives a separate route through the law of an unconditioned proposal. Its larger selection cost buys independence from the probability that all five predicates hold.


#heading(numbering:none)[Appendix J · A search bound without a parent sampler]
Use the unhooked, capped, one-target experiment of Appendix I. Restrict the targeted continuation and verifier to a public algorithm given the ratio $h$, defined on *all* $h in R\/q R$, including malformed or atypical challenges. There are no signing queries. The algorithm may have quantum access to a common independent random oracle. All following success functions average over that oracle and algorithmic randomness. Denote the table proposal by $P_T$, the invertibility predicate by $I$ and the good predicate by $A$. For a pair law $X$ let $X_I$ be the ratio distribution given $I$, when it has positive mass, and let $U_q$ denote a uniform ring element modulo $q$.

#claim("Theorem 15 · Selection by start")[There are bounded key-generation reductions $B_j$ for $1<=j<=4112$ with public success functions $w_j (h)$ such that
$ pr_"hyb" (W)<=epsilon_"int"+sum_j bb(E)_(P_T) [bold(1)_A w_j (h)]. $
Each summand is at most $bb(E)_(U_q) w_j + "Adv"_((P_T)_I) (D_j)$, where $D_j$ runs $B_j$ and reports its win and
$ "Adv"_chi (D)=abs(pr_(h tilde chi)[D(h)=1]-pr_(h tilde U_q)[D(h)=1]). $
The two games grant the same oracle as the original public game. For one session the sum needs at most 80 terms.]

*Proof.* Pay the comparison with $U$ once. Number proposal starts in the order of their first command. Appendix C gives the two limits. Reserve independent dummy coins for every potential start even if never reached. In $U$, a win naming start $j$ implies a good proposal there. For that start alone run the public path of a good proposal using the uniform comparison. Simulate the blinder acceptance pattern, including possible shortage, then the nonzero residues, passing early bits, reservation command and full public searches as reached. A denial, failure or stop is honoured. Disclose the challenge only at the final root vector, coordinate by coordinate. All other starts use the ordinary comparison procedure with locally known proposals. If the target never delivers the reduction loses.


#heading(level:2,numbering:none)[Why the acceptance mass cancels]
A reach decision cannot depend on the unused coins at start $j$. For each fixed good pair there, the above run has exactly its conditional law in $U$ when the ratio of that pair is supplied. This is the deferred-value argument of Appendix I, now with a position fixed before any proposal-dependent selection. A public judge tests the resulting answer and the reduction reports success only for the designated position. Multiply by the probability of each good pair and sum. A union over starts gives the first assertion. Drop the predicate to $I$, use $P_T (I)<=1$ and compare the public test under $(P_T)_I$ and $U_q$ to obtain the second. $square$

This gives a bound with loss 4,112 times the largest sum of the two public advantages, even if the proposal mass $p_g=P_T (A)$ is unknown. It does *not* prove hardness of a single parent draw. For that question the same calculation only gives, for any public test $w$,
$ bb(E)_mu w(h) <= frac(bb(E)_(U_q) w + "Adv"_((P_T)_I)(D_w), P_T (A ∣ I)). $
Dropping the denominator would confuse the key of a chosen proposal with a key already conditioned on success. Likewise the 16 grants cannot simply be substituted for the 4,112 starts in this proof. The law on reaching a grant has already been selected by the early tests.

The distinguishing game here compares the specified ratio law with uniform. It grants the same independent oracle in both branches, so evaluating the public verifier entails no oracle replacement. The theorem does not identify this game with an oracle-free decision assumption. Neither the uniform-key success probability nor the decision advantage has been assigned a numerical hardness level.

#heading(level:2,numbering:none)[Changing the proposal]
For a second comparison take independent integer Gaussian coefficients with variance *parameter* $sigma^2=1.17^2 q/(2n)$ and mass $D(a)=r^(a^2)/Z$, $r=exp(-1/(2 sigma^2))$, $Z=sum_(a in ZZ) r^(a^2)$. This convention specifies the exponent, irrespective of the variance of the discrete law. Write $G$ for the resulting pair law. This is a comparison of mathematical proposals before any generator-specific solver or validation, independent of the use of a finite seed.


#heading(level:2,numbering:none)[A rational likelihood certificate]
Write $T(a)$ for the signed table in §2, $r_a=T(a)/D(a)$ on its support and $R(k)$ for the product of the 1,024 such ratios in a pair. On pairs of odd sums $P_T (k)=4 R(k)G(k)$. Outside the table support put $R(k)=0$.

#claim("Proposition 16 · Changing coefficient laws")[For $0<=w<=1$,
$ bb(E)_(P_T) [bold(1)_A w(h)] <= 4 t bb(E)_G [bold(1)_A w(h)] + e_t $
with $(t,e_t)=(16,2^(-158.29))$ or $(12,2^(-139.07))$. The alternative $t=2026.5$, $e_t=0$ uses the norm predicate. The first two bounds also hold with $I$ on both sides.]

*Proof.* Subtract the proposed main term. On the common support its positive part is bounded by the $P_T$ expectation of $(1-t/R)_+$. For $k>0$, maximising $(1-1/y)/y^k$ over $y>=1$ gives $k^k/(k+1)^(k+1)$ at $y=1+1/k$. Write $M_k=sum_a T(a)r_a^k$ and $B_k=sum_a (-1)^a T(a)r_a^k$. In one parity-conditioned polynomial the moment is $M_k^n-B_k^n$ by projecting onto the odd sum. Since $n$ is even, it is at most $M_k^n$. Independence of the two polynomials therefore gives the upper bound
$ k^k M_k^1024/((k+1)^(k+1) t^k). $
Use $k=47$ at 16 and $k=46$ at 12. The rational procedure below verifies the two strict inequalities.

For the zero-error alternative separate coefficients of absolute value 16. There are at most 65. All other ratios satisfy $r_a<=r_0 (1.00014)^(a^2)$. For $a^2<=182$ the base can be reduced to $1.00005787$. For at most 64 exceptions the product bound is largest at 64 since $r_16>=r_0 (1.00014)^256$. Exactly 65 leave squared norm at most 182. The maximum of
$ r_16^64 r_0^960 (1.00014)^438, quad r_16^65 r_0^959 (1.00005787)^182 $
is below 2,026.5. The norm restriction is essential to this pairwise bound.


#heading(level:2,numbering:none)[Verifying the constants and interpreting the loss]
All finite comparisons above can be checked by the following rational operations. Enclose $r$ by the odd and even Taylor sums of orders 21 and 22, rounding the lower endpoint down and the upper up to multiples of $2^(-128)$. Denote them by $a,b$. For $Z$ use the constant term and twice the first 80 positive terms with powers of the corresponding endpoints. Round these terms outwards at the same precision. Add $2 b^(81^2)/(1-b)$ rounded up to the upper bound for both tails, by domination by a geometric series. Enclose each $r_i$ by dividing the normaliser bounds times $T(i)$ by the opposite bounds on $r^(i^2)$. Use upper ratios for individual product bounds and round the moment up before raising to power 1,024. The certificate compares decimal exponents by raising to integer powers as in §8. It also verifies the displayed coefficient inequalities. $square$

For the first choice, keeping $A$ until after the likelihood comparison and then relaxing to $I$ gives
$ pr_"hyb" (W) <= epsilon_"int"+2^(-146) $
$ quad + 64 dot 4112 max_j (bb(E)_(U_q) w_j+"Adv"_(G_I)(D_j)). $
Indeed $4112 dot 2^(-158.29)<2^(-146)$. At $t=12$ the corresponding factor is $48 dot 4112$ and the added error below $2^(-127)$. These are alternative reductions. They are not terms in the direct parent-key theorem.

*Public keys and short seeds.* For laws $P,Q$ on a countable set and $c>=0$, the supremum of $bb(E)_P w-c bb(E)_Q w$ over tests between zero and one is $sum_x (P(x)-c Q(x))_+$. Use the indicator of the positive summands. This is at least the $P$-mass outside the support of $Q$.

#claim("Corollary 16a · A seed and the proposal mass")[Let $Q$ be any public output distribution supported on at most $2^384$ values, for example the result of a deterministic generator from 384 bits conditional on returning a key. If $mu_h$ is the public marginal of the full parent, then
$ p_g (1-tv(mu_h,Q))<2^(-3416). $]

*Proof.* For a fixed $h$, invertible $f$ determines at most one table polynomial $g$ by reduction modulo $q$. This alone bounds the good mass above $2^384$ distinct ratios by $2^(385) (6450/65536)^512<2^(-1327.59)$. To improve it, Theorem 13b gives at most 2,048 full keys per ratio. Each pair has squared length at least 8,996 by the harmonic–arithmetic mean inequality for the spectrum and the orthogonal test. For each of the 18 table weights the integer comparison $w_i 10000^(i^2)<=6450 dot 9705^(i^2)$ holds. The unconditioned mass of all good proposals over the support of $Q$ is therefore at most
$ 2^384 dot 2048 dot 4 (6450/65536)^1024 (9705/10000)^8996 <2^(-3416). $
The factor four is the odd restriction. Apply the support inequality with $c=1$ and multiply by $p_g$. $square$

The witness count in Appendix H alone does not suffice to remove $p_g$ from this comparison. For that we give an explicit family in the actual proposal law.

#claim("Theorem 16b · An accepted family and public min-entropy")[Under §2,
$ p_g>2^(-2295), quad max_h mu_h (h)<2^(-1505). $
Thus $tv(mu_h,Q)>1-2^(-1121)$ for every distribution on at most $2^384$ public keys. The least denominators for the full and public laws exceed $2^14087$ and $2^14077$, respectively.]

*Proof.* Seek a polynomial $g$ in the table with $g g^*=q$. This asks for a Weil number with a coefficient constraint. The order of the slots matters. Such a polynomial is never invertible modulo $q$, which rules it out for $f$.

Suppose $f$ has odd coefficient sum, is invertible modulo $q$, and $norm(f)_2^2<=4533$. Then $(f,g)$ passes shortness since $norm(g)_2^2=q$. Its second resultant is $q^256$, prime to the first. Also $D(z)>=q$ in every embedding, so the orthogonal quantity is at most $q$. We have a solution
$ F=-g^*, quad G=0, quad c=-(g^* f^*)/D. $
For each root $z$,
$ abs(c(z))=frac(sqrt(q) abs(f(z)),q+abs(f(z))^2)<=1/2. $
Equality would require $abs(f(z))^2=q$. This cannot hold at all roots since the average is at most 4,533. By Fourier inversion every coefficient has magnitude strictly below $1/2$. This solution is canonical and passes the range check.

*The first slot.* For a random $f$ of §2 let $B$ be the event $norm(f)_2^2<=4533$. Its probability is the sum of the coefficients of odd degrees up to 4,533 of
$ (w_0+2 sum_(j=1)^17 w_j z^(j^2))^512 $
divided by $2^8191$, with integer weights $w_j$ from §2. Compute this sum by the recurrence of Appendix L.

#pagebreak()
For each of the 512 roots $z$ modulo $q$, its order is 1,024, and the sign average in that appendix gives
$ abs(pr[B, f(z)=0]-pr[B]/q)<=delta_q. $
In detail, $B$ depends only on magnitudes. For each nonzero Fourier mode first average the independent signs. Take absolute values *before* dropping $bold(1)_B$, leaving the product of absolute cosines from Appendix L with the parity factor two. The zero mode gives $pr[B]/q$ exactly. The error is additive on this joint event and requires no division by $pr[B]$. Using $sqrt(q)/1024<1/8$ and counting each root separately, even the reciprocal pairs, gives
$ pr[B inter I]>=(1-512/q) pr[B]-512 dot 2 ((1+1/10+9/80)/2)^256 > 2^(-63). $
Here $I$ denotes invertibility. The last comparison uses integers alone.

#heading(level:2,numbering:none)[A Jacobi sum in the second slot]
Write $L(x)$ for the discrete log to base 11 modulo $q$, between zero and $q-2$. The dictionary mapping $11^i$ to $i$ over this range has $q-1$ nonzero keys and sends 11 to one. Use
$ g=sum_(x=2)^(q-1) X^(L(x)+2 L(1-x)) in R. $
This is, up to sign and embedding, the classical Jacobi sum with exponents one and two. Bernard and Kučera \[39\], Proposition 5.1, use such sums for short Stickelberger generators. Here it is essential to verify the individual coefficients as well as the product with the conjugate. We only use one explicit element and need no factorisation theorem.

Start with 512 zeros. For each $x$ reduce the exponent to $j$ modulo 1,024. Add one in position $j$ if $j<512$ and subtract one in position $j-512$ otherwise. In order of magnitude zero through seventeen the histogram is
$ 46,86,77,68,52,56,45,19,19,17,10,3,3,6,2,2,1,0. $
The coefficient sum is odd. Exact negacyclic multiplication gives $g g^*=12289$. Move the unique coefficient of magnitude 16 to the constant by a signed shift, with positive sign. For each odd $a$ from 1 through 1,023, substitute $X^a$ in this normalised polynomial. The 512 lists are distinct by integer comparison. Their orbits of 1,024 signed shifts are disjoint since moving the unique maximum back with positive sign identifies the list. All $2^19$ elements have the same histogram and product with their conjugate.

For the histogram $(h_j)$ the total mass of these elements is
$ frac(2^19 product_j w_j^(h_j),2^8191)>2^(-2232). $
The full finite calculation is in #raw("experiments/jacobi_family.py"). Independence now gives the claimed bound on $p_g$. In Corollary 16a remove the factor $2^384$ to bound the unconditioned mass over *one* public key by $2^(-3800)$. Divide by $p_g$ and apply the support inequality. The last assertion follows from $N_0=2^16382 p_g$ and Proposition 13 and Theorem 13a. $square$

In particular the min-entropy bound, meaning a lower bound on the negative binary logarithm of the largest atom, requires no source hypothesis from Appendix M. A bounded fair-bit generator that sometimes fails also has this support limitation if all randomness comes from a short tape. The argument supplies no efficient test for membership in an arbitrary generator’s support. The accepted family is too rare to give a useful rate of delivery.

#pagebreak()


#heading(level:2,numbering:none)[Short vectors under a uniform ratio]
A special public test dispenses with the uniform-key search assumption. The restriction on the norm is crucial. Let $C=16822$, $m=2n$ and
$ cal(R)(h)={ (a,b) in R^2 without {(0,0)} : b=h a mod q, norm(a)_2^2+norm(b)_2^2 <= C }. $

#claim("Theorem 17 · A uniform ratio rarely admits a short pair")[For $h tilde U_q$,
$ xi=pr[cal(R)(h)!=emptyset] < 2^(-1298.6). $
If $a$ must be a unit modulo $q$, the probability is below $2^(-2800)$. Consequently, for the event of returning such a short pair for any delivered key, Theorem 15 gives
$ pr_"hyb" (W) <= epsilon_"int" + 4112 (xi + max_j "Adv"_((P_T)_I)(D_j)). $]

*Proof.* A pair must have $a!=0$, since a multiple of $q$ of this size is zero. Fix the *exact* zero set $Z$ of $a$ among the roots modulo $q$, and let $z=abs(Z)$ and $d=n-z$. Then $b$ vanishes there. The ratio is fixed on the remaining $d$ roots. By the Chinese remainder theorem each such pair works for a fraction $q^(-d)$ of the keys.

The polynomials vanishing on $Z$ form an ideal $I_Z$ of index $q^z$ by the same theorem. A nonzero $v in I_Z$ generates a subideal of index $nm(v)$ in $R$, hence $nm(v)>=q^z$. The arithmetic–geometric mean inequality and Parseval give $norm(v)_2>=q^(z/n)$. In particular $q^(2z)<=C^n$ and $z<=264$. We give two bounds for the number of candidate pairs for this fixed set.

*Counting by a consecutive window.* Among the $n$ cyclic windows of length $d$, some window contains coefficients of $a,b$ of combined squared norm at most $d C/n$, by averaging. Fixing that window and those coefficients determines the rest. Indeed the missing $z$ positions are consecutive around the cycle. Their evaluation matrix on $Z$ is Vandermonde up to row factors and column signs, since wrapping past degree $n-1$ introduces a minus sign. It is invertible. Two lifts of a coefficient here would differ by less than $260<q$, so each lift is unique.


#heading(level:2,numbering:none)[Two bounds with opposite dependence on the zero set]
For $r=97/100$, summing $r^(i^2)$ over $-129<=i<=129$ gives less than $10.16$. Each allowed tuple in the window contributes at least $r^(d C/n)$ to the product sum. Since $10.16^(2n)<281^n r^C$, this gives fewer than $281^d$ choices per window, hence at most $s_z 281^d$ pairs where $s_0=1$ and $s_z=n$ for $z>0$.

*Counting by separation.* Distinct points in $I_Z^2$ are separated by at least $lambda=q^(z/n)$. Lift each point in the ball to the sphere of radius $sqrt(C)$ in dimension $m+1$ by appending the nonnegative square root of its unused squared radius. Distances can only increase. Consider an open cap of half-angle $alpha in (0,pi/2)$ with $sin alpha=lambda/sqrt(2C)$. Any two lifted points have inner product at most $C-lambda^2/2$. Inside the cap both components along its axis exceed $sqrt(C)cos alpha$. Thus the projections onto the $m$-dimensional orthogonal hyperplane have strictly negative pairwise inner products.

There can be at most $m+1$ such projections. Otherwise an affine dependence gives equal positive combinations of disjoint nonempty groups by moving negative coefficients across the equality. Their inner product is negative, impossible for the same vector. A uniform cap axis covers each point with probability
$ (integral_0^alpha sin^(m-1) u dif u)/(integral_0^pi sin^(m-1) u dif u)
  >= (sin^m alpha)/(4m), $
by inserting $cos u$ in the numerator and bounding the denominator by $pi$. Taking expectations proves the second count below.

Simultaneous multiplication by $X$ preserves the zero set, norm and compatible keys. These are orbits of *integer* pairs. Even equality of a shifted pair modulo $q$ here implies equality over the integers by the same coefficient bound. If $X^j a=a$ in $R$, cancellation of $a!=0$ in the field $K$ gives $X^j=1$. Since $X$ has order $2n$ there, each orbit has size $2n$. Count each orbit once, then sum over sets to get
$ xi <= sum_(z=0)^264 binom(n,z)/(2n q^(n-z))
 min(s_z 281^(n-z), (4m(m+1)(2C)^n)/q^(2z)). $
This rational sum is below $2^(-1298.6)$ by raising to the fifth power. For a unit first component the zero set is empty, so only the $z=0$ term contributes. A public verifier checks the relation, so its acceptance under $U_q$ is at most $xi$, proving the last claim. $square$

*Comparison.* Bi and Cheng \[23\] use incompressibility for lower bounds on shortest vectors in random NTRU lattices. Here the public ratio is uniform in a fully split negacyclic quotient. The explicit estimate uses consecutive coordinates, separation within a root ideal and a rotation orbit count. It needs no assumption on the shape of a typical lattice.

The parent trapdoor contains such a pair. This argument does not apply to the signature verification radius. The decision advantage remains a computational assumption.


#heading(numbering:none)[Appendix K · Exact keys with bounded recovery]
Why allow any honest-key bias? Discarding a proposal because the public solvers fail selects keys according to $p(k)$. Retaining the proposal and solving privately at a cap removes this factor. We analyse a second, unhooked protocol, called *T2 with recovery*. It reserves exactly as in §3. It first establishes coprimality, so even an input failing the range test cannot make a private extended gcd likely. The price is a large private circuit on exceptional paths. Both algorithms are finite.

#claim("Theorem 18 · Exact conditional keys")[Use Appendix C with independent proposal and blinder tapes, the atomic irrevocable reservations of §3 and the modifications below. In one honest session with fresh counters, the output is failure or an *exact* draw from $mu$. In the arithmetic hybrid the distance for the whole malicious interaction of Theorem 3 is still below $2^(-135.79)$. There are at most 19,919,664 converted words under the conservative count below. Theorem 12 gives error below $2^(-122.75)$ with interval pads throughout. Using full pads for the extra work preserves the $2^(-123.01)$ bound.]

#heading(level:2,numbering:none)[Recovery rules]
+ Run §7 immediately after reservation. Stop at the sixth keep or the 24th rejection. With six keeps let $G_0$ be their nonnegative gcd. On rejection exhaustion put $G_0=0$.
+ For $G_0>0$ remove all factors of two and trial divide by every odd prime below $65536$, removing every power and retaining the distinct odd primes found. Denote the remaining cofactor, with multiplicity, by $L$. In increasing order for the listed primes, then for $L$ if $L>1$, privately test whether the given divisor divides *both* resultants. Open the resulting bit and discard immediately on one. If all tests return zero and $L=1$, pass. In all other unresolved cases, including $G_0=0$, privately compute the binary gcd and disclose only whether the norms are coprime. Discard if they are not.
+ Search as in §6 with Appendix A's exact public algorithm. If no pair has passed by the 68th keep or the 30th rejection, perform a private canonical completion. On this branch skip the three preliminary updates. Use Theorem 2 on *both* branches and finish with the same range test and public ratio as in §3. No second scalar test is needed.


#heading(level:2,numbering:none)[Proof of Theorem 18 · The law and the transcript]
Every scalar opening is an integer combination of the two norms $a,b'$. Both are positive and odd. Their gcd divides every nonzero $G_0$. A positive test witnesses a nontrivial divisor. If $L=1$ and no test succeeds, a common odd prime would be among the tested primes, a contradiction. The binary test settles every unresolved case. Each passing proposal therefore admits the private solution of §13. The algorithms give the same canonical output by uniqueness. Theorem 2 fixes an already canonical pair since every correction there is zero. Thus a granted proposal delivers under honest execution if and only if it satisfies all five predicates. No assertion about the quality of the masks is needed for this part.

Let $kappa$ denote the independent probability of blinder shortage, $e$ the total early-failure probability including shortage, $u=(1-kappa) p_g$, and $b=1-e-u$. With fresh counters the exact output law is
$ pr[Y=k] = mu(k) u sum_(i=0)^63 sum_(j=0)^15 binom(i+j,i) e^i b^j. $
Indeed any order of $i$ early failures and $j$ spent bad reservations in this range permits one more attempt. Conversely these are all prefixes of a delivery. Given such a prefix a fresh proposal contributes $u mu(k)$. For the cap of 64 total starts, restrict the sum to $i+j<64$. Either formula shows independence of the delivered key from the kinds and order of earlier failures conditional on delivery. Section 12 ensures positive delivery probability. Neither exhaustion nor a public shortage forces constant running time.

In the simulator keep bad proposals genuine. On a good proposal the public factor list is a function of the scalar tape, all common-divisor bits are zero and any binary coprimality bit is one. Thus even the schedule of the additional disclosures is fixed by that tape. The two caps are public and every private fallback yields the same semantic handles as the usual computation. Presample the uniform comparison lists in the new order, with independent coordinates and the new stopping rules. Request a sampled reservation on every good grant. Good transcripts up to reveal in the comparison are independent of the selected key. Any interruption can be replayed at its public boundary. The §8 substitution and quantum argument therefore apply. The order of the lifts has not changed. The expected numbers of ring and scalar masks on a good grant under the comparison are at most three and seven by exactly the disjoint-pair and waiting-time arguments of Appendix B. The larger caps do not increase these bounds. This proves the interaction claim.

For Theorems 14 and 15 a reduction uses precisely these rules when it has the challenge ratio but no corresponding private key. A target good proposal in the uniform comparison uses the independent scalar tape and the constant test answers just described. It then uses the uniform ring search. Private completion has no additional disclosure and the range bit is one. It can therefore generate all these messages, even when interrupted. All other starts use the original simulation. The bounds and continuation restrictions of those theorems remain in force.


#heading(level:2,numbering:none)[Testing a public divisor with private truncations]
The inputs are the 29 nonnegative base-$B=2^128$ digits of each positive resultant. Put $l=3594$. We first give a divisibility test for any odd public $m>1$ and private $0<=x<Q$ where $Q$ is a power of two. Write
$ u=m^(-1) mod Q, quad h=floor((Q-1)/m), quad z=Q-1-h. $
Then
$ [m ∣ x]=1+floor(x u/Q)-floor((x u+z)/Q). $
Indeed the right side tests $x u mod Q <=h$. For that residue $v$ we have $m v=x mod Q$. The inequality makes $m v<Q$, forcing equality over the integers. Conversely if $m$ ∣ $x$ then $v=x/m<=h$. The formula is unchanged if the same multiple of $Q$ is removed from both products before taking the floors.

For a small prime $m$ first replace each norm by
$ x=sum_(i=0)^28 x_i (B^i mod m)<29 B dot 2^16<2^149, $
where $x_i$ are its digits. This preserves divisibility. Use $Q=2^149$. Both inputs to truncation are less than $Q^2$. Four 298-bit truncations and one field product suffice for the common-divisor bit.

For a larger odd cofactor take $Q=B^29=2^3712$ and the original norm as $x$. Form the first 29 digit positions of $x u$ by linear maps, ignoring higher positions. In parallel propagate carries once with and once without adding the digits of $z$. At each position use the sum of at most 29 digit products, an offset digit and the incoming carry. The result is below $29B^2+B+30B<2^262$ and its floor upon division by $B$ is at most $30B$. The two outgoing carries after the last position are the required floors for the truncated product. There are $4 dot 29=116$ truncations and one field product for the two norms. Open one product bit per tested divisor. A discarded proposal can disclose which divisor first gave a positive test. For an unresolved cofactor the binary gcd then discloses a separate coprimality bit.

#heading(level:2,numbering:none)[The exceptional binary gcd]
Decompose all 58 digits. Starting at the two positive odd norms, hold state on equality. Otherwise halve an even member or, if both are odd, replace the larger by half the difference. At least one member stays odd, the gcd is invariant, and on every live step the sum of bit lengths decreases. Pad to $2l$ steps. Test equality to one at termination. A step can use both subtractions, equality, parity and comparison flags and two selections per register among holding, shifting and taking a halved difference. A ripple subtraction needs at most two ANDs per bit since the borrow is the XOR of two disjoint events, that the minuend bit is smaller and that the bits agree with an incoming borrow. A selector uses one AND per bit. Even allowing $32 l$ ANDs per step and $2l$ for the final test gives fewer than $2^30$. Returning one bit to arithmetic brings the total to 59 conversions for this branch.

#heading(level:2,numbering:none)[A finite private solution circuit]
Decompose each input coefficient after adding 32 into six bits. Use signed words of $w=32768$ bits internally. The circuit uses the elementary solver of §13. Compute norms and adjugates for $f,g,D$ recursively. For $v$ of degree bound $m>1$, form $v(X)v(-X)$ in the variable $X^2$, recurse there, and lift the returned adjugate and multiply by $v(-X)$. At degree one return the integer and adjugate one. Multiplying by $v$ proves the recursion. Norms and adjugates use products of at most $n$ and $n-1$ conjugates respectively. The conjugations used here are signed permutations. By submultiplicativity, since the one-norms of $f,g$ are below $2^12$ and of $D$ below $2^24$, the adjugate one-norms are below $2^6132,2^6132,2^12264$. Partial schoolbook sums obey the same absolute product bounds.

Use ordinary extended Euclid on $a,b'$ for $2l+2$ steps, holding state after a zero remainder and substituting a divisor of one on inactive steps. Over two divisions a positive remainder falls by at least a factor of two unless already terminal, by considering whether the first smaller argument exceeds half the larger. The coefficients $u_i,v_i$ in successive rows $r_i=u_i a+v_i b'$ alternate weakly in sign in each column by the subtraction recurrence from the identity matrix. Consecutive rows have determinant $plus.minus 1$. Thus
$ abs(u_i) r_(i+1)+abs(u_(i+1))r_i=b', quad
 abs(v_i) r_(i+1)+abs(v_(i+1))r_i=a. $
The bounds include the final zero row. Products before subtraction fit within $2l$ magnitude bits.

For the resulting solution $F_0,G'_0$ the one-norms are below $2^(14+3594+6132)=2^9740$. Multiply $F_0 f^*+G'_0 g^*$ by the adjugate of $D$ to get a polynomial of one-norm below $2^(9740+13+12264)=2^22017$. Double the numerator, add $nm(D)$ at each coordinate and take signed floor division by $2 nm(D)$ to obtain the canonical shift. Its one-norm is below $2^22018$. Subtracting the shift times $f,g$ keeps all magnitudes below $2^22031$. These bounds leave room in the specified words.


#heading(level:2,numbering:none)[Output widths and worst-case charges]
The exact reduced solution satisfies
$ F=-q g^* /D+c f, quad G=q f^* /D+c g. $
By Parseval the combined squared norm of the first terms is the orthogonal statistic of §2, below $130^2$. Thus each output has magnitude at most $130+2935/2<2048$. Return 1,024 signed 12-bit words, even if the range test will fail. The numerator for Theorem 2 can be recomputed with two polynomial products. The proof there applies because $norm(c)_infinity<=1/2$.

For a conservative Boolean ceiling there are at most $3 dot 18+2+3+2=61$ polynomial products of degree at most 512 including descent, adjugates, Gram computation and reduction. Each needs at most $512^2$ signed multiply-accumulates. With $32(2l+2)$ additional word operations for Euclid and $512n$ for scalar products, shifts, divisions and bookkeeping the total is below $2^25$ word operations. Each uses at most $64w^2$ ANDs. Indeed multiplication can form $w$ partial rows and ripple-add at width $2w$ with conditional sign changes. Division of absolute values forms a trial difference at width $w+1$ and selects by borrow for each of $w$ bits. Apply the quotient sign and decrement for negative nonintegral results. These loops, comparisons and selectors fit the stated allowance, giving at most $2^61$ ANDs for the solution circuit.

At most 447 distinct small odd divisors are tested. Indeed $G_0<2^3601$, while 448 distinct odd primes have product at least $2^448 dot 448!>2^3601$. Thus even testing all the primes and the cofactor costs at most $4 dot 447+116=1904$ conversions. The three §6 updates cost 2,048 conversions on a public solve. The private solve, only on exhaustion, uses 1,024 decompositions and 12,288 bit returns. Therefore the tests and either solution cost at most
$ 1904+max(2048,13312)<=2048+13312 $
before the common correction. Include a further 59 conversions for the binary gcd whether or not used. With 97 ring and 29 scalar draws per grant as maxima the ceiling is
$ C_+ = 16543936+16(73 dot 2561+17 dot 627+59+1024+12288). $
It is 19,919,664, so $2 C_+ < 40000000$. Apply Appendix G with this ceiling. Alternatively assign full pads for the two recovery circuits and for masks beyond the first 24 ring and 12 scalar draws per grant. The original interval ceiling then applies. For the separate conditional transfer of Theorem 4 the full two-charge calculation gives $2 C_+ 2^(-147)+2^(-123)+2^(-135.79)<2^(-121.24)$, assuming that residual bound for this circuit. $square$


#heading(level:2,numbering:none)[How often do the expensive branches run?]
We analyse the fallback frequency on *every* proposal reaching the reservation. In particular a large common divisor of the two resultants need not force the private binary gcd.

#claim("Proposition 19 · Rare private operations")[Fix such a proposal before its fresh masks. The probabilities of invoking the private solution and binary gcd are respectively below $2^(-66.40)$ and $2^(-76.32)$. Their combined expected Boolean cost is below $0.024$ ANDs, excluding conversions. The additional tests and private solution together take fewer than $120.01$ expected conversions, or $0.0069$ on coprime inputs. These counts exclude generating and processing the masks.]

*Proof.* Presample the full lists. Any external stop can only prevent an invocation. If the norms are not coprime the ring search never begins. Otherwise the ring estimates apply independently of range. Put $D_r=d_r+epsilon_r$ and $D_s'=d_s+epsilon_s$. With $T$ as in Appendix A, the private solution probability is at most
$ T(97,30,1/32) + 2^(-68) sum_(j=0)^68 binom(68,j) 0.015^(min(j,34))+97 D_r. $
Indeed $pi>31/32$ and the disjoint-pair proof applies to 68 kept values. The last term pays for all finite observations in advance.

*The scalar law at arbitrary gcd.* Put $d=gcdop(a,b')$. For each polynomial $v$ among $f,g$, Parseval and arithmetic–geometric mean give $nm(v)<=norm(v)_2^512$. At least one squared norm is at most 8,411. Thus $d<=8411^256<2^3338$. In the scalar keep interval of length $31 dot 2^3596$ the admissible points are precisely the multiples of $d$. Their quotients form an interval of $M>=floor(31 dot 2^3596/d)>2^262$ consecutive integers containing zero. This counts values of the first coordinate, independently of the secret scale used for the second.

To see the law, let $A=a/d$, $B'=b'/d$. The first image $a r+b'lambda$ has image $d ZZ$ and kernel $(-B',A) ZZ$ by coprimality. Above a fixed multiple, the second image $-b' r+a lambda$ therefore runs over one coset of $(D_s/d) ZZ$. The matrix determinant is still $D_s$, so the same half-open offset cell of Theorem 1 has exactly $D_s$ points. For each offset the first draw is fixed inside its box by the same margin. Each independent half of the second draw contains exactly $H_s=2^(7262-s)$ consecutive integers. Since $2^s D_s<2^7189$, its length divided by $D_s/d$ exceeds $2^73 d$. The same variance calculation gives relative error at most $epsilon_s$ for each coset. Summing the disjoint offset events gives mass
$ d/2^3601 (1 plus.minus epsilon_s) $
at each kept multiple in the exact experiment, at any fixed thresholds. No other point can be kept.

The comparison assigns exactly $d/2^3601$ to each multiple and all remaining mass to rejection. Its rejection probability differs from $1/32$ by at most $d/2^3601<2^(-262)$ by counting multiples. The censored variation is at most $epsilon_s$. The argument for $d_s$ needs no coprimality. Compare 29 raw observations together at cost $29D_s'$ before selecting any keeps. There is no assertion of a uniform finite-precision error after conditioning on a keep.

#heading(level:2,numbering:none)[A divisor tail for the hidden gcd]
In the comparison, given any pattern with six keeps the six quotients are independent uniforms on the same $M$ integers. When $G_0>0$, a false test at a prime $p$ means $p ∣ G_0$ and $p$ does not divide $d$, so $p ∣ G_0/d$. A false test at $L>1$ means $L$ does not divide $d$. Some prime in $L$ therefore occurs with higher exponent in $G_0$ than in $d$. This prime is at least 65,536 and divides all six quotients. Repeated factors in $L$ are essential to this argument.

The all-zero case is covered by the divisor 65,536. Otherwise a common divisor cannot exceed $M$. For $2<=j<=M$ the chance of divisibility by $j$ in one quotient is at most $1/j+1/M<=2/j$. The binary probability is therefore bounded by
$ P_B=T(29,24,1/32+2^(-262))+64/(5 dot 65535^5)+29D_s'. $
For the number of false small tests sum the divisor probabilities instead. Its range is at most 447 so its mean is at most
$ u=sum_(j=3)^100 (1/j+2^(-262))^6+64/(5 dot 100^5)+447 dot 29D_s'<0.00172. $
Both tails integrate $64/x^6$. At most one small test is true and at most one large test occurs. On coprime proposals all small tests are false and a large test forces the binary branch in the uninterrupted run.

Write $P_R$ for the ring bound above. Thus $2^61 P_R+2^30 P_B<0.024$. Extra conversions are bounded in expectation by
$ 4(1+u)+116+59P_B+13312P_R<120.01. $
For coprime inputs replace the first two terms by $4u+116P_B$, giving the sharper bound. $square$

These are costs on demand. For example a single solver invocation can require provisioning for $2^61$ ANDs. Nor do the averages cover conversion gates, public computation or network messages. The reference evaluates the arithmetic tests and integers, charging padded ceilings for the Boolean circuits. It supplies no gate-level backend.

#heading(numbering:none)[Appendix L · What can be proved about the proposal rate?]
The proofs above need no measured success rate. It is nevertheless useful to isolate the missing rate estimate. Let $I,S,C$ denote invertibility, shortness and coprime resultants. Let $E$ be the event of shortness, the orthogonal test, generation of the unit ideal and the canonical range test. On the unit ideal the canonical solution is defined even when the two norms share a rational prime.

#claim("Proposition 20 · Three tests jointly")[Under the §2 proposal,
$ 0.506844920<pr[S]<0.506844921, quad pr[I,S,C]>0.482608, $
$ 0.040797<pr[I^c]<0.040811, quad pr[C^c]<0.00782, $
$ pr[E]-0.024237 < p_g <= pr[E]. $
This argument leaves $pr[E]$ unevaluated. Appendix AA bounds it numerically.]

#heading(level:2,numbering:none)[Proof · The exact shortness count]
Let $c_j$ count the table tapes of magnitude $j$, adding opposite signs. Define $P(x)=sum_(j=0)^17 c_j x^(j^2)$ and $V=P^n$. Comparing coefficients in $P V'=n P' V$ gives
$ V_0=c_0^n, quad k c_0 V_k=sum_(1<=j<=17, j^2<=k) ((n+1)j^2-k)c_j V_(k-j^2). $
Thus only 16,823 nonnegative integer coefficients are needed. Parity of the coefficient sum is parity of the squared norm. Hence
$ pr[S]=2^(-16382) sum_(i+j<=16822, i " and " j " odd") V_i V_j. $
The indicated inequalities follow by integer comparison, using a running sum for the inner loop.

The remaining proof uses two distinct estimates. A general Fourier bound works even at prime ideals of arbitrarily large norm. A second estimate averages coefficient signs at a single root. It lets us intersect a divisibility event with the shortness test at almost no loss.


#heading(level:2,numbering:none)[A uniform estimate on odd-index ideals]
Let $X$ have the signed coefficient law, $phi(t)=bb(E) cos(2 pi t X)$ and $eta=10^(-4)$. On the centred half-period one has
$ abs(phi(t)) <= cases(exp(-256t^2) & "if " abs(t)<=1/6, eta & "if " 1/6<=abs(t)<=1/2). $
Here is a finite rational verification. Write $x=cos(2 pi t)$ and $T_j (x)=cos(j arccos x)$. Form $F(x)=2^(-16) sum c_j T_j (x)$ by $T_0=1,T_1=x,T_(j+2)=2x T_(j+1)-T_j$. Then $phi(t)=F(cos(2 pi t))$ by the signed weights. As $abs(t)$ increases from zero to $1/2$, the argument decreases from one to $-1$, passing $1/2$ exactly at $1/6$. On each closed interval $[i/32,(i+1)/32]$, $-32<=i<32$, use $x=(i+u)/32$. With either sign the polynomial
$ cases(eta plus.minus F(x) & i<16, ((1+x)/2)^26 plus.minus F(x) & i>=16) $
has nonnegative Bernstein coefficients in degree 26. Explicitly, for coefficients $a_j$ in powers of $u$, check the 27 sums $sum_(j=0)^h a_j binom(h,j)/binom(26,j)$ for $0<=h<=26$. These are the required coefficients by expanding $u^j (u+1-u)^(26-j)$, and the basis polynomials are nonnegative. Finally $cos(pi t)^52<=exp(-26 pi^2 t^2)$ by integrating $tan x>=x$ on the positive range in use. This proves the asserted estimates.

For any ideal $frak(a)$ of odd index $A$ and any residue $x_0$, we claim
$ abs(pr[f=x_0 mod frak(a)]-1/A)<=cases(2 dot 10^(-16) & A<=2^43, 2.1 dot 10^(-12) & "all " A). $
Intersect the ideal with the kernel of evaluation at one modulo two, obtaining $J$ of index $2A$ since the indices are coprime. Fixing the residue and odd parity fixes one coset of $J$. Orthogonality of the characters of $ZZ^n/J$ bounds the discrepancy by
$ 1/A sum_(t!=0) product_i abs(phi(t_i)), $
where the sum runs over the nonzero classes of the coefficient dual $J^∨$ modulo $ZZ^n$ with centred representatives.


#heading(level:2,numbering:none)[Packing the exceptional characters]
Indeed the characters are represented by $exp(2 pi i ⟨t,f⟩)$ in this dual quotient. Averaging the exponentials gives the coset indicator by orthogonality. The product comes from independent coefficients before conditioning, and odd conditioning multiplies the result by two.

The dual is closed under multiplication by $X$ because the signed shift is orthogonal and preserves $J$. For $0!=t in J^∨$, $t R$ is a full sublattice of $J^∨$ so $nm(t)>=1/(2A)$. Parseval gives separation at least $L=(2A)^(-1/n)$. If $j$ coordinates have magnitude at least $1/6$, the summand is bounded by $eta^j$ times the exponential of $-256$ times the squared norm on the other coordinates. This squared norm is at least $L^2-j/4$.

For $A<=2^43$ we have $L^2=(2A)^(-1/256)>7/8$. For $j<4$ substitution gives a bound of $eta^4$, which holds also for $j>=4$. Likewise for $L^2>=9/16$ the bound $eta^3$ follows by checking $j<3$. Divide the sum of fewer than $2A$ terms by $A$.

In the remaining case set $rho^2=7/64$. The same $eta^3$ suffices unless at most two coordinates are large and the others have norm below $rho$, since $exp(-256 rho^2)<eta^3$. Let $Z$ count these exceptions. For each centred exceptional representative $t$ select a two-element set covering all its large coordinates, with complementary projection $P$ of rank $n-2$. At each centre $b=t+k$ for $k in ZZ^n$ use the same projection. Retain points $x=b+u$ with $norm(u)_2<r=L/sqrt(2)$ and $⟨P u,P t⟩<=0$. Reflection $u mapsto -u$ pairs the halves, retaining at least half the volume even when $P t=0$. For every retained point,
$ norm(P x-P k)_2^2=norm(P t)_2^2+2⟨P t,P u⟩+norm(P u)_2^2<rho^2+r^2. $

All centres are distinct points of the full dual since $ZZ^n subset.eq J^∨$ and distinct representatives differ modulo $ZZ^n$. Thus for any two centres $b,b'$ whose balls contain $x$,
$ 2⟨b-x,b'-x⟩ < 2r^2-L^2=0. $
The affine-dependence argument of Theorem 17 gives multiplicity at most $n+1$ in $RR^n$, including translates of a single class.


#heading(level:2,numbering:none)[A sign average that preserves shortness]
Integrate this periodic sum of indicators over the half-open unit cube. For one representative, summing the integrals for its integer translates is integration over a tiling of all of $RR^n$, giving its retained volume at least once. The projected coordinates in the cube lie in the image modulo one of the $(n-2)$-ball just obtained, while the other two coordinates have measure at most one. Sum this volume bound over choices of omitted coordinates and use the multiplicity bound. With $V_m$ the volume of the Euclidean unit ball in dimension $m$, this gives
$ Z V_n r^n/2 <= (n+1)binom(n,2) V_(n-2) (rho^2+r^2)^((n-2)/2). $
The grid neighbourhood on the right has at most the volume of the projected Euclidean ball, even if that ball wraps. Since $1/A=2L^n$ and $V_(n-2)/V_n=256/pi$ by integration in two coordinates,
$ Z/A <= 4(n+1)binom(n,2) 256/(3 rho^2) (2rho^2+9/16)^256 < 10^(-16). $
This proves the uniform bound after adding $2 eta^3$. All exponential comparisons can use the first 90 positive series terms for the reciprocal exponential.

*Sign average.* Suppose $p=1 mod 1024$ is prime, $z$ has order 1,024 modulo $p$, and $B$ is any event depending on the magnitudes of $f$. Conditional on magnitudes, signs of the nonzero coefficients are independent fair signs, even after parity conditioning. For any nonzero residue $t$, the corresponding Fourier coefficient weighted by $bold(1)_B$ has magnitude at most
$ 2 product_(i=0)^(n-1) bb(E) abs(cos(2 pi t z^i X/p)). $
Take the absolute value after averaging the signs, drop the indicators of odd parity and of $B$, then factor. By Cauchy–Schwarz and arithmetic–geometric mean this is at most
$ delta_p = 2 ((1+0.1+0.9 sqrt(p)/1024)/2)^256 $
for $p<=2^19$. To see this, square each cosine and average over $i$. The negative half of the subgroup contributes the same sum. For nonzero $X$ the average of $cos(4 pi t z^i X/p)$ has absolute value at most $sqrt(p)/1024$. Indeed if $H$ denotes that subgroup, the exponential sums over $H$ are constant on its multiplicative cosets. Writing $A(t)$ for these sums, orthogonality gives $abs(H) abs(A(t))^2 = sum_(u in t H) abs(A(u))^2 <= sum_(u mod p) abs(A(u))^2=p abs(H)$ for $t!=0$. Zero has mass below $0.1$.


#heading(level:2,numbering:none)[Summing the arithmetic losses]
Fourier inversion now gives $abs(pr[B, f(z)=0]-pr[B]/p)<=delta_p$. We may fix $g$ and take $B=S$. We may also apply the estimate successively to $f,g$. For any two roots $z,z'$ the joint probability of $S$ and both vanishing events is at most
$ pr[S]/p^2+2delta_p/p+delta_p^2. $
Indeed for each fixed $g$ bound the vanishing probability with shortness over $f$ by the conditional shortness probability divided by $p$, plus $delta_p$. Multiply by the indicator of $g(z')=0$ and average over $g$. The error is at most $delta_p (1/p+delta_p)$. In the main term reverse the order of integration, fixing $f$ and applying the bound to $g$ with the remaining shortness constraint. This adds $delta_p/p$. Use $sqrt(p)/1024<=3/4$ here and $1/8$ at $q$. In particular $pr[S,I^c]<=512(pr[S]/q+delta_q)<0.02111683$. For $I^c$ alone use the ordinary two- and three-term union bounds on the 512 root events. Intersections of $j$ distinct events have index $q^j<=2^43$ for $j<=3$, proving both displayed bounds of Proposition 20 for $I^c$.

Let $d$ be the residue degree at an odd prime $p$ as in Appendix A, $a=p^d$, $b=n/d$, and $M=2^39$. A common prime divisor of the two norms requires vanishing in one of the $b$ prime ideals of index $a$ on each side. At $a<=M$ charge
$ b^2 (1/a+2 dot 10^(-16))^2 $
by independence. For $I$ omit $p=q$. To include $S$ as well, replace the square by the preceding joint bound at linear primes up to $2^19$.

At $a>M$, one table polynomial belongs to at most 113 such distinct prime ideals in total. They are pairwise comaximal and their index product divides its norm, bounded by $(512 dot 17^2)^256 < M^114$. Condition on the first polynomial and sum the second one's probabilities only for these primes. This costs at most $113 dot 512 (1/M+2.1 dot 10^(-12))<0.000000227$. Neither polynomial is zero, and parity excludes two.


#heading(level:2,numbering:none)[Finite sums and the unresolved mass]
For clarity the remaining comparisons are specified here down to the truncation points. The upper bounds for sums may round each prime contribution upwards to the next multiple of $2^(-100)$.

+ For $d=1$ through $2^26$, test $1024k+1$ for $1<=k<65536$ by division by primes at most 8,192, excluding the number itself. There are 7,765 primes. Their original sum is below $0.00781551$.
+ For the remaining linear primes bound the sum by the whole progression up to $M$. With $e=2 dot 10^(-16)$ this contributes at most
$ 512^2 (1/(1024^2 dot 65535)+26e/1024+2^29 e^2)<0.000003815 $
  by integration for the square and 13 dyadic blocks for the cross term.
+ For higher degrees enumerate odd primes below $2^20$ by sieving. Double $d$ from one until $p^d=1 mod 1024$, retaining $p^d<=M$. The sum is below $6 dot 10^(-10)$.

Combining the rational sums gives $pr[C^c]<0.00782$, $pr[I,C^c]<0.006084$ and $pr[S,I,C^c]<0.00311926$. For failure of the unit ideal both polynomials must vanish in the same prime ideal, so the linear and large sums may each be divided by 512. This gives a bound below $0.0000154$. Finally
$ pr[S]-pr[S,I,C] = pr[S,I^c]+pr[S,I,C^c] < 0.024237. $
Use the more precise two terms just proved with the lower endpoint for $pr[S]$ to obtain the joint bound. Since $E subset.eq S$ and $p_g=pr[E,I,C]$, we have $pr[E]-p_g<=pr[S]-pr[S,I,C]$. This only uses containment in $S$. The event $E$ itself need not imply $I$ or $C$. $square$

The distinction between these two events matters. The orthogonal test involves the reciprocal of the entire Gram spectrum. The range test depends on the fractional coefficients of the private projection. Neither event is invariant under arbitrary individual sign changes. Replacing $S$ by $E$ inside the sign average would assume exactly the independence that calculation avoids.

#pagebreak()
#heading(numbering:none)[Appendix M · A separate test of honest availability]
The delivery law does not require an empirical pass rate. For readers concerned with the frequency of honest exhaustion we give a reproducible statistical test, with its randomness hypothesis exposed. This is an experiment on the exact discrete proposal of §2. No external key generator is involved.

Let $p_b$ be the probability that a proposal passes invertibility, shortness and the orthogonal test but fails a remaining predicate. Thus the probability of entering the late computation before blinder shortage is $p_g+p_b$. The prespecified joint alternative is
$ p_g>3/50, quad p_b<1/50. $

#claim("Proposition 21 · Error of the public test")[Under a single draw of independent uniform source bits, the chance the test below passes while either inequality is false is below $2^(-150)$. If the two inequalities hold, the probability of delivery in one uninterrupted session with fresh counters exceeds $0.979$ in T2 and $0.980$ with recovery, under either counting convention of §3.]

#heading(level:2,numbering:none)[A short public random file]
For each of 1,025 columns draw an independent polynomial of degree at most 159 with independent uniform coefficients modulo 65,537. Use independent 17-bit integers, rejecting values at least 65,537. Evaluate each polynomial at $9^i$ for $i=0,...,32767$. Repeated squaring gives $3^32768=-1 mod 65537$. Squaring once more gives one. Since every proper divisor of 65,536 divides 32,768, the order is exactly 65,536. Those distinct powers are units and exhaust all the nonzero residues, proving primality. Squaring three therefore gives an element of order 32,768. At any 160 rows the evaluation matrix is invertible by the Vandermonde determinant. The row vectors are therefore 160-wise independent, each with independent uniform entries.

In each row skip 65,536. Split the first 1,024 remaining words into equal halves. For each half use §2's table in increasing signed order and the low 15 bits of the last word for the specified parity. If too few words remain, classify the row as unknown. For analysis fill missing words with fresh independent 16-bit words. Fix any subset of at most 160 rows. Before skipping, every field entry in this submatrix is independent and uniform. Conditioning on the full skip pattern *in those rows only* is a product of single-entry constraints. The surviving entries are independent and uniform below 65,536. This remains the law of the retained and filled words for every such pattern. No conditioning on the other rows is needed. Thus the completed proposals have the right law and remain 160-wise independent.

#heading(level:2,numbering:none)[Integer verdicts]
Certify a good row only if all five predicates hold. Count an early failure only with proof of failure of one of the first three. All other rows, even inconclusive computations, go into the unknown count. Write $G,E,U$ for these counts. Pass for $G>=2650$ and $U<=128$. In particular $G$ is at most the actual number of good rows and $U$ at least the actual number of late bad rows, simultaneously for every filling of the short rows.

A solver and a floating-point Fourier transform merely propose witnesses. For example, for a proposed integral inverse approximation $u$ set $T=2^40$ and $e=norm(D u-T)_1$. Require $e<T$. At each embedding $z$, positivity of $D(z)$ gives
$ (T-e)/D(z) <= op("Re") u(z) <= (T+e)/D(z). $
Average to enclose $[X^0]D^(-1)$ between $u_0/(T+e)$ and $u_0/(T-e)$. For a proposed solution put $V=F f^*+G g^*$. Then
$ norm(V u)_infinity >= (T-e) norm(V/D)_infinity $
by the triangle inequality for convolution. The strict test $2norm(V u)_infinity<T-e$ suffices for canonicality. Check the equation, range, shortness and both integer norms separately. Invertibility follows precisely from nonvanishing of the first norm modulo $q$. Each fixed-width convolution of vectors $x,y$ checks $512 norm(x)_infinity norm(y)_infinity<2^63$. The two ordinary positions folded into any negacyclic position use at most 512 products together. The Gram and mixed numerators add pairs of convolutions with individual factors bounded by 17 and 127. The field transform uses a sum or difference of one residue and one product of residues below 65,537, which fits in signed 64 bits. A witness too close to a boundary may be inconclusive.

#heading(level:2,numbering:none)[Confidence and delivery]
*Proof of Proposition 21.* Under $p_g<=3/50$ independently promote zeros of the true good indicators until each marginal is $3/50$. Under $p_b>=1/50$ instead thin the true late-bad indicators until each marginal is $1/50$. Each operation preserves 160-wise independence and only increases the chance of the relevant one-sided tail. With $m=32768$ and $X$ the corresponding modified count, the expectation of every polynomial in $X$ through degree 160 matches that of a binomial count.

For probabilities $a/b$ and thresholds $t$, compute
$ D(a,b,t)=bb(E) (b X-a m)^160 /(b t-a m)^160. $
In the falling factorial basis $(X)_j$, multiplication by $b X-a m$ sends $(X)_j$ to $b(X)_(j+1)+(b j-a m)(X)_j$. Start at one and iterate 160 times. Substitute $(m)_j (a/b)^j$ for the expectations. The sum $D(3,50,2650)+D(1,50,128)$ is below $2^(-150)$ by integer comparison. Markov's inequality applies since $2650>3m/50$ and $128<m/50$. A false acceptance implies the relevant tail for at least one violated claim. This proves the error bound.

Let $a$ now be a lower bound on success at a good grant, $0.982$ by Appendix A or one by Appendix K. Extend the honest attempts independently beyond the stopping times. Failure requires no delivery in 64 potential starts or no success in 16 potential grants. Each start succeeds with probability at least $(1-2^(-218))(3/50)a$. Each grant succeeds with probability at least $a p_g/(p_g+p_b)>3a/4$ by independent thinning at the early tests and blinder cap. The union bound gives failure probability at most
$ (1-(1-2^(-218))(3/50)a)^64 +(1-3a/4)^16, $
which gives the stated numbers. $square$

#claim("Corollary 21a · A sufficient condition for delivery")[The single inequality $p_g>=0.059619$ suffices for delivery above $0.979009$ in T2 and $0.980419$ with recovery, under the same honest conditions. This implication uses no statistical test.]

*Proof.* In the preceding union bound use $a=0.98290$ or $1$ and bound $p_g+p_b$ above by $pr_T [S inter O]<0.12013$ from Theorem 23. This gives
$ 1-(1-(1-2^(-218))0.059619 a)^64-(1-frac(0.059619 a,0.12013))^16 $
as a lower bound. Direct rational evaluation proves both claims. Theorem 57 verifies this premise independently of the test. Corollary 60 sharpens both bounds. $square$

#heading(level:2,numbering:none)[What was observed]
The rule was recorded at revision #raw("4292c53") before drawing the sample. The first public file was retained at #raw("f498780") before computing any verdict. It contains 164,000 field coefficients encoded in increasing degree order within each column. The replay checks every row. The counts were $G=3044$, $E=29689$ and $U=35$. The test passed. The 35 include nine short rows, one inconclusive orthogonal test, four inconclusive canonical cells, five out-of-range hints and 16 pairs with a common resultant divisor. All 35 count against the upper threshold.

The source was the operating system's random byte generator. The sample and arithmetic are reproducible. The independence and uniformity of the original bits cannot be certified by replaying the file. The error bound is over a fresh prescribed experiment. It is neither a posterior probability nor a deterministic theorem on $p_g$. No statistical security bound in this paper uses the outcome.

#pagebreak()
#heading(level:2,numbering:none)[A second question about the same file]
Is $N_0$ a power of two? This question was suggested by the exact-law analysis. The following *retrospective* test has its own error calculation. No new source bits or row assignments are used. Theorem 58 gives a deterministic answer separately.

For a proposed upper bound $p<=a/b$ on the success probability of a Bernoulli indicator and a certified lower count $t$, put $k=80$. Define
$ K(n,k,x)=[z^k](1+(b-a)z)^x(1-a z)^(n-x). $
These are scaled Krawtchouk polynomials, as in Benjamini, Gurel-Gurevich and Peled \[27\], equation (22). The following one-sided rule uses only their second moment and finite differences. Put $Y=K(m,k,t)$, $m=32768$. If $Y<=0$ or any of
$ K(m-j,k-j,t), quad 1<=j<=min(k,m-t), $
is negative, report one. Otherwise report
$ p_* (t,a,b)=min(1,frac(binom(m,k)(a(b-a))^k,Y^2)). $

*Validity for every level.* Under the proposed upper bound, promote the actual successes independently to marginal $a/b$. Write $X$ for this enlarged count, so $X>=t$. Then $K(m,k,X)$ is the sum over $k$-subsets of products of $b B_i-a$, where $B_i$ are the enlarged indicators. Distinct subsets have zero expected cross product since a singleton factor is centred, and $2k$-wise independence suffices. Each square has expectation $(a(b-a))^k$. Thus the numerator above is exactly the second moment.

Taking a forward difference in $x$ gives $b K(n-1,k-1,x)$ by subtraction of the generating polynomials. The displayed checks make every available forward difference through order $k$ nonnegative at $t$. Higher differences vanish. Hence $K(m,k,x)>=Y$ at every integer $x>=t$ through $m$ by the binomial expansion of the shift operator. For any fixed $0<alpha<1$, a reported value at most $alpha$ implies that the square at $X$ is at least its mean divided by $alpha$. Markov bounds this event by $alpha$, even when the lower count $t$ is read from the file after seeing the sample.

If $N_0$ is a power of two then $p_g=N_0/2^16382$ is a power of two. Thus either $p_g<=1/16$ or $1-p_g<=7/8$, since there is no power of two strictly between $1/16$ and $1/8$. The actual counts of good and nongood rows dominate $G$ and $E$ respectively for every filling. Use the larger of $p_* (G,1,16)$ and $p_* (E,7,8)$. If either null holds, the event that both values are at most $alpha$ has probability at most $alpha$. Exact binomial expansion at $G=3044,E=29689$ gives a maximum below $2^(-221)$. Under the stated source model this procedure rejects the null at level $2^(-221)$. The bound concerns the procedure’s probability of falsely rejecting a true null. The interval $(1/16,1/8)$ is the alternative. Theorem 23 independently rules out the upper branch. We keep both checks so this test also stands without Appendix O. No exact count or posterior probability follows.

#pagebreak()
#heading(level:2,numbering:none)[Separating coefficient range]
We can apply the same inequality to the loss
$ rho=pr_T [S inter O inter I inter C inter R_"bad"], $
where $S,O,I,C$ denote the four predicates named in Appendix O and $R_"bad"$ means that a canonical coefficient lies outside the allowed range. A row is complete when at most one field entry has to be skipped. Its probability of being incomplete is at most
$ binom(1025,2) 65537^(-2)<2/10000 $
by a union bound. Completeness depends only on the skip pattern and is independent of the filled proposal, within every set of at most 160 rows. For the new question count only simultaneous occurrences of completeness and the event in $rho$.

The 3,044 certified good rows and all certified early failures are outside that event. So are the 16 with common divisors and nine with incomplete words. For each of the remaining ten rows, evaluate the orthogonal test with the integer adjugate. Test the two resultants and $f$ modulo $q$. If all tests pass, use Proposition 13's adjugate formula for the canonical completion and check the range. Among the ten rows, five are good and five fail the range test. The five failing rows in one-based order are 286, 14,222, 14,565, 27,939 and 29,445. The maxima of the absolute coefficients are respectively 130, 129, 133, 128 and 128. This calculation leaves the original verdicts untouched.

If $rho>=9/2000$, the probability of the *complement* of the counted event is at most $1-(9998/10000)(9/2000)$. Thus use
$ p_* (32768-5,2 dot 10^7-9998 dot 9,2 dot 10^7) <2^(-170). $
This is a test of an absolute probability over proposals, independently of what fraction of them pass the four prior predicates. No independence of the predicates is assumed.

*Scope of retrospective inference.* For example, allow any of the 80 degrees $1<=k<=80$ and either the test for a power of two or the range test at any positive multiple of $1/2000$ below one. For any fixed level $alpha$ the probability of a false rejection anywhere in this family is at most $160000 alpha$ by a union bound. At level $2^(-170)$ per test this is below $2^(-152)$. This calculation addresses selection within that family only. It supplies no guarantee for arbitrary other questions chosen after looking at the data. Both error calculations require the source hypothesis of Proposition 21. No assertion about the randomness of a fixed string follows.

*Implications under the same alternative.* If $p_g>3/50$, Theorem 26 bounds the probability of an additional eligible rotation class under the parent by $2^(-144)$. Corollary 16a gives, simultaneously for every public distribution $Q$ on at most $2^384$ values,
$ tv(mu_h,Q)>1-2^(-3411). $
Indeed $50/3<2^5$. Here $mu_h$ is the public marginal of the parent. Neither inference asserts computational distinguishability. Theorem 59 strengthens both conclusions without the sampling hypothesis of Proposition 21.

#pagebreak()
#heading(numbering:none)[Appendix N · A certified Gaussian reference]
The table-law problem involves two negatively related statistics. To quantify the difficulty, replace the 1,024 coefficients temporarily by independent real Gaussians of mean zero and variance $v=134569/8192$, the variance of a single table entry. Drop parity. In each conjugate pair let $X_j=D(z_j)/(512v)$. The real and imaginary parts of the evaluations, divided by $sqrt(256v)$, form a standard normal vector by Fourier orthogonality. Thus the 256 variables $X_j$ are independent with density $x exp(-x)$ on the positive half-line. Put
$ A=sum X_j, quad B=sum 1/X_j, quad a=16822/(2v), quad b=(72107278641426 dot 512^2 v)/(2^33 q^2). $
Shortness and the orthogonal test are $A<=a$ and $B<b$. In particular $512<a<513$ and $239<b<240$. The coefficient law, dependence and parity in the actual problem are different.

#claim("Proposition 22 · The two tests in the continuous model")[The Gaussian probability $P=pr[A<=a,B<b]$ lies in $[0.096013,0.096014]$. This calculation gives no proposal probability for the discrete generator.]

*Proof.* We give an interval computation with explicit truncation bounds. An upper-tail deviation of $B$ is awkward because even a single reciprocal has infinite second moment. Instead work on a square torus of side 256 with the positive measure weighted by $exp(-B/16)$. Each frequency of this measure is the 256th power of a two-variable transform. We first show that only a small rectangle of frequencies must be evaluated.

#heading(level:2,numbering:none)[Fourier decay from two summands]
Let $tau=1/16$, $u,w$ real and
$ chi(u,w) = integral_0^infinity x exp(-(1+i u)x-(tau+i w)/x) dif x. $
Take two independent variables $X,Y$ of the indicated gamma law. Their sums $s=X+Y$ and $t=1/X+1/Y$ have density
$ 2s^(3/2) exp(-s)t^(-3) (s-4/t)^(-1/2), quad s,t>0, quad s t>4. $
Indeed the fraction $X/s$ has density $6r(1-r)$ independent of $s$, which has density $s^3 exp(-s)/6$. Set $t=1/(s r(1-r))$ and sum the changes of variables on both halves. Given $s$, write $t=4/s+y$. The conditional density of $y>0$ is
$ (3/4)(4/s)^2 (y+4/s)^(-5/2) y^(-1/2). $

By independence $chi^2$ is the integral of this two-summand law with factor $exp(-"i" u s-(tau+"i" w)t)$. Fix $s$ and write $c=4/s$. For $w!=0$ use Cauchy's theorem on the sector bounded by the positive real axis and $y=-"i" op("sign")(w) r$ for real $r>0$, cut at radii $epsilon,R$. On this sector take principal powers of $y$ and $c+y$. Neither meets the cut away from zero. At angle $-op("sign")(w)theta$ the exponential has modulus
$ exp(-tau c-r(tau cos theta+abs(w)sin theta))<=1. $
The $epsilon$ arc thus costs $O_s (sqrt(epsilon))$ and the $R$ arc costs $O_s (R^(-2))$ since $abs(c+y)>=abs(y)$. On the rotated ray the modulus of the exponential is at most $exp(-abs(w) r)$ and $abs(c+y)>=c$. Thus the absolute integral at fixed $s$ is bounded by
$ 3/4 c^(-1/2) integral_0^infinity r^(-1/2) exp(-abs(w)r) dif r=(3sqrt(s))/8 sqrt(pi/abs(w)). $
This integrable bound is uniform in $u$ because the other phase has modulus one. Average over $s$ to get
$ abs(chi(u,w))^2 <= (3/8) bb(E) sqrt(s) sqrt(pi/abs(w)) <= 3/4 sqrt(pi/abs(w)). $
The last inequality uses $bb(E)s=4$.

Instead fix $t$, set $c=4/t$ and rotate $s-c$ through angle $-op("sign")(u)pi/2$ for $u!=0$. The same sector avoids both cuts. The small arc still costs $O_t (sqrt(epsilon))$. The large arc is bounded by a polynomial in $R$ times $exp(-R min(1,abs(u)))$, since $cos theta +abs(u) sin theta>=min(1,abs(u))$ throughout. On the rotated ray the exponential contributes at most $exp(-c-abs(u) r)$ independently of $w$. Bound $abs(s)^(3/2)$ by $(c+r)^(3/2)<=c^(3/2)+(3/2)sqrt(c)r+r^(3/2)$ by integrating $sqrt(c+r)<=sqrt(c)+sqrt(r)$. Since $2t^(-3)abs(dif t)=c dif c/8$ with reversed limits, dropping $exp(-tau t)$ gives
$ abs(chi(u,w))^2 <= (15 pi)/(64 sqrt(abs(u))) + (9 pi)/(128 abs(u)^(3/2)) + 1/(8 abs(u)^2). $
Explicitly, after multiplying by eight the three constants are $Gamma(7/2) Gamma(1/2)$, $(3/2) Gamma(5/2) Gamma(3/2)$ and $Gamma(2)^2$, respectively. They follow by integrating powers against $exp(-c)$ and $exp(-abs(u)r)$, using $Gamma(1/2)=sqrt(pi)$ and integration by parts. Both rotations were performed in one variable at a time, and the displayed absolute integrals justify integration of the resulting bounds.

#heading(level:2,numbering:none)[Periodisation and a small rectangle]
Let $u_i=2pi i/256$ and $w_j=2pi j/256$ for integer indices, writing $"i"$ for the imaginary unit in the next formula. Put
$ U_i=1/256 integral_392^a exp("i" u_i s) dif s, quad V_j=1/256 integral_0^b exp((tau+"i" w_j)t) dif t. $
Sum $chi(u_i,w_j)^256 U_i V_j$ for $abs(i)<=82$, $abs(j)<=164$ to obtain $C_0$. The full series gives the expectation of
$ exp(-tau(B-B')) 1_{A' in [392,a]} 1_{B' in [0,b]}, $
where $B'$ is the representative in $[0,256)$ and $A'$ in $[392,648)$. Indeed these factors integrate the Fourier series of the weighted measure over the two intervals. The coefficients are absolutely summable by the next bound, so Fourier inversion applies. For example, the continuous series has all the required coefficients, hence agrees as a measure by uniform approximation by trigonometric polynomials. Boundaries have zero mass by the two-summand density.

Outside the rectangle $R=max(abs(u)/2,abs(w)/4)>=1$. The preceding inequalities yield $abs(chi)^2<=(2/3)/sqrt(R)$. The region $2^h<=R<2^(h+1)$ has at most $328 dot 654 dot 4^h$ frequency pairs by counting grid points. Also $abs(U_i V_j)<=exp(15)$. Thus the omitted absolute sum is bounded by
$ delta= (11/4)^15 dot 328 dot 654 (2/3)^128 /(1-2^(-62)) < 10^(-10). $

A spurious direct-sum contribution needs $A>=648$ or $A<=257$. A spurious reciprocal-sum contribution has weight at most $exp(-16)$. A missed true point must have $A<392$. Let $D(z)=(z/512)^512 exp(512-z)$. This bounds the corresponding one-sided tail of $A$ by Markov applied to $exp((1-512/z)A)$ and the gamma transform $(1-t)^(-512)$. Consequently
$ C_0-delta-D(648)-D(257)-(3/8)^16 <= P <= C_0+delta+D(392). $

#heading(level:2,numbering:none)[Evaluating one transform]
For $p=1+"i" u$, $r=tau+"i" w$, $z=p r$, put $H_j=sum_(h=1)^j 1/h$, $H_0=0$ and
$ c=lim_(d arrow.r 0^+) (log d+integral_d^infinity exp(-s) dif s/s). $
We use natural logarithms here. Then
$ p^2 chi=1-z+sum_(j>=2) z^j/(j! (j-2)!) (H_j+H_(j-2)+2c-log p-log r). $
Here is a derivation. For positive parameters write
$ F_k (z)=integral_0^infinity t^(k-1) exp(-t-z/t) dif t. $
Substitution gives $p^2 chi=F_2 (z)$ in the integral with parameters $p,r$. Differentiating and integrating by parts gives $F_2= z(F_0-F_0')$ and $(z F_0')'=F_0$. Splitting at $sqrt(z)$ and inverting $t mapsto z/t$ on the lower interval shows $F_0+log z arrow.r 2c$, since the error from dropping $exp(-z/t)$ on the upper interval is at most $sqrt(z)$ before doubling. The series
$ sum_(j>=0) z^j/(j!)^2 (2H_j+2c-log z) $
satisfies the same equation and asymptote by direct substitution. Their difference $h$ tends to zero with $z h'$ tending to zero, since the derivative of $z h'$ is bounded and any nonzero limit forces a logarithmic divergence. Integrate twice to get $sup_((0,t]) abs(h)<=t sup_((0,t]) abs(h)$, proving equality near zero and then everywhere by the differential equation. This gives the claimed expansion. Analytic continuation in the two parameters separately to the right half-planes is valid by domination on compact subsets. Use principal logarithms.

#heading(level:2,numbering:none)[Reproduction and scope]
The certificate #raw("experiments/gaussian_pair.py") uses integer intervals with outward rounding on a $2^(-208)$ grid. In the frequency rectangle $abs(z), abs(log p+log r)<10$. Retain terms through 48. The absolute tail is at most $2 dot 110 dot 10^49/(49! 47!)$ by bounding each numerator factor by $2j+12$ and summing with ratio below one half. For $c$ integrate the series on $[0,96]$ after subtracting the constant. Use
$ log 96 +sum_(j=1)^500 (-96)^j/(j dot j!) $
with error at most $96^501/(501 dot 501!)+(3/8)^96/96$ by alternation and the omitted integral.

To reproduce elementary functions, enclose $pi$ by Machin's identity $16 arctan(1/5)-4 arctan(1/239)$, verified by tangent addition and the range. Reduce arctangents by reflection, inversion and subtraction of $pi/4$. Reduce logarithms to $2^j m$ with $1<=m<=2$ and use $log m=2 "arctanh"((m-1)/(m+1))$. For either odd series through degree 223 the tail on $[-1/2,1/2]$ is at most $(4/3)2^(-225)$. For complex exponentials divide the argument by 2,048 to lie in the unit disk, use the degree-64 Taylor polynomial with remainder at most $3/65!$, then square eleven times. The script encloses the two real endpoints above. $square$

No parity event was imposed on the Gaussian variables. For a bound on the discrete proposal we need a comparison specific to the joint event. That is the subject of Appendix O.

#pagebreak()
#heading(numbering:none)[Appendix O · A discrete spectral probability]
Let $S,O,I,C$ denote shortness, the orthogonal norm condition, invertibility and the resultant test from §2. The reciprocal norm couples all frequencies. We derive upper and lower bounds on this joint law without assuming independence between frequencies.

#claim("Theorem 23 · Four predicates under the table law")[For the parity-conditioned proposal of §2,
$ 0.07243<pr_T [S inter O]<0.12013, quad pr_T [S inter O inter I]>0.067739, $
$ pr_T [S inter O inter I inter C]>0.064619. $
These are intermediate bounds. Theorem 43 in Appendix AA sharpens the four-test interval to $(0.08675,0.09912)$ and gives $p_g<0.09912$.]

*Method.* The two spectral sums are $A,B$ from Appendix N. Transfer from a discrete Gaussian costs the mass of missing tails and likelihood moments. The discrete and continuous Gaussian laws are mutually singular. Instead we bracket one event by smooth tests with finite Fourier expansions after tilting. For each mode, Poisson summation gives a continuous term and an infinite lattice sum. To control that sum we use a mixture of transforms with random diagonal matrices, a product bound from ideal norms and the principal minors of a unitary change of coordinates. To impose a vanishing constraint modulo $q$ we translate the dual lattice. This gives direct control of the cost of the invertibility test.

#heading(level:2,numbering:none)[Paying for the table]
Write $D_j=exp(-j^2/(2v))/sqrt(2pi v)$ with $v=134569/8192$. These are samples of the *continuous* density, without discrete renormalisation. Use the measure $cal(D)$ on integer coefficient pairs with weights $4 product D_(f_i) D_(g_i)$ restricted to odd sums in both polynomials. Its total mass need not be one. Put $w_j=2^16 T(j)$ as in §2, and
$ M=sum_(j=-17)^17 T(j)(D_j/T(j))^68. $
If $E$ is any subset of $S$,
$ cal(D)(E) <= L + M^(1024/68) (pr_T [E])^(67/68), $
where $L$ is the $cal(D)$-mass of short pairs with at least one coefficient of magnitude above 17, and $pr_T$ denotes the full parity-conditioned proposal. To see this, on the common support use $R=product_i (D_(f_i)/T(f_i))(D_(g_i)/T(g_i))$. The two parity factors of four cancel. With $M_(-)=sum_j (-1)^j T(j)(D_j/T(j))^68$ on the same support,
$ bb(E)_T R^68=(M^512-M_(-)^512)^2<=M^1024. $
Each polynomial contributes one difference by multiplying by $1-(-1)^(sum f_i)$ or its counterpart before factoring the independent sums. This is precisely conditioning because the table has equal parity masses by addition of weights. The power 512 is even and $abs(M_(-))<=M$. Apply Hölder to $R bold(1)_E$ with exponents $68,68/67$ and add the exceptional mass.

To check $L$, round each $D_j$ for $abs(j)<=24$ upwards to a multiple of $2^(-32)$. Write $P(z)$ for the resulting sum of weights times $z^(j^2)$, including both signs. A coefficient of magnitude at least 25 costs at most
$ 4 dot 1024 H (sum_j D_j)^1023, quad H=2D_25/(1-exp(-51/(2v))), $
by a union bound and the ratio of successive masses.

#pagebreak()
For each remaining exceptional coordinate of magnitude $j=18,...,24$, the other 1,023 positions must have total squared norm at most $16822-j^2$ and of parity $j$. Forcing the complete remaining polynomial to have odd sum automatically enforces the other parity. The generating polynomial for these remaining positions with the complete polynomial odd is
$ (P(z)^1023-P(z)^511 P(-z)^512)/2. $
This upper bounds the original counts coefficientwise, since the projection selects a subset before weighting. For the signed term use absolute coefficient sum at most
$ (P_"even"^2+P_"odd"^2)^511 P(1) $
with the two parity masses of $P$. Cross terms cancel in $P(z) P(-z)$. For the positive term use the exact recurrence in Appendix L with exponent 1,023. For each $j$ multiply this bound plus the positive sum over eligible degrees by the combined weight of $j,-j$. The final multiplier is $4 dot 1024/2=2048$. The four is the mass factor in $cal(D)$, 1,024 counts positions and the half comes from the odd projection of the intact polynomial. Both signs are already included, also in $H$ for the first tail. Add that first tail bound. The integer checks give $L<0.005176$, $M^1024<6.263$. We next estimate $cal(D)(S inter O)$ and $cal(D)(S inter O inter I)$.

#heading(level:2,numbering:none)[Two one-sided Fourier tests]
Here is the truncated exponential construction of Carneiro and Littmann #link("https://arxiv.org/pdf/1309.1527")[\[25\], Theorem 2 with $c=0$], with the extra lower estimate we will use. For $lambda>0$ write
$ E_lambda (x)=exp(-lambda x) bold(1)_(x>0), quad C(x)=(sin(pi x)/pi)^2, quad W(x)=C(x)/x^2, $
$ f(lambda)=lambda/(exp(lambda)-1), quad
L_lambda (x)=C(x)( f(lambda)/x+sum_(j>=1) exp(-lambda j)(1/(x-j)^2-lambda/(x-j))). $
Use limits at the integers for $W,L$. Then
$ E_lambda-W <= L_lambda <= E_lambda, quad L_lambda>=-W/2. $
Indeed $-1/2<=f'<=0$ by $sinh(lambda)>=lambda$ and $1-exp(-lambda)<=lambda$. For a noninteger $x$ put $g=frac(L_lambda (x),C(x))$. Differentiating gives
$ partial_lambda g+x g=frac(f'(lambda),x). $
For $x<0$ integrate backwards from infinity. This gives $-1/(2x^2)<=g<=0$. For $x>0$ let $h=exp(-lambda x)/C(x)-g$. At zero parameter, $h_0=1/x^2+g_0 (-x)$ by $sum_(j in ZZ)(x-j)^(-2)=1/C(x)$, which follows from Parseval for $exp(2pi "i" x t)$ on $[0,1]$. The simple-pole series tends to zero after multiplication by $lambda$, by the bound $O_x (lambda(1+abs(log lambda)))$. Thus $0<=x^2 h_0<=1$. Now $partial_lambda h+x h=-f'/x$ gives
$ 0<=x^2 h <= (1+exp(-lambda x))/2. $
Since $W<=1$ the extra lower estimate follows. At zero $L_lambda (0)=0$, allowing a strict cutoff.

#pagebreak()
Use the Fourier transform with phase $exp(-2pi "i" beta x)$. With $w(beta)=(1-abs(beta))_+$ and $g_beta=1/(exp(lambda+2pi "i" beta)-1)$, we have
$ hat(W)=w, quad hat(L)_lambda (beta)=w(beta) g_beta+
  ("i" lambda)/(2pi) op("sign")(beta) (g_beta-g_0) bold(1)_(abs(beta)<1). $
The first identity follows by convolving the indicator of $[-1/2,1/2]$ with itself. For the second, the double poles are translates of $W$. The simple poles combine into translates of $x W(x)$ minus itself. Its transform in $L^2$ is $"i" w'/(2pi)$ by differentiating, and the exponentially weighted series converges there. The transform of $L$ is continuous by the proved integrable bounds, giving the indicated endpoint values.

#heading(level:2,numbering:none)[A finite sum for the lower estimate]
Take $s=0.07$, $t=0.16$, $a'=16824/(2v)$. Under the two odd parities total squared norm is even, so $S$ is exactly $A<a'$. The orthogonal test is $B<b$ with $b$ of Appendix N. For each row of
$ (Z,T,p,m,d)=(A,a',576,496,s), quad (B,b,256,89,t) $
put $x=m(T-Z)/p$, $lambda=d p/m$. Periodise $L_lambda,W,E_lambda$ in $x$ at period $m$ and denote the three periodisations by $L_j,W_j,E_j$ for rows $j=1,2$. These sums converge absolutely. For the continuous functions the sums converge uniformly on a period and equal their finite Fourier series by uniqueness, with coefficients $frac(hat(L)_lambda (i/m),m)$ and $w(i/m)/m$ respectively. Only $abs(i)<m$ contribute.

Since $L_j<=E_j$ and $L_j>=-W_j/2$ we have
$ L_1 L_2 - W_1 W_2/4 <= E_1 E_2. $
Check separately two nonnegative factors, two negative factors and one of each sign. Multiply by $exp(s(a'-A)+t(b-B))$. In each row the unshifted exponential gives the indicator of the strict inequality. Negative period shifts vanish because $0<=Z$ and $T<p$. Each shift by $k>=1$ contributes at most $exp(-k d p)$. Thus the integral of the weighted left side against $cal(D)$ is a lower bound for $cal(D)(S inter O)$ up to subtraction of
$ delta=4.01(1/((1-exp(-576s))(1-exp(-256t)))-1)<2 dot 10^(-17). $
The constant 4.01 bounds the full discrete mass by the one-dimensional normalisation check above.

Let $u=2pi i/576$, $w'=2pi j/256$. At frequency $(i,j)$ write $b_(i j)$ for the indicated product of the two series coefficients for $L$ minus one fourth the product for $W$, all multiplied by $exp("i"(u a'+w' b))$. Denote the single-block transform of Appendix N by
$ chi=integral_0^infinity x exp(-p x-z/x) dif x, quad p=1+s+"i" u, quad z=t+"i" w'. $
Here and below let $a=1+s$ and $Z_0=chi(0,0)$ for this tilt. The continuous integral would give
$ C_0=exp(s a'+t b) sum_(i,j) b_(i j) chi(u,w')^256. $
For an upper bound change $a'$ to $a''=16822/(2v)$, and replace the product minorant by $(L_1+W_1)(L_2+W_2)$. Each factor majorises a nonnegative row, even at its boundary, since $L_lambda (0)+W(0)=1$. All period images of the majorised function are nonnegative. Thus a majorant at the *included* shortness boundary needs no alias subtraction. Denote the corresponding coefficients and continuous sum by $b_(i j)^+,C_0^+$. In particular the change in the outside exponential is a factor $exp(-s/v)$, and the change in the first phase a factor $exp(-"i"u/v)$. All the $chi$ values are unchanged.

#pagebreak()
#heading(level:2,numbering:none)[The four parity cosets]
Combine coordinates $j$ and $j+256$ of each input polynomial into one complex coordinate, with the latter as its imaginary part. Take the 256 roots $z_k$ with argument $2pi(1+4k)/1024$ for $0<=k<256$. Since $z_k^256="i"$, their evaluation matrix in these coordinates, divided by 16, is the unitary matrix $U=(z_k^j/16)_(k j)$ by geometric summation. Its entries have squared modulus $1/256$. This is an orthogonal change of real coordinates. In units of $sqrt(v)$ each $X_k$ is half the sum of squares of the four transformed real entries at this root.

Expand the odd restrictions as $(1-(-1)^(sum f_j))(1-(-1)^(sum g_j))$ and apply Poisson summation to the weighted Gaussian on $RR^1024$. At a zero block extend $exp(-z/X_k)$ by zero. This is smooth and flat there since $t>0$. All derivatives decay faster than any polynomial at infinity by the Gaussian. Thus Poisson summation applies, for example by the Fourier series of the periodised Schwartz function. Each parity character shifts the dual lattice by $1/2$ in every coordinate of the corresponding polynomial and has negative sign. The union of the four cosets takes either integral coordinates or half-integral coordinates for each polynomial independently. The signs can be discarded in bounding the absolute error.

To see the scale exactly, regard $l,m$ as complex columns of dual coordinates, grouped in the same order as the inputs. Denote the four real components of $((U f)_j,(U g)_j)/sqrt(v)$ by $x_j$ and those of $((U l)_j,(U m)_j)$ by $xi_j$. In the integral the linear character at block $j$ is $exp(-2pi "i" sqrt(v) ⟨x_j,xi_j⟩)$, because the change of basis preserves real dot products. Also $X_j=norm(x_j)^2/2$ since $f(z_j)=16(U f)_j$ and likewise for $g$. Thus the entire tilted radial density including the reciprocal test is $(2pi)^(-2)exp(-p X_j-z/X_j)$ in the four real variables. Their Jacobian has absorbed the normalising power of $v$.

At $x=X_j$, the radius is $sqrt(2x)$. The unit sphere has area $2pi^2$ by the four-dimensional Gaussian integral, so the radial measure after normalisation is $x dif x$. Rotate the unit direction so its first coordinate lies along $xi_j$. The integral therefore factors into
$ product_(j=1)^256 h(c(abs((U l)_j)^2+abs((U m)_j)^2)), quad c=4pi^2 v>648, $
$ h(y)=integral_0^infinity x exp(-p x-z/x) Omega(sqrt(2x y)) dif x. $
Here $Omega(r)$ is the average of $exp("i" r a_1)$ for a uniform point $a$ on the real unit sphere in four dimensions. Its sign convention is immaterial by symmetry. The origin contributes exactly $chi^256$. We must bound the sum over *all* other dual vectors.

#pagebreak()
#heading(level:2,numbering:none)[A vanishing constraint and a norm gap]
We shall also bound the mass on which $f$ fails invertibility. Fix a root $r$ of order 1,024 modulo $q$. Expand the indicator $f(r)=0 mod q$ as the average of $q$ characters. For character $t in {0,...,q-1}$ add to $l$ the translate of $t(1,r,...,r^511)/q$ modulo $ZZ^512$ before pairing real coordinates. This adds a common shift to both parity cosets for $f$. The sign can be chosen by reversing $t$. For $t!=0$ no coset contains zero, already by the first coordinate since $q$ is odd.

In the real coefficient space these $l$ belong to the dual of the ideal of polynomials with even coefficient sum vanishing at $r$ modulo $q$. Its index is $2q$ by coprimality. For $m$ use the parity ideal alone. The argument of Appendix L gives $nm(l)>=1/(2q)$ whenever $l!=0$ and the analogous inequality for $m!=0$. Explicitly, signed shifts preserve the dual, so $l R$ lies inside it, and covolumes give the inequality. In particular, for $d=256$ and $l!=0$,
$ d^d product_j abs((U l)_j)^2=nm(l)>=1/(2q). $
Indeed each factor in the norm is one conjugate pair, with a factor $16^2$ from evaluation. This product bound will let us handle arbitrary positive scales even when their maximum is large.

For any nonzero point of any of the cosets under consideration and any $V_j>0$, write $G_V=(product_j V_j)^(1/d)$. The arithmetic–geometric mean inequality applied to a nonzero polynomial gives
$ sum_j (abs((U l)_j)^2+abs((U m)_j)^2)/V_j >= (2q)^(-1/d)/G_V > frac(24,25G_V). $
The last inequality follows by taking 256th powers. This estimate applies separately to all characters, without any averaging over roots or any independence of the vanishing and spectral tests.

#heading(level:2,numbering:none)[One radial factor]
We need an absolute bound which is sharp at small $y$, summable on the whole dual lattice, and has *small mass* at large scales. For that purpose we give a positive mixture of Gaussians. The mixing law is only an analysis tool.

#claim("Lemma 24 · Radial majorant")[Let $q_0=abs(chi)/Z_0$. In case I, $q_0>0.42$, set $H=Z_0 max(q_0,0.88)$ and $b_0=6$. In case II, $q_0<=0.42$, set $H=0.75Z_0$ and $b_0=14$. Case I is valid for all $q_0$ and can always be used in place of case II. With the explicit numbers $b_*,r_1,r_2$ below there exists a positive random variable $V>=b_*$ satisfying
$ abs(h(y))<=H bb(E) exp(-y/V) quad (y>=0), $
$ bb(E)V<=b_*+r_1/H, quad bb(E) [(V-b_*)^2]<=r_2/H. $]

*Proof.* Define
$ J_j (r)=sum_(k>=0) (-1)^k (r/2)^(2k+j)/(k!(k+j)!), quad j=0,1. $
Then $Omega(r)=frac(2 J_1 (r),r)$ with value 1 at zero. Indeed the first coordinate of a uniform point on the sphere has density $2sqrt(1-u^2)/pi$ on $[-1,1]$ by slicing. Its even moments are $(2k)!/(4^k k!(k+1)!)$ by integration by parts. Odd moments vanish. Expanding the exponential gives the identity. In particular $abs(Omega)<=1$.

For later use put $g_j (r)=sqrt(r)J_j (r)$. Differentiating the series gives
$ J_0'=-J_1, quad J_1'=J_0-J_1/r, quad g_j''+d_j g_j=0, quad d_j=1+(1/4-j^2)/r^2. $
For $r>=2$, $g_0'^2+d_0 g_0^2$ and $g_1^2+g_1'^2/d_1$ are nonincreasing by differentiation. At 2 these are less than 0.66 and $0.84^2$, respectively, by the alternating sums through indices 9 and 10. Thus $abs(J_j (r))<=0.84/sqrt(r)$ there.

#pagebreak()
For $0<=r<=2$, the bound on $J_1$ follows from the nonnegative alternating lower sum $r/2-r^3/16$ and the upper sum adding $r^5/384$. The latter times $sqrt(r)$ is increasing up to 2 by differentiation.

#heading(level:2,numbering:none)[Near the origin]
Consider $X$ with density $x exp(-a x-t/x)/Z_0$ on the positive half-line. Since $1-t/x<=exp(-t/x)<=1$, $Z_0>=(1-a t)/a^2$. Its mean $mu_X$ is at least $2/a$ because the tilt $exp(-t/x)$ is increasing, so has nonnegative covariance with $x$ under the untilted gamma law. It is at most $2/(a(1-a t))$. Bound its variance by the second moment about $2/a$, at most $2/(a^(2) (1-a t))$, and its raw second moment by $6/(a^(2) (1-a t))$, in both cases dropping the tilt in the numerator.

Write $c_1=1/(2a)$, $c_2=sqrt(2/(1-a t))/(4a)$ and $c_3=1/(8a^(2) (1-a t))$. By averaging the ordinary cosine bounds on the sphere we have
$ 0<=Omega(sqrt(2x y))-(1-x y/4)<=x^2 y^2/48. $
For $0<=y<=1$ this gives
$ abs(h(y))/Z_0<=q_0 (1-c_1 y)+c_2 y sqrt(1-q_0^2)+c_3 y^2. $
Indeed, under the probability density just defined, set $Y=exp(-"i"(u X+w'/X))$, $rho=bb(E) Y=chi/Z_0$. Then $bb(E) abs(Y-rho)^2=1-q_0^2$ and
$ frac(h(y),Z_0)=(1-mu_X y/4)rho-y/4 bb(E)[(Y-rho)(X-mu_X)]+R_y, quad
 abs(R_y)<=y^2 bb(E) X^2/48. $
The remainder follows from the spherical inequality and $abs(Y)=1$. The first multiplier lies in $[0,1-c_1 y]$ by both mean bounds. Cauchy–Schwarz on the centred product and the two moment bounds give the claim.

We also have $abs(Omega(r))<=1-r^2/8+r^4/192$. The polynomial has minimum $1/4$. For $r>=4$ the absolute value is at most $1.68/r^(3/2)<=1/4$. For $0<=r<=4$ the cosine expansion through degree six bounds $Omega$ below by this polynomial less $r^6/9216$, a decreasing function with value above $-1/4$ at 4. The upper bound uses the expansion through degree four. Consequently
$ abs(h(y))/Z_0<=1-c_1 y+c_3 y^2. $

On the longer interval use $abs(Omega(r))<=1.68/r^(3/2)$. Also $exp(-t/x)<=x/(x+t)$, a concave upper bound. Averaging this last function under the gamma law with shape $5/4$ and rate $a$ gives by Jensen
$ abs(h(y))<=C y^(-3/4), quad C=(1.68 Gamma(5/4))/(2^(3/4)a^(5/4)) dot 5/(5+4a t). $
Here $Gamma(5/4)^2<=Gamma(1)Gamma(3/2)=sqrt(pi)/2$ by Cauchy–Schwarz.

These three bounds imply $abs(h(y))<=H exp(-y/b_*)$ up to $y=b_*$ for every $b_*>=b_0$. Here are the finite checks for the transitions. In cases I and II respectively use $(Q,Y)=(0.88,0.6)$ and $(0.42,0.9)$. For $y<=Y$ the first bound increases in $q_0$ through $Q$ by its derivative. In case I above $Q$ divide by $q_0$ to get a decreasing bound. Thus compare the first polynomial at $Q$ on $[0,Y]$ and the second polynomial on $[Y,2]$ against $(H/Z_0) exp(-y/b_0)$ at the minimum indicated ratio. Each difference, polynomial minus exponential, is convex since $2c_3>1/b_0^2$. It suffices to check the endpoints. On $[2,b_*]$ the ratio of the last bound to $H exp(-y/b_*)$ is log-convex. At both endpoints its worst bound uses $b_*=b_0$ and $Z_0>0.753$. The certificate verifies these comparisons.

#pagebreak()
#heading(level:2,numbering:none)[A mixture with two finite moments]
For $l>=0$ put $P_l=p+l/z$, $F(l)=frac(J_1 (2sqrt(l)),sqrt(l))$ with $F(0)=1$, and $k(l)=P_l^(-2) exp(-y/(2P_l))$. Then
$ exp(-z/x)=1-integral_0^infinity F(l) exp(-l x/z) dif l, quad
  h(y)=k(0)-integral_0^infinity F(l) k(l) dif l. $
For fixed positive $x$ expand $F$ by its series. Each term integrates to the corresponding Taylor term of $1-exp(-z/x)$ and absolute integration of the series costs a finite exponential since $op("Re")(1/z)>0$. Interchange the resulting integral with the radial integral using $abs(F)<=1$ and $integral_0^infinity (a+l t/abs(z)^2)^(-2) dif l<infinity$. Integrating $x exp(-P_l x) Omega(sqrt(2x y))$ gives $k(l)$ by the same series calculation.

Define
$ D=max(abs(p)/a,abs(z)/t), quad L=abs(p z), quad
  V_l=frac(2abs(P_l)^2,op("Re")(P_l)). $
Thus $abs(k(l))=abs(P_l)^(-2)exp(-y/V_l)$. In particular $frac(abs(P_l),op("Re")(P_l))<=D$ by the triangle inequality. Use positive bounds on absolute values of mixture coefficients. With $r>=1$, $R=r^4>2L$ and $2r^2>=9$, first take $0<=l<=R$. The integral part costs at most the following first and second moments, *before normalising*:
$ 2 integral_0^R abs(F(l))/(a+l t/abs(z)^2) dif l, quad
4 D^2 integral_0^R abs(F(l)) dif l. $
For the first integral one can use $abs(F)<=min(1,0.6 l^(-3/4))$ from the spherical and Bessel estimates.

For the second, $integral_0^R abs(F(l)) dif l=integral_0^(2r^2) abs(J_1 (x)) dif x$ is the total variation of $J_0$ there. Consecutive zeros of $J_1$, counting zero, are separated by at least $pi$. Indeed between zeros the equation for $g_1$ gives $integral g_1'^2=integral d_1 g_1^2<=integral g_1^2$ by integration by parts. At zero $g_1=O(x^(3/2))$, so the identity still holds. The sine series on an interval of length $a_0$ with zero endpoints gives the reverse inequality with multiplier $(pi/a_0)^2$. Consequently the variation is at most
$ 1+ (3.36/sqrt(pi))(sqrt(2r^2/pi+1/2)-sqrt(1/2))+0.6/r. $
Here each interior turning value has magnitude at most $0.84/sqrt(j pi)$ at the $j$th positive zero. Count each twice and bound the sum using the integrals of $x^(-1/2)$ on the unit intervals centred at these integers by convexity. The endpoint costs at most $0.6/r$.

#pagebreak()
#heading(level:2,numbering:none)[Integrating the tail]
Bounding the second moment by that same argument all the way to infinity would diverge. Instead integrate by parts using $F(l)=-frac(dif J_0 (2sqrt(l)),dif l)$. The boundary at infinity vanishes. The absolute boundary at $R$ has second moment at most $4D^2 dot 0.6/r$. Differentiating $k$ gives
$ abs(k'(l))<=(abs(P_l)^(-2))/(abs(p z+l))
  (2+D y/V_l) exp(-y/V_l). $
Use $x exp(-x)<=(3/e) exp(-2x/3)$ for $x>=0$. This increases the scale in the second term by $3/2$, hence its second moment multiplier is at most $27/(4e)<2.5$.

We use
$ integral_R^infinity abs(J_0 (2sqrt(l)))/l dif l <= 1.70/r. $
To see this, write $X=2r^2$, $w(x)=x^(-3/2)$ and $g=g_0$. The integral equals $2 integral_X^infinity abs(g) w dif x$. By the energy bound $2g^2<=0.66-(g g')'$ and $abs(g g')<=0.33$. Multiply by $w$, integrate by parts and use monotonicity to get $integral g^2 w <=0.33(integral w+w(X))$. Cauchy–Schwarz gives the stated estimate since $2sqrt(0.66(1+1/(2X)))<1.70$.

The boundary and integral therefore have aggregate second moment at most
$ R_2=4 D^2 (0.6/r+(1.70(2+2.5D))/(r(1-L/R))). $
All their scales are at least $V_min=2(R-L)^2/(R t+a abs(z)^2)$, by the reverse triangle inequality and monotonicity of $(l-L)^2/(l t+a abs(z)^2)$ on this ray. Thus $R_2/V_min$ bounds the first moment. Let $r_1,r_2$ bound the first and second moments from the interval $[0,R]$ plus these two tail costs, excluding $k(0)$.

Choose any integer
$ b_*>=ceil(max(b_0,2abs(p)^2/a,(r_1+2/a)/H)). $
For $y>=b_*$ absorb every term of scale $V<b_*$ into a term of scale $b_*$, multiplying its coefficient by $V/b_*$. Indeed $exp(1-u)<=1/u$ with $u=b_* /V$. Keep all other terms. The resulting mass is at most $(2/a+r_1)/b_*$ by the first moment bound including $k(0)$. Fill the unused mass up to $H$ with an atom at $b_*$. All scales are now at least $b_*$, so the bound proved for $y<=b_*$ still holds. Divide by $H$ to obtain a probability law. Since $k(0)$ has scale at most $b_*$, the first and second moments about $b_*$ cost at most $r_1/H,r_2/H$. This proves Lemma 24. $square$

#pagebreak()
#heading(level:2,numbering:none)[Fractional moments for the norm gap]
We use a little more than the second moment of this same law. Let $0<delta<1/4$, put $C=3(abs(p)^2/a+R/t)$ and replace the coefficient 1.70 in $R_2$ by $0.6/(1/4-delta)$ to obtain $R_(2,delta)$. If $A_2$ is the direct second moment bound on $[0,R]$, define
$ r_(2,delta)=max(1,(C/b_*)^delta) (A_2+R_(2,delta)). $
Then
$ bb(E) [(V/b_*)^delta (V-b_*)^2] <= r_(2,delta)/H. $
For the proof, all atoms at $b_*$ have zero cost. For the others use $(V-b_*)^2<=V^2$. Weighted Cauchy–Schwarz gives
$ frac(abs(p+l/z)^2, a+l t/abs(z)^2)<=frac(abs(p)^2,a)+l/t. $
This bounds every scale before absorption, including the enlargement by $3/2$, by $C max(1,l/R)$. Thus the only new integral is the bound on the tail with weight $(l/R)^delta$. There $abs(J_0 (2sqrt(l)))<=0.6l^(-1/4)$, so integrating against $dif l/l$ costs at most $0.6/(r(1/4-delta))$. This proves the displayed inequality. For $delta=0$ keep the sharper bound $r_(2,0)=r_2$.

The values of $delta$ used below are only $0,1/32,1/16$. No existence of arbitrary higher moments is assumed.

#heading(level:2,numbering:none)[A random diagonal estimate]
The product of Lemma 24's bounds is a mixture with independent scales $V_1,...,V_d$ for $d=256$. Summation of these positive terms commutes with expectation. Put
$ M=U^* op("diag")(V_1,...,V_d)U, quad
  overline(V)=d^(-1)sum V_i. $
Here the star is complex conjugate transpose. Let $v_i$ be the diagonal pivot of $M$ at coordinate $i$ after eliminating coordinates $1,...,i-1$ by Schur complementation. Each pivot is at most the original diagonal entry $overline(V)$. Indeed it is the least quadratic cost with coordinate $i$ equal to one, later coordinates zero and earlier coordinates arbitrary.

Use $theta(x)=sum_(m in ZZ) exp(-x m^2)$, $G(v)=theta(c/v)^4$, $Q(v)=G(v)-1$. For fixed scales, after removing the multiplier $H^d$, the sum over the four cosets with any common character shift, including zero if present, is at most
$ G(2v_1) product_(i=2)^d G(v_i). $
To see this, write $M=L op("diag")(v_1,...,v_d)L^*$ with $L$ unit lower triangular, by elimination. The exponent is $-c$ times the sum of the two quadratic forms of $M^(-1)$ on $l$ and $m$. Each form, for instance the one on $l$, is $sum_i abs((L^(-1) l)_i)^2/v_i$. Sum in reverse order, first holding the two coset choices fixed. For $i>=2$, after fixing earlier coordinates, each of the four real scalar sums is at most $theta(c/v_i)$. Indeed the shift can only decrease the one-dimensional sum by Poisson summation and the triangle inequality. The bound is uniform in all the earlier coordinates and the coset choices.

For the last remaining complex coordinate of each polynomial now sum over the coset choices. For each polynomial $ZZ^2 union (ZZ+1/2)^2$ is a rotated copy of $ZZ^2/sqrt(2)$, generated by $(1/2,1/2),(1/2,-1/2)$. A common extra shift from a fixed character again cannot increase the bound. Hence at this pivot one gets exactly the upper factor $theta(c/(2v_1))^4$. There is no additional factor of four. On the unshifted union the zero vector contributes exactly one and can be subtracted.

#pagebreak()
Let $alpha=0.0000235$. Then
$ Q(v)<=alpha v^2, quad
Q(v)<=9 exp(-c/v) " if " c/v>=5. $
Indeed $theta(x)<=1+2 exp(-x)/(1-exp(-3x))$ by successive ratios. This proves the second assertion and $theta(pi)^4<2$. For $x>=pi$ each nonconstant term of $x^(2) (theta(x)^4-1)$ decreases, so the sum is at most $pi^2$. For smaller $x$ use $theta(x)=sqrt(pi/x) theta(pi^2/x)$ and the same estimate at $pi^2/x$. Finally $pi^2/c^2<alpha$.

#heading(level:2,numbering:none)[Summing the mixed scales]
For $0<=delta<1/4$, take $m>=b_*+r_1/H$, $w>=r_2/H$ and $w_delta>=r_(2,delta)/H$. Put
$ m_delta=m+delta w/m, quad u_delta=2delta w+w_delta, $
$ B(delta,beta)=sum_(k=1)^d (1+3k/d) binom(d,k) beta^k (m_delta^2+k u_delta/d)^k. $
Here $m$ denotes a mean bound, not a dual vector. In particular $B(0,alpha)$ uses only two moments.

#claim("Lemma 25 · Nonzero dual sum")[At a fixed Fourier frequency divide the absolute sum of products of the radial majorants over all nonzero dual points of the four cosets by $H^d$. With no additional character, the result is at most $B(0,alpha)$. For any fixed character, including zero, it is at most $1+B(0,alpha)$. For $0<lambda<1$, $j=d delta>0$, another upper bound valid in both cases is
$ (frac(j m, 2.7 dot 648 dot (24/25) lambda))^j
  (1+B(delta,alpha/(1-lambda)^2)). $]

*Proof.* First bound the theta product minus one with coefficient $c$ replaced by $c'>0$ and with the weight $product_i W_i$, $W_i=(V_i/m)^delta$. We can use $beta=alpha(c/c')^2$ since $theta(c'/v)^4-1=Q(c v/c')$. For $delta=0$ the weight is one. For all the other choices, concavity gives $bb(E) W_i<=1$. Writing $V,W$ for a typical pair, use $W<=1+delta (V-m)/m$ and
$ bb(E) V^2<=b_*^2+2b_* r_1/H+w<=m^2+w $
to obtain $bb(E) W V<=m_delta$. Also
$ bb(E) W (V-b_*)<=r_1/H+delta w/m. $
Indeed in the linear term use $(V-m)(V-b_*)<=(V-b_*)^2$ since $m>=b_*$. Expand $V^2$ about $b_*$, bound the last weighted square by $w_delta$, and conclude
$ bb(E) W V^2<=m^2+2delta w+w_delta<=m_delta^2+u_delta. $

For a subset $S$ of $k$ pivot indices, the term of the product expansion is bounded by $beta^k product_(i in S) v_i^2$, multiplied by four if $1 in S$ due to the doubled scale there. Since $binom(d-1,k-1)/binom(d,k)=k/d$, this multiplier averages to $1+3k/d$ once the same bound is used for each $k$-set. Further,
$ product_(i in S) v_i<=det M_(S S). $
In computing the pivots of the principal minor, the earlier coordinates outside $S$ are fixed to zero. This can only increase each minimum defining its pivots.

#pagebreak()
#heading(level:2,numbering:none)[The minor as an average over row sets]
Fix $S$ and take $A=U_(:,S)$, the $d times k$ matrix with these columns. It has orthonormal columns. For a row set $J$ write $A_J$ for its row restriction. By Cauchy–Binet,
$ det M_(S S)=sum_(abs(J)=k) abs(det A_J)^2 product_(i in J) V_i. $
The coefficients sum to one by setting all scales to one. Use them as probabilities for a $k$-set $J$ independent of the scales. Let $P=A A^*$ be the rank-$k$ projection in dimension $d$. For every $h$-set $T$ of row indices,
$ pr[T subset.eq J]=det P_(T T)=det(A_T A_T^*)<=(k/d)^h. $
Indeed replace $V_i$ by $1+x_i$ in the identity above. The coefficient of $product_(i in T)x_i$ on the right is the inclusion probability. With $X=op("diag")(x_i)$, the determinant on the left is $det(I_k+A^* X A)=det(I_d+X P)$ by eliminating either block of the matrix with diagonal blocks $I_k,I_d$ and off-diagonal blocks $A^*,-X A$. Row multilinearity gives the claimed principal minor. Each diagonal of $P$ is $k/d$ by the equal magnitudes of the entries. Hadamard's inequality gives the upper bound.

Take two independent row sets $J,J'$ with this law and let $D'=abs(J inter J')$. Given $J$, expanding the product over its subsets gives
$ bb(E)[(1+x)^(D') ∣ J]=sum_(T subset.eq J)x^(abs(T)) pr[T subset.eq J']<=(1+k x/d)^k quad (x>=0). $
In the weighted expectation of the squared minor, a row in both sets contributes at most $m_delta^2+u_delta$, a row in exactly one contributes at most $m_delta$, and each other row at most one by the three estimates above. Independence therefore bounds this expectation by
$ m_delta^(2k) bb(E)(1+u_delta/m_delta^2)^(D')<=(m_delta^2+k u_delta/d)^k. $
Summing over pivot sets yields $B(delta,beta)$. The constant term costs at most one if retained. This proves the first two assertions with $delta=0,c'=c$.

Finally split the exponential at each nonzero dual point, keeping $c'=(1-lambda)c$ for the theta bound. By the norm gap the other part costs at most
$ exp(-lambda c (24/25)/G_V) <= (frac(j m, e lambda c (24/25)))^j product_i W_i, $
since $x^j exp(-x)<=(j/e)^j$ and $G_V^j=m^j product W_i$. Now include even the origin in the remaining theta sum. The weighted estimate with its constant term proves the last assertion since $e>2.7,c>648$. $square$

#pagebreak()
#heading(level:2,numbering:none)[Numerical certificate and conclusion]
For clarity the full interval calculation follows. For each frequency use the signed coefficient $b_(i j)$ above, and let $E_(i j)$ be the smallest applicable bound from Lemma 25. The Poisson remainder in the lower estimate is bounded by
$ Delta=exp(s a'+t b) sum_(i,j) abs(b_(i j)) H_(i j)^256 E_(i j). $
This sum is finite and includes every Fourier mode of the minorant. The theta bounds on each term already include the infinite dual lattice. The upper estimate uses the same formula with $a''$ and $b_(i j)^+$ in place of $a'$ and $b_(i j)$. In the shifted case only the lattice remainder occurs. The bands below are used only to bound positive contributions.

+ Use $0<=i<=495$, $-88<=j<=88$, doubling real parts and error contributions for $i>0$ by simultaneous conjugation. Evaluate every coefficient with Appendix N's interval rules, reducing phases by exact turns first. For the expansion of $chi$ replace the limit on $abs(p z)$ by 14 and the power $10^49$ in the tail by $14^49$. The ratio bound remains below $1/2$. The bound on $abs(log p+log z)$ is still 10. Normalise each transform and majorant by the interval for $Z_0$, restoring $exp(s a'+t b)Z_0^256$ after summation.
+ In #raw("experiments/discrete_pair.py"), #raw("widths") and #raw("heights") round $abs(u),abs(w')$ upwards for the mixture estimates. Even for the endpoint indices these bounds are at most $5.4,2.16$. Use the two upper arguments throughout $abs(p),abs(z)$ and the definitions of $D,L$. Round $D$ up to a multiple of 0.001 and take $r$ to be $sqrt(2+2.5D)$ rounded up to one decimal. Use the displayed tail estimates, a left sum of step $1/128$ on $[0,1]$ for the first moment, then $l=x^4$ and a left sum of step $1/40$ to $r$. Both integrands after upper bounding are decreasing. Case II requires an upper certificate on $q_0$. Use $0.753$ times 0.88 or 0.75 as the lower bound for $H$ when bounding the normalised moments and choosing $b_*$.
+ Use the upper moments in Lemma 25 with $j=16,lambda=1/2$ and $j=8,lambda=1/3$ as well as the unweighted bound. Round up each of $(C/b_*)^delta$ to a multiple of 0.001 by integer powers, the moments after division by the lower bound on $H$ and the mean bound to multiples of $10^(-6)$, and each term of the affine base of the $k$th power upwards to multiples of $2^(-80)$. Use the least applicable upper bound separately for an unshifted and for a shifted coset union. Group terms only when summing positive upper bounds.

Denote the full lower and upper charges by $Delta,Delta^+$ and the corresponding majorant remainder for a single nontrivial character by $Delta_q^+$. In all three cases there are 688 groups. The outward calculation gives
$ C_0>0.0825182, quad C_0^+<0.110602, $
$ Delta<0.000000417, quad Delta^+<0.000000646, quad Delta_q^+<0.000000646. $
Consequently the mass of $S inter O$ is at least $C_0-Delta-delta$ and at most $C_0^++Delta^+$. Here $delta$ again denotes the alias error only. To include $I$, each root can cost at most
$ frac(C_0^++Delta^+ +(q-1)Delta_q^+,q). $
Indeed average the characters for the vanishing constraint. Only the trivial character contains the origin. Every nontrivial one costs at most the last charge in absolute value. Use the union bound for the 512 roots and subtract from the lower estimate. No condition on the other roots is imposed.

This gives the strict lower bounds $0.0825177$ for $cal(D)(S inter O)$ and $0.077578$ when invertibility is also required. In the transfer at the start of the appendix the remaining checks are
$ (x-0.005176)^68>6.263 y^67 $
for $(x,y)=(0.0825177,0.07243),(0.077578,0.067739)$. Hence $pr_T [S inter O]>0.07243$ and $pr_T [S inter O inter I]>0.067739$. Subtract the Appendix L loss $pr[S,I,C^c]<0.00311926$ to obtain the lower bound with coprime resultants.

#pagebreak()
#heading(level:2,numbering:none)[An upper bound in the opposite direction]
For an upper bound on the table-law mass, the likelihood in the other direction is much less favourable at magnitude 16. We handle that coefficient separately. On the common support let $R_T$ be the product of the 1,024 ratios $T(j)/D_j$. Split the short pairs there into two classes according as a coefficient of magnitude 16 occurs or not. In each class let $A,B,C$ denote the integrals, against $cal(D)$ restricted to that class, of $1,R_T,R_T^2$, respectively. For every $E subset.eq S$ and $z>0$,
$ pr_T [E]<= z cal(D)(E) + sum_"classes" frac(B-z A+sqrt(A(C-2z B+z^2 A)),2). $
Indeed the contribution in excess of $z$ times the reference is bounded by the integral of $(R_T-z)_+$ over the whole class. Use $2x_+=x+abs(x)$ and Cauchy–Schwarz. Missing support costs nothing in this direction.

To reproduce the six integrals, use the recurrence in Appendix L with the one-dimensional weights $D_j,T(j),T(j)^2/D_j$ restricted to $abs(j)<=17$. For each weight, compute the total and a second value deleting both signs of 16. Subtraction gives the class containing 16. Round each one-dimensional weight *before* deletion downwards to a positive multiple of $2^(-52)$ using the lower endpoint of its enclosure. The ratio of the upper endpoint to this rounded value is below $1+2^(-32)$ by integer comparison. Thus the lower integral times $1+1/(4 dot 10^6)$ is an upper bound, since $(1+2^(-32))^1024<1+1/(4 dot 10^6)$. Round integral endpoints outwards to $2^(-72)$, subtract intervals when forming the second class, and use opposite endpoints at negative terms. All square roots can be rounded up on the $2^(-64)$ grid by integer squaring. With $z=1.03$ the sum of the two excess bounds is smaller than $0.006205$. The majorant in #raw("discrete_pair.py") bounds the spectral term. The independent excess calculation in #raw("discrete_moments.py") is needed for the transfer. Together they give $pr_T [S inter O]<0.12013$, hence $p_g<0.12013$. $square$

The two-sided bound concerns one event. It does not make the joint discrete and continuous laws close in total variation. In particular the lower endpoint is for at most four of the five predicates. The missing input to a useful deterministic lower bound on $p_g$ is the loss from the range of the canonical completion. The analytic calculation is independent of Appendix M.

#pagebreak()
#heading(numbering:none)[Appendix P · The probability of a second class]
Theorem 13b allows a second class of short pairs. How often can this occur under the table law? We will allow the second pair to violate the coefficient table, the resultant test, the orthogonal norm test and even invertibility. We only impose shortness, the two odd sums and the public congruence.

#claim("Theorem 26 · Isolation of a short pair")[Draw $(f,g)$ from §2. The probability that
+ $(f,g)$ passes invertibility, shortness, orthogonal norm and the resultant test, and
+ there is an integral pair $(x,y)$ outside its signed rotation class, with odd sums, squared norm at most 16,822 and $f y-g x=0 mod q$
is below $2^(-149)$. Thus the parent probability that the public key admits such a second class is at most $2^(-149)/p_g$.]

This statement concerns the information in a public key. It implies no algorithm to find a witness from that key. The first bound is for the unconditioned proposal. It has no acceptance denominator. For the second bound the denominator matters.

*Which probability?* Bi and Han \[33\], Corollary 4, discuss the shortest vectors of a cyclic NTRU lattice. Their equation (8) uses Assumption 1 on independent uniform public coefficients. That assumption cannot hold literally in the stated ring $(ZZ/q ZZ) [X]\/(X^N-1)$ with their balanced ternary $g$. Evaluation at one gives $g(1)=0$ and hence $h(1)=0$, whereas independent uniform coefficients give a uniform sum. Here we sample the two secret polynomials, work in a negacyclic ring and restrict the competitors to *odd* sums. We make no claim about all shortest vectors.

#heading(level:2,numbering:none)[A necessary reciprocal test]
On the same line the first argument in the proof of Theorem 13b rules out $(x,y)$. It uses the unit ideal and reciprocal test only for the first pair. On another line the determinant estimate there needs only the two shortness conditions, the congruence and odd sums. Thus as in Proposition 13d we can assume
$ f y-g x=q k, quad k=1-X^j, quad 1<=j<512. $
Then at every root $abs(x)^2+abs(y)^2>=q^2 abs(k)^2/D$. Consequently the second shortness test implies
$ q^2 bb(E)_z frac(abs(k(z))^2,D(z))<=16822. $
This is the essential restriction. The first spectrum has to pass a second reciprocal test weighted by a *known* polynomial. A union over $j$ suffices regardless of the number of possible witnesses.

To estimate the probability use the variance parameter $v=1.17^2 q/1024$ of Appendix J in place of the table variance. Write $d=256$, $C=16822$, $A=C/(512v)$, $beta=C dot 512v/q^2$. At the chosen roots $z_i$ of Appendix O set $X_i=D(z_i)/(512v)$ and $w_i=abs(1-z_i^j)^2$. Each $z_i$ represents a conjugate pair. Hence $d^(-1) sum_i X_i$ is the squared coefficient norm sum divided by $512v$, and $d^(-1)sum_i w_i/X_i=512v bb(E)_z [abs(k(z))^2/D(z)]$. Thus $d A=C/(2v)$ and $d beta=d C dot 512v/q^2$. The necessary tests are
$ sum_i X_i<=d A, quad sum_i w_i/X_i<=d beta. $

#pagebreak()
#heading(level:2,numbering:none)[An exponential bound on the integer lattice]
By Proposition 16 on the short ball, the parity-conditioned proposal weights are at most $2026.5$ times $cal(D)$ with this $v$. Indeed the one-dimensional Gaussian normaliser divided by $sqrt(2pi v)$ is at least one by Poisson summation, so the normalised individual masses are at most the sampled density values. Each measure includes a factor of four on the odd pairs.

Choose $a>1$ and $t>0$. Set $h_i=a t w_i$, replacing small values by zero according to the rule below. This only increases the majorant since it decreases the nonnegative sum in its negative exponent. The exponential
$ exp(d((a-1)A+t beta) - sum_i ((a-1)X_i+h_i/(a X_i))) $
majorises its conjunction with shortness. Use the same orthogonal transformation and parity projection as in Appendix O. Rescale each real block by $sqrt(a)$ so $r=a X_i$ is half the squared radius. Write
$ f_h (r)=exp(-r-h/r), quad Z(h)=integral_0^infinity r f_h (r) dif r. $
If $h=0$ use $f_0 (0)=1$. Otherwise extend by zero at the origin. Each function in real coordinates is Schwartz. The transform at zero is $Z(h)/a^2$ including the Jacobian. At squared frequency $y$ in the notation of Lemma 24, the transform divided by this value is
$ phi_h (y/a), quad phi_h (s)=bb(E) Omega(sqrt(2R s)), $
where $R$ has density $r f_h (r)/Z(h)$. The same envelope law works for every $h_i$. In taking products we use independent draws from that law.

#claim("Lemma 27 · One envelope for all the blocks")[Use $(B,H)=(8,1/8)$ or $(7,1/4)$. Take $Y$ with survival probability $(B/u)^(5/2)$ at $u>=B$ and one below $B$. For $h=0$ or $h>=H$ and every $s>=0$,
$ abs(phi_h (s))<=bb(E) exp(-s/Y). $]

*Proof.* For $h=0$ the transform is $exp(-s/2)$ by the Gaussian integral. Let $h>0$. By Lemma 24,
$ abs(Omega(sqrt(2x)))<=min(1,x^(-3/4),(1+x/3)^(-3/4)). $
Indeed $1.68<=2^(3/4)$. For $x>=3/2$ the last bound follows from the middle one. Below that point use the polynomial $1-x/4+x^2/48<=1/(1+x/4)$ and concavity of $(1+x/3)^(3/4)$.

#pagebreak()
#heading(level:2,numbering:none)[The fourth derivative estimate]
The tilt $exp(-h/r)$ is increasing, so $bb(E) (1/R)<=1$ as for the untilted gamma law. Hence
$ abs(phi_h (s))<=min(s^(-3/4),(1+s/3)^(-3/4)). $
For the last estimate apply Jensen in $1/R$ since $x mapsto (x/(x+s/3))^(3/4)$ is increasing and concave. These bounds are at most $exp(-5s/(7B))$ up to $s=(13/4) B$. Use the second on $[0,5]$ and the first from 5 to $(13/4)B$. Taking logarithms, each endpoint check suffices by concavity of the logarithm of the reciprocal bound. The result follows there by Jensen since $bb(E)(1/Y)=5/(7B)$.

For larger $s$ let $L$ be the ordinary Laplacian in the four real variables. In the radial variable $r$ it acts as $2r partial_r^2+4 partial_r$. In the remaining calculations let
$ V=h/r, quad U=h/r^2, quad D=r-V, quad P=D^2/r, quad Q=P^2+6(1+U^2). $
These symbols are local to this proof. Direct differentiation gives
$ L f_h=2(P-2) f_h, quad L^2 f_h=4(Q-6P(1+U)) f_h. $
For example $P'=1+2U-3U^2$ and $r P''=-4U+12U^2$. Since $6P(1+U)<=2Q$ by completing a square, $abs(L^2 f_h)<=4Q f_h$.

Here and below take expectations at $r=R$. For any Laurent polynomial $g$ we have
$ bb(E) g(R)=bb(E) [U^2 g(V)], quad bb(E) [D g(R)]=bb(E) [2g(R)+R g'(R)]. $
The first identity is the substitution $r mapsto h/r$. The second follows by differentiation of $r^2 f_h (r)g(r)$ with vanishing boundary terms. Thus $bb(E) U^2=1$, $bb(E) D=2$ and, writing $m=bb(E) R$,
$ m=2+bb(E) V<=2+sqrt(h), $
since $bb(E) V^2=h bb(E) U<=h$. Next $bb(E) P=2$ by integrating the first Laplacian. The substitution sends $P$ to $P/U$, so $bb(E) [P U]=bb(E) P$. Integrating the second Laplacian gives $bb(E) Q=6 bb(E) [P(1+U)]=24$.

#pagebreak()
#heading(level:2,numbering:none)[The moment with a reciprocal weight]
Integrals of $L^2 f_h$ against $r$ vanish too, since $L^2 r=0$ and integration by parts in the four real variables has no boundary terms. It follows that
$ bb(E) [R Q]=6 bb(E) [R P(1+U)]. $
Using the derivative identity with $g=D$ and $g=U D$ gives
$ bb(E) [R P]=bb(E) D^2=4+bb(E) (R+V)=2m+2, $
$ bb(E) [R P U]=bb(E) [U D^2]=bb(E) [U(R+V)]=2m-4. $
For the last step $bb(E) [R U^2]=bb(E) V=m-2$ by substitution. Since $Q$ changes to $Q/U^2$ under the same substitution,
$ bb(E) [Q/R]=frac(bb(E) [R Q],h)<=frac(24m,h). $

Apply the squared Laplacian in the Fourier integral. It multiplies the transform by $s^2$, since $s$ is squared angular frequency. Using the angular estimate above in the weaker form $abs(Omega(sqrt(2x)))<=x^(-1/2)$ and Cauchy–Schwarz, we obtain
$ s^2 abs(phi_h (s))<=4 bb(E) [Q/sqrt(R s)]
 <= 96 sqrt((2+sqrt(h))/(h s)). $
On the other hand, for $s>=(13/4)B$ the change of variables $u=s/Y$ gives
$ bb(E) exp(-s/Y)=(B/s)^(5/2) integral_0^(s/B) (5/2) u^(3/2) exp(-u) dif u
 > (12/5)(B/s)^(5/2). $
For this lower bound integrate the Taylor polynomial of degree 19 on $[0,13/4]$. Finally $96 sqrt((2+sqrt(h))/h)<(12/5) B^(5/2)$ for the two declared ranges, by squaring at the respective lower endpoints. This proves Lemma 27. $square$

#pagebreak()
#heading(level:2,numbering:none)[Summing over determinants]
*Completion of the proof of Theorem 26.* Use $a=2.5$, $t=3.2$, $B=7$ and $H=1/4$. Drop $h_i$ to zero when its computed lower endpoint is smaller than $H$. Then Lemma 27 supplies independent identically distributed scales $a Y$ for the positive majorant. They have
$ m=5 a B/3, quad sigma^2=5(a B)^2-m^2 $
as mean and variance. With $alpha=0.0000235$ set
$ T=sum_(l=0)^d (1+3l/d) binom(d,l) alpha^l (m^2+l sigma^2/d)^l. $
This bounds the entire sum of normalised dual terms including the origin. Indeed $4pi^2 v>648$ and $1/(16pi^2 v^2)<alpha$ also at this variance. In the unweighted argument of Lemma 25, the envelope for block $i$ is the expectation of $exp(-y_i/(a Y_i))$. Pull the independent expectations outside the positive dual sum. The four parity cosets give the distinguished factor at the first pivot. In a squared minor, a row chosen twice contributes $m^2+sigma^2$ and a row chosen once contributes $m$. Thus the intersection estimate there gives $(m^2+l sigma^2/d)^l$ for a minor of order $l$. Including the empty set gives $T$. No estimate of a moment above two or of a translated character is needed here.

The transform product at zero includes the factor $a^(-2d)$. Write $h_(j i)$ for the retained parameters. The probability contribution for one determinant is bounded by
$ L_j=2026.5 T (frac(exp((a-1)A+t beta),a^2))^d product_(i=0)^(d-1) Z(h_(j i)). $
Before rounding the multiset depends on $j$ only through $gcdop(j,512)$ since substitution of an odd power permutes the conjugate pairs. Use the same rounding on each multiset. Thus the sum is bounded by
$ sum_(l=0)^8 2^(8-l) L_(2^l)<2^(-149). $

Here are reproducible details of this last integer comparison. Use Appendix N's intervals for the cosines with arguments reduced modulo a turn, and for all exponentials. Evaluate $Z(0)=1$ exactly. For $1/8<=h<=256$ use Appendix N's real series at $p=1,z=h$ through term 120. Its absolute remainder is at most
$ frac(2(2 dot 121 + 12)256^121,121!119!) $
since successive majorant ratios are below one half and $abs(log h)<10$. Generate the powers over factorials beginning with $h^2/2$ by multiplying by $h/(j(j-2))$ at step $j>=3$. Compute $T$ rationally and round each upper product $L_j$ upwards to a multiple of $2^(-512)$ before summing. These tests are in #raw("experiments/second_class.py"). $square$

#pagebreak()
#heading(numbering:none)[Appendix Q · Why the range test needs a finer comparison]
For a pair passing the other four tests,
$ F=c f-(q g^*)/D, quad G=c g+(q f^*)/D. $
The orthogonal test and the harmonic–arithmetic mean inequality force the sum of the squared norms to be at least 8,996. Since the coefficients have magnitude at most 17, one of $f,g$ has $ell_1$ norm at least 265. As $c$ ranges over the half-open unit cube, the supremum of the maximum absolute coefficient of $F,G$ is at least $265/2$. Indeed a row of either convolution attains both signs of half the row’s $ell_1$ norm in the closure. The shift cannot decrease both magnitudes. So the cube alone never certifies the required range.

The missing information is arithmetical. Write $A_f=R\/f R$ and $w=g^(-1)$ in $A_f$, which exists by the resultant test. The equation modulo $f$ gives
$ c equiv -q w/f + (q g^*)/(f D) mod R. $
Here division uses any representative of $w$. A natural comparison replaces $w$ by a uniform unit independent of $g$. How accurate could such a replacement be?

#claim("Theorem 28 · Sparse inverse laws")[Call $f$ exceptional if $nm(f)<=2^2600$ or $norm(f)_2^2<=5000$. Under the §2 proposal,
$ pr_T [f " exceptional"]<2^(-32). $
For any fixed nonexceptional $f$ admitting partners passing the four tests, take *any* law on such $g$. The law of $w$ has total variation distance greater than $1-2^(-389)$ from the uniform unit law. The same bound holds between the laws of $c$ modulo $R$ before and after the replacement.]

*Proof of the distance bound.* Parity excludes characteristic two in every residue field of $A_f$. In each field the image of $X$ has order 1,024, so the cardinality is at least 1,025. By the Chinese remainder theorem the product of these cardinalities is at most $abs(A_f)=nm(f)<=16822^256<2^3840$. This last norm bound follows from Parseval and arithmetic–geometric mean. Thus there are fewer than 384 maximal ideals. The nonunits have fraction at most $384/1025<1/2$ by a union bound.

#heading(level:2,numbering:none)[How many partners can occur?]
Write $theta(x)=sum_(m in ZZ) exp(-x m^2)$. The number of integer polynomials $g$ with squared norm at most $B$ is bounded, for $t>0$, by
$ exp(B/t)theta(1/t)^512=exp(B/t)(pi t)^256 theta(pi^2 t)^512. $
Weight every admissible vector by at least one and apply Poisson summation to the one-dimensional Gaussian. Use $theta(x)<=1+2 exp(-x)/(1-exp(-3x))$ by summing a geometric majorant.

For $B=11822$ use $t=46$ to obtain fewer than $2^2210$ possible partners. Each determines one value of $w$ and one of $c$. There are more than $2^2599$ units. For each fixed $g$, even the shifted replacement for $c$ has point masses at most $2^(-2599)$ since $q$ is a unit modulo $f$ by invertibility. The map $w mapsto w/f mod R$ is injective because equality for representatives $w,w'$ says exactly that $w-w' in f R$. Division is in $K$. Averaging over $g$ preserves this bound. For the original support the probability drops from one to at most $2^2210/2^2599=2^(-389)$. This proves both claims, including for an arbitrary further restriction on the partners.

For the particular $f$ of §12 the same argument gives distance greater than $1-2^(-785)$, as its squared norm is 4,591 and its norm in the field exceeds $2^3008$. Take $B=12231$, $t=48$ and use the upper bound $2^2222$.

#pagebreak()
#heading(level:2,numbering:none)[A lower tail for the field norm]
It remains to control the exceptional set. The positive-part estimate of Proposition 16 applies to *any* event for $t=12$. Thus it suffices to bound the unconditioned Gaussian probability on $f$ alone, multiply by $4 dot 12=48$ for parity and the likelihood cutoff, then add $2^(-139)$. Use $v$ of Appendix P and majorise the normalised mass by the sampled density as there. Write $d=256$ and $x_i=abs((U f)_i)^2/(2v)$ with $U$ of Appendix O. Then
$ nm(f)=(512v)^d product_i x_i. $
For $0<u_i<=1$ put
$ Theta(u)=sum_(m in ZZ^512) exp(-gamma sum_i u_i abs((U m)_i)^2), quad gamma=2 pi^2 v>324. $
Multiplying the sampled density by $exp(-sum_i (1/u_i-1)x_i)$ and summing over $f$ gives $(product_i u_i) Theta(u)$ by Poisson summation in the orthogonal coordinates. Both real coordinates in a complex block have variance $v u_i$.

#heading(level:2,numbering:none)[Controlling very small coordinates]
By the positive sum on the primal lattice, $(product_i u_i) Theta(u)$ is increasing in each $u_i$. The same holds on replacing $gamma$ by any positive constant, by changing the Gaussian variance. In particular
$ Theta(u)<=2 quad "if" quad product_i u_i>=2^(-228). $
Indeed for every nonzero dual vector $m$,
$ sum_i u_i abs((U m)_i)^2 >= (nm(m) product_i u_i)^(1/d)>0.53 $
by arithmetic–geometric mean. Split off 95% of this exponent. In the remaining sum increase all $u_i$ to one, at cost at most $2^228$. This bounds the nonzero terms in total by
$ exp(-0.95 dot 324 dot 0.53) dot 2^228 theta(16)^512<1. $
Thus for any specified $k$ coordinates with $x_i<=u_i$ and the others unrestricted ($u_i=1$ there), the mass is at most $2 e^k product_i u_i$ under the stated product constraint. Here $e=exp(1)$. The tilt costs at most $e$ in each restricted coordinate.

Put $delta=1/512$ and $J=sum_i max(0,log_2 (delta/x_i))$, using infinity at zero. For $J>=80$ we have the upper bound
$ W=2 binom(d,19)(e/512)^19 + 2^(-79) sum_(k=1)^18 binom(d,k) binom(79,k-1)(e/256)^k. $
The first term counts any 19 coordinates with $x_i<=delta$. Otherwise round the positive logarithms upwards to integers, then reduce them until they sum to 80, discarding zeros. Infinite entries can first be capped at 80. The remaining $k$ entries have $binom(79,k-1)$ possible positive compositions. With entries $l_i$, use the thresholds $u_i=delta dot 2^(1-l_i)$. Their product $2^(-8k-80)$ is at least $2^(-228)$. This proves the bound even at the zero polynomial.

#pagebreak()
For the event $norm(f)_2^2<=5000$ use $u_i=3/5$ throughout. Since $sum_i x_i=norm(f)_2^2/(2v)$, its mass is at most
$ W_0=exp((2/3)5000/(2v)) (3/5)^256 theta(100)^512. $

#heading(level:2,numbering:none)[A truncated negative moment]
Suppose $J<80$ and $nm(f)<=2^2600$. Then
$ product_i max(x_i,delta)<=2^2680/(512v)^256. $
We bound a negative half moment of this product. The truncation at $delta$ allows a finite range of Gaussian tilts. Put
$ H=2 integral_0^sqrt(900 delta) exp(-z^2) dif z. $
For any $x>=0$,
$ max(x,delta)^(-1/2)<=1/H integral_0^900 exp(-t x) t^(-1/2) dif t. $
For $x>=delta$ substitute $z=sqrt(t x)$, and for smaller $x$ use monotonicity of the right side. Take the product, sum against the sampled density and integrate, interchanging positive integrals and sums. At each point of integration put $u_i=1/(1+t_i)$. Increase each $u_i$ below $1/72$ to $1/72$. Monotonicity of the tilted mass and the dual sum then give
$ (product_i u_i) Theta(u) <= theta(324/72)^512 product_i max(u_i,1/72). $
The remaining one-dimensional integral is
$ integral_0^900 max(1/(1+t),1/72) t^(-1/2) dif t =
2 (arctan sqrt(71)+(30-sqrt(71))/72) =: V. $
Consequently the product event has mass at most
$ W_1=2^1340 theta(324/72)^512 (V/H)^256 /(512v)^128 $
by Markov's inequality. This argument does not require independent coordinates under the integer law.

Combining the estimates gives $48(W+W_0+W_1)+2^(-139)<2^(-32)$. For a rational check use the exponential intervals of Appendix N, the geometric bound for $theta$ above and lower square roots rounded down to multiples of $2^(-208)$. In $H$ integrate the Taylor polynomial through term 19 in $-z^2$, retaining the lower root as the outside factor after scaling the integral to the unit interval. Bound the arctangent by $pi/2-y+y^3/3$ with $y$ the lower root for $1/71$. The script #raw("experiments/norm_gap.py") checks these rational inequalities. $square$

*Scope.* Theorem 28 rules out a close approximation of the whole inverse law. The support test need not be efficient. The range predicate is a single test and could have very small discrepancy even at nearly maximal total variation. No estimate for that discrepancy follows here.

#pagebreak()
#heading(numbering:none)[Appendix R · Gaussian weights on ideals]
Can one nevertheless control individual congruences? Appendix L gives additive discrepancies under the table. Here we need relative estimates over much larger quotients, in a Gaussian calculation. We will separate the cost of an ideal from the possible generators of a principal multiple. The estimate tolerates arbitrary positive weights in the Fourier basis, using only their geometric mean.

Write $d=256$ and $z_i$ for the representatives in Appendix O. Write $A$ for the index of a nonzero ideal $frak(a)$ in $R$, and
$ frak(a)^(-1) = {x in K : x frak(a) subset.eq R}. $
Let $w_i>0$ and $w=(product_i w_i)^(1/d)$.

#claim("Theorem 29 · An ideal estimate by logarithmic packing")[With $s=33/32$,
$ sum_(x in frak(a)^(-1), x!=0) exp(-1/d sum_i w_i abs(x(z_i))^2)
< 2^(-360) A^s (324/w)^264. $
In particular the sum is below $2^(-13)$ if $w>=324$ and $A<=2^336$.]

*Application to residue classes.* The dual for the coefficient dot product is $(frak(a)^(-1))^*$ since the dot product with $y$ takes the constant coefficient after multiplication by $y^*$. The signed shifts of every member of $frak(a)$ still belong to $frak(a)$, so this test forces all coefficients to be integral. For the product of samples of the continuous Gaussian density of variance $v$ in Appendix O, the mass on any coset of $frak(a)$ differs from $1/A$ by less than
$ 2^(-360) A^(1/32). $
Indeed Poisson summation divides by $A$, the origin contributes one before this division, and all other terms are bounded by Theorem 29 with $w_i=2 pi^2 v>324$. The conjugation of the inverse ideal does not change the sum. Requiring the sum of a polynomial’s coefficients to be odd is a congruence modulo $(1-X)$ of index two. The result also holds for intersections, using their actual indices.

Peikert and Rosen \[34\], Lemma 6.5, use a minimum of a dual ideal to bound a smoothing parameter. Karpuk et al. \[35\], equations (42)–(44), count translates of logarithms of units in an asymptotic box estimate for totally real fields. We use a finite Gaussian integral over overlapping balls in logarithmic coordinates. No regulator or asymptotic remainder is required.

#heading(level:2,numbering:none)[Ideal arithmetic and logarithmic separation]
*Ideal factorisation.* The power-of-two cyclotomic order $R$ is Dedekind. We verify the needed statement directly. Every nonzero ideal has a unique factorisation into prime ideals, and indices multiply. Here is a local proof in this ring. At an odd prime $p$, the coprime factors of Appendix A lift to coprime monic factors modulo every $p^j$. Indeed given the lifts through $j$, correct them by multiples of $p^j$ of lower degree. Modulo $p$ the linear equation for the corrections is invertible by reducing at each distinct factor, where the complementary product is a unit. Indeed the kernel is zero and the source and target have the same dimension. This constructs compatible factors. The Chinese remainder theorem splits the quotient into rings in each of which every element outside $(p)$ is invertible by lifting a field inverse with a finite geometric series. Hence every ideal in such a component is a power of $p$, by taking the smallest valuation. Each successive quotient has the size of the residue field.

#pagebreak()
At two put $pi_0=1-X$. It has index two. Evaluate the factorisation of $T^512+1$ at $T=1$ inside $R$ to get
$ 2=product_(j " odd",1<=j<1024)(1-X^j)=u pi_0^512 quad (u in R^times). $
Indeed all the factors are multiples of $pi_0$ of the same index by the odd-power automorphisms. Each quotient by $pi_0$ is a unit. The same argument modulo $2^j$ applies with $pi_0$ as uniformiser. Every ideal of index $A$ contains $A R$.

For a common integer modulus divisible by the indices of two ideals and their product, reduction preserves their indices and takes the product to the product of the images. Choose arbitrarily high powers of each rational prime in this modulus. In every local component the two exponents add, with no truncation once the modulus exponents exceed the index valuations of the product. The preimage of the first power in just one component is its prime ideal, and all other components are then unrestricted. This proves the factorisation and index rule. It also gives invertibility, since multiplying each prime by its complementary factors in the ideal of its rational prime yields a principal ideal. Thus $R$ is integrally closed. Indeed if an element of $K$ is integral over $R$, clearing a common denominator in the finite module it generates gives a nonzero ideal stable under that element. Cancel the ideal. In particular nonzero ideals cancel. If $x in frak(a)^(-1)$ is nonzero, the index of $frak(b)=x frak(a)$ is $nm(x) A$ by the determinant, and all the elements defining the same $frak(b)$ differ by a unit. Indeed clear the denominators in the equality and cancel $frak(a)$.

*Separation.* For a unit $u$ put $h_i=ln(abs(u(z_i))^2)$, with natural logarithms in this appendix. Their sum is zero. If all vanish, Parseval forces $u$ to be a signed monomial. Otherwise put
$ Y=u u^*+(u u^*)^(-1)-2, quad y_i=Y(z_i)=2(cosh h_i-1). $
Then $Y!=0$ and $Y!=1$. Indeed the latter equality would give $(2 u u^*-3)^2=5$. Squaring modulo five has trivial kernel by separability, so $2u u^*-3$ would be divisible by five. Its square would lie in $25 R$, which does not contain 5. Thus $product_i y_i>=1$ and $product_i abs(y_i-1)>=1$ by the nonzero integer norms.

#heading(level:2,numbering:none)[The packing integral]
For $y=2(cosh h-1)>0$, $y!=1$, we have
$ h^2>=57/50+4/5 ln y+1/5 ln abs(y-1). $
For $y>=7$ use $abs(h)>=ln y>1.9$. Put $X=h^2$ and $L=12y/(12+y)$. In $y(1-X/12)$ the coefficient of $X$ is one, that of $X^2$ is zero, that of $X^3$ is $-1/240$, and all later ones are negative by the factorial ratios. Thus $X>=L+X^3/(240+20y)>=L+L^3/(240+20y)$. For $0<y<=7$ this last expression increases, since $y^3/(12+y)^4$ does. Denote it by $l(y)$. Use $exp(5.7)<300$ and on each $[a,b]=[j/200,(j+1)/200]$, $0<=j<1400$, check
$ sum_(k=0)^20 (5 l(a))^k/k! >300 b^4 max(abs(a-1),abs(b-1)). $
Summing the logarithmic bound shows $sum_i h_i^2>=256 dot 57/50>290$ for every unit except the signed monomials.

Fix an ideal $frak(b)$ of index $B$ occurring above and put $t=(B/A)^(1/d)$. For each corresponding $x$ take the point
$ y_i'=ln(frac(w_i abs(x(z_i))^2,w t)). $
The representatives take one root per conjugate pair, hence $product_i abs(x(z_i))^2=nm(x)=B/A=t^d$. The coordinates of $y'$ therefore sum to zero. Each point has multiplicity 1,024. Two distinct points have squared distance greater than 290 by applying the preceding bound to a quotient of generators. Thus balls of squared radius 145 centred at the distinct points have multiplicity at most $d+1$ in $RR^d$. At a common point the displacements have pairwise negative dot products, since the squared distance exceeds the sum of the two squared displacement lengths. This is exactly the hypothesis of the affine-dependence argument in Theorem 17.

#pagebreak()
Let $Z$ be uniform on such a ball about zero. Put $V=(145pi)^128/128!$ and $H=exp(145/516)$. Then $bb(E) e^(Z_i)<=H$. Indeed slicing the ball gives zero odd moments and
$ bb(E) Z_i^(2k)=145^k product_(l=1)^k (2l-1)/(d+2l) $
by integration by parts against $(145-z^2)^((d-1)/2)$. In the even terms of the exponential use $d+2l>=258$.

Now set
$ L(y)=exp(s sum_i y_i-(w t)/(d H) sum_i exp(y_i)). $
By Jensen applied to the exponential,
$ bb(E) L(y'+Z)>= exp(-1/d sum_i w_i abs(x(z_i))^2). $

#heading(level:2,numbering:none)[Summing over ideals]
Integrate $L$ over all of $RR^d$. Substitution in each coordinate gives an upper bound for the contribution of $frak(b)$ of
$ frac(1024(d+1),V) Gamma(s)^d (frac(d H,w))^(d s) (A/B)^s. $
The factor $1/V$ converts averages into integrals. All integrands are nonnegative, so infinite sums follow by monotone convergence. Log-convexity of the gamma integral by Hölder gives $Gamma(s)<=1$ on $[1,2]$.

Let $Z_s$ denote the sum of $B^(-s)$ over all nonzero integral ideals, including $R$. Unique ideal factorisation gives the product of geometric series over prime ideals, first for finite sets and then by monotone convergence. The factor at two is below two. Each odd residue field size $a$ is a prime power $1024k+1$, with at most 512 prime ideals of a given size. Since $-ln(1-x)<=x/(1-x)$ on $[0,1)$,
$ ln(Z_s/2) <= frac(512,1024) frac(1025,1024) sum_k k^(-s), $
where the sum is over this restricted set of $k$.

Through $k=1155$ the full harmonic sum is below nine. Above it, consider first those $a$ prime to $1155=3 dot 5 dot 7 dot 11$. There are at most 480 possible $k$ in each further block of length 1,155 by counting residues. Their sum is at most
$ 480 dot 1155^(-s) sum_(l>=1) l^(-s) <= frac(480,1155)(1+32). $
All other prime powers above the cutoff are powers of one of those four primes. For each use $k^(-s)<=1/k=1024/(a-1)<=1025/a$ and sum the geometric series from its first such power. This contributes at most $4 dot 3/2 dot 1025/(1024 dot 1155)<0.01$. Hence $Z_s<2^18$.

Finally $d s=264$ and
$ frac(1024 dot 257 dot 2^18,V) (frac(256 H,324))^264 < 2^(-360). $
This proves the theorem. The interval method of Appendix N suffices for the constants. The rational checks including the logarithmic separation are in #raw("experiments/log_units.py"). $square$

#pagebreak()
#heading(level:2,numbering:none)[Large factors and repeated factors]
The cost of a congruence may grow with the number of prime ideals dividing the modulus. A deterministic count of prime factors of index above $2^87$ on shortness gives at most 41, since $nm(f)<=16822^256<2^3594$. One cannot assume that the first polynomial is the shorter one when studying a particular coefficient of $F$. We give a separate estimate for either position.

#claim("Theorem 30 · Tail of one resultant")[For a single parity-conditioned polynomial under §2,
$ pr_T [nm(f)>=2^3280]<2^(-13), quad
pr_T [nm(f)>=2^3306]<2^(-26). $
The probability of a divisor $frak(p)^2$ of $f R$ with $frak(p)$ prime of index at most $2^300$ is less than $0.0000154$.]

In particular there are at most nine prime factors of index above $2^328$ outside the first event, counting multiplicity. There are at most 37 of index above $2^87$ outside the second. This charges explicit exceptional masses. We prove neither a square-free assertion at arbitrary indices nor an average over products of unrestricted prime factors.

*Proof.* Use $v=134569/8192$ of Appendix O. Let $cal(G)$ be the measure on *one* integer polynomial with density samples $D_j$ of that appendix, here without parity conditioning. On any event $E$ we have
$ pr_T [E] <= 2 dot (2 cal(G)(E inter "odd"))+2^(-30). $
Indeed use the proof of Proposition 16 with likelihood $product T(f_i)/D_(f_i)$ and cutoff two. This proof only needs positivity of the comparison masses. The positive-part remainder for one odd polynomial is bounded by
$ frac(35^35,36^36 2^35) (sum_(j=-17)^17 T(j) (T(j)/D_j)^35)^512 < 2^(-30) $
using the parity projection. For a rational verification use the lower endpoints of the sampled densities as in Appendix O and round the sum upwards to a multiple of $2^(-90)$. For the norm estimates we may now drop the odd restriction, paying the entire factor four.

#heading(level:2,numbering:none)[A half moment with bounded Fourier scales]
Write $x_i=abs((U f)_i)^2/(2v)$ as in Appendix Q. To bound $sqrt(nm(f))$ use a positive majorant of each $sqrt(x_i)$. For $x>=0$ define
$ h(x)=frac(1,sqrt(pi))(integral_0^64 t^(-1/2) x exp(-t x) dif t + exp(-64x)/8). $
This dominates $sqrt(x)$, since extending the integral to infinity gives $sqrt(pi x)$ for $x>0$ and $t^(-1/2)<=1/8$ on that tail. Integrating against $exp(-x)$ gives
$ H=frac(1,sqrt(pi))(integral_0^64 frac(t^(-1/2),(1+t)^2) dif t +1/(8 dot 65)),
quad sqrt(pi)/2<=H<=sqrt(pi)/2+1/(1536 sqrt(pi)). $
Indeed the excess in $h$ over $sqrt(x)$ at positive $x$ is $1/(2sqrt(pi))$ times the integral of $t^(-3/2) exp(-t x)$ above 64 by integration by parts. After integrating over $x$ bound $1/(1+t)$ by $1/t$.

#pagebreak()
Use the integrand and atom in $H$, normalised by $H$, as probabilities on $t$, independently in the $d$ factors. Write $V=1+t$ (65 for the atom). Its mean is at most two. Before division by $sqrt(pi) H$ the numerator is
$ integral_0^64 t^(-1/2)/(1+t) dif t +1/8 <= pi, $
since the omitted integral dominates $integral_64^infinity t^(-3/2)/2 dif t$.

The same orthogonal transform as in Appendix Q converts the continuous integral into $d$ complex blocks with $x$ equal to half the standardised squared radius. At a dual point $m$ put $y=2pi^2 v abs((U m)_i)^2/V$. In one block the Fourier transform of the Gaussian with the additional factor $x$ is $(1-y) exp(-y)$ times its zero-frequency value. Differentiate $exp(-y)/V$ with respect to $V$ and change sign. At the atom omit $1-y$. Both absolute ratios are bounded by $exp(-0.72 y)$, since $max_(y>=1)(y-1) exp(-0.28 y)=exp(-1.28)/0.28<1$. The integrations are over bounded scales of smooth Gaussians with integrable weights.

#heading(level:2,numbering:none)[Averaging over the bounded scales]
Consequently after Poisson summation a bound for the half moment is
$ (512v)^(128) H^256 bb(E) sum_(m in ZZ^512) exp(-233 sum_i abs((U m)_i)^2/V_i), $
where $0.72 dot 2pi^2 v>233$. This uses $nm(f)=(512v)^d product_i x_i$ and includes the origin. Positive majorants justify interchanging expectation and the dual sum.

Apply the pivot argument of Lemma 25 to one polynomial without parity translates. For given scales the sum is at most $product_i theta(233/v_i)^2$, where the pivots $v_i$ are bounded by $overline(V)$, the mean of the $d$ draws. If this mean is at most 15 use $theta(233/15)^512$. Otherwise use
$ theta(x)^2<=1+pi/x. $
For $x>=pi$ the nonconstant terms after multiplication by $x$ are decreasing and $theta(pi)^2<2$. For $x<pi$ apply the Poisson identity and the same bound at $pi^2/x$. It follows that the product is at most $exp(0.014 sum_i V_i)$. On $overline(V)>15$ multiply by $exp(0.02 sum_i (V_i-15))>=1$. Independence and the chord bound on $[0,65]$ bound the *total expectation* by
$ theta(233/15)^512+
(exp(-0.3)(1+frac(2,65)(exp(0.034 dot 65)-1)))^256<1.001. $
Hence the half moment under $cal(G)$ is less than $2^1625$. With the more precise bound
$ L=1.001 (512v pi (1/2+1/(1536 pi))^2)^128 $
one has $4L/2^1640+2^(-30)<2^(-13)$ and $4L/2^1653+2^(-30)<2^(-26)$. Apply Markov's inequality and the comparison at the start of the proof. These checks need only the exponential, theta and circle constant bounds already specified.

#pagebreak()
#heading(level:2,numbering:none)[Which prime squares are excluded?]
A prime ideal of index $a$ has square of index $a^2$. Odd parity excludes the prime over two. For linear primes with $a<=2^21$ use Appendix L directly at their squares, charging $512(1/a^2+2 dot 10^(-16))$ per rational prime. For the other prime ideals with $a<=2^300$ apply the comparison at cutoff two *once*, to their union. Intersection with the odd coset defines one class of index $2a^2$. Theorem 29 bounds twice its $cal(G)$-mass by
$ 1/a^2 + 2^(-359)(2 a^2)^(1/32) <1/a^2+2^(-340). $
There are at most $512 floor((2^300-1)/1024)<2^300$ such ideals by Theorem 29.

For completeness write $P$ for the 7,765 linear primes below $2^26$ of Appendix L. Their contribution to the second sum after the cutoff at $2^21$ uses only $512/a^2$. The higher-degree terms through $2^39$ cost less than $6 dot 10^(-10)$ by the larger squared-multiplicity sum in Appendix L. For each remaining tail, count all $1024k+1$ with multiplicity 512 and sum the inverse squares by integration. The resulting complete bound is
$ sum_(p in P, p<=2^21)512(1/p^2+2 dot 10^(-16)) + 2^(-30) $
$ +2(sum_(p in P, p>2^21)512/p^2+frac(1,2048 dot 65535) +6 dot 10^(-10)
+frac(1,2048 (2^29-1))+2^(-40)) $
$ <0.0000154. $
The sums may round each prime contribution up to a multiple of $2^(-80)$. The script #raw("experiments/norm_upper.py") verifies these inequalities. $square$

*Scope.* This event is different from failure of the unit ideal in Appendix L. The latter involves two independent polynomials at the same prime and includes primes of arbitrary norm. Here the prime is repeated in *one* polynomial. Nor does a relative Gaussian bound on one ideal justify multiplying probabilities for different primes. It can be applied to a product ideal, at the cost associated with the product of the indices. A non-Gaussian weight, for example a phase depending on the smooth shift of Appendix Q, requires a new estimate.

#pagebreak()
#heading(numbering:none)[Appendix S · A shifted inverse at prime powers]
A step towards a range estimate is to test the quotient $c$ by integer frequencies. We give a reduction which does not assume that $f R$ is square-free. It retains an explicit Fourier norm. Neither the size of this norm nor the range probability follows from the reduction alone.

Let $f$ be a nonzero polynomial of odd coefficient sum satisfying $norm(f)_2^2<=16822$. Put $A=R\/f R$, $N=nm(f)$, and use the additive character
$ psi_f (x)=exp(2 pi "i" [X^0](x/f)). $
Changing representatives adds an integer in the phase. Every additive character is uniquely $psi_f (b x)$ for $b in A$. Indeed if this character is trivial, testing signed shifts gives $b/f in R$, so the $N$ characters are distinct. For the trivial ring interpret the sums in the evident way, with one invertible element. Write $omega$ for the number of distinct prime ideals of $f R$.

For $a,h in R$ put $J=[R:f R+a h R]$. Let $W$ be a complex function on $R$ with
$ abs(W(x)) <= (2 pi v)^(-256) exp(-norm(x-z)_2^2/(2v)), $
where $z in RR^512$ is arbitrary and $v$ is as in Theorem 30. Put
$ cal(F)_f (W)=sum_(b in A) abs(sum_(x in R) W(x) psi_f (-b x)). $

#claim("Theorem 31 · Cancellation after removing exceptional classes")[Exclude $f$ divisible by a prime ideal above three, or by the cube of a prime ideal of index at most $2^300$. The excluded mass for one polynomial under §2 is below $2^(-27)$. For every remaining $f$, all $a,h$ and all such $W$,
$ abs(sum_(x in R, x(x+h) in A^times) W(x) psi_f (a ((x+h)^(-1)-x^(-1)))) $
$ quad <= 2^(-296) + 4^omega sqrt(J/N) cal(F)_f (W). $
Here the inverses and the restriction to units are modulo $f R$.]

For an integral frequency $m$, the part of $exp(2 pi "i" ⟨m,c⟩)$ from the inverse in Appendix Q is $psi_f (-q m^* g^(-1))$. Differencing at shift $h$ gives exactly the character in Theorem 31. The other part of that phase depends on $g$ and must stay in the weight.

#heading(level:2,numbering:none)[Before completing the sum]
*Proof of the exclusion bound.* The two primes above three have index $3^256$ by successive squaring. For the remaining condition apply the cutoff-two comparison in Theorem 30 to the union, using
$ 2 cal(G)("odd" inter frak(p)^3)<= P^(-3) + 2^(-359) (2 P^3)^(1/32), $
where $P$ denotes the prime ideal index. Only odd prime ideals enter. The second term is below $2^(-330)$ for $P<=2^300$. The first possible $P=1024k+1$ has $k>=12$, as each of the first eleven candidates has two coprime nonunit factors. Sum the first term by integrating from 11. For each prime above three use the analogous first-power estimate with $2^400<P<2^406$. These calculations give
$ 2^(-30) + 2 (frac(512,2 dot 1024^3 dot 11^2)+2^(-30)+2 dot 2^(-345))<2^(-27). $

#pagebreak()
*Proof of the sum bound.* We first specify deletions by local factors. Let $frak(p)^r$ exactly divide $f R$, let $P$ be its residue field size, and let $p$ be the underlying rational prime. By Appendix R the local quotient is a ring of length $r$ with uniformiser $p$ and successive layers of size $P$. It is obtained by reduction modulo a monic lift of an irreducible factor at the odd prime $p$. Put $s=min(r,op("ord")_(frak(p)) (a h))$, with valuation infinity at zero. Only when $r-s>=3$, delete all classes of $x$ satisfying
$ 3x^2+3h x+h^2=0 mod frak(p). $
This removes at most two classes, independently of any Fourier index $b$, because $p>=5$. In particular a deletion requires $r>=3$ and hence $P>2^300$.

There are at most three such prime ideals, each with $P<2^1198$, since $N<2^3594$. By the residue estimate in Theorem 29 each class has mass at most
$ 1/P+2^(-360)P^(1/32)<2 dot 2^(-300) $
under the stated envelope. Translating the Gaussian by $z$ only adds phases on the dual lattice. The total absolute cost of all the deletions is therefore below $2^(-296)$. We pay this *once*, before taking any absolute values of Fourier coefficients.

#heading(level:2,numbering:none)[Local cancellation]
Let $K(x)$ denote the character in the theorem, extended by zero at nonunits of $x(x+h)$ and on all deleted classes. For $b in A$, the sum $sum_(x in A)K(x) psi_f (b x)$ factors by the Chinese remainder theorem. In each local ring the additive character is primitive, meaning it is nontrivial on the last nonzero ideal. Otherwise multiplication by an element supported on that ideal would give a trivial character, contrary to the injectivity proved above.

If $s=r$ use the trivial bound $P^r$. For $s<r$ the inverse part of the character depends only on $x$ modulo $p^(r-s)$ since the difference of inverses is $-h/(x(x+h))$. The sum vanishes unless $b$ is divisible by $p^s$, by summing the character over each fibre. In fact the shifts by $p^(r-s)$ times arbitrary elements run over such a fibre. If $b$ is not a multiple of $p^s$ then multiplying the subgroup of shifts by $b$ gives an ideal containing the last nonzero layer. Primitivity forces the sum to vanish. In the other case sum at length $l=r-s$ with a multiplier $P^s$. The phase is
$ T(x)=B x - C/(x(x+h)), quad B=b/p^s, quad C=a h/p^s $
with $C$ a unit in this quotient and the character induced by multiplication by $p^s$, again primitive.

For $l=1$, the rational-function estimate of Cochrane and Pinner \[36\], Theorem 1.1, gives at most $4 sqrt(P)$. The polynomial part has degree at most one. The proper part has either two simple poles or one double pole, so the sum of one plus the pole order over finite poles is at most four. The pole orders and any positive polynomial degree are prime to $p$. The multiplicative character is absent and the additive character is nontrivial. No poles are counted and no additional classes have been deleted in this case.

#pagebreak()
For $l>=2$ the critical point equation away from the poles is
$ B x^(2) (x+h)^2+C(2x+h)=0. $
It is nonzero as a polynomial over the residue field, hence has at most four roots. For $l>=3$ all retained roots are simple, since
$ T''(x)=-(2 C (3x^2+3h x+h^2))/(x^(3) (x+h)^3). $
For $l=2$ no simplicity is needed. This step uses the fact that the deletion set was chosen according to the *reduced* length.

#heading(level:2,numbering:none)[Lifting and the cost that remains]
The method is stationary phase. Compare Cochrane and Zheng \[37\], Theorem 3.1, for rational functions over the rational integers modulo prime powers. We give the details for the local rings needed here. A simple root of $T'$ lifts uniquely at each step, by adding a multiple of the previous power of $p$ and solving the linear equation with coefficient $T''$. All expansions below hold for the rational function, by finite geometric expansion at units.

If $l=2k$, write $x=u+p^k y$ with $u,y$ running through representatives modulo $p^k$. The phase reduces to $T(u)+p^k y T'(u)$. Orthogonality gives zero unless $T'(u)=0 mod p^k$, in which case the magnitude of the inner sum is $P^k$. There are at most four possible $u$, also when $k=1$.

If $l=2k+1$ with $k>=1$, use $u$ modulo $p^k$ and $y$ modulo $p^(k+1)$. Retain also the term $p^(2k)y^2 T''(u)/2$. Summing first over the lifts of a fixed residue of $y$ modulo $p$ gives zero unless $T'(u)=0 mod p^k$, and a factor $P^k$ otherwise. The sum on that residue field is a quadratic Gauss sum with nonzero quadratic coefficient. Its squared magnitude is $P$ by grouping pairs by their difference. Each nonzero difference leaves a nonconstant linear character with sum zero. Again at most four $u$ contribute.

Thus each local magnitude is at most $4P^((r+s)/2)$ including the factor from the fibres. Their product is at most $4^omega sqrt(N J)$, since the local indices of $f R+a h R$ are $P^s$. Fourier inversion on $A$ now costs $1/N$ times this product times $cal(F)_f (W)$. Add the deletion bound to conclude. $square$

*Limit of the reduction.* The proof allows repeated prime factors. It also allows $a$ or $h$ to vanish locally. The factor $J$ can then be large. A simultaneous bound on that factor, $4^omega$ and the finite Fourier norm with the actual translated phase is still needed. In particular this estimate gives no licence to replace the canonical quotient by uniform coordinates.

#pagebreak()
#heading(level:2,numbering:none)[An explicit differencing inequality]
Let $G(x)$ denote the Gaussian envelope in Theorem 31 with zero shift. Put $M=sum_(x in R) G(x)<=1+2^(-360)$ by Theorem 29. Let $abs(w(x))<=1$ and put $T(x)=w(x) psi_f (a/x)$ for $x$ invertible modulo $f R$ and zero otherwise. Here the division inside the character is in $A$. For a finite nonempty set $H subset R$ of shifts all of the same squared norm $l$, define
$ W_(h k) (y)=G(y+h) w(y+h-k) overline(w(y)), quad
J_(h k)=[R:f R+a(h-k)R]. $
Theorem 31 gives, for its nonexcluded $f$,
$ abs(sum_x G(x) T(x))^2 <= M^2 exp(l/v)/abs(H) $
$ + M/abs(H)^2 sum_(h,k in H,h!=k) exp(⟨h,k⟩/v)
(2^(-296)+4^omega sqrt(J_(h k)/N) cal(F)_f (W_(h k))). $

Indeed translate the original sum by $h$ and average. At a fixed $x$ divide each translated term by $G(x)$. Cauchy–Schwarz for the weights $G(x)$ costs the factor $M$ and leaves one power of the divisor. In the product of the term at $h$ and the conjugate term at $k$ use
$ frac(G(x+h)G(x+k),G(x))=exp(⟨h,k⟩/v) G(x+h+k). $
For equal shifts take the trivial bound and sum the Gaussian. For the other terms put $y=x+k$ and use Theorem 31 with shift $h-k$ and Gaussian centre $-h$. This proves the inequality even when $w$ vanishes off a prescribed parity class or acceptance region. Discontinuities in that weight can, of course, increase its Fourier norm.

For the full shell of ternary coefficients with 26 nonzero entries, every shift preserves parity and
$ abs(H)=binom(512,26)2^26, quad 2^170<abs(H)<2^171. $
The square root of the diagonal term is below $2^(-83)$. The square root of the deletion contribution is below $2^(-146)$ using $⟨h,k⟩<=26$. These are two components only. In particular the diagonal term cannot be dropped by assuming bounded Fourier support for a nonlinear function of the quotient.

#pagebreak()
#heading(numbering:none)[Appendix T · How many distinct prime factors?]
The number of distinct prime ideals dividing $f R$ occurs in the exponent of Theorem 31. Estimates for small primes cannot simply be multiplied. A product of such primes can have too large an index for a relative estimate. We give a recursion that can stop at different depths depending on the indices already used.

Let $omega(f)$ count these prime ideals, counting distinct prime ideals over the same rational prime separately.

#claim("Theorem 32 · A bound from the remaining index")[Consider a §2 draw of one parity-conditioned polynomial. For an integer $r>=1$,
$ pr_T [omega(f)>=r] <= 2^(-26)+2^(-30)+2(1+2^(-13)) E(0,0), $
where $E$ below uses $r$ and the bin bounds $U_b$.]

*The recursion.* Put $B=3306$ and $L=335$. Give a prime ideal of odd index $a$ the bin $b=ceil(log_2 a)$. Use any upper bounds
$ U_b >= sum_(frak(p) " in bin " b) 1/[R:frak(p)], quad 1<=b<=L. $
All bins below 14 are empty by the computation below. A state $(k,z)$ represents an ordered list of $k$ distinct prime ideals with bin sum $z<=L$. One may always stop at cost one. Otherwise, for $k<r$, choose an integer $h$ with
$ 15<=h<=L-z, quad D_h=h(r-k)-(B+r-z)>0. $
Define $E(k,z)$ to be the minimum of one and all the costs
$ D_h^(-1) sum_(b=14)^(h-1)(h-b) U_b E(k+1,z+b). $
This is a finite backwards recursion since the sum of the bins grows. A state with no available choice has value one.

For example, the following are strict upper bounds in millionths of the one-slot proposal mass, with no hypotheses on the partner.
#tab((16%,10%,10%,10%,10%,10%,8%,8%,8%),
 [$r$],[24],[28],[32],[34],[36],[38],[40],[44],
 [Bound],[32,254],[5,935],[1,062],[427],[169],[67],[26],[4])

#heading(level:2,numbering:none)[Why the recursion works]
First discard $nm(f)>=2^B$ by Theorem 30. Suppose $omega(f)>=r$ and consider any $r$ distinct prime factors. They have odd indices by parity. Multiplicativity of indices gives a sum of bins at most $B+r$, since the cost of rounding is at most one per factor.

At a node that continues, extend the list by *every* odd prime ideal not yet in it with $b<h$, assigning the edge weight $(h-b)/D_h$. If the current list is contained in the chosen $r$ factors, the total edge weight leading to lists still contained in those factors is at least one. Indeed the remaining $r-k$ factors have bin sum at most $B+r-z$, and replacing $h-b$ by its positive part can only increase the sum.

Take a tree whose choices follow the recursion. At each leaf form the product ideal of the list and give the leaf the product of its edge weights. By induction from the leaves, the sum of the weights of leaves whose product ideals divide $f R$ is at least one on the event in question. Repetitions of the same ideal from different lists cause no problem. Moreover the sum of all leaf weights *divided by their respective indices* is at most $E(0,0)$. For this second induction each new edge incurs the reciprocal index of its new prime. Bounding the sum by $U_b$ is valid even when some primes in a bin have already been used.

#pagebreak()
Each leaf has odd index $A<=2^L$. Membership in the product ideal and odd parity give one coset of index $2A<=2^336$. Twice its Gaussian mass is below $(1+2^(-13))/A$ by Theorem 29. Let $E_0$ denote the *single event* $nm(f)<2^B, omega(f)>=r$ and let $Z$ be the weighted sum of leaf indicators. On odd polynomials $bold(1)_(E_0)<=Z$. Thus
$ pr_T [E_0] <= 2^(-30) +4 cal(G)(E_0 inter "odd")
<= 2^(-30)+4 integral_"odd" Z dif cal(G). $
The first comparison from Theorem 30 uses only an indicator. The second uses the cover entirely within the Gaussian measure. No bound on $sup Z$ is needed. Now sum the coset estimates and add the discarded tail. $square$

#heading(level:2,numbering:none)[A finite upper bound on the primes in a bin]
For linear primes through $2^33$ sum $512/p$ directly. Sieve $1024j+1$ for $1<=j<2^23$, striking each multiple of an odd prime $p<=sqrt(2^33)$ from $p^2$ onwards in that progression. For each higher degree $d$ and odd prime $p<=2^20$ of order $d$ modulo 1,024, add $(512/d) p^(-d)$ to the bin of $p^d$ if that bin is used. By Appendix A these higher degrees are powers of two between 2 and 256. For the remaining higher degrees no bin below 41 can occur. For $b>=41$ put
$ m=max(20,floor((b-1)/d)). $
Then $p>2^m$. Bound the contribution for this degree by
$ frac(512, d(d-1) 2^(m(d-1))) $
by integrating the decreasing function $x^(-d)$ from $2^m$.

#heading(level:2,numbering:none)[Linear primes beyond the sieve]
For $j=b-1>=33$ use Bennett, Martin, O’Bryant and Rechnitzer \[38\], Theorem 1.2 with modulus 1,024 and residue one. Their equations (1.10)–(1.12) give
$ abs(512 sum_(p<=x,p equiv 1 mod 1024)ln p - x) <= c x/(ln x), quad c=512/840, $
for all $x>=8 dot 10^9$. This is the only explicit distribution estimate for primes used in this argument. Its numerical hypotheses hold already at $2^33$.

Sum by parts with $1/(x ln x)$ on $(2^j,2^(j+1)]$. The main term is $ln(1+1/j)<=1/j$. With $l=ln 2$ the two boundary errors total at most $2c/(j l)^2$. The integral error is at most
$ c integral_(j l)^((j+1)l) (u+1)/u^3 dif u <= c l (1/(j l)^2+1/(j l)^3). $
Together these errors are below $4/j^2$ for $l>0.69$ and $j>=33$. Thus add $1/j+4/j^2$ for the remaining linear primes. The bin estimates are pointwise. Cumulative estimates alone would require care since the recursion can give quite different costs to consecutive bins.

#heading(level:2,numbering:none)[Reproduction]
Use $S=2^96$. Round each contribution to $U_b$ up to a multiple of $1/S$. At a state evaluate every possible continuation with the rounded child values, rounding its total cost upwards to the same grid before taking the minimum with one. Monotonicity preserves the inequality even when the minimiser changes. To try all $h$ in linear time per state, increase $h$ by one and add the prefix sum through $h$ of $U_b E(k+1,z+b)$ to the previous numerator. The two accumulators can use denominator $S^2$. See #raw("experiments/prime_budget.py").

The conclusion is for a single slot before sorting or testing. For a choice of slot depending on both inputs, one may take a union bound over the two. When conditioning on an event of positive probability one must also account for the denominator. No factor for rotations is needed since the ideal of $f$ is unchanged by multiplying by a signed monomial.


#pagebreak()
#heading(numbering:none)[Appendix U · Linear tests of the canonical quotient]
The comparison in Appendix Q is poor for unrestricted tests. Does it say anything about low frequencies? Here we bound individual characters under the actual table, including the term depending on the partner in the congruence of Appendix Q.

Write $e(u)=exp(2 pi "i" u)$. Use the notation $A,N,omega,psi_f$ of Appendix S and $d=256$ conjugate pairs represented by $z_i$. Let $T$ be the signed table before the odd restriction. Put
$ P(j)=T(j)+2 eta bold(1)_(j=0), quad eta=10^(-4), quad alpha=0.0295, $
$ H_f=sum_(x in f R) exp(-alpha norm(x)_2^2), quad
L_f (m)=q/d sum_i frac(abs(m(z_i)),abs(f(z_i))^2). $

#claim("Theorem 33 · A table estimate with a phase")[Fix any nonzero $f in R$ of odd coefficient sum. Draw $g$ from §2. For $g$ a unit in $A$ define $c$ modulo $R$ by the congruence of Appendix Q, even when the integer resultant test fails. For $m in R$, $xi in RR^512$ and $J=[R:f R+q m^* R]$,
$ abs(bb(E)_g bold(1)_(g in A^times) e(⟨m,c⟩+⟨xi,g⟩)) $
$ <= 2^(1+omega) sqrt(N J) P(0)^512 H_f exp(2 pi L_f (m)). $
Interpret the integrand as zero off the unit event. No other predicate is imposed.]

*Two ways to estimate the theta sum.* Write $u=min_i abs(f(z_i))^2$. Parseval gives $H_f<=theta(alpha u)^512$. Also Theorem 29 applied to $R$ with weights $alpha abs(f(z_i))^2$ gives
$ H_f < 1+2^(-360) (324/alpha)^264 N^(-33/32). $
This second estimate tolerates a single small embedding. It uses the norm of the full polynomial.

#heading(level:2,numbering:none)[The inverse character]
For $a=-q m^*$ and every $b in A$,
$ abs(sum_(x in A^times) psi_f (a/x+b x)) <= 2^omega sqrt(N J). $
Use the local argument of Appendix S with $s$ the valuation of $a$ capped at the length $r$. If $s=r$, count all units trivially, at most $P_0^r$ for residue size $P_0$. If $s<r$, summing on fibres requires divisibility of $b$ by $p^s$ and leaves the phase $B x+C/x$ at length $r-s$, with $C$ a unit. Only this second case needs cancellation.

At length one Theorem 1.1 of \[36\] gives $2 sqrt(P_0)$. There is just one simple finite pole and at most a linear polynomial term. At greater lengths all unit solutions of the critical equation $B x^2=C$ are simple modulo $p$, since $2C$ is a unit, including at three. Thus the lifting and Gauss sum calculation gives at most $2 P_0^((r+s)/2)$ after the fibre factor. No classes need to be deleted.

#pagebreak()
#heading(level:2,numbering:none)[A bound uniform in linear twists]
In Appendix L, $phi$ is the Fourier transform of $T$. One also has $phi>=-eta$. On the part of the Bernstein check with $i>=16$ use the same substitution with $eta+F(x)$ of degree at most 26 instead of $((1+x)/2)^26 plus.minus F(x)$ and check all 27 coefficients. Consequently $abs(phi)<=phi+2eta$, the transform of $P$. The table comparison in Corollary 16a and $1-alpha<=exp(-alpha)$ give $P(j)<=P(0) exp(-alpha j^2)$.

For $W(x)=e(⟨xi,x⟩) product_j T(x_j)$, bound each absolute transform in $cal(F)_f (W)$ by the corresponding product of translates of $phi+2 eta$. Summing these products and using character orthogonality yields
$ cal(F)_f (W)<=N sum_(x in f R)e(⟨xi,x⟩)product_j P(x_j) <= N P(0)^512 H_f. $
The middle sum is real and nonnegative by construction. Multiplying $W$ by $1-(-1)^(sum_j x_j)$ imposes odd parity with its exact normalisation. This costs at most two by linearity and translation in $xi$.

#heading(level:2,numbering:none)[The additional phase]
The same estimate works when the weight is multiplied by a Fourier transform of a finite complex measure, at a further cost equal to its total variation norm. Indeed integrate the bound over the linear twists. The product of transforms is the transform of a convolution, so costs multiply. Pullback by a real linear map costs nothing, by pushing the measure forward by the transpose.

For $z in RR^2$, $a>0$, the function
$ z_1/(a^2+norm(z)^2) = integral_0^infinity z_1 exp(-t(a^2+norm(z)^2)) dif t $
has such a representation of cost at most $1/a$. Use $e(-⟨xi,z⟩)$ for analysis and $e(⟨xi,z⟩)$ for synthesis, with conjugation in the coefficient inner product at complex embeddings. Transform the Gaussian by this convention. Its transform has mass one. Differentiating the transform shows that inserting $z_1$ multiplies its magnitude by $pi abs(xi_1)/t$.

The mean of this multiplier under the normalised transform is $1/sqrt(pi t)$. Thus Fourier inversion followed by integration over $t$ costs at most
$ integral_0^infinity exp(-t a^2)/sqrt(pi t) dif t=1/a. $
This also justifies the interchange by absolute integrability in the transform variables.

Apply this result to each embedding of $g$ after an orthogonal change of the two real coordinates, with $a=abs(f(z_i))$. In
$ ⟨m,frac(q g^*,f D)⟩=q/d sum_i op("Re") (frac(overline(m(z_i)) overline(g(z_i)),f(z_i)(abs(f(z_i))^2+abs(g(z_i))^2))), $
the coefficient of the rotated numerator at $i$ has magnitude $q abs(m(z_i))/(d abs(f(z_i)))$. The real phase therefore costs at most $L_f (m)$. Its exponential with coefficient $2 pi "i"$ costs at most $exp(2 pi L_f (m))$ by the absolutely convergent convolution series, including a unit atom for the constant term.

It remains to apply finite Fourier inversion on $A$ as in Appendix S. The inverse contributes $psi_f (a/g)$, the real phase contributes the cost just derived, and inversion divides by $N$. This proves Theorem 33. $square$

#pagebreak()
#heading(level:2,numbering:none)[A prime example with the first four predicates]
Consider the polynomial $f$ with the following coefficients at exponents $0,16,...,496$ and zeros elsewhere, in two successive rows of sixteen.
$ -11,10,17,-17,-11,-16,17,-3,3,-17,-14,-9,7,4,8,-17, $
$ 16,4,-13,17,16,-16,3,11,5,17,17,17,17,-17,-1,-17. $

#claim("Theorem 34 · Low frequencies and sparse support can coexist")[Fix this $f$. Draw $g$ from the table conditional on odd parity. Let $E$ impose invertibility, shortness, the orthogonal bound and coprime resultants from §2. Then $pr[E]>1-2^(-20)$. For all $m in R$ with $0<norm(m)_2^2<=22$, uniformly over $xi in RR^512$,
$ abs(bb(E) [e(⟨m,c⟩+⟨xi,g⟩) ∣ E]) < 2^(-20). $
Yet in this same conditional experiment the total variation distance for the independent uniform inverse replacement in Appendix Q exceeds $1-2^(-976)$, both for the inverse and for the translated quotient.]

The conditioning here is on a single specified input and four tests. The statement does not address the probability of drawing that input. It remains true after a signed rotation or a conjugation of $f$, by the symmetries of the proposal and testing integral characters modulo the cell. At least one partner passes all five tests. A description is given below.

*The index and the weight.* Let $p$ be the norm in degree 32 before embedding. It is prime, $p equiv 65 mod 128$ and $2^3187<N=p^16<2^3188$. The script #raw("experiments/quotient_bias.py") supplies a short primality certificate. For each integer $l>2$ occurring in the certificate, verify the prime divisors of $l-1$ recursively and divide out their full powers. An indicated integer $a$ satisfies $a^(l-1)=1 mod l$ and $gcdop(a^((l-1)/r)-1,l)=1$ for each such prime divisor $r$. Thus $a$ has order $l-1$ modulo every prime factor of $l$. This proves primality with base case two. The norm itself follows by the field norm recurrence.

The order of $p$ modulo 1,024 is 16. Thus $f R$ is a prime ideal by Appendix R, since its index is the size of a residue field above $p$. It has 32 conjugates including itself. Indeed the factors above $p$ correspond to the distinct Frobenius orbits of primitive 1,024th roots. The odd-power automorphisms permute these orbits transitively. Now $q!=p$ and $nm(m)<=24^256<N$ for a nonzero frequency with squared norm at most 22. Thus $J=1$ for these frequencies.

Put $r_i=abs(f(z_i))^2$. Direct substitution gives
$ norm(f)_2^2=5599, quad min_i r_i>5000, quad 1/d sum_i (q/r_i)^2 < 2.20^2. $
For these comparisons use the 16 conjugate pairs in degree 32, repeating each 16 times. For the roots and exponentials use the outward intervals of Appendix N, implemented in #raw("gaussian_pair.py"). Thus $H_f<1.001$ by the first theta estimate, and $L_f (m)<=2.20 norm(m)_2$ by Cauchy–Schwarz. The right side of Theorem 33 is at most
$ 4 p^8 P(0)^512 dot 1.001 exp(2 pi dot 2.20 sqrt(22)) < 2^(-20)/3. $

#pagebreak()
*How much conditioning costs.* Invertibility holds. Failure of the resultant test places $g$ in one of the 32 conjugates above $p$. Its probability is at most
$ 2 dot 32 T(0)^512 dot 1.001 <2^(-1700) $
by the same lattice sum, since $T(j)<=T(0)exp(-alpha j^2)$ and conjugation preserves coefficient lengths. Shortness fails with probability below $(3/5)2^(-20)$ by the exact recurrence of Appendix L for one polynomial, summing odd squared norms up to 11,223 and subtracting the resulting probability from one.

#heading(level:2,numbering:none)[A tilt for the orthogonal test]
Let $a_i=r_i/(512v)$, $x_i=abs(g(z_i))^2/(512v)$ and $beta=72107278641426 dot 512 v/(2^32 q^2)$. Failure of the orthogonal test is
$ sum_i 1/(a_i+x_i)>=d beta. $
Take $t=1$. We first bound its mass under the density samples $cal(G)$ of Appendix R.

For a single block let
$ H(a)=integral_0^infinity exp(t/(a+x)-x) dif x. $
There is a finite positive measure $nu_a$ on $[0,infinity)$ with
$ exp(t/(a+x))=integral exp(-s x) dif nu_a (s), $
of mass $exp(t/a)$ and first moment $exp(t/a)t/a^2$. Indeed expand the exponential. The constant gives a unit atom at zero. For term $l>=1$ take density
$ frac(t^l s^(l-1) exp(-a s),l!(l-1)!). $
Both moments follow by the gamma integral.

#pagebreak()
Integrate the product of these mixtures against the sampled density. With $V_i=1+s_i$, Poisson summation gives the volume factor $product_i V_i^(-1)$, times a dual sum with weights $2 pi^2 v/V_i$. There is no parity translate here. The origin integrates to $product_i H(a_i)$ by the definition of $H$ and the Laplace transform. By Theorem 29 the nonzero contribution, including the volume factor, is bounded at the specified scales by
$ 2^(-360) product_i V_i^(1/32). $
All terms in these expressions are nonnegative, so the integrals and series may be interchanged. By Jensen for the normalised $nu_(a_i)$, the integral of one such power is at most
$ exp(t/a_i)(1+t/a_i^2)^(1/32). $
Since $1+t/a_i^2<=5$, Markov and the transfer in Theorem 30 bound the orthogonal failure probability under the table by
$ 2^(-30)+4 exp(-t d beta)
(product_i H(a_i)+2^(-360) 5^8 exp(sum_i t/a_i)) <2^(-29). $
For each $a_i$ use its lower endpoint. Bound $H$ by the trapezoidal sum on $[0,16]$ with step $1/32$, plus the integrand at 16. The integrand is convex by differentiation and the last value bounds the entire exponential tail. These are finite rational comparisons by Appendix N.

Write $e_0=2^(-1700)+(3/5)2^(-20)+2^(-29)$. Then $pr[E]>=1-e_0$. The integrand in Theorem 33 agrees with the desired one on $E$ and has magnitude at most one elsewhere. Add the exceptional mass to the unconditioned bound and divide by $pr[E]$, giving $(2^(-20)/3+e_0)/(1-e_0)<2^(-20)$. Finally there are at most $2^2210$ admissible partners by Appendix Q, whereas $A$ has $N-1>2^3186$ units. Apply its support test with these counts. $square$

*One partner.* Read 512 bytes from SHAKE256 on the ASCII string #raw("lambe-bias-2/0"). Give coefficient $j$ magnitude four for $0<=j<221$ and five thereafter. Give it negative sign for an odd byte at position $j$. The exact integer check of Proposition 13 gives largest output magnitude 109. This describes fixed public test data. No randomness of the hash is needed.

#pagebreak()

#heading(numbering:none)[Appendix V · A range bound for independent rounding]
How precise must a distributional argument be? Keep the two sampled polynomials and their orthogonal correction. Change only the quotient $c$ to a point $U$ drawn independently from the half-open unit cube. We give a bound at the actual threshold and express the missing input as a *single signed expectation*. This separates the probability calculation from the arithmetic of the inverse. It makes no independence assertion about the actual completion.

Let $E$ be $S inter O$ with the coefficient cap 17 on both inputs, and write $cal(D)$ for the unnormalised lattice measure of Appendix O. Write $I$ for invertibility, $C$ for coprime resultants and $rho$ for the §2 probability that all four tests $I,S,O,C$ pass and some *actual* canonical coefficient has magnitude at least 128. This is the event counted on complete rows by #raw("range_check") in Appendix M. Put
$ Z(c)=[X^0](c f)+eta, quad eta=-q [X^0](g^* / D). $
On $C$ this is $F_0$ for the actual quotient. Define
$ epsilon=integral_(E inter C) (bold(1)_(Z(c)>=128)-pr_U [Z(U)>=128]) dif cal(D). $

#claim("Theorem 35 · The one-sided comparison")[We have
$ integral_E pr_U [Z(U)>=128] dif cal(D)<0.000000546, quad
rho<0.001577+2764.8 epsilon, $
so $epsilon<=2^(-18)$ would suffice for $p_g>0.06$ and $p_b<0.02$. With $epsilon<=2^(-17)$ we would have $1/16<p_g<1/8$, excluding bounded always-output fair-bit sampling of either law by Appendix H. The stated hypotheses on $epsilon$ remain open. Theorem 57 proves the conclusion about $p_g$ directly.]

*Reduction.* Compare to the density samples at cutoff $27/20$ using the proof of Proposition 16 with the variance and measure of Appendix O. With $k=29$ the positive-part loss is at most
$ frac(k^k,(k+1)^(k+1)(27/20)^k)
(sum_(j=-17)^17 T(j)(T(j)/D_j)^k)^1024 < 0.000067. $
This is charged once, before taking a union. Use the §2 table for $T$ and lower density endpoints as in Appendix O. Drop $I$, retaining $E inter C$.

*Symmetries.* Opposite rotations by $X^a,X^(-a)$ preserve this event and $c$, sending $(F,G)$ to $(X^a F,X^(-a)G)$. The change $(f,g) mapsto (g,-f)$ sends $(F,G)$ to $(G,-F)$ and also preserves $c$. Both operations preserve the measure $cal(D)$ and each of $E,C$. They keep the quotient itself fixed, so uniqueness also covers half ties. Thus there is a common one-sided mass for all 2,048 signed positions. The union bound costs $2048 dot 27/20=2764.8$ times this mass on $E inter C$.

This mass is $epsilon$ plus the cube term restricted to $E inter C$. Drop $C$ on the nonnegative cube term only. This proves the second bound from the first, with the stated outward rounding. Using the joint probability interval of Theorem 43 gives
$ p_g>0.08675-rho, quad p_b<0.000647+rho. $
With an independent cube in place of $c$, the joint §2 probability of $S inter O$ and *any* modified coordinate having magnitude at least 128 is below $0.001577$. Use the same symmetries and the first bound, omitting $C,I$. The cutoff is 128 even for continuous variables because the integer event starts there.

#heading(level:2,numbering:none)[A tilted sum of uniforms]
Write $A=norm(f)_2^2$, $B=norm(g)_2^2$, $t=0.165$, $b=t^2/24$, $k=233/1000$ and $r=11$. At fixed $f,g$ the random part of $Z(U)$ is a sum of independent centred uniforms of widths $a_j=abs(f_j)$. Each factor in the moment generating function at $t$ is $sinh z/z$ for $z=a_j t/2$, interpreted at zero by continuity. This is at most $exp(z^2/6)$ by the series, so the product is at most $exp(b A)$.

#pagebreak()
Tilt this sum by $exp(t x)$, normalising by its expectation. For the angular frequency $y$ put $u=a_j y/2$. A single tilted variable has squared characteristic modulus
$ frac(z^2,z^2+u^2) (1+frac(sin^2 u,sinh^2 z)) <= frac(1,1+k u^2). $
Indeed $(1+u^2/3)(sin u/u)^2<=1$. For $0<u<pi$ integrate $(ln(sin u/u))'<=-u/3$. The equivalent inequality follows by differentiating $sin u-u cos u-(u^2/3) sin u$, whose derivative is $(u/3)(sin u-u cos u)>=0$. Use symmetry and the trivial bound beyond $pi$. Also $k z^2+(z/sinh z)^2<=1$. Substitute $w=z^2$ and use
$ (1-k w)(1+w/3+2 w^2/45+w^3/315)>=1 $
through $w=(17t/2)^2$. After subtracting one and dividing by $w$ the expression decreases and the last value is positive. The second factor is a lower bound on $(sinh z/z)^2$. These estimates give the displayed characteristic bound on multiplication.

Concavity of $ln(1+s)$ and $a_j<=17$ now bound the modulus of the full transform by
$ (1+k dot 17^2 y^2/4)^(-A/(2 dot 17^2)). $

If $A>=2 dot 17^2 r$, Fourier inversion bounds the tilted density by
$ frac(binom(2r-2,r-1),17 sqrt(k) 4^(r-1)). $
Indeed integrate the majorant at exponent $-r$, dividing by $2 pi$, and substitute a tangent, or integrate the resulting powers of cosine by parts. Reversing the tilt on the tail then gives
$ pr_U [Z(U)>=128] <= exp(b A+t(eta-128)) W(A), $
where $W(A)$ is this density bound divided by $t$ if the threshold for $A$ holds and one otherwise. The density estimate integrates $exp(-t x)$ from the tail endpoint, which is valid even for a negative endpoint.

#heading(level:2,numbering:none)[Two expectations]
For the first use $p=0.11061>cal(D)(E)$ from Appendix O and write $W_0$ for the constant value of $W$ on the upper branch. Shortness gives $2(A-8411)<=A-B$. Symmetry in $f,g$ turns the integral of $exp(b(A-B))$ on $E$ into the integral of $cosh(b(A-B))$. By Cauchy–Schwarz and the double angle identity,
$ integral_E W(A)^2 exp(2b(A-8411)) dif cal(D) $
$ <= W_0^2 sqrt(p/2 (1+2^(-298)+M)) +p exp(2b(2 dot 17^2 r-8411)) =: L, $
$ M=(1+2^(-298))(1-(4 v b)^2)^(-256). $
Here the unweighted mass is at most $1+2^(-298)$ and $M$ bounds the integral of $exp(2b(A-B))$ on the full lattice. Indeed each polynomial has Gaussian scale parameter $1 plus.minus 4 v b$ after tilting, with the same parity condition. In the Poisson formula for twice the odd mass, the origin gives the corresponding volume factor. The relative error is below $2^(-300)$ by Theorem 29 with index two and $w>=290$. Multiply the two bounds. The unweighted case uses the same argument with $b=0$.

#pagebreak()
For the second expectation we truncate the orthogonal correction. Use the following notation for conjugate pairs,
$ u_i=frac(f(z_i),sqrt(512v)), quad v_i=frac(g(z_i),sqrt(512v)), quad x_i=abs(u_i)^2+abs(v_i)^2. $
The letter $v$ without an index denotes the variance from Appendix O.

#heading(level:2,numbering:none)[A bounded integral for the shift]
Let $d=256$, $T=768$, $a=q/(26 d sqrt(512 v))$. Put
$ Y=-a sum_i (op("Re") v_i) integral_0^T exp(-s x_i) dif s. $
On $E$,
$ abs(eta-26Y)<0.01, quad abs(Y)<5. $
In fact $sum_i x_i<513$ and $sum_i 1/x_i<240$. Every $x_i>1/114$ because $114+255^2/513>240$ by Cauchy–Schwarz on the remaining indices. At most one can be below $1/60$, since $120+254^2/513>240$. The tail in the integral therefore costs at most
$ 26a (11 exp(-T/114)+255 dot 8 exp(-T/60)) <0.01 $
using $abs(v_i)<=sqrt(x_i)$. For the second assertion note that the truncated shift multiplies the two orthogonal terms in the formula for $F,G$ by $1-exp(-T x_i)$ at each root. Their original total squared norm is below 16,789. This bounds their new total also, and $16789<130^2$. By opposite rotations and interchange, the 1,024 squared coordinates have equal integrals on $E$. Hence
$ integral_E Y^2 dif cal(D) <= p frac(16789,1024 dot 26^2). $

For $1<=j<=10$ let
$ R_1=1, quad R_2=7, quad R_j=(1/2+1/(j-2))384^(j-2) " for " j>=3. $
Define
$ D_j'=(2j)! [w^j](1+sum_(l=1)^10 frac(a^(2l) R_l w^l,4^l l! (l+1)!))^d +2^(-115). $
We claim $integral Y^(2j) dif cal(D)<=D_j'$ on the full lattice. First take the continuous Gaussian integral. The $d$ blocks are independent. Within each, $x$ has density $x exp(-x)$, and the real coordinate of the second component divided by $sqrt(x)$ has the distribution of a coordinate on the unit three-sphere. Odd moments vanish. Its $2l$th moment is $(2l)!/(4^l l!(l+1)!)$ by the ball-slice calculation in Appendix R, or by dividing the corresponding Gaussian moment by $(l+1)!$.

The remaining radial moment is at most $R_l$. Indeed it is
$ integral_0^infinity x^(1-l) exp(-x) (1-exp(-T x))^(2l) dif x. $
For $l=1$ drop the power. Otherwise split at $1/384$, using $(1-exp(-u))^2<=u/2$ by Cauchy–Schwarz on the integral of $exp(-y)$ from zero to $u$. Below the split use $(384x)^l$, giving at most $384^(l-2)/2$. Above it use one and drop the exponential for $l>2$. At $l=2$ the remaining bound is $ln 384+exp(-1)<6.5$ by splitting again at one. This proves the coefficient estimate before adding the error.

#pagebreak()
#heading(level:2,numbering:none)[Why the moment estimate holds on the lattice]
Expand the power $m=2j<=20$ as ordered choices of $m$ blocks before performing the integrals on $[0,T]$. Suppose block $i$ is chosen $m_i$ times and put $V_i=1+sum s$ over its $m_i$ parameters. In real coordinates its integrand is a Gaussian of rate $V_i$ times a power $m_i$ of one real coordinate. Use the normalisation $pi^(-2)$ of the original four-dimensional block. At dual frequency $xi$ in these coordinates let $y=pi^2 norm(xi)^2/V_i$. The modulus of the transformed block is at most
$ V_i^(-2-m_i/2) 6^(m_i) exp(-y/2) $
for $m_i>0$, and exactly $exp(-y)$ when $m_i=0$.

To verify this, insert a real linear term in that coordinate, transform by completing the square and differentiate in its coefficient at zero. Apart from $V_i^(-2-m_i/2) exp(-y)$ the result is a moment of a real Gaussian of density $exp(-z^2)/sqrt(pi)$ translated by an imaginary constant of magnitude at most $sqrt(y)$. Its $L^(m_i)$ norm before translation is at most $sqrt(10)$ using its twentieth moment. The triangle inequality and
$ (sqrt(10)+sqrt(y)) exp(-y/(2m_i))<=sqrt(10)+sqrt(20/"e")<6 $
give the result. All these Gaussian transforms are of polynomials times Schwartz functions with rates in a compact positive interval.

Poisson summation on the product of the two odd cosets, including the factor four, has the continuous integral at the origin. The two dual sums use Theorem 29 separately. The squared norm conversion in Appendix Q gives weights $2pi^2 v$ at untouched blocks and $2pi^2 v/(2V_i)$ at the others. Indeed changing from coefficient space to each complex coordinate scales an orthogonal pair by $1/sqrt(2v)$, and the dual frequency by $sqrt(2v)$. For $s=33/32$ each nonzero sum of the exponential envelopes is at most
$ A_*=2^(-360) 2^s product_(m_i>0)(2V_i)^s <1. $
Use index two, $2pi^2 v>324$, and $product_(m_i>0)(2V_i)<2^(11m)$ since $1+m_i T<1024^(m_i)$.

The total nonzero sum costs at most $2A_*+A_*^2<=3A_*$. The factors $V_i^s$ cancel against $V_i^(-2)$ with room to spare. By geometric mean,
$ V_i^(-m_i/2) <= product_(s' " in block " i) (1+s')^(-1/2). $
Each integral thus costs at most $2 sqrt(T)$. Accounting for $d^m$ ordered choices and $2^s<2.1$, the error on the entire moment is at most
$ 3 dot 2^(-360+s)(6 a d dot 2.1 dot 2 sqrt(T))^m < 2^(-115), $
since the base is below $2^12$. This proves the claim even on the odd lattice.

#heading(level:2,numbering:none)[Assembling the bound]
Use $M_0=p$, $M_1=p dot 16789/(1024 dot 26^2)$, $M_j=D_j'$ for $2<=j<=10$, with $M_j$ decreased to $min(M_j,sqrt(M_1 D_(2j-1)'))$ for $2<=j<=5$ by Cauchy–Schwarz on $E$. Symmetry under $g mapsto -g$ replaces the exponential of $26t Y$ by its hyperbolic cosine, since all other factors are invariant. By the double angle identity, the integral on $E$ of $cosh(26t Y)^2$ is at most
$ K=p+sum_(j=1)^9 frac((52t)^(2j) M_j,2 (2j)!) +frac(M_10 (exp(260t)+1),4 dot 5^20). $
In the last term use $abs(Y)<5$ on powers from 20 upwards. The requested one-sided estimate follows by Cauchy–Schwarz as $exp(8411b-127.99t) sqrt(L K)$. The rational comparisons use the intervals in Appendix N and upper roots on the $2^(-80)$ grid. See #raw("experiments/cube_comparison.py"). $square$

#pagebreak()
#heading(numbering:none)[Appendix W · Sharper bounds for the stopped experiment]
Can the analysis charge a malicious observer less while keeping all the windows, counters and messages unchanged? We give four refinements. We use the collision probability of a half mask, charge spectral extremes only when a grant is spent, accumulate the residue errors by a second moment and average the costs of both lifts under early predicates. Only the last of these requires changing the reference experiment for an auxiliary estimate.

#claim("Theorem 36 · A joint estimate without wider masks")[For the experiments and simulators of Theorems 3 and 18, over the entire enrolment, the distinguishing loss in the arithmetic hybrid is below $2^(-140.10)$ for any §6 solver in T2 and below $2^(-140.47)$ with Appendix A's solver, including recovery. For honest discard with that solver both relative errors in Theorem 10 are below $2^(-148.57)$ and the variation below $2^(-150.57)$. Recovery still gives equality. No rate estimate enters these conclusions.]

#heading(level:2,numbering:none)[A lattice collision estimate]
Write $W=2^104$, $h(t)=(1-abs(t)/W)_+$ and $H(x)=product_i h(x_i)$. Let $B$ be multiplication by $D$ and $Lambda=B ZZ^n$. For the quotient law $p$ of one uniform half, counting the differences of two independent draws gives
$ V sum p^2 -1=frac(V,W^n) sum_(lambda in Lambda) H(lambda)-1. $
This is the mean squared relative error that controls the convolution in §4. For a shift of the half box the collision probability is unchanged.

Take $u$ uniform on $B[-1/2,1/2)^n$. Its mean vanishes. Put $r=6083256/2$, $sigma=54221$. Section 4 gives $abs(u_i)<=r$. In §5 the average of $D_z$ is at most 16,822 and the maximum is below $2^21$ on the inputs in question. Thus
$ bb(E) u_i^2=norm(D)_2^2/12<=16822 dot 2^21/12<=sigma^2. $
Tiling gives $V sum_lambda bb(E) H(lambda+u)=W^n$. Relative to this integral, the excess in the lattice sum comes from the peak of each tent and the products of at least two increments.

To see this, write $h_i=h(lambda_i)$, $h'_i=h(lambda_i+u_i)$, $Delta_i=h'_i-h_i$. Telescope the product from left to right, then telescope the preceding factors of each term again. This gives
$ H(lambda+u)-H(lambda)=sum_i Delta_i product_(l!=i) h_l
+sum_(j<i) Delta_i Delta_j product_(l<j) h'_l product_(l>j,l!=i) h_l. $

Outside $abs(lambda_i)<=r$, convexity of $h$ on either half-line gives $bb(E) Delta_i>=0$. Inside this interval, Lipschitz continuity gives $bb(E) Delta_i>=-sigma/W$. In a double increment use
$ abs(Delta_i)<=abs(u_i)/W dot bold(1)_(abs(lambda_i)<=W+r). $
The shifts need not be independent. At fixed $u$ sum the remaining factors over the lattice before averaging. For nonnegative factors $K_i$ the tiling gives
$ V sum_lambda product_i K_(i)(lambda_i) <= product_i integral_RR sup_(abs(x-t)<=r) K_(i)(x) dif t. $
For a tent or its translate the integral on the right is $W+2r$. For the narrow and broad indicators it is $4r$ and $2W+4r$. Since $bb(E) abs(u_i u_j)<=sigma^2$, putting $a=1+2r/W$ gives the following upper bound on the collision excess,
$ frac(4n r sigma a^(n-1)+4 binom(n,2) sigma^2 a^n,W^2)<2^(-157). $
Throughout this appendix put $e_r=2^(-157)$ and $e_s=2^(-148)$ for the two exact residue bounds.

#heading(level:2,numbering:none)[Rounding after a selected grant]
On a given good pair keep $M=max_z D_z$ in the last floor estimate of §5. The ring coupling cost per observation is bounded by the affine function
$ d(M)=2n(n(2^(-308)+M 2^(-187))(1+2^(-43))+2^(-187)). $
Even if observation of earlier messages influences the choice of grants, the sum of $M$ over good grants has expectation at most $16 dot 170000$.

Indeed an unconditioned signed coefficient $X$ has $bb(E) X^(2j)<=(2j-1)!! 17^j$. For $1<=j<=8$ sum the 18 table terms with their multiplicities, comparing to $(2j)!17^j/(2^j j!)$. Each further step costs at most $17^2<=(2j+1)17$ from moment $2j$ to moment $2j+2$. Odd moments vanish. Thus $bb(E) exp(x X)<=exp(17x^2/2)$ for real $x$. At a complex root the real and imaginary evaluation rows are orthogonal with squared length 256 by summing the powers of the squared root. Before parity conditioning the four real coordinates of the two evaluations therefore have all linear exponential moments bounded by those of independent normal variables of variance $256 dot 17$.


Apply this estimate with the linear coefficients equal to $sqrt(2t)$ times independent standard normals and integrate. The normal exponential moment gives $exp(t D_z)$ on the left. Conditioning on the two parities costs at most four, so
$ bb(E) exp(t M) <= 256 dot 4 (1-512 dot 17t)^(-2)=409600, quad t=19/(20 dot 512 dot 17). $
This uses the 256 conjugate pairs. Pad the selected list to 16 entries by zeros. Its sum of exponentials is bounded by 16 plus that of the entire list of 4,176 presampled proposals. By concavity of the logarithm the expected sum of the selected entries is at most
$ 16/t ln(1+4176/16 dot 409600)<16 dot 170000, $
where the last comparison needs just the lower exponential series through degree 80. No independence of the selection indicators is used.

#heading(level:2,numbering:none)[Scalar displacement]
The twelve upward-rounded steps of §7 in fact give residual at most
$ zeta=(1+2^(-60))2^(-3819). $
Use $a+b'<=16822^256$ by bounding each norm by its squared length to the power 256, then adding. Also $a+b'<=D_s$. Before the 192-bit floor the sum of absolute errors on the two rows is at most
$ zeta (a+b')/D_s (2^3600+abs(w_2)). $
The sum of the two centred half draws has mean absolute value $(H_s^2+2)/(3 H_s)$. Indeed its translate by one is the difference of uniforms, with masses $(H_s-abs(j))/H_s^2$ at $abs(j)<H_s$. The shift adds the central mass to the mean absolute value by symmetry. Using $H_s>=2^75$ and $H_s/D_s<=2^74$ gives the coupling cost and the worst displacement per coordinate, respectively,
$ d_* = zeta (2^3600+2^74 dot 16822^256 (1+2^(-149))/3)+4 dot 2^(-192), $
$ a_* = zeta (2^3600+2^74 dot 16822^256)+2^(-192). $
The first includes the grid term for each of the two thresholds as well as both floors. It is used only before releasing any part of an observation.

#heading(level:2,numbering:none)[Likelihood on a stopped history]
Use the semantic private state of §8. Compare the actual service to $J'$ with exact rounding, then to $U'$ with uniform censored masks, both retaining the actual lifts. Finally compare with $U$ of §8. All changes are on good proposals. Charge a complete buffer, including its thresholds, before any part is released.

In $J'$ and $U'$ the mean number of scalar draws per reached good grant is at most seven since the keep probability is at least $31/32-e_s$. For the ring let $R=24$ for general discard and $R=3$ with the exact solver in either protocol. The latter is valid because a disjoint pair has success probability at least
$ (31/32)^2 (3/4)(1-0.015)-2e_r>2/3 $
by Appendix B and comparison of the two draws. These bounds hold for each good proposal fixed at reservation. Interruptions only shorten the presampled searches. Consequently the first comparison, by the stopping lemma with reference $J'$, costs at most
$ 16(R d(170000)+7 d_*). $

For the second comparison take reference $U'$ and form the likelihood ratio of $J'$ on extended histories. A single factor $1+Delta$ at a reached mask has conditional mean one. Write $pi_i$ for the uniform keep probability and $b_i=32,31$ for ring and scalar, respectively. At fixed thresholds §4 gives $abs(Delta)<=e_i$ on keeps and $abs(Delta)<=pi_i e_i/(1-pi_i)<=b_i e_i$ on rejection. Thus
$ bb(E) Delta^2 <= (pi_i +pi_i^2/(1-pi_i))e_i^2<=b_i e_i^2. $
Every other transition has ratio one. The product $L$ at every prefix is at most
$ L_* =1+2^(-128), $
since the sum of all possible upper excesses is at most $16(97+29)32 e_s$ and the corresponding product is at most the reciprocal of one minus that sum. This uses the larger caps of Appendix K.

The conditional increment in the second moment is $L^2 bb(E) Delta^2$ with the product taken before the draw. Summing it with the reference reach probabilities bounds $bb(E) (L_"end"-1)^2$. By Cauchy–Schwarz the variation is therefore at most
$ frac(L_*,2) sqrt(16(R dot 32 e_r^2+7 dot 31 e_s^2)). $
The ratio is on histories including the hidden proposals, the observations in their buffers and classical observer outcomes. The conditional quantum state given such a history is common. This follows inductively since each observer operation acts on identical inputs there. Thus classical variation also bounds the final measurement advantage. One may truncate the history first as in §8.


#heading(level:2,numbering:none)[The last vector may be selected]
It remains to compare $U'$ with $U$. Use the stopping lemma under $U$ and charge intervals as in §8. The following argument bounds the *expected charges* only. The simulated execution keeps every bad proposal genuine.

Call a pair early if it satisfies invertibility, shortness and the orthogonal test. Include in the following counts only attempts with sufficient blinders. Before the first lift, conditional on an early pair, its law is the proposal restricted to these three tests. Neither the blinder pattern nor the choice to enter the first buffer depends on the pair. At most 80 such buffers can be entered since each leads to a grant or consumes one terminal event. All costs are nonnegative, so the first lift can be charged on this larger set.

Write $alpha_f^2,alpha_g^2$ for the mean squared lengths conditional on the three tests. Their sum is at most 16,822. Each vector has mean zero and scalar covariance. In fact the tests and weights are invariant under opposite shifts $(X f,X^(-1)g)$, so the covariance commutes with the signed shift. The signed shift has characteristic polynomial $X^512+1$ since 1 is cyclic and $X^512=-1$. Hence the distinct eigenlines are indexed by the *odd* residues modulo 1,024. Odd-power substitutions preserve the tests and weights and permute these lines transitively, since the indices form the unit group. Thus all eigenvalues are equal. This argument deliberately precedes the canonical range predicate. A signed permutation can send a negative half tie to an excluded endpoint.

For the integer evaluation row $a_j$ of §3 define
$ c_j^2=norm(a_j)_2^2/(n q^2), quad c^2=1/n sum_j c_j^2. $
Then $bb(E) s_j^2=q^2 c_j^2 alpha_f^2$ and $bb(E) t_j^2=q^2 c_j^2 alpha_g^2$. The first quotient has mean absolute value $abs(s_j-1)/2$ for fixed input by Appendix B. By Cauchy–Schwarz the expected first charge over all sessions is at most
$ 80 n (q c alpha_f +1) 2^(-176). $

Charge a possible last lift at the grant on each good proposal, whether or not the last lift is reached. Its charge for a fixed pair and first residues $Y$ is the sum over roots of
$ abs(floor(b_j r_j t_j/q))2^(-188), quad b_j=[Y_j^(-1)]_q, quad r_j=[Y_j/s_j]_q, $
where brackets use least representatives. The entire sum of such charges on any path is at most $16 n q L_0 2^(-188)$ with $L_0$ from §8.

To estimate this bounded nonnegative functional of $U$, consider an auxiliary service that also uses standard first lifts on early pairs that are bad. At entry it can evaluate the later early predicates from presampled inputs. All continuation rules stay the same. The distance from $U$ on the histories needed for this functional is at most $80 n L_0 2^(-175)$ by §8. Thus using the auxiliary expectation costs at most
$ B_0=(80 n L_0 2^(-175))(16 n q L_0 2^(-188)). $
The product occurs because we compare expectations of a bounded *cost*.

In the auxiliary service enlarge the last charge to all early grants. Conditional on the early tests and on $Y$, the current pair still has the same early law on entry to the grant. Indeed the first residues are fresh independent uniforms on the nonzero elements, their standard lifts use independent pads, and the early bits all pass. Even during interleavings no decision to grant can depend further on the pair. This statement conditions on the observer’s history, without fixing the hidden pair or a blinder value. It is used before the first mask of that grant.

Let $H$ be the order-1,024 subgroup modulo $q$, and put
$ m^2=max_(v!=0) frac(sum_(x in v H) [x]_q^2,1024 q^2). $
The opposite-shift symmetry makes $r_j$ uniform on each of its possible cosets conditional on the coset. This uses the order of the evaluation root. At fixed $Y$, Cauchy–Schwarz gives $bb(E) r_j abs(t_j)<=q^2 m c_j alpha_g$ without any independence assumption. Since $abs(floor(x))<=abs(x)+1$, the expected charge of a grant at these residues is at most
$ n (q^2 m alpha_g S(Y)+1)2^(-188), quad S(Y)=1/n sum_j c_j b_j/q. $

At first entry, $S$ has mean at most $c/2$ and standard deviation at most $c/sqrt(12n)$ by independence and uniformity. The scheduler may favour large $S$. Charge the mean on at most 16 grants and the positive part of the centred variable on all 80 first entries. Its expectation there is half the mean absolute deviation, at most half the standard deviation. This argument permits stopping on a prefix of $Y$. Hence
$ bb(E) sum_"early grants" S <= c(8+40/sqrt(12n))=:s_*. $


#heading(level:2,numbering:none)[Total lift charge and the honest law]
Combine the two averages using the common bound on $alpha_f^2+alpha_g^2$. The two lifts together cost at most
$ B_0 + n (80 dot 2^(-176) +16 dot 2^(-188))
+ n sqrt(16822) sqrt((80q c 2^(-176))^2+(q^2 m s_* 2^(-188))^2). $
For reproduction take $z=11^12 mod q$. Enumerate the rows as least residues of the first 512 powers starting at power zero of each $z^(2j+1)$, $0<=j<512$. Enumerate $H$ by powers zero through 1,023 of $z$ and the 12 cosets by multiplying by powers zero through eleven of 11. Check distinctness in the field, then sum the integer squares to get
$ c^2=4216001/12583936, quad m^2=1070033/3145984. $

#tab((50%,25%,25%),
 [Logarithm of upper charge],[$R=24$],[$R=3$],
 [Rounding],[−141.9520],[−144.4529],
 [Residue law on stopped histories],[−143.1192],[−143.1192],
 [First and last vectors],[−140.8382],[−140.8382],
 [*Total*],[*−140.1002*],[*−140.4738*])
Add the charges before taking logarithms. With $U$ identical to the simulated ideal execution by §8 and Appendix K, this proves both malicious bounds.

*Honest discard.* It pays to compare the failure events. Set $v_r=e_r+2 d(2^21)$, $v_s=e_s+4(a_*+2^(-192))$ and $u_i=v_i/(1-v_i)$. These are the integrated kept-point errors of §11 with the refined constants. Write $o(t)=t/(1-t)$.

Before ring failure there are at most 15 keeps if nine rejections occur, or 16 keeps with at most eight rejections otherwise. The sum of the relative errors on the path is at most $303 u_r$. In the scalar stage, precompute 12 raw keep decisions, even if the cap ends the procedure earlier. The corresponding sum is at most $372 u_s$. In a sequence of independent observations the values at keeps are independent of the keep pattern, with the conditional kept law. The ratio to a uniform kept point is between $(1-u_s)/(1+u_s)$ and its reciprocal. For six values both ratios are therefore at most $(1-u_s)^(-12)$.

For each good pair all fresh stages are independent when presampled. The difference in probabilities of joint success is at most the sum of the separate absolute differences, by telescoping the product of three probabilities in $[0,1]$. Use §11 on failure paths, taking the uniform upper bounds on ring failure and scalar gcd failure from Appendix A. The result is
$ abs(p(k)-p_0)<=h_*:=0.000020 dot o(303 u_r)
+T(12,7,1/32)o(372 u_s) +0.018 ((1-u_s)^(-12)-1). $
Insert $h_*$ for $g_0$ in the last two inequalities of Appendix E to obtain the relative and variation claims. Recovery uses Theorem 18 unchanged. $square$


#heading(level:2,numbering:none)[How many conversions does an adversary reach?]
We can now refine the estimates in two other models. This part uses Appendix O’s analytic bound *before* the range test. It requires no hypothesis on delivery probability.

#claim("Proposition 37 · Expected work under attack")[In Appendix C with the exact solver, including the variant of Appendix K, the expected numbers of starts and counted calls per enrolment are below 1,182 and 5,747,202, respectively. In Theorem 12 with interval pads the total loss, including Theorem 36 and authentication, is below $2^(-125.15)$. In Theorem 4 with two charges per counted word and residual at most $2^(-123)$ the total is below $2^(-122.24)$. The last implication assumes that implementation contract.]

*Proof.* Order starts by the first command, independently presampling the rest of each attempt. Count it as a potential early pass if both inputs would satisfy $I,S,O$ and the blinder supply would suffice. This predicate has conditional probability at least
$ beta=0.067739 (1-2^(-218)) $
at entry, by Appendix O and the independent blinder law. Each such start leads to a grant or occupies one of at most 64 final pre-grant attempts, including interrupted or unfinished attempts. Thus the expected number of starts is at most $A=80/beta$. This is an expectation over the stopped execution, without conditioning on termination or excluding adversarial stops. Likewise the expected number of started pairs failing to generate the unit ideal is at most $0.0000154 A$ by Appendix L.

There are at most 80 reciprocal computations. Per start charge 512 conversions for $f$, a mean of $2048/3$ for blinders, 513 for $g$ and the norm bit only if $I$ holds, and 929 for the trace only if $S$ holds. These probability bounds are at entry to the attempt, even if the scheduler chooses to stop after learning a bit. Use Proposition 20 for the two marginal probabilities.


For a generating pair, even with a failed range or resultant test, the consecutive-pair argument applies. In the finite calculation subtract another $2d(2^21)$ from its success lower bound, still above $2/3$. If the pair fails to generate, charge 24 draws in discard and none in recovery. Appendix K's arbitrary-gcd calculation bounds the scalar keep probability below by $31/32-2^(-262)-epsilon_s-d_s$, enough for seven draws in expectation. For both stages the estimates apply at grant entry, using independent future masks. Recovery uses Proposition 19 for the other private operations.

Combining these estimates, let
$ C_1=80 dot 32768+16(2048+17960+1025+2877+3 dot 2561+7 dot 627)+D, $
where $D=0.0000154 A dot 21 dot 2561$ in discard and $D=16 dot 120.01$ with recovery. Valid bounds for all counted words and for the subset using interval pads are respectively
$ C_2=C_1+A (512+2048/3+513 dot 0.959203 +929 dot 0.506845), $
$ C_3=C_1+A (0.959203+929 dot 0.506845). $
The second count starts the table and blinders in Boolean form, using only matching-bit conversions to return them to arithmetic. Those words were charged conservatively in §10. This estimate concerns the statistical losses. It does not reduce the deterministic provisioning ceilings of Appendices C and K.

Apply Theorem 4 with $C_2$. In Appendix G charge the interval replacements using $C_3$, by telescoping from the simulated prefixes. The semantic computation under those prefixes is the actual arithmetic service, with independent auxiliary coins, and may be stopped at any opening. Thus the estimates above already allow all such stops. As in Appendix G, one can stop the comparison at the first accepted error and charge its probability separately. Add $64 dot 2^(-256)$ and the exact-solver cost of Theorem 36. This proves the stated bounds. $square$

#heading(level:2,numbering:none)[A pad made from short uniform words]
The full-pad option in Appendix G needs the bits of a random residue modulo $P$. The interval option uses power-of-two words, but a shift can delete an endpoint. We give a third option. Its high part is a sum of three short arithmetic words. The Boolean circuit needs only the low part. The tradeoff is additional randomness in preprocessing. All options use the same T2 instructions above the conversion layer.


#claim("Proposition 38 · Online simulation with a sum in the high word")[In the model of Appendix G, use the strict profile with Appendix A's solver, with or without recovery. Replace the interval pad by the following construction from the same ideal primitives. The additional loss above the arithmetic hybrid is below $2^(-143.28)$, including the first accepted error. The total distinguishing advantage is below $2^(-140.28)$.]

*Width.* Every integer requiring a bounded conversion fits $abs(x)<2^298$. Two §9 estimates need tightening. First, §5 gives
$ sp(E Y)<=(1+2^(-154)) 2^187 n 2^104 sqrt(2/35.1)<2^298. $
Second, at the 27 carries of §6, Parseval gives
$ norm(V)_1<=sqrt(n) norm(V)_2<=sqrt(n) norm(c)_2 sp(B_3)<768 dot 2^153. $
Hence each product with a lifted digit polynomial has coefficients below $768 dot 2^153 B$ in magnitude. After doubling, adding the signed digit of $H$ and the old carry, the bound is $2 dot 768 dot 2^153 B+B+2^173<2^292$. This preserves the same induction. The small-divisor products in Appendix K fit 298 bits by construction. Other digit convolutions, comparison inputs, Newton products and single-field splits use the bounds already proved. The exceptional circuits in Appendix K decompose only bounded digits or coefficients, returning individual bits.

*Construction.* Use any proved width $b<=298$ sufficient also for the requested output and shift, for instance 298 throughout. Let $L=2^(b+1)$ and $H=2^155$. Take $r$ uniform below $L$, supplied with its bits. Let $V$ be the sum of three independent uniforms below $H$ formed from fresh arithmetic sharings of bits. Open
$ C=x+2^b+r+L V. $
This is nonnegative and below $3 dot 2^454<P$. Subtract $r$ from the low word modulo $L$ in the Boolean circuit to obtain $x+2^b$. Apply Appendix G to this word. The construction has one checked opening, uses 465 fresh high bits and requires no high-word subtraction. Keep the serial order, share projection, commitments and retirement rule unchanged.

*Observation.* Let $Y=C mod L$. It is uniform. Given $Y$ and $x$, the high word is $V+bold(1)_(Y<x+2^b)$. In the simulator draw $Y$ uniform and use independent $V$ for the high word. The two conditional laws differ by at most a unit translation.


#heading(level:2,numbering:none)[A translation with small Hellinger distance]
For laws $p,q'$ put $D^(2) (p,q')=sum_j (sqrt(p_j)-sqrt(q'_j))^2$. For the law of $V$ write $N_j=H^3 pr[V=j]$, extended by zero. Then
$ (sqrt(N_j)-sqrt(N_(j-1)))^2<=1. $
For $0<=j<H$, the count is $(j+1)(j+2)/2$ by stars and bars. The squared difference of counts equals their sum. For $H<=j<=2H-2$ subtract $3(j-H+1)(j-H+2)/2$ from this formula by inclusion–exclusion. The difference is $3H-2(j+1)$, of magnitude at most $H$. Both counts are at least $H(H+1)/2$ by concavity and symmetry. Thus in either region the squared difference is bounded by the sum, which proves the root inequality by rationalising. Symmetry handles the other edge. Fewer than $3H$ increments can contribute. Hence $D^2$ between the law and its unit translate is below $3/H^2$. Conditioning on the common low word gives this bound for the whole observation.

*Composition.* Yasunaga \[40\], Lemma 1, gives square-root accumulation from a uniform conditional Hellinger bound on a fixed number of coordinates. Our $D$ is $sqrt(2)$ times his distance. We retain the two reach probabilities in that affinity calculation to price an interrupted computation.

Compare the simulated machine of Appendix G with the same machine fed the true internal observations. Stop both on the first accepted error, paying $64 dot 2^(-256)$ separately. Freshness of the masks holds by the projection proof there. The semantic states, auxiliary shares, observations and observer outcomes form classical histories, charging a full observation before a partial release. On each common prefix all transitions apart from these observations have identical conditional laws. On any such history let $P_h,Q_h$ be its two prefix probabilities. The contribution to final squared distance of a node with conditional squared distance $d_h^2$ is
$ sqrt(P_h Q_h) d_h^2 <= (P_h+Q_h)d_h^2/2. $
Indeed each node loses this contribution divided by two from the sum of square-root products on replacing it by its children. Sum to the leaves and use $D^2=2-2 sum_x sqrt(p_x q'_x)$. A zero-mass prefix in one experiment contributes no further loss. Quantum observers obey the same bound by the common conditional state argument above.

Both expected counts obey $C_3<3756292$ since, before stopping, extra observations can affect only the schedule. All future randomness used in the estimates is fresh at the indicated entries. As $tv<=D$ by Cauchy–Schwarz, the additional loss is at most
$ 64 dot 2^(-256)+sqrt(3 C_3) 2^(-155). $
Add Theorem 36. The numerical inequalities of this appendix are checked in #raw("experiments/stopped_bounds.py"). This is a resource-model result. It supplies no protocol for producing the authenticated random bits. $square$


#pagebreak()
#heading(level:2,numbering:none)[How much must a nonwrapping opening reveal?]
We first analyse a fixed sequence of openings. This separates a property of the integer masking problem from the adaptive upper bound for the protocol. There is no corresponding obstruction for a full uniform field pad.

Write $b in {293,298}$, $L=2^(b+1)$, $k=455-b$, $M=2^k$ and $delta=31 dot 2^228-1$, so $P=M L-delta$. The input word is $a=x+2^b in {1,...,L-1}$. Consider an arbitrary nonempty finite list of such widths. Use subscripts for their parameters. A joint pad $R$ has the same law for every input and satisfies
$ 0<=a_i+R_i<P $
as an integer for every possible input, almost surely. The comparison law $Q$ on openings is also fixed independently of the input. Neither law need have independent components. Define
$ cal(L)=2-2 product_i cos(pi/(2M_i)), quad M_* = min_i M_i. $

#claim("Theorem 38a · Cost of a bounded additive pad")[For every such pair of laws,
$ max_a D^2 ("Law"(a+R),Q) >= cal(L). $
There are independent finite samplers for the successive real and simulated words with worst-case squared distance at most $(1+4/M_*)cal(L)$. A simpler construction using three independent arithmetic words for each high part achieves $1.01034 cal(L)$ with no additional checked openings. This minimax comparison concerns squared Hellinger distance on the raw words. It makes no lower-bound claim about total variation, actual wire distributions or the published key.]

*Lower bound.* For one width the possible pad values lie between $-1$ and $P-L$, giving $N=P-L+2$ sites. The extreme inputs are separated by $d=L-2$. Since $2M<delta<L$, we have $(M-2)d<N<(M-1)d$. On vectors indexed by the sites let $T$ average the two translations by $1$ and $L-1$, with zero extension. Then $T^*T$ has diagonal $1/2$ and entries $1/4$ at distance $d$, all others zero.

Split the sites into chains of step $d$. On a chain of length $j$ the vectors $sin(pi s l/(j+1))$ indexed by $l=1,...,j$ for $s=1,...,j$ are eigenvectors with distinct eigenvalues $(1+cos(pi s/(j+1)))/2$, by addition of sines with zero endpoints. The longest chain has length $ceil(N/d)=M-1$. Hence $norm(T)_(2 arrow.r 2)=cos(pi/(2 M))$.

Let $U$ and $V$ be the vectors of square roots of the joint probabilities of $R$ and $Q$. Average the affinity over independent, equiprobable extreme inputs. The result is the inner product of $V$ with $(⨂_i T_i) U$. Both vectors before applying the maps have norm one. The operator norm of the tensor product is the product of the norms, by the tensor eigenbasis of its Gram matrix. Some input therefore has affinity at most the stated product of cosines. This proves the lower bound, including for pads correlated across calls.

#pagebreak()
#heading(level:2,numbering:none)[Centring the comparison between the two carries]
As in Proposition 38 use $R=r+L V$ with an independent uniform $r$ below $L$. The real high word $V$ is supported from 0 to $M-3$. The simulated high word $W$ ranges from 0 to $M-2$. Both complete openings are at most $(M-1)L-1<P$. The low word $Y$ of the opening is uniform in both experiments. Conditional on it one compares either $V$ or $V+1$ with an independent $W$. Squared distance for the pair is the average of the conditional squared distances. The simulator draws a uniform low word independently of the high word.

Use product laws for both upper bounds. For independent calls the affinities multiply. If $z_i=1-cos(pi/(2M_i))$ and each local affinity deficit is at most $c z_i$ with $c>=1$ and $c z_i<=1$, the aggregate deficit is at most
$ 1-product_i (1-c z_i) <= c(1-product_i (1-z_i)). $
Expand both deficits by telescoping in the same order. The factors before the increment $c z_i$ on the left are bounded by the corresponding factors on the right. This proves the fixed-list assertion from either one-coordinate bound.

*The sine profile.* Let $J=M-1$, $theta=pi/J$. Take the positive amplitudes for $V,W$ respectively to be
$ alpha_j=sqrt(2/J) sin((j+1)theta), quad gamma_j=sqrt(2/J) sin((j+1/2)theta) $
on the stated supports, zero elsewhere. These are unit vectors by summing squared sines over one period. At every site in the latter support
$ gamma_j=frac(alpha_j+alpha_(j-1),2cos(theta/2)). $
Thus $gamma$ has inner product $cos(theta/2)$ with either vector in the numerator, since both have norm one. Each distance is at most $pi/(2J)$.

The sine eigenvector itself is classical. In phase estimation Berry and Wiseman \[43\] maximise a neighbouring-amplitude sum. In a different setting Farokhi and Sandberg \[44\] minimise a Fisher information objective on a continuous box and obtain a squared cosine density. Here the mask and the simulated law play different roles. Our comparison uses both carries, the exact field gap $delta$, a direct product over widths and finite fair coins. The next construction also avoids trigonometric sampling entirely.

*Finite coins.* Write $B=4k+16$. It will suffice to round each cumulative probability to within $2 dot 2^(-B)$ on a $B$-bit grid, preserving both endpoints exactly. Every atom on the specified supports is at least $2/J^3$ since $sin(theta/2)>=1/J$. Hence the rounded thresholds are strictly increasing there. Each probability changes by at most $4 dot 2^(-B)$. By rationalising the root difference, either amplitude vector moves in norm by at most
$ sqrt(M^4 (4 dot 2^(-B))^2/2)<1/(1000 M^2). $

#pagebreak()
#heading(level:2,numbering:none)[Evaluating the thresholds with bounded integer work]
After rounding, the distance for one opening is at most $pi/(2J)+1/(500 M^2)$. The square root of the one-coordinate lower bound is
$ 2 sin(pi/(4M)) >= pi/(2M) (1-1/M^2). $
Dividing and squaring gives a ratio at most $1+4/M$ since
$ (M/(M-1)+1/(500 M))^2 < (1+4/M)(1-1/M^2)^2 $
at both widths. Thus the first upper bound requires only the following finite calculation.

Use $h=1$ for the real word and $h=0$ for the simulator. Summing the cosines by differencing sines gives the mass of the first $j$ outcomes as
$ F_h (j)= j/J - frac(sin((2j+h)theta)-sin(h theta),2J sin theta). $
Set the endpoints exactly. At each interior index evaluate the three sines with absolute error below $e=2^(-B-k-16)$, substitute in the quotient without further approximation and round the result down to the grid. Since $2J sin theta>=4$, the error before the last rounding is at most
$ (2e+M e)/(4-2M e)<2^(-B-2). $
Here the numerator in the sine quotient has magnitude at most two. This gives the required grid accuracy.

For completeness put $t=B+k+48$ and $A=2^t$. Use Machin's identity $pi=16 arctan(1/5)-4 arctan(1/239)$, verified by the tangent addition rule and the quadrant. Take $t$ alternating terms of each series, flooring each unsigned term at scale $A$ before applying its sign. The error is at most $20(t+1)/A$ by the alternating tail bound. Form the angle $l pi/J$ for $0<=l<=2J$ by multiplying by $l$, dividing and flooring again. The error is at most $(40(t+1)+1)/A$.

If the angle obtained is $X/A$, it is in $[0,7]$. Sum $t$ alternating terms starting with $y_0=X$ and using
$ y_(j+1)=floor(frac(y_j X^2,A^2 (2j+2)(2j+3))). $
Divide the signed sum by $A$. Each floor error propagates with total absolute multiplier at most $sum_(i>=0) 7^(2i)/(2i)!<1100$, by bounding the subsequent factorial ratios. The Taylor tail is at most $7^(2t+1)/(2t+1)!<1/A$. The error including the angle is below $1200(t+1)/A<e$.

Draw one uniform $B$-bit integer and find the largest prefix whose rounded count does not exceed it. Pad the alphabet to $M$ with zero masses and test one index bit per step from high to low. This takes $k$ steps. All integer lengths are polynomial in $k$. In a Boolean circuit use fixed loops and selectors even at endpoints. The sampler needs no table of size $M$ and assumes no exact real randomness.

#pagebreak()
#heading(level:2,numbering:none)[Three unequal words and one simulated bit]
Let $H=M/4$. Form $V$ as the sum of three independent uniforms on integer intervals starting at zero with respective lengths $H,H,2H$. The simulator uses the law of the same sum *plus* an independent fair bit. These supports meet the required endpoints. Their high parts need only fresh bits of the kind provided by Appendix G. Only the simulator tosses the extra bit. The real high word uses $3k-5$ arithmetic bits and local addition.

Let $A_j$ count the representations of $j$ in the sum. Its denominator is $2H^3$. The simulated law is the equal mixture of this law and its unit translate. By reflection these have equal squared distance to the mixture. Average those two distances. For $a=A_j$, $b=A_(j-1)$, $a+b>0$, the contribution before division by $2H^3$ is
$ (a+b) phi(u), quad u=(a-b)^2/(a+b)^2, quad
phi(u)=1-sqrt((1+sqrt(1-u))/2). $
In fact this follows by expanding the two squared differences with $sqrt((a+b)/2)$. With $v=1-sqrt(1-u)$, the identities $2v=u+v^2$ and $2phi=v/2+phi^2$, together with $phi<=v/2$ and $v<=u$, give
$ u/8 <= phi(u) <= u/8+u^2/4. $

The absolute increments are symmetric about $j=2H-1$, where they vanish. On the left we have
#tab((35%,23%,19%,23%),
 [Indices],[Parameter],[$a-b$],[$a+b$],
 [$0<=j<H$],[$i=j+1$],[$i$],[$i^2$],
 [$H<=j<2H-1$],[$i=2H-1-j$],[$i$],[$2H^2-i^2$])
In the first row $A_j=binom(j+2,2)$. For the second row count the first two uniforms, whose sum is at most $j$ precisely when the last word can be supplied. Reflection excludes $binom(i,2)$ of the $H^2$ pairs. The formulas agree at the junction.

Consequently the leading sum of $(a+b)u$ on this side is
$ H+sum_(i=1)^(H-1) frac((i/H)^2,2-(i/H)^2). $
The second sum is within one from below of $H integral_0^1 x^2/(2-x^2) dif x$ by monotonicity. The sum of $(a+b)u^2$ is less than $2+1/H$, since the first row contributes $sum_(i=1)^H i^(-2)<2$ and the second has $u<=1/H^2$ and $(a+b)u<=1$.

#pagebreak()
#heading(level:2,numbering:none)[The cost over an interrupted computation]
Let $d$ be the distance to the simulated law for either carry. Multiply the two estimates by the normalisation and use $M=4H$. Expanding the integrand as a geometric series gives
$ I-2/H <= M^2 d^2 <= I+12/H, quad I=2 sum_(r>=0) frac(2^(-r),2r+1). $
Summing through 36 leaves a tail at most $2 dot 2^(-36)$. Thus
$ 2.4929009<M^2 d^2<2.492901. $
Using $pi>3.14159$ in the earlier lower bound shows $d^2<1.01034 (2-2cos(pi/(2M)))$. This proves Theorem 38a. $square$

#claim("Corollary 38b · Online loss with unequal words")[In the model of Proposition 38, for both discard and recovery, the additional loss using these three words is below $2^(-148.47)$ including authentication. The total is below $2^(-140.46)$.]

*Proof.* Use $b=298$ on the first product of a ring-mask draw and the additional operations of recovery. Use $b=293$ elsewhere. The §9 bounds apply, improving the §6 carries as in Proposition 38. Specifically the first coarse product is below $2^293$ including rounding, the first splits fit 289 bits, the Newton products fit 281 bits, and the ordinary digit accumulators fit 264 bits. All requested shifts fit these widths. No secret chooses a width. The profiles use 466 or 481 fresh shared arithmetic bits for the high word, respectively, and a uniform low word with its bits.

There are 1,024 wide floors per ring draw, two per coefficient. By Proposition 37 the expected number of wide calls in either execution is below
$ max(1024(48+21 dot 1182 dot 0.0000154),1024 dot 48+16 dot 120.01) <51073. $
The first expression charges nongenerators in discard. The second charges every extra test and private operation counted in Proposition 19 at the wider precision. Mask draws in recovery already have their own count.

Use the two prefix probabilities as in Proposition 38, now weighting the narrower calls by $2^(-10)$ since $k$ increases by five. The expected weighted count on either side is below $51073+3756292/1024<54742$. Thus the additional loss is below
$ 64 dot 2^(-256)+2^(-157) sqrt(2.492901 dot 54742)<2^(-148.47). $
Add the unrounded exact-solver estimate of Theorem 36. The first accepted error is still priced only once. Theorem 38a's lower bound was for a fixed list. Here only the pointwise upper bound is used, including on every interrupted prefix. $square$

The numerical checks, small exhaustive examples and selected evaluations at $k=157,162$ are in #raw("experiments/pad_profile.py"). The unequal-word profile is the one used in Corollary 38b. The clear test in #raw("impl/validate/pad_cases.py") exercises this profile on actual operands with the public width bounds, taking 293 also for smaller recovery calls. Only the small-divisor products require 298 there. These are functional tests. No sampler replaces the assumptions about the online resources.

#pagebreak()
#heading(numbering:none)[Appendix X · How close is the simulator to optimal?]
The last estimate of Appendix F proves that the integer lifts retain some information about the private key even after exact sampling. We can also characterise the best approximation that uses only the ratio. This is a question about two vectors in an honest record with recovery. It does not give a distinguisher for the public interaction.

At a supported $h$ take any law $lambda$ on the eligible full keys over $h$ symmetric under negation of all four polynomials. Write $mu_h$ for the public marginal and $mu_h^"key"$ for the conditional law of the full key given $h$. The latter is one such law. Write $P_k$ for the two-vector law in Appendix F. Let $Q^0_h$ use independent uniform first residues $Y$ and the prescribed final residues of $h$, with standard lifts at both openings. Put
$ R_lambda (Q)=sum_k lambda(k) tv(P_k,Q), quad R_lambda^* = min_Q R_lambda (Q). $
The minimum ranges over arbitrary joint laws for the two vectors.

#claim("Theorem 39 · A uniform approximation ratio and strict suboptimality")[For every such law,
$ R_lambda^* < R_lambda (Q^0_h) <= R_lambda^* /(1-2^(-140)). $
For the conditional parent, averaging even the minimum over the public key gives
$ bb(E)_(h tilde mu_h) R_(mu_h^"key")^* > 2^(-152.50). $]

*The optimum.* For each fixed key, every value of $Y$ determines the blinders uniquely. The two independent mask vectors then give a box of quotient coordinates. Thus $P_k$ is uniform on a support $S_k$ of common cardinality $N=(q-1)^n 2^((175+188)n)$. So is $Q_h^0$ on its own support. Let $w(x)=pr_(k tilde lambda)[x in S_k]$. The overlap to maximise equals
$ sum_x w(x) min(Q(x),1/N). $
Consequently any $N$ points of highest coverage, each with probability $1/N$, give a minimiser. Indeed after filling each point to its cap, any mass at lower coverage could only lose by comparison. There are at least $N$ points with positive coverage.

*Why the standard law is close.* Fix $Y$ and a pair $k,-k$. The two boxes at the first opening are separated by $s_j$ steps at coordinate $j$. At the last opening they are separated by $b_j t_j$ steps, with $b_j$ as in Appendix W. In each coordinate the standard interval starts between the two other starts, since the signs of their raw lifts are opposite. This includes zero endpoints.

Let $a$ be the sum of the absolute separations divided by the respective interval lengths, as in Appendix F. The distances from the two boxes to the standard one sum to at most $a$ by the union bound. The distance between them is at least $a(1-a/2)$ by the first two inclusion–exclusion terms. Average in $Y$, using disjoint residue fibres, and then in $lambda$. The triangle inequality for any $Q$, even one that changes the distribution of $Y$, gives
$ R_lambda (Q_h^0)<=bb(E) a/2, quad R_lambda (Q)>=(1-2^(-140)) bb(E) a/2 $
since $a<2^(-139)$.

#pagebreak()
#heading(level:2,numbering:none)[An uncovered corner]
*Why the inequality is strict.* Pick $Y$ uniformly. In the standard box choose each final quotient independently at one of its two endpoints with equal probability. For any fixed key, at least 248 evaluations $t_j$ are nonzero modulo $q$ by Appendix F. At such a root a nonzero displacement forbids at least one endpoint. For zero displacement it is necessary that $b_j r_j<q$. Both factors have uniform marginals on the nonzero residues. For a negative evaluation that displacement is never zero. In either case the chance of zero displacement is at most $220/(q-1)$, by requiring at least one factor to be below $sqrt(q)$. These choices are independent across roots at fixed key. The probability that any eligible key covers this selection is at most
$ 2048 ((1+220/(q-1))/2)^248<1 $
by Theorem 13b. Hence the standard support contains a point of coverage zero. Since at least $N$ points have positive coverage, swapping this point with one outside strictly improves the overlap.

*Lower bound for the parent.* For a row $a_j$ write $A_(j)(X)=sum_i a_(j i) X^i$ and take $z=exp(pi "i"/n)$. The evaluations of the rotations of $f$ are coefficients of $A_j f^*$ up to order and sign, by the coefficient dot product. Thus their mean absolute value is at least $abs(A_(j)(z))abs(f(z))/n$. The analogous estimate holds under opposite rotations of $g$. Summing the imaginary parts and using the column sums of Appendix B gives
$ 1/n sum_j abs(A_(j)(z))>=q/2 sum_(l=1)^(n-1) sin(pi l/n)=q/2 cot(pi/(2n))>325q/2, $
by a geometric sum, $pi<22/7$, $sin x<=x$ and $cos x>=1-x^2/2$ at the positive angle.

Average the lower bound over the full parent, invariant under these opposite rotations. Average $b_j$ first, obtaining $q/2$. Since $abs(f(z))+q 2^(-14) abs(g(z))>= q 2^(-14) sqrt(70)$ by §5, the resulting bound is
$ (1-2^(-140)) 2^(-176) (325q/2) q 2^(-14) sqrt(70)>2^(-152.50). quad square $

#pagebreak()
#heading(numbering:none)[Appendix Y · Counting keys by a divisor of a Jacobi sum]
We improve the entropy lower bound of Theorem 16b by 300 bits. Replacing a Jacobi sum by a divisor reduces the energy of the second polynomial from 12,289 to 6,573. We exhibit four disjoint orbits for one polynomial and integrate over the other polynomial. Each orbit has a short exact partner. Its spectral shape matters for the probability that the shortest projected solution stays in range.

#claim("Theorem 40 · Mass of accepted pairs and separation from short seeds")[For the distribution of §2, the probability that a proposal passes every test satisfies
$ 49.901974480 dot 2^(-2000)< p_g < 0.117365204341. $
Consequently $max_h mu_h (h)<2^(-1805)$ and $tv(mu_h,Q)>1-2^(-1421)$ for every law $Q$ supported on at most $2^384$ public keys. The least common denominators of the full and public laws exceed $2^14387$ and $2^14377$, respectively.]

These statements concern statistical sampling. This lower bound alone is too small to justify practical delivery. Theorem 57 uses a different approach. We give the upper bound at the end of this appendix by a separate argument valid for all proposals.

#heading(level:2,numbering:none)[Four exact families]
In degree 16 put
$ a=1+X^6-X^8-X^9-X^10+X^13+X^14. $
Embed any degree $m$ here into degree 512 by $X mapsto X^(512/m)$. With $L$ the logarithm to base 11 modulo $q$, form, in degree $m$,
$ J=sum_(x=2)^(q-1) X^(u(L(x)+k L(1-x))). $
In degree 512 set $g=J/a$ and $l=a J^*$. The table gives the peaks of the partners $l$ and the sizes and masses of the orbits of $g$ under signed rotation and odd-power substitution. The last column is rounded down.

#tab((22%,15%,17%,14%,32%),
 [$(m,k,u)$],[$norm(l)_infinity$],[Orbit size],[$K$],[$10^9 dot 2^1983$ times mass],
 [256, 16, 1],[48],[$2^18$],[5],[1,846,610,978],
 [256, 48, 11],[46],[$2^18$],[5],[1,810,568,288],
 [256, 111, 9],[49],[$2^18$],[5],[1,724,132,338],
 [128, 15, 15],[84],[$2^17$],[3],[1,016,140,080])

Here is a finite verification procedure using only integer products. Fill $L$ by successive multiplication, checking all nonzero residues occur. Compute the determinant of multiplication by $a$ in degree 16 and its adjugate on 1. The determinant is $q$. Multiply $J$ by the embedded adjugate element and divide by $q$. Check $a g=J$, $g l=J J^*=q$, $norm(g)_2^2=6573$ and $norm(g)_infinity<=17$.

For each odd index modulo 1,024 apply the substitution to $g$. Read the largest length-512 word in lexicographic order from the 1,024 signed rotations, which start at the successive positions of $(g,-g)$ read cyclically after substitution. A nonzero polynomial cannot be fixed by a nonidentity rotation, by irreducibility. Each word therefore accounts for 1,024 choices. Discard duplicates and check the four sets are disjoint. The mass of each orbit is its size times $product_i w_(abs(g_i))/2^8191$ by odd parity. Rotate the partner inversely and apply the same substitution.

For invertible $f$ modulo $q$, the resultant condition follows since $nm(g)$ divides $q^512$. Start from $(-l,0)$. If $D=f f^*+g g^*$ and $c'=-l f^* /D$, put $k'=floor(c'+1/2)$ coefficientwise. Then the canonical pair is $(-l-k'f,-k'g)$. It suffices for range that $norm(k')_1<K$, since $norm(l)_infinity+17(K-1)<128$. This includes all ties.

#heading(level:2,numbering:none)[A change of measure for the first slot]
Fix one of these $g$. With $v$ as in Appendix O and $d=256$, use one root of each conjugate pair and define
$ U_i=f(z_i)/sqrt(n v), quad x_i=abs(U_i)^2, quad a_i=abs(g(z_i))^2/(n v). $
For the original $g$ the last expression is $q/(n v abs(a(z_i))^2)$ by the identities above. An orbit element merely permutes the values. The eight distinct numbers occur 32 times each and lie in $(0.057,2)$. Mark the 64 blocks with either of the two least values. Set
$ X_0=sum_i x_i, quad Y_0=sum_i 1/(x_i+a_i), quad Z_0=(2 c'_0)^2. $
It suffices for $S,O$ to have $X_0<311.9$ and $Y_0<239.35$, respectively, by Parseval and §2. Use the measure $cal(D)_1$ of weights $2 product_j D_(f_j)$ on the odd first slot with $D_j$ of Appendix O. It is unnormalised. Multiply the measure by
$ W=product_(i " marked") 5/4 (1-exp(-4x_i)). $

For continuous independent real Gaussians of variance $v$ on the coefficients, the variables $U_i$ are independent complex Gaussians with density $exp(-abs(u)^2)/pi$ by the unitary map of Appendix O. Thus the $x_i$ have exponential laws with rate one. Weighting by $W$ gives a probability law. At a marked block the density of $x$ is $5/4 (exp(-x)-exp(-5x))$, the convolution of exponentials with rates one and five. The continuous second moment of $W$ is $(10/9)^64$ by integrating its square.


#heading(level:2,numbering:none)[From moments to a range bound]
First compute continuous moments under $W$. The generating function for $X_0$ is
$ (1-t)^(-256) (1-t/5)^(-64). $
For $Y_0$ let
$ I_(j)(a,r)=integral_0^infinity exp(-r x) (x+a)^(-j) dif x. $
Use $I_0=1/r$, $I_1=exp(r a) integral_(r a)^infinity exp(-t)/t dif t$ and $j I_(j+1)=a^(-j)-r I_j$ by integration by parts. Write $E_i$ for expectation over a single tilted $x_i$. Thus $E_i (x_i+a_i)^(-j)$ uses $I_(j)(a_i,1)$ at an unmarked index, and $5/4 (I_(j)(a_i,1)-I_(j)(a_i,5))$ at a marked one. Multiply the exponential moment series through degree 16 for $Y_0$.

For $2 c'_0$ all odd coefficients vanish in the continuous generating function. The coefficient of $t^(2j)$ in each block is
$ frac((q/(d n v))^(2j),a_i^j (j!)^2) E_i frac(x_i^j,(x_i+a_i)^(2j)). $
Indeed the constant term of $c'$ is the average over the $d$ conjugate pairs of the real part of its evaluation. Since $abs(l(z_i))=q/sqrt(n v a_i)$, block $i$ in twice this average is
$ frac(2q,d n v sqrt(a_i)) frac(op("Re")(exp("i" theta_i) U_i),x_i+a_i) $
for a fixed phase. The mean of the $2j$th power of the cosine is $binom(2j,j)/4^j$ by the binomial theorem. Expand $x_i^j$ about $x_i+a_i$ to use the same reciprocal integrals. Multiply through degree 16, then multiply coefficients by $(2j)!$ for the moments of $Z_0$.

For each row below use the polynomial $P$ taking value one at the cutoff, with double contact with zero at the nodes to the left and with one at those to the right. The degree bound is twice the number of nodes. Existence and uniqueness follow by invertibility of the square linear system, since a homogeneous solution has too many zeros counting multiplicity.

#tab((11%,16%,73%),
 [Test],[Cutoff],[Nodes],
 [$X_0$],[311.9],[$268.8+0.016 j$ with $j=-2060,-542,968$],
 [$Y_0$],[239.35],[$232.17+0.015 j$ with \ $j=-2967,-2093,-1262,-415,1449,2532,3790,5373$],
 [$Z_0$],[1],[$j/10000$ with $j=185,1688,4835,18259$])

Each polynomial majorises the indicator of reaching its cutoff on the entire line. The derivative vanishes at every double node and once between successive contacts at each common level, including the contact at the cutoff on the right. These account for its full degree. Each zero is simple. On the gap from the last left node to the cutoff the derivative is positive. Its alternating signs make every double node a local minimum, proving the assertion even outside the interpolation interval.

For $Z_0$ add $Z_0^7/9^6$ to its polynomial. This bounds $abs(k'_0)$, since a nonzero rounding requires $Z_0>=1$, and magnitude at least two requires $Z_0>=9$, when even $Z_0$ dominates the magnitude. Under $cal(D)_1 W$ a signed rotation of $f$ alone leaves the weight fixed and rotates $c'$ inversely. Thus for every coefficient the same polynomial integral bounds the absolute rounding, including a sign change at a tie. Multiply this integral by $512/K$ to bound the mass with $norm(k')_1>=K$. This is an application of Markov’s inequality to the sum.


#heading(level:2,numbering:none)[Sampling the tilted measure]
We justify the moment transfer. Let $A_0$ be the index of the parity lattice or of its intersection with vanishing at one root modulo $q$. These are ideals of indices $2$ and $2q$ respectively. For a fixed Gaussian term with block rates $V_i$, the origin contributes $(2/A_0) product_i V_i^(-1)$. An added real linear tilt completes the square, multiplying this by the continuous exponential moment for those rates and translating the centre. In absolute values the translation disappears from the nonzero dual bound.

The dual exponent in each block is the one in Theorem 29 with weight $2 pi^2 v/V_i$, by the orthogonal change of scale in Appendix V. With $s=33/32$ we have $A_0^s<4q$. Multiplying by the volume factors gives the absolute error bound, before any real linear tilt,
$ 4q dot 2^(-360) product_i V_i^(1/32). $
Each signed term of $W$ has rates one or five. For $W^2$ the additional rate nine is possible. Since $9^(1/32)<1.1$, triangle inequality gives the two respective error bounds
$ 4q dot 2^(-360) (1.1 dot 2 dot 5/4)^64 <2^(-240), $
$ 4q dot 2^(-360) (1.1 dot 4 dot (5/4)^2)^64 <2^(-150). $
This expansion is signed. Positivity is used for $W$ itself and for the absolute bounds after expansion. For instance the cost of a vanishing evaluation in the first slot is at most $1/q+2^(-240)$ under $W$.

#heading(level:2,numbering:none)[Inserting the three polynomials]
For an order-$j$ raw moment of $X_0,Y_0,Z_0$, the discrete error under $W$ is at most $2^(-240)$ times the $j$th power of the respective number in
$ 256 dot 16 dot 3, quad 256 dot 28, quad 388^2. $
Here are the details. Expand powers of sums as ordered tuples, allowing coincident indices. Each reciprocal factor has its own integral $integral_0^infinity exp(-t(x_i+a_i)) dif t$. It adds $t$ to the rate at its block. For $Y_0$, relative to the original rate at least one, the volume and dual bound increases by a factor of at most $product_t (1+t)^(1/32)$ at this block. For each occurrence integrate $exp(-0.057t)(1+t/32)$ at cost less than 28.

For the other two moments, at a block containing polynomial factors first rescale to a unit complex Gaussian. Write $exp(-y)$ for its Fourier multiplier. Completing the square shifts the real two-vector by an imaginary vector of length $sqrt(y)$. This contour shift is valid by the Gaussian decay against polynomials. A radial power of order $b$ then costs at most $V_i^(-b)(abs(u)^2+y)^b$ in the integral, using $abs(sum_l (u_l+"i" r_l)^2)<=sum_l abs(u_l+"i" r_l)^2$. For the $b$th power of a real unit projection the corresponding bound uses exponent $b/2$ in place of $b$ in both factors. Absorb half of both exponentials, bounding $t^h exp(-t/2)$ by $(2h/e)^h$ with $t=abs(u)^2+y$. The remaining Gaussian integral costs two. Thus the numerical factors are at most $16^b$ for a radial power through order six, and $4^b$ for a projection power through order 16. Halving the dual exponent adds $2^s<2.1$ per occupied block. This proves the raw moment claim for $X_0$.

For the projection factors in $Z_0$, the power $V_i^(-b/2)$ absorbs the volume and dual growth $V_i^(1/32)$ at every occupied block, including arbitrarily large Laplace parameters. Each parameter thus costs at most $1/a_i$. Summing the absolute coefficients with these factors costs, per projection,
$ 2.1 dot 4 sum_i frac(2q,d n v a_i^(3/2))<388. $
There are $2j$ projections. These bounds hold termwise and are integrable, justifying the Poisson and Laplace integrations even with signs. They also account for the constant coefficient of each polynomial by taking $j=0$.


#heading(level:2,numbering:none)[The coefficient cap]
In a term of the signed Gaussian expansion with $r$ marked rates raised to five, a fixed real coefficient has variance
$ V_r=v (1-4r/(5d)). $
Indeed the projection onto any block has squared length $1/d$. With density $D_(j)(V)$ at integer $j$ for variance $V$, the marginal mass there under $cal(D)_1 W$ is therefore within $(3/2)^64 2^(-210)$ of
$ (5/4)^64 sum_(r=0)^64 binom(64,r) (-1/5)^r D_(j)(V_r). $
The factor $5^(-r)$ comes from integrating the original Gaussian with the modified rates.

To prove the error estimate, condition the continuous Gaussian on that coefficient. The conditional precision matrix is the complementary principal submatrix of the original precision matrix. Hence all its diagonal entries are at most $(1+4 dot 64/d)/v=2/v$, and the conditional covariance has minimum eigenvalue at least $v/5$. For the required parity of the remaining 511 coordinates the dual consists of integer and all-half-integer vectors. The origin contributes one after the parity factor two. The nonzero integer terms cost at most
$ (1+3 dot 2^(-233))^511 -1. $
In fact on eliminating coordinates from the covariance quadratic form each pivot is at least $v/2$. Its value is the minimum with the pivot coordinate fixed to one and previously eliminated entries free. Freeing all the other entries can only lower it, giving the reciprocal of a precision diagonal by completing the square. At each step the sum of a shifted Gaussian on the integers is maximised at zero shift by Poisson summation. Use $2 pi^2 v>324$ and $exp(-162)<2^(-233)$ and a geometric tail. For the half translate use the eigenvalue bound directly, at cost at most $(3 exp(-16))^511$. The sum of both errors is below $2^(-210)$, the scalar densities are below one and the absolute binomial weights sum to $(3/2)^64$.

Use this comparison for $18<=j<=36$. For larger $j$ a linear exponential tilt of the coefficient suffices. If an ordinary block contributes $exp(p)$, a marked one now contributes
$ exp(p)(1+(1-exp(-4p/5))/4)<=exp(6p/5). $
The marked blocks account for one quarter of the variance. Thus the continuous variance proxy is $V'=21v/20$. Each signed component separately has variance at most $v$, so the sampling error in the moment generating function at $t$ is at most $2^(-240) exp(v t^2/2)$. Markov’s inequality at $t=37/V'$ bounds the tail by $exp(-37^2/(2 V'))+2^(-240)$. Multiply the total by 1,024 for positions and signs.

#heading(level:2,numbering:none)[Combining the charges]
These are the upper bounds before returning to the table law. They hold for each fixed second slot in the four orbits.

#tab((50%,50%),
 [Exclusion],[Mass under $cal(D)_1 W$ at most],
 [A coefficient outside the table],[0.0122197291],
 [A zero modulo $q$],[0.0416632762],
 [$X_0>=311.9$],[0.0261814256],
 [$Y_0>=239.35$],[0.4710384864],
 [Correction with $norm(k')_1>=K$],[$0.1867521468 dot 5/K$])

Let $r_K$ be one minus $2^(-240)$ minus the sum of the five costs, using unrounded bounds. On the event left over, Cauchy–Schwarz gives unweighted $cal(D)_1$-mass at least
$ m_K=r_K^2/((10/9)^64+2^(-150)). $
The resulting first-slot table probability is at least
$ b (m_K-frac(100^100 b^100,101^101) (sum_(abs(j)<=17) D_j (D_j/T(j))^100)^512), quad b=0.83. $
Indeed for $u$ the product of the 512 ratios $D_j/T(j)$ on the common support, bound $(u-1/b)_+$ by the maximum of $(x-1/b)/x^101$ times $u^101$. Integrate under the odd table. Its parity filter again subtracts an even power. No exceptional tail remains because we already charged the cap. The resulting lower bounds exceed $0.000067248$ for $K=5$ and $0.000018539$ for $K=3$.

Multiply by the respective disjoint second-slot masses and sum. This proves the claimed lower bound using independence, with parity imposed separately on each polynomial. It exceeds $2^(-1995)$. The remaining entropy, separation and denominator conclusions follow from Corollary 16a and the last paragraph of the proof of Theorem 16b.

*Reproduction.* Use #raw("experiments/shifted_family.py"). All comparisons are rational. Use Appendix N’s interval rules on the $2^(-208)$ grid, enclosing the eight $a_i$ outwards at step $2^(-178)$. Form the Gram element of $a$ directly and evaluate using the real part of the exponential at the odd angles with denominator 16 in units of $pi$. Check that the intervals are disjoint. For $I_1$ use the constant of Appendix N and the series through degree 159 for
$ integral_y^infinity exp(-t)/t dif t = c - ln y - sum_(j>=1) (-y)^j/(j dot j!), quad y=r a_i. $
The tail after degree 159 is bounded by $16^160/(160 dot 160!)<2^(-208)$ for the arguments used. Evaluate at both endpoints of each spectral interval using monotonicity of the reciprocal and projection integrands in $a_i$. Use signed interval operations in $I_j$, in expanding $x^j$ and in evaluating each polynomial. The positive moment series multiply in blocks of 32 copies. All exponentially small quantities can be enclosed by reciprocation or powering before rounding. The checker uses the unrounded rational values throughout the last transfer.


#pagebreak()
#heading(level:2,numbering:none)[An upper bound using two roots at a time]
Use the table and sampled measure $cal(D)$ as in Appendix O. Write $N_q$ for the number of roots of $f$ among the 512 roots modulo $q$. To lower bound the mass lost to $N_q>=1$ on $S inter O$, we bound single hits from below and double hits from above. This direction matters.

*One root.* The coefficient ratio in Appendix O satisfies
$ abs(b_(i j)) <0.86130821 abs(b_(i j)^+) $
at every retained frequency. This is a finite check on 87,792 pairs up to simultaneous reflection, since $496 dot 177=87792$. Use the complex intervals of Appendix O for the two products with each of the two signs of $j$, including the zero index once. The additional phase for the upper product has modulus one. For each interval for a real or imaginary part take the greatest absolute endpoint for the numerator and the least distance to zero for the denominator, then compare squared moduli by integer multiplication. The radial and theta envelopes are identical. The exponential outside the sum differs by a factor $exp(0.07/v)$.

On the zero character the minorant integral is greater than $0.0825177$ before subtracting the alias charge. On every nonzero character of a vanishing constraint the integral has modulus at most
$ delta_"neg" = 0.86130821 exp(0.07/v) dot 0.000000646, $
by the shifted bound of Appendix O. Thus for any such root $z$,
$ cal(D)(S inter O inter { f(z)=0 mod q }) >
  0.0825177/q-(1-1/q)delta_"neg" -2 dot 10^(-17)=:h_1. $
The full alias bound applies because the vanishing constraint is an indicator.

*Two distinct roots.* Retain only $S$ in the intersection. The kernel of the two evaluations intersected with even parity has index $2q^2$ by the Chinese remainder theorem. Use its odd translate on $f$ and the odd coset on $g$. The origin in Poisson summation therefore contributes the continuous integral divided by $q^2$. To bound the integral write $Z$ for the total squared coefficient length divided by $2v$. It has the gamma law of shape 512 and rate one in the continuous model.

Take $T=16822/(2v)$, $p=640$, $m=195$, $s=1/40$, $lambda=s p/m$. In row coordinates $x=m(T-Z)/p$ periodise the upper function $L_lambda+W$ of Appendix O at period $m$ and multiply by $exp(s(T-Z))$. It majorises the event $Z<=T$ including its endpoint. The unperiodised excess over $E_lambda$ is nonnegative and integrates to
$ w=1+1/(exp(lambda)-1)-1/lambda $
by the transform at zero. The unshifted $E_lambda$ costs at most $pr[Z<=T]$ after multiplication and the other images contribute at most $1/(exp(s p)-1)$ as $T<p$.

#pagebreak()
#heading(level:2,numbering:none)[Continuous and lattice costs of a double hit]
The tilted continuous density has mass $exp(s T)(1+s)^(-512)$. After normalisation its maximum is $(1+s)511^511 exp(-511)/511!$. For a unimodal density the sum of its values on any translate of $p ZZ$ is at most its maximum plus $1/p$. Indeed omit the largest value, integrate the others on the adjacent length-$p$ intervals towards that value, and use unimodality to lower bound the integral on each interval. Apply this inequality to integrate the periodised excess of area $w p/m$ in the original coordinates. Before division by $q^2$ the continuous upper bound is
$ pr[Z<=T]+1/(exp(s p)-1)+
 frac(exp(s T) w p,(1+s)^512 m)
 ((1+s) frac(511^511 exp(-511),511!)+1/p). $

At frequency $u=2pi j/p$ put $R=abs(1+s+"i" u)^2<24/5$ for $abs(j)<m$. Completing the square, each slot contributes modulus $R^(-128)$ at the origin and the dual Gaussian weight is $2pi^2 v(1+s)/R>324/R$. For example the determinant factor per slot is $(1+s+"i"u)^(-256)$, and the dual quadratic form scales by the real part of $(1+s+"i"u)^(-1)$. With $A=4q^2 2^(-360)$, $B=4 dot 2^(-360)$, Theorem 29 bounds the two relative remainders by $A R^264$ and $B R^264$, since $2q^2<2^32$. Hence before division by $q^2$ and the row multiplier the dual error is at most
$ (A+B) R^8 + A B R^272. $
The modulus of each row coefficient is at most its constant coefficient by nonnegativity, hence below two. Multiply this last bound evaluated at $24/5$ by $2(2m-1) exp(s T)$ and add it to the continuous bound. The sum $h_2$ is less than $0.544628374$. The gamma probability uses $1-exp(-T)sum_(j=0)^511 T^j/j!$, with an upper endpoint on $exp(T)$ in the denominator.

Consequently
$ cal(D)(S inter O inter {N_q>=1}) >= 512 h_1-binom(512,2)h_2/q^2>0.002680117513. $
Subtract the first lower bound on the right from $0.110602646$ *before* the upper transfer at the end of Appendix O. The result times 1.03 plus 0.006205 bounds $pr_(T)[S inter O inter I]$ above by less than $0.117365204341$. The rational check is #raw("experiments/two_roots.py"). This proves the upper bound and completes Theorem 40. $square$

#pagebreak()
#heading(numbering:none)[Appendix Z · A public trace of the first opening]
In Appendix X the loss is measured jointly with a hidden key. Does the *public* ratio alone have any dependence on the much earlier first vector? We can answer this even though the distribution of the honest output in Appendix K is exact.

Take an honest session with fresh counters and recovery. On delivery write $Y$ for the 512 first integer openings of its successful attempt and $H$ for its public ratio. Let $P$ denote their joint law conditional on delivery, $P_H=mu_h$ its public-key marginal, and $P_*$ the law that records this pair on delivery and $bot$ otherwise. The following lower bounds apply only to these particular integer lifts.

#claim("Theorem 41 · Exact sampling with a nonproduct public record")[For every law $Q$ of the first vector and $0<=beta<=1$,
$ tv(P,Q times mu_h)>2^(-564.5), $
$ tv(P_*, beta (Q times mu_h)+(1-beta) delta_bot)>2^(-2335.3). $
If $p_g>=2^(-1773)$ the first lower bound improves to $2^(-345.9)$. No assumption on $p_g$ beyond the proved bounds is needed for the first two inequalities.]

For instance, the second inequality applies to a comparison exposing the earlier vector before releasing a fresh independent ratio, where both the decision to reach release and the vector are fixed before learning that ratio, and every such release is recorded. The law of the earlier vector in this comparison can be arbitrary. We make no lower-bound claim for an interface that gives the simulator the ratio earlier, permits hidden selection after disclosure or only shows residues. The test below is finite but can require exhaustive enumeration. The separation is far smaller than the simulation upper bound.

*Plan.* Given a possible $h$, enumerate the set $S_h$ of first polynomials of accepted keys over $h$. This is a public function. A fresh accepted pair has some probability of missing this list. First we bound that probability uniformly. Then we show that two roots suffice to detect many mismatches even after multiplication by blinders. A signed difference at both ends of the mask intervals recovers this information from the public openings. Subtracting its expectation at an independent ratio gives a single test against every product comparison.

#heading(level:2,numbering:none)[A concentration estimate for one polynomial]
For either slot and any prescribed value the joint probability of that value and acceptance is below $2^(-1785.8)$. The orthogonal test alone suffices for this estimate. Put
$ w=16.7, quad a=5/4, quad tau=0.385, quad alpha=6450/65536. $
The weight of one coefficient $j$ before parity is at most $alpha exp(-j^2/(2w))$ by the coefficient bound in Corollary 16a and $0.9705<exp(-1/(2w))$. Dropping both parity restrictions costs the two factors of two in the proposal law.

#heading(level:2,numbering:none)[Integrating out the other polynomial]
Fix $f$ and use one representative $z_i$ from each of $d=256$ conjugate pairs. Write
$ x_i=abs(f(z_i))^2/(n w), quad y_i=abs(g(z_i))^2/(n w). $
The orthogonal test implies $sum_i 1/(x_i+y_i)<16789 d n w/q^2<244$. For $s>0$,
$ exp(-tau/s)<=1-exp(-a s). $
Indeed the maximum of $ln u ln(1-u)$ on $(0,1)$ is $(ln 2)^2<a tau$, with natural logarithms here. The sign of its derivative is the sign of $(1-u)ln(1-u)-u ln u$, which vanishes at zero by continuity and at $1/2$ and is concave between them. Use symmetry and set $u=exp(-a s)$.

#pagebreak()
By Parseval $sum_i x_i=norm(f)_2^2/(2w)$, and likewise for $g$. Thus the joint probability is at most
$ 4 alpha^1024 exp(244 tau) sum_(g in ZZ^n) product_i exp(-x_i-y_i)(1-exp(-a(x_i+y_i))). $
Extending the sum is valid before expansion since every factor is nonnegative. Expand and use Poisson summation on the finitely many Gaussians. Put $b=1/(1+a)=4/9$ and $c=2pi^2 w>329$. After dividing the sum by $(2pi w)^d$, the factor at block $i$ and dual point $l in ZZ^n$ is
$ exp(-x_i-c u_i)-b exp(-(1+a)x_i-b c u_i), quad u_i=abs(l(z_i))^2/d. $
Indeed division by $sqrt(d)$ makes the real embedding orthogonal. The narrower two-dimensional Gaussian contributes determinant factor $b$ and multiplies the dual exponent by $b$.

At zero the factor is between zero and $1-b$, since it decreases for $x_i>=0$. For $norm(l)_2^2=1$, $u_i=1/d$ for every block, so its absolute value is at most
$ exp(-329/d)+b exp(-329b/d)<0.53. $
For all other nonzero $l$ the product is bounded by $(1+b)^d exp(-146 norm(l)_2^2)$. For $r=2^(-210)>exp(-146)$ the sum of these latter bounds is at most
$ (1+b)^d ((1+2r/(1-r))^512 -1-1024r)<2^(-263). $
Here each one-dimensional series is bounded by a geometric series, with constant and linear coefficients exact.

#heading(level:2,numbering:none)[A uniform probability of missing the list]
Adding these contributions gives at most $(1-b)^d+1024 (0.53)^d+2^(-263)<1.01 (1-b)^d$. Consequently the probability for one fixed polynomial is at most
$ 4 alpha^1024 exp(244 tau) 105^256 dot 1.01 (5/9)^256 < 2^(-1785.8), $
using $2pi w<105$. The same proof works with $g$ fixed since the remaining majorant is symmetric.

By Theorem 13b $abs(S_h)<=2048$. Write
$ M=0.575 dot 2^(-1774), quad D_0=49.9 dot 2^(-2000). $
For an independent accepted first slot $f$, uniformly over supported $h$,
$ pr_(mu)[f in.not S_h]>= max(1-M/p_g, D_0/p_g, D_0/(D_0+M))=:rho. $
In fact the unconditioned mass of good pairs with $f in S_h$ is smaller than $M$. The mass with $f in.not S_h$ exceeds $D_0$ by Theorem 40. To see this, restrict $g$ to the four listed orbits. At most $2048 dot 2^20$ pairs in this restriction have $f in S_h$, each of mass at most $4 alpha^1024$. Subtract this from $49.901974480 dot 2^(-2000)$. Dividing the outside mass by the sum of the two masses gives the third bound.

#heading(level:2,numbering:none)[Two mismatching roots]
Fix $f in.not S_h$ from a good proposal. Assign each element of $S_h$ to one of the two classes from Theorem 13b, allowing an empty class. At each of the 512 roots modulo $q$, in each class, record the polynomial matching the residue of $f$ there. There is at most one since the signed rotations multiply a nonzero evaluation by distinct powers of a root of order 1,024. When there is no match use a distinct dummy label for that class and root.

#pagebreak()
In either labelling, the largest fraction $p$ of the roots carrying any one label is at most $3/5$. Indeed the difference from a fixed listed polynomial has positive norm as a ring element and Euclidean length below 260. If the difference vanishes at $j$ roots, then $q^j$ divides its norm by the Chinese remainder theorem. The norm is below $260^512$ by Parseval and the arithmetic–geometric mean inequality, so $q^(5j)<260^(5 dot 512)<q^(3 dot 512)$ and $j/512<3/5$.

#heading(level:2,numbering:none)[Which mismatches survive blinding?]
Two uniformly sampled distinct roots differ in *both* labels with probability at least $9/50$. First sample with replacement. Let $p$ be the largest label mass across the two labellings. For $p<=2/5$, the chance of agreement in either is at most $2p$. Otherwise split at a largest label in one labelling. For label $i$ of the other, let $x_i,y_i$ be its masses on the two sides. Since $x_i+y_i<=p$, we have $sum_i x_i y_i<=p/4$. Thus the chance of being on different sides and having different other labels is at least
$ 2 p (1-p)-2 sum_i x_i y_i>=2p (3/4-p)>=9/50. $
Such a pair is necessarily distinct. Conditioning on distinctness only improves this bound.

Write $s_(j)(f)$ for the integer evaluation at root $j$ used in §3. It is nonzero and has magnitude at most $L=2935(q-1)$. Write $X_j=r_j s_(j)(f)$, $B=(q-1)L$. For roots $i<j$ let $A_(i j,h)$ be the subset of the integer square $[-B,B]^2$ *outside* all pairs
$ (r s_(i)(f'),r' s_(j)(f')), quad f' in S_h, quad 1<=r,r'<q. $
For a root pair differing in both labels no one listed polynomial matches both integer evaluations, since that would also give both residues.

There are $m=668$ primes in $(q/2,q)$ by trial division. Consider using these primes as the two true blinders. If an evaluation $s$ differs from a listed $s'$ then $r s=l s'$ with such a prime $r$ and $1<=l<q$ forces $r$ to divide $s'$. Otherwise it divides $l$, hence $r=l$ and $s=s'$. At most one such prime divides $s'$ since $4 L<q^2$. A listed polynomial differing in both evaluations can therefore account for at most one prime pair. At most four listed polynomials match at one of the roots, each accounting for at most $m$ pairs. For uniform blinders and a uniform unordered root pair this proves
$ pr[(X_i,X_j) in A_(i j,h) ∣ f]>=gamma_0=9/50 dot (m^2-4m-2048)/(q-1)^2. $
We used the actual frequency of the primes among all blinders. Conversely the probability is zero when $f in S_h$.

#heading(level:2,numbering:none)[Removing the two uniform intervals in a public statistic]
Take $T=2^175$. Temporarily abbreviate the set for the chosen pair by $A$. With $e_1,e_2$ the coordinate vectors, put
$ R_(A)(y)=sum_(a,b in {0,1}) (-1)^(a+b) bold(1)_A (y-q T(a e_1 + b e_2)), $
$ Delta_i R(y)=R(y)-R(y+q e_i), quad J_A=Delta_1 Delta_2 R_A. $
For the two observed openings $Y=(X_i+q m_i,X_j+q m_j)$ with independent masks uniform below $T$, telescoping gives
$ bb(E)[J_(A)(Y) ∣ X_i,X_j]=4/T^2 bold(1)_A (X_i,X_j). $
Indeed after telescoping in both directions only four corners remain. The sign of each translated copy cancels the sign of its corner. The copies have disjoint coordinate intervals at either end since $2B+q<q T$. For the four evaluations entering $J_A$ at most one translated copy contributes, so $abs(J_A)<=2$.

#pagebreak()
#heading(level:2,numbering:none)[A test on the complete vector]
Return to the whole vector. Let $J_(h)(Y)$ be the sum of $J_(A_(i j,h))(Y_i,Y_j)$ over pairs $i<j$, including a summand only when *every other* coordinate belongs to $(B,q T-B-q)$. Each of the two tested coordinates must be outside this interval for a nonzero contribution. Consequently there is at most one nonzero summand and $abs(J_h)<=2$. Given the proposal, the condition on the other coordinates is independent of the pair, with probability at least
$ 1-(n-2)(4B+3q)/(q T)>1-2^(-138). $
This follows by counting the two tails for a shifted uniform progression. The opening law used here is valid for the successful attempt conditional on honest delivery. By Appendix K success of a good proposal with available blinders and grant is certain, and conditioning on the acceptance pattern of the blinder trials preserves independent uniform accepted values.

For an independent ratio $H'$ of law $mu_h$, put
$ W(Y,H)=bb(E)_(H') J_(H')(Y)-J_(H)(Y), quad W(bot)=0. $
This is a function of the public record and known distributions. Its mean is zero under both comparison laws in Theorem 41. Under $P$ the second term has zero mean because $f in S_H$. For the first term, condition on $H'$ and apply the bound outside $S_(H')$. Thus
$ bb(E)_P W >= 8 C_0 rho, quad C_0=binom(n,2)(1-2^(-138)) gamma_0/(2 T^2). $

#heading(level:2,numbering:none)[Accounting for failure]
Since $W in [-4,4]$, the conditional distance is at least $C_0 rho$. Integer powers give $C_0>2^(-344.9)$ and $C_0 D_0/(D_0+M)>2^(-564.5)$. If $p_g>=2^(-1773)$, then $M/p_g<1/2$. This proves the conditional assertions.

The unconditional distance is at least $C_0 rho$ times the probability of delivery. As long as all previous attempts failed, the first sixteen attempts are available. Thus this probability is at least $f_(0)(p_g)=1-(1-(1-kappa)p_g)^16$, with $kappa$ the independent shortage probability in Appendix C. For $p_g<=D_0+M$ use $rho>=D_0/p_g$ and the decrease of $frac(f_(0)(t),t)$ by its geometric sum. Otherwise use $rho>=D_0/(D_0+M)$ and monotonicity of $f_0$. In either case the distance is at least
$ C_0 D_0 frac(f_(0)(D_0+M),D_0+M) >= 15.999 C_0 D_0 > 2^(-2335.3). $
For the penultimate inequality expand to the second inclusion–exclusion term and use $kappa<2^(-200)$ and $D_0+M<2^(-100)$. These comparisons and the one-polynomial bound are checked by #raw("experiments/public_opening.py"). For example all exponentials at arguments between zero and one can be bounded by Taylor through degree 28 with twice the next term as error. For negative or larger arguments use inversion and integer powers. $square$

*Interpretation.* Exact sampling and exact simulation are different properties in this model. The separation uses neither secret handles nor a continuation on them. It does require the full integer outputs of a successful attempt. Our upper bound covers adaptive stopping. This lower bound uses only honest control flow. Its absolute size, the enumeration of the sets $S_h$ and the averaging over $H'$ leave open whether any efficient public test has appreciable advantage.

#pagebreak()
#heading(level:2,numbering:none)[A single-coordinate test by prime multiplicity]
The two-coordinate test requires two lifts near the edges of their masks. A different argument pays for only one such event. A blinder erases the residue of its input perfectly. Nevertheless, an additive function of the *prime factors* of the blinded integer can recover the mean of a centred residue statistic. This gives substantially stronger lower bounds, in particular if the generator has even a modest probability of accepting a proposal.

#claim("Theorem 42 · Dependence through one coordinate at a time")[With the laws and quantifiers of Theorem 41,
$ tv(P,Q times mu_h)>2^(-392.3), quad
tv(P_*, beta(Q times mu_h)+(1-beta) delta_bot)>2^(-2163.1). $
The first lower bound improves to $2^(-173.57)$ if $p_g>=2^(-40)$, to $2^(-172.85)$ if $p_g>=2^(-20)$, and to $2^(-172.68)$ if $p_g>=2^(-10)$. These rate hypotheses are not needed for the first two bounds.]

*An identity for a uniform multiplier.* For a root $j$ and candidate public ratio $h$, choose a set $C_(j,h)$ of exactly 2,048 nonzero residues containing all evaluations there of $S_h$. Fill unused places by the smallest remaining positive representatives. Let $a_(j,h)$ denote its indicator and $c=2048/(q-1)=1/6$. Fix $j,h$ temporarily and suppress both subscripts. For each of the $m=668$ primes $p$ of Theorem 41 write $v_(p)(x)$ for its multiplicity in $abs(x)$. On nonzero integers with $abs(x)<=B$, $q$ not dividing $x$, and $sum_p v_(p)(x)<=2$, define
$ b(x)=sum_(p ∣ x) v_(p)(x) (a(x/p mod q)-c), $
summing only over these primes. Put $b=0$ elsewhere. Write $s=s_(j)(f)$ as in Theorem 41. For an independent uniform $r$ in $1,...,q-1$,
$ bb(E)_r b(r s)=frac(m,q-1)(a(s mod q)-c). $
Indeed the multiplicity cutoff always holds since $4L<q^2$, so each of $r,s$ contains at most one such prime counted with multiplicity. Split $v_(p)(r s)$ into $v_(p)(r)$ and $v_(p)(s)$. When $p$ divides $s$, the latter term averages to zero since $r(s/p)$ is uniform modulo $q$ on the nonzero residues. The former term is nonzero precisely for $r=p$. This proves the identity even when $r=p$ also divides $s$.

*Observing the sum.* With $T=2^175$, set
$ J_(j,h)(y)=b(y)-b(y-q T)-b(y+q)+b(y+q-q T). $
Telescoping over the interval mask as before gives $frac(2 b(r s),T)$ in expectation given $r,s$. For two ratios the difference of $b$ values is at most two in magnitude at every argument, since the constant $c$ is fixed and the total multiplicity is at most two. At most two of the four terms have a nonzero value for either ratio, since $2B+q<q T$. Thus two $J$ values differ by at most four.

#pagebreak()
#heading(level:2,numbering:none)[From the observable to an occupancy estimate]
Write $J_(h)(Y)$ here for the sum over $j$ of $J_(j,h)(Y_j)$, retaining a term only if every other coordinate lies in $(B,q T-B-q)$. A retained nonzero term is unique. Use $J_(H)(Y)-bb(E)_(H') J_(H')(Y)$, zero on $bot$, where $H'$ has law $mu_h$ and is independent of the record. This statistic is in $[-4,4]$ and has zero expectation under either comparison. For a good proposal the true $H$ gives $a_(j,H)=1$ at every corresponding residue. The simultaneous interior condition on the other coordinates is independent of the tested opening given the key. It has probability at least $1-(n-1)(4B+3q)/(q T)>1-2^(-138)$.

Let $D_(h)(f)$ count roots at which $f$ evaluates into $C_(j,h)$, and put
$ d=bb(E)_(f tilde mu, H') (1-frac(D_(H')(f),n)), quad
 c_1=frac(n m(1-2^(-138)),4(q-1) T). $
Here $f tilde mu$ means the first marginal. Applying the identity conditionally on $f,H,H'$ gives expectation at least $8c_1 d$ under $P$. Indeed the conditional difference at root $j$ before imposing the interior test is
$ frac(2 m (1-a_(j,H')(s mod q)),(q-1) T) >= 0, quad s=s_(j)(f). $
For the centred statistic $W in [-4,4]$ use $(W+4)/8$ as the probability of deciding for the true law. The first total variation distance is therefore at least $c_1 d$, and the second is at least this times the probability of delivery.

*How often does an independent first slot hit the list?* Fix $h$. Impose an arbitrary prescribed residue at each of 25 distinct roots. With parity this is one coset of an ideal of index $A=2q^25$ by the Chinese remainder theorem. Use the Gaussian envelope of Theorem 41 with variance $w=16.7$. Theorem 29 applies since $2 pi^2 w>324$. Its Poisson error relative to the constant term is below $2^(-360) A^(33/32)<2^(-8)$. Summing over residues and sets of roots, under the original first-slot proposal,
$ bb(E) binom(D_(h)(f),25)<=
 U=binom(n,25) (105 alpha^2)^256 (1+2^(-8)) (2048/q)^25. $
Indeed the upper comparison with the unnormalised Gaussian costs $(2pi w alpha^2)^256$ and the parity factor two cancels the two in $A$. No independence of the 512 root events is used.

For any integer $24<=l<n$ set
$ a_l=1-l/n+frac(binom(l,25),n binom(l,24)), quad b_l=frac(U,n binom(l,24)). $
The discrete forward differences of $binom(j,25)$ are $binom(j,24)$, increasing weakly. Hence for every integer $0<=j<=n$,
$ 1-j/n >= a_l-frac(binom(j,25),n binom(l,24)). $
Multiply by the indicator of acceptance. Its expectation is $p_g$. The last term can be priced before the gate, proving $d>=a_l-b_l/p_g$. The choices $l=312,184,142$ give the three conditional refinements in order.

#pagebreak()
#heading(level:2,numbering:none)[Removing the assumption on acceptance]
The argument can also run on a small, well-understood part of the proposal. Let $G$ be the event that the other slot $g$ belongs to one of the four families in Appendix Y. Its probability is below $6.4 dot 2^(-1983)$ by the four orbit counts. Its intersection with acceptance has mass above $49.901974480 dot 2^(-2000)$. Multiply the last tangent inequality by the indicator of this intersection. The left side is nonnegative even off the intersection. In the negative term drop acceptance but retain $G$, independent of the first slot. Consequently
$ p_g d >= a_158 pr[G inter "accept"]-b_158 pr[G] > 34.4 dot 2^(-2000). $
The calculation uses the location of the accepted mass in a *specified* second-slot family. A lower bound on total acceptance alone would lose the small factor multiplying the error term.

*Two tests on the same experiment.* Put $A_1=34.4 dot 2^(-2000)c_1$. For conditional delivery we have both lower bounds
$ A_1 / p_g, quad C_0 (1-M/p_g) $
by this calculation and Theorem 41. The first decreases with $p_g$ and the second increases. Their maximum is at least their common value at $p_g=M+A_1/C_0$, which exceeds $2^(-392.3)$.

For the record including failure take $u=2^(-100)$. When $p_g<=u$, the delivery probability divided by $p_g$ is at least $frac(f_(0)(u),u)>=15.999$ as in Theorem 41. Thus the second distance is above $15.999 A_1>2^(-2163.1)$. When $p_g>=u$ use the lower bound $f_(0)(u)C_(0)(1-M/u)>16 A_1$. This proves all the assertions. The rational checks and a small exhaustive verification of the multiplicity and two-edge identities are in #raw("experiments/single_edge.py"). $square$

*Interpretation.* The one-coordinate calculation prices the exact first opening in §3. It uses every coordinate as a possible test site, accepting at most one contribution. The proof does not charge the probability of seeing an edge twice and does not condition the rest of the enrolment on an unlikely event. It makes no assumption that a given first polynomial has a typical public ratio.

Theorem 42 is a separation for a specified family of product comparisons. Changing the order in which the ideal caller learns the ratio, changing the lift, or allowing it to select which releases to record would require a new argument. The per-key approximation problem in Appendix X can use the *secret* key in the comparison. It therefore answers a different question. Neither lower bound quantifies a loss of computational hardness for this key law.


#pagebreak()
#heading(numbering:none)[Appendix AA · The joint probability of four tests]

#claim("Theorem 43 · A discrete probability interval")[Under the precise parity-conditioned 16-bit proposal of §2, with the predicates of Theorem 23,
$ 0.09162<pr_T [S,O]<0.10278, $
$ 0.08739<pr_T [S,O,I]<0.09912, $
$ pr_T [S,O,I,C^c]<0.000647, quad
  0.08675<pr_T [S,O,I,C]<0.09912. $
Here $C$ tests coprimality of the two integer resultants. All five predicates are still required for an accepted key. In particular these inequalities give an upper bound for $p_g$, but the last lower bound is for four tests only.]

The problem is to control an event near the intersection of two curved boundaries on a lattice. The table is almost Gaussian at each site. The earlier likelihood bound loses about a hundredth in probability. Also, a larger Fourier cutoff improves the approximation of each boundary only if one can sum the new terms over the entire dual lattice. An error applied separately to every root pair has to be especially small.

We make three changes to that proof.

+ Linearise the log likelihood, pricing missing sites separately. Only a *single* coordinate at a time then needs an extra Fourier variable. The same construction gives one positive measure to control the upper error.
+ Raise the exponential tilt and remove nine negative interpolation nodes. On the amplified side of the reciprocal cutoff this gives twenty powers of decay in place of two. Increasing the tilt alone can make the bound vacuous.
+ Deform two integrals in the radial transform in opposite directions. This gives the extra moments needed to restrict the test to a translated dual lattice. When the two polynomials carry nontrivial characters simultaneously, we use both ideal norms. There are over 79 million possible root pairs in the small-prime part of this calculation.

The proof uses the Fourier normalisation and the equal-entry-modulus unitary matrix $U$ of Appendix O. The code for this appendix is #raw("experiments/site_pair.py") with #raw("site_nodes.py"), #raw("site_transform.py") and #raw("site_envelope.py"). Every comparison deciding the theorem uses integer or rational endpoints.

#heading(level:2,numbering:none)[A comparison involving one coordinate at a time]
Let $D_j=exp(-j^2/(2v))/sqrt(2 pi v)$, $v=134569/8192$, and let $T_j$ be the signed table mass. As before $cal(D)$ is the product of the $D_j$ on the 1,024 coordinates, multiplied by four on the two odd parities and zero elsewhere. Use $cal(D)[F]$ for integration. The same convention gives the probability $T$ from $T_j$. The tiny normalisation error for $cal(D)$ will be included.

On the integers take the even functions $h,m$ of period $M=52$ given for $0<=j<=26$ by
$ h(j)=cases(
10^(-10) floor(10^10 log(T_j/D_j)) & j<=17,
0 & j>17), quad
m(j)=bold(1)_(j>=18). $
For the coefficient vector $x$ let $ell=sum_i h(x_i)$, $L=1+ell$, $L_+=max(0,L)$, $L_-=L_+-L$ and $N=sum_i m(x_i)$. The signs in the likelihood correction matter. We have $-0.018<h<0.12$, $L_+<125$, $L_-<20$. On table support,
$ T(x)>=cal(D)(x) exp(ell)>=cal(D)(x)L_+. $

For any event $E$ inside $S inter O$ we claim
$ T(E)>=cal(D)[L_+ bold(1)_E]-1.1 cal(D)[N bold(1)_(S inter O)]-0.000094. $
Indeed on $N>=1$, write $y_j=sum_(i!=j) h(x_i)$. At each marked $j$ one has $L=1+y_j$. The inequality $y-0.1<=y^2/0.4$ gives
$ L_+<=N L_+<=1.1N+sum_j m(x_j)y_j^2/0.4. $
Outside the table with $N=0$ some absolute coefficient is at least 35. This is why we use period 52 even though the table itself has only 35 signed values.

Here and below the one-dimensional sums through magnitude 34 can be evaluated directly. The rest is at most $2D_35/(1-exp(-71/(2v)))<2 dot 10^(-17)$. With $u=1+10^(-15)$, the total mass lies between $2-u$ and $u$, and the absolute signed parity sum is below $10^(-15)$. The contribution for magnitude at least 35 is thus below $4 dot 1024 dot 125 dot 2 dot 10^(-17)u^1023<10^(-10)$.

#heading(level:2,numbering:none)[Upper and lower remainders]
Write $r=sum_(abs(j)>=18) D_j$, $mu=sum_j D_j h(j)$ and $b_2=sum_j D_j h(j)^2$. The certificate gives
$ 1024r<0.0155, quad 0.01423<1024mu<0.0143, quad 1024b_2<0.00221. $
Any term marking up to three coordinates in the expansion of the square or of $L$ has parity correction below $epsilon=10^(-100)$. In each of the three nonconstant terms from the odd projections, at least 509 unmarked factors give the parity sum, with all other unmarked factors at most $u$. Each marked factor has absolute mass below two. Thus
$ cal(D)[sum_j m(x_j)y_j^2]<=
1024 dot 1023(r b_2 u^1022+epsilon)
+1024 dot 1023 dot 1022(r mu^2 u^1021+epsilon). $
After division by $0.4$ and the wraparound charge this proves the lower comparison. The same calculation on $1,ell$ and the unordered pairs of marks, using the unrounded one-dimensional sums, gives
$ 1.01423<cal(D)[L]<1.01431, quad
  cal(D)[binom(N,2)]<0.000120. $
For use with signed test functions, the one-dimensional sum $sum_j D_j exp(-160h(j))$ to the power $1024$ is less than $exp(18)$, allowing the full bound $exp(160 dot 0.018)$ beyond magnitude 34. In particular,
$ cal(D)(ell< -0.2)<0.000004, quad
  cal(D)[L_-](1+1500exp(63))<10^(-29) $
by Markov's inequality at $-0.2$ and $-1$, retaining the parity multiplier four.

For the other direction define
$ B_j=cases(T_j & abs(j)<=17, D_j & 18<=abs(j)<=34, exp(0.12)D_j & abs(j)>=35). $
Denote the corresponding odd product by $cal(B)$. We have $B_j>=D_j exp(h(j))$ even on the copies of the table introduced by the periodic extension. Hence
$ cal(R)=cal(B)-L cal(D)>=0. $
The added one-dimensional mass is at most $0.0000151$. Each odd projection subtracts an even power, so $cal(B)[1]<1.01559$ and $cal(R)[1]<0.00136$. On table support $cal(B)=T$. In particular,
$ T(E)<=cal(D)[L_+ bold(1)_E]+cal(R)(E)-cal(B)(E inter brace.l N>=1 brace.r). $

#heading(level:2,numbering:none)[One-sided interpolation with missing nodes]
The original tilt in Appendix O limits the available bandwidth. Raising the tilt can make the dual estimates smaller, but increases the weight of errors far from the threshold. We control this second effect by choosing where the approximations interpolate.

Let $R$ be a finite set of negative integers, $m=abs(R)$, and put
$ W_R (z)=(sin(pi z)/(pi z))^2 product_(r in R)(1-z/r)^(-2). $
Take removable values at the integers. The following is the truncated exponential construction of Carneiro and Gonçalves \[45\], Propositions 5–6, specialised to the function $z^2 W_R (z)$. We include the argument to specify the signs, the values at the discontinuity and the Fourier coefficients.

#claim("Lemma 44 · Removing nodes")[For $lambda>0$ there is a real entire function $L_R$ satisfying
$ E_lambda (x)-W_R (x)<=L_R (x)<=E_lambda (x), quad L_R (0)=0, $
where $E_lambda (x)=exp(-lambda x) bold(1)_(x>0)$. Both $L_R,W_R$ have integrable Fourier transforms supported on $[-1,1]$. There is a finite formula for those transforms in terms of $R$ and derivatives through order $2m$ of $f(lambda)=lambda/(exp(lambda)-1)$.]

*Proof.* There is a real random variable $Y$ with $bb(E) exp(-z Y)=frac(1,W_R (z))$ for $abs(op("Re") z)<1$. To see this, factor the sine into $product_(k>=1)(1-z^2/k^2)$ after division by $pi z$. This product also follows by integrating the partial fractions for $pi^2/sin^2(pi z)$ in Appendix O twice, matching the value and derivative at zero after removing the pole. Pair a gamma variable of shape two and rate $k$ with the negative of an independent copy, independently for each $k$. The transform of a pair is $(1+z/k)^(-2)(1-z/k)^(-2)$. When $-k in R$, omit the positive variable, cancelling the first factor. The infinite sum converges in mean square since the remaining pairs have mean zero and variance $4/k^2$. On each compact substrip the transforms pass to the limit by uniform integrability, using a slightly larger real exponent in the same strip and convergence of the corresponding products. The density of each positive variable is $k^2 x exp(-k x)$ on $x>0$.

Set $T=lambda+Y$. Define $L_R (z)$ by either expression on its indicated half-plane,
$ W_R (z) bb(E)[(exp(-z T)-1) bold(1)_(T<0)] quad (op("Re") z<1), $
$ exp(-lambda z)-W_R (z)(pr[T<0]+bb(E)[exp(-z T) bold(1)_(T>=0)]) quad (op("Re") z> -1). $
The formulas coincide on the overlap by the transform identity. Exponential moments on smaller strips justify differentiation. Taking the first formula on the nonpositive real axis and the second on the positive axis proves both inequalities and the value at zero.

On the closed left half-plane $abs(L_R)<=2 abs(W_R)$. On the right add $abs(exp(-lambda z))$ to the bound. Outside a fixed disk $abs(W_R)$ is at most a constant times
$ exp(2 pi abs(op("Im") z)) (1+abs(z))^(-2m-2). $
The transform at $beta>1$ vanishes by moving the line of integration down to imaginary part $-h$ then taking $h$ to infinity. The vertical ends vanish first at fixed $h$ by the preceding decay. On the horizontal line the right-hand exponential term integrates to at most $exp(-2 pi beta h)/lambda$, and the other terms have the extra factor $exp(-2pi(beta-1)h)$. Reflection handles $beta< -1$. On the real axis the estimates imply that both transforms have continuous derivatives through order $2m$, zero at both endpoints up to this order.

*Recovering the transforms.* For either function $P$, with phase $exp(-2 pi "i" beta x)$, one has for $0<beta<1$
$ hat(P)(beta)=sum_(n in ZZ) ((1-beta) P(n)+P'(n)/(2pi "i"))exp(-2pi "i" beta n). $
Indeed the periodisation of $hat(P)$ gives the Fourier series of the samples by inversion. Periodising $2pi "i" beta hat(P)$ gives that of the derivative samples. Only the two translates at $beta,beta-1$ occur, and the displayed combination kills the second. The sample series converge absolutely since the samples below vanish except for finitely many terms and an exponential tail. At zero take $sum P(n)$ by continuity and vanishing at the endpoints. Use conjugation on the negative interval.

#heading(level:2,numbering:none)[The finite Hermite system]
Write $R_0=R union {0}$. Outside $R_0$ the samples and derivative samples of $W_R$ vanish and those of $L_R$ equal the corresponding data of $E_lambda$. Indeed the error is bounded by a function with a double zero there. At zero $W_R=1$ with derivative $2 sum_(r in R)1/r$. At each $r in R$,
$ W_R (r)=product_(j in R, j!=r)(1-r/j)^(-2), quad
 frac(W_R'(r),W_R (r))=-2(1/r+sum_(j in R, j!=r)1/(r-j)). $
For $L_R$, put $a_r=L_R'(r), b_r=L_R (r)$ on $R_0$, so $b_0=0$. Set $z=2pi "i"(1-beta)$. In $2pi "i" hat(L_R)(beta)$ the positive integer samples give exactly
$ (z-lambda)/(exp(lambda-z)-1). $
Vanishing to order $2m$ inclusive at $beta=1$ therefore says that
$ sum_(r in R_0)(a_r+z b_r) exp(r z) $
has the same derivatives through order $2m$ at zero as $f(lambda-z)$. Equivalently, for polynomials $Q$ of degree at most $2m$,
$ sum_(r in R_0)(a_r Q(r)+b_r Q'(r))=[Q(partial_z) f(lambda-z)]_(z=0). $
Evaluate at $product_(j in R)(1-X/j)^2$ to obtain $a_0$. For each $r in R$ put
$ P_r (X)=X/r product_(j in R, j!=r)((X-j)/(r-j))^2. $
Use $P_r (X)(1-(X-r)P_r'(r))$ and $(X-r)P_r (X)$ to obtain $a_r$ and $b_r$ respectively. This proves the finite formula. The procedure uses the exact rational polynomials, and encloses the derivatives by power series division at zero. $square$

Removing negative nodes forces more decay at positive arguments but can increase $W_R$ near the removed nodes. We charge its full transform.

#heading(level:2,numbering:none)[Applying the interpolation to both boundaries]
Return to the spectral sums $A=sum X_j$, $B=sum X_j^(-1)$ of Appendix N, $d=256$. Write $a_0=16824/(2v)$, $a_1=a_0-1/v$ and let $b_0$ be that appendix's reciprocal cutoff. Conditional on both odd parities, the shortness test has its last included value at $a_1$ and its first excluded value at $a_0$. Use the parameters
#tab((18%,17%,19%,21%,25%),
 [Variable],[Period $P$],[Bandwidth index $k$],[Tilt $r$],[Target $T_0$],
 [$A$],[576],[1467],[$s=0.14$],[$a_0$ or $a_1$],
 [$B$],[256],[367],[$t=0.56$],[$b_0$])
Set $R=emptyset$ on $A$ and
$ R={-12,-30,-46,-73,-103,-130,-154,-169,-186} $
on $B$. In each row put $x=k(T_0-Z)/P$ for the indicated variable $Z$ and $lambda=r P/k$. Periodise $L_R,W_R,E_lambda$ at period $k$ in $x$. Denote the results by $L_i,W_i,E_i$ in row $i$. As in Appendix O the Fourier coefficients for the first two are the transforms of Lemma 44 at $j/k$ divided by $k$, times $exp(2 pi "i" j T_0/P)$ when written in the basis $exp(-2 pi "i" j Z/P)$. Only $abs(j)<k$ contribute.

Use the products $L_1 L_2-W_1 W_2$ with $a_0$, and $(L_1+W_1)(L_2+W_2)$ with $a_1$. Multiply both by $exp(s(a_0-A)+t(b_0-B))$, and the second also by $exp(-s/v)$. Call the results $F^-,F^+$ respectively. The coefficient of $W_1 W_2$ in the first product is now $-1$. For two negative factors use $L_i>=-W_i$. Otherwise $L_1 L_2<=E_1 E_2$ directly. All period images of the majorised exponential are nonnegative and the majorant includes the endpoint. Thus
$ F^--delta<=bold(1)_(S inter O)<=F^+, quad
delta=frac(1,(1-exp(-576s))(1-exp(-256t)))-1 $
by the same period argument. Here $125 cal(D)[1] delta<10^(-28)$. For either product the sum of absolute Fourier coefficients before the outside exponential is less than 1,500 by direct summation. Also $s A+t B>=2d sqrt(s t)$ and $s a_0+t b_0-2d sqrt(s t)<63$. This proves the bound $1500 exp(63)$ used with $L_-$.

#heading(level:2,numbering:none)[One site and two vanishing conditions]
In this calculation we may require $f$ to vanish at one root modulo $q$, or $f,g$ each to vanish at one root modulo the same splitting prime $p_0<=2^21$. Their roots need not be the same. Expand each requirement by averaging additive characters. A nontrivial character at a root translates the dual in the corresponding polynomial as in Appendix O. We also expand $h$ or $m$ at a single coefficient by Fourier series on $ZZ/52ZZ$. The sum of absolute weights for $L$ including the constant is below 200, and that for $N$ is below 4,000, counting all 1,024 positions. These are finite sums of cosines using the displayed definitions. The shift for such a character is $tau e$, with $e$ a real coefficient unit vector and $tau=k/M$ for $0<=k<M$. We can reverse all signs in the expansion of the even site functions.

Let $u,w$ denote angular frequencies on $A,B$, $a=1+s$, $p=a+"i"u$, $z=t+"i"w$. Write
$ H(y)=integral_0^infinity x exp(-p x-z/x) Omega(sqrt(2 x y)) dif x, quad chi=H(0), $
$ Z_0=chi(0,0), quad c=4pi^2 v, quad 648<c<649. $
Thus $H$ is the radial transform called $h$ in Appendix O. For each pair of angular frequencies, the Poisson calculation there gives a product of $d$ such factors at the corresponding shifted dual point.

When the modular characters are trivial and $tau>0$, retain the two dual points $0,-e$ *before* the site shift. Both have positive parity sign. The arguments in their products are constant across blocks, respectively $c tau^2/d$ and $c (1-tau)^2/d$, since each entry of $U$ has squared modulus $1/d$. For $tau=0$ retain just zero. With a nontrivial modular character retain no points. We call the retained sum the principal contribution.

#claim("Lemma 45 · Uniform remainder")[At each angular frequency and fixed site and modular characters, multiply the absolute dual remainder by $exp(s a_0+t b_0)$. The result is below $10^(-14)$, and below $10^(-19)$ if both modular characters are nontrivial. This includes the sum over both parity choices in each polynomial. No Fourier coefficients or modular averaging factors are included.]

#heading(level:2,numbering:none)[A shifted norm estimate]
For scales $V_j>=b>0$ and a dual point $l=(l_f,l_g)$ including the modular shifts, set
$ Q(l)=sum_(j=1)^d (abs((U l_f)_j)^2+abs((U l_g)_j)^2)/V_j, quad
G=(product_j V_j)^(1/d). $
Let $r_0=2$ when both modular characters are nontrivial, and one otherwise. On all remaining points both $l$ and $l+e$ have at least $r_0$ nonzero polynomials if $tau>0$. For trivial characters this uses both exclusions. With a nontrivial modular character, adding an integer to any coefficient does not remove the shift in the parity coset. For $tau=0$ use only $l$. The norm argument of Appendix O, with index at most $2^22$ in *each* polynomial, gives
$ Q(l)>=frac(0.94 r_0,G), quad Q(l+e)>=frac(0.94 r_0,G) quad (tau>0) $
since $0.94^256 dot 2^22<1$. The unit coordinate costs exactly $Q(e)=sum_j V_j^(-1)/d<=1/b$. The quadratic identity
$ Q(l+tau e)=(1-tau)Q(l)+tau Q(l+e)-tau(1-tau)Q(e) $
therefore gives $Q(l+tau e)>=0.94 r_0/G-1/(4b)$, also valid at $tau=0$.

#heading(level:2,numbering:none)[What the radial estimate must supply]
We use a positive measure $sigma$ on scales $V>=b$ such that
$ abs(H(y))<=integral exp(-y/V) dif sigma(V), quad
 M_i (delta)=integral V^i (V/b)^delta dif sigma(V) $
is finite for $i=0,1,2$ and $delta in {0,1/8,1/4}$. The mass of this measure is $q_* Z_0$. It suffices to obtain
$ abs(H(y))<=q_* Z_0 exp(-y/b) quad (0<=y<=f_* b), $
where $f_*>=1$, and to bound the rest by a mixture of mass at most $q_* Z_0$ after raising its smaller scales to $b$. Put any leftover mass at $b$. The stated local inequality then holds with this same mixture since every new scale is at least $b$.

#heading(level:2,numbering:none)[The radial factor near zero]
Use the probability density $x exp(-a x-t/x)/Z_0$ on $x>0$ and write $X$ for its variable, $nu_k=bb(E)X^k$. In each frequency rectangle bound $abs(chi)/Z_0<=q_0<=q_*<=1$ as specified below. For $A_y=Omega(sqrt(2X y))$, centring the phase $exp(-"i"(u X+w/X))$ and applying Cauchy–Schwarz gives
$ abs(H(y))/Z_0<=r abs(bb(E) A_y)+sqrt(1-r^2) sqrt(op("Var") A_y), quad r=abs(chi)/Z_0. $
We give the checks for the successive ranges of $y$.

*Up to $1/8$.* The first two terms of the cosine expansion give, as in Appendix O,
$ r(1-nu_1 y/4)+sqrt(1-r^2) y sqrt(nu_2-nu_1^2)/4+nu_2 y^2/48. $
This bounds the same ratio from above since $nu_1 y<=4$. If $q_*<1$, check that the expression increases through $r=q_0$ by comparing the two terms of its derivative at $y=1/8$. For $q_*=1$ the absolute quartic bound of Appendix O gives $1-nu_1 y/4+nu_2 y^2/48$ directly. Subtract $q_* exp(-y/b)$. Check $nu_2/24>=q_* /b^2$ so the difference is convex, then check both endpoints.

*From $1/8$ to 12.* Retain only the part through $f_* b$. At the nearest grid point $y_i$ of step $1/80$ use the two expansions in powers of $-y_i$ with coefficients
$ nu_j u_j, quad nu_j sum_(k=0)^j u_k u_(j-k), quad
 u_j=frac(1,2^j j!(j+1)!). $
They give $bb(E) A_(y_i)$ and $bb(E) A_(y_i)^2$. Indeed the square is the cosine average for a difference of independent spherical coordinates, conditional on $X$. Thus the cosine bounds of odd and even order in $y_i$ through degrees 59 and 60 enclose both values, even before taking expectations. These bounds follow by repeated integration starting with $cos x<=1$. The derivative of the spherical average is bounded by $X/4$ since $abs(sin u)<=abs(u)$ and the directional second moment is $1/4$.

Let $m_0,s_0$ be upper bounds on $abs(bb(E)A_(y_i))$ and the standard deviation, respectively. If $m_0^2(1-q_0^2)>=s_0^2 q_0^2$ one can take $r=q_0$ on its right with these upper bounds. Always one may use $sqrt(bb(E) A_(y_i)^2)$ by Cauchy–Schwarz. Add $nu_1/640$ to the better bound and compare to $q_* exp(-(y_i+1/160)/b)$.

*From 12 to $f_* b$ if needed.* The Bessel estimate of Lemma 24 and concavity give
$ abs(H(y))/Z_0<=frac(1.68,2^(3/4)) nu_(-1)^(3/4)y^(-3/4)<0.8 y^(-3/4). $
The ratio to the exponential is log-convex, so compare at the two endpoints.

#heading(level:2,numbering:none)[Damping both oscillatory tails]
Here the wide frequency range requires a different treatment of the integral in Lemma 24. For real $l>=0$ recall
$ P_l=p+l/z, quad k(l)=P_l^(-2) exp(-y/(2 P_l)), $
$ H(y)=k(0)-integral_0^infinity F(l) k(l) dif l, quad F(l)=Omega(2sqrt(l)). $
Keep the atom at zero and the interval $[0,1]$ with $abs(F(l))<=1-l/2+l^2/12$ by the alternating Bessel series. We split the rest into two integrals and move their contours separately.

Write $l=xi^2$, initially $xi>=1$. In
$ F(xi^2)=frac(2,pi) integral_(-1)^1 sqrt(1-v^2) exp(2 "i" xi v) dif v, $
take the principal square root above the open interval. For $-1<=op("Re")v<=1$, $op("Im")v>0$, the argument $1-v^2$ has positive real part. Extend vertically at both endpoints. The top edge vanishes exponentially for real $xi>0$, and indentations around the two simple branch points cost $O(epsilon^(3/2))$ at radius $epsilon$. Thus the integral is the sum of two terms, indexed by $eta=plus.minus 1$,
$ -frac(2"i"eta,pi) exp(2"i"eta xi)
integral_0^infinity sqrt(r^2-2"i"eta r) exp(-2 xi r) dif r. $

#heading(level:2,numbering:none)[The two rays]
Each term is analytic in $op("Re")xi>0$. At $xi=x+"i"eta g$, $g>=0$, use
$ abs(sqrt(r^2-2"i"eta r))<=sqrt(2r)(1+r/4) $
by squaring twice. The gamma integrals of orders $3/2,5/2$ give, for each term separately,
$ frac(1,2sqrt(pi) x^(3/2))(1+3/(16x)) exp(-2g). $

By conjugation suppose $w>=0$, and let $W>0$ bound $w$. For each sign use $g=h(x-1)$, $x>=1$, with
$ h=3/5 quad (eta=1), quad
h=min(1/2,0.12 t/W) quad (eta= -1), $
rounding the latter down to the next multiple of $10^(-24)$ if necessary. Throughout the region between the ray and the real axis,
$ op("Re")(xi^2/z)=frac(t(x^2-g^2)+2eta w x g,t^2+w^2)>=0 $
since $t(1-h^2)>2h W$ on the negative side. Thus $op("Re")P_l>=a$ and no pole is crossed. On a closing vertical edge $x=X$ we have $abs(P_l)>=X^2/10-17$ since $abs(z)<=10$, $abs(p)<17$. The preceding term is $O(X^(-3/2))$, $abs(k(l))=O(X^(-4))$ uniformly for $y>=0$ and $abs(dif l)=O(X)abs(dif xi)$. The integral over that edge is $O(X^(-7/2))$, justifying the two deformations. After the substitution we use the positive coefficient measure
$ dif C=frac(abs(xi) sqrt(1+h^2),sqrt(pi) x^(3/2))(1+3/(16x))exp(-2g) dif x $
on each ray. Include a unit atom at zero and the displayed quadratic bound times $dif l$ on $[0,1]$.

For every point of this measure put $P_l=R+"i"J$, $V=2abs(P_l)^2/R$. Its absolute contribution is at most $exp(-y/V) dif C/abs(P_l)^2$. When $V<b$ and $y>=f_* b$ replace its scale by $b$ with mass multiplier $exp(-f_*(b/V-1))$. The mixture now has the indicated lower cutoff. It remains to bound its mass and moments.

#heading(level:2,numbering:none)[A finite majorant for the mixture]
For clarity we specify the interval test, including what is rounded. On each ray start at $x=1$ and increase $x$ by $x/96$ rounded down to a multiple of $10^(-24)$ until the left endpoint $X$ has $g>=100$. On $[0,1]$ in the original variable use 80 equal intervals. Bound the positive density by upper endpoints of each factor, including the interval length. The exponential at a nonnegative lower argument $y$ can be bounded by $(1+y/65536)^(-65536)$, rounding the base and successive squares down before inversion.

With $W_0<=w<=W$, bound the real and imaginary parts of $l$ on the interval by $[A_0,A_1]$ and $[B_0,B_1]$. Along each ray $x^2-g^2$ and $x g$ increase. For the lower real-part bound $R_-$ use
$ a+min_(w in {W_0,W}) frac(t A_0+w B_0,t^2+w^2). $
The numerator is nonnegative throughout. Its ratio to the denominator is bounded below by the smaller endpoint value, since the numerator is affine and the denominator convex. Use the upper numerator and lower denominator for $R_+$. For the imaginary part of $l/z$ use interval arithmetic on
$ frac(t op("Im")l,t^2+w^2)-frac(w,t^2+w^2) op("Re")l. $
Include the extremum of the second scalar at $w=t$ when present. One may intersect the absolute bound with $(abs(l)+abs(op("Im")l))/(2t)$, since $1/(t+"i"w)$ lies on the circle of radius $1/(2t)$ centred at $1/(2t)$. Include $u$ by the triangle and reverse triangle inequalities to bound $abs(J)$ in $[J_-,J_+]$. Convexity in $R$ gives
$ V<=V_+=2 max_(r in {R_-,R_+})(r+J_+^2/r). $
Per unit of $dif C$ the mass after absorption is bounded by
$ min(1/(R_-^2+J_-^2), 2/(R_- v)) exp(-f_* (b/v-1)), quad v=min(b,V_+). $
Indeed $1/abs(P_l)^2=2/(R V)$ and $V^(-1) exp(-f_* (b/V-1))$ increases up to $b$ since $f_*>=1$.

#heading(level:2,numbering:none)[Fractional moments after filling the mass]
Check that the resulting total mass is at most $H_*=q_* Z_0$. After filling to $H_*$ at $b$, start the three moment sums at $H_*, b H_*,b^2 H_*$. The only extra terms have $V>b$. With $r=V/b$, their respective increments per unit of $dif C$ are
$ frac(2,R b) frac(r^delta-1,r), quad
frac(2,R) (r^delta-1/r), quad
4(1+J^2/R^2)(r^delta-1/r^2). $
The latter two increase with $r$. For the first, when $delta>0$,
$ frac(r^delta-1,r)<=min(delta(1-1/r),delta (1-delta)^(1/delta-1)) $
by concavity and maximisation. At $delta=0$ it vanishes. Use upper endpoints in the increasing bounds.

On either remaining infinite interval $X<=22000$, $h>=1/200$. For $x>=X$, $abs(P_l)<=17+2x^2/t<=21 x^2$ by the frequency limits, so $V<=882 x^4$. The density of $C$ is below $2 x^(-1/2) exp(-2g)$ by the formula on the rays. Thus each tail integrand, including the moment increment of order at most $9/4$, is bounded by $2 dot 882^(5/2)x^10 exp(-2g)$. Use $x^10<=X^10 exp(10(x-X)/X)$ and $10/X<=h$. The two tails combined cost at most
$ 4 dot 882^2 dot 30 dot 22000^10 dot 200 exp(-200)<10^(-25). $
Add $10^(-25)$ to each sum. All path and moment endpoints before this addition use outward rounding in units of $10^(-24)$. For fractional powers only square roots are needed. The lower bound on $pi$ in Appendix O suffices.

#heading(level:2,numbering:none)[Summing over all dual points]
We adapt Lemma 25. Use the unweighted estimate, or take $lambda in (0,1)$ and $j=d delta$ with $delta=1/8$ or $1/4$. In the latter case the split of $exp(-c Q)$ at each remaining point charges a factor at most
$ exp(649 lambda/(4b)) (frac(j b,2.71828 dot 648 lambda dot 0.94 r_0))^j
 product_i (V_i/b)^delta. $
Indeed apply $y^j exp(-y)<=(j/e)^j$ at $y=lambda c dot 0.94 r_0/G$ in the shifted norm estimate. In the unweighted case set $lambda=delta=0$ and the factor equal to one.

#heading(level:2,numbering:none)[Why upper moments suffice in the normalisation]
Let $m_i$ bound $M_i (delta)$ from above. Set $u=m_1/m_0$, $v=m_2/m_0$, raising $v$ if needed to at least $u^2$. Define
$ K(lambda,u,v)=sum_(k=0)^d (1+3 k/d) binom(d,k)
 (frac(0.0000235,(1-lambda)^2)((1-k/d)u^2+k v/d))^k. $
After removing the scalar part of the preceding charge, the integral of the remaining theta sum is at most $m_0^d K(lambda,u,v)$.

To verify this, include all dual points at coefficient $(1-lambda)c$. This sum with any common shift is bounded by the pivot product in Appendix O. Integrate over the product measure with one-coordinate measure $(V/b)^delta dif sigma(V)$. In the squared-minor expansion, for row sets $J,J'$ of size $k$ with overlap $l$, the exact factor before averaging over the row sets is
$ M_0^(d-2k+l) M_1^(2k-2l) M_2^l. $
All three exponents are nonnegative. Replace moments by upper bounds *at this step*. After division by $m_0^d$ we may increase each ratio to its rounded upper value. Lemma 25 bounds the expected value of $u^(2k-2l) v^l$ by $((1-k/d)u^2+k v/d)^k$ for $v>=u^2$. This proves the assertion, including the factor for the first pivot. It avoids taking an upper bound on a denominator separately in a ratio inequality.

Round $u$ upwards in hundredths and $v$ upwards to an integer, enforcing the square constraint after rounding. For the affine expression in $k$ inside the power in $K$, round the constant term and slope upwards in units $2^(-64)$ and then round each summand upwards on this grid. Finally multiply by the scalar part of the charge and by
$ exp(s a_0+t b_0)m_0^d <= 1.6 dot 10^8 (m_0/Z_0)^d. $
This last bound uses the normalisation calculated below. The two values of $r_0$ can take different minima. A frequency may always use the unweighted estimate even if the charge with a positive $lambda$ is too large.

#heading(level:2,numbering:none)[Reproducing Lemma 45]
Here are the numerical details needed to reconstruct the finite test. We use the elementary enclosures of Appendix N with 208 fractional bits unless a different grid was specified. Put
$ M'_j=integral_0^infinity x^(j+1) exp(-p x-z/x) dif x. $
Thus $M'_0=chi$, $M'_(-1)=-partial_z chi$ and
$ p M'_(j+1)=(j+2) M'_j+z M'_(j-1) $
by integration by parts, including $j=-1$. The ratios $M'_j/Z_0$ at zero frequency give $nu_j$.

*Block transform.* Use the series for $p^2 chi$ in Appendix N and its derivative with respect to $p z$. On $abs(u)<=16$, $abs(w)<=9$ we have $abs(p z)<160$ and $abs(log p+log z)<10$. Use the sum of the two right-half-plane logarithms. Evaluate from degree 96 down in the variable $p z/160$, scaling coefficients in advance. For both series a common error bound before multiplication by $1/p^2$ or $1/p$ is
$ frac(2 dot 97 (2 dot 97+14)160^97,97! 95!)<2^(-208) $
by the term ratios after the cutoff. To avoid fixed-point loss at $Z_0^256$, evaluate $exp(s a_0+t b_0)(2Z_0)^256$ before division by $2^256$. The resulting value lies below $1.6 dot 10^8$.

*Rectangles.* Bound $abs(chi)/Z_0$ at the vertices of a grid on $[0,16] times [0,9]$ of steps $1/8,1/4$ taking both relative signs. Add
$ (1.7/8^2+0.32/4^2)/8 $
to the largest vertex bound on each cell and cap at one. Indeed, after centring both variables in the characteristic function the pure second derivatives have moduli at most $op("Var") X<1.7$ and $op("Var")(1/X)<0.32$, as checked by the moment recursion. Linear interpolation in each variable costs at most its bound times the squared step divided by eight. This follows by Taylor expansion at the evaluation point and cancellation of the linear term. Apply the two estimates successively using convex combinations. The centring leaves the vertex moduli unchanged.

#heading(level:2,numbering:none)[Finite certificate parameters]
There are $128 times 36$ cells. In units of $1/8$ take the following endpoints for groups on the first axis,
$ 0,1,...,12,16,20,24,28,32,40,48,56,64,80,88,96,104,112,120,128. $
Retain each row on the second axis. In rows 0 through 8 and first groups starting below 10, halve the row for the contour estimate, taking the larger of each of the four sums. This leaves 1,008 groups for the checks.

For each group let $r$ be the maximum of its cell bounds. Use these choices of $(q_0,q_*)$, in order.
+ If $r<=0.20$ and the first endpoint is at least 96, use $(0.20,0.38)$. If $r<=0.25$ and the endpoint is at least 72, use $(0.25,0.40)$.
+ Otherwise round $r$ up with step $1/200$ above $0.98$, $1/100$ above $0.80$, $1/50$ above $0.69$, $1/20$ above $0.45$, using the first applicable rule and $0.45$ for all smaller values. This gives $q_0$. Take $q_*=max(q_0,0.73)$ for $q_0>0.65$ and $q_*=q_0+0.06$ otherwise.

Try the scales in the first applicable row.
#tab((34%,66%),
 [Condition],[Successive values of $b$],
 [$q_*>0.94$],[4.25 to 9 in steps of 0.25],
 [$q_*>0.83$],[5.5 to 16 in steps of 0.5],
 [$q_*>0.78$],[10 to 20 in steps of 1],
 [All remaining cases],[14 to 36 in steps of 2, then 40])
At each scale take the first of $2.1,2,1.8,1.5,1.2,1$ for $f_*$ passing the local test. Use the first such scale passing the mass check as well. Try the unweighted estimate, and if it exceeds $10^(-22)$, try both positive exponents and $lambda$ in $0.50,0.60,0.65,0.70,0.75,0.80,0.84$. With the maximum outside factor and both endpoint shifts charged as above, the checks on all groups give the bounds of Lemma 45. $square$

#heading(level:2,numbering:none)[Integrating the principal contributions]
For any site function $l$ let $hat(l)(k)=M^(-1) sum_(j=0)^(M-1) l(j) exp(-2pi "i"j k/M)$. At each angular frequency replace the origin term $chi^d$ for $L$ by
$ chi^d+1024 sum_(k=1-M)^(M-1) hat(h)(k) H(c k^2/(d M^2))^d. $
For $N$ drop $chi^d$ and use $hat(m)$. The signed indices count the two retained points for every nonzero residue and the single one for zero. These principal terms are for trivial modular characters. In a vanishing constraint they carry the reciprocal of the modulus, once per polynomial.

Use the coefficients of $F^-,F^+$ and put $exp(s a_0+t b_0)$ back after summation. Normalise each block by $Z_0$ as above. If $abs(chi)/Z_0<=0.8$, the local check with $q_*=q_0=0.8,b=10,f_*=1$ gives a bound of $0.8$ for the normalised block at all site arguments. This covers the whole region $abs(u)>=1$ or $abs(w)>=4$ by the grid test. For $abs(k)>=M/2$ use the check at $q_*=q_0=1,b=3,f_*=1$ to bound the normalised power by $exp(-648/12)$. The omitted contribution, allowing two copies of the site series, is at most
$ 2(0.8^256+exp(-648/12)) dot 1.6 dot 10^8 dot 4000 dot 1500<10^(-7). $
For the remaining arguments use the polynomial $sum_(i=0)^23 u_i M'_i (-y)^i/Z_0$ from the spherical average. The cosine remainder before taking powers costs at most $nu_24 (649/(8d))^24/(24! 25!)$ in each component. Sum with outward rounding and combine conjugate frequencies. The following intervals include the actual omission charge.
#tab((36%,32%,32%),
 [Principal sum],[Lower endpoint],[Upper endpoint],
 [$F^-$ with $L$],[0.09296760],[0.09296762],
 [$F^+$ with $L$],[0.10141688],[0.10141691],
 [$F^-$ with $N$],[0.00104059],[0.00104062],
 [$F^+$ with $N$],[0.00113837],[0.00113839])

#heading(level:2,numbering:none)[Completing the modular comparisons]
We also need two *unweighted* estimates, with neither norm test imposed. They cost much less than the corresponding estimates using $F^+$.

*Gaussian comparison.* Let $P$ specify either one root in each polynomial at the same splitting prime below $2^21$, or two distinct roots in the first polynomial modulo $q$. Let $D_P$ be the product of the indices, respectively $p_0^2$ and $q^2$. Then
$ abs(cal(D)[L bold(1)_P]-cal(D)[L]/D_P)<10^(-75). $
Indeed the two evaluations in one polynomial have rank two by the first two powers of the roots. The ideal index in one polynomial before the parity test is at most $q^2$ or $2^21$. Each nontrivial modular character, with either parity shift, has a centred representative of squared norm at least $0.92$ in a polynomial with nontrivial character, since $0.92^256 dot 2q^2<1$.

At distance $t_0<=1/2$ from an integer the Gaussian transform satisfies
$ sum_(k in ZZ) exp(-2pi^2 v(k+t_0)^2)<=1.001 exp(-300 t_0^2). $
This is the transform of $D_j$ by Poisson summation. For $t_0<=1/4$ the other terms relative to the nearest sum to at most $3 exp(-162)$ by successive ratios, using $2pi^2 v>324$. For larger $t_0$ the entire sum is at most four times its largest term, and $4 exp(-24/16)<1$. A marked site with factor $h$ has absolute mass below one, removing at most $1/4$ of the squared norm. The total error is therefore below $4 dot 1025 dot 1.001^1024 exp(-300 dot 0.67)<10^(-75)$ even before averaging the nontrivial terms within the character average. The trivial modular term includes the odd projections exactly.

*The extended table.* For a single prescribed root modulo $p_0$ let $b$ be the mass of the odd product of $B_j$ on one polynomial. Its mass with the root constraint is at most $b/p_0+6 dot 10^(-15)$. To prove this, apply the trigonometric bound of Appendix L to $T_j$ and add the extra mass $0.0000151$. Putting $x=exp(-128t_0^2)$, the absolute transform is at most
$ max(0.0002,1.001 x). $

For the latter inequality, $x^2+0.0000151<=1.001 x$ on $[0.0002,1]$ by convexity and the endpoint checks. Below that interval the cap suffices, as it does for the other branch of the trigonometric bound. In any nontrivial character the squared norm is at least $0.94$. If $j$ sites take the constant cap, bound the product by
$ 1.001^512 dot 0.0002^j exp(-128 max(0,0.94-j/4)). $
Checking $j=0,1,2,3$ shows that the bound for $j=4$ suffices. Multiply by two for parity. This proves the single-root estimate.

For a root pair in different polynomials multiply the two extended-table estimates. Here $b^2<=1.01559$. Subtract the unweighted Gaussian comparison. We obtain
$ cal(R)(P)<=frac(0.00136,p_0^2)+frac(4 dot 10^(-14),p_0)+10^(-27). $
Using only the total mass bound on $cal(R)$ separately for every pair would lose the result.

#heading(level:2,numbering:none)[Putting the four predicates together]
Write $l,u$ for the principal lower and upper sums with $L$, and $m,v$ for those with $N$. In the estimates that follow take their outward endpoints. Let
$ e=1500 dot 200 dot 10^(-14)+10^(-25), quad
e'=1500 dot 200 dot 10^(-19)+10^(-25), $
$ e_m=1500 dot 4000 dot 10^(-14)+10^(-25). $
These include Lemma 45, the site and angular coefficients, the period error and the replacement of $L_+$ by $L$ under the tests. Thus for $cal(D)[L_+ bold(1)_(S inter O)]$ the bounds are $l-e,u+e$. With one vanishing condition *on the same event* they are $l/q-e,u/q+e$, by averaging the characters. Similarly with $N$ use $m,v,e_m$.

For two conditions at $p_0$ in different polynomials, the upper bound with $L_+$ is
$ u/p_0^2+(2/p_0)e+e'. $
Only the trivial character pair contributes the principal term. At most $2p_0-1$ pairs have a trivial component, and the remaining pairs have the stronger dual estimate. The small non-spectral errors can be included in every character budget because averaging takes place with total weight one.

#heading(level:2,numbering:none)[The prime union and both endpoints]
At $q$ failure of coprimality requires failure of $I$. For the other splitting primes $p_0<=2^21$ put $D=512^2 sum 1/p_0^2$, $J=512^2 sum 2/p_0$ and $K=512^2 sum 1$. Enumerate $1024i+1$ for $1<=i<2^16$ by trial division through 8192. Every candidate lies below $8192^2$ and the first seven are divisible respectively by $5,3,7,17,3,5,67$, so self-division discards no prime. Among 7,765 survivors, 302 enter the small sum, giving
$ D<0.00606420, quad J<513.062, quad K=79167488. $
For the larger survivors use $512^2(1/p_0+2 dot 10^(-16))^2$ under $T$. Add the progression tail, higher degrees and large ideals of Appendix L, respectively $0.000003815$, $6 dot 10^(-10)$ and $0.000000227$. The sum $R_*$ of these charges including the larger survivors is less than $0.000019528$.

Set $P_*=D u+J e+K e'$. The lower comparison, first alone, then excluding failed root tests, gives the following lower bounds in turn,
$ s_0=l-e-1.1(v+e_m)-0.000094, quad
 s_1=s_0-512(u/q+e), $
$ s_2=s_1-P_*-R_* $
for $S O$, $S O I$ and $S O I C$, writing juxtaposition for intersection. The last subtraction uses $T$ for the remaining primes *after* the comparison. For $S O I C^c$ the two-root upper estimate and the residual bound instead give
$ P_*+0.00136 D+2 dot 10^(-14)J+10^(-27)K+R_*. $

It remains to bound $S O I$ from above. The upper comparison immediately gives $u+e+0.00136$ for $S O$. For $S O I$, subtract $512(l/q-e)$ and add back
$ binom(512,2)(1.01431/q^2+10^(-25)) $
by the two-term union inequality applied to $L_+ cal(D)$. In the intersections drop $S,O$, then use the two-distinct-root Gaussian estimate and $cal(D)[L_-]<10^(-29)$.

#heading(level:2,numbering:none)[The support correction in the upper bound]
Finally, $cal(B)$ dominates $0.8 cal(D)$ wherever $ell>=-0.2$, since $exp(-0.2)>0.8$. On $S O I$ use $bold(1)_(N>=1)>=N-binom(N,2)$. To bound the integral of the indicator on $ell>=-0.2$, first integrate the indicator on the whole event and then subtract the probability of $ell< -0.2$. Thus the upper comparison lets us subtract a further
$ 0.8(m-e_m-512(v/q+e_m)-0.000120-0.000004). $
In particular the last probability is subtracted just once, without multiplying by a maximum number of marks.

The rational comparisons in #raw("site_pair.py") use the unrounded intervals. The displayed rounded enclosures suffice as well. They give all assertions of Theorem 43. $square$

#pagebreak()
#heading(level:2,numbering:none)[How much loss can the fifth test cost?]
Let $rho=pr_T [S,O,I,C,"range fails"]$. A late failure either fails $C$, or passes $C$ and fails the coefficient bound. These are disjoint. Therefore
$ p_g>0.08675-rho, quad p_b<0.000647+rho. $
The four-test lower bound can be used without any assumption about the distribution of the correction. The following ceilings on $rho$ are *sufficient*. They need not be necessary.

#tab((22%,31%,47%),
 [Ceiling on $rho$],[Implication],[Use],
 [0.027131],[$p_g>0.059619$],[Delivery bounds of Corollary 21a. No bound on $p_b$ is required separately.],
 [0.02675],[$p_g>0.06$],[First of the two hypotheses in the availability test.],
 [0.02425],[$1/16<p_g<1/8$],[Excludes a power of two by Appendix H. The upper endpoint follows from Theorem 43.],
 [0.019353],[$p_b<0.02$],[Second hypothesis in the availability test. This ceiling suffices for both.])

In Theorem 35, substitution of $2^(-18)$ and $2^(-17)$ gives $0.012123875$ and $0.02267075$, respectively, as upper bounds on $rho$. Theorem 57 reaches the first three targets. Appendix AF separates large representatives from integer crossings. The narrower question about crossings there remains open. Theorem 23 is a weaker intermediate guarantee that also enters the cost analysis independently of this appendix.

The two comparisons apply to the same finite distribution and both count all odd-parity tapes. Neither changes the key generator. No argument here replaces the final canonical coefficient test with an independent rounding experiment, assumes a secret-sharing backend, or changes the error allowance for a malicious execution.

#pagebreak()
#heading(numbering:none)[Appendix AB · When can an attempt recur?]
An early pass may cost a first vector even when no reservation follows. But a good reservation usually ends its session. A bound that takes the largest possible cost per early pass and also the largest possible number of passes can count two incompatible cases. We keep the unknown fraction of good proposals until the last step. We also use the new three-test probability to control the numerical errors in private rounding.

#claim("Theorem 46 · Stopped interaction with the original widths")[For the protocols, observers and simulators of Theorems 3 and 18, the statistical error per enrolment in the arithmetic hybrid satisfies
#tab((69%,31%),
 [Procedure],[Upper bound],
 [T2 with an admissible §6 routine],[$2^(-141.04)$],
 [T2 with the exact solver],[$2^(-141.35)$],
 [T2 with recovery],[$2^(-141.36)$])
The last two bounds become $2^(-141.34)$ and $2^(-141.35)$ respectively with the unequal words in the online model of Corollary 38b. They require all its ideal resources and checks. All three rows use the computer-assisted three-test bound of Theorem 43. No four- or five-test estimate is needed.]

Use the comparisons of Appendix W in the same order. First charge rounding with reference $J'$, then the likelihood ratio of $J'$ to $U'$, then the lifts with reference $U$. As there, $U$ is exactly simulated. Write $E$ for passing $I,S,O$, with probability $p_E>0.08739$ by Theorem 43. An *entry* means reaching the first vector with sufficient blinders on an $E$ input. Write $x=pr["good" ∣ E]$. Use $(R,h)=(24,0),(3,0.98290),(3,1)$ for the three rows. The ring count $R$ is an expectation bound on a good grant in $J',U'$ by Appendix W. The chance of eventual success on a good grant in $U$ under uninterrupted continuation is at least $h$ by Appendices A and K.

#heading(level:2,numbering:none)[A common change of measure for two charges]
For each of $J'$ and $U$, use an auxiliary law with *all* first lifts at entries replaced by standard ones. Keep the same residues $Y$ and the actual continuation rules of the respective law. There are at most 80 entries. As in Appendix W, for any nonnegative functional bounded by $B$, its expectation in the original law is at most the auxiliary expectation plus
$ B Delta, quad Delta=80 n L_0 2^(-175), quad L_0=2935(q-1). $
The lifts in this comparison include those of early inputs that eventually fail. This prices an expectation. In particular the simulation still uses the genuine bad inputs.

#heading(level:2,numbering:none)[Entries, reservations and another attempt]
Under either auxiliary law the current input at entry has law $T$ conditional on $E$. At its grant it still has that law, even given its $Y$ and the scheduler’s history. The uniforms on nonzero residues make $Y$ independent of the input. The public blinder pattern and the new pads are independent of it as well. The command lengths and early bits on this event are fixed. All intervening decisions and messages from other sessions use independent tapes and the information so far disclosed. Thus the assertion holds inductively through interleavings, including if a grant never comes. This conditioning does not fix the blinders themselves or private proposal values.

In the auxiliary law for $U$, let $m$ be the expected number of entries. Each session has at most one last entry. Any other entry in that session led to a grant which would fail on uninterrupted continuation. Indeed an abort after any prefix, a refusal, incomplete service or a successful sample rules out a further entry in that session. At grant time we can presample the late comparison tape. Its conditional probability of failure is at most $1-h x$. Consequently
$ m<=64+16(1-h x), quad m sqrt(x)<=80-16h=:m_*. $
The second inequality follows since $(80-16h x)sqrt(x)$ increases through $x=1$. This argument counts unsuccessful grants even when the scheduler could have stopped on them. For an unfinished interaction one may count the last entry up to the current prefix.

#heading(level:2,numbering:none)[The second moments of the two inputs]
Keep $alpha_f,alpha_g,c_j,c$ from Appendix W. We will use
$ alpha_f^2+alpha_g^2<=16822, quad alpha_f^2<8500. $
For the second bound put $A=norm(f)_2^2$, $B=norm(g)_2^2$. On $S O$ the two have exchangeable roles. Therefore
$ p_E (alpha_f^2-alpha_g^2)=bb(E)[(B-A) bold(1)_(S O I^c)]<=bb(E)[(B-A)_+ bold(1)_(S I^c)]. $
The right side drops the orthogonal test only after taking a positive part. Apply the sign average of Appendix L to the level sets of $(B-A)_+ bold(1)_S$, fixing $g$, and sum over 512 roots. This bounds the expectation by
$ 512 (bb(E)[(B-A)_+]/q+16822 dot 2^(-183)). $
Before any tests the expectation in this expression is half the mean absolute difference. It is at most $sqrt(2n op("Var")(X^2))/2<372$, for a table coefficient $X$, since any two coordinates are independent even at fixed parity. In particular $alpha_f^2 < (16822 + 512 (372/q+16822 dot 2^(-183))/0.08739)/2 < 8499.676$.

#heading(level:2,numbering:none)[Both lift vectors]
Consider the §8 sum of charges under $U$. Charge the first vector on good inputs at entry, averaging over its fresh blinders. Charge a possible last vector on good inputs at the grant for the fixed first residues. Given $Y$, the blinder is determined by the private input and the first residues. Its last pad is still fresh. Its terms are nonnegative, so any later interruption is allowed. These functionals together are bounded on every path by
$ B_L=n L_0 (80 dot 2^(-175)+16 q 2^(-188)). $

In the auxiliary law the first charge at root $j$ uses
$ bb(E)[bold(1)_"good" abs(s_j-1) ∣ E]
<=sqrt(x) (q c_j alpha_f + 1). $
This follows by Cauchy–Schwarz, the second moment of Appendix W and $x<=sqrt(x)$. Appendix B gives the factor $2^(-176)$ for this expectation. Sum over roots and entries, using $m sqrt(x)<=m_*$.

For the last vector enlarge the charge in the auxiliary law to *all* grants. At fixed $Y$, pair $(f,g)$ with $(-f,-g)$. These have equal weight conditional on $E$. Write $b_j=[1/Y_j]_q$, $r_j=[Y_j/s_j]_q$ as in Appendix W. The two displacements at root $j$ are
$ floor(b_j r_j t_j/q), quad floor(b_j r_j t_j/q)-b_j t_j. $
The second uses blinder $q-r_j$. These integers have opposite weak signs, so the sum of their absolute values is $b_j abs(t_j)$ exactly. Symmetry is used before imposing the final tests. It follows that the expected last charge at these residues is at most
$ n q^2 alpha_g 2^(-189) S(Y), quad S(Y)=1/n sum_j c_j b_j/q. $

Let $J$ mark a grant at an entry. The mean $mu_S$ at entry is at most $c/2$ and the variance at most $c^2/(12n)$. On the measure summing entry probabilities let $j_*$ be the expected number of grants. For $m>0$, centre $J$ by $frac(j_*,m)$ and $S$ by $mu_S$. Cauchy–Schwarz gives
$ bb(E) sum_"entries" J S <= j_* mu_S + c sqrt(j_* (m-j_*)/(12n))
<=c(8+32/sqrt(12n))=:s_1 $
since $j_*<=16,m<=80$. The bound also holds for $m=0$. This allows dependence on the entire first vector.

#pagebreak()
#heading(level:2,numbering:none)[Total for the lifts]
For $a=m_* q c 2^(-176), b=q^2 s_1 2^(-189)$ we need an upper bound on $a alpha_f+b alpha_g$. For $0<=z<=sqrt(8500)$ the derivative of $a z+b sqrt(16822-z^2)$ is positive since $a^2 dot 8322>b^2 dot 8500$. Thus we can charge
$ B_L Delta+n(m_* 2^(-176)+a sqrt(8500)+b sqrt(8322)). $

#heading(level:2,numbering:none)[Rounding under a grant]
For this part use the auxiliary law for $J'$. Write $M_0=max_z D_z$ and put $u=1+X+...+X^(n-1)$, $V_0=norm(D u)_2/sqrt(n)$. In expressions involving $M w$ we retain the original matrix $M$ of §4. The following expectations are conditional only on $E$, and apply at each grant under this auxiliary law,
$ bb(E)_E M_0<114000, quad bb(E)_E V_0<35000, quad
bb(E)_E (a+b')<=2(17 dot 767)^256/p_E. $
Here $a,b'$ in the third estimate are the two scalar resultants.

To prove these bounds recall the moment comparison in Appendix W. For a real linear form in the unconditioned coefficients all even moments are bounded by those for independent centred normals of variance 17. Expand the power. The surviving terms have even exponents and nonnegative coefficients. At a fixed root take a random real linear combination of the four real coordinates of $(f(z),g(z))$ with independent standard normal weights. Its conditional eighteenth moment is $17"!!" D_z^9$. For normal inputs the four coordinates are independent with variance $17 n/2$. Consequently
$ bb(E) D_z^9 <= 10! (17 n)^9. $
The normal moment follows by integrating the four-dimensional density in polar coordinates, or expanding $(1-17 n t)^(-2)$. This comparison still holds after the two parity conditions since every monomial misses a coordinate in each polynomial.

Now $bb(E)_E M_0^9<=256 dot 10!(17 n)^9/p_E$. By transitivity of odd-power substitutions $bb(E)_E D_z<=16822$ and $bb(E)_E V_0^2=bb(E)_E D_z^2$ at any one root. Apply Hölder to $D_z^2=D_z^(7/8) (D_z^9)^(1/8)$. Finally each resultant is at most the corresponding squared length raised to 256. The unconditioned moment bound for that power is $product_(i=0)^255 17(n+2i)$ by the same termwise comparison with a normal squared length. There are at most 256 distinct coordinates per monomial. Parity leaves these expectations unchanged, and arithmetic–geometric mean gives the third estimate.

At a good grant the ring estimate below can use the order of any coordinate of $D^(-1)R/R$ modulo one. This order is the least $k>0$ making a row of multiplication by $k D^(-1)$ integral. In particular $k [X^0] D^(-1)$ is a positive integer, so $k>8900$ by the orthogonal test. This uses the positive constant coefficient of the inverse, the average of the reciprocals over all roots.

#heading(level:2,numbering:none)[Adding a fundamental cell]
Fix a good input. Write $y$ for one row of $M w$ and $z=y-floor((1-e)y)$ for the residual after the first floor of §5. Here $e=e_27$ and $norm(e y)_infinity<=eta_0=2^(-43)$. We claim we can couple $z$ to a uniform point $v$ of $[0,1)^n$ so that
$ bb(E) norm(z-v)_2^2<=0.00048 n. $

Since the resultants are coprime, $f$ and $g$ are each units modulo $D$. Indeed a maximal ideal containing $g,D$ would also contain $f$ or $f^*$ and hence both integer resultants. The other case is symmetric. Fixing $w_1$, the fractional part of either row is therefore within $e_r=2^(-157)$ in variation of the uniform law of $D^(-1) R/R$ by the ring collision estimate of Appendix W. This uses the residue bound on the hidden tent itself. The two rows need not be jointly uniform.

#pagebreak()
#heading(level:2,numbering:none)[Displacement on the torus]
Couple that fractional part to a uniform group element $y_0$. Independently take a uniform point $l$ of $[-1/2,1/2)^n$ and let $d=D^(-1) l$. Then $v=brace.l y_0+d brace.r$, with fractional parts taken coordinatewise, is uniform on the unit cube. Indeed the translates of this fundamental cell of $D^(-1) R$ by coset representatives tile the torus up to boundaries. Each $d_i$ has second moment
$ sigma^2=norm(D^(-1))_2^2/12 <1/(12 dot 789^2) $
by Parseval, $D_z>70$ and $[X^0] D^(-1)<1/8900$.

If the coupling matches, $z_i-v_i$ equals $-d_i$ unless the floors of $y_i-(e y)_i$ and $y_i+d_i$ differ. At fixed $d_i$, a disagreement on a match requires $(y_0)_i$ to lie in an arc around zero of length at most $abs(d_i)+2 eta_0$. Count this arc in the *unconditional* grid of $(y_0)_i$ given $d_i$, adding $1/8900$. Always $abs(z_i-v_i)<=1+eta_0$. Hence the mean square per coordinate is at most
$ sigma^2+(1+eta_0)^2 (sigma+2 eta_0+1/8900+e_r)<0.00048. $
This avoids imposing a uniformity assumption after conditioning on a matched pair.

#heading(level:2,numbering:none)[The last Newton floor]
Write $e=e_26^2+2^(-187)D r$ where $r$ is the vector of discarded fractional parts. At any root $abs(r(z))<=1/sin(pi/(2n))<0.637n$. Project onto the direction of the sum. The points $plus.minus z^i$, $0<=i<n$, are all $2n$ roots of unity of order dividing $2n$, and bounding by all positive projections gives at most the length of the sum of $n$ consecutive roots by a geometric sum.

#heading(level:2,numbering:none)[Pricing all the floors]
For $z$ denoting the residual again, split $z=(z-v)+(v-u/2)+u/2$. Bound the first and last terms under multiplication by $D r$ by Parseval. For the middle term the components are centred independent uniforms, so
$ bb(E) norm(D r (v-u/2))_2^2=n norm(D r)_2^2/12<=n^2 M_0^2/12. $
Using $norm(x)_1<=sqrt(n) norm(x)_2$ gives
$ bb(E) norm(D r z)_1<=n^2 (alpha M_0+beta V_0), $
$ alpha=1/sqrt(12n)+0.637 sqrt(0.00048), quad beta=0.637/2. $
For example the last term uses $norm(D r u)_1<=sqrt(n) sp(r) norm(D u)_2$. For the first use $norm(D r (z-v))_1<=sqrt(n) M_0 sp(r) norm(z-v)_2$ before taking expectations. Since $alpha+beta<1$, the argument of the new cost bound never exceeds $M_0$. The $e_26^2$ term has mean one-norm at most $n(1+eta_0)2^(-308)$ by its spectral bound and the deterministic bound on $z$. Add a grid charge for each coordinate. Thus the cost per ring draw is at most $d_1 (alpha M_0+beta V_0)$ where
$ d_1 (t)=2n((1+eta_0)2^(-308)+n t 2^(-187)+2^(-187)). $
The mean argument at an auxiliary grant after enlarging to all early inputs is below 14,200.

#pagebreak()
#heading(level:2,numbering:none)[Scalar displacement and total rounding charge]
For a scalar draw use Appendix W before replacing $a+b'$ by its maximum. This gives $d_2 (a+b')$ with
$ d_2 (t)=zeta (2^3600+2^74 t(1+2^(-149))/3)+4 dot 2^(-192). $
At a good grant the expected charge up to interruption is bounded by $R d_1+7d_2$ at the corresponding arguments by the fresh-search estimates in Appendix W. Thus apply the auxiliary comparison to the sum of these bounds at good grants only. Its pathwise ceiling is
$ B_R=16(R d_1 (2^21)+7d_2 (16822^256)). $
After the comparison we may enlarge to every grant, using the same nonnegative expressions in the spectral variables and resultants. We do not use a uniform quotient assertion on bad inputs. The total rounding charge with reference $J'$ is at most
$ B_R Delta +16(R d_1 (14200)+7d_2 (2(17 dot 767)^256/0.08739)). $

#heading(level:2,numbering:none)[Cancellation on the scalar strip]
The scalar comparison of Appendix W bounds the change in rejection probability by a sum of worst-case errors over kept points. Most of this sum cancels. Keep the notation $D_s,H_s$ of §7, but here write $D,H$ for these two integers. Put $A=a+b'$, $L=31 dot 2^3596$, $pi=31/32$. These are the width of the first offset projection, the size of the keep interval and the uniform keep probability. In particular $A/L<1/124$ by Appendix W. Fix both thresholds.

Let $F(y)=D pr[w_2=y mod D]-1$ on residues. Write $r=min(H mod D,(-H) mod D)$ and $t=r/D$. Then
$ 1/D sum_y F(y)^2=(D/H)^4 (2t^3/3-t^4+t/(3D^2))<=0.36 e_s^2. $
Indeed the centred counts for one half before dividing by $H$ are, up to sign and translation, the indicator of an interval of length $r$ minus $r/D$. Its self-convolution gives $F=D(N-r^2/D)/H^2$ up to translation, where $N$ is the triangular sequence with peak $r$ and lower positive terms $1,...,r-1$ each twice. Its sum is $r^2$ and its squared norm is $(2r^3+r)/3$. The case $r=0$ gives zero. For the inequality, $2t^3/3-t^4$ increases to $1/48$ at $1/2$, $D/H<=2^(-73)$, $e_s=2^(-148)$ and either $D>=10$ or $D=2$ divides $H$ since both resultants are odd.

By Theorem 1 the relative discrepancy $G(c)$ at each kept point is the mean of $F(e_2+phi c)$ over the $D$ offsets. Map each pair $(c,e)$ to
$ (c+e_1, e_2+phi c mod D). $
The map is injective. A preimage would determine the exact first output on that draw, unchanged by adding $D$ to the second input, and then its unique rounding offset. For a fixed first input $u$ such that $u-e_1$ is kept for every offset, *all* $D$ residues occur. There are at least $L-A$ such columns because the offset projection has span at most $A$. On each full column the sum of $F$ vanishes. On at most $A D$ remaining pairs use $abs(F)<=e_s$. Averaging over uniform kept points, with a square after averaging for the second estimate, gives
$ abs(bb(E)G)<=e_s/124, quad bb(E) G^2<=(0.36+1/124)e_s^2. $

#pagebreak()
#heading(level:2,numbering:none)[Likelihood and total]
On rejection the relative discrepancy is exactly $-pi bb(E) G/(1-pi)$. Thus in the stopped likelihood bound of Appendix W replace the scalar second-moment coefficient 31 by
$ k_0=pi(0.36+1/124+31/124^2). $
Use the original uniform bound $L_*$ on the prefix likelihood ratios. The full price of the two exact masks, including rejections, is now
$ (1+2^(-128))/2 sqrt(16(32R e_r^2+7k_0 e_s^2)). $
The arguments involving hidden state, partial disclosure and quantum observer states are unchanged. Adding the lift and rounding charges gives the following base-two logarithms, rounded for display.

#tab((42%,19%,19%,20%),
 [Charge],[Any routine],[Exact solver],[Recovery],
 [First vector],[−141.3552],[−141.6710],[−141.6771],
 [Last vector],[−144.0355],[−144.0355],[−144.0355],
 [Likelihood],[−146.3354],[−146.3362],[−146.3362],
 [Rounding],[−145.6214],[−148.6214],[−148.6214],
 [*Total*],[*−141.0452*],[*−141.3587*],[*−141.3636*])
The totals include $Delta(B_L+B_R)$. For discard and recovery the logarithms of the upper charges are approximately $-141.358667847$ and $-141.363622289$. The comparisons use the unrounded quantities.

#heading(level:2,numbering:none)[#metadata("Corollary 47 · Work and online simulation")Corollary 47 · Work and online simulation]
Using the same three-test certificate with the exact solver, including recovery, expected starts are below 916 and expected converted words below 5,174,216 under attack. Indeed use Proposition 37 with $beta=0.08739(1-2^(-218))$. There are fewer than 3,630,992 interval calls in expectation. In the unequal-word construction of Corollary 38b the expected weighted count is below $51073+3630992/1024<54619$. Thus we can add
$ 64 dot 2^(-256)+2^(-157) sqrt(2.492901 dot 54619) $
to the corresponding arithmetic bound before rounding. This proves the remaining assertions of Theorem 46. Under the same online assumptions, interval pads give a total below $2^(-125.20)$ and three equal high words below $2^(-141.02)$ by Propositions 37 and 38. The conditional transfer of Theorem 4, with two charges and the assumed residual $2^(-123)$, gives below $2^(-122.30)$. $square$

The rational certificate #raw("experiments/grant_budget.py") also checks the scalar sums, complete columns and endpoint conventions in 380 small cases. The bounds in this appendix do not reduce the worst-case resource ceilings, assume that attacks complete their sessions or give an error estimate for the network backend.

#pagebreak()
#heading(numbering:none)[Appendix AC · How much bias can discard introduce?]
A change of one in a rounding decision matters for the simulation with public thresholds. It need not change the probability of accepting a key in an honest session. We take advantage of two features of the latter question. A translation of a fundamental cell keeps its multiplicity. Also, once enough masks are kept, nearly all the ring failures result from a single parity pattern. For the scalar test we must control the probability of a whole gcd event in place of parity.

#claim("Theorem 48 · Late success and pointwise discard bias")[Fix *any* good input of §2 before its fresh masks. With the exact public algorithm, under uninterrupted honest execution, the probability $p(k)$ that the finite T2 discard procedure succeeds from that point satisfies
$ 0.9829375738617 < p(k) < 0.9829375738620. $
In Theorem 10 each of the two relative errors at every key is below $2^(-171)$, and both variation distances there are below $2^(-173)$. The relative bounds compare to a common reference probability far more precisely than the printed interval on $p(k)$.]

This theorem is conditional on having a good input for the *late* calculation. It gives no lower bound on how often such inputs arise. For the conditional key law all the hypotheses of §11 remain in force. In particular the public solver ignores the thresholds, the first lifts affect the early tests only through their residues and the caller takes the first success. We can therefore integrate over the thresholds. The proof is independent of Appendix AA.

#heading(level:2,numbering:none)[A common point for the public tests]
Use the uniform experiment of Appendix A. A kept ring point is uniform on the cube of integer width $B=2(2^26-4151)$ in each coordinate. Call a point odd if the sum of its coefficients is odd. As in Appendix A the parities are fair.

#claim("Lemma 49 · Failure with at least one odd point")[Given $l$ independent uniform kept ring points, let $P_l$ be the probability that no pair passes. Then
$ 0<=P_16-2^(-16)<2^(-43), quad 0<=P_68-2^(-68)<2^(-99). $]
*Proof.* All-even points force failure. For any other parity pattern fix the first odd index *using only that pattern*. Condition on the point $y$ at this index. The other points are independent with their prescribed parities. It suffices to test each against $y$. Let $I_p$ indicate $p ∣ nm(y)$ and let $cal(P)$ contain the splitting primes $p=1 mod 1024$ up to $2^24$. For each companion the conditional failure probability is at most
$ Z(y)=0.04+sum_(p in cal(P)) v_p I_p, quad v_p=n/p+2n/B. $

#heading(level:2,numbering:none)[Bounding the other causes of failure]
At $p in cal(P)$ use the root union in Appendix A. For the remaining cases use the following estimates.

+ The norm of $y$ is positive and below $2^15616$, so at most 650 distinct primes above $2^24$ divide it. Conditional on the other coefficients, a prescribed irreducible factor at such a prime determines at most one residue for the constant coefficient. With parity fixed its probability is at most $1/p+2/B$. Charge $650(n/2^24+2n/B)$.
+ For residue degree two and $p<=2^24$, there are three progressions modulo 1,024, starting no earlier than 1,535 by Appendix A. The possible residues are 511, 513 and 1,023. The sum is at most
  $ 3 dot 256 dot 9 (1/1535^2+1/(1024 dot 1535)) $
  by the first term and an integral, using $1/p+2/B<=3/p$.
+ For $d=2^j>=4$, $a=2^(10-j)-1$, the remaining sum is at most
  $ 2 sum_(j=2)^8 (512/d) (2/a)^d (1+a/(d-1)). $
  Drop the parity condition at cost two and sum $(2/p)^d$ as in Appendix A.
+ A small embedding of the pair’s Gram element requires a small embedding of the companion, costing at most $256 dot 4/B$. These charges sum to less than $0.04$.

#heading(level:2,numbering:none)[A simultaneous root estimate]
For any subset $J$ of at most 67 primes in $cal(P)$,
$ bb(E) product_(p in J) I_p <=1.02 product_(p in J) (n/p) $
under the odd law of $y$. Choose one root at each prime. The vanishing conditions and odd parity form one coset of an ideal of index $V=2 product_(p in J) p$. Surjectivity follows by choosing just a constant coefficient by the Chinese remainder theorem. There is a nonzero element of the ideal with coefficients bounded by nine in magnitude since $10^512>2 dot 2^(24 dot 67)$. Take a difference of two elements of $brace.l 0,...,9 brace.r^512$ with identical evaluations and parity.

Its 512 signed shifts form a basis of a full sublattice by irreducibility. The centred fundamental tile has maximum-norm radius at most $9n/2$. Counting the tiles about points of the box in each sublattice coset, then summing over the index of this sublattice in the ideal, gives at most $(B+9n)^n/V$ points. Divide by the $B^n/2$ odd points and sum over root choices. The extra factor $(1+9n/B)^n$ is below 1.02.

#heading(level:2,numbering:none)[A moment bound for the common point]
The failure probability for a prescribed parity pattern with an odd point is at most $bb(E) Z^(l-1)$. Expand this power. Every coefficient is nonnegative and repeated indicators collapse to one. By the preceding comparison, up to a single factor 1.02 it suffices to bound the moment with independent Bernoulli variables of means $n/p$.

We have $v_p<=0.042$ and $sum_p (n/p)v_p<=sum_p v_p^2<0.015$ by the split-prime calculation of Appendix A. For power series with nonnegative coefficients use $1+U<=exp(U)$ coefficient by coefficient when $U$ has zero constant term. Thus for the moment generating function in this last experiment we have the coefficientwise bound
$ exp(0.04 t) product_(p in cal(P)) (1+(n/p)(exp(v_p t)-1))
<=exp(0.04 t+frac(0.015,0.042)(exp(0.042 t)-1)). $
To obtain the right side use $v_p^k<=v_p 0.042^(k-1)$ for the $k$th derivative in the exponent for $k>=1$.

If $M_j$ are the derivatives at zero on the right, $M_0=1$ and
$ M_(j+1)=0.04 M_j+0.015 sum_(i=0)^j binom(j,i) 0.042^i M_(j-i). $
Rational iteration gives $1.02 M_15<2^(-43)$ and $1.02 M_67<2^(-99)$. More generally $P_0=P_1=1$ and for $2<=l<=68$ we have
$ 2^(-l)<=P_l<=U_l:=2^(-l)+(1-2^(-l))min(0.015, 1.02 M_(l-1)). $
The constant 0.015 in the minimum uses just one of the pairs at the odd index, averaging over the point at that index as in Appendix A. Put $U_0=U_1=1$. This proves the lemma. $square$

#heading(level:2,numbering:none)[A race between two counters]
Use limits of $m$ keeps and $r$ rejections. Extend the tape after any successful pair until one limit is reached. Let $k$ be the resulting number of keeps. Its law at keep probability $p$ is
$ w_k=binom(r+k-1,k) (1-p)^r p^k quad (k<m), $
$ w_m=1-T(m+r-1,r,1-p). $
Indeed if the rejection limit wins, the last draw is a rejection. Otherwise at least $m$ successes occur in the first $m+r-1$ draws of a continued tape.

The actual search fails precisely when no pair in this prefix of $k$ keeps passes. This holds even though a passing pair would stop the real search sooner. Thus in the uniform calculation with ring keep probability $pi$ the failure probability is
$ R(m,r)=sum_(k=0)^m w_k P_k, quad p=pi=(1-4151/2^26)^512. $
Use $P_k=1$ for $k<2$ and the two bounds just proved for all other terms. Approximating this sum by putting every short list into failure would give only a one-sided bound. In particular that shortcut cannot price a rare recovery path to high relative accuracy.

#heading(level:2,numbering:none)[Returning to finite ring masks]
Fix the good input. For a kept $c$, call $(2 W_1)^n pr[gamma=c]-1$ the relative discrepancy. We shall need
$ abs("relative discrepancy")<0.90 e_r, quad
abs(2 pr["even" ∣ "keep"]-1)<0.061 e_r, $
where $e_r=2^(-157)$. In this part $M,L$ are the matrices of §4 and $V=nm(D)$. Use $e=e_27$ acting on each row, $T=2^187$ and
$ K=n(2^(-308)+2^(-166)) >= norm(e)_1 $
by §5. For the proof, decompose $M w=y+z$ into its integral and fractional parts. The possible $z$ represent the $V$ classes of $M ZZ^(2n)\/ZZ^(2n)$. This is a count over classes. We make no uniformity assumption on the actual fractional parts.

The first floor in §5 is $y+l$, where
$ l=floor(z-e(y+z)), quad norm(e(y+z))_infinity<=2^(-43) $
on the support. Mark positions within $2^(-43)$ of an integer in $z$. At an unmarked position $l_i=0$. At a mark near zero $l_i$ is $-1$ or 0, and at a mark near one it is 0 or 1. Take $l^0_i$ to be the midpoint of the allowed set, and let $I_i$ be the mark indicator. The actual output of the two floors is $x=y+d$ with
$ d=floor(z-e(z-l)+tau). $
Compare it with the rule using $l^0$ in place of $l$. In the latter, the shift $d^0$ depends only on $z,tau$.

For each $z$ take $h_i$ to be half the $i$th entry of the product of the entrywise absolute multiplication matrix of $e$ with $I$, separately on the two rows. The perturbation from the midpoint is at most $h_i$. For a prospective integer $d$ put
$ t=z-e(z-l^0)+tau-d. $
A sufficient condition for the actual choice is $h_i<=t_i<1-h_i$ for every $i$. A necessary one is $-h_i<=t_i<1+h_i$. Both counts also bracket the midpoint rule.

#heading(level:2,numbering:none)[Counting the affected classes]
For a given $z,d$ the offset is $L(z-d)$. It is integral since $L z$ is integral. For either count $norm(z-d)_infinity<1+2K$, so the first input always fits by $4150(1+2K)<4151$. As in Theorem 1, all draws for this offset and $c$ have the specified first input and a single second residue. Indeed, take $x$ over all preimages of $c$ under the first row of $L$, and put $w=L(x-d+z)$. Then $floor(M w)=x-d$. Inner events are disjoint since $z$ and the actual $d$ are unique. The outer sum can only overcount.

The probability weight of each candidate in the scaled count lies between $(1-0.834 e_r)/V$ and $(1+0.834 e_r)/V$ by direct substitution in the collision expression of Appendix W. There is one midpoint candidate per class. At fixed $z$, after averaging the thresholds, the difference in *either direction* between the actual weighted sum and this reference is therefore bounded by
$ frac(1+e_r,V) frac(b_z,1-b_*), quad b_z=sum_i (2h_i+2/T), quad b_*=2n(K+2/T). $
This follows by multiplying the individual interval counts as in §11. For the upper difference use the excess over one in the outer multiplicity. For the lower use the number missing from one in the inner multiplicity.

#heading(level:2,numbering:none)[Marginal law of the marks]
*#metadata("Lemma 49a · Uniform marginal of a rounding class")Lemma 49a.* In the uniform count over $cal(Z)=M R^2\/R^2$ each fractional coordinate has the uniform law on a cyclic grid of order $k>8900$. This statement concerns the classes in the count, before weighting them by the hidden draw.

*Proof.* Put $H=D^(-1)R\/R$. The two rows of $M w$ in §4 are in $D^(-1)R$. Varying $w_2$ at $w_1=0$ gives $-D^(-1)g w_2,D^(-1)f w_2$. Each separately ranges over all of $H$ because $f,g$ are units modulo $D$ by Appendix AB. Varying $w_1$ can only translate within $H$. The row map $cal(Z) arrow.r H$ and then the projection to the image of a coefficient are surjective group maps with equal-sized fibres. The finite image modulo one is the grid of multiples of $1/k$. Signed shifts give the same order for every coordinate, so $k$ is the least positive multiplier making $k D^(-1)$ integral. Appendix AB gives $k>8900$. Each class is counted once under the midpoint rule, whatever its shift. We can therefore average its perturbation cost over precisely this uniform set. $square$

Each mark contributes $norm(e)_1$ to $b_z$. Its probability in this count is at most $2 dot 2^(-43)+1/k$ by counting grid points in the closed arc. Linearity suffices even for perfectly correlated marks. If the positive integer $k[X^0] D^(-1)$ is at least two then $k>17800$. If it equals one, the integral polynomial $k D^(-1)$ has positive evaluations with mean one. Their product is a positive integer, so every evaluation is one. Thus $D=k$ is constant, $k<=16822$ and all Newton iterates are scalars. In this case $norm(e)_1<=2^(-308)+16822 dot 2^(-187)$.

The larger bound after including the mark probability comes from the first case. In total the difference in relative discrepancy at each kept point is at most
$ frac(1+e_r,1-b_*) (2n K (2 dot 2^(-43)+1/17800)+4n/T)<0.058 e_r. $
Adding the midpoint discrepancy proves the first claim.

#heading(level:2,numbering:none)[The parity of a kept point]
Write $G_0 (c)$ for the midpoint discrepancy. It averages translates of the second residue discrepancy at $phi c$. Here $phi f=-g^*$ and $phi g=f^*$ in the quotient, by the identity in §4. Take $h$ to be one of $f,g$ for which the *other* polynomial has one-norm at most 2,075. We can do this since the sum is at most 4,150. Both polynomials have odd parity.

At a shift by $h$ of $c$, one uniform half of the hidden draw can absorb the corresponding change of the second residue by a shift of one-norm at most 2,075. This changes the half law in variation by at most $2075/W_2$, by box overlap. Convolve the signed difference with the centred relative discrepancy of the other half. Hence, for two points in the keep box,
$ abs(G_0 (c+h)-G_0 (c))<=2 dot 2075/W_2 ((1+6083256/W_2)^n-1). $
Sum $(-1)^(sum c_i) G_0 (c)$ over that box. The shift reverses parity. Add the shifted expression and divide by two, using the displayed estimate on the intersection. Each boundary loses at most a fraction $norm(h)_1/B<=2935/B$ by the union bound. Thus for the uniform average over the keep box the absolute value of this signed mean is at most
$ 2075/W_2 ((1+6083256/W_2)^n-1)+2935/B dot 0.834 e_r. $
The constant term has zero signed mean. Add $0.058 e_r$ and divide by $1-0.90 e_r$ to condition on keep. This proves the parity claim.

#heading(level:2,numbering:none)[Translation and expansion in a scalar cell]
Now let $a,b$ be the resultants in their original order. Abbreviate $A=a+b,D=a^2+b^2,H=H_s,W=2^3600,T=2^192$ and use the two-by-two scalar matrices $L,M$. We prove that at each kept $c$, finite computation changes $2W pr[gamma=c]$ from its exactly rounded value by less than $2^(-189)$. The estimate concerns the integrated probabilities with both experiments using the same threshold grid.

The intermediate floor to 192 bits can be dropped inside the last floor because the threshold is a multiple of $1/T$. The actual output is thus $floor((1-delta)M w+tau)$, for a number $0<=delta<=zeta$ independent of the draw, with $zeta$ as in Appendix W. Fix the target output $x=M(c,v)$ where $v=phi c mod D$ and $phi=a/b mod D$. These $v$ enumerate the integral solutions. In this argument $v$ ranges over all the integers in the indicated class.

Write $u=w-(c,v)$. The actual offset set is
$ cal(E)'=brace.l u in ZZ^2: (1-delta) M u+tau-delta x in [0,1)^2 brace.r. $
Write $cal(E)$ for its version at $delta=0$. Set $p(v)=(H-abs(v+1))_+/H^2$. In either calculation a nonzero contribution requires $abs(v)<=2H$. Indeed $L x$ differs in each coordinate from $(1-delta) w$ by at most $A$, and $A<=D<=H/2^73$. For these $v$ we have
$ delta(norm(x)_infinity+2)<=zeta(2^3600+2^75 dot 16822^256+2)<2^(-148)=:t. $
Thus $norm(M u)_infinity<=1+t$ for either offset set by the defining condition. The first draw fits since $A(1+t)<2^3595$. The contribution from this $v$ to the scaled probability is exactly the threshold average of
$ sum_(u in cal(E)') p(v+u_2) $
or its counterpart for $cal(E)$. As in §4, at any thresholds each counted solution and offset specify one draw, and the rounded output uniquely identifies the solution.

#heading(level:2,numbering:none)[Paying for the difference of the cells]
In each of the $D$ classes of $M ZZ^2$ modulo $ZZ^2$ count the allowable integer translates. In either coordinate the admissible interval has length $1/(1-delta)$, so at least one integer occurs. Two integers can occur only for thresholds in intervals of length $delta$ repeated with period $1-delta$. This follows by requiring two consecutive translates, spaced by $1-delta$ after scaling, both to land in the unit interval. The half-open intervals have length $delta$. A point in one and a point two periods later differ by at least $2-3delta>1$. Thus at most two intervals meet $[0,1)$, even at grid ties. With the two independent uniform grid thresholds the mean cardinality of $cal(E)'$ exceeds $D$ by at most
$ D ((1+2(zeta+1/T))^2-1)<5D/T. $
The intersection with $cal(E)$ contains the exact cell contracted by $t$ at both boundaries, by the bound on $delta(norm(x)_infinity+2)$. Its mean size is at least $D(1-2(t+1/T))^2$. Thus the mean size of the symmetric difference is less than $D 2^(-144)$.

In the difference of the sums first replace the weight by $p(v)$. Since $abs(cal(E))=D$, summing the error in cardinality with this weight costs at most $5(1+e_s)/T$ by the scalar residue bound. The remaining weights cancel exactly on the intersection. Their deviations from $p(v)$ are at most $2 A/H^2$ by the slope of the tent. There are at most $5H/D$ possible $v$. Hence the total change in scaled probability is below
$ 5(1+e_s)/T+10 dot 2^(-73) 2^(-144) < 2^(-189). $

#heading(level:2,numbering:none)[Divisibility in an interval]
Write $Q=31 dot 2^3596$ for the keep length. Use $G(c)$ from Appendix AB, averaged over the thresholds. Its absolute value is at most $e_s=2^(-148)$. Its mean over the keep interval has magnitude at most $e_s A/Q$. Thus the mean for finite rounding has magnitude below $0.00676 e_s$. We need the change in this mean on passing to multiples of an integer $d<=128$. In the following argument $1<=d<=128$.

By Appendix AB, $G$ is an average of translates of $F(phi c)$ with translation in the residue variable. Each successive difference of $F$ has magnitude at most $D/H^2<=4e_s/D$, by the triangular sequence. In its discrete Fourier expansion on residues modulo $D$ the constant term vanishes. For an index $j$ represented by $0<abs(j)<=D/2$,
$ abs(hat(F)(j))<=1/(H^2 sin^2(pi j/D))<= e_s/j^2. $
The first inequality squares the magnitude of a geometric sum divided by $H$ for one half. The second uses $abs(sin(pi j/D))>=2abs(j)/D$.

#heading(level:2,numbering:none)[Three cases for the progression]
The good-input condition gives $gcdop(a,b)=1$. Both are odd since $X^512+1=(X+1)^512$ modulo two and neither polynomial vanishes at one modulo two. Thus their multiplication maps are invertible modulo two and their integral determinants are odd. Relabel so $a<=b$. Then $phi a=plus.minus b mod D$, $a<=8411^256<2^3338$ and $phi$ is a unit modulo $D$. An odd prime $p$ dividing either resultant contributes a factor $p^f$ to it, $f="ord"_1024 (p)$. Indeed reduction modulo an irreducible factor of degree $f$ gives a quotient of the principal-ideal quotient of size $p^f$. Every nonunit resultant is at least 12,289, by enumerating $p^f$ for odd primes below this limit. For odd $p<=128$ their minimum is $127^8>2^55$.

Let $N=floor(Q/128)$. We show that restricting the mean of $G$ to multiples of $d$ changes it by less than $2^(-37)e_s$. All the estimates below are in units of $e_s$. The translates in the Fourier formula cost only phases.

+ If $b<2^60$, then $D<2^121$. The case $D=2$ is uniform. Otherwise $D>=12289^2$. In full periods of $D$ terms along the progression only multiples of $D/gcdop(D,d)$ survive in the Fourier sum. The unrestricted full-period mean is zero. Thus the change, including incomplete periods in both means, is at most
  $ 4 (128/12289^2)^2+4 dot 2^121/N. $
  Here $sum_(j>=1) j^(-2)<=2$. An incomplete period in an average of at least $N$ terms costs at most $2D/N$.
+ If $b>=2^60$ and $a,d$ are coprime, a translation by at most 127 steps of size $a$ reaches any residue class modulo $d$ from the zero class. Each step costs at most $4b/D<=4/b$ by the successive differences on the circle of length $D$. Each end of the translated interval differs by at most $128a$ integers, so at most $2 dot 128 a$ integers are unmatched. Charging twice the unmatched count divided by $N$ also covers the change of normalisation. The bound $128 dot 4/2^60+(4 dot 128 a+4)/N$ applies to every class and hence to their mixture.
+ Otherwise $gcdop(a,d)>1$ has an odd prime divisor at most 128, so $a>2^55$. For $0<abs(j)<=2^42$, let $m$ be a least absolute residue of $j d phi$ modulo $D$. Then $a m plus.minus b j d$ is a multiple of $D$ for one sign. It cannot be zero by coprimality of $a,b$ and $0<abs(j)d<a$. Since $b abs(j)d<=D/2$, we have $abs(m)>=D/(2a)$. The exponential sum on any segment of the progression has magnitude at most $D/(2 abs(m))<=a$. The same reasoning applies at step one because $a$ is large. Charge the higher frequencies by their absolute sum. The two means together cost at most $2(4a/N+2 dot 2^(-42))$.

Each bound is strictly below $2^(-37)$. Returning to finite rounding and normalising by the keep probability now gives
$ abs(p_d/m_d-1)<2^(-36) e_s quad (d<=128), $
where $p_d$ is the probability of divisibility given keep, and $m_d$ its uniform counterpart. Indeed the numerator of the relative error is at most $2^(-37)e_s+2 dot 2^(-189)$, with denominator at least $1-0.00676e_s$. For all $d$ the single-point estimates give $1.01 e_s$ instead, also valid for the atom at zero.

#heading(level:2,numbering:none)[Six integers, including the all-zero tuple]
For six independent kept values with probability $p_"zero"$ of zero at each draw, the probability of gcd one is
$ sum_(d=1)^(Q-1) mu_"M"(d) (p_d^6-p_"zero"^6). $
Here $mu_"M"$ is the arithmetic Möbius function. The divisor sum over a positive integer is the indicator of one, by expanding over its distinct primes. Every nonzero absolute value is below $Q$. This proves the formula including the subtraction for the all-zero tuple.

Put $o(t)=t/(1-t)$. A product of factors within $u$ of one changes by at most $o(l u)$ for $l$ factors and $l u<1$. For $d<=128$, $sum m_d^6<= (1+128/Q)^6(1+1/5)<2$. For $128<d<=2^100$ use $m_d<=(1+2^(-100))/d$. Above that point through $Q-1$ use $m_d<=2/d$. Thus the change in the probability of passing the gcd test is less than
$ C=frac((1+2^(-100))^6,5 dot 128^5)+frac(64,5 dot 2^500)+Q^(-5), $
$ H_g=2 o(6 dot 2^(-36)e_s)+C o(6 dot 1.01e_s). $
For the uniform probability use $1/Z_6$, where $Z_6=sum_(i>=1) i^(-6)$. Indeed multiplying the absolutely convergent Möbius series by this sum gives one. The error in replacing $m_d^6$ by $d^(-6)$ is at most $192/(Q d^5)$ by the mean value theorem. Including $Q^(-5)$ and the missing tail $1/(5(Q-1)^5)$ gives total error below $2^(-3500)$. The script sums through 4,096 with the integral bound on the rest.

#heading(level:2,numbering:none)[Combining the late events]
*Proof of Theorem 48.* At fixed good input the ring and scalar streams are independent when presampled. The keep sequence of each stream is independent of its list of conditional kept values. These facts apply at finite precision as well as to the uniform comparison.

When the keep probability $p$ changes by at most $p u$, the binomial tail $T(m,j,1-p)$ changes by at most
$ W(m,j,p,u)=p u j binom(m,j) (1-p(1-u))^(j-1)(p(1+u))^(m-j). $
Indeed differentiation of the binomial sum cancels adjacent terms. Take upper bounds on the two remaining factors throughout the interval. The scalar waiting charge is therefore $H_s'=W(12,7,31/32,0.00676 e_s)$.

For the ring put $u=0.90 e_r$. Take $m=16,r=9$ in the counter calculation. For each list length $k<16$ with weight $w_k$, every keep probability has relative error at most $u$ and each rejection at most $32u$ since $pi<32/33$. Conditional on keep, the numerator and the normalisation each cost one factor per point. Thus we can charge
$ H_1=o(333u) sum_(k=0)^15 w_k U_k $
for the short lists, since $3 dot 15+32 dot 9=333$. The assertion holds even on a list of length zero. In using $o$ here, a factor or its reciprocal with original error $x$ lies between $1-x$ and $1/(1-x)$.

For the full list split failure into all points even and the remaining disjoint event with an odd point. Price the former by the conditional parity estimate, and the latter by the conditional pointwise bound at 16 keeps. Price the change of $w_16$ itself on the uniform failure probability. Since the new weight is at most one, it suffices by Lemma 49 to charge
$ H_2=2^(-16) o(16 dot 0.061 e_r)+2^(-43) o(32u)
  +(2^(-16)+2^(-43))W(24,9,pi,u). $
Thus $abs(p(k)-p_0)<=H=H_1+H_2+H_s'+H_g$ by changing the ring, scalar waiting and scalar gcd probabilities one at a time.

#tab((42%,31%,27%),
 [Source of discrepancy],[Factor that makes it small],[Logarithm of charge],
 [Ring, all list lengths],[Parity and the odd-index test],[−173.035],
 [Scalar waits],[Whole columns],[−173.047],
 [Scalar gcd],[Divisibility comparison],[−180.150])
Here the logarithms to base two are rounded for display. For example, the aggregate probability used to price *all* short lists in $H_1$ is below $1.035 dot 10^(-11)$. The much larger binomial probability of failing to reach 16 keeps by itself would not capture the chance of success on an earlier pair.

For $p_0$ multiply $1-R(16,9)$ by $1-T(12,7,1/32)$ and the uniform gcd probability. This gives the stated interval even after widening by $H$ on either side. For the relative and variation bounds the *same* $p_0$ applies at every key. Use $2H/(p_0-H)$ and $H/(2(p_0-H))$ respectively, by Appendix E. The relative-error upper bound has base-two logarithm approximately $-171.010747$. This proves Theorem 48. $square$

#heading(level:2,numbering:none)[How often does recovery pay for its two circuits?]
#claim("Corollary 50 · Two fallback intervals")[Fix any early input with coprime resultants before the masks at its grant. Under uninterrupted continuation of Appendix K, let $P_R,P_B$ be the invocation probabilities of the private solution and private binary gcd respectively. Then
$ 1<2^68 P_R<1+2^(-31), $
$ 1.13575<2^86 P_B<1.13577. $
The upper bounds hold at any early input, including with interruptions. With the circuit ceilings of Appendix K, expected cost for the two exceptional Boolean circuits is below 0.007813 ANDs per grant. This excludes conversions, all ordinary work and mask production.]

*Proof.* For coprime resultants the scalar stage always passes on continuation. The uniform probability of private solution is $R(68,30)$. Use the bounds for *all* the list lengths from Lemma 49 and the fresh-draw comparison of Appendix K with the ring collision estimate of Appendix W, at additive cost $97(e_r+d_r)$. With noncoprime resultants the ring search cannot start.

For the scalar stage use the arbitrary-gcd comparison of Appendix K. Its conditional quotients are uniform on an interval of $M>2^262$ integers containing zero. The list of six is independent of the chance of getting enough keeps. Let $A=T(29,24,1/32+2^(-262))$ and $B=29(e_s+d_s)$, bounding the uniform exhaustion probability and the cost of the comparison, respectively. Put
$ S=sum_(2^16<=p<=2^21, p " prime") p^(-6). $
On a coprime input any common prime in this sum forces the binary test, including on an all-zero list. Use the first two terms of inclusion and exclusion. With a single prime the deviation of its multiple frequency from $1/p$ is at most $1/M$. For two primes the product is below $2^42$. Thus
$ P_B>=(1-A)((1-2^(-241))^6 S- (1+2^(-220))^6 S^2/2)-B. $

On any input, a binary test after six keeps requires a common prime at least $2^16$ of the six quotients, or all zero. Zero lists are already counted by the small end of the prime sum. This uses the multiplicity argument of Appendix K. Above $2^21$ through $2^120$ allow a relative multiple-frequency error of $2^(-142)$ and sum over all integers. Above $2^120$ to $M$ use $2/p$. No larger prime is necessary since every nonzero absolute quotient is below $M$. Hence
$ P_B<=A+B+(1+2^(-241))^6 S
+ (1+2^(-142))^6/(5 dot 2^105)+64/(5 dot 2^600). $
Sieve by primes through the square root and round each summand of $S$ down to multiples of $2^(-200)$, with total error below $2^(-179)$. This proves both intervals. Stopping can only prevent an invocation. For the cost use $2^61 P_R+2^30 P_B$ as in Proposition 19. $square$

The exact arithmetic in #raw("experiments/late_law.py") also tests the two cell counts at 2,176 small points and threshold settings. A short-tape enumeration checks early stopping for four small pairs of limits. The script enumerates triples on short weighted intervals to check the zero correction. These finite illustrations do not enter the estimates.

#pagebreak()
#heading(numbering:none)[Appendix AD · Checking a sum with rushing]
The simultaneous commitment in Appendix G fixes the corrupt residuals before the honest ones become visible. For the authentication proof it suffices to fix *one sum*. This permits a different use of the ideal multiplication triples. We give the reduction here, then show in Appendix AE how to use just one kind of authenticated triple for the entire online computation.

#claim("Theorem 51 · Residual checks from triples")[In Theorem 12 remove simultaneous commitment and release. Keep the common authenticated channel with abort, ideal preprocessing and controllers, the serial check rule and key retirement. In each communication phase a corrupt party can wait for all honest messages before sending its own. With extra ordinary arithmetic triples, the authentication term per enrolment can be replaced by
$ 64(2^(-256)+1/P). $
If only the prime field is used it is at most $128/P$. No factor for the number of parties, gates or releases occurs in either term. Using Theorem 43 for the total, with the strict limits, exact public solver and unequal words the mixed protocol still gives an overall bound below $2^(-141.34)$ on discard or $2^(-141.35)$ with recovery.]

#heading(level:2,numbering:none)[Resource and order]
As in Appendix G the channel delivers a single authenticated record of each phase to all honest parties or aborts before further use. Messages have unique session, opening and phase labels. No honest message of the next phase is sent before the preceding record is complete. A stall merely leaves a prefix with its lock held. One can also have an agreed terminal abort. This order permits rushing within every phase. Agreement on a common record, absence of rollback and the two controller limits remain assumptions.

First open value shares as in Appendix G. Fix their common reconstruction $y$. Party $i$ has the residual
$ r_i=m_i-alpha_i y in K, $
where $K=bb(F)_P$ or $bb(F)_(2^256)$. In the second case use a fixed binary basis. Every party $v$ serves as verifier. For the other parties choose public maps $E_(i,v):K arrow.r bb(F)_P^l$ such that, for any fixed subset $C$ excluding $v$,
$ sum_(i in C) E_(i,v)(r_i) quad "determines" quad sum_(i in C) r_i. $
No efficient decoding by the verifier is needed. In the prime field take the identity with $l=1$. We give binary encodings below.

#heading(level:2,numbering:none)[One row of the check]
Use one fresh triple per verifier and per coordinate of these maps. In a row for $v$ suppress both indices and write $E_i$ for the scalar map. Give party $i$ its additive shares $a_i,b_i,c_i$ of independent uniform $A,B$ and their product $A B$ in $bb(F)_P$. These are exactly the value shares of an unused triple of Appendix G. Discard its tags. All rows are independent of the earlier data, subject to the common authentication keys if the unused tags are also given out.

The following three phases are over the common channel. Rows of *this scalar only* can share phases.

+ Each $i!=v$ sends $d_i=a_i+E_i (r_i)$. Finish every row before the next phase.
+ Each party announces one residual $r'_i$ for use in all the rows. For each verifier $v$ every $i!=v$ also sends $b'_i,c'_i$. Honest parties send the designated values. Verifier $v$ sends none of its three triple shares in its own row.
+ Everyone requires $sum_i r'_i=0$ in $K$. Verifier $v$ votes to accept only if this holds and, in every one of its rows,
  $ Z=a_v+sum_(i!=v)(d_i-E_i (r'_i)), quad
  c_v+sum_(i!=v)c'_i=Z(b_v+sum_(i!=v)b'_i). $
  Use the reconstructed value only after all votes are affirmative. Retire both session keys on any non-pass, including malformed messages. Never use a check triple twice.

In an honest run $Z=A$, so the product test always passes. The check is a local equation on broadcast and preprocessed data. It does not call the arithmetic service recursively.

#heading(level:2,numbering:none)[Why the first phase fixes enough]
*Proof of Theorem 51.* Use the simulator and prescribed shares of Appendix G. Fix one honest verifier $v$ for the proof. Let $C$ be the corrupt set. For every row of $v$ put
$ U=sum_(i in C)(d_i-a_i), quad
Delta=U-sum_(i in C) E_i (r'_i). $
Here $a_i$ is the original share, regardless of local changes. The analysis uses the vector of these $U$'s even though the verifier does not know it.

The $a_i$ of a fresh triple are jointly independent uniform field elements. Indeed their sum is uniform and the sharing is uniform given that sum. The same holds independently for the $b_i$. Conditional on both vectors, the $c_i$ excluding any one party are still independent uniforms. The tags held by a proper corrupt subset are independent uniforms even given these values and the keys, by projection in Appendix G. This remains true if all preprocessing is provided at the beginning.

Consequently all honest first-phase masks hide the residuals, even from a corrupt verifier and even jointly over all rows. They use different independent shares, including across different verifiers. Conditional on earlier history and the corrupt preprocessing, one can sample the honest first messages uniformly. In particular the adversary must fix every $U$ without learning the honest residuals from this phase.

At $y=x+e$ for intended value $x$, let $r_H$ be the sum of honest residuals. With the notation of Appendix G,
$ r_H=alpha_C x-m_C-e sum_(i in H) alpha_i. $
On clean checks $e=0$ even the individual honest residuals are independent of the honest key shares by the offset representation. The additional messages and votes on those checks are functions of those residuals, fresh triples and public or adversarial data. In particular a deviation with $e=0$ that passes does not invalidate the independence needed at the next opening.

#heading(level:2,numbering:none)[Paying once for an accepted error]
At the first nonzero $e$ in the session, $r_H$ is uniform in $K$ given the information determining $U$. To see this one may also fix the semantic calculation and the offsets of nonpivot honest parties, and expose the first-phase messages without exposing their honest masks. The independent honest key sum still occurs with a nonzero coefficient. A fixed vector $U$ admits at most one sum of corrupt residuals opening it faithfully, by the property of the maps. Thus the probability of both acceptance and $Delta=0$ on all rows of $v$ is at most $1/abs(K)$. This bound is on a joint event. Conditioning further on a willingness to finish would not be valid.

Suppose instead there is a row with $Delta!=0$. Fix all second-phase messages, even those chosen after seeing the honest residuals. Take the first such row in a public order. In that row $Z=A+Delta$. Write
$ u=sum_(i in C)(b'_i-b_i), quad w=sum_(i in C)(c'_i-c_i). $
Acceptance at $v$ requires
$ A B+w=(A+Delta)(B+u), quad
B Delta=w-(A+Delta)u. $
Even given all $a_i$ and all $b_i,c_i$ except those of $v$ in that row, $B$ is uniform. This follows from the sharing description above, with $c_v$ fixed *by* the product equation after sampling $B$. Neither $b_v$ nor $c_v$ of this row was sent. All the other rows have separate triples. Thus one may select the row after all second-phase choices without losing uniformity of the selected multiplier. The displayed equation has one possible $B$. Charge at most $1/P$. No corrupt message affecting that equation can be revised after a vote.

The simulator samples the extra triples and faithfully computes even the honest responses to inconsistent data and the votes on a failing check. It can use the actual intended opening in the initial comparison of Appendix G, then the replacements in that proof. No extraction of corrupt residuals before the second phase is required. Until an accepted error, correct openings advance exactly the prescribed state and an abort retires that lifetime. A first nonzero error either has this terminal effect or incurs the charge just proved. Summing over 64 lifetimes and taking the smaller tag field in the mixed case proves the authentication bounds. These arguments use conditional uniform classical data. The same simulator works with the classical interface to quantum observers of §8.

For the quantitative assertion use Corollary 47, replacing the authentication term *before* rounding. The increment is $64/P<2^(-449.99)$. With full pads the two online bounds are below $2^(-141.35)$ and $2^(-141.36)$, respectively. With interval pads both are below $2^(-125.20)$, and with three equal high words both are below $2^(-141.02)$. The rational checks are in #raw("experiments/residual_rows.py"). $square$

This result emulates the specified online calculation directly. It does not realise a general simultaneous commitment functionality. For example, distinct tuples of residuals with the same aggregate can have the same first-phase constraint.

#heading(level:2,numbering:none)[Binary residuals over the prime field]
A row per binary digit would work for $N<=P$. Packing makes a substantial difference. In all cases partition the other parties for verifier $v$ into groups of size at most $g=min(N-1,P-1)$. Use separate rows for the groups. Every nonverifier contributes to *every* row, with zero map outside the group. Within a group encode bits as digits of radix $g+1$, taking the largest block length $t<=256$ with $(g+1)^t<=P$. If there are fewer than $t$ bits in the final word, fill with zeros. In any subset sum the digit counts are between zero and $g$. There is no carry or wrap. The parities of the counts determine the sum in $K$. Add these sums across groups. This deals even with unbounded finite party counts.

The cost per opening beyond transmitting values and residuals consists of $N l$ arithmetic triples, $3N(N-1) l$ field elements broadcast and $N$ votes, counting one broadcast item once. No claim of minimal communication is intended. The next result minimises the number of rows in a particular encoding model.

#claim("Proposition 52 · Minimum number of coordinates for a common affine encoding")[For $2<=N<=2^64$, suppose all parties other than a given verifier apply the same affine map of the 256 bits to $bb(F)_P^l$. Affinity is over the prime field on the binary inputs. Their aggregate must determine their XOR. The least possible $l$ is
$ l_* = min brace.l j>=1 : P^j >= N^256 brace.r. $
It is attained by an explicit map that also works for every fixed subset of those parties.]

*Proof of necessity.* Subtract the constant term for the known number of senders. With $N-1$ senders the integer count vector $x$ of ones ranges over $brace.l 0,...,N-1 brace.r^256$. Indeed the first $x_j$ senders can have bit $j$ set, independently for each $j$. Let $T$ be the linear part. If $T x=T x'$ then $x,x'$ have identical componentwise parities. Subtract that common bit vector on both sides and divide both vectors by two. They are still in the box and have equal images since two is invertible. Applying the same reasoning repeatedly gives $x=x'$. Thus all $N^256$ count vectors have distinct images. This proves the lower bound.

#heading(level:2,numbering:none)[Distributing digits across words]
For ordinary packing with $N=2^16$ one fits 28 counts in a field element and needs ten words. The bound allows nine. We construct an encoding by distributing the remaining four counts over the nine available words, keeping enough space in each to undo rounding. The same argument handles all the sizes in the proposition.

Put $b=N$, $l=l_*$ and take $k$ maximal with $b^k<=2^288$. If $k l>=256$, ordinary packing suffices. Otherwise put
$ r=256-k l, quad L=b^k, quad m=floor(P/(L+r(b-1))). $
In particular $2^224<L<=2^288$. We will have $m^l>=b^r$.

#heading(level:2,numbering:none)[Decoding and the finite width certificate]
Write the first $k l$ counts as $l$ base-$b$ words $X_i$ of $k$ digits each and the remaining $r$ counts $y_j$ as $Y=sum_(j=0)^(r-1) b^j y_j$. For $1<=i<=l$ use the linear form
$ Z_i=X_i+sum_(j=0)^(r-1) rnd(P b^j/m^i)y_j mod P. $
Here the rounding is to any fixed nearest integer. In applying this to a sender, use its individual bits for all counts. In a sum of encodings the same formula holds for the actual counts.

Read the base-$m$ digits of $Y$ starting with the least significant. Suppose that $Y_0=Y mod m^(i-1)$ is known. Take any integer representative of $Z_i$. The next digit is
$ rnd(frac(m,P)(Z_i-(L-1)/2)-frac(Y_0,m^(i-1))) mod m. $
Indeed before the final rounding the argument differs from an integer congruent to the desired digit by at most
$ frac(m,2P)(L-1+r(b-1)) < 1/2. $
This follows by replacing the rounded weights by their exact values, at cost at most half the sum of the remaining counts, and using $0<=X_i<=L-1$. Changing a representative adds a multiple of $m$. After $l$ digits we have the exact $Y$ since $Y<b^r<=m^l$. Subtract the known contributions to find each $X_i$ in its ordinary range. The decoding works at every point of the box, including the extreme digit counts.

It remains to prove the integer capacity claim. We have $l<=36$ and
$ m L/P >= 1-r(b-1)/L-L/P > 1-2^(-150) $
by the bounds on $b,L$ and $P>2^455$. For $j=1,...,36$ form
$ u_j=min(2^64,floor((P^j)^(1/256))). $
The 36 integer inequalities
$ (2^100+1) u_j^256 <=2^100 P^j $
hold. A reproducible certificate is to apply integer square root eight times to $P^j$, verify the adjacent 256th powers, cap at $2^64$ and compare the two integers. These are the worst endpoints for each possible $l$. In particular
$ (m L)^l >= (1-36 dot 2^(-150)) P^l
>= (1-36 dot 2^(-150))(1+2^(-100)) b^256 > b^256. $
This proves the capacity claim and the proposition. $square$

#tab((29%,23%,23%,25%),
 [Parties],[Prime residual],[Simple binary],[Optimal affine binary],
 [2 or 3],[1],[1],[1],
 [16],[1],[3],[3],
 [64],[1],[4],[4],
 [$2^16$],[1],[10],[9],
 [$2^64$],[1],[37],[36])
The entries count rows for *one* verifier. The certificate also checks the decoding on 4,964 count vectors in three smaller fields. Its smaller games enumerate post-disclosure choices and the marginal before a vote. These are finite checks of the proof, independent of any network implementation.

#pagebreak()
#heading(numbering:none)[Appendix AE · One field and one type of correlation]
Can all the specialised inputs to the online computation be reduced to one ideal source? The main obstacle is to supply exact private random bits and conversion pads without unbounded rejection. There is an elementary optimal use of the two independent elements inside one multiplication triple.

#claim("Theorem 53 · Prime-field online realisation")[Keep the common authenticated channel of Appendix AD, the serial schedule with permanent retirement, and the ideal controllers for names, counters, abort and delivery. In each session grant only the arithmetic key shares and independent authenticated multiplication triples in $bb(F)_P$ with exactly the sharing law of Appendix G. No Boolean setup, matching bits, full pads, public coin or simultaneous commitment service is required.

For the strict profile and the exact public routine, with up to $N-1$ static corruptions, the additional gap above the arithmetic hybrid is below $2^(-448.99)$ per enrolment. Adding the Appendix AB charge with Theorem 43, the total is below $2^(-141.35)$ for discard and $2^(-141.36)$ for recovery. Honest conditional sampling is unchanged, including exactness for recovery. The computation has finite ceilings.]

We retain the handle interface and scope of Theorem 12. A record of authenticated shares is not exported. The extra cost in ideal triples is large. Even just the uniform inputs and conversion pads have a ceiling near $10^11$ triples for two parties. This is a reduction of assumptions about correlations. It does not supply the preprocessing, authenticated channel or controllers.

#heading(level:2,numbering:none)[An exact private bit]
#claim("Lemma 54 · Two linear openings of one triple")[Let $A,B$ be independent uniforms of a field of odd order $P$ and $g$ a nonsquare. Given sharings of $A,B,C=A B$, one can obtain a shared fair bit independent of the two public openings on success. Only one of the $P^2$ input pairs fails. With deterministic operations on a single such pair this is the least possible number of failures. For $P>=7$ a single affine opening cannot suffice on any successful fibre when success is public and the returned bit is affine on that fibre.]

*Construction.* Open $C$. If $C=0$ take $lambda=1$, otherwise $lambda=g C$. Open $S=A+lambda B$. Both openings are linear in the three shared elements at the time of use. Put
$ D=S^2-4lambda C=(A-lambda B)^2. $
If $D=0$, report failure. Otherwise fix a public square root $d$ of $D$ by a deterministic convention. Return a sharing of
$ frac(1+(A-lambda B)/d,2). $
No secret multiplication is required. In the prime field we take $g=7$ by §9. One could search the finite field for the smaller root. We give a bounded shorter procedure below.

*Proof.* When $C!=0$ a zero discriminant would give $A^2=g C^2$, which is impossible. When $C=0$ it forces $A=B=0$. Every other fibre has the two distinct points $(A,B)$ and $(lambda B,A/lambda)$, interchanged by an involution. Indeed $A$ satisfies $X^2-S X+lambda C=0$ and $B=(S-A)/lambda$. The involution negates $A-lambda B$, so the two equiprobable inputs give opposite bits for each transcript. With a fixed slope instead, a whole line would give a zero discriminant.

The total number $P^2$ is odd. A balanced deterministic output even without the transcript must discard at least one input. For the one-opening claim, the level sets of an affine form in $(A,B,C)$ are the whole plane, lines, or after translation and scaling the curves $u v=c$. The first two types have odd size. At $c=0$ the two axes have odd union size $2P-1$. At $c!=0$ an affine output reduces on the fibre to $s+t u+w/u$. If nonconstant, each value occurs at most twice by a quadratic equation. Just two values therefore cannot cover the $P-1>4$ points. A constant fails the balance requirement. This proves the assertion in its restricted model. $square$

#heading(level:2,numbering:none)[Public square roots with a fixed bound]
Write $P-1=2^h u$ with $h=228$ and $u$ odd. For nonzero square $D$ start with
$ x=D^((u+1)/2), quad t=D^u, quad c=7^u, quad m=h. $
Then $x^2=D t$, $c$ has order $2^m$ by the certificate in §9 and $t^(2^(m-1))=1$. While $t!=1$ take the least $i$ with $t^(2^i)=1$. Thus $1<=i<m$. Put $b=c^(2^(m-i-1))$ and replace
$ (x,t,c,m) arrow.r (x b,t b^2,b^2,i). $
The new $c$ has order $2^i$ and the two old elements $t,b^2$ each have that order. Both raised to $2^(i-1)$ give the unique element of order two, so their product has order dividing $2^(i-1)$. This preserves the invariants. The index decreases strictly. Take the smaller of $x,-x$ in the ordinary representatives at termination. All steps use public values.

#heading(level:2,numbering:none)[Circuits in one field]
Use §9's prime field for every wire. On bits, negation is $1-x$, AND is a product, XOR is $x+y-2x y$ and selection is affine after one product. Use the triple method of Appendix G for each secret product. In particular, a return from bits to the field just combines bits with their public weights. No cross-field correlation is needed.

For conversion of a field element to bits, use the full pad of Appendix G. To obtain one candidate pad generate 456 private bits by Lemma 54. Check in secret whether the unsigned word is below $P$, and disclose the resulting bit. This needs at most 456 products. In order from the low end let $t$ be the comparison of the processed portion, starting at zero. At input bit $x$ use $(1-x)t$ if the corresponding public bit of $P$ is zero, and $1-x+x t$ otherwise. A higher differing bit supersedes the previous result. The return value for an accepted word is its bit vector and the linear combination with weights $2^i$ evaluated in the prime field.

At the semantic level these candidates are independent. Given any fixed pattern of public acceptances, the accepted pads are uniform on $[0,P)$ and independent of the pattern. Use the first required number. The next calculation bounds the probability of a short supply. All openings, including flags, thresholds, products within this comparison and *both* openings for each private bit, use the checks of Theorem 51.

#heading(level:2,numbering:none)[A schedule that preserves the conditional law]
Do not generate a variable supply whose failure probability depends on the successful key. Prepare fixed blocks at three public boundaries. Use the same conservative sizes for discard and recovery.

#tab((22%,14%,18%,22%,24%),
 [Boundary],[Calls at most],[Pads needed $w$],[Other bits $a$],[Bit trials $s$],
 [Attempt start],[4,176],[2,978],[216,608],[1,575,488],
 [Entry before reciprocal],[80],[32,768],[0],[14,943,120],
 [Just after grant],[16],[303,881],[30,782,137],[169,352,785])
At each boundary reserve $s=a+456(w+2)$ fresh triples as bit sources. A failed sign trial or fewer than $w$ accepted pads out of $w+2$ candidates causes terminal abort with key retirement. Discard unused inputs. No shortage restores a spent reservation. In implementing the table one can allocate maximal lists separately for each session and access them only on reaching a boundary. The displayed counts bound consumption across sessions.

*Counting.* The start uses two table samplers with $16(n+1)$ bits apiece, allowing both parity classes for the last coefficient, 1,024 trials of 14 bits, and $n(175+188)$ lift bits. Allocate both lifts here even if the second is never used. The 2,978 converted words are $1024+1024+930$ by §10. An entry charges the reciprocal. The grant block covers the remaining calls of Appendix K, namely
$ 97 dot 2561+2048+17960+1025+2877+29 dot 627+59+1024+12288. $
It includes all threshold words. Its other bit count is
$ 97 n(27+2 dot 104+2 dot 187)+29(3601+2 dot 7262+2 dot 192). $
Each pad budget even counts returns from bits. Only a conversion to bits needs the pad.

#heading(level:2,numbering:none)[Simulation of the supply]
*Proof of Theorem 53.* First separate the event of accepting an incorrect opening, bounded by $128/P$ across the enrolment by Theorem 51. A failed forged check can still reveal honest residuals. They are simulated with the same keys and shares even on that check.

To simulate the additional data before an accepted error, use the nonpivot shares and tag offsets of Appendix G. Generate the first two public values of each sign trial by sampling a dummy uniform pair and computing $C,S$. The first can be released ahead of the second. Its opening does not require a secret sign. At a nonzero discriminant keep only the public coefficients for the share updates. The semantic bit can be supplied independently by Lemma 54, whatever the public pair. In particular the simulator need not know the bit to form the nonpivot and corrupt coordinates of its sharing. Never use the other private values of the source triple again. This represents the *joint* state even for a stop between the two openings. As before, the pivot's value at a later opening is determined by the semantic observation and the prescribed remaining shares.

Give every comparison its correct public flag from a dummy independent word. The other observations in its circuit are masked by fresh product triples. Conditional on the flags the semantic accepted pads can be fresh independent uniforms. Thus the full-pad openings are uniform even given all earlier public tests and the simulated coordinates. These facts are about joint generation before the adversary chooses to stop. They do not require that a sign or pad remain uniform after disclosure of a function of it. Generate threshold coins and blinder patterns using the designated tape positions and the transcript interface of §3. For instance one can open the bits of an independent public threshold in order at the specified request and couple an interruption to a prefix of its ideal release.

Replace natural shortages by a comparison with a working supply, coupling through the first shortage. All trials can be presampled independently at the indicated blocks, even for a scheduler stopping within them. If $u$ denotes the corresponding entry in the calls column, put
$ B=sum u s=10484332048, quad J=sum u(w+2)=19928208,
  quad rho=(2^456-P)/2^456. $
A shortage of pads, assuming valid signs, requires three rejected words in one block. Including sign failures, the additional gap is at most
$ 128/P+B/P^2+sum u binom(w+2,3) rho^3 <2^(-448.99). $
The second term is below $2^(-878)$ and the third below $2^(-600)$. This comparison is for a stopped interaction. It bounds the probability of a natural shortage in an honest-prefix calculation before any accepted error. Maliciously forced stops are already simulated. Adding the unrounded arithmetic terms of Theorem 46 gives the two total bounds.

#heading(level:2,numbering:none)[Conditioning on honest delivery]
Fix a fresh attempt with any honest failed prefix from which delivery is still possible. To deliver it must use all three blocks. Their success has probability independent of the attempt tape, since their sizes are fixed and the retained bits and pads have the required laws given success. This factor is the same at every key.

Consequently the weight for delivery of a particular key $k$ from this attempt is proportional to $mu(k) p(k)$ on discard and to $mu(k)$ on recovery. The proportionality constant includes the prefix weight, blinder supply and three block factors. Summing over prefixes and normalising gives exactly the previous two laws. Positivity holds by the first attempt and the support witness. This argument uses the honest single-session convention of §11. Exact conditional sampling does not imply equality of the probabilities of abort. $square$

#pagebreak()
#heading(level:2,numbering:none)[The price of reducing the assumptions]
With $B,J$ as above, an upper bound on the number of ideal triples consumed for the supply alone is
$ (1+2N) B + (456 (1+2N)+N) J. $
One bit uses one source triple and two sets of $N$ rows. Each private product takes one triple and two such checks. A pad candidate also has a public acceptance bit. For two parties the formula gives 97,897,830,896 triples. Beyond this, charge $1+2N$ per remaining private product after the one-field translation and $N$ per other scalar opening, including each public threshold bit if released separately. These are bounded circuit counts. They exclude implementation of preprocessing, agreement, persistence and the cost of waiting for a stalled party. They are not an estimate of the performance of the mixed implementation.

The #raw("experiments/triple_bits.py") checker enumerates the two-point fibres for nine small odd primes, verifies the table against the stated widths, and recomputes the total error with rational upper bounds. No network or secure triple source is implemented.

#heading(level:2,numbering:none)[Relation to earlier authentication and bit protocols]
The use of a secret field multiplier to check linear data has precedents in the pairwise authentication of Bendlin et al. \[46\], §3.1, and in the linear commitments from vector oblivious linear evaluation in Baum et al. \[48\], Figure 1 and the following discussion. In Appendix AD the object that must be fixed is an aggregate across a coalition. The verifier keeps one undisclosed position of a product sharing. The first phase need not bind the individual summands.

Damgård et al. \[47\], §5.1 and Figure 10, check combinations of openings with a common random vector and committed residuals. We check each scalar before proceeding. This avoids a batch challenge and permits the first-error accounting above. The price is fresh check triples and serial dependence. We make no throughput comparison.

Generation from a square and the choice of one of two roots appear in \[47\] and in Figure 5 of the corrected protocol of Rotaru et al. \[49\]. In Lemma 54 we choose a slope *after* opening the product. This leaves just the origin unusable in the space of pairs, without a new private squaring. The optimality assertion is only for the deterministic extraction model of that lemma. These comparisons establish neither priority nor security of a method for constructing the initial triples.

#pagebreak()
#heading(numbering:none)[Appendix AF · The integer part of the range problem]
What probability can be certified before accounting for a change of rounding cell? Write $H$ for the intersection of the four tests of Theorem 43, $cal(R)$ for failure of the last test and $"cen"(u)=u-floor(u+1/2)$ coefficientwise. Use the actual completion and define
$ R_F=f "cen"(F/f), quad R_G=g "cen"(G/g), quad M=max(norm(R_F)_infinity,norm(R_G)_infinity). $
Both representatives are integral. In fact each is a function of the input before selecting a lift. Changing the lift adds an integer polynomial inside the centring operation.

#claim("Theorem 55 · Inverse representatives")[For the exact law in §2 the following are unconditional bounds. The last column is a sufficient additional upper bound on $B_r=pr_T [H,cal(R),M<r]$ to imply $p_g>1/16$.
#tab((14%,47%,39%), [$r$],[$pr_T [H,M>=r]$ below],[Sufficient ceiling on $B_r$],
 [128],[0.015703],[0.008547],
 [126],[0.021113],[0.003137],
 [124],[0.028611],[Outside this criterion])
The middle column also holds for the affine tests specified below. No bound in the last column is assumed or proved. See Appendix AO for examples with $M<=93$.]

*Proof of the reduction.* Use the two orientations $(f,g,F,G)$ and $(g,-f,G,-F)$. They have the same determinant $q$ and projection $c$. In the current orientation let $D=f f^*+g g^*$ and set
$ u="cen"(F/f), quad delta=(q g^*)/(f D), quad k=floor(u+delta+1/2). $
Since $F/f=c-delta$,
$ c=u+delta-k, quad F=f u-f k. $
Thus the real transverse term cancels exactly. Only the integer correction can move a representative coefficient across the threshold. Every failed signed row on $M<r$ increases by at least $129-r$. Also
$ p_g=pr_T [H]-pr_T [H,cal(R),M>=r]-B_r. $
Theorem 43 and the middle column give the last column. The original representative bound of 0.02010 at 128 would have required $B_128<=0.08675-0.02010-1/16=0.00415$. The table improves that allowance.

*Affine version.* For each of the 2,048 signed rows $a$ of multiplication by the first slot, choose a real affine map $L_a$ on the coefficients of the partner, using only the first slot and row. Use the maximum of $a dot "cen"(u+L_a (g))$ in place of $M$. The actual correction to that row is
$ -a dot L_a (g)-a dot floor("cen"(u+L_a (g))+delta-L_a (g)+1/2). $
The choice cannot depend on $g$ beyond this affine evaluation. In particular the shift $delta$ is generally nonlinear. On a real line in one embedding its partner dependence is proportional to $s/(a+s^2)$ with $a>0$. Choosing a different affine fit after seeing the partner would interchange a supremum and an average. The integrality argument about increases is for $L_a=0$.

#pagebreak()
#heading(level:2,numbering:none)[A transfer for the exact table]
Let $G_b$ be the normal density of covariance $b I$, $v=134569/8192$, $cal(D)_1 (f)=2 bold(1)_"odd" G_v (f)$ on the coefficient lattice and $cal(D)=cal(D)_1 times cal(D)_1$. Theorem 29 bounds the error in the one-slot mass by $2^(-355)$. Write $C=[-17,17]^1024$.

#claim("Lemma 56 · Finite likelihood comparison")[For any function $0<=h<=1$ on pairs,
$ bb(E)_T h <= lambda integral_C h dif cal(D)+epsilon_lambda. $
The following upper allowances apply separately.
#tab((19%,27%,24%,30%),[$100lambda$],[$10^9 epsilon_lambda$],[$100lambda$],[$10^9 epsilon_lambda$],
 [100],[24,532,987],[117],[595,983],
 [114],[1,258,595],[118],[475,984],
 [115],[973,659],[120],[316,602],
 [116],[757,411],[125],[118,701])]

*Proof.* Let $p_j$ be a signed table mass and $D_j$ the scalar density sample at $j$. For a pair of inputs let $Z$ sum $log(p_j/D_j)$ over its 1,024 entries. The 18 weights $w_j$ of §2 satisfy
$ w_0+2 sum_(j=1)^17 w_j=65536, quad 2 sum_(1<=j<=17, j " odd") w_j=32768. $
Thus $pr_T (C^c)=0$ even after imposing both parities and $bb(E)_T h=bb(E)_T [h bold(1)_C]$ for every $h$ as stated. The factors two for odd parity cancel exactly because the table has odd mass $1/2$ and $cal(D)_1$ uses the same factor by definition. The excess is bounded by $bb(E)_T F(Z)$ where $F(s)=(1-lambda exp(-s))_+$.

Set $D=8192$, $R=2^40$. Round each logarithm up to $a/(D R)$ using Appendix N, increasing the bound. Write $a=i R+j$, $0<=j<R$. Independently given the inputs, replace it by $i/D$ or $(i+1)/D$ with probabilities $1-j/R,j/R$. Let $W$ be their sum. Writing $Z_+$ for the rounded sum, $bb(E)[W mid "inputs"]=Z_+$ and $bb(E)[(W-Z_+)^2 mid "inputs"]<=1024/(4D^2)$. Away from $log lambda$ the second derivative of $F$ is at least $-1$. Its slope jumps upwards by one there. Conditional Jensen for the convex function $s mapsto F(s)+s^2/2$ thus gives
$ F(Z)<=F(Z_+)<=bb(E)[F(W) mid "inputs"]+frac(1,2) bb(E)[(W-Z_+)^2 mid "inputs"]. $
Using $F(s)=1-min(1,lambda exp(-s))$ yields
$ bb(E)_T F(Z) <= 1-bb(E)_T min(1,lambda exp(-W))+1024/(8D^2). $

*Integer evaluation.* Index Laurent coefficients by $D W$ with denominator $U=2^76$. At one coordinate add equal magnitudes by parity. The masses are exact since $2^16 R$ divides $U$. For even and odd numerator arrays $A,B$, form $A^2+B^2$ and $2 A B$ exactly, then divide by $U$ and floor. Discard indices outside $[-D/2,D]$. Positivity preserves lower bounds. In particular $2A B$ is computed as $(A+B)^2-A^2-B^2$ before any of the divisions. Packed products in base $2^160$ have digit sums at most $(2 U)^2$ by the checked input sums. After nine squarings double the odd array, square it for two slots and round down once more. Starting at the lowest index use a lower exponential from Appendix N and multiply by a lower bound on $exp(-1/D)$, flooring each step. The program #raw("experiments/likelihood_grid.py") uses these lower values in the subtracted expectation. The leading one is exact, charging all discarded mass. As a check, even before this charge the deficit of the final mass is less than $10^(-7)$. $square$

#pagebreak()
#heading(level:2,numbering:none)[Removing exceptional inputs]
The proof of the middle column adapts a construction in an independent LAMB-E note by Max. That note obtained 0.02010 at 128 and 0.02292 at 127. We change the spectral exclusion, retain two roots, save local factors at common primes and select the degree, continuous cut and energy test jointly in narrower bins. All proof parameters below are auxiliary. The table and the five predicates stay fixed.

Use $d=256$, $x_i=abs(f(z_i))^2/(512v)$ and $T_f=sum x_i=norm(f)_2^2/(2v)$. Shortness gives $T_f+T_g<512.1$.

First remove from either slot the events of Theorems 30 and 32 with a repeated prime of index at most $2^300$ or at least 36 distinct prime factors. The cost is below $2(0.0000154+0.000169)$. Remove $sum abs(f_i)>1940$ or $sum f_i^4>850000$ and the same for $g$. For signed table masses $p_j$ the cost is at most
$ 4 sum_((a,b,h)) exp(-b h)(sum_(j=-17)^17 p_j exp(b abs(j)^a))^512 $
for triples $(1,0.08,1940),(4,1/20000,850000)$. The factor four pays for both slots and parity.

These deletions cost below 0.000383414. Apply Lemma 56 on the remaining event. Use $lambda=1.17,1.16,1.15$ at $r=128,126,124$, respectively, and retain table support. All subsequent estimates until the final sum are in $cal(D)$ units.

*Independent check.* The power method of Theorem 30 also permits $(5/4)cal(D)$ with extra price
$ frac(26^26,27^27)(4/5)^26 (sum_(j=-17)^17 p_j (p_j/D_j)^26)^1024 < 0.000501766, $
where $D_j$ is the scalar density sample of variance $v$. Indeed the excess for likelihood $z$ uses the maximum of $(z-5/4)_+/z^27$ at $27(5/4)/26$. For $r_j=p_j (p_j/D_j)^26$, the power integral in a single odd slot is
$ (sum_j r_j)^512-(sum_j (-1)^j r_j)^512. $
The second term is nonnegative. Multiply the two one-slot bounds before removing the support restrictions from the remainder. This alternative gives an initial allowance of 0.000885180.

#heading(level:2,numbering:none)[The energy histogram and residue tests]
Let $m_t$ be the sampled one-slot mass on this support with $t-1<=T_f<t$. Sum the odd coefficients in the corresponding energy interval of
$ 2 (sum_(j=-17)^17 D_j z^(j^2))^512. $
Parity of the sum equals parity of the energy. Truncation above 16822 is exact on short pairs. For each slot discard energies $T_f<192$ or $T_f>=300$. In the latter event the other energy is below 213. Evaluating the lower tail plus the product of the two indicated tails costs less than 0.000015765 per slot, with negligible normalisation slack as below.

Allow up to two roots modulo $q$ in either slot. In the original orientation the first has none. Three distinct roots give a simultaneous kernel of index $q^3$. By Theorem 29 with parity the total charge is below
$ binom(512,3)(q^(-3)+2^(-350))<0.0000121. $

#pagebreak()
#heading(level:2,numbering:none)[Two one-slot scores]
First require $S_f=sum_i (log x_i-x_i+1)<=-97$. Otherwise the exponential of $(S_f+97)/2$ majorises the event. Dropping parity costs two. Absorb $exp(-T_f/2)$ into the density, changing the variance to $(2v)/3$. This gives a multiplier $(2/3)^256$, and converting the square roots to the new radial variables gives $(2/3)^128$.

Use the majorant $h$ and independent scales $V_i$ in Theorem 30. The mean of each scale is at most two and each is at most 65. The dual exponent is now $0.72 dot 2pi^2 dot (2v)/3>155$. Up to average scale 19 use the pivot bound $theta(155/19)^512$. Above that average the bound $theta(t)^2<=1+pi/t$ gives $exp(0.021 sum_i V_i)$. Multiply this by $exp(0.02 sum_i (V_i-19))>=1$ on that event and bound $exp(0.041 x)$ by its chord on $[0,65]$. The total multiplier is at most
$ C=theta(155/19)^512+(exp(-0.38)(1+frac(2(exp(0.041 dot 65)-1),65)))^256. $
Consequently the one-slot cost is below
$ 2 C exp(353/2) (0.8866)^256 (2/3)^384 < 0.000120419. $

#heading(level:2,numbering:none)[One logarithm controls both determinant and pivots]
Next require $sum_i ell(x_i)<=43$, where $ell(x)=log(1+0.01/x)$. Use the positive approximation
$ ell_0 (x)=integral_0^(2^76) (1-exp(-t/100)) exp(-t x) dif t/t. $
Extending to infinity gives $ell(x)$ by integrating $exp(-s t)$ over $s$ from $x$ to $x+0.01$ and interchanging positive integrals. If $ell(x)<=43$ then $x>=2^(-69)$ and the omitted tail costs at most $exp(-128)$. For smaller $x$ use monotonicity at the point with $ell=43$. Thus failure implies $sum_i ell_0 (x_i)>42$.

Under the continuous law one block has the exponential distribution of rate one. For $s>0$,
$ pr[ell(x)>s]<=min(1,0.01/(exp(s)-1)). $
Integrate this upper bound, using the breakpoints 0.01 and 1 and $1/s$ in the middle after extracting 0.01. The mean is at most $0.01(1+log 100-log(1-exp(-1)))<0.061$.

#heading(level:2,numbering:none)[The moment on the odd lattice]
At degree $2<=j<=20$ the one-block moment divided by $j!$ is at most
$ u_j=0.01 (1+2^(-j)+2^(1-j)/(j-1)). $
Indeed expand $1/(exp(s)-1)$ into positive exponentials and bound $sum_(k>=3) k^(-j)$ by an integral. Put $u_0=1,u_1=0.061$. In the continuous calculation the independent blocks give an upper bound on the twentieth moment by coefficient extraction from $(sum u_j z^j)^256$.

For the lattice error expand into ordered tuples of 20 blocks. Each Laplace variable $t$ multiplies the rate in its block from 1 to $1+t$, with repeated increments added. The volume factor for a final rate $b$ is $1/b$. In Theorem 29 that block contributes at most $b^(33/32)$ to the dual estimate. Thus we pay at most $(1+t)^(1/32)$ per occurrence even at collisions. This is below eight throughout. The unweighted mixing mass is below $1+76 log 2<55$ by splitting at one. Including the odd coset, the one-slot charge is at most
$ frac(20! [z^20] (sum_(j=0)^20 u_j z^j)^256 + 2^(-356)(256 dot 440)^20,42^20) < 0.00000251. $
Only the continuous moment estimate used independent blocks. The exclusions for the third root, energy and both scores together cost below 0.00028949 in $cal(D)$ units.

#pagebreak()
#heading(level:2,numbering:none)[Bounding the nonzero Gaussian samples]
Let $G=(product x_i)^(1/d)$ and $V=d^(-1) sum_i 1/max(x_i,0.01)$. Put $s_i=0.01/x_i$. Since $log(1+s)>=log(2)min(s,1)$, $V<=4300/(d log 2)<25$. For nonzero $b in R$,
$ norm(f b)_2^2/(2v)=sum_i x_i abs(b(z_i))^2 >= d G $
by the algebraic norm. Split off two thirds of this exponent and restore the origin in the remaining sum. Clamping $x_i$ upwards to $max(x_i,0.01)$ costs at most $product_i max(1,s_i)$, by Poisson summation and monotonicity of the dual sum. For the clamped quadratic form the diagonal of its inverse is $3V/d$ by the Fourier basis. All pivots are at least $d/(3V)$ since eliminating every other variable gives that value. Successive summation of translated Gaussians therefore gives
$ sum_(b in R,b!=0) frac(G_v (f b),G_v (0))
 <= exp(-2d G/3) theta(d/(3V))^512 product_i max(1,s_i). $

#heading(level:2,numbering:none)[Combining the two costs]
We have $512 log theta(d/(3V))<=1024/(exp(d/(3V))-1)<=0.55 sum_i min(s_i,1)$. The second inequality follows by dividing by $V$, using monotonicity up to $V=25$ and checking that endpoint. For $s>0$,
$ log max(1,s)+0.55 min(1,s)<=1.25 log(1+s). $
For $s<=1$ use the chord at one. For $s>=1$ minimise the difference of the logarithms at $s=4$. Multiplying the sample bound by $G^128$ and maximising $128 log G-512G/3$ at $G=3/4$ now gives
$ G^128 sum_(b in R,b!=0) frac(G_v (f b),G_v (0))
 <= (3/4)^128 exp(1.25 dot 43-128)<exp(-108). $

#heading(level:2,numbering:none)[A continuous cut charged once]
In each bin $t=193,...,300$ choose an integer $L=L(t)$ as below. Write
$ w_L (y)=G_(v/2)(y) bold(1)_(norm(y)_2^2/v>=L), quad W_L=w_L ast w_L, quad b_L=W_L/G_v. $
Here $ast$ denotes convolution on real space. By domination $0<=b_L<=1$. Insert $b_(L(f))(g)b_(L(g))(f)$ before the union over signed rows. Write
$ Gamma(x)=exp(-x) sum_(j=0)^255 x^j/j!. $
Each loss $1-b_L$ counts at most the sum of the probabilities that either continuous summand is cut, conditional on their sum. In the sampled integral sum the density of the other summand over the translated odd lattice with factor two. Its mass is at most $1+2^(-80)$ by Poisson with exponent above 162 at integral frequencies and the parity twist at all half integers. Indeed the two theta products are bounded by $(1+2/(exp(162)-1))^512$ and $(2 exp(-40)/(1-exp(-162)))^512$. Each removed summand has continuous mass $1-Gamma(L)$. By $1-u v<=(1-u)+(1-v)$, the total price is at most
$ 4 (1+2^(-80)) sum_t m_t (1-Gamma(L(t))). $

#pagebreak()
#heading(level:2,numbering:none)[The partner energy]
In a signed row with $T_f in [t-1,t)$ require $T_g<h=513.1-t$. One choice is the constant test $R_t=1$, with integral and Fourier prices $U_t=D_t=1$ up to the one-slot mass error. A second choice uses $s=(250/251)^256$, $s_2=(250/252)^256$ and a lower approximation $y$ to $exp(-h/250)$.

If $y>s$ let $c$ be the nonnegative part of $(s y-s_2)/(y-s)$ rounded down on the $10^(-24)$ grid. Require $c<y$ and take
$ R_t (g)=((exp(-T_g/250)-c)/(y-c))^2,
quad U_t=(s_2-2c s+c^2+10^(-40))/(y-c)^2, quad D_t=(1+c)^2/(y-c)^2. $
This is nonnegative and at least one on the required half-line. The integral is at most $U_t$ by evaluating the mass of the three Gaussians. The dual exponents exceed 320, so the integer and half-integer products as above give relative errors below $10^(-100)$. Use this option only if $U_t<=1$. Its Fourier measure has total variation at most $D_t$ since each exponential is a transform of a probability measure.

#heading(level:2,numbering:none)[A one-sided trigonometric polynomial]
For the sawtooth majorant compare the periodic extremal problem in \[45\], §4.2.2, and J. D. Vaaler, #link("https://doi.org/10.1090/S0273-0979-1985-15349-2")[#emph[Some extremal functions in Fourier analysis]] (1985). Here we need only a specific inequality. Write $N=640$, $S=2^54$. Use constant $1/(2N)$, conjugate negative modes and for $1<=j<N$ coefficients
$ v_j=frac(1-j/N,2N)+frac("i",2N)((1-j/N) cot(pi j/N)+1/pi) $
in the convention $exp(2pi "i" j u)$. This polynomial equals $u-1/2$ with derivative one at the interior grid points $i/N$. Indeed the paired modes $j,j-N$ have coefficient sum $(1+"i" cot(pi j/N))/(2N)$ and derivative coefficient sum $-1/N$. These are the discrete Fourier coefficients of the samples with value $1/2$ at zero and derivative $1-N$ there, by the differentiated geometric sum.

The error against $u-1/2$ on $(0,1]$ has $N-1$ double zeros and a zero at one. Another zero counting multiplicity would force more than $2N-2$ zeros of its derivative by Rolle's theorem. The derivative is a nonzero trigonometric polynomial of degree $N-1$. The error starts positive at the right of zero. The polynomial majorises both jump limits, hence the periodic extension from $(0,1)$ with either endpoint convention.

Round each component of the nonzero coefficients to nearest on the $1/S$ grid, ties to even, and set the constant to $m=(ceil(S/(2N))+4N)/S<0.000781251$. The increment exceeds the sum of errors. Write $V$ for the resulting majorant. For $Y="cen"(u+L_a (g))$ define
$ Z=sum_i abs(a_i)(V("sgn"(a_i)Y_i+1/2)-m). $

#heading(level:2,numbering:none)[A square for each signed row]
Put $a_0=2v(t-1),b_0=2v t$. By the first absolute moment cut and Cauchy–Schwarz, $a dot Y>=r$ implies $Z>=z$ for
$ z=r-0.000781251 min(1940,1+floor(sqrt(512 b_0))). $
Use the monic Hermite polynomials at variance $l=0.0832539 a_0$. Set $H_0=1,H_1=X,H_(i+1)=X H_i-i l H_(i-1)$. For $k in {6,7,8,9}$ put
$ Q(X)=sum_(i=0)^k (H_i (X) H_i (z))/(i! l^i), quad P_t (X)=frac(Q(X)^2,Q(z)^2). $
The choice is motivated by the classical minimum square property of the normalised kernel, as in B. Simon, #link("https://arxiv.org/pdf/0806.1528")[#emph[The Christoffel–Darboux Kernel]], Theorem 9.2. We use no optimality assertion. Require all $H_i (z)>0$ through $k$ and check all Taylor coefficients of $Q$ at $z$ positive. Thus $P_t$ is nonnegative and at least one on $[z,infinity)$.

#pagebreak()
#heading(level:2,numbering:none)[Which restrictions can be removed?]
For a signed row multiply the two masks by $R_t (g)P_t (Z)$. Only in this positive expression remove the mask on the first slot and the partner restrictions except odd parity and the unit condition modulo $f R$. The latter follows on $H$. In the second orientation change variables by the signed swap, which preserves $cal(D)$. There is no need to assume symmetry of the invertibility predicate. Now expand in Fourier modes of $u$.

#heading(level:2,numbering:none)[Constant coefficient]
This coefficient of the square is nonnegative. Thus one may remove the other mask and unit condition for this term alone. It suffices to multiply $U_t$ by the expected value of $P_t$ on $sum_i abs(a_i)(V(U_i)-m)$, for independent uniforms $U_i$ on a period. They compute an integral on a torus. They are never substituted for the actual quotient.

Let $A$ be the variance of $V(U)-m$ for one uniform $U$ and put
$ h_j=[x^j] exp(-A x^2/2) bb(E) exp(x(V(U)-m)). $
Finite Laurent multiplication gives
$ 0.0832539<A<0.083254, quad h_1=h_2=0, quad h_4< -0.0003449, $
and the sum of absolute Fourier coefficients of $V-m$ is below 2.1634. Use $b_j=abs(h_j)$ or the rational upper list in the certificate. For a standard normal $N_0$ put $F_j (w)=bb(E) P_t^((j))(sqrt(w) N_0)$.

#heading(level:2,numbering:none)[Bounding every collision]
Require $F_j (l)>0$ through degree $2k$, checked by Gaussian moments. Then $F_j$ is nonnegative and nondecreasing on $[l,infinity)$ by $F_j'=F_(j+2)/2$ and backward induction. Put $b=0.083254 b_0$ and
$ E_j=[x^j]exp(93000 b_3 x^3+850000 sum_(i=4)^18 17^(i-4) b_i x^i). $
An upper bound for the torus expectation is
$ p_t=F_0 (b)+E_3 F_3 (b)-0.0003449 (a_0^2/512) F_4 (l)+sum_(j=5)^(2k) E_j F_j (b). $
Indeed the coefficient of $x^j$ in $product_i sum_s h_s abs(a_i)^s x^s$ multiplies $F_j (A sum_i a_i^2)$ by formal expansion through degree $2k$. The sole fourth coefficient is $h_4 sum_i a_i^4$, with $sum_i a_i^4>=a_0^2/512$. For the other orders take absolute values. Replace each series $1+D$ by its coefficientwise majorant $exp(D)$ for nonnegative coefficients of $D$ with zero constant. Use $sum_i abs(a_i)^3<=sqrt(850000 b_0)<93000$, the fourth moment cap and $abs(a_i)<=17$ thereafter. This proves the bound without discarding the negative fourth term.

#heading(level:2,numbering:none)[All nonconstant characters]
For any nonzero integral frequency $xi$ in the expansion, $norm(xi)_1<=18 dot 639$. Let $N_f=nm(f)$ and $J=[R:f R+q xi^* R]$. For fixed retained $f$, the modulus of the partner integral of the character, including $R_t$, the mask, the unit indicator and parity, is bounded by
$ D_t C_t sqrt(J), quad C_t=2^36 (512/(4 pi^2 v))^128
 (exp((t-353)/2) Gamma(2L)+exp(-108)). $
In addition divide by two for each common prime of index at most $2^300$.

To prove this, $F equiv -q g^(-1) mod f R$, so the inverse character is $psi_f (-q xi^* g^(-1))$. The affine shift adds a linear twist and a constant phase. Complete on $R\/f R$ as in Appendix U. The local comparison costs $2^omega sqrt(J/N_f)$ times the sampled Fourier norm. At a common prime of index at most $2^300$ the local length in $f$ is one. Its inverse coefficient vanishes modulo that prime. Trivial counting in that local factor saves two. Odd parity costs two twists. Since $omega<=35$ this accounts for $2^36$ before the savings.

#pagebreak()
#heading(level:2,numbering:none)[Why the continuous cut works on integers]
The measure for $R_t$ costs $D_t$, uniformly in linear twists. The sampled Fourier norm of $W_L$ at each twist is at most $N_f sum_(b in R) W_L (f b)$. Indeed $W_L$ is the autocorrelation of the even real function $w_L$. For each frequency periodise the modulated $w_L$ over the integer lattice. Its integrated squared modulus over the unit cube is the sampled Fourier transform of $W_L$ by expansion, hence nonnegative. Sum over the finite dual of $R\/f R$. Orthogonality leaves only differences in $f R$, with phases of modulus one. All integrals converge by Gaussian domination. This proof tolerates the sharp auxiliary cut.

At zero $W_L (0)=G_v (0) Gamma(2L)$ by squaring the half density. Use $W_L<=G_v$ elsewhere. Now
$ sqrt(N_f) G_v (0)=(512/(4 pi^2 v))^128 G^128, quad
G^128=exp((S_f+T_f-256)/2). $
At zero use the angle and energy bounds, and at the other samples use the combined logarithmic estimate above. This proves the character bound for every frequency, including those with many occupied sites.

#heading(level:2,numbering:none)[A weighted ideal estimate]
An ordered term of degree $j$ in the expansion has $s$ distinct occupied positions and coefficient weight $product_i abs(a_i)^(j_i)$ with $j_i>=1$, $sum j_i=j$. The row permutes the coefficients of $f$ up to signs. Thus the weight is at most $17^(j-s) product_(i in I) abs(f_i)$ for a fixed set $I$ of size $s$. For an odd ideal $frak(a)$ of index $A_0$ we use
$ integral_(f in frak(a)) product_(i in I) abs(f_i) dif cal(D)_1 (f) <= (1.001/A_0) times cases(
 3.602^s & A_0<=2^170,
 4.47^s & 2^170<A_0<=2^330). $
Here $s<=18$. For the smaller indices use the even polynomial
$ P_0 (u)=171/512+(235/288)u^2-(23/162)u^4+(8/729)u^6. $
For $u>=0$, $P_0 (u)-u$ factors as
$ frac((u-3/4)^2(u-9/4)^2((u+3)^2+27/16),2(27/16)3^3). $
Hence $sqrt(v) P_0 (f_i/sqrt(v))$ majorises each marked absolute value.

#heading(level:2,numbering:none)[Poisson summation with marked coefficients]
For the four even coefficients $a,b,c,d'$ of $P_0$, differentiation gives the transform of the marked density at frequency $lambda$ as $sqrt(v) exp(-y) sum_(i=0)^3 c_i y^i$, $y=2pi^2 v lambda^2$, where
$ (c_0,c_1,c_2,c_3)=(a+b+3c+15d',-2b-12c-90d',4c+60d',-8d'). $
Now $sqrt(v)c_0<3.602$ and $sum abs(c_i)(5i/e)^i<22c_0$, with zeroth multiplier one. Retain $exp(-0.8y)$ on each marked coordinate, paying 22 only in the dual error. Apply Theorem 29 to the coset of index $2A_0$ after parity. The relative error is at most
$ 2^(-356) A_0^(33/32) 22^18 (5/4)^264 < 0.001 quad (A_0<=2^170). $
The weakened exponent can be used in all coordinates before returning to the Fourier basis. For larger indices use $abs(u)<=(2/3) cosh u$. The fourth Taylor polynomial minus $3u/2$ has curvature at least one and its value at $6/5$ exceeds half its squared derivative there. The exponentials in the product of coshes translate the Gaussian, costing $sqrt(v)(2/3)exp(1/2)<4.47$ at each mark. Translation preserves the absolute dual estimate. Now $2^(-356) A_0^(33/32)<0.001$ up to $2^330$.

#pagebreak()
#heading(level:2,numbering:none)[Summing common divisors]
For fixed $xi$ the possible common primes away from $q$ divide $xi^*$ and have index at least 13313 by the order calculation of Appendix S. There are at most 505 since
$ nm(xi)<=(18 dot 639)^512<13313^505. $
At most two of the 512 possible primes over $q$ occur. Write $B(y)=1+512 y+binom(512,2)y^2$.
For $J<=2^330$ the common ideal is square-free since any repeated factor would have index at most $2^165$. Drop equality to the exact common ideal, using only membership of $f$. Including $sqrt(J)$ and the local savings, the integrated weight at the marked sites is at most
$ 1.001 dot 17^(j-s)(d_1 3.602^s+d_2 4.47^s), $
$ d_1=(1+1/230)^505 B(1/220), quad d_2=2 dot 2^(-21)(1+0.0145)^505 B(0.015). $
For the first range multiply the possible factors $1/(2sqrt(P))$ for prime index $P$. For the second use $J^(-1/2)<=2^(-21)J^(-3/8)$. Allow a missing saving of two for the one possible prime above $2^300$.

#heading(level:2,numbering:none)[Large common indices]
For each fixed nonzero frequency the retained mass with $J>2^330$ is at most
$ Lambda =1017 dot 2^(-242)+2^(-337) B(1) sum_(i=0)^25 binom(505,i)
  +2^(-214)(1+0.037)^505 B(0.038)<2^(-177). $
Indeed any contributing prime of norm above $2^260$ has index below $2^3594$ by the energy bound on $f$. Theorem 29 bounds its mass by $2^(-260)+2^(-356+3594/32)<2^(-242)$. Otherwise multiply contributing primes until first exceeding $2^330$. This prefix has index $A_0<=2^590$, includes at most 25 primes since $12289^25>2^330$ and has no repetitions. Its absolute Poisson error is below $2^(-337)$, and $A_0^(-1)<=2^(-214) A_0^(-7/20)$. Summing proves the displayed estimate. Here use only the positive integral of the partner weight, bounded by one up to normalisation. The coefficient weight is at most $17^j$.

#heading(level:2,numbering:none)[Accounting for the labels]
Write $P_(t j)=[X^j]P_t (X)$. Define
$ B_j (c)=2.1634^j sum_(s=1)^j binom(512,s)c^s 17^(j-s)
 sum_(i=0)^s (-1)^(s-i)binom(s,i)i^j, $
$ A_j=2048 dot 1.001 (d_1 B_j (3.602)+d_2 B_j (4.47)), quad
 A'_j=2048 Lambda B_j (17). $
An upper bound on the nonconstant terms is
$ sum_(j=1)^18 max_t (abs(P_(t j)) C_t D_t A_j)
 +sum_(j=1)^18 max_t (abs(P_(t j)) A'_j). $

To see this, expand at ordered positions with nonzero scalar labels. Changing the sign of a position interchanges opposite labels with the same absolute coefficient. Relabel before integration, so the sum frequency and the set of marked positions are fixed independently of $f$. A translation by half a period changes only a sign. Any affine prediction still gives a linear modulation for each fixed $f$. Omit total frequency zero, already priced by the torus calculation. Take the maximum scalar bin weight only once over disjoint bins. The divisor estimates now apply. After bounding each nonzero term uniformly, enlarge the sum of absolute label weights to include cancelling choices. This gives the power of 2.1634. The alternating binomial sum counts the surjections of $j$ positions onto $s$ sites, so all repetitions are included.

#pagebreak()
#heading(level:2,numbering:none)[Reproducing the finite choices]
For each bin, try the four degrees and both available partner tests. For each such pair bisect on the integers with sentinels 160 and 251, retaining an upper endpoint $L$ only when $abs(P_(t j)) C_t D_t A_j<=0.00005$ for all $1<=j<=18$. Discard the upper sentinel. Take a surviving choice minimising the computed upper bound on
$ 2048 p_t U_t+4(1-Gamma(L)). $
The search only selects witnesses. The final sum uses its actual choices and the maxima above. Multiply the displayed bin objective by $m_t$ and sum to get the constant coefficient and cut terms. The following entries are rounded upwards in units of $10^(-10)$ under $cal(D)$.

#tab((14%,25%,18%,25%,18%),[$r$],[Constant],[Cut],[$J<=2^330$],[$J>2^330$],
 [128],[115765513],[5134201],[2039932],[1],
 [126],[162014759],[5254220],[2000657],[1],
 [124],[226697711],[5388955],[1999163],[1])

To each row sum add 0.00028949, multiply by $lambda$ and add $0.000383414+epsilon_lambda+10^(-12)$. For clarity put $epsilon=2^(-355)$. The one-slot total and each integral of the constant partner test are at most $1+epsilon$. This multiplies the affected exclusions, the constant-mode price and the large-index term at most once each. The mask sum uses the histogram on one side and the translated bound on the other. Even bounding each of these four positive subtotals by one before multiplying gives total slack below $(5/4)(3epsilon+2^(-80))<10^(-12)$. This gives the middle column of Theorem 55. The power method instead gives 0.016615, 0.022406 and 0.030508. $square$

#heading(level:2,numbering:none)[Arithmetic details]
The certificate #raw("experiments/inverse_tail.py") uses rational operations with the elementary arithmetic routines of Max's #raw("direct_check.py"). Their inputs are shipped together. The latter encloses $pi$ by the alternating sums for $4(arctan(1/2)+arctan(1/3))$ through 100 terms. On the $10^(-80)$ grid, evaluate the exponential at an argument divided by 1024 by Horner's rule through degree 60. Its absolute value before exponentiation is at most $1/2$. Split large negative arguments into sixteenths first. The tail costs less than one grid unit and the accumulated floors less than two, so add five and square upwards ten times. Reciprocals of upper endpoints give lower bounds.

For the trigonometric coefficients use degree 90 for cosine and 91 for sine with the same grid. Even allowing a factor ten per step in 46 steps, the error including that of $pi$ is below $10^(-30)$. The checked sine exceeds 0.004. Hence the error after division and scaling is below $10^(-7)$ of one integer unit. With rounding, each real and imaginary component costs less than $0.501/S$. This suffices for the added $4N/S$ even without any claim about a nearest-integer tie. The histogram is squared nine times with upward rounding, checking a no-carry bound at each packed product. Laurent products use nonnegative biases with exact subtraction. Heat derivatives, exponentiated coefficient bounds and all surjection counts use rational or integer arithmetic. The tie margin is also checked separately with tolerance $10^(-7)$. Only intermediate diagnostics use floating point.

#heading(level:2,numbering:none)[Bounds for the scalar series]
The following list gives the bounds on $abs(h_j)$ used for the exponential majorant. A pair $(a,b)$ denotes $a dot 10^(-b)$. The actual fourth coefficient enters negatively at order four and through its absolute bound in higher orders.

#tab((10%,15%,10%,15%,10%,15%,10%,15%),
 [$j$],[$(a,b)$],[$j$],[$(a,b)$],[$j$],[$(a,b)$],[$j$],[$(a,b)$],
 [3],[2.033, 5],[7],[3.916, 10],[11],[4.421, 13],[15],[1.248, 17],
 [4],[3.450, 4],[8],[4.272, 8],[12],[3.949, 14],[16],[5.122, 17],
 [5],[2.671, 7],[9],[3.776, 11],[13],[2.940, 15],[17],[2.783, 20],
 [6],[5.467, 6],[10],[1.737, 10],[14],[6.094, 15],[18],[2.758, 19])


#pagebreak()
#set page(margin: (x: 25mm, top: 24mm, bottom: 26mm))
#set par(leading: 0.515em, spacing: 0.75em)
#heading(numbering:none)[Appendix AG · Five tests on the integer proposal]
The question left by Appendix AA concerns a particular integer operation. Multiplication by a short polynomial spreads the carries produced by rounding in a different basis. The carry and the entry to which it is added involve the *same* modular inverse. We will estimate the actual output in this dependence structure.

#claim("Theorem 57 · Acceptance")[Take the original signed weights, the two odd parities and all five tests of §2. For one independent proposal,
$ 0.06401<p_g<0.09912, quad rho<0.023089, quad p_b<0.023736. $
Here $rho$ is the joint probability of passing the first four tests and failing range. The quantity $p_b$ includes late failure of coprimality as in Appendix M. These deterministic inequalities for the finite distribution use the arithmetic assumptions of Appendix AL.]

*What is needed for the proof?* Write $H=S O I C$ for the four-test set and $J$ for both odd parities and table support. With $cal(R)$ denoting range failure put $A=H inter J inter cal(R)$. Use $cal(D)$ of Appendix AA. We will prove
$ cal(D)(A)<0.020261. $
This estimate is for the unnormalised Gaussian samples on the integer lattice. First we show how to use it. The estimate will be proved in Appendices AH–AN.

#tab((15%,85%),
 [Where],[How the range proof works],
 [AH–AI],[Majorise one signed coefficient, with the exact rule at jumps. Evaluate the contribution at frequency zero by conditional moments.],
 [AJ–AL],[Keep the inverse modulo the first input. Bound each remaining term by a shifted correlation, then bound the price of its smooth factor.],
 [AM–AN],[Pay for exceptional first inputs. Combine simultaneous estimates for the other inputs and sum over 2,048 signed positions.])

#heading(level:2,numbering:none)[Subtracting the supported failures]
Let $nu=L_+ cal(D)$ from Appendix AA, local to this argument. On $J$ this is a submeasure of $T$. In fact $nu(H inter J)>0.08675$. In the proof of Theorem 43 the charges involving $1.1N$ and $0.000094$ already pay for *all* of $nu(S O backslash J)$. The invertibility and small-prime terms exclude the relevant failures under $nu$. The remaining prime events cost $R_*$ under $T$, so their cost under $nu$ restricted to $J$ is at most $R_*$ too. This gives the claimed bound with exactly the arithmetic of $s_2$.

Count sites equal to $plus.minus 16 mod 52$ by $N_16$. For $t=0.028$ let $u(j)=min(h(j),t)$ with $h$ the rounded log ratio of Appendix AA. On table support only magnitude 16 is clipped. Therefore
$ p_g>0.08675-nu(A), $
$ nu(A)<=1.075 cal(D)(A)+(h(16)-t) cal(D)[N_16 bold(1)_(S O)]
 +cal(D)[bold(1)_(J S)(sum_i u(x_i)-0.075)_+]. $
Indeed $A subset.eq H inter J$, and at a point in $A$ the integrand on the right majorises $L_+$. Both added terms are nonnegative off $A$.

In the missing-site column of Appendix AA use coefficients $2048 cos(2pi dot 16 k/52)/52$. The absolute sum is at most 2048, below the old allowance 4000. The angular, truncation and dual bounds apply unchanged. The resulting mark integral is at most $0.0067852721$.

#heading(level:2,numbering:none)[Two transfers with one marked magnitude]
For the last positive part insert the upper weight $exp(0.02(512.1-T_f-T_g))$ and drop $S$, where $T_f=norm(f)_2^2/(2v)$ and similarly for $g$. Independently round $8192u(j)$ to adjacent integers with the exact probabilities preserving its mean. Jensen applies conditionally without any loss. On the rounded indices use both signs for each nonzero magnitude and mass $exp(-1.02 j^2/(2v))/sqrt(2pi v)$ per sign. Round the split masses *up* in units of $2^(-76)$ to get a dominating measure.

Use the nine parity squarings of Lemma 56. Keep upper totals rounded up on each parity in addition to the lower arrays rounded down, here restricted to $[-8192,8192]$. For example, in units of $1/U$ with $U=2^76$, the totals $(h,k)$ change to
$ (ceil((h^2+k^2)/U),ceil(2h k/U)) . $
If $H,K$ are arrays of lower masses in the same units, use the coefficients of $H^2+K^2$ and $2H K$, divided by $U$ and rounded down, on the retained indices. All factors have nonnegative coefficients, so induction proves both comparisons against the *same* dominating measure. The lower arrays need not bound the original Gaussian masses from below. At the end square the odd array for the two slots, multiply by four and round down. Four times the upward square of the odd total minus the sum retained bounds all lost mass. Charge 125 on this deficit since $1024(t+1/8192)<125$. Restore $exp(0.02 dot 512.1)$ throughout. The check #raw("site_clip.py") gives $0.000341469$ for this last term and $0.000957314$ for the two added terms together. Consequently
$ p_g>0.08675-1.075 dot 0.020261-0.000957314=0.064012111>0.06401. $

For the probability actually removed, first note that
$ T[N_16 bold(1)_(S O)]<=
 1.25 cal(D)[N_16 bold(1)_(S O)]+3 dot 0.000118701
 +binom(1024,4)(6/65536)^4 <= 0.0088408930. $
Apply Lemma 56 to $bold(1)_(S O) min(N_16,3)/3$. Use $(N_16-3)_+<=binom(N_16,4)$ on the rest. Each set of four prescribed marks has its exact product probability under $T$ since each slot has an untouched coefficient with unbiased parity. This independence is used before imposing $S,O$.

On $J$ let $Z$ be the true log density ratio of $T$ to $cal(D)$. Replace its contributions at magnitude 16 by $224/8192$, obtaining $Z'$ and $Z-Z'=Delta N_16$ with $Delta>0$. Then
$ T(A)<=e^(0.08)cal(D)(A)+(1-e^(-Delta))T[N_16 bold(1)_(S O)]+ T[(Z'-0.08)_+]. $
Indeed $(1-a b)_+<=(1-b)+(1-a)_+$ for $a>=0,0<=b<=1$. Take $a=e^(0.08-Z')$, $b=e^(-Delta N_16)$ and apply the geometric sum and $1-e^(-x)<=x$.

Use Lemma 56's upper grid under $T$ with the one changed entry exact. Again Jensen suffices. Charge 125 on the lost mass since each rounded value is at most 0.121. In #raw("site_excess.py") the last two terms are bounded above by $0.000772378$ and $0.000367276$. Use $e^(0.08)<1.083287068$. This proves the asserted upper bound on $rho=T(A)$. Add $0.000647$ from Theorem 43 for $p_b$. The upper bound on $p_g$ is immediate from that theorem. It remains to prove the Gaussian estimate.

#heading(level:2,numbering:none)[Exactness requires the possibility of failure]
#claim("Theorem 58 · The two non-dyadic laws")[Neither $mu$ nor $mu_h$ can be sampled exactly by an always-output algorithm using a bounded number of independent fair bits as its only randomness. With a failure symbol, the smallest possible bit budget for exact conditional full output with positive success is 16,379 bits. For the public ratio alone at least 16,369 bits are necessary.]

*Proof.* By Theorem 57, $1/16<p_g<1/8$. Thus
$ 2^16378<N_0=2^16382 p_g<2^16379. $
By Proposition 13 the least common denominator of the full law is $N_0$. It has an odd divisor greater than one. By Theorem 13a the public law's denominator is a multiple of $N_0/1024$ and retains that divisor.

In general for a finite law of least denominator $L$, a sampler padded to $t$ bits and successful on $d>0$ tapes can be conditionally exact only if $L$ divides $d$. Conversely list each output with its required multiplicity on a block of $L$ tapes. Use as many whole blocks as fit and fail on the rest. This gives the exact minimum failure probability $(2^t mod L)/2^t$ whenever $2^t>=L$. Thus the least budget is $ceil(log_2 L)$. For the full law the success probability at this budget is $8p_g$, strictly between $0.51208$ and $0.79296$. Enumeration works without knowing the accepted count in advance by testing all tapes. This is a finite existence argument with no efficiency claim. $square$

#claim("Theorem 59 · Public min-entropy")[Under the parent, public min-entropy exceeds 3,798 bits. For any public distribution $Q$ supported on at most $2^384$ values,
$ tv(mu_h,Q)>1-2^(-3414). $
Both assertions also hold for the honest delivered public key in T2 with the exact solver, with or without recovery.]

*Proof.* At energy $m=norm(f)_2^2+norm(g)_2^2$ the mass of the pair before the five tests is at most
$ w(m)=4(6450/65536)^1024 (3/6450)^(m/256). $
Indeed $w_j^256<=6450^(256-j^2)3^(j^2)$ for the 18 individual signed weights $w_j$, by integer comparison, including the negative exponent at 17. Orthogonality gives $m>8995$ by the harmonic–arithmetic mean inequality.

Theorem 13b gives at most two rotation classes. If both occur, take one representative in each, of energies $m,m'$. Their determinant is a nonzero multiple of $q$ with even coefficient sum after division by $q$, as in the proof of Theorem 13b. Its mean absolute value is at least $4q/pi$ by Lemma 13c and the exclusion of a monomial by the upper bound there. Pointwise determinant and then Cauchy give an upper bound $sqrt(m m')$. Thus $m>(4 dot 7q/22)^2/16822>14542$. Each member of either class costs less than $w(8996)/2$. Hence a ratio always costs at most $1024 w(8996)$.

By integer powers,
$ (1+2^(-171))1024 w(8996)<0.06401 dot 2^(-3798). $
The negative base-two logarithm of the ratio of the two sides is about 0.239962. Divide by $p_g$ and apply Theorems 18 and 48. The mass of the support of $Q$ is then below $2^(-3414)$, proving the separation by testing its complement. $square$

In particular, the proposal probability in Theorem 26 is at most $2^(-145)$ after conditioning on all five tests. This average does not justify a uniform bound on class size. The determinant gap is what allows the better uniform estimate.

#heading(level:2,numbering:none)[Honest delivery under the two limits]
The 64 allowed early failures in §3 count rejections before a reservation. A late failure uses up a grant, leaving that early counter unchanged. We exploit this distinction to avoid charging the same attempt to both counters. Here the only session is uninterrupted, starts with all 16 grants and runs until a stop specified by the protocol.

#claim("Corollary 60 · Competing failure counts")[For one uninterrupted honest session with fresh counters and the separate early and late failure limits of §3 the probability of delivery lies in the following open intervals. The exact public solver is used in both rows.
#tab((40%,30%,30%),
 [Protocol],[Lower],[Upper],
 [T2],[0.9859745],[0.9986013],
 [T2 with recovery],[0.9869438],[0.9987449])
For the respective protocols the expected numbers of starts through the last effective attempt are below 15.894 and 15.623. The expected numbers of grants are below 1.395 and 1.371. These estimates make no assertion about a hostile scheduler.]

*Proof.* Let $c in [1-2^(-218),1]$ be the chance of sufficient blinders. In a potential start the probability of reaching a fresh grant is $r=c(p_g+p_b)$. Indeed Appendix M partitions the early pass into good and late-bad proposals. Thus $p_g+p_b=pr_T[S,O,I]$ and *both* bounds on $r$ below follow directly from the three-test row of Theorem 43. The probability of success is $z=c p_g a$, where $a$ is mean good-grant success in the row of the table. Take the interval of Theorem 48 for $a$ in T2 and $a=1$ for recovery. Imagine an infinite sequence of independent starts. Failure occurs exactly when, before the first success, there are at least 64 early failures or at least 16 late failures. Once 16 grants have failed there can be no delivery, even if further early trials precede a refusal.

Ignoring late failures, the probability of 64 early failures before success is $x=((1-r)/(1-r+z))^64$. Ignoring early failures gives $y=(1-z/r)^16$ for the other count. The delivery probability lies between $1-x-y$ and $1-x$. Use
$ 0.08739 c<r<0.09912c, quad 0.06401 c a<z<0.09912a, quad
 z/r>frac(0.06401a, 0.06401+0.023736). $
These bounds imply the table by rational arithmetic. Write $M$ for the number of starts through the first of success, 64 early failures and 16 late failures. For potential start $j$, the event $M>=j$ is determined before that start. Its probability therefore multiplies $z$ in the expected success count and $r$ in the expected grant count. Summing gives delivery probability $z bb(E)M$ and expected grants $r bb(E)M$. Thus $1/z$ and $r/z$ are upper bounds on the two means. A potential last refusal after all grants fail is excluded from these counts. See #raw("range_consequences.py"). $square$

*A public consequence of exact delivery.* The hypothesis $p_g>=2^(-10)$ of Theorem 42 now holds. For its specified product comparison the distance conditional on delivery exceeds $2^(-172.68)$. With the failure symbol included the *same centred test* gives more than $2^(-172.70)$ since $0.9869438^100>1/4$. This is a lower bound for a particular comparison, with no efficiency assertion.

#pagebreak()
#heading(numbering:none)[Appendix AH · A positive test for one signed output]
Which part of a rounding argument requires arithmetic cancellation? A bound on the length of the real shift would allow a shift to push *all* near-boundary coefficients to the wrong side. A model of independent rounding would discard the relation to the modular inverse. The following construction separates a nonnegative average, calculated by moments, from a signed remainder in which the inverse is retained.

Use $n=512$, $d=n/2$, $v=134569/8192$ and $V=n v$. Use $z_i$, $1<=i<=d$, for one root from each conjugate pair. For each orientation of Appendix AF, write
$ x_i=abs(f(z_i))^2/V, quad y_i=abs(g(z_i))^2/V, quad
 B=sum_i 1/(x_i+y_i), quad b_* = (72107278641426 dot n V)/(2^33 q^2). $
Thus $T_f=sum x_i$, $T_g=sum y_i$, shortness requires $T_f+T_g<=16822/(2v)$ and the orthogonal test requires $B<b_*$. A signed row $a$ of multiplication by $f$ is a signed permutation of its coefficients. For the same $u,delta$ as in Appendix AF put
$ c="cen"(u+delta), quad Y=-a dot delta, quad
 v_j="sgn"(a_j)c_j+1/2 mod 1 . $
Here $Y$ is a real number. The tested coefficient with its sign is $a dot c+Y$. On the target set it is integral. Failure in this signed position means it is at least 128. Off the target set we will only need a nonnegative function defined whenever the partner is a unit modulo the first input.

#heading(level:2,numbering:none)[Keeping the transverse term in three frequencies]
On $H$ we have $abs(Y)<130$ by Parseval. Indeed the two transverse vectors have combined squared length $q^2 B/(d V)<130^2$. Put
$ theta=2pi/1024, quad h=0.29, quad
 U(Y)=(sin(theta Y)+h(1-cos(theta Y)))/theta. $
On this interval $U(Y)>=Y$. For a nonpositive argument of sine use $sin t>=t$. For $0<=t<=130theta<4/5$ use $t-sin t<=t^3/6$ and $1-cos t>=t^2(1/2-t^2/24)$. The latter factor in parentheses times $h$ exceeds $t/6$. The sum of absolute Fourier coefficients of $U$ is $(h+sqrt(1+h^2))/theta<217$.

Write $e(t)=exp(2pi "i" t)$. Multiplying $e(xi dot c)$ for $xi in ZZ^n$ by a mode $e(b Y/1024)$ gives exactly
$ e(xi dot u)e(eta dot delta), quad eta=xi-b a/1024 . $
Only the real frequency $eta$ moves. The integral frequency $xi$ in the inverse character stays fixed as $f$ varies. We will only need $abs(b)<=14$, so $norm(eta-xi)_2<2$ on $S$. The distinction matters when counting divisors of the integral frequency.

#heading(level:2,numbering:none)[Bounding frequencies when a site is repeated]
Apply the sawtooth majorant of Appendix AF with order $N$ in place of 640. Use the same dyadic rounding and padding with this $N$. Let $mu$ be its constant term, locally to this proof, and $v'_k$ its positive-frequency coefficients. Write $X_0$ for the nonconstant modes through $L$ in absolute value. Use $R>=N$, and index a Hermitian matrix $A$ from 0 through $R-1$. For $L<k<N$ put
$ A_(j,j+k)=R v'_k/(R-k), quad 0<=j<R-k, quad
 Psi(t)_j=e(j t)/sqrt(R). $
Fill conjugate entries below the diagonal. All other entries vanish. The term $Psi(t)^*A Psi(t)$ restores precisely the omitted coefficients since diagonal $k$ has $R-k$ entries. Thus
$ "sgn"(a_j)c_j<=mu+X_0(v_j)+Psi(v_j)^*A Psi(v_j). $
This includes both possible signs at a half tie. The assigned value at an integer covers the larger one-sided limit.

Conditionally on the input take independent real variables $B_j$ distributed over the eigenvalues of $A$. Assign to an eigenvalue the squared length of the projection of $Psi(v_j)$ onto its eigenspace. The lengths sum in square to one. For *every* integer $l>=0$,
$ bb(E) B_j^l=Psi(v_j)^* A^l Psi(v_j). $
This trigonometric polynomial has degree at most $R-1$ even for repeated occurrences. A power of the deterministic residual could have degree as large as $l(N-1)$.

#claim("Lemma 61 · A one-sided square")[Define
$ X=frac(U(Y)+mu(norm(a)_1-1650)+sum_j abs(a_j)X_0(v_j),26), $
$ Z=sum_j abs(a_j) B_j/26, quad z_0=(128-1650mu)/26 . $
For polynomials $D,C$ with $C(x)>=0$ and $D(x)+(z_0-x)C(x)>=0$ on the whole line, put
$ P(X,Z)=(1+(X+Z-z_0)(D(X)+Z C(X)))^2 . $
The conditional mean of $P$ dominates the indicator of a signed failure on $H$ and is everywhere nonnegative where defined.]

*Proof.* With $T=X+Z-z_0$, failure implies $bb(E)T>=0$ by the two majorants. The common translation cancels. In particular there is no constraint on which side of 1,650 the coefficient sum falls. Define the unsquared random variable
$ L'=1+T(D(X)+Z C(X))=1+T(D(X)+(z_0-X)C(X))+T^2 C(X). $
Since $X$ is fixed and both coefficients at $T,T^2$ are nonnegative, $bb(E) L'>=1$ on failure. Thus $bb(E) P=bb(E)[(L')^2]>=(bb(E) L')^2>=1$ there. $square$

This construction uses auxiliary variables only to prove the estimate. Neither sampler draws them. The proof does not require convexity of $P$ on the plane.

#heading(level:2,numbering:none)[The four polynomial choices]
We use four choices of Lemma 61. Their labels agree with the indices in #raw("guide_cert.py"). In each case the degree of $P$ is at most $2k$ and that in $Z$ at most four.
#tab((20%,20%,20%,20%,20%),[Index],[$N$],[$R$],[$L$],[$k$],
 [0],[68],[95],[17],[7],
 [3],[63],[90],[15],[7],
 [4],[53],[80],[13],[7],
 [5],[68],[104],[17],[6])

The table gives the coefficients of $D$ and $C$ in ascending order in units of $10^(-15)$. An absent high coefficient is zero.
#tab((12%,22%,22%,22%,22%),[Term],[0],[3],[4],[5],
 [$D_0$],[224952505523083],[226899218361814],[231964879270446],[225099555006443],
 [$D_1$],[50931358754310],[51788769936734],[54039726769559],[49927200541642],
 [$D_2$],[10731927616995],[10995510123745],[11685241890674],[10027160619863],
 [$D_3$],[2000156897100],[2108646592516],[2392509258309],[2872510335095],
 [$D_4$],[774268536465],[824721289311],[961664946105],[1135842693968],
 [$D_5$],[300378316067],[312260189737],[345694011113],[179612430156],
 [$D_6$],[39734742497],[40685069782],[43444341266],[0],
 [$C_0$],[49528577632176],[50312223776706],[52413494174380],[49801403072373],
 [$C_1$],[19877105575522],[20359743125802],[21738733717945],[25704142606662],
 [$C_2$],[8579302538832],[8928205852365],[9961842664092],[9880407839758],
 [$C_3$],[4423801956927],[4611378174902],[5130976084857],[1904818052288],
 [$C_4$],[859689795808],[892873462657],[978665697991],[179612430156])

*Certificate for the signs.* For each of $p=C$ and $p=D+(z_0-x)C$ discard any leading zeros. At degree $e$ the Bernstein coefficients on $[0,1]$ of
$ (1-u)^e p(plus.minus u/(1-u)) $
are $p_j (plus.minus 1)^j/binom(e,j)$. Subdivide both signs by exact bisection until all coefficients are positive. The check finishes within depth 36. This suffices by nonnegativity and partition of unity of the Bernstein basis. All checks after choosing the table are rational. The reference Gaussian used in fitting these coefficients is immaterial to validity.

For later use set
$ m_(i j)=integral_0^1 X_0(t)^i Psi(t)^* A^j Psi(t) dif t. $
Use $0<=i+j<=2k$, $0<=j<=4$. The $l$th Fourier coefficient of the second factor for $0<=l<R$ is the sum of entries on upper diagonal $l$ of $A^j$ divided by $R$. Multiply by the Laurent polynomial for the first factor to obtain each product. This is also how the constant terms $m_(i j)$ are computed. Once the coefficients of Appendix AF are rounded, no trigonometric evaluation is required in these products.

#heading(level:2,numbering:none)[One weight for the reciprocal test]
Let $cal(G)$ be the probability law obtained by normalising $cal(D)$, the two odd sampled Gaussian measures. Write
$ s=b_*-B, quad beta=0.16, quad kappa=14/120, quad R_B=exp(-(B-260)_+ /120). $
Use the line beginning with 57 in #raw("guide_weights.txt"). The following 57 and 56 integers give the real and imaginary numerators respectively of $c_j$, $0<=j<=56$, omitting the zero imaginary numerator at zero. Divide by $2^62$ and take $c_(-j)=overline(c_j)$. Set
$ Q(s)=sum_(abs(j)<=56) c_j e(j s/256), quad V_0(s)=e^(beta s) Q(s),
 quad w=bold(1)_S V_0(s), quad omega=w/R_B^14. $

#claim("Lemma 62 · A symmetric weight")[$w>=bold(1)_(S O)$ everywhere and $0<=omega<1.25$ with $bb(E)_(cal(G)) omega<0.1162$. The following bounds are simultaneous.
#tab((32%,32%,36%),[Absolute indices],[Angular frequencies],[Sum of moduli],
 [0–19],[$<=0.470$],[$<=0.781262782$],
 [20–39],[$<=0.960$],[$<=0.242781518$],
 [40–56],[$<=1.375$],[$<=0.078706055$])]

*Proof of the pointwise bounds.* Sum the upper square roots of the sums of squares of real and imaginary parts with both signs, counting zero once. By Cauchy, on $S$ we have $B>=d^2 dot 2v/16822$, so $s<111.5$. Also $260-b_*>20$. We use the closed-interval certificates
$ Q>=0 quad "on" [-144,112], quad V_0>=1 quad "on" [0,111.5], $
$ V_0<1.249 quad "on" [-144,111.5], quad V_0<9 quad "on" [111.5,112], $
$ V_0(s)(e^(kappa(-20-s))-1)<0.00005 quad "on" [-144,-20]. $
These imply nonnegativity by periodicity of $Q$. For $-256<=s<=-144$, use $V_0(s+256)<9$ and restore $e^(-256beta)$. The last excess is at most $9exp(-(beta-kappa)256-20kappa)<0.00005$. For $s<=-256$ use the coefficient sum instead. This proves the height bound and $0<=omega-w<0.00005$ globally.

The pointwise inequalities hold for the same coefficients at every combination of $f$ and $g$. We will take differences between polynomials at the constant frequency. Keeping this *common* weight avoids a further selection loss there.

#heading(level:2,numbering:none)[Testing the entire interval]
Use closed cells $s=(l+z)/4$, $-576<=l<448$, $0<=z<=1$, with integral $l$. Reduce the numerator of each phase at the left endpoint modulo 1,024 and use Appendix N's complex exponential enclosures. In $z$ take Taylor coefficients through degree 18. For $Q$ the rates are $2pi "i" j/1024$. For each product with a real exponential add its real rate in the $z$ variable. These are the Taylor coefficients of the products by the product rule.

Every complex rate here has modulus less than 0.55. Thus on cells with nonpositive real exponents the absolute error is at most
$ (sum_j abs(c_j)) dot 0.55^19 /19! $
by the integral remainder. Use $e^18$ times this for the positive exponents. In the excess test both products use the smaller remainder. To prove positivity, take the lower endpoint of each power coefficient in the required difference, subtract the error from the constant, and convert to degree-18 Bernstein form. Term $j$ contributes its coefficient times $binom(i,j)/binom(18,j)$ to index $i>=j$. Round down and subdivide at halves with averages rounded down. The test terminates within depth 12 on every cell. On the interval where $V_0>=1$ that check also proves $Q>=0$.

*Integrated mass.* Apply the upper shortness test of Appendix O at its included endpoint $a=16822/(2v)$. Replace the reciprocal majorant by $V_0$. The product dominates $w$ since $V_0$ is globally nonnegative. At the zero dual vector use the same transform of each conjugate block and restore $exp(0.07a+beta b_*)$. In the energy variable double the terms with strictly positive index, include the index zero once, sum both signs in the reciprocal variable and take real parts. The reciprocal coefficient is $c_j e(j b_* /256)$.

The calculation in #raw("guide_weight.py") bounds the origin contribution above by 0.115954440. At every index the modulus of the new reciprocal coefficient is bounded by twice that of the old upper test of Appendix O. This is checked by squaring with a lower endpoint on the old modulus squared. Extend the new coefficients by zero. The sum of positive error bounds in Appendix O therefore costs at most $2 dot 0.000000646$. Converting from $cal(D)$ to $cal(G)$ costs a factor at most $1+2^(-300)$. Adding $0.00005$ proves the mass claim. $square$

Only the product used to justify domination is compared pointwise. The individual bands in Lemma 62 are signed and may not be selected according to the sign of their contribution on the partner.

#heading(level:2,numbering:none)[What is expanded, and when]
For a fixed first input choose an interval of partner energy in each of finitely many groups. Intersect the intervals with $S$ and require both energies at least 192. The groups in a given orientation will be disjoint on the pair, and each has its own fixed polynomial choice. Appendix AN proves coverage after charging all omitted inputs. For one signed position, use the conditional mean in Lemma 61 times $w$ on the group. This is nonnegative before expansion. Keep odd parity in both slots and table support on $f$ alone. For $g$ keep the specified interval. On the target set $g$ is a unit modulo $f R$, by coprimality of the norms. The same construction applies to the second orientation by changing variables. The dropped invertibility condition is never used to assert that the two orientations have the same distribution on the target set.

*Extension before expansion.* For each prime power exactly dividing $f R$, draw an independent uniform residue modulo that prime power. Define $I(g)$ by taking the local inverse on local units and this residue otherwise. Reuse each drawn value for *all* the nonunits at that factor. Extend $u$ to $"cen"(-q I(g)/f)$ and use $c="cen"(u+delta)$ everywhere. This agrees exactly on units by Appendix AF. Elsewhere the weighted square is nonnegative for every draw. We may therefore drop the unit condition and average this extension on the enlarged domain. This step takes place before any signed expansion.

Treat $c$ as a torus *variable* for extracting coefficients, holding $Y$ fixed. Its constant contribution is a nonnegative integral independent of the extension. Appendix AI bounds it with the actual $Y$ and the chosen groups.

For all other coefficients write $K_xi(g)=bb(E)_I e(xi dot u)$. This is an average over the same local replacements. Dropping a unit restriction from a signed coefficient after expansion would not be justified. Use the three frequencies for $U$ and the identity at the start of this appendix. Each term contains $K_xi(g)e(eta dot delta)$. It also contains a summand of the reciprocal weight with exponent
$ (beta+"i" gamma)(b_*-B), quad gamma=2pi j/256. $

*The partner interval.* On odd partners $m=(norm(g)_2^2-1)/2$ is integral. At most 2,110 consecutive values remain since $(16822-384 dot 2v)/2+1<2110$. For an interval $I_f$ use the exact integral
$ bold(1)_(I_f)(m)=integral_0^1 e(l m) sum_(k in I_f) e(-l k) dif l. $
The inner sum has modulus at most $min(2110,1/abs(sin(pi l)))$, even for an empty interval. The integral of this common envelope is bounded by
$ (2/pi)(1+log(4220))<6 . $
Split at $1/(2110pi)$ from either boundary and integrate the cosecant using $tan t>=t$ at the lower end. This permits a supremum over $f$ before integration and introduces only a quadratic phase. If $T_g>=ell$ on the interval, insert $min(1,exp((1-r)(T_g-ell)))$ for any $r<=1$ *before* expansion. It equals one on the interval. The rate $r$ may depend on the first input.

#heading(level:2,numbering:none)[A Gaussian inequality for occupied sites]
In a nonconstant term the cost of shifting the phase will depend on how the integral frequency is distributed over embeddings. The next result retains this information through the first application of Cauchy–Schwarz. Write $G_1$ for the density of independent real $N(0,v)$ variables sampled on $ZZ^n$, without any parity factor, and $H_l=v^l(2l-1)!!$, $H_0=1$. Put
$ G_alpha^o(s)=integral_0^infinity exp(-u+s e^(-alpha u)) dif u
 =sum_(k>=0) s^k/(k! (1+alpha k)) . $

#claim("Lemma 63 · Mixed moments on the coefficient lattice")[For nonnegative integers $r_j$ of sum at most 14, $alpha>0$, $lambda_i>=0$ and $Lambda=sum_i lambda_i$,
$ sum_(f in ZZ^n) G_1(f) (product_j f_j^(2r_j)) exp(sum_i lambda_i e^(-alpha x_i)) $
$ <= (product_j H_(r_j)) ( product_i G_alpha^o(lambda_i) + exp(-183+Lambda(1+alpha/32))) . $
Use $0^0=1$. The same upper bound works on every permutation of the site exponents.]

*Continuous moments.* For a centred Gaussian $Y$ of covariance $0<C<=v I$ in positive semidefinite order,
$ bb(E) product_j Y_j^(2r_j)<=product_j H_(r_j). $
To see this write $Y_j=sqrt(v d_j) u_j dot Z$ with $Z$ standard normal, $u_j$ a unit vector and $0<d_j<=1$. The matrix with rows $sqrt(d_j)u_j^top$ has operator norm at most one by the covariance inequality. Hence $sum d_j u_j u_j^top<=I$. Gaussian Brascamp–Lieb in the form of \[52\], Theorem 1(i), yields
$ bb(E) product_j Y_j^(2r_j)<=product_j (v d_j)^(r_j) M(r_j/d_j)^(d_j),
 quad M(s)=2^s Gamma(s+1/2)/sqrt(pi). $

For completeness, put $F_j(t)=abs(t)^(2 r_j/d_j)$ and let $P_t$ denote convolution with a centred Gaussian of covariance $t I$. Evaluate
$ P_t [product_j (P_(1-t) F_j (u_j dot x))^(d_j)](0). $
Here each scalar convolution is evaluated at $u_j dot x$. The heat equation differentiates this expression by multiplying the integrand by
$ 1/2 (norm(sum_j d_j u_j h_j)^2-sum_j d_j h_j^2)<=0, $
where $h_j$ is the scalar log derivative of the corresponding smoothing. This proves the inequality by comparing the two endpoints. On closed interior intervals the positive smoothings are bounded away from zero and their derivatives grow at most polynomially. The endpoint limits follow by polynomial domination.

#heading(level:2,numbering:none)[From the continuous bound to samples]
The function $log(M(s))/s-log s$ decreases for $s>0$. The numerator of its derivative over $s^2$ tends to zero at zero and has derivative $s psi'(s+1/2)-1<=0$. Indeed the trigamma series \[53\] is the midpoint sum for the convex function $(s+t)^(-2)$, $t>=0$, and hence at most its integral. Compare $s=r_j/d_j$ with $r_j$ for each positive $r_j$. This cancels the $d_j^(r_j)$ in the preceding product. Since $M(l)=(2l-1)!!$ at positive integers, the continuous claim follows.

Expand the outer exponentials in Lemma 63 by nonnegative powers. At indices $k_i$ the continuous covariance in orthonormal Fourier planes has diagonal entries $v/(1+alpha k_i)$ twice per plane. Its normalising mass is $product_i(1+alpha k_i)^(-1)$. The covariance order used above holds under orthogonal conjugation. Summing the continuous contributions gives the first term.

*The dual error.* At fixed indices use Poisson summation for the polynomial times this Gaussian. At dual vector $l$ put $y=2pi^2 l^top C l$ and $b=2pi C l$. The Fourier transform divided by the mass is $e^(-y)$ times the polynomial moment at $Y-"i" b$, by differentiation of the Gaussian generating function. We have $norm(b)^2/v<=2y$. Bound the absolute moment by the mean of $product_j (Y_j^2+b_j^2)^(r_j)$. By the continuous claim for all lower powers, its ratio to $product_j H_(r_j)$ is at most
$ product_j sum_(k=0)^(r_j) binom(r_j,k)
 frac((2r_j-2k-1)!!,(2r_j-1)!!) (b_j^2/v)^k
 <=40^14 exp(norm(b)^2/(40v)). $
The factorial quotient times the binomial is at most $1/k!$ by cancellation. Use $40^k<=40^(r_j)$ at site $j$. This leaves exponential decay at least $19y/20$.

Use Theorem 29 at index one with rates $(19/20)2pi^2 v/(1+alpha k_i)$. Since $2pi^2 v>324$, the sum off the origin including the mass, relative to the moment bound, is at most
$ 40^14 2^(-360) (20/19)^264 product_i(1+alpha k_i)^(1/32)
 < e^(-183) product_i(1+alpha/32)^(k_i). $
Use $1+alpha k<=(1+alpha)^k$ and concavity. Summing these absolute bounds proves the second term of Lemma 63 and justifies the exchanges of sums. $square$

#heading(level:2,numbering:none)[A second-order majorant valid at all lengths]
For $s>=0$ use
$ G_alpha^o(s)<=exp(s/(1+alpha)+nu_alpha s^2/2),
 quad nu_alpha=max_(j in {2,3,4})
 frac(alpha^2(1+(j-2)alpha),(1+alpha)(1+j alpha)(1+(j-1)alpha)). $
Indeed, scaled by $j!$, the coefficients on the right obey
$ m_j=m_(j-1)/(1+alpha)+(j-1)nu_alpha m_(j-2). $
At indices zero and one the two sides agree. Substituting $1/(1+j alpha)$ for $m_j$ gives a lower solution by the choice of $nu_alpha$. The test for all $j>=4$ reduces to that at four because $u/((u+alpha)(u+2alpha))$ decreases for $u=1+(j-2)alpha>=sqrt(2)alpha$. Coefficientwise comparison proves the claim.

#heading(level:2,numbering:none)[One integral frequency at a time]
Let $cal(D)_1$ be the one-slot odd sampled measure, before normalisation. For fixed nonzero $xi$, $abs(b)<=14$, one band and one group, write $S_xi(f)$ for the partner sum under $cal(D)_1$ with the extended character and factors
$ K_xi(g) e(eta dot delta+Q_f(g))
 exp((beta+"i" gamma)(b_*-B))
 min(1,exp((1-r)(T_g-ell))). $
Here $Q_f$ may be a real quadratic polynomial, including a constant. The first slot $f$ is restricted to the group's retained set $E$. A common bound in $Q_f$ prices in particular every interval phase above. The shift argument in Appendices AJ–AL will give a bound of the following form, used here as an input. With a triple $t,c_0,alpha>0$, put
$ D_xi(f)=1/d sum_i (t+c_0 e^(-alpha x_i)) abs(eta(z_i))^2, quad
 integral_E abs(S_xi(f))^2 e^(-2D_xi(f)) dif cal(D)_1(f)<=U_*^2 . $
The symbol $c_0$ here and in the angular estimates below denotes a spectral weight, unrelated to the scalar coefficient of $Q$.

For a monomial in the expansion of Lemma 61, each site with low and high orders $i,j$ contributes $abs(a_l)^(i+j)$ times the corresponding trigonometric product. The absolute coefficient is unchanged when a negative $a_l$ interchanges opposite frequencies since the product is real. For zero entries the terms of positive total order vanish. Relabel before summing over $f$, absorbing the translation by half a period in a sign. Thus, for each fixed combined label, Cauchy–Schwarz prices the monomial in the partner sum by
$ U_* (integral_E product_j abs(f_j)^(2r_j) e^(2D_xi(f)) dif cal(D)_1(f))^(1/2), $
where $r_j$ are the permuted site orders. Factors already bounded uniformly in $f$ can be taken outside.

If $z>=norm(xi)^2$, $m>=norm(xi)_1$, put
$ A_0=4(t+c_0)+frac(28 dot 17,1024)t m+
 frac(28,1024)c_0 sqrt(frac(V z,2e alpha)). $
On the table and $S$,
$ D_xi(f)<=A_0+t z+1/2 sum_i lambda_i e^(-alpha x_i),
 quad lambda_i=2c_0 abs(xi(z_i))^2/d . $
The shift costs $4(t+c_0)$ in square. For the cross term with $t$ use the coefficient bound 17. For the other use $abs(a(z_i))=sqrt(V x_i)$, $max_(x>=0) sqrt(x)e^(-alpha x)=1/sqrt(2e alpha)$ and Cauchy on the embeddings of $xi$. We can now drop every first-slot restriction, including parity at cost $sqrt(2)$, and use Lemma 63.

#heading(level:2,numbering:none)[A fourth moment with negacyclic signs]
Put $q_0=norm(xi)^2$, $K=norm(xi xi^*)^2/q_0^2$ and $A=nu_alpha c_0^2 z^2/d$. The product in $K$ is negacyclic. Then
$ sum_i lambda_i<=2c_0 z, quad
 d^(-1) sum_i abs(xi(z_i))^4=q_0^2 K . $
The majorant after Lemma 63 bounds $(product_i G_alpha^o(lambda_i))^(1/2)$ by $exp(c_0 z/(1+alpha)+A K)$. Use $sqrt(a+b)<=sqrt(a)+sqrt(b)$ on the two terms of that lemma.

It remains to average $exp(A K)$ in a sum of absolute Fourier coefficients. Keep all the marks of a given site together, including its low and high orders. Place the marked sites at uniformly random distinct positions and assign independent signs to their nonzero frequencies. Pad with extra zero marks to make 14 sites. This has constant multiplicity over each old placement. In the absolute series this average is exact because all other bounds are common to these choices. In particular the estimate using $U_*$ has already been made for *each* integral $xi$. We do not assume that arithmetic modulo the first input is invariant under these permutations.

Write $a_i=abs(xi_i)/sqrt(q_0)$ locally, let $S_0$ be the padded set and, for each $r!=0 mod 512$, put
$ E_r={i in S_0: i+r mod 512 in S_0}, quad n_r=abs(E_r), quad
 w_r=sum_(i in E_r) a_i^2 a_(i+r)^2 . $
Use cyclic indices on signs and magnitudes. With independent vertex signs $epsilon_i$, negacyclic multiplication gives
$ C_r=sum_(i in E_r) (-1)^floor((i+r)/512)
 epsilon_i epsilon_(i+r) a_i a_(i+r), quad
 K=1+sum_(r!=0) C_r^2. $
Thus $W=sum w_r=1-sum a_i^4<=13/14=:W_0$.

#claim("Lemma 64 · Repeated displacements")[Let $N'$ be $n_r$ for the directed displacement of any specified ordered pair of different marks. For $s>=0$ define
$ B_m(s)=2^(-m) sum_(j=0)^m binom(m,j) exp(s(m-2j)^2/m) . $
Then $bb(E) exp(A K)<=e^A bb(E) B_(N')(W_0 A)$.]

*Proof.* For fixed positions and displacement, the arcs split into paths and complete cycles of the permutation $i mapsto i+r$. On a path the signed products including the wrap signs are independent fair signs. Fix the first vertex sign and solve successively for the others. Different components have disjoint vertex sets.

#heading(level:2,numbering:none)[The benefit of a complete cycle]
On a cycle the arc signs are uniform subject to negative product. Its length $m=512/gcdop(512,r)$ is even, and $m r/512$ is odd. This last number counts wraps. Each allowed choice has two lifts to vertex signs. This includes cycles of length two. For nonnegative arc magnitudes $u_i$ the generating function for their signed sum is
$ product_i cosh(t u_i)-product_i sinh(t u_i) $
by conditioning on negative product. The odd coefficients vanish by symmetry and the even ones are moments divided by factorials, hence nonnegative. The series is coefficientwise bounded by the product of the hyperbolic cosines. Multiplication over components therefore bounds every even moment by that for independent arc signs.

For independent signs with a given sum of squared magnitudes, even moments are maximised at equal magnitudes. The moment of order $2j$ for two summands is the average of $(u^2+v^2 plus.minus 2u v)^j$, increasing in $u v$ at fixed $u^2+v^2$. Adding independent symmetric terms preserves this order by the binomial expansion. Take a maximiser on the compact sphere with least sum of fourth powers. Equalising any two unequal squares contradicts this choice. Summing the even moments proves, at $w_r>0$ and $s>=0$,
$ bb(E)_epsilon exp(s C_r^2/w_r)<=B_(n_r)(s). $

Apply Jensen with weights $w_r/W_0$ and remaining mass at zero. This bounds the mean of $exp(A(K-1))$ by the sum of the corresponding weighted $B_(n_r)(W_0 A)$ and the unused mass. Expand $w_r$ over ordered pairs of marks. After averaging positions every such pair has the same law of $N'$. The unused mass can be charged the same bound since $B_m>=1$. No independence between displacements is used. $square$

*Counting the law.* For a displacement of order $m$ there are $512/m$ cycles of length $m$. A subset of $a$ positions of one cycle, $0<a<m$, with $b$ occupied runs has $a-b$ internal directed arcs. There are
$ m/b binom(a-1,b-1) binom(m-a-1,b-1) $
choices by distinguishing the first position of one run and composing both occupied and empty lengths. Include also the empty and full subsets with 0 and $m$ arcs. Form the generating polynomial by size and number of arcs and take its $(512/m)$th power. Write $c_(m,j)$ for its coefficient at size 14 and $j$ arcs. Since there are $m/2$ displacements of order $m$,
$ pr[N'=j]=frac(sum_(m in {2,4,8,...,512})(m/2) j c_(m,j),14 dot 13 binom(512,14)). $
Here $m$ runs over powers of two. The factor $j$ is essential since the distinguished pair is uniform on ordered pairs of different marked sites.

#heading(level:2,numbering:none)[Charging every labelled monomial]
For a signed frequency $l$ at one site set $b(l)=floor(l^2/64+1/2)$. Write $J$ for the sum of these indices over the sites. For the given polynomial and $J$ set
$ z=64(J+7), quad m=min(floor(sqrt(14z)),10L+4(N-1)). $
At most 14 sites occur. Hence $z>=norm(xi)^2$ and the first bound on $norm(xi)_1$ follows by Cauchy. The low degree per occurrence is $L$. The high term for one occurrence has degree at most $N-1$, and for two or more at most $R-1<=2(N-1)$. With at most four high occurrences this gives the other bound. Count the frequencies *after* multiplying all powers at the site.

For $i+j<=2k$, $j<=4$ use
$ T_(i j)(y)=sum_l abs([e(l t)] X_0(t)^i Psi(t)^* A^j Psi(t)) y^(b(l)) , $
where the brackets extract a Fourier coefficient in $t$. For a sequence $M_s$ and a constant $a$ define the formal series
$ F= exp(frac(a+1650mu,26) u)
 (sum_(i,j) frac(T_(i j)(y) M_(i+j),26^(i+j) i! j!) u^i v^j)^512 , $
$ L_J(M,a)=sum_(i,j) abs([u^i v^j]P(u,v)) i! j! [u^i v^j y^J] F . $
The symbols $u,v,y$ here are formal. The exponential counts the offset and the common translation. Indeed $norm(a_"row")_1<=sqrt(512 dot 16822)<3300$ on $S$. The site series counts all ways of occupying labelled sites by multinomial expansion. The mean over the auxiliary variables must precede taking absolute values at a repeated site.

#claim("Lemma 65 · Absolute price at a fixed length")[For $M_s=sqrt(H_s)$ use
$ L^+_J=sqrt(2)L_J(M,217) e^(A_0+t z)
 (e^(c_0 z/(1+alpha)+A) bb(E) B_(N')(W_0 A) + e^(-183/2+c_0 z(1+alpha/32))) . $
The nonconstant terms of index $J$ for one group, band and signed row cost at most $6 M_"band" U_* L^+_J$, where $M_"band"$ is the sum of moduli in Lemma 62 and $U_*$ is uniform over this bin and band.]

*Proof.* Apply the first-slot Cauchy estimate to each fixed nonzero label. The first summand comes from the continuous term of Lemma 63 and Lemma 64, the other from the dual error. The factor six prices the interval and $M_"band"$ prices the tilt. Enlarge the absolute series to include zero labels only after applying these bounds. Their actual integral is treated separately. $square$

#heading(level:2,numbering:none)[An absolute tail before the interval transform]
For large $J$ we do not expand the common weight or $U$. Use Parseval in the two orientations to obtain $abs(Y)<=q sqrt(B/(d V))$. As $U(0)=0$, $abs(U')<=sqrt(1+0.29^2)$, and $R_B sqrt(B)$ is maximal at $B=260$, we have
$ R_B abs(U(Y))<=142. $
For $s<=14$ this gives $w abs(U(Y)+mu(norm(a)_1-1650))^s<=1.25(142+1650mu)^s$. Drop the constraints on the partner at cost at most $1+2^(-355)$ for its total mass. Keep table support in the first slot and drop its parity condition at cost two. With $D_j=exp(-j^2/(2v))/sqrt(2pi v)$ and $M_s=sum_(j=-17)^17 D_j abs(j)^s$, use
$ L^0_J=2.5 (1+2^(-355)) L_J(M,142) . $
This follows by the same multinomial expansion, with absolute first moments of the monomials in place of their root mean squares. No interval, angular or band factor is due. For each group the following upper bounds are on $log sum_(J>=J_0)L^0_J$.

#tab((25%,35%,40%),[Polynomial],[Cut $64J_0$],[Log upper bound],
 [0],[40960],[$-25.740636$],
 [3],[36608],[$-30.090135$],
 [4],[28416],[$-30.964048$],
 [5],[40960],[$-26.444986$])

#heading(level:2,numbering:none)[A finite list of angular weights]
For $0<=J<J_0$ use Lemma 65 with any of the following seven choices of $(10^5 t,10^5 c_0,100 alpha)$, in the indicated order.
$ (7,150,75), (9,182,75), (9,211,75), (10,275,110), $
$ (9,330,125), (11,400,125), (12,505,125). $
We will choose one for each polynomial, group, band and $J$ *before* averaging the placements in Lemma 64. The bound $norm(xi)^2<=64(J+7)<=40960+384<512^2$ is valid throughout the finite calculation. The largest frequencies in the tail require no assertion concerning cancellation of the inverse.

The two estimates use the same split by the actual labels. Even though some terms with zero frequency enter the overcount in Lemma 65, the signed expansion has no such terms in the remainder. The constant contribution is never replaced by a bound on an integral of a nonzero frequency.

#heading(level:2,numbering:none)[Reproducing the coefficient sums]
The following details specify the upper arrays in #raw("width_bands.txt"). Their entries are natural logarithms rounded up in units of $10^(-6)$. The replay #raw("width_bands.py") recomputes each row.

+ For each polynomial use Appendix AF's dyadic grid, including the padding with the new $N$. The same Taylor test works with $30<=N<=120$. Check the sine lower bound $1/250$ and the separation from half-integers in rounding every imaginary part. Clear the denominators of the matrix entries by $2^54$ times the least common multiple of $R-l$ for $L<l<N$. Compute each power through four by exact complex matrix multiplication. Check Hermitian symmetry, sum over each diagonal and multiply the Laurent polynomials as in Lemma 61.
+ Both signs enter the sum of moduli. For an integer sum of two squares $a$ use $(1+floor(sqrt(2^120 a)))/2^60$ as an upper square root and restore the denominator. Accumulate in $b(l)$, combining indices at or beyond $J_0$ in a last entry.
+ Use nonnegative arrays with denominator $2^208$ for the coefficients of the site series. Round up initially and after each of the nine squarings. For each multiplication pack the retained indices in a base equal to a power of 256 strictly larger than the product of the sums of the integer entries. No exact coefficient can reach that base, including the sum over contributing degree pairs. For each output degree pair subtract the sum of retained coefficients from the product sum for that pair, *before* rounding, to restore the last entry. Prior overflow cannot contribute to any lower index.
+ Multiply by the offset series in the same way. Retain total degrees through $2k$ and second degrees through four. Contract against the absolute coefficients of $P$ times the indicated factorials, rounded up. The two versions require separate site arrays. For the direct version sum from each index through the last entry before taking upper logs.
+ For the other version the placement average uses the rational distribution in Lemma 64. For $n=N'$ and $0<=j<=n$ use the exponent $A(1+13(n-2j)^2/(14n))$, rounding $A$ up to a multiple of $0.001$. Round $A_0$ up in units of $10^(-12)$ and use $e>2.718$ in its denominator. The positive exponential bounds use Appendix AF's integer procedure. The logarithm enclosures are specified in Appendix AL.

*What remains.* We next bound the constant integral. For the finite terms we must prove the estimate with $U_*$ at the claimed values, for the *same* groups. This requires an arithmetic estimate for the inverse, an analytic norm estimate for the offset, and a probability estimate for the inputs removed before doing either.

#pagebreak()
#heading(numbering:none)[Appendix AI · The torus average]
Write $b=5/4$, $p>=bb(E)_cal(G) omega$ and use $omega=w/R_B^14$ of Lemma 62. Unless indicated, expectations in this appendix are under the *normalised*, odd law $cal(G)$. The price obtained here will be converted back to $cal(D)$ once. We will prove the following estimate, with the change-of-polynomial terms evaluated on the sets of Appendix AN.

#claim("Proposition 66 · Constant terms")[For the polynomial of index 0 at all inputs, the integral of the constant coefficients times $w$, summed over 2,048 signed rows, is less than $(4/5) dot 0.021203742$. For a polynomial chosen on a subset there is a separate bound on the *increase*, stated at the end of the appendix.]

The factor $4/5$ converts the 2,560 multiplier in the certificate to 2,048. There is no likelihood adjustment in the statement. The proof uses two projections. The first integrates the polynomial at torus frequency zero. The second approximates the resulting coefficients by polynomials in the energy of the first slot and certifies the mean squared residuals. Correlations of the residuals with the weight and the transverse term are bounded explicitly.

#heading(level:2,numbering:none)[A signed average]
For a fixed first input write $H_r(f)$ for the coefficient of $z^r$ in the integral over the torus of the conditional square in Lemma 61, substituting $z$ for $U(Y)/26$. This coefficient depends only on the multiset of magnitudes of the first slot, hence is common to every position and both signs in this orientation. The constant $H_0$ is nonnegative.

Put $t=Y/26$, $t'=R_B t$, $d_1=0.29 dot 26theta/2$ and $u=1.042$. For $j>=1$ use
$ c_(2j)=u^(2j-2), quad c_(2j-1)=(2j-1)d_1 u^(2j-2). $
The average over the two signs of $R_B^14 (U(Y)/26)^r$ lies between zero and $c_r(t')^(2j)$ when $r=2j$ or $2j-1$ through 14. Indeed $abs(U(Y))<=u abs(Y)$, and the mean of the squares is at most $Y^2$ by
$ sin^2 t+0.29^2(1-cos t)^2<=2(1-cos t)<=t^2 . $
For odd powers the two arguments are a common nonnegative number at most $d_1 t^2$ plus or minus the same real number. Start at common number zero and use monotonicity and the mean value theorem. On the segment both absolute values are bounded by $u abs(t)$. Finally $R_B^14<=R_B^(2j)$.

#heading(level:2,numbering:none)[Two copies with the same first input]
Use indices $i+j<=2k$, $j<=4$, and the moments $m_(l j)$ defined in Appendix AH. For $d_s$ the absolute $s$th moment of one normalised sampled Gaussian coefficient *before* parity, put
$ U_(i j)=frac(sum_(l=0)^i binom(i,l) mu^(i-l) m_(l j),26^(i+j) i! j!),
 quad delta_0=1650mu/26 . $
By the conditional spectral law and multinomial expansion the one-site series for a torus average has coefficient $U_(i j) d_(i+j)$ at bidegree $(i,j)$. Its 512th power enumerates the slots of one polynomial. To integrate a *product* of torus averages use two independent copies of the torus and all auxiliary draws given the same $f$. The joint one-site series has coefficients
$ U_(i j) U_(l m) d_(i+j+l+m). $
The shared magnitude is crucial. Raise this series to power 512, truncating each index pair separately. In either calculation contract a pair of indices by
$ A_(i j r)=i! j! [x^i y^j z^r]P(x+z-delta_0,y) . $
This gives the mean and second moment of $H_r$ before the parity adjustment. The second moment contracts *both* index pairs.

Write $J_f=norm(f)^2/V$. For the moments of $J_f$ and its products with $H_r$, use the three-index series
$ U_(i j) d_(i+j+2s)/(V^s s!), quad 0<=s<=10. $
Raise to power 512, restore $s!$ and contract as before. Keeping the pair $(0,0)$ uncontracted gives the moments of $J_f$ alone. For each $r<=6$ solve the degree-five normal equations from these moments on the stated grid. Round the solution coefficients to nearest in units of $10^(-13)$ with ties to even, giving $Q_r$. Evaluate
$ bb(E) H_r^2-2bb(E)(H_r Q_r(J_f))+bb(E) Q_r(J_f)^2 $
at the *actual* coefficients, using the error bounds below. No exact orthogonality after rounding is required.

Write $m_r,s_r$ for upper bounds on the mean and standard deviation of $H_r$, with the means checked positive. Use $m_r^2+s_r^2$ for its second moment and $e_r$ for an upper bound on $norm(H_r-Q_r(J_f))_2$ at $r<=6$. These quantities apply under the odd law. They are stored with the polynomials by #raw("guide_split_dual.py") from the calculations in #raw("guide_projection.py") and #raw("fourier_zero.py"). The latter's additional energy derivative is unnecessary here.

#heading(level:2,numbering:none)[Controlling cancellations in the projections]
The coefficients of the projections are signed. We describe the precision needed before contracting them. Use grid $1/D$, $D=2^240$. For magnitudes through 128 the errors in the one-coordinate mass samples are below $2^(-220)$. Indeed Machin's formula with 64 terms and rounding has error below $2^(-230)$. For the exponential, divide the exponent of magnitude at most 600 by 1,024. Each of 68 successive term errors is at most one grid unit plus 0.586 times the preceding error. Together with the Taylor remainder they fit in 200 units before ten interval squarings. At each squaring $e$ grid units of error become at most $2e+e^2/D+1$, giving fewer than $401 dot 1024+2048$ units at the end. Use an integer square root for the normaliser. By Poisson the true mass sum differs from one by less than $2^(-450)$ and its alternating sum has modulus below $2^(-112)$ by the half-integer series.

For each of our four polynomials the sum of the moduli of the low coefficients including the constant plus the largest absolute row sum of $A$ is bounded by
$ mu+2sum_(l=1)^L abs(v'_l)+2sum_(L<l<N) abs(v'_l)R/(R-l)<=5/2 . $
Thus at magnitude $a$ the sum of absolute entries for two copies is at most $exp(5a/26)$, and for the energy calculation at most $exp(5a/52+a^2/V)$. Through 128 these are less than $2^36$ and $2^22$. The Gaussian tails with either factor, even times $a^2$, start below $2^(-640)$ per sign and decrease with ratio at most $1/2$ by comparing consecutive terms. The initial sum of errors including grid rounding is below $2^80/D$. Even $258 dot 2^(-220) dot 2^36 dot 128^2<2^(-161)$.

At a squaring of the truncated series, a total absolute error $e$ and computed absolute sum $a$ give error at most $(2a+e)e$ plus one grid unit per entry. Both computations check a final bound below $2^(-120)$. In the two-copy product, interchanging the two parts of a decomposition of the first pair of degrees also interchanges those of the second. Thus restricting to strict order in the first pair gives a factor two, with equal parts counted once.

Every monomial uses at most 34 coefficient positions. The unused alternating factors therefore bound the relative effect of conditioning on odd parity by $2^(-3000)$ on each nonnegative monomial before signed addition. Indeed divide the parity correction by the total mass to the number of unused positions, and use the ratio of alternating to ordinary mass there. On occupied sites the absolute alternating moment is at most its ordinary counterpart. The absolute series per normalised site costs at most $2bb(E)exp(5 f_0/26)<4$ for two copies by completing the square. For the energy series use linear term $5 f_0/52$ and reduce the rate by $2v/V$. This also gives less than four. Thus even after 512 factors the parity change fits within $2^(-1500)$ before restoring factorials.

#heading(level:2,numbering:none)[The error after contraction]
For fixed $r$ put $l=sum_(i,j) abs(A_(i j r))<2^34$. The numerical allowance for the mean is $2^(-84)$. The variance calculation subtracts the square of the computed mean, whose magnitude is below one, and adds $3 dot 2^(-84)+l^2 2^(-120)$. The unused margin in the first term also covers parity in the second moment. The energy-series error per entry with its final factorial restored is below $10! dot 2^(-118)$. With $n$ denoting the absolute sum of coefficients of $Q_r$, multiply this last error by $2n dot 2^34+n^2$ when certifying the residual. Check $n<8$. Round the norm upper bounds up to units of $10^(-17)$.

#heading(level:2,numbering:none)[Truncating the transverse term]
Put $s_i=x_i+y_i$, $A=1536$ and $c_*=q/(256 dot 26 sqrt(V))$. Each $t=Y/26$ is a sum over $i$ of $c_*$ times a real projection of the normalised partner $g(z_i)/sqrt(V)$ divided by $s_i$, including its sign and root factor. This follows by coefficient inversion in $-q g^* /D$. Replace $1/s_i$ by $(1-e^(-A s_i))/s_i$ and call the result $tilde(t)$. For every position on $S$,
$ abs(t')<=abs(tilde(t))+0.002 . $
Indeed $1/s_i<B-126$ since the other reciprocals sum to at least $255^2/513$. Thus
$ abs(t'-R_B tilde(t))<=c_* R_B B sup_(0<z<=B-126) z^(-1/2) e^(-A/z). $
The function in the supremum increases up to $2A$. On unit intervals of $B$ through 3,198 use the right endpoint for $B$ and that function and the left for $R_B$. For larger $B$ use $1/sqrt(2A)<1/55$ and monotonicity of $B R_B$. These integer endpoint checks are in #raw("offset_moments").

The basic scale is
$ L_*=(260 q^2)/(1024 dot 256 dot 26^2 V). $
The average of $(t')^2$ over the 1,024 unsigned positions of both orientations is at most $L_*$ since $B R_B^2<=260$. On one orientation use $2 L_*$. These statements require no probabilistic approximation.

For higher powers we use Laplace integration in a bounded box, then Poisson summation. The continuous distribution appears only in evaluating the zero term. Two different positions use different angles of the *same* Fourier block.

#heading(level:2,numbering:none)[The radial variable in a single block]
In a continuous Gaussian block the density of $s_i$ is $s e^(-s)$, independent of a uniform direction on the three-sphere. One real projection of the direction has moment $(2h)!/(4^h h!(h+1)!)$ at order $2h$ by the beta integral. The squared radial multiplier without $c_*^2$ is at most
$ (1-e^(-A s))^2/s<=min(768,1/s). $
Indeed $(1-e^(-u))^2<=u/2$ for $u>=0$ by differentiation. Consequently the coefficients of the one-block exponential moment series in the square of its argument are bounded by
$ b_h=frac(c_*^(2h),4^h h! (h+1)!) cases(
 1 & h=0,1,
 8 & h=2,
 768^(h-2)(1/2+1/(h-2)) & h>2
 ). $
For $h=2$ split the integral at $1/768$ and at one, using $1/2+log 768+e^(-1)<8$. For $h>2$ split at $1/768$ and drop $e^(-s)$ on both intervals.

#heading(level:2,numbering:none)[Sampling a product of transverse coordinates]
Write $p_i=[X^i](sum b_h X^h)^256$ through $i=14$. Put $a_0=1$ and $a_i=(2i)! p_i+2^(-79)$ for positive indices. These are upper bounds on the even moments of $tilde(t)$ under $cal(G)$. To justify the additive allowance, use the following calculation.

For any ordered product of $m<=28$ transverse coordinates expand its $256^m$ block choices. Each occurrence contributes a Laplace variable $u$ integrated from zero to $A$, by the truncated reciprocal formula. For a block with $h>0$ occurrences let $r=1+sum u$. After scaling by $sqrt(r)$ the four real coordinates have density $pi^(-2) e^(-norm(z)^2)$ and the scale cost is $r^(-2-h/2)$. Write the Fourier phase as $exp(-2"i" a dot z)$, $y=norm(a)^2$. Translate by $-"i" a/2$, justified by Gaussian decay on the closing faces. The exponential factors now have modulus $exp(-3y/4-norm(z)^2)$.

For a real linear factor in a unit direction the modulus after translation is at most $sqrt(X^2+y/4)$ where $X$ has density $e^(-x^2)/sqrt(pi)$. By Hölder the product costs at most $(h+y/4)^(h/2)<=h^(h/2) e^(y/8)$. Indeed use Cauchy and the triangle inequality in $L^h$ on $X^2+y/4$, with $(bb(E) X^(2h))^(1/h)<=h$ by Gaussian moments. Keep $e^(-y/2)$ in each used block and full decay otherwise.

Apply Theorem 29 to each parity lattice, of index two, with rates $2pi^2 v/(2r)$ on used blocks and $2pi^2 v$ elsewhere. In both slots the zero term's determinant factor cancels the parity factor two. Translation to odd parity gives phases of modulus one. Since $2pi^2 v>324$, with $s'=33/32$ each nonzero dual sum after this cancellation is at most
$ 2^(-360) 2^(s') product_"used"(2r)^(s')<1. $
Indeed $2r<=2^(12h)$ and $12 dot 28s'<347$. Adding the three nonzero products costs at most $2^(-356) product_"used"(2r)^(s')$. Drop $r^(s'-2)$ and use $2^(s')<2.1$. Integrate $r^(-h/2)$ over the $h$ Laplace variables at cost $(2sqrt(A/h))^h$ by $sum u>=h(product u)^(1/h)$.

Thus the total error before normalisation is at most
$ 2^(-356) (2 dot 256 c_* dot 2.1sqrt(A))^m < 2^(-81). $
The continuous moments through order 28 are below one at positive even orders by the finite series. Hölder gives the corresponding absolute mixed bounds. The normalisation costs less than the remaining allowance. This proves the claim for $a_i$.

#heading(level:2,numbering:none)[Averaging over two distinct positions]
Use the geometric mean of adjacent even moment bounds for each absolute odd moment. Denote the resulting list by $h_l$, so $h_(2i)=a_i$, and put
$ M_j=sum_(l=0)^(2j) binom(2j,l) h_l (0.002)^(2j-l) . $
Then $M_j$ bounds the mean of $bold(1)_S abs(t')^(2j)$ for $j<=14$. For orders four and six we need the variation of the position average itself. We work within one orientation.

#claim("Lemma 67 · Rotation average")[For $j=2,3$ on $S$,
$ 1/512 sum_l abs(t'_l)^(2j)<=a_j+D_j, quad D_j>=0, quad norm(D_j)_2<=w_j, $
with the explicit $w_j$ below. Here $l$ indexes the unsigned positions in that orientation.]

*Proof.* First consider the average for the truncated $tilde(t)$. For distinct positions at distance $k$ the continuous joint exponential moment series is
$ product_(i=0)^255 F(x^2+2alpha_i x y+y^2), quad alpha_i=cos((2i+1)k pi/512) , $
where $F(0)=1$ is the actual one-block series with coefficients between zero and $b_h$. This follows from the scalar product of the two unit directions and spherical symmetry. We can choose signs consistently because both powers needed are even. Every odd power of $alpha_i$ sums to zero over $i$. Indeed it is a linear combination of cosines at odd multiples of $k$. None of those multiples is divisible by 512, and the real part of the geometric sum vanishes.

Subtract the two marginal logarithms from the logarithm of this joint series. Its mixed term of degree two vanishes. If $C_h$ bounds the modulus of the coefficient at index $h$ of $log F$, the remaining series in $u=x^2,v'=y^2$ is majorised coefficientwise in absolute value by
$ D_*(u,v')=sum_(l,r>=1) 256 C_(l+r) binom(2(l+r),2r) u^l (v')^r . $
This uses the odd-power cancellation and then $abs(alpha_i)<=1$ in the expansion of each power. For $C_2$ use $max(b_2,b_1^2/2)$. For higher indices take coefficients of $sum_(j>=1)(sum_(h>=1) b_h X^h)^j/j$. We have used the actual logarithm before replacing signed coefficients by bounds.

Exponentiating the mixed logarithm and subtracting one gives the factor multiplying the product of the marginal series in the covariance. Thus the continuous covariance at distinct positions is at most
$ V_j=((2j)!)^2 [u^j(v')^j] (sum p_i u^i)(sum p_i(v')^i)(exp(D_*(u,v'))-1). $

#heading(level:2,numbering:none)[Fluctuations and the split between the slots]
Allow $a_(2j)/512$ for equal positions and $2^(-76)$ for change of the mixed and marginal moments by the preceding sampling bound and normalisation. Since $V_j>=0$, this gives the variance bound for the average. Take
$ w_j=sqrt(V_j+a_(2j)/512+2^(-76))+
 sqrt(sum_(l,m=0)^(2j-1) binom(2j,l)binom(2j,m)(0.002)^(4j-l-m) h_(l+m)) . $
The second term bounds the $L^2$ norm of $(abs(tilde(t))+0.002)^(2j)-abs(tilde(t))^(2j)$ by expanding its square with nonnegative coefficients. Use the absolute centred fluctuation of the truncated average plus the average of this error for $D_j$ and apply the triangle inequality. This proves Lemma 67. $square$

For the fourth and sixth powers the upper pairs $(a_j,w_j)$ rounded further up in units of $10^(-12)$ are $(2052739576,1506313578)$ and $(276576281,484391190)$. The computation retains units of $10^(-25)$ for these two pairs and $10^(-40)$ for $M_j$.

#claim("Lemma 68 · Difference of the two second moments")[Set
$ Delta=bold(1)_S R_B^2 sum_i (x_i-y_i)/s_i^2. $
Then $norm(Delta)_2<28$.]

*Proof.* Use $D=sum_i (x_i-y_i)((1-e^(-A s_i))/s_i)^2$. The error in replacing $Delta$ by $bold(1)_S R_B^2 D$ on $S$ is at most $2 R_B^2 B e^(-A/(B-126))<1$. Use $abs(x_i-y_i)<=s_i$ and $1-(1-e^(-u))^2<=2 e^(-u)$. As above use unit intervals of $B$ from 126 to 710. Thereafter drop the last exponential and use monotonicity of $B R_B^2$.

In a continuous block $(x_i-y_i)/s_i$ is uniform on $[-1,1]$, independent of $s_i$. Cross terms vanish and the squared radial multiplier has mean at most 8 as for $b_2$. The second moment of $D$ is therefore at most $256 dot 8/3$ in the continuous model. For the lattice error write each $x_i-y_i$ as a signed sum of four squares, using one Laplace variable per linear factor. The preceding Poisson calculation applies to all four factors even with repeated coordinates from either slot. Its bound before normalisation, allowing even $(4 dot 256)^4$ choices and no factor $c_*$, is
$ 2^(-356)(4 dot 256 dot 2 dot 2.1 sqrt(A))^4<2^(-256). $
Including normalisation costs less than $2^(-240)$ in total. Thus $norm(D)_2<27$ and adding the first error suffices. $square$

#heading(level:2,numbering:none)[Two cumulative measurements of energy]
To price a function of $(J_f,J_g)$ we use more than $omega<=b$. Put $T=T_f+T_g$, $h_*=16822/(2v)$ and
$ C=1-cos(eta(T_f-T_g)), quad eta=1/80. $
At each $h=440,442,...,510,h_*$ enclose the two integrals
$ F(h)=bb(E) omega bold(1)_(T<=h), quad F_C(h)=bb(E) omega C bold(1)_(T<=h). $
The extra measurement limits the mass of unequal splits. The following calculations use the symmetric reference only. In particular no symmetry of an invertibility test is needed.

*Ordinary measurement.* Apply Appendix O with first threshold $h$, real tilts $s=0.07,t=0.16$ and reciprocal factor $V_0$ of Lemma 62. Use $L_1+W_1$ on the energy axis for an upper bound and $L_1$ for a lower bound, with the same period 576. Replace the threshold in both the phase and the real exponential. The lower test may lose the endpoint. It uses $omega>=V_0$ on $S$. The upper test incurs the $0.00005$ excess in Lemma 62. Both multiply a nonnegative reciprocal factor.

For the lower test we must remove positive images from other periods. The underlying tilted step has no image from the preceding period since $h<576$ and $T>=0$. With $u=e^(-576s)$, all following images cost at most $u/(1-u)$ pointwise before the reciprocal factor. For $T<=740$,
$ V_0<=1.25 e^(t(b_*-65536/740)) $
by Cauchy. For larger $T$ omit $65536/740$ and tilt the sampled Gaussian to rate $512/740$. Dropping the two odd restrictions at cost four, its total after extracting $(740/512)^512$ is less than $4.01$ by the one-dimensional Gaussian sum at this larger variance. Thus the image charge is at most
$ 4.01 dot 1.25 e^(t b_*) frac(u,1-u)
 (e^(-65536 t/740)+e^(-228)(740/512)^512)<0.000001 . $

The energy coefficient moduli in the upper test are unchanged. Those of the lower test are at most twice those upper moduli by squared comparisons. Apply the dual price $0.000000646$ of Appendix O with the factor two from Lemma 62, the energy factor just given and $e^(s(h-h_*))$. Clamp the lower bound at zero before multiplying by $1-2^(-300)$ and use $1+2^(-300)$ on the upper bound before adding the excess. The last upper endpoint in #raw("guide_cdf.txt") gives $p=0.11600574$.

The following seven of the 37 pairs of intervals show the units of the two calculations. The columns for $F$ use $10^(-8)$ and those for $F_C$ use $10^(-10)$. The second pair uses the unequal-frequency argument that follows.
#tab((16%,21%,21%,21%,21%),[$h$],[$F$ lower],[$F$ upper],[$F_C$ lower],[$F_C$ upper],
 [440],[55],[5159],[0],[1000516],
 [452],[2610],[8560],[0],[1010447],
 [464],[35968],[50074],[98841],[1137671],
 [476],[284328],[343256],[896337],[2086107],
 [488],[1405978],[1608249],[4699808],[6401740],
 [500],[4637911],[5108240],[16243433],[18973062],
 [$h_*$],[10856865],[11600574],[39592785],[43484355])

#heading(level:2,numbering:none)[Unequal angular frequencies]
For the extra measurement, subtract the term with multiplier $exp(-"i" eta(T_f-T_g))$. This integral is real by exchange of the two slots in the symmetric *full* pair integral. Use $p'=a+"i" u$, $a=1.07$ and $z=t+"i" w'$ for a transform in Appendix O. In one block put $X=x_f+x_g$ and $Z=(x_f-x_g)/X$. At dual frequency zero, $Z$ is uniform on $[-1,1]$ conditionally on $X$, so with $J=-partial_z chi$ the replacement transform is
$ chi_eta(p',z)=frac(J(p'-"i" eta,z)-J(p'+"i" eta,z),2"i" eta). $
Indeed averaging the extra phase gives $sin(eta X)/(eta X)$. The derivative removes the factor $X$ from the integral for $chi$. With $v'=p'z$, $L=log p'+log z$, Euler's constant $gamma_0$ and harmonic numbers $H_n$, the series of Appendix N gives
$ p' J=1-sum_(n>=2)
 frac(n(H_n+H_(n-2)-2gamma_0-L)-1,n! (n-2)!) (v')^(n-1). $
Differentiation under the integral follows from exponential decay at both ends and in the series from absolute local uniform convergence in the two right half-planes. For each shifted argument verify $abs(v')<14$, $abs(L)<10$. Keep terms through 48. The ratio of successive absolute majorants is less than a half thereafter, so the tail costs at most $2(49(2 dot 49+12)+1)14^48/(49!47!)$.

*Small dual arguments.* In Lemma 24 use $q_0=abs(chi_eta)/Z_0$. Put $y=y_f+y_g$ for the two squared arguments. Retain the two cases, floors, $b_0$ and real radial density. In the first normalised polynomial add $eta y/(2a^2(1-a t))$. In the second polynomial and the normalised power bound add $eta/(a(1-a t))$.

To see why, take the original unit phase times $exp(-"i" eta X Z)$. Given $X,Z$, average the cosine of the Fourier phase over the two independent circular angles. Its quadratic term is
$ -X (y+(y_f-y_g) Z)/4. $
For the term in $y$ the original centred covariance proof is unchanged. For the other part use independence of $Z$ and $X$ under the real radial measure and $bb(E)Z=0$. It costs at most
$ y/4 bb(E)[X abs(Z) abs(exp(-"i" eta X Z)-1)]<=eta y bb(E)X^2/12. $
Use the original fourth-order remainder since the phase has unit modulus. The other two bounds follow by comparing to the old kernel with mean absolute error at most $eta bb(E) X/2$.

#heading(level:2,numbering:none)[One radial scale for the two planes]
The increased bounds pass the same endpoint tests as in Lemma 24, including $q_0=0.88,0.42$ and $y=0.6,0.9$ in the respective cases. The added linear and constant terms preserve the curvature argument. A positive power-law bound plus a nonnegative constant is log convex on the positive axis by Hölder. At the upper endpoint of the interval its worst value is again obtained at the smallest scale.

For the mixture part let
$ P_±=p' plus.minus "i" eta+l/z, quad V_±=2abs(P_±)^2/op("Re")(P_±), quad V'=max(V_+,V_-). $
The two Gaussian plane integrals give
$ k(l)=frac(exp(-y_f/(2P_+)-y_g/(2P_-)),P_+ P_-). $
The real decay controlling the Laplace representation is unchanged. Compute $D,L,r,R$ and the scale estimates of Lemma 24 using $a^2+(abs(u)+eta)^2$ or an upper bound instead of $abs(p')^2$ and its corresponding bound for $abs(p' z)$. Both real parts are equal. By the triangle inequality
$ max abs(P_±)/min abs(P_±)<=R_0=1+2eta/a. $
Thus the coefficient $1/abs(P_+ P_-)$ times $V'$ or $(V')^2$ is bounded by $R_0$ times the corresponding upper bound of Lemma 24. Include this factor for every first and second moment, even the first moment of the atom at time zero.

For $x=y_f/V_++y_g/V_-$,
$ abs(k'(l))<=frac((2+D x)e^(-x),(l-L)abs(P_+ P_-)), quad l>=R . $
Differentiate the product, use $abs(z P_±)>=l-L$ and $abs(P_±)/op("Re")(P_±)<=D$ on each term. Enlarge the scale by $3/2$ on the term in $x$ and then use $x>=y/V'$. This proves the same tail formulas with the stated factor, also for the fractional moments. We have recovered one positive scale per block. Lemma 25 applies unchanged.

In #raw("guide_imbalance.py") replace $chi^256$ by $chi^256-chi_eta^256$. Group absolute arguments as in Appendix O using the cuts in #raw("WIDTHS") and #raw("HEIGHTS"), ending the latter at 1.5. Use the greater of the two energy coefficient bounds at $h_*$ and the same factor $e^(s(h-h_*))$ at other cuts. The new dual price over 542 groups is below $585 dot 10^(-12)$ at $h_*$. Also charge the ordinary dual price. Since $0<=C<=2$ before subtraction, double the image and excess allowances of the ordinary comparison. The last interval is
$ 0.0039592785<=F_C(h_*)<=0.0043484355 . $

#heading(level:2,numbering:none)[A finite dual bound on the predictor]
For a single slot group integer squared norms in bins of width 12 starting at multiples of 12, through 16,822. To bound their masses, raise
$ D_0+2sum_(a=1)^129 D_a X^(a^2) $
to power 512, with the density samples of Appendix AH. No omitted term can enter a relevant degree. Use the odd degrees, double the masses and allow another $2^(-80)$ per bin for normalisation by Theorem 29. Round the initial coefficients and each square up to units of $2^(-80)$, packing in base $2^176$ after checking the square of the integer mass sum is smaller. Bound each $Q_r^+$ by the largest Bernstein coefficient on the corresponding closed interval of $J_f$, clipped below at zero. In this appendix $x^+=max(x,0)$.

Keep pairs of bins whose lower squared norms $a,b'$ sum to at most 16,822, with mass upper $d_i$ given by the product of the individual upper masses. We may combine opposite orders when the summand is symmetric. Index the interior cuts of the cumulative measurements starting at one, excluding $h_*$. Assign the pair to group $k(i)$ equal to the number of these cuts strictly less than $(a+b')/(2v)$. Write $F^-,F^+$ for the certified endpoints and set
$ M_0=F^+(h_*), quad M_k=M_0-F^-(h_k) quad (k>=1) , $
with $M_k^C$ defined using $F_C$. For this paragraph these symbols denote suffix bounds. In fact a pair in any group at least $k>0$ has actual energy strictly above $h_k$.

Let $X_i>=0$ be an upper predictor on pair $i$, with $0<=C_i<=C$ throughout that pair. For nonnegative nondecreasing sequences $tau_k,lambda_k$ with preceding values zero at $-1$ define
$ cal(U)(X)=sum_(k>=0) ((tau_k-tau_(k-1))M_k+(lambda_k-lambda_(k-1)) M_k^C) $
$ + b sum_i d_i (X_i-lambda_(k(i)) C_i-tau_(k(i)))^+ . $
This is an upper bound for the weighted integral. Indeed pay $tau_k+lambda_k C$ on each pair by summation by parts and use the height bound $b$ on the positive excess. There is no assertion that this dual choice is optimal.

Take $l=eta max(0,abs(a-b')-11)/(2v)$ and $u=eta(abs(a-b')+11)/(2v)$. If $u>=6$ use $C_i=0$. Otherwise take the smaller of the two lower bounds on $1-cos$ at $l,u$, rounded down to units of $10^(-10)$ and clipped below at zero. The function has no interior minimum in $(0,6)$.

#heading(level:2,numbering:none)[Using the same rounded value on both sides]
Use $j=ceil(r/2)$ in each summand. Bound the nonnegative functions
$ P_*=Q_0^++sum_(r=3)^6 c_r a_j Q_r^+, quad U=L_* (Q_2^++d_1 Q_1^+) $
on each energy bin by the preceding interval estimates. Round *each* of $P_*$ and $U$ upwards in units of $10^(-16)$ before adding. Use that same rounded $U$ for the difference below. Separately round the bin upper bounds on $Q_r^+$ to the same grid. Write bars for the average over the two orientations at the given pair. We need six applications of the dual inequality, to
$ X_0=overline(P_*+U), quad X_2=(U_f-U_g)^2,
 quad X_r=overline((Q_r^+)^2) quad (3<=r<=6). $
Round each of these up on the same grid. Denote the resulting six bounds by $V_r=cal(U)(X_r)$.

*Witness selection.* The following rules specify the choices in #raw("guide_split_dual.py"). The validity tests only require monotonicity and outward rounding. For a cut $h$ in ascending order, including $h_*$, put $i="nearest"(h v/12)$ and $j=max(1,"nearest"(v d/12))$, ties to even. The tuning distance $d$ is 60 for the last five functions and either 50 or 70 for the first. Use the larger of zero, the previous $lambda$, and the quotient
$ frac(X(i-j,i+j)-X(i,i),C_(i-j,i+j)) $
rounded down in units of $10^(-16)$. The arguments are bin numbers and the positive denominator is checked. Subtract $lambda_k C_i$ rounded *down* on the predictor grid and take the positive part. For a given group order the resulting scores from largest to smallest. Select the first score at which $b$ times the accumulated mass reaches $M_k-M_(k+1)$, taking zero if none, and a terminal suffix bound of zero. Whenever adjacent groups violate monotonicity, pool their lists and capacities and repeat. Check the final $tau$ sequence explicitly and evaluate the original dual expression. For $V_0$ keep the smaller upper bound.

*Why a difference is necessary.* By Parseval the two contributions to the average of $(t')^2$ over all positions are
$ frac(L_* R_B^2,260)sum_i y_i/s_i^2, quad
 frac(L_* R_B^2,260)sum_i x_i/s_i^2. $
They sum to at most $L_*$. On $S$ the first minus the second is $-L_* Delta/260$. Insert the nonnegative bin bounds *before* splitting into a mean and a difference. Lemma 68, $omega^2<=b omega$ and Cauchy then bound the combined main term by
$ V_0+frac(28,520)sqrt(b V_2). $

#heading(level:2,numbering:none)[Accounting for the residuals]
For identically distributed functions $E_f,E_g$ of the respective slots with norms at most $e$, put $v_0=sqrt(p(b+p)/2)$. Then
$ bb(E) omega overline(E)<=v_0 e, quad norm(E_f-E_g)_2<=sqrt(2)e . $
Indeed with $m=bb(E)omega$ and $a=bb(E)E_f$, the first expectation is at most
$ m a+sqrt(m(b-m)(e^2-a^2)/2) $
by the variance bound on the weight and independence *before* weighting. Use Cauchy and $m<=p$. The second inequality follows by expanding the square. Apply these bounds to the absolute residuals in the same split as for the predictor. The total error through order two is at most
$ v_0 e_0+L_* (v_0+b sqrt(2) dot 28/520)(e_2+d_1 e_1). $

For $3<=r<=6$ use Lemma 67. The part multiplying $a_j$ was included in $P_*$ except for its residual. Against $D_j$ use Cauchy with $norm(omega H_r^+)_2$. Bound the latter using either the mean and standard deviation or the predictor and its residual. The same bound applies in either orientation by symmetry, giving per order
$ c_r (a_j sqrt(p b) e_r+
 w_j min(sqrt(p b)m_r+b s_r,sqrt(b V_r)+b e_r)) . $

For $7<=r<=2k$ use
$ c_r (m_r min(b M_j,sqrt(L_* p b M_(2j-1)))+
 b s_r sqrt(min(M_(2j),2 L_* M_(2j-1)))) . $
Here $M_j$ again denotes the transverse moment bound. For the term in the mean use the moment itself or split the power into one and $2j-1$ by Cauchy over inputs and positions under $omega$. The weighted mean square is bounded by $L_* p$ over both orientations. For the centred term take the square of the position average in one orientation. It is bounded by the average at exponent $4j$, and by $2L_*$ times the average at exponent $4j-2$, again by Cauchy.

The four parts in order have the following upper numerators in units of $10^(-9)$ *after* multiplying by 2,560. The total is rounded separately from the exact sum with all allowances.
#tab((21%,20%,20%,17%,22%),[Main],[Orders 0–2],[Orders 3–6],[Higher],[Total],
 [18790814],[1395916],[984250],[32764],[21203742])
Multiplication by $2048/2560$ proves Proposition 66. $square$

The estimate includes the transverse shift. Neither a uniform inverse nor independence between its rounding errors would give the bound on the nonconstant terms that is needed separately.

#heading(level:2,numbering:none)[Changing the polynomial on a selected set]
We need a different constant-term estimate when the choice in Appendix AH depends on the pair. A relaxation valid for a nonnegative torus average need not hold for its signed change. Fix an orientation. For an ordered change $a arrow b'$ let $D_r=H_(b' r)-H_(a r)$ using zeros beyond each degree. For $r<=6$ let $Q_r$ now denote the difference of the two energy polynomials and take $e_r>=norm(D_r-Q_r(J_f))_2$. For $r>=7$ take $m_r$ to be the positive part of a mean upper bound on $D_r$ and $e_r$ an upper bound on its standard deviation.

To compute the cross term $bb(E)H_(a r) H_(b' r)$, take coefficients $U_(i j)^a U_(l m)^(b') d_(i+j+l+m)$ in the two-copy calculation. There is no extra parity cost. Use all ordered decompositions in squaring, or interchange the parts in the second pair whenever the first is interchanged. Both copies satisfy the same absolute bounds on site series. With $u$ the sum of the two absolute contraction norms and $v'$ the absolute coefficient sum of $Q_r$, compute
$ bb(E) H_(a r)^2+bb(E) H_(b' r)^2-2bb(E) H_(a r)H_(b' r)
 -2bb(E) D_r Q_r(J_f)+bb(E) Q_r(J_f)^2 . $
Allow $2^(-119)u^2+10! 2^(-118)(2u v'+(v')^2)$ for the two-copy and one-slot errors. At high orders set $Q_r=0$ and subtract the square of a lower bound on the modulus of the mean. For that use the absolute computed mean less $10! 2^(-118)u$ clipped below at zero. Increase the signed computed mean by the same allowance for its upper endpoint. Round the resulting norm and mean bounds up in units of $10^(-16)$. See #raw("guide_switch.py").

#heading(level:2,numbering:none)[Inputs to the change estimate]
Let $A$ be the set of inputs using this change, fixed across signs and positions. Suppose
$ bb(E) omega bold(1)_A<=p_A, quad A subset.eq {g in B_0}, quad pr[g in B_0]<=h_A. $
The choice $h_A=1$ is allowed. Use upper bounds $X_r$ and $Y_r$ on the weighted integrals over $A$ of $Q_r^+(J_f)$ and its square, respectively. The use of these nonnegative functions permits enlarging sets in computing their bounds. It does not permit enlarging $A$ in the original signed difference. Put $Z_r=X_r+sqrt(b p_A h_A)e_r$.

#heading(level:2,numbering:none)[A bound for each ordered change]
#claim("Lemma 69 · Changing the test on one orientation")[With the preceding bounds, the increase of the weighted constant term per signed position, averaged over all the positions and both signs of this orientation, is at most
$ Z_0+2L_* (Z_2+d_1 Z_1) $
$ +sum_(r=3)^6 c_r (a_j Z_r+w_j (sqrt(b Y_r)+b sqrt(h_A)e_r)) $
$ +sum_(r=7)^14 c_r (
 m_r min(b M_j,sqrt(2L_* p_A b M_(2j-1)))
 + b sqrt(h_A)e_r sqrt(min(M_(2j),2L_* M_(2j-1)))) . $
Here $j=ceil(r/2)$ in each summand. Use zero terms for an absent order.]

*Proof.* In the signed average, each power of $U(Y)/26$ after multiplication by $R_B^14$ has a nonnegative average, as shown at the beginning of this appendix. We can thus bound the coefficient of each power from above in the difference. For order zero use $R_B^14<=1$ after taking the positive part of the difference.

The residual of $D_r$ is a function only of $f$. Its $L^2$ norm on $g in B_0$ is at most $sqrt(h_A)e_r$ by independence in the original product before weighting. Since $omega^2<=b omega$, Cauchy bounds its weighted first absolute moment on $A$ by $sqrt(b p_A h_A)e_r$. This proves the comparison with $Z_r$ for orders through six whenever a first moment suffices.

For the first two positive orders use $2L_*$ for the average of $(t')^2$ in this orientation. Against the rotation errors of Lemma 67 use Cauchy. The weighted positive predictor has norm at most $sqrt(b Y_r)$ on $A$ and the weighted residual has norm at most $b sqrt(h_A)e_r$. For higher powers the position and input bounds of Proposition 66 apply with the same restriction to one orientation, the mass $p_A$ for the mean term and the factor $sqrt(h_A)$ for the centred norm. This proves the formula. $square$

Apply the lemma to $0 arrow 3$, $3 arrow 4$ and $0 arrow 5$, including a change through 3 on the set assigned 4. The orientation rules in Appendix AN are the same after the signed slot exchange. Consequently multiply each change estimate by 2,048 when summing the positions and orientations. The only remaining inputs for this part are nonnegative first-slot test integrals on the selected sets. Appendix AM supplies their estimates and Appendix AN specifies the sets and the sum.

#pagebreak()
#heading(numbering:none)[Appendix AJ · The shifted inverse on a smaller modulus]
Fix an orientation, one group, an integral $xi$ with $0<norm(xi)<=512$, a transverse frequency and a band as in Appendix AH. We now bound the second factor $U_*$ in that appendix. This and the following two appendices hold pointwise in their stated choices of parameters or give explicit bounds on integrals in the first input. Appendix AN will make the choice for each bin and check the combined price.

To clarify the order of operations, a random real shift puts two copies of the partner sum on a common translate of the coefficient lattice. Their difference $D$ is integral, so the phase from the inverse can be bounded on a finite quotient. Its modulus loses the common factor with $q xi^* D$. The count of such factors depends on the first input, as do the real shifts. They will be summed together. The transverse phase instead enters a differentiable amplitude. Its norm is the subject of Appendix AL.

Use $R$ for the integer ring again. For an ideal $frak(b)$ let $N(frak(b))$ be its index, $omega(frak(b))$ its number of distinct prime factors and
$ G_u(x)=(2pi v)^(-d) exp(-u T_x), quad T_x=norm(x)^2/(2v),
 quad Theta_(frak(b))(u)=sum_(x in frak(b)) exp(-u T_x). $
Here $d=256$. Put $m=1+2^(-355)$. For $0<u<=1$ the $G_u$ mass of a translate of $R$ is at most $m u^(-d)$ by Poisson as in Appendix AF. The bound also holds on a subset. Use natural logarithms in these estimates.

#heading(level:2,numbering:none)[The arithmetic hypotheses]
The first input $f$ has odd parity and the table bound, with $192<=T_f<300$ and $x_i=abs(f(z_i))^2/V>0$. Write
$ G=(product_i x_i)^(1/d), quad N=N(f R)=(V G)^d. $
We require $N<2^3261$ (in particular $log N<2261$), at most 26 distinct prime ideal factors, no prime over three, at most two primes over $q$ and no square divisor of prime index at most $e^420$. Here the last condition excludes $frak(p)^2$ when $N(frak(p))<=e^420$. We also require
$ s_64(f)=sum_(frak(p) ∣ f R) (64-log N(frak(p)))_+<425 . $
The prime over two is excluded by parity. These are conditions on the *first* input in this orientation. On regular inputs they apply also to the orientation starting with $g$. We will pay for that regularity under the original sampled measure. No condition on the partner beyond the ones in Appendix AH may be inserted into the character sum.

#heading(level:2,numbering:none)[A heat bound for invariant lattices]
For $t>0$ put
$ cal(T)(t)=(1-e^(-t/(2pi e)))^(-512), quad
 L(t)=cases(cal(T)(t) & t<=58,
 1+(cal(T)(58)-1)(58/t)^58 & t>58). $

#claim("Lemma 70 · Stable trace")[On any lattice $Lambda$ in coefficient space of covolume one invariant under the signed shift $X$,
$ sum_(z in Lambda) exp(-t norm(z)^2)<=L(t) . $
The bound is decreasing and log convex as a function of $log t$. It applies to the normalisations of any ideal and its dual.]

*Proof.* We verify stability. Every nonzero sublattice $H$ has slope $det(H)^(1/op("rank")(H))$, using its intrinsic covolume. A minimum exists by discreteness of each exterior power. A minimiser is primitive since saturation could otherwise decrease its covolume. For two minimisers we have
$ det(H+H') det(H inter H')<=det(H)det(H') $
with determinant one in rank zero. Extend a basis of the intersection in each lattice, possible by primitivity. Complementary columns projected off the intersection span spaces meeting trivially. Their combined volume is at most the product of the volumes since projection can only contract. This gives the displayed inequality. By minimality in the intersection, the sum has slope at most the minimum and hence is another minimiser. Compare the filtration argument of \[51\], Lemma 1.4 and Theorem 1.5.

All $X^j H$ are minimisers. Their sum over $0<=j<512$ has full rank. Indeed in a lattice basis $X$ has integral matrix with irreducible characteristic polynomial $Z^512+1$. Dependence of the orbit of a nonzero vector in $H$ would give a rational dependence, hence a nonzero polynomial of degree at most 511 annihilating that vector. This contradicts the polynomial Bézout identity. Thus the minimum slope to power 512 is a positive integer index. The minimum is one since the full lattice has covolume one.

Apply the finite heat trace inequality of Letwin, Reis and Rothvoss \[50\], Corollary 4.4, equation (4.6). Its hypothesis of weak stability is satisfied since every sublattice has covolume at least one. With $s^2=pi/t$ their bound is $cal(T)(t)$. For $t>58$ the rank-one condition implies $norm(z)>=1$ off the origin. Thus multiply the nonconstant part at 58 by $e^(58-t)<=(58/t)^58$. Ideals and their duals are invariant under the orthogonal signed shift. It remains to check the stated convexity.

#heading(level:2,numbering:none)[Two estimates from the trace]
For $C=2pi e$ the derivative of $log cal(T)$ in $log t$ is $-512(t/C)/(e^(t/C)-1)$, increasing. At 58 it is at most $-58$ since $e^(58/C)<1+512/C$. On the second piece use convexity of the logarithm of a sum of exponentials of affine functions, with initial derivative greater than $-58$. This also proves monotonicity. $square$

With $B=N(frak(b))$ we obtain
$ Theta_(frak(b))(u)<= L(u B^(1/d)/(2v)). $
For a coset of an ideal of log index at least $j>=0$, the $G_1$ mass with any real translation is at most
$ C(j)=e^(-i) cal(T)(2pi^2 v e^(-i/d)), quad i=min(j,695). $
Indeed remove the translation by Poisson and positivity. Uniformly shrink the centred lattice to covolume $e^i$, increasing each term. Apply Poisson again and the first, unmodified trace bound on the rescaled dual. For $G_u$ with $0<u<=1$ multiply this bound by $u^(-d)$ since the dual exponent only increases. In particular
$ 6 C(420)<e^(-404), quad C(695)<e^(-523) . $
The use of the unmodified trace is legitimate at all rates by the first part of the proof.

#heading(level:2,numbering:none)[Using the principal sublattice]
Take $r=1/64$, $delta_0=0.16$ and
$ H'=1/d sum_i 1/max(x_i,r), quad
 L'=sum_i log^+(r/x_i)+512 log coth(frac(d delta_0,2H')). $
We will require $H'<9$ and $L'<32$ on the first input. For $frak(a) ∣ f R$, $J=N(frak(a))$, $frak(b)=(f R) frak(a)^(-1)$ and $u>=delta_0$,
$ Theta_(frak(b))(u)<=1+exp(log J+L'-(u-delta_0)d G J^(-1/d)). $

To prove this, $Theta_(f R)(delta_0)$ is the coefficient lattice sum of $exp(-h^top A h)$ with eigenvalues $d delta_0 x_i$ twice each. Replace $x_i$ by $max(x_i,r)$ in this matrix, obtaining $A'$. The sum for $A$ is at most that for $A'$ times $sqrt(det(A')/det(A))$ by Poisson, since the inverse quadratic form decreases. This factor is exactly the exponential of the first term in $L'$.

#heading(level:2,numbering:none)[Pivots in the coefficient metric]
The orthogonal projection onto each conjugate plane has constant diagonal $1/d$. Thus every diagonal entry of $(A')^(-1)$ is $H'/(d delta_0)$. Each pivot in Gaussian elimination is at least the reciprocal. Indeed the pivot minimises the form with one coordinate fixed at one over the previously eliminated coordinates, and minimising over *all* other coordinates gives that reciprocal by completing the square. Sum first over the coordinate at each pivot. A shifted Gaussian costs at most the centred one by Poisson. For exponent $a$ use
$ sum_(j in ZZ) e^(-a j^2)<=1+2/(e^a-1)=coth(a/2). $
Together this gives $Theta_(f R)(delta_0)<=exp(L')$.

There are $J$ translates of $f R$ in $frak(b)$ by multiplicativity of indices. At rate $delta_0$ each costs at most the centred sum. For $0!=h in frak(b)$ we have
$ norm(h)^2>=nm(h)^(1/d)>=N(frak(b))^(1/d)=512v G J^(-1/d) $
by Parseval and the arithmetic–geometric mean inequality, followed by $h R subset.eq frak(b)$. Remove the extra damping at rate $u-delta_0$ from every nonzero term. Include the origin only once. This proves the principal estimate.

#heading(level:2,numbering:none)[An exact local correlation]
For a difference $D in R$ put
$ A=-q xi^*, quad frak(a)=f R+A D R, quad frak(b)=(f R) frak(a)^(-1), quad
 J=N(frak(a)), quad B=N(frak(b))=N/J . $
This is an integral ideal since at a prime of exponent $r$ in $f R$ the exponent of $frak(a)$ is $s=min(r,op("ord")(A D))$ and that of $frak(b)$ is $r-s$. Use the extended local inverse $I$ from Appendix AH, with independent residues across prime powers and the same residue for every local nonunit at a given prime. Write
$ K_I(g)=psi_f(A I(g)), quad
 F_D(g)=bb(E)_I K_I(g+D) overline(K_I(g)). $
We use the character of Appendix S. In particular $bb(E)_I K_I(g)$ is the $K_xi(g)$ of Appendix AH. There is just one draw of the extension in each product in $F_D$.

If $s=r$ the local factor is one everywhere. This is immediate for $A=0$ locally. Otherwise $D$ vanishes in the residue field. The arguments are both units with the inverse difference killed by $A$, or both are nonunits receiving the same value. Neither case introduces any residual twist.

#heading(level:2,numbering:none)[What is removed before completing a sum]
When $s<r$, the local character applied to a uniform replacement is nontrivial by the perfect pairing in Appendix S. With exactly one argument a nonunit the local expected product is zero. On two units it is the character of $-A D/(g(g+D))$. If both arguments are nonunits the expectation is one. This last case requires $D=0$ in the residue field and $r>=2$. Delete that residue class by setting its contribution to zero.

As in Theorem 31 delete also the critical classes $3g^2+3D g+D^2=0$ in the residue field for $r-s>=3$. When $D$ vanishes there only the nonunit class is involved. Otherwise there are at most two roots since no prime over two or three occurs. Each deletion requires $r>=2$ and hence residue field size $P>e^420$. Each contributes $r log P>840$ to the full $log N$. Hence three would give $log N>2520$, impossible. Even allowing six classes, against a translate of $G_u$ these changes cost less than $e^(-404)u^(-d)$ for $0<u<=1$. This replaces the function by zero on a union of exceptional classes. We pay for the union before taking absolute values in Fourier space.

Write $F'_D$ for the resulting function. It descends to $R\/frak(b)$. At each remaining prime of local length $l=r-s>0$ the proof of Theorem 31 at that length bounds every unnormalised Fourier coefficient by $4P^(l/2)$. It applies even to a phase reduced to a double pole in the field case. By the Chinese remainder theorem the normalised coefficients on the remaining quotient are bounded by $4^(omega(frak(b))) B^(-1/2)$.

#claim("Lemma 71 · Completion")[For any real centre $z$, linear twist $ell$ and $0<u<=1$,
$ abs(sum_(g in R) G_u(g-z)e(ell dot g) F'_D(g))
 <=4^(omega(frak(b))) sqrt(B) G_1(0) Theta_(frak(b))(u) . $
The estimate also holds with the odd indicator on $g$, and its proof allows all $u>0$.]

*Proof.* Sum over $lambda in frak(b)^∨ /ZZ^n$ in the finite expansion. By Poisson the sum of absolute values of the twisted Gaussian sums is at most
$ sum_(lambda in frak(b)^∨) hat(G)_u(lambda+ell)
 <=B G_1(0) Theta_(frak(b))(u). $
The last comparison is Poisson on the dual followed by taking absolute values of phases. Translation has modulus-one effect on each Fourier coefficient. Multiply by the normalised bound. The odd indicator is a sum of two twists of total absolute cost one. $square$

The estimate includes $B=1$. It uses the smaller modulus at the price of a Gaussian sum on a possibly *larger* lattice. It would not be justified to use $Theta_(f R)$ in place of $Theta_(frak(b))$.

#heading(level:2,numbering:none)[Representing the moving phase]
Use $u in {0.38,0.40,...,0.80}$ now for a real rate. Set $kappa=1.20$, $c=2-u-kappa$ and $r=1-c$ in the interval mask of Appendix AH. Put $z=beta+"i" gamma$, $beta=0.16$. A real coefficient vector has orthonormal plane coordinates $sqrt(2/n) (op("Re"),op("Im"))$ of each evaluation. Write $zeta=g(z_i)/sqrt(V)$, so its two real coordinates are these orthonormal coordinates divided by $sqrt(2v)$. A rotation or reflection of this plane can be made separately for each first input and frequency.

For plane $i$ write $x=x_i$, $Y=abs(zeta)^2$, $S=x+Y$, $a=abs(eta(z_i))$ and $tau_i=t+c_0 e^(-alpha x)$ with the angular parameters of Lemma 65. The phase of $e(eta dot delta)$ in this plane is
$ frac(2pi q a,d V sqrt(x)) op("Re")(zeta) / S $
after rotating the direction of the projection, by Parseval and $delta=q g^* /(f D_"Gram")$. Recall $D_"Gram"=f f^*+g g^*$. Thus the partner sum may use a smooth product with factors
$ A_(i,a)(zeta)=exp(-kappa Y/2-z/S+
 "i" lambda_i a op("Re")(zeta)(1/S-L_i)+"i" M_i Y),
 quad lambda_i=frac(2pi q,d V sqrt(x)) . $
Move the subtracted linear phase and the added quadratic phase with opposite signs to the external polynomial $Q_f$. The constants $L_i,M_i$ can depend on the plane and the fixed outer data. No approximation is involved. Restore the common multiplier $exp(z b_*)$ once.

#heading(level:2,numbering:none)[The real auxiliary density]
In each orthonormal plane let $rho_p$ be the law of a centred Gaussian of covariance $p T I_2$ with independent unit exponential $T$. Take the product $nu$ for widths $p_i>0$. In the $zeta$ coordinates the heat generator per unit exponential time is $p_i Delta/(4v)$. Thus for
$ B_(i,a)=(1-p_i Delta/(4v)) A_(i,a) $
we have $rho_(p_i) ast B_(i,a)=A_(i,a)$ in the original orthonormal plane. Indeed integrate the negative derivative of $e^(-T) P_(p_i T) A_(i,a)$ from zero to infinity, with $P$ Gaussian convolution in those coordinates. The boundary terms give the claim. Since $x>0$, each factor is smooth and rapidly decreasing with all derivatives. In applying this identity $a$ is fixed, not differentiated.

#heading(level:2,numbering:none)[A common real argument]
For the selected $f$ put $b(y)=exp(z b_*) product_i B_(i,a_i)$, with the indicated plane coordinates of $y$ and $a_i=abs(eta(z_i))$. To insert the lower energy bound $ell$ use
$ e^(-c ell/2)G_(u/2)(g)e^(-kappa T_g/2)e^(-c abs(T_g-ell)/2)
 =G_1(g) min(1,e^(c(T_g-ell))). $
The absolute-value exponential is a probability average of quadratic phases. Indeed $e^(-s abs(t))$ is the Fourier transform in angular units of $s/(pi(s^2+x^2))$ at $t$ for $s>0$, by integrating the elementary exponential on the two half-lines and applying inversion. For $s=0$ use an atom at zero. We may use a single standard Cauchy variable scaled by $c/2$ for every first polynomial.

Consequently $S_xi(f)$ is a mean, over the phase variable and the extension $I$, of sums
$ S_f=2 e^(-c ell/2) sum_(g in R) bold(1)_"odd"(g) G_(u/2)(g)
 e(Q_f(g)) K_I(g) (nu ast b)(g). $
We have absorbed the extra real phases in $Q_f$. Jensen permits us to average the squared bounds over the phase variable. For the extension, take the mean of the squares *before* bounding the correlations separately. All choices of widths and external phases are independent of the extension.

Use the real weight and periodisation
$ W(T)=e^(-72)+exp(-(T-180)^2/(2 dot 32^2)), quad
 Phi(y)=sum_(a in R) nu(a-y). $
The density singularities in a plane are harmless. The integral of $Phi$ over a unit cube is one. Write $tilde(nu),tilde(Phi)$ for the corresponding functions at widths $p_i/r_0^2$, $r_0=9/5$. Only the periodisation will be changed in the second norm. For $lambda>=0$ let
$ H(y)=1+Phi(y)+lambda tilde(Phi)(y), quad
 N_lambda^2=1/2 G_1(0) integral frac(abs(b(y))^2 H(y),W(T_y)) dif y. $
Assume $N_0^2<=e^(B+2D_xi(f))$ and the same bound with $tilde(B)$ for the norm with $1+tilde(Phi)$. Here $B,tilde(B)$ are log bounds for the squared amplitude, distinct from the reciprocal statistic and the ideal index. Appendix AL will give them using one input only. Hence
$ N_lambda^2<= e^(2D_xi(f)) (e^B+lambda e^(tilde(B))). $

#heading(level:2,numbering:none)[Cauchy before taking absolute values]
For each $D in R$ put
$ W_f(D)=e^(-u norm(D)^2/(8v)) integral frac(nu(h)nu(h+D),H(-h)) dif h . $
These weights depend on the first input. Even without the damping they sum to at most one, since the sum of the second density over $D$ is $Phi(-h)$.

#claim("Lemma 72 · Common real shift")[For each fixed external phase suppose $C_D$ bounds the modulus, uniformly in $h$ and every real linear form $l$, of
$ sum_(g in R) bold(1)_"odd"(g) bold(1)_"odd"(g+D)
 G_u(g+D/2) W(T_(g-h)) e(l(g)) F_D(g). $
Then
$ bb(E)_I abs(S_f)^2<=8e^(-c ell) N_lambda^2 sum_(D in R) W_f(D) C_D . $]

*Proof.* Write the convolution as an integral in the common variable $y$ and apply Cauchy with weight $G_1(0)H(y)/W(T_y)$ on $b$. The first integral is $2N_lambda^2$. In the second expand the square of the sum over lattice points. Write the two points as $g,g+D$, and put $h=g-y$ so $H(y)=H(-h)$ by periodicity. The density product satisfies the exact identity
$ G_(u/2)(g)G_(u/2)(g+D)=G_1(0)G_u(g+D/2)e^(-u norm(D)^2/(8v)). $
The prefactor $G_1(0)$ cancels the denominator from Cauchy. The external phase difference is linear up to a constant. Averaging over the extension now gives exactly $F_D$, with the same local replacements at both points. Only now take absolute values of the inner sums. The factor four from the outer scalar and two from the first integral give eight. Convergence of the expansion follows by bounding the Gaussian mass by $m u^(-d)$, $W<=1+e^(-72)$ and the sum of the weights by one. $square$

In particular, a bound for an average over $f$ proved for each fixed $D$ could not be inserted into this lemma without controlling $W_f(D)$. The factor $W(T_(g-h))$ also has to stay inside the sum. It is a function of the *real* argument to which Cauchy was applied. On the diagonal the weights obey the elementary bound
$ W_f(0)<=integral nu(h)^2 dif h=product_i (2pi p_i)^(-1), $
by adding two independent exponential times in each plane. Appendix AL will refine it for positive $lambda$.

#heading(level:2,numbering:none)[A quadratic phase in the energy]
In the rest of this appendix $B$ again denotes $N(frak(b))$. Define
$ B_0(a)=m a^(-d), quad Lambda(t)=exp(180t+32^2 t^2/2), quad
 M(a)=sum_(i=0)^128 binom(128,i) frac((2i-1)!!,(32a)^(2i)) $
with $(-1)!! = 1$. Use $t in {0,0.04,...,0.48}$, $a=u+t<=1$, in every minimum over $t$. Put
$ B'=e^(-72) B_0(u)+min_t Lambda(t) B_0(a). $
For $j=min(695,floor(log J))$ and $j<695$ write $Y=G J^(-1/d)$, $s=d a Y$ and
$ T_j(a)=min(L(s),1+exp(j+1+32-(a-0.16)d Y)), $
$ P_j(a)=4^26 (512 Y/(4 pi^2 v))^128 T_j(a) . $
A uniform upper bound can use $G$ from the upper endpoint of its interval and $log J=j$ in the prefactor, the lower endpoint and $log J=j+1$ in both traces. The two estimates above give $Theta_(frak(b))(a)<=T_j(a)$, since $B^(1/d)=512v Y$. Also $sqrt(B) G_1(0)=(512Y/(4pi^2v))^128$.

#claim("Lemma 73 · Weighted completion")[Let $P_j^+(a)$ be $P_j(a)$ or the improved bound of Lemma 74. Set $r_695=B'$ and at $j<695$ use
$ r_j=e^(-72) min(B_0(u),P_j^+(u))
 +min_t Lambda(t) min(B_0(a), M(a) P_j^+(a)), $
$ r_j^circle=e^(-72) P_j(u)+min_t Lambda(t) M(a) P_j(a). $
In Lemma 72 one may take $C_0=B'$. For $D!=0$ take
$ C_D=(1+e^(-72)) e^(-404) u^(-d)+r_j . $
At $j<695$ one may instead replace $r_j$ by
$ 4^(-omega(frak(a))+bold(1)_(j>=420)) r_j^circle . $
All inequalities are uniform in the linear phases and centres.]

#heading(level:2,numbering:none)[Proof of Lemma 73]
Put $y=g-h$, $H_0=h+D/2$. For $Z$ standard normal we have
$ exp(-(T-180)^2/(2 dot 32^2))
 =Lambda(t)e^(-t T) bb(E) exp("i" Z (T-180-32^2 t)/32), $
$ G_u(y+H_0)e^(-t T_y)=G_a(y+u H_0/a)exp(-u t T_(H_0)/a). $
The first identity is the normal characteristic function, the second completion of the square. Dropping the nonpositive exponent and taking absolute values before summing gives $B'$ for any difference. For $D=0$ no deletions are required. For other differences pay for the deleted classes first using $W<=1+e^(-72)$. The same trivial estimates apply after deletion.

In the remaining sum the two parity indicators give zero or one odd restriction according as $D$ is odd or even. Use Lemma 71 for the constant term of $W$. For the other term set $lambda=Z/32$. Translation to the new centre changes a quadratic phase only by a linear phase and a constant. A centred Gaussian of *complex* rate remains. Its Fourier transform satisfies
$ abs(hat(G)_(a-"i" lambda))=(1+lambda^2/a^2)^128 hat(G)_(a+lambda^2/a). $
Indeed the transformed prefactor has modulus $abs(a-"i" lambda)^(-d)$ and the real part of the inverse rate is $a/(a^2+lambda^2)$. The real rate on the right occurs only in the trace in Lemma 71. The proof by Poisson there permits arbitrary positive rates. The trace decreases as the rate increases, including in the refinement of Lemma 74. Thus use rate $a$ in every trace and average the multiplier, obtaining $M(a)$ by the even normal moments. All resulting expectations are absolutely convergent.

Finally, with $log J<695$ the ideal $frak(a)$ is square-free. Indeed repetitions would require $log J>840$. A prime in both $frak(a)$ and $frak(b)$ costs more than 420 in $log J$, so there is at most one and none for $j<420$. Hence
$ omega(frak(b))<=26-omega(frak(a))+bold(1)_(j>=420) . $
This improves the factor $4^26$ for both completed terms, with neither a trivial cap nor a second saving from the same prime. This proves the alternative estimate. $square$

#pagebreak()
#heading(numbering:none)[Appendix AK · Summing over the common ideal]
The estimate in Lemma 72 still depends on $f$ in the completed partner sum, in the weights $W_f(D)$ and in the index $J$. We give two ways to sum it. For small indices we improve the cost of field factors by a second use of Fourier squares. For large indices we use divisibility of $f$ and a comparison of the weights that allows the ideal to vary. Both must be compatible with choosing a different partner interval at each first polynomial.

#heading(level:2,numbering:none)[A second Fourier square]
Fix the modulus $frak(b)$ of Lemma 71, $B=N(frak(b))$, and select $k$ distinct primes of $frak(b)$ with residue sizes $P_i<=e^420$. They occur with exponent one even in $f R$. Thus $A,D$ are nonzero in each of the selected fields. Set $z_i=log P_i$, $z_I=sum_(i in I) z_i$ for $I subset.eq {1,...,k}$ and $s=a B^(1/d)/(2v)$ at rate $a$. Define
$ L_k(s,z)=4^(-k) sqrt(L(s) sum_I 6.01^abs(I) e^(-z_I/2) L(s e^(-z_I/d))) . $

#claim("Lemma 74 · Averages over the remaining fields")[In Lemma 71 one may replace $Theta_(frak(b))(a)$ by $L_k(s,z)$, retaining the factor $4^(omega(frak(b)))$. This applies after the local averages and deletions in Appendix AJ.]

*Proof.* In one such field let $F$ be the local factor, zero at $0,-D$. For its normalised Fourier coefficients set $M(b)=sqrt(P) abs(hat(F)(b))<=4$. The constant coefficient of $M^2$ is at most one. Each other coefficient is, up to reflection,
$ P^(-1) sum_x F(x+h) overline(F(x)), quad h!=0. $
This follows by expanding and using additive orthogonality. The phase is the difference at separation $h$ of a proper rational function with simple poles at $0,-D$ and opposite nonzero residues. There are four distinct simple poles unless $h=plus.minus D$. In the exceptional cases two poles coalesce with doubled nonzero residue since the characteristic is odd. All three remaining poles are simple. No omitted point becomes regular.

#heading(level:2,numbering:none)[Twists with specified support]
Use \[36\], Theorem 1.1, on the nontrivial additive character, with no multiplicative factor. Its parameters are $M=0$, $L<=8$ by (1.7), $U=0$. Each pole order is prime to the characteristic. The unnormalised sum is bounded by $6sqrt(P)+1$, from at most six terms of modulus $sqrt(P)$ and one of modulus one. Since $P>=12289$ as in Appendix AC, the normalised bound is $6.01/sqrt(P)$.

Return to Lemma 71 with weights $W_lambda=hat(G)_a(lambda+ell)$ on the dual of $frak(b)$ after Poisson. Apart from $4^(omega(frak(b))-k)/sqrt(B)$ we need to bound
$ sum_lambda W_lambda product_(i=1)^k M_i(b_i(lambda)), $
where $b_i(lambda)$ is the restriction of the finite character to field $i$. Cauchy bounds its square by
$ (sum_lambda W_lambda) (sum_lambda W_lambda product_(i=1)^k M_i(b_i(lambda))^2). $
The first factor is at most $B G_1(0) L(s)$. Expand the finite Fourier series of the squares in the second factor. A tuple of local twists is a unique element of $R\/frak(b)$, since the characters split over the product of local components. If its support is $I$, this element is represented in the integral ideal
$ frak(c)=frak(b) product_(i in I) frak(p)_i^(-1) $
because all other components vanish. Poisson with this twist costs at most $B$ times the sum of $G_a$ on its residue class modulo $frak(b)$, up to reflection. Translation in the dual variable contributes phases of modulus one.

For a fixed $I$ these residue classes are disjoint. Their union is contained in $frak(c)$ of index $B e^(-z_I)$. Thus all twists on this support together cost at most
$ 6.01^abs(I) e^(-z_I/2) B G_1(0) L(s e^(-z_I/d)), $
using the coefficient estimates and Lemma 70. Inserting the first factor and the removed multiplier proves the lemma. $square$

This proof also bounds the sum of absolute Fourier contributions on the dual. It therefore handles the translated complex Gaussian of Lemma 73, with its multiplier intact.

#heading(level:2,numbering:none)[Selecting fields without a factorisation]
For a bound $M<=26$ on the number of distinct primes in $f R$, define the admissible positive integers $k$ to be *only* those satisfying both $1<=k<=M$ and
$ k H<=420 M, quad H=2261+9(k-1). $
For $M=26$ these are precisely $1,2,3,4$. No term for a larger selection is used. The integer $k$ is a choice of proof, independent of how many field factors actually occur. The option $k=0$ always covers every input, and we take a minimum only over options proved to cover every input.
Use the maximum of $L_k(s,z)$ over the following lists of length $k$. Use all nines, and for each $0<=i<k$ take $i$ nines followed by $k-i$ copies of $(H-9i)/(M-i)$. Together with $k=0$ take the minimum over these rules, denoted $E_M(s)$. It is permissible to keep only $k=0$ at $s<38$.

Then $4^M E_M(s)$ bounds the trace with the local multipliers, in the sense of Lemma 74. For a fixed admissible positive $k$, if there are at most $M-k$ remaining distinct primes, the empty summand under the square root already gives enough. Otherwise sort their log norms, adding enough nines to reach length $M$. Each log is at least nine and the total is at most $H$, since fewer than $k$ entries were added. The first $k$ have total at most $k H/M<=420$. Use the actual primes among them in Lemma 74. If $p$ entries were added they can be taken first in ties. Thus the outside power of four after extracting $4^(-k+p)$ is at most $4^(M-k)$. Adding the omitted entries to the sum under the radical only increases it.

The sum under the radical is convex in the selected logs by log convexity of each positive summand from Lemma 70. In the ordered list of length $M$ take the first difference from nine and all successive differences. They are nonnegative and their weighted sum with weights $M,...,1$ is at most $H-9M$. This simplex has the origin and the single-coordinate endpoints as vertices. Its initial $k$ entries at those vertices, in the original variables, give just the stated lists. This proves the uniform rule. Though a vertex need not be realised by primes, the evaluation there is an upper comparison between real functions, after the character estimate for actual primes.

Use $M=26$ for $P_j^+(a)$ in Lemma 73 by replacing $L(s)$ in $T_j(a)$ by $E_26(s)$. Each rule is decreasing in $s$, and use of the unimproved rule below 38 preserves monotonicity. The principal estimate with the same outside factor is always available.

#heading(level:2,numbering:none)[A price for small common ideals]
Let $l_M(s)$ be the stored upper log of $E_M(s)$ on the *same* downward grid in $s$ for every $M$. For $18<=M<=26$ let $b_M$ be the maximum of zero and all $l_M(s)-l_26(s)$. For smaller $M$ use $b_M=4 log 4$. Define the nondecreasing weights
$ V_n=max_(0<=M<=n) 4^(M-26) e^(b_M), quad 0<=n<=26. $
This permits rounding up. With $n=omega(f R)$, use the uncapped expression $r_j^circle$ of Lemma 73 but replace $L(s)$ by $exp(l_26(s))$ in the traces. Call the result $r_j^*$.

For every $j<695$ the contribution after deletions is bounded by $V_n r_j^*$. For $n>=18$ use the ordered rule with $M=n$. Its rounded trace is bounded by $e^(b_n+l_26(s))$. This compares rounded bounds directly. No lower bound on the rounding error is needed. For smaller $n$ every option at 26 uses at most four selected primes. The empty summand implies $e^(l_26(s))>=4^(-4) L(s)$ at the rounded argument. This proves the comparison using the original trace. For the principal estimate $4^n<=4^26 V_n$ suffices. Factoring out $V_n$ works simultaneously over all choices of $t$ in Lemma 73.

For the first polynomial use $dif cal(D)_1(f)=2 bold(1)_"odd"(f) G_1(f)$ in sums. The nonzero first inputs retained in Appendix AJ satisfy
$ integral V_(omega(f R)) dif cal(D)_1(f)
 <=m V_0+sum_(n=1)^26 (V_n-V_(n-1)) p_n <= exp(-8.118676). $
Indeed sum indicators for the number of primes. Use $p_n=m$ through 14 and the distinct-divisor bound of Appendix AM with integer budget $3261+n$ afterwards. The certificate #raw("shift_allocate.py") uses arguments $i/32$ through 210, rounded further down to multiples of $1/8$ from 38 and of $1/2$ from 95. For $M=18,...,26$ the respective $10^6 b_M$ are

#align(center)[#text(size:9pt)[2707327, 2256441, 1353979, 1353979, 1353976, 1353950, 1353769, 1352714, 0.]]

This use of the mean will precede any sum over the different choices of the first-input parameters.

#heading(level:2,numbering:none)[A count for large common ideals]
Fix $D!=0$. For a finite bin $j<695$ count the distinct ideals $frak(a)$ possible in Lemma 71 with $j<=log J<j+1$. Give them weight $w^(omega(frak(a)))$, with $w=1$ or $1/4$. In bin 695 use $w=1$ and fix an ordering of prime factors with repetitions. Count only prefixes through the first time the log index reaches 695. In every case membership $f in frak(a)$ implies membership in the counted ideal.

Choose $0<=l<=b$ and $h>0$ satisfying
$ log(1+w exp(-l t-b(64-t)_+))<=h t, quad t=9,64. $
Put $a=512h$, $H(a)=a(log(180a)-1)/2$ and
$ V=sum_(i=0)^2 binom(512,i) (w exp(-9.42 l-54.58 b))^i, $
$ C_j(w)=l(j+1)+425b+6.239a+log V+
 cases(H(a) & j<695,6.82+H(a+1) & j=695). $

#claim("Lemma 75 · Weighted divisors")[The weighted count just defined multiplied by $exp(-norm(D)^2/360)$ is at most $exp(C_j(w))$.]

*Proof.* In the last bin first count prefixes *before* the final prime. In all cases the products being counted at this stage are square-free as in Lemma 73, with log norm below $j+1$. Pay $exp(l(j+1)+425b)$ and insert $exp(-l t-b(64-t)_+)$ per selected prime of log norm $t$. Their distinctness and the $s_64$ bound make the net factor at least one. There are at most two above $q$, chosen from 512 possibilities. Since $log q<9.42$ and $b>=l$, their total weighted sum is at most $V$.

All other selected primes divide $xi^* D$. The inequality defining $h$ holds on $[9,64]$ by convexity and thereafter by monotonicity. Expand the product over all these possible distinct primes, including the option of selecting none. It is at most
$ nm(xi^* D)^h<= (512 norm(D))^a<=e^(6.239a) norm(D)^a, $
using Parseval, arithmetic–geometric mean and $norm(xi)<=512$. This counts products, independently of their possible multiplicities as divisors.

#heading(level:2,numbering:none)[Counting the final prime]
For the last bin the prime crossing the threshold can repeat an earlier prime. It is among the odd prime divisors of $q xi^* D$. Even counting repetitions, their number is at most
$ (512/9)(16+log norm(D))<=e^6.82 norm(D), $
since $q dot 512<e^16$, each log norm is above nine and $norm(D)>=1$. All primes considered in this count are odd. Finally $max_(x>0) x^a e^(-x^2/360)=e^(H(a))$. Use $a+1$ for the last bin. This proves Lemma 75. $square$

In #raw("shift_cancel.py") the candidate $l,b$ lie on steps of $0.002$ in $[0,0.050]$ and $[l,0.080]$, respectively. The millionth grid value of $h$ must pass the two endpoint tests. The logarithms of $V$ and $180a$ (or $180(a+1)$) are rounded up to thousandths by testing $x exp(-z)<1$ for each candidate $z$ for $log x$. Floating point can influence the choice among valid bounds. Only the checked cost of the choice enters.

#heading(level:2,numbering:none)[Why the weight of a difference matters]
The preceding count cannot simply multiply the probability of an ideal by the sum of $W_f(D)$. The ideal is indexed by the difference, and the law of the difference uses the first polynomial. We will dominate this law by a mixture indexed by sets of narrow planes. Its coefficients are allowed to alter the Gaussian on $f$, with the alteration accounted for before summing on the ideal.

Let $K_p=rho_p ast rho_p$ in one orthonormal plane. In Lemma 72 dropping the denominator after the inner bound gives
$ W_f(D)<=e^(-norm(D)^2/360) product_i K_(p_i)(D_i), $
since $8v/360<0.38<=u$. Here $D_i$ is the projection of $D$ in that plane. Independent unit exponential times add to a gamma time of density $t e^(-t)$. Hence
$ K_p(y)=(2pi p)^(-1) g(norm(y)/sqrt(2p)), quad
 g(u)=integral_0^infinity exp(-t-u^2/t) dif t. $
All these functions integrate to one as densities $K_p$ and are finite at the origin. In particular $K_p(0)=1/(2pi p)$.

#heading(level:2,numbering:none)[Two scales with a compensating change of Gaussian]
Fix
$ (P,Q,r,s,z)=(2,0.14,0.25,0.68,2.5), quad H=P/Q . $
Here $z$ is a positive rate. At one plane write $p=p_i<=P$, $x=x_i$,
$ A=(1-r)s e^((1-s)x), quad B=r H z e^((1-z)x), $
$ J(theta)=(1-theta) log(A/(1-theta))+theta log(B/theta), $
with limits at the endpoints. Use either of these upper costs with $0<=theta<=1$ chosen separately in each plane.

+ Use $U_i=log(P/p)-J(theta)$ if $1+theta(H-1)<=P/p$.
+ Put $w=1+theta(sqrt(H)-1)$. Use $U_i=log(P/p)-J(theta)+1/2 log w-theta/4 log H$ if $w<=sqrt(P/p)$.

#claim("Lemma 76 · Comparison of differences")[For either choice,
$ K_p(y)<=e^(U_i) ((1-r)s e^((1-s)x) K_P(y)+r z e^((1-z)x) K_Q(y)). $]

*Proof.* Put $a=norm(y)/sqrt(2P)$. After a common scaling we compare $(P/p)g(a sqrt(P/p))$ with $A g(a)+B g(a sqrt(H))$. The function $g$ decreases, and $g(sqrt(u))$ is log convex in $u>=0$ by Hölder in the defining integral. The first constraint therefore gives
$ g(a sqrt(P/p))<= g(a)^(1-theta) g(a sqrt(H))^theta. $
Weighted arithmetic–geometric mean bounds this product by $e^(-J(theta))$ times the indicated sum.

For the second comparison we use log convexity of $g(u)/sqrt(u)$ for $u>0$. This allows interpolation in length rather than squared length, changing both the constraint and the coefficient. Substitute $t=u e^v$ in the integral, pair $v$ with $-v$ and put $h=u(cosh v-1)$. The result is
$ frac(g(u),sqrt(u))=2e^(-2u) integral_0^infinity frac(e^(-2h),sqrt(h)) frac(u+h,sqrt(u(2u+h))) dif h. $

#heading(level:2,numbering:none)[Summing the marked Gaussian]
For fixed $h>0$ the last quotient in the integral has second log derivative
$ 1/(2u^2)+1/(2(u+h/2)^2)-1/(u+h)^2>=0. $
Apply Hölder. For $a>0$ we have
$ g(a sqrt(P/p))<=g(a w)<=sqrt(w) H^(-theta/4) g(a)^(1-theta) g(a sqrt(H))^theta. $
The inequality extends to zero by continuity. Weighted arithmetic–geometric mean now proves the second bound of Lemma 76. $square$

Write $U=sum_i U_i$ and separate $e^U$ from the product in Lemma 76. The remaining common kernel depending on $f,D$ is
$ K(f,D)=product_i ((1-r)s e^((1-s)x_i) K_P(D_i)+r z e^((1-z)x_i) K_Q(D_i)). $
Mark the planes using the $Q$ term. Given $k$ marked planes, let $cal(P)_k$ be any common ceiling for the sum over $D in R$ of the product of the corresponding densities $K_P,K_Q$. Appendix AL constructs it without assuming that the actual sum depends only on $k$.

For $0<=t<min(s,z)$ set $H_k(t)=(s-t)^(d-k) (z-t)^k$. Use
$ F(j)=log sum_(k=0)^d binom(d,k) (1-r)^(d-k) r^k cal(P)_k inf_t [
 e^(-192t) frac(H_k(0),H_k(t)) cal(T)(frac(2pi^2 v e^(-j/d),H_k(t)^(1/d))) ] . $

#claim("Lemma 77 · Exchanging the two sums")[For each bin and rule of Lemma 75,
$ sum_(D!=0) e^(-norm(D)^2/360)
 sum_(frak(a)) w^(omega(frak(a))) integral_(f in frak(a), T_f>=192) K(f,D) dif cal(D)_1(f)
 <=2exp(C_j(w)+F(j)-j). $
For each $D$ take the possible ideals or prefixes specified there. At 695 the outer sum over ideals counts only the enlarged prefixes. The function $F$ is convex on $[0,695]$.]

#heading(level:2,numbering:none)[Proof of Lemma 77]
Fix $D$, one counted ideal and a set of $k$ marked planes in the expansion. Keep the factors $1-r,r$ and the densities of $D$ outside. After dropping the parity indicator at cost two, the first Gaussian has rates $lambda_i=z$ on marked planes and $lambda_i=s$ elsewhere. Indeed its multiplier is $product_i lambda_i e^((1-lambda_i)x_i)$. Use $e^(-t T_f)<=e^(-192t)$ before enlarging the sum to the whole ideal with positive rates $lambda_i-t$. Its continuous mass including the original rate factors is $H_k(0)/H_k(t)$.

Scale each plane by $sqrt(lambda_i-t)$. The determinant of the scaled ideal lattice is $N(frak(a))H_k(t)$. Shrink it uniformly to determinant $e^j H_k(t)$, increasing the centred sum. This direction uses the *enlarged* prefix at 695. The scaled lattice is invariant under $X$, since all the scalings commute with the plane rotations. Its dual after normalisation is therefore stable by Lemma 70. Poisson gives the mass factor $e^(-j) H_k(0)/H_k(t)$ and a dual sum of exponent $2pi^2 v$ on a lattice of determinant $e^(-j)/H_k(t)$. Apply the unmodified trace bound $cal(T)$ to obtain the bracket in $F$, outside $e^(-j)$. The infimum is allowed separately at each $k$.

All such first-variable estimates now depend on the selected planes only through $k$. For fixed $D$ apply Lemma 75 with its damping. Then sum the remaining densities over $D$, including zero if convenient, and apply $cal(P)_k$. Sum the nonnegative binomial weights to obtain the displayed inequality.

For convexity put $y=-log H_k(t)$. This is increasing and convex, so $t(y)$ is concave on an interval independent of $j$, including when $k=0$ or $d$. The log of the bracket becomes
$ -192 t(y)+log H_k(0)+y+log cal(T)(2pi^2 v exp((y-j)/d)). $
This is jointly convex in $j,y$ by Lemma 70. Taking the infimum in $y$ preserves convexity by taking convex combinations of approximate minimisers. The log of the sum of exponentials with the fixed positive weights is then convex by Hölder. $square$

#heading(level:2,numbering:none)[A common estimate for disjoint classes]
The calculation #raw("shift_marker.py") bounds $F$ at $0,100,160,200$, at $220,245,...,670$ and at 695. At each knot and $k$ choose $t$ on the grid $10^(-4)$ with the stated strict range check. Use outward positive arithmetic in Lemma 77, including an upper 256th root in the denominator, and certify an upper log to tenths. The chords of these upper values suffice. Only the fixed five parameters of Lemma 76 are used below.

Fix the data of Appendix AJ through the band. Partition the first inputs of one group into disjoint classes labelled $i$. Each first input has one partner energy interval. Allow the rate $u$, lower energy $ell$, choice of widths, $lambda$, bounds on $G$ and cut $k_i in {0,...,694}$ to depend on the class. A class can be subdivided down to one point. In class $i$ take bounds $b,b_D,b_U$, indexed by $i$ when needed, such that pointwise, with $A=e^(-2D_xi(f)) N_lambda^2$,
$ A<=e^b, quad A W_f(0)<=(2pi)^(-d)e^(b_D), quad A e^U<=e^(b_U). $
These are the three estimates that Appendix AL must supply. Define the following numbers using that class's parameters.
$ Z_i=8e^(-(0.80-u)ell), quad d_i=m(2pi)^(-d) B', quad
 y_i=m(1+e^(-72))e^(-404)u^(-d), $
$ A_(i j)^*=e^(-8.118676) r_j^* quad (0<=j<=k_i). $
For $j>k_i$ choose either of the following costs, with only the first allowed at 695, and record the corresponding $w_(i j)=1$ or $1/4$.
$ L_(i j)=2e^(F(j)-j)
 cases(r_j e^(C_j(1)) & w_(i j)=1,
 r_j^circle 4^(bold(1)_(j>=420)) e^(C_j(1/4)) & w_(i j)=1/4). $
For the first case at 695 use $r_695=B'$. The two choices at any other late index may be compared and the cheaper one kept, provided the comparison applies to the whole class in that bin.

#pagebreak()
#heading(level:2,numbering:none)[The arithmetic estimate]
#claim("Proposition 78 · Exchange with adaptive parameters")[For $U_*^2$ in Appendix AH one may use the following bound on the weighted integral for this group, given by the sum
$ sup_i Z_i (e^(b_(D,i)) d_i+e^(b_i)y_i)
 +sup_i Z_i e^(b_i) max_(j<=k_i) A_(i j)^* $
$ +sum_(j=1)^695 sum_(w in {1,1/4}) sup_(i:k_i<j, w_(i j)=w)
 Z_i e^(b_(U,i)) L_(i j) , $
with empty suprema taken as zero. The first supremum may be split into two. This estimate excludes the label, row and interval multipliers in Appendix AH.]

*Proof.* Apply Lemmas 72 and 73 for each fixed external phase and first input. Integrate against $cal(D)_1$ with the angular weight $exp(-2D_xi(f))$. On the diagonal use $B'$ and the second pointwise estimate. On the deletion term use the first estimate and $sum_D W_f(D)<=1$. Take the supremum of their sum before using the first mass bound $m$. The same sum of weights controls the nonzero shifts with $j<=k_i$, after extracting $V_(omega(f R))$ and maximising the remaining bound over $j$ in the class. Take the class supremum and then the mean of $V$ proved above.

For each other shift fix $j$ before summing. For the weighted rule the second estimate of Lemma 73 retains $w^(omega(frak(a)))$ and the displayed possible factor four. For the unweighted rule retain the first estimate there. Use Lemma 76 and the third pointwise bound, after which the kernel $K(f,D)$ and the damping are common. With $j,w$ fixed, replace the remaining class scalars by their supremum. Every retained $f$ belongs to one of the counted ideals, with the prefix convention at 695. Extend its sum to the nonnegative sum over the eligible ideals in Lemma 77. This gives the last line, since the factors from that lemma depend only on $j,w$.

The disjointness of the classes is used before each extension. The supremum cannot in general follow the sum over $j$ or combine the two counting distributions at a fixed $j$. Averaging over the external phase, including a single common Cauchy variable for the lower mask, finishes the proof. $square$

#pagebreak()
#heading(numbering:none)[Appendix AL · The real amplitude and its periodisation]
We prove the three pointwise inequalities used in Proposition 78. The width used to invert the convolution is observable nowhere in the protocol. It has two opposing effects in the proof. A larger width reduces the zero-shift term. It increases the Laplacian correction in the real amplitude. Both effects are retained until the final comparisons.

#heading(level:2,numbering:none)[From energy to products]
Use the weights of Appendix AJ. For consecutive $h,h'$ in the list
$ -12,-8,-5,-3,-1,1,3,5,8,12 $
write $a_j=(h+h')/64$ and $w_j=-180 a_j-h h'/2$. Then
$ W(T)^(-1)<=sum_(j=1)^9 e^(w_j+a_j T). $
Indeed $-log W(T)<= min(72,(T-180)^2/(2 dot 32^2))$. Interpolate the quadratic by secants at $T=180+32h$. Extend the first and last lines outward, where they dominate 72. At every argument at least one of the lines bounds the logarithm.

For a plane, secant and nonnegative amplitude $a$ in Appendix AJ define
$ F_(i j a)(zeta)=exp(a_j abs(zeta)^2-2tau_i a^2/d) abs(B_(i,a)(zeta))^2 . $
Let $J_(i j),K_(i j)>0$ be uniform upper bounds on
$ integral_CC F_(i j a)(zeta) frac(dif^2 zeta,pi), quad
 integral_CC abs(Delta F_(i j a)(zeta)) frac(dif^2 zeta,pi) . $
Here $Delta$ acts in the two Cartesian coordinates of $zeta$. These integrals are finite because $a_j<kappa$, $x_i>0$. We will bound them for all allowed imaginary parts of the tilt together. The measure is exactly the one from $G_1(0) dif y$ after the orthonormal change of variables and scaling by $sqrt(2v)$.

The ordinary part of $e^(-2D_xi(f))N_0^2$ now costs at most
$ 1/2 e^(2beta b_*) sum_j e^(w_j) product_i J_(i j). $
The periodic part includes $Phi$, which can be large near lattice points. We need a Fourier estimate with information at frequencies near zero as well as a bound at infinity.

#heading(level:2,numbering:none)[A Fourier inequality using positivity]
#claim("Lemma 79 · A Laplacian bound")[For a nonnegative nonzero Schwartz function $F$ on Euclidean space write $m=integral F$, $D=integral abs(Delta F)$ and use angular frequency $l$. Then $D>0$. With $s=norm(l)^2 m/D$,
$ frac(abs(integral F(x) exp("i" l dot x) dif x),m)<=P(s)
 =cases((sin sqrt(s)/sqrt(s))^2 & 0<=s<=pi^2/4,1/s & s>pi^2/4), $
using the limit at zero. Moreover $P(s)<=bb(E)e^(-s Z)$ for $Z=min(U,0.4226)$ and $U$ uniform on $[0,1]$.]

*Proof.* Fourier transformation of $Delta F$ gives the second estimate and rules out $D=0$ by continuity at zero. For $0<h<=pi$ put $k=sin(h)/h$. Define $A$ to be even and $2pi$-periodic, with
$ A(r)=cos r-1+k r^2/2 quad (0<=r<=h), quad
 A(r)=A(h) quad (h<=r<=pi). $
It is continuously differentiable. It decreases to its minimum at $h$ since $sin r/r$ decreases on $[0,pi]$. Its oscillation is $1-cos h-h sin(h)/2$. We have $cos r<=k-A''(r)$ weakly, with equality in the inner pieces and $cos h<=k$ on the boundary. No jumps of the first derivative occur.

Shift $l dot x$ by a constant so the absolute integral is the cosine integral. Multiply this inequality by $F>=0$ and integrate by parts twice, using $Delta_x A(l dot x+theta)=norm(l)^2 A''(l dot x+theta)$. Subtract the midpoint of the range of $A$ since $integral Delta F=0$. These steps also follow by periodic mollification. For $l!=0$ the ratio is at most
$ k+frac(1-cos h-h sin(h)/2,2s). $
For $s<=pi^2/4$ take $h=2sqrt(s)$. The two sine terms cancel. The resulting bound is $2(1-cos h)/h^2=(sin(h/2)/(h/2))^2$.

#heading(level:2,numbering:none)[The order of the comparisons]
Write $delta=0.4226$. On $[0,pi/2]$ we have $sin x/x<=e^(-x^2/6)$. Indeed the log derivative of the left side plus $x/3$, multiplied by $x sin x$, is $x cos x-sin x+x^2 sin(x)/3$. This starts at zero with derivative $x(x cos x-sin x)/3<=0$. For the first branch use $bb(E) Z=delta-delta^2/2<=1/3$ and Jensen. For the second use
$ s bb(E) e^(-s Z)=1+(s(1-delta)-1)e^(-delta s)>=1 $
since $s>2$. This proves Lemma 79. $square$

The first branch can be approached in dimension one. Convolve $(a-abs(x))_+ /a^2$ with a Gaussian of variance tending to zero. The second derivative before convolution has masses $1,-2,1$ divided by $a^2$ at $-a,0,a$. The integral of its absolute value after convolution tends to $4/a^2$ by considering disjoint fixed neighbourhoods of the atoms and using the triangle inequality. The Fourier transform tends to $(sin(l a/2)/(l a/2))^2$ and $s$ can be held fixed by a continuous change in $l$.

For $c>=0$ the function $m P(c m/D)$ increases weakly in each positive argument $m,D$. Indeed $P$ decreases while $s P(s)$ increases up to one and stays there. *First* replace the mass and the absolute Laplacian integral of $F_(i j a)$ by $J_(i j),K_(i j)$ in this expression, with the mass prefactor included. *Then* use the mixture in Lemma 79. Commuting those two steps would need an extra monotonicity assertion.

An ordinary Fourier frequency $l_i$ on one orthonormal plane becomes angular frequency $2pi sqrt(2v) l_i$ in $zeta$. The damped transform with measure $dif^2 zeta/pi$ is therefore bounded in modulus by
$ J_(i j) bb(E) exp(-2 pi^2 Q_(i j) Z_i norm(l_i)^2), quad Q_(i j)=4v J_(i j)/K_(i j). $
The normalised measure scales mass and absolute derivative integral together. If a factor vanishes identically the upper bound is immediate.

#heading(level:2,numbering:none)[Periodising an unequal product]
The transform of $Phi$ supplies the additional independent variance $p_i T_i$ with $T_i$ unit exponential. The periodic integral is justified by expanding the periodisation of the smooth product into its absolutely convergent Fourier series and using integrability of $Phi$ on one cell. Taking absolute values, each frequency has a product bound by the last estimate and the transforms of $Phi$. The product corresponds to independent times, with
$ S_i=p_i T_i+Q_(i j) Z_i . $
Thus after removing the $J_(i j)$ factors we need to bound the expectation of a Gaussian sum
$ cal(L)(S)=bb(E) sum_(l in R) exp(-2pi^2 sum_i S_i norm(l_i)^2). $
Here $l_i$ is the projection of the integral vector $l$ in the orthonormal plane. For $tilde(Phi)$ change just the $p_i$ in $S_i$ to $p_i/(9/5)^2$. In particular do not change the differential operator in $B_(i,a)$.

We have $cal(L)>=1$ by the term at zero. By Poisson this is also the expected sum of the centred Gaussian density with covariances $S_i I_2$ over $R$. For the marked estimate of Appendix AK we need this latter sum with $S_i=P T_i$ or $Q T_i$, where now each $T_i$ has density $t e^(-t)$ on the positive half-line. In either application the positive sums and expectations can be interchanged. The following finite comparison applies to both.

Use
$ f(a)=2 log coth(pi^2/a), quad f(0)=0, quad
 g(t)=cases(t & t<=1,1+log t & t>=1). $
Take knots $a_i$ consisting of zero followed by $1.5,1.75,...,9.75$ and rational heights $f_i>=f(a_i)$. Put $b_i=(f_(i+1)-f_i)/(a_(i+1)-a_i)$, $0<=i<34$. Choose the heights so the slopes are positive and strictly increasing, with $b_33 a_34>=1$. These indices count knots and are unrelated to the plane indices.

#heading(level:2,numbering:none)[Choosing a cutoff after the variances]
For $0<j<34$ set, with $u=b_(j-1)$, $w=b_j$,
$ r_j=d min(a_j(w-u),frac(a_j(w-u)^2,8u),frac((w-u)^2,8u^2)),
 quad r_0=r_34=0 . $
Define $C_j=exp(d(f_j-a_j b_j)+max(r_j,r_(j+1)))$ on the 34 intervals.

#claim("Lemma 80 · Moving cutoff")[For independent positive variances $S_i$ with finite inverse first moments,
$ cal(L)(S)<=sum_(j=0)^33 C_j product_(i=1)^d bb(E)exp(g(b_j/S_i)). $]

*Proof.* Fix the variances. Raise each to at least $b>0$. In the primal density the change in the exponential can only increase the mass. Pay the old to new normalisation ratio $product_i max(1,b/S_i)$. The inverse covariance has constant diagonal
$ a(b)=1/d sum_i 1/max(S_i,b) $
by the conjugate-plane projection formula of Appendix AJ. In the dual sum for the raised covariance, all its elimination pivots are at least $1/a(b)$ by that same pivot argument. Each shifted scalar Gaussian costs at most its centred sum, bounded by $coth(pi^2/a(b))$ using $j^2>=abs(j)$ on integers. Thus a valid log cost is
$ sum_i g(b/S_i)+d(f(a(b))-b a(b)), $
since $g(t)=log^+(t)+min(1,t)$.

Up to $pi^2$, $f$ is convex. Its second derivative has the sign of $x coth x-2$, with $x=2pi^2/a>=2$, and its limit is zero at the origin. The interpolant of the heights is therefore an upper bound. If $a(b_j) in [a_j,a_(j+1)]$ use that chord and $b=b_j$. The cost then has the claimed form even without $r$. Otherwise $a(b)$ crosses an interior knot $a_j$ on $[u,w]$ with the corresponding adjacent slopes. Indeed it is continuous and nonincreasing, starts with $a(b_0)>0$ and ends with $a(b_33)<=1/b_33<=a_34$.

#heading(level:2,numbering:none)[Rounding the cutoff to two endpoints]
At the crossing use $f_j$ for $f(a_j)$ and consider
$ H(b)=sum_i g(b/S_i)+d(f_j-a_j b). $
At $u,w$ the constant terms are exactly the intercepts of the adjacent chords times $d$. For an interior $b$ the excess over the larger endpoint is bounded by $r_j$, for the following three reasons.

+ Monotonicity of $g$ bounds $H(b)-H(w)$ by $d a_j(w-u)$.
+ In $x=log b$, each $g(e^x/S_i)$ is convex. The term $-d a_j e^x$ has second derivative at least $-d a_j w$. A function on a closed interval with second derivative at least $-A$ lies below its chord plus $A$ times the squared length divided by eight. Add a quadratic of curvature $A$ and apply convexity. Now $log(w/u)<=(w-u)/sqrt(w u)$ by $sinh t>=t$ for $t>=0$. This proves the second bound.
+ In $b$ the second derivative of each $g(b/S_i)$ is at least $-1/u^2$ on the smooth pieces and the first derivative is continuous. The same chord estimate proves the third bound.

Exponentiate, replace the maximum by the sum and then take expectations using independence. The integral is finite since $exp(g(t))<=1+e t$ for $t>=0$. This proves Lemma 80. $square$

#heading(level:2,numbering:none)[The marked sum of Appendix AK]
For $S=c T$ and $T$ of density $t e^(-t)$, put $x=b/c$. Then
$ bb(E) exp(g(b/S))=e (e^(-x)+x)-integral_0^1 e^z (1+x/z)e^(-x/z) dif z. $
Indeed $bb(E)max(1,x/T)=e^(-x)+x$ by integration. Subtract from $e$ times this quantity the expectation of $integral_(x/T)^1 e^z dif z$ on $x/T<=1$. The survival function of $T$ gives the formula. In Lemma 80 use $c=P$ for $d-k$ factors and $c=Q$ for the remaining $k$. This supplies $cal(P)_k$ in Lemma 77.

#heading(level:2,numbering:none)[The time with an atom]
For numerical upper bounds in the marked case #raw("shift_cap.py") uses 1,024 equal intervals of $[0,1]$. Lower bound the increasing survival factor by its left value, using zero for $x/z>64$. Integrate $e^z$ on each interval with a lower geometric progression for $exp(1/1024)$ and downward rounding to $2^(-72)$. For the knots of Lemma 80, bound $f(a)$ at $a>0$ by the first eight terms of $4 op("atanh")(r)$, $r=e^(-2pi^2/a)$, plus $4r^17/(17(1-r^2))$. Check the slope conditions exactly for the resulting rational heights.

For the real amplitude, take one plane and secant and abbreviate $Q=Q_(i j)$, $p=p_i$ or $p_i/(9/5)^2$. Write $S=p T+Q min(U,delta)$, $T$ unit exponential, $U$ independent uniform on $[0,1]$. To bound $bb(E)exp(g(b/S))$ interpolate $e^t$ linearly at $0,1/8,...,1$, continuing by $e t$ above one. With $w_0$ the first slope and $w_l$ the increases at the eight positive knots, we have
$ exp(g(t))<=1+sum_l w_l(t-l)_+ quad (t>=0). $
All weights are positive. Include the increase at one where the last chord meets the exact ray.

#claim("Lemma 81 · Positive parts")[Put
$ a=delta Q/p, quad h=min(1,a log(1+1/a)), quad
 R=frac(log(1+a)+0.578+(1-delta)h/delta,Q) . $
For $l>0$ write
$ H(l)=min(R,frac(log(1+2b/(3l p))+(1-delta)h(1/delta-l Q/b)_+,Q)), $
and $H(0)=R$. Then $bb(E)(b/S-l)_+<=b H(l)$, including at zero.]

*Proof.* We have $bb(E)[a/(T+a)]=a bb(E) log(1+T/a)<=h$ by integration by parts and Jensen. Also $bb(E)log T=-gamma_E$ with $gamma_E<0.578$. We give the details because both the additive constant and the constant inside the logarithm enter every plane.

#heading(level:2,numbering:none)[Integrating the continuous part]
For $n>=2$ the variable $n(1-U^(1/n))$ has density $(1-t/n)^(n-1)$ on $[0,n]$. Its mean log is $log n-sum_(j=1)^n 1/j$ by integrating the series for $log(1-y)$ against $n y^(n-1)$, with $n/(j(n+j))=1/j-1/(j+n)$. Dominate the log integrand by $abs(log t) e^(-t/2)$ and pass to the limit. The harmonic sum minus $log n$ decreases and at 1,024 is below $0.578$.

Condition on $T$. The continuous contribution to $bb(E)(1/S)$ is $Q^(-1) bb(E) log(1+a/T)<=(log(1+a)+gamma_E)/Q$ by concavity of $log(T+a)$. The atom contributes at most $(1-delta)h/(delta Q)$. This proves the bound by $R$, usable at every knot after scaling by $b$.

For positive $l$ on the atom use
$ (b/(p T+delta Q)-l)_+ <=(b/(delta Q)-l)_+ a/(T+a). $
For the continuous part enlarge the range of the uniform integral to the positive half-line. Integrating up to the positive-part cutoff gives $b phi(z)/Q$ with
$ z=b/(l p), quad phi(z)=integral_0^z e^(-t) (log(z/t)-1+t/z) dif t. $
We claim $phi(z)<=log(1+2z/3)$. The difference, right minus left, starts at zero by substituting $t=z u$. Since $phi'(z)=(z-1+e^(-z))/z^2$, the derivative of the difference has the sign of
$ F(z)=3/2-z/2-(z+3/2)e^(-z). $
We have $F(0)=F'(0)=0$, $F''(z)=(1/2-z)e^(-z)$ and $F'(infinity)=-1/2$. Hence $F$ changes sign just once on the positive axis, from positive to negative. The difference tends to $1-gamma_E-log(3/2)>0$ by the log integral above and $log(3/2)<0.406$. This proves the claim. Adding the atom and taking the smaller upper bound proves Lemma 81. $square$

#heading(level:2,numbering:none)[Keeping the products separate]
Reindex the energy choices by $j$ and the cutoff choices by $k$. To distinguish the two grids write $v_j$ for $-180a_j-h h'/2$ of the energy secant and $b_k,C_k$ as in Lemma 80. For a positive pair of mass and derivative ceilings define the one-plane price
$ M_(j k)(x_i)=log J_(i j)+log(1+b_k sum_l w_l H_(i j k)(l)) . $
Here Lemma 81 uses $b=b_k$, $p=p_i$, $Q=4v J_(i j)/K_(i j)$. Use the tilded price for $p=p_i/(9/5)^2$ with the same $J,K$. One may enlarge $b$ or decrease the scales $p,Q$ *in the expectation* before evaluating this formula. The exact integrand increases. We require no monotonicity of the upper expression $H$.

Take as squared log bounds for Appendix AJ
$ B=log sum_(j,k) exp(w_(j k)+sum_i M_(j k)(x_i)),
 quad w_(j k)=0.32 dot 239.36 + v_j+log C_k $
and the same expression with tilded prices for $tilde(B)$. Indeed $2beta b_*<0.32 dot 239.36$. Each periodised mass after extraction of the $J$ factors is bounded by Lemmas 79–81. Its ceiling for $cal(L)$ also bounds $(1+cal(L))/2$ and thus includes the ordinary integral. This proves the asserted bounds with 306 terms. A product of averages across planes would discard information about how the costs depend on the spectrum.

#heading(level:2,numbering:none)[Numerical logarithms]
In #raw("radial_hinges.py") take upper increments $w_l$ on the $10^(-7)$ grid. Enlarge each $b_k$ inside the expectation to the next $10^(-12)$ grid value. For logs reduce a positive rational to $2^n y$, $1<=y<2$. Sum increments to $i/1024$ for $i=floor(1024y)$, then the log of $1024y/i$. Each increment has form $2 op("atanh")(x)$, $0<=x<=1/2048$. Round the first three terms down on the $10^(-20)$ grid. The tail is at most $x^7<10^(-20)$. Use four units per increment for an upper bound, including when forming a lower bound with $n<0$. Negate the lower log of the reciprocal to obtain an upper log on the final grid $10^(-12)$.

#heading(level:2,numbering:none)[Interpolating the diagonal density]
Set $r=9/5$, $D_0=-sum_i log p_i$ and
$ L(t)=integral_0^infinity exp(-t cosh u) dif u, quad
 c_a=log(2 (pi/r^2)^a integral_0^infinity t L(t)^2 L(r t)^(-a) dif t). $
This $L$ denotes a scalar integral only in the following diagonal calculation.

#claim("Lemma 82 · Three scores")[For $a in {0,0.2,0.3}$, $c_0=0$, $c_(0.2)<=0.20785$, $c_(0.3)<=0.34694$. In Proposition 78 use upper bounds on
$ B-log(1-a), quad (1-a)(B+D_0)+a tilde(B)+d c_a, quad B+U-log(1-a) $
respectively for $b,b_D,b_U$.]

*Proof.* Set $lambda=a/(1-a) exp(B-tilde(B))$. Appendix AJ gives $e^(-2D_xi(f)) N_lambda^2<=e^B/(1-a)$, proving the first and third bounds. For positive $a$, by weighted arithmetic–geometric mean on $1+lambda tilde(nu)(h)$,
$ W_f(0)<=a^a (1-a)^(1-a) lambda^(-a)
 integral nu(h)^2 tilde(nu)(h)^(-a) dif h. $
Indeed $H(-h)$ includes $1+lambda tilde(nu)(h)$ and all divisions hold almost everywhere. We retain the full denominator until the common Gaussian sum of Lemma 72 has been bounded.

In one plane put $t=sqrt(2/p) norm(h)$. The time substitution $T=t e^u/2$ in the density of $rho_p$, followed by folding at zero, gives $rho_p(h)=L(t)/(pi p)$. The radial element is $pi p t dif t$. Thus the plane integral of $rho_p^2 rho_(p/r^2)^(-a)$ equals
$ frac(p^(a-1),pi)(pi/r^2)^a integral_0^infinity t L(t)^2 L(r t)^(-a) dif t
 =frac(p^a e^(c_a),2pi p). $
For $a=0$ use the identity for $K_p(0)$ to get $c_0=0$ and apply Lemma 72 directly. For positive $a$ multiply over the planes and substitute $lambda$. The factors involving powers of $a$ and $1-a$ cancel, giving precisely the middle score after removing $(2pi)^(-d)$.

#heading(level:2,numbering:none)[A scalar quadrature with two one-sided tails]
For the numerical constants include $(pi/r^2)^a<=1$ in the integrand, with the outside factor two applied last. At $b=2^(-16)$ and $0<t<=b$, split at $log(2/t)$ and use $cosh u>=e^u/2$ on the ray to get $L(t)<=log(2/t)+1$. Also $L(r t)>=1$ by integrating on $[0,2]$. Since $log(2/b)+1<13$ the integral on the left costs at most $b^2(13^2+13+1/2)/2$ by elementary integration. At $t>=24$,
$ L(t)<=e^(-t) sqrt(pi/(2t)), quad L(r t)>=e^(-r t-1)/sqrt(r t). $
Use $cosh u>=1+u^2/2$ in the Gaussian integral on the positive half-line and $cosh u<=1+u^2$ on $[0,1/sqrt(r t)]$ for the lower bound. Thus for $0<=a<=1/2$ the integrand is below $10t e^(-t)$ and the right integral below $250 e^(-24)$.

Use integer points in units $2^(-34)$ starting at $b$. Add the floor of the current integer divided by 256 through the first point reaching 24 and repeat the last increment once more. The function $log L$ is convex by Hölder. On a cell $[x,y]$ with following point $z$ use the upper chord of $log L(t)$ for the numerator. For $log L(r t)$ use the chord through $r y,r z$ extrapolated to the left, hence a lower bound. At $r y$ use the lower log enclosure and at $r z$ the upper. This uses the signs of the extrapolation coefficients. It gives an affine upper bound for the log of the integrand with the factor $t$ removed. Its exponential is convex. For upper exponential endpoint values $U,V$, integrate $t$ times their chord to obtain
$ (y-x)((2x+y)U+(x+2y)V)/6. $
Sum through the first point reaching 24. Overlap with the right tail is harmless.

#heading(level:2,numbering:none)[Enclosures on the log grid]
For $b<=t<=50$ take the full-line trapezoid sum for $exp(-t cosh u)$ of spacing $1/16$ and divide by two. Thus the full list of samples has multiplier $1/32$, including the mesh spacing. Its Fourier transform at angular frequency $s$ has modulus at most $2e^(-abs(s)) L(t cos 1)$ by shifting one unit in the imaginary direction giving decay. Indeed the real part of $cosh(x+"i" y)$ is $cosh x cos y$, so the vertical segments vanish uniformly for $abs(y)<=1$. Poisson bounds the half-line error by
$ 2 L(t cos 1)/(exp(32 pi)-1)<10^(-39), $
using $cos 1>1/2$ and the previous splitting bound. Sum through $abs(u)=20$. The omitted trapezoid terms are bounded by the monotone integral from 20, below $10^(-100)$ by $cosh u>=e^u/2$. Allow $10^(-38)$ on each side.

Use units $2^(-204)$ for exponentials. At $x=2^(-145)$ enclose $e^(-x)$ by $1-x$ and one further unit, by the alternating series. Outward squaring gives the base for $x=2^(-48)$. Successive powers indexed by seven bytes now suffice for the grid arguments below 116. From 116 on, $2^38$ units suffice as an upper bound. Enclose $2cosh(u)$ by addition and reciprocals, then round each exponent outward on the $2^(-48)$ grid. For $r t$ use the two enclosing arguments by monotonicity. Sum on the grid before taking the outward logarithms already described.

For $20a=1,...,6$ the resulting ceilings on $10^5 c_a$ in #raw("diagonal_density.py") are
#align(center)[4444, 9360, 14791, 20785, 27398, 34694.]
This proves Lemma 82. $square$

The scalar calculation does not assume a shape for $f$. It trades a smaller diagonal bound against the need to enclose a second periodic norm. We next construct both from the same differential estimates. Those estimates involve no time discretisation of the protocol and no sampling from a continuous law in its implementation.

#heading(level:2,numbering:none)[Differentiation in one plane]
Fix one energy secant $a$, and put $y=abs(zeta)^2$, $w=op("Re")zeta$, $s=x+y$, $z=beta+"i" gamma$, $r=kappa-a$. Choose real phase adjustments $L,R$ so that $M_i=-gamma R$ in Appendix AJ. With original amplitude $m$ use
$ u=m sqrt(2tau/d), quad k=frac(2pi q,512v d) sqrt(d/(2tau)),
 quad lambda=p/(4v x) . $
The two integrals of interest have the common factor $e^(-u^2)$ outside. Define
$ A=exp(-kappa y/2-z/s-"i" gamma R y+"i" u k w (1/s-L)/sqrt(x)),
 quad B=(1-p Delta/(4v))A, $
$ T=z/s^2-kappa/2-"i" gamma R, quad U=1/s-L. $
Twice differentiating the exponent and adding its squared gradient gives
$ B/A = 1-4lambda x (T+y(T^2-2z/s^3)) $
$ + "i" u lambda k sqrt(x) w (8x/s^3-4T(U-2y/s^2)) $
$ +u^2 lambda k^2 (U^2-4w^2 s^(-2)(U-y/s^2)). $
In fact $Delta(w U)=-8 x w/s^3$, and $norm(nabla(w U))^2=U^2-4w^2 s^(-2)(U-y/s^2)$. After using the width ratio, no bare reciprocal power of $x$ remains.

Multiply this polynomial by its coefficientwise conjugate. With coefficients $H_(l j)$ this gives
$ F=e^(a y) abs(B)^2=e^(-r y-2beta/s) sum_(l=0)^4 u^l sum_(j=0)^l w^j H_(l j)(y), $
where $j,l$ have the same parity. For $Delta F$, keeping the common exponential, replace each $w^j H$ by
$ j(j-1) w^(j-2) H+4w^j ((j+1) cal(D) H+y cal(D)^2 H), quad
 cal(D)=partial_y-r+2beta/s^2 . $
Omit the first term for $j<2$. This follows by the product rule and $nabla y=2zeta$ in real coordinates. It is an identity before angular integration.

#heading(level:2,numbering:none)[A signed and an absolute quadrature]
Use the following parameter ranges, which include the full set of panels used in the proof.
$ 0<x<=513, quad 0.8<=kappa<=1.5, quad 0.35<=r<=2.5, quad
 0.15<=beta<=0.4, quad abs(gamma)<=2.2, $
$ abs(L),abs(R)<=4, quad 0<p<=8, quad 0<lambda<=1, quad tau>=0.00004. $
At a fixed angle $theta$ put $y=e^t$, $zeta=e^(t/2)(cos theta,sin theta)$. Then $dif^2 zeta/pi=y dif t dif theta/(2pi)$. For either $V=F$ or $Delta F$ and $0<=l<=4$, set
$ g(t)=e^t [u^l] V, quad g_j=g(-120+j h) quad (0<=j<128/h). $
The brackets mean coefficient extraction and the finite lists are cyclic.

#claim("Lemma 83 · Two log-radius grids")[Uniformly in the indicated parameters and angle,
$ abs(integral_RR g(t) dif t-h sum_j g_j)<=10^(-10) quad (h=1/16), $
$ integral_RR abs(g(t)) dif t<=10^(-10)+h sum_j (abs(g_j)+0.45 abs(g_(j+1)-2g_j+g_(j-1)))
 quad (h=1/64). $
The second differences use the signed samples.]

*Proof.* Continue the coefficientwise conjugate polynomial as a polynomial in the same complex coordinates as its partner. In particular $y$ continues as the sum of two squares, without conjugating the extended coordinates. In $abs(op("Im")t)<=1.15$ put $Y=e^(op("Re")t)$, $S=x+Y$, $V_0=1+Y$, $D_0=1+1/S$. For the Laplacian allow another complex increment to either Cartesian coordinate of modulus at most $sqrt(min(1,S))/64$. This changes $y$ by at most
$ (2/64+1/4096) min(S,V_0)<min(S,V_0)/30. $
Indeed the initial coordinate has modulus at most $sqrt(Y)$. The same estimate applies to the change of its square.

#heading(level:2,numbering:none)[A uniform strip bound]
Since $cos(1.15)>0.4$, on each disk
$ op("Re") s>0.36 S, quad abs(s)<1.04 S, quad op("Re")(1/s)>0.33/S, $
$ abs(y),abs(w)^2<=1.04 min(S,V_0), quad op("Re") y>=0.36Y-1/30 . $
There are no poles. Thus $abs(T)<=40D_0^2$, $abs(U)<=7D_0$ and both $abs(y/s^2), abs(w^2/s^2)<=10D_0$. We have $k<80$, $lambda x<1/8$, $lambda sqrt(x)<=1/sqrt(8)$. In order by degree in $u$ the three coefficient bounds for $B/A$ are
$ 1000 V_0 D_0^4, quad 150000 V_0 D_0^3, quad 4700000 D_0^2 . $
For the first use $abs(z)<2.24$ and
$ 1+(40+1.04(40^2+4.48/0.36^3))/2<1000. $
For the second use $x<=S$, $abs(w)<=sqrt(1.04)V_0$ and
$ 80 sqrt(1.04/8) (8/0.36^3+160(7+20))<150000 . $
For the third use $80^2(49+40 dot 17)<4700000$. The product with the conjugate-coefficient polynomial costs at most $3 dot 10^13 V_0^2 D_0^8$ per coefficient. The exponential costs $1.1 exp(-0.126Y-0.099/S)$. Cauchy's integral formula bounds the two second derivatives together by an additional factor $4 dot 4096 D_0$. Finally
$ D_0^9 e^(-0.099/S)<=e^0.099 (9/(0.099 e))^9<10^14 . $
We conclude throughout the strip
$ abs(g(t))<=10^32 Y (1+Y)^2 exp(-0.12 Y),
 quad integral_RR abs(g(t+"i" b)) dif t<10^36 quad (abs(b)<=1.15), $
where the last bound follows by putting $dif t=dif Y/Y$ on each horizontal line.

#heading(level:2,numbering:none)[Absolute integration from signed samples]
Periodise $g$ with period 128. The strip bound gives uniform convergence on one period. The modulus of Fourier coefficient $m$ is at most $10^36 exp(-2pi dot 1.15 abs(m)/128)/128$ by moving the line of integration, with vanishing closing segments. Keep modes $abs(m)<=2048$ and call the polynomial $P$. The integral of the absolute error on a period, or the absolute error summed on either grid with its mesh weight, is below
$ 2 dot 10^36 frac(exp(-2pi dot 1.15 dot 2048/128),1-exp(-2pi dot 1.15/128))<3 dot 10^(-13). $
The integral and either mesh sum of $abs(g)$ outside $[-120,8)$ are below $10^(-18)$ each. On the left sum $2 dot 10^32 e^t$. On the right $Y>=e^8>2900$, so $Y(1+Y)^2<=e^(0.02Y)$ by logarithmic differentiation and the endpoint inequality. Each step increases $Y$ by at least $2900h$. These estimates include the tails folding back into the list. On the signed grid the discrepancy comes from the nonzero multiples of 2,048, all included in the displayed bound. This proves the first assertion.

Put $Omega=2pi dot 2048/128$. For any trigonometric polynomial $P$ with angular frequencies at most $Omega$, write $delta_h^2$ for the symmetric second difference. For $Omega h<=pi$,
$ norm(P'')_1<=pi^2/(4h^2) norm(delta_h^2 P)_1. $
Indeed $D=-delta_h^2/4$ is a contraction in $L^1$ with multiplier $sin^2(omega h/2)$ at frequency $omega$. The series for $(arcsin sqrt(z))^2$ has nonnegative coefficients, no constant term and sum $pi^2/4$ at one, by integrating the binomial series, squaring and taking the monotone limit. Evaluate this series in $D$. The resulting operator on $P$ gives $-h^2 P''/4$. Keeping one $D$ inside the norm proves the inequality. At spacing $pi/Omega$ it also gives $norm(P'')_1<=Omega^2 norm(P)_1$.

#heading(level:2,numbering:none)[Passing to the second difference]
Linear interpolation of a twice continuously differentiable periodic $f$ at spacing $h$ dividing the period gives
$ norm(f)_1<=h sum_j abs(f_j)+h^2/8 norm(f'')_1. $
In fact at a source $s in [0,h]$ the absolute Green kernel of the interpolation error equals $x(h-s)/h$ for $x<=s$ and $s(h-x)/h$ otherwise. Its integral in $x$ is $s(h-s)/2<=h^2/8$. Use this inequality on $P$ at $h=1/64$, then use the difference bound on $P''$. Apply interpolation again to $delta_h^2 P$, this time using the last frequency bound so that $1-Omega^2 h^2/8$ times its integral norm is bounded by the sampled absolute sum times $h$. The final multiplier on the difference sum times $h$ is
$ frac(pi^2,32(1-Omega^2 h^2/8))=frac(pi^2,32-pi^2)<0.45 . $
Transfer back from $P$ to $g$ with the integral and mesh errors, paying four times the mesh error on differences. The allowance $10^(-10)$ covers these terms. This proves Lemma 83. $square$

#heading(level:2,numbering:none)[Angular integration]
For the mass average with $c=cos theta$ use weights $1,1/2,3/8$ for powers $0,2,4$ and zero for odd powers. For the absolute derivative use the square root of the angular second moment. Explicitly for $h_0+h_2 c^2+h_4 c^4$ the second moment is
$ (h_0+h_2/2+3h_4/8)^2+(h_2+h_4)^2/8+h_4^2/128, $
and for $h_1 c+h_3 c^3$ it is
$ (h_1+3h_3/4)^2/2+h_3^2/32. $
Expand in $cos(j theta)$ and use orthogonality. At degree one one may use the mean absolute cosine $2/pi<0.64$ directly. Use these rules also on the *signed second differences* before taking absolute values. The triangle inequality over powers of the amplitude is needed only for the absolute derivative.

#heading(level:2,numbering:none)[All imaginary parts on a band]
Take $gamma=h t$, $abs(t)<=1$, $h$ the band ceiling. Write $q'=t^2$. The three lines of $B/A$ have the forms
$ A+B q'+"i" H t, quad u w (-D t+"i" Z), quad u^2(Y+X w^2) $
where the letters in this display denote real coefficients local to this calculation. Specifically, the imaginary part of $T$ is $h t(1/s^2-R)$, which proves the asserted dependence directly. The following table gives the real product coefficients, with one factor $t$ removed for odd $l$.

#tab((21%,58%,21%),
 [$(l,j)$],[Coefficient of $u^l w^j$],[Degree in $q'$],
 [$(0,0)$],[$(A+B q')^2+H^2 q'$],[2],
 [$(1,1)$],[$2(H Z-D(A+B q'))$],[1],
 [$(2,0)$],[$2Y(A+B q')$],[1],
 [$(2,2)$],[$2X(A+B q')+Z^2+D^2 q'$],[1],
 [$(3,1),(3,3)$],[$-2D Y,-2D X$],[0],
 [$(4,0),(4,2),(4,4)$],[$Y^2,2Y X,X^2$],[0])

Use the Bernstein basis of the indicated degree on $[0,1]$, giving fourteen scalar coefficients. The middle coefficient at degree two is $A(A+B)+H^2/2$. For the actual signed mass, the odd powers vanish after averaging. The polynomial in $q'$ at fixed $u$ is convex because the leading quadratic coefficient is a nonnegative square with positive exponential factor. Thus test $q'=0,1$ separately. This use of convexity is for the actual product before bounds on individual pieces.

For the absolute derivative or its signed second differences take absolute values using the triangle inequality on the Bernstein weights. The removed factor has modulus at most one. Elevate the linear coefficients to degree two by taking their average for the middle coefficient. The weights are now common to each polynomial in $u$. Consequently we may bound the supremum by the largest of three suprema. The same interpolation weights occur at every radial sample.

#heading(level:2,numbering:none)[Keeping a common first-coordinate value]
On a closed panel $x=m+delta t$, $abs(t)<=1$, $m-delta>0$, now reserve $t$ for the panel coordinate. Use three intervals $(a,b,c)$ to represent $a+b t+c t^2$. For each actual $t$ there must exist a choice of elements from the intervals giving the exact value. In particular the remainder coefficient can vary with $t$. Multiplication by $(A,B,C)$ gives the intervals
$ (a A, a B+b A, a C+b B+c A+[-1,1](b C+c B)+[0,1]c C). $
This follows by expansion. For a square one may use interval squares of repeated factors. Write $s=m+y$ and $h=2beta$ temporarily. The nonpolynomial inputs have the following triples.
#tab((19%,19%,21%,41%),
 [Input],[$a$],[$b$],[$c$],
 [$1/(x+y)$],[$1/s$],[$-delta/s^2$],[$delta^2/(s^2(x+y))$],
 [$sqrt(x)$],[$sqrt(m)$],[$delta/(2sqrt(m))$],[$-delta^2/(2sqrt(m)(sqrt(m)+sqrt(x))^2)$],
 [$e^(-h/(x+y))$],[$e^(-h/s)$],[$h delta e^(-h/s)/s^2$],[$delta^2 h v^3(h v-2)e^(-h v)/2$])
In this table only, $v$ ranges over $1/(x+y)$ in the panel. The first two identities follow by division and rationalisation. The last uses the second derivative with an intermediate argument.

For the basis of degree two in $(1+t)/2$ the three Bernstein coefficients are $a-b+c$, $a-c$, $a+b+c$. For each actual $t$ their convex combination represents the exact value for appropriate interval elements. The weights are common across all samples, angular powers, imaginary-part choices and rates. Hence signed combinations can use the same three indices through the sums and differences. For absolute values and angular norms use the triangle inequality. At the end we can take the largest of the three bounds, separately for mass and derivative. The analytic remainder in Lemma 83 applies to the original function. The functions represented by individual Bernstein coefficients need no separate continuation to the strip.

#heading(level:2,numbering:none)[Shared derivatives and width choices]
Propagate each coefficient with its first two ordinary derivatives in $y$ by the product rule, starting with $(1/s,-1/s^2,2/s^3)$, $s=x+y$ again. Put $D=2beta/s^2$, $D'=-4beta/s^3$. For a term $w^j H$ the coefficients at angular degree $j$ in ascending powers of $r$ for the Laplacian are
$ 4(y H''+(1+j+2y D)H'+((1+j)D+y(D^2+D'))H), $
$ -4(2y H'+(1+j+2y D)H), quad 4y H. $
These follow from expanding the differential operator above. Add the terms lowering the angular degree to the constant coefficient in $r$. For the resulting degree $j$ multiply by $y^(j/2)$, the exponential $e^(-2beta/s)$ and the mesh Jacobian $y$, then take the three panel coefficients. Restore the rate polynomial and the factor $e^(-r y)$. This permits all nine rates to share one differentiation.

In the log-radius list, treat all $t_"grid"<-18$ by one enclosure $0<=y<=e^(-18)$ *before* including the Jacobian. Their total Jacobian times mesh spacing is at most $e^(-18)$ since $h/(e^h-1)<=1$. Use absolute sums with $abs(cos theta)<=1$ there. Multiply this allowance by three for the second grid since $1+4 dot 0.45<3$. Replace those entries by zero in the list, including differences centred just before and after the retained entries. This is the cyclic difference rule with a summable error on the removed terms.

For the width write $p/x=phi/2^30$, and use baseline $phi_0>=phi>0$ and $tau_0=0.001$. Split each coefficient in $u$ by degree $i=0,1,2$ in $phi$. The factor $B/A$ is affine in $phi$, with constant part one. Thus in its product the parts are one, twice the real part of the linear term, and its squared modulus. In degree $l$ of $u$, multiply part $i$ computed at baseline by
$ (phi/phi_0)^i (tau_0/tau)^(l/2). $
Indeed each power of $u$ comes with one power of $k$. Both scalings commute with the ordinary derivatives in $y$.

#heading(level:2,numbering:none)[Finite computation of the coefficients]
In each part retain the signed sums for the mass. For the absolute derivative bound each part separately by the triangle inequality, including its second differences. For each panel coefficient and rate this gives fourteen outputs, five for the mass and nine for the derivative. Their amplitude degrees in order are
$ (0,0,2,2,4), quad (0,0,0,1,1,2,2,3,4). $
The first list retains endpoints in $q'$ and the second retains respectively three, two, two, one and one Bernstein coefficients by increasing amplitude degree. Do the recombination before taking the amplitude supremum.

#heading(level:2,numbering:none)[Arithmetic assumptions]
The finite computation of the radial coefficients uses binary64 intervals in #raw("radial_enclose.cpp"). Assume correctly rounded basic arithmetic and square root, nearest mode and gradual underflow, no extended evaluation, contraction or fast-math transformations, and ordinary binary64 storage with the byte order of unsigned 64-bit integers. The C++17 build uses #raw("-fno-fast-math -ffp-contract=off"), checks the mode, format and subnormals and keeps assertions enabled. These are necessary checks. Correct compiler and processor behaviour is an assumption.

For each endpoint operation widen to the adjacent representable value outside the result, or use $plus.minus 2^(-800)$ at zero. Increment the integer representation for increasing a positive value and decrement it for increasing a negative value. Check finiteness. Negation is exact. Products use all four endpoints. Invert only strictly positive intervals. For a square crossing zero take zero as the lower endpoint. For square root intersect the radicand with the nonnegative ray when its sign follows independently from the formula.

To bound $exp(x)$ at $-640<=x<=8$, widen even the initial scaling by $1/1024$. Use the Taylor polynomial through degree 20 with symmetric remainder $2^(-74)$ since $e^(5/8)(5/8)^21/21!<2^(-74)$. Square the resulting interval ten times. Below $-640$ use $[0,2^(-900)]$. Bound interval exponentials by monotonicity. No library exponential accuracy is assumed. The final grid is $10^(-10)$, with multiplication by the exactly representable $10^10$ widened before taking the ceiling.

#heading(level:2,numbering:none)[Integer assembly and an unbounded amplitude]
Use #raw("radial_parts.py") to regenerate all three width degrees. The stored integers are checked to dominate the recomputed ones. For the width power choose its floor in units $2^(-24)$ on negative signed entries and one unit over that floor on the others. Multiply, round up, sum the parts and replace negative ceilings by zero. Apply an upper bound on $(tau_0/tau)^(l/2)$ on the same grid, by integer square root. Its maximum is $25^2=625$. To multiply an integer $x$ by $s/2^24$ divide $x$ first by $2^24$ with nonnegative remainder. The quotient times $s$ is integral, and rounding up on the remainder gives the exact upward product. Check the absolute input bounds $2^54$, $s<=626 dot 2^24$ and the quotient product bound $2^61$ in #raw("radial_scale.py"). Add one unit after this step for Lemma 83 on the recombined polynomial. Additional positive allowances within the individual parts are harmless.

For each nonnegative coefficient list $c_l$ from the two mass and three derivative polynomials bound
$ sup_(u>=0) e^(-u^2) sum_(l=0)^4 c_l u^l . $
Every summand decreases beyond $3/2$. Divide $[0,3/2]$ into 48 equal cells. On each $[a,b]$ interpolate upper values for $e^(-u^2)$ linearly in $u^2$. The chord is an upper bound by convexity. Multiply this quadratic by the quartic and take the largest Bernstein coefficient of degree six in the linear cell variable. The coefficient of index $j$ for the monomial $u^l$ is
$ sum_(i=0)^l frac(binom(l,i) binom(6-l,j-i),binom(6,j)) a^(l-i)b^i $
by expanding $((1-t)a+t b)^l((1-t)+t)^(6-l)$, omitting invalid indices. These coefficients combine with their signs for each monomial times the chord, after upward rounding of exponential endpoints. Round each resulting control upwards to $2^(-48)$, then to $10^(-9)$. The 336 rows of five coefficients are checked to lie in $[0,2]$.

#heading(level:2,numbering:none)[Panel data and quantitative scope]
In the matrix multiplication of #raw("radial_table.py"), for each vector of five nonnegative integers take divisor $G=1+floor(max_l c_l/10^8)$ and divide upwards by $G$. With the integer control grid each dot product is at most $5 dot 10^8 dot 2 dot 10^9=10^18$. Divide by $10^9$ upwards before multiplying by $G$. The input magnitudes below $2^58$ allow averaging two linear controls with upward rounding. The final products fit since $(10^9+1)(1+2^58/10^8)<2^63$. The output gives uniform $J,K$ on each panel, in units $10^(-10)$ after undoing the indicated grids.

We spell out the data choices, since a test of the function at panel midpoints alone would not establish any of the needed integrals.

+ Use $beta=0.16$, $kappa=1.20$ and $abs(gamma)<=0.470,0.960,1.375$ for the three respective bands. Use the nine exact energy rates above. The 465 closed panels cover $[2^(-40),512]$. Start at $2^(-40)$, then from $2^(-19)$ to $2^9$ divide each octave starting at $2^i$ into 32 equal steps for $-8<=i<4$, eight otherwise for $-13<=i<7$, and two otherwise.
+ The initial table #raw("radial_0.txt") supplies endpoints in $2^(-40)$ units and the integers $phi',L',R'$ in $2^(-30)$ units for the width ratio and the two phase adjustments. Here use $L=L'/2^30$, $R=R'/2^30$ throughout. With right endpoint $b$ in real units the shared baseline numerator is $phi_0=min(64 dot 2^30,floor(2 dot 2^30/b),4phi')$.
+ The chosen $phi$ and lower $tau$ are checked over the whole panel. Require $p=x phi/2^30<=2$ and $tau<=t+c_0 e^(-alpha x)$ even at the right endpoint, using the angular parameters of the option. The stored lower $tau$ uses units $10^(-9)$. A smaller damping gives a valid upper bound for the original amplitude $m$ with the phases fixed. For Lemma 81 use the lower endpoint for $p$, after the indicated rescaling in the tilded price.

#heading(level:2,numbering:none)[Five sums of one-variable functions]
We now reduce the 306 terms to five tests. Index the terms by $j$ in increasing energy rate and within a rate in increasing cutoff slope. Fix one of the width choices and put
$ l(x)=(1,x-1,log x+0.577), quad L=sum_i l(x_i)=(d,T_f-d,d(log G+0.577)). $
Take any vectors $v_j,tilde(v)_j$ and define
$ H(x)=max_j (M_j(x)-v_j dot l(x)), quad R(L)=log sum_j exp(w_j+v_j dot L). $
Form $tilde(H),tilde(R)$ from the tilded prices and vectors, with the same external coefficients $w_j$. For one plane put $D(x)=-log p$, and let $U(x)$ be its upper cost in Lemma 76. Our five functions, numbered from zero, are
$ H, quad H+U, quad (1-a)(H+D)+a tilde(H) quad (a=0,0.2,0.3). $
In this ordering write $j(a)=2,3,4$ for the final three. Subtract $u_j dot l(x)$ from function $j$, for arbitrary further vectors $u_j$. Let $E_j(x)$ majorise the resulting residual pointwise.

#claim("Lemma 84 · Five sufficient inequalities")[On $2^(-40)<=x_i<=512$, if $sum_i E_j(x_i)<=t_j$ for $j=0,1,j(a)$, then with $P_j=u_j dot L+t_j$ the scores of Proposition 78 may use
$ b=R(L)+P_0-log(1-a), quad b_U=R(L)+P_1-log(1-a), $
$ b_D=(1-a)R(L)+a tilde(R)(L)+P_(j(a))+d c_a. $
Each expression is bounded over a rectangle in $(T_f,G)$ by the greatest of its four vertex values.]

*Proof.* Use $M_j(x)<=H(x)+v_j dot l(x)$, sum over the planes before exponentiating and sum the positive terms. This gives $B<=R(L)+sum_i H(x_i)$ and likewise for the tilded quantities. Apply Lemma 82 with the indicated residuals. Each right side is convex in $(T_f,log G)$ by convexity of the log of a sum of exponentials of affine functions. Take convex combinations of the four vertices in those variables. $square$

#heading(level:2,numbering:none)[A continuous upper envelope]
For each closed panel use the same $theta$ throughout each application of Lemma 76. Check the constraint at the right endpoint where $p$ is largest. For the first choice a candidate is the downward rounding to $10^(-7)$ of the minimum of one,
$ frac(P/p_max-1,H_0-1), quad
 (1+(1-r)s e^((z-s)x_0)/(r z H_0))^(-1), $
where $H_0=P/Q$, $x_0$ is the panel midpoint and the exponential may be rounded upwards. Here $P,Q,r,s,z$ are again the fixed constants in Lemma 76. For the second choice check $p_max(1+theta(sqrt(H_0)-1))^2<=P$ with an upper square root. Use an upper bound on $log(1/H_0)$ in the negative cost there. A midpoint comparison selects one *whole* valid inequality for the panel. In both cases the cost $U(x)$ has a constant term plus
$ ((1-theta)(s-1)+theta(z-1))x-log x. $

For $E_j$ divide each octave from $2^(-40)$ to $512$ into 32 equal steps. Every panel endpoint occurs in this mesh. On one mesh interval replace $log x$ by its secant, which is a lower bound with deficit at most $1/(8 dot 32^2)$ by the second derivative and the interval length. Thus for a subtracted vector term use a lower bound on the linear form in $l(x)$, subtracting that deficit times the negative part of the log coefficient. On the grid of $10^(-12)$ also allow one unit for the input $x$ and two for $log x$ in the adverse directions, checking the log enclosure width. The extra $-log x$ in $D,U$ needs no curvature charge.

After these replacements a maximum of affine functions costs at most the chord of the endpoint maxima. Positive combinations and subtraction of the corrected affine estimates preserve this upper bound. Take upward rounded ordinates and at a shared endpoint take the maximum over incident panels. Use constant extensions beyond the mesh only to define the functions in the moment calculation. This constructs the $E_j$ in Lemma 84. The integer vectors in #raw("width_covers.txt") and the two additional sets in #raw("width_shared.txt") have units $10^(-7)$. For a common envelope take the maximum ordinate over the three bands at every mesh point before interpolation. This majorises all three chords and permits a single exceptional set. Their method of selection enters no inequality. Appendix AM bounds the probability of violating the resulting tests.

#pagebreak()
#heading(numbering:none)[Appendix AM · Bounding the exceptional sets]
We now estimate the mass of inputs not covered by the arithmetic and analytic hypotheses. This is a calculation on the original odd lattice samples. In particular, an upper bound for a statistic under a continuous Gaussian does not suffice.

Write $H_17=H inter J$ as in Appendix AG. For one slot with the notation of Appendix AJ, put
$ W_c=G exp(-c(T_f/d-1)), quad 0<=c<=1, quad
 D(f)=sum_i (x_i-1-log x_i). $
Thus $W_0=G$ and $D(f)=-d log W_1$. Use superscript primes on $H',L'$ for the principal-ideal tests in Appendix AJ.

#claim("Proposition 85 · Regularity in both slots")[On $H_17$ impose the following conditions in each orientation.
+ Require $192<=T_f<300$, $min_i x_i>=2^(-40)$, $W_1<e^(-0.38)$.
+ Require $G>0.41$, $W_1>0.46$, $W_(1/2)>0.44$.
+ Require $omega(f R)<=26$, $s_64(f)<425$, no prime divisor above three, at most two above $q$ and no square of a prime ideal of norm at most $e^420$.

Under $cal(D)$ the union of failures costs at most $0.0006881854$. These conditions imply all the arithmetic and energy hypotheses at the start of Appendix AJ. Requiring also $H'<9$, $L'<32$ costs at most $2 dot 0.0000024547$ more.]

Indeed $G<e^(44/d-0.38)<0.813$ and $N(f R)<(512v)^d exp(44-0.38d)<2^3261$ under the upper bounds on $T_f,W_1$. In particular $log N(f R)<2261$. We prove the mass bounds below, together with additional estimates needed for changing the signed polynomial and testing the residuals of Lemma 84. We call a first polynomial satisfying the three bulleted requirements regular. Additional restrictions will always be stated.

#heading(level:2,numbering:none)[Fractional counts with a variable stopping point]
For a prime ideal write $P$ for its index and $b$ for the bit length of $P$. Use the upper sums $U_b$ of $1/P$ from Appendix T through bit length 335. For $336<=b<=665$, $j=b-1$, use
$ U_b=frac(j+4,j^2)+sum_(f in {2,4,8,...,256}) frac(512/f,(f-1)2^((f-1)floor(j/f))), $
summing over powers of two. The first term is the linear-prime estimate of Appendix T, whose argument has no upper cutoff. In degree $f>1$ we have $p^f>=2^j$ and the rational prime is odd. Thus $p>2^floor(j/f)$ and integration of $t^(-f)$ from that lower endpoint bounds the sum over all such primes by the corresponding term. No extension of the explicit sieve is required. Each higher-degree term on these new bins rounds upward to one unit of $2^(-96)$.

For a product of distinct odd prime ideals with bit sum $z<=665$ and index $A$, a stopping price for $cal(D)_1$ mass in the product is $M(z)/A$ with
$ M(z)=L(2pi^2 v dot 2^(-(z+1)/d)) . $
Here $L$ is the bound of Lemma 70. Indeed parity restricts to a coset of a lattice of determinant $2A$ by coprimality with $(1-X)$. Use Poisson at this actual determinant. The factor two cancels the parity cost. The dual is invariant under the signed shift. Use $2A<=2^(z+1)$ only in the decreasing trace bound.

For $r$ distinct prime ideal divisors of $f R$ on the norm cut of Proposition 85 use budget $J=3261+r$ on their bit sum. Starting with no factors, at a prefix of $k$ selected factors of sum $z$ let $l=r-k$. Always allow stopping at relative price $M(z)$, including when $l=0$. For $l>0$ the maximum possible bit length of the next factor on a witness is $m=J-z-14(l-1)$ since $U_b=0$ for $b<14$.

#heading(level:2,numbering:none)[Two recursions on distinct ideals]
Let $C(k,z)$ be the smallest of the stopping price and the following continuation prices. For $14<=h<=min(m,665-z)$, $l(h+1)>J-z$, allow
$ frac(sum_(b=14)^h (h+1-b) U_b C(k+1,z+b),l(h+1)-(J-z)). $
If $m<=665-z$ also allow $sum_(b=14)^m U_b C(k+1,z+b)/l$. This latter choice requires the *whole* possible range to fit. For a fixed witness of the $r$ factors, the positive-part weights on its remaining members sum to at least one after division, since their remaining bit sum is at most $J-z$. The equal weights also sum to one when allowed.

As in Appendix T, expand over distinct next primes. The sum of products of edge weights times the leaf membership indicators dominates one on any witness by induction from its possible extensions. Apply the bound $M(z)/A$ to each leaf. Only at this point may we drop history exclusions in bounding the reciprocal sums by $U_b$. It follows that $C(0,0)$ is an upper bound with no multiplicity charge for the number of witnesses.

To bound $s_64>=425$, take $lambda=0.69314<log 2$, $v_b=64-(b-1)lambda$ for $14<=b<=93$, zero otherwise. The sum of these weights over distinct factors dominates $s_64$. Descend only on positive weights. At a prefix the remaining target is $a=425-k(64+lambda)+z lambda$. Always allow stopping. For $a>0$ and $z+93<=665$ one may continue at price
$ a^(-1) sum_(b=14)^93 v_b U_b C(k+1,z+b) $
with $C$ now denoting this second recursion. The remaining weights sum to at least $a$ on a witness, proving the comparison by the same argument.

Round upwards on the $2^(-96)$ grid and use $0.69315>log 2$ in the negative terminal exponent. For $r=24,...,28$ the first ceilings, in units of $10^(-10)$, are $3528788,1799451,908362,453898,224553$. The second at 425 is $871073$. The lower multiplicity versions also give the $p_n$ used in Appendix AK.

#heading(level:2,numbering:none)[Squares and roots]
For prime index $P$ with bit length $b<=299$ the first-slot odd mass in the ideal square is at most
$ P^(-2)+2^(-360) 2^(33/32) P^(2/32)<P^(-2)+2^(-330) $
by Theorem 29 at the parity intersection of index $2P^2$. Sum the main terms using $sum_(b=14)^299 U_b 2^(1-b)$. The errors cost at most $2^(-31)$ since at most $2^299$ prime ideals occur.

For larger indices continue from $e^207<2^299$. For $j<=log P<j+1$ there are at most $e^(j+1)/2$ prime ideals. Indeed $P>1$ is one modulo 1,024, and at most 512 primes have any one norm. This pays the odd mass factor two when applying $C(2j)$ of Appendix AJ to the square. Therefore the remaining mass through $e^420$ is at most
$ sum_(j=207)^419 e^(j+1) C(2j)<e^(-94). $
The endpoint causes no issue since $e^420$ is not integral. The two primes over three have index $3^256$ between $2^400$ and $2^406$. Use Theorem 29 at the parity intersection for each. Together they cost at most $2^(-295)$. The combined square and characteristic-three bound per slot is $227833 dot 10^(-10)$.

On $H_17$ the originally invertible slot has no prime above $q$. For the other slot charge
$ binom(512,3)(q^(-3)+2^(-350)) $
using the three distinct linear factors, as in Appendix AF. This price occurs just once. A bound for a single slot throughout this calculation is multiplied by at most $m=1+2^(-355)$ for its free partner.

#heading(level:2,numbering:none)[Logarithmic statistics]
We will use both signs of a centred log statistic. This is needed even on the shortness cut, since an exceptionally flat spectrum can make the modulus large. The arithmetic comparison above and the lower mass comparisons below use the same notion of index. We will take no independence between energy and determinant.

#heading(level:2,numbering:none)[Polynomial majorants for half-lines]
The following construction, used also in the independent calculations leading to Appendix AF, lets us combine signs in a moment calculation while keeping a pointwise inequality on the full line.

#claim("Lemma 86 · Contact polynomial")[Fix a real threshold $t$ and distinct real contacts $r_1,...,r_m$ different from $t$. The polynomial of degree at most $2m$ with value one at $t$ and with value and derivative $(bold(1)_(r_i>t),0)$ at each $r_i$ majorises $bold(1)_([t,infinity))$ on the real line.]

*Proof.* Existence and uniqueness follow by dimension since a difference has $2m+1$ zeros counting multiplicities. With no lower contacts the polynomial is one. Otherwise the derivative has its $m$ prescribed roots and by Rolle's theorem a further root between successive lower contacts and between successive upper contacts including $t$ in that second list. This accounts for $2m-1$ distinct roots of the derivative of the nonconstant polynomial. They are all simple. The derivative is positive in the gap from the last lower contact to $t$ by the values and the absence of any root there. The alternating signs now make every contact a local minimum at its assigned value. The same signs give the required lower bounds on the two outer rays. $square$

The calculation uses rational contacts. For example, put $Q(X)=product_i (X-r_i)^2$, $Q_i(X)=(X-t) product_(j!=i) (X-r_j)^2$. The polynomial is
$ frac(Q(X),Q(t))+sum_(r_i>t) frac(Q_i(X),Q_i(r_i))
 (1-frac(Q_i'(r_i),Q_i(r_i))(X-r_i)). $
We check the interpolation identities directly. Contacts can be chosen near roots of $v(X)^top H^(-1)v(t)$ where $v(X)=(1,X,...,X^m)^top$ and $H$ is a trial Hankel matrix of moments. Missing or moving roots affects sharpness only. Each bound uses the computed polynomial and actual moment intervals, taking the upper endpoint on positive coefficients and the lower on negative ones. For a lower tail of a variable negate the variable and reverse and negate the odd moment intervals.

#heading(level:2,numbering:none)[A rate change retaining the centre]
For $0.85<=a<=1.18$ write
$ cal(M)_a(f)=2 bold(1)_"odd"(f) a^d G_a(f), quad y_i=a x_i. $
For $0<=c<=min(a,1)$ put $b=c/a$. The statistic and its observable form are
$ Z=1/16 sum_i (b(y_i-1)-log y_i-gamma_E)
 =16(-log(a W_c)+c-c/a-gamma_E). $
This follows on substituting $W_c$ and $d=256$. In the continuous calculation the $y_i$ are independent exponentials of mean one by orthonormal transformation and polar coordinates. In $cal(M)_a$ they need not be independent.

With $u=s/16$ the one-plane continuous generating function is
$ e^(-(b+gamma_E)u) Gamma(1-u)(1-b u)^(u-1) $
by the gamma integral. For $abs(s)<=4$ the logarithm of the full transform has zero linear coefficient and coefficients at $j>=2$ given by
$ c_j=frac(d,j dot 16^j) (zeta(j)+b^j-frac(j,j-1)b^(j-1)). $
Indeed integrate $x^(-u)(1-x/n)^n$ on $[0,n]$ by parts successively to obtain
$ Gamma(1-u)=lim_(n->infinity) n^(-u) product_(j=1)^n (1-u/j)^(-1), $
since the extra factor $n/(n+1-u)$ tends to one and dominated convergence holds by exponential decay. Expand the logarithms absolutely after summing the linear terms. The parentheses in $c_j$ lie between $zeta(j)-1/(j-1)$ and $zeta(j)$ by differentiation in $b$. Thus the coefficients are positive. The moments satisfy
$ m_0=1, quad m_1=0, quad m_j=sum_(k=2)^j k c_k frac((j-1)!,(j-k)!) m_(j-k) $
by differentiating the exponential series. Positivity controls the modulus on the circle of radius four. The full log at four is below 16 through use of the first 24 coefficients and the tail bound $2d/(3 dot 4^24)$ from $zeta(j)<2$. At $b=1$ the check through degree 36 gives the sharper upper bound eight.

#heading(level:2,numbering:none)[Enclosing the constants and truncating the logarithm]
For $j>=2$,
$ sum_(k=0)^m (-1)^k binom(m,k)/(k+1)^j
 =integral_0^1 frac((-log t)^(j-1),(j-1)!) (1-t)^m dif t in [0,1] . $
Weight by $2^(-m-1)$ and sum. This integrates against $1/(1+t)$, giving $(1-2^(1-j))zeta(j)$ by geometric expansion. After 216 terms the omitted amount is at most $2^(-216)$. Rounding the initial reciprocals down in units of $2^(-360)$ costs at most $216 dot 2^(-360)$ by summing the absolute binomial coefficients with their weights. Use outer moment grids of $2^(-184)$.

The harmonic sum $H_n$ gives at $n=1024$
$ 0.57721<H_n-log n-1/(2n)<=gamma_E
 <=H_n-log n-1/(2(n+1))<0.577217 . $
For the lower inequality sum the upper trapezoids for $1/x$ starting at $n$. For the upper one sum $log(1+1/j)-1/(j+1)>=1/(2(j+1)^2)$ by integrating $1/x-1/(j+1)$ on $[j,j+1]$, and compare with an integral. For $1<=z<=4$, the first 84 terms of twice the atanh series at $(z-1)/(z+1)$ rounded down on the outer grid give a lower log with error below $10^(-14)$ by the geometric tail with ratio at most $0.36$.

To use Poisson summation replace $-log y$ by
$ L(y)=integral_(1/R)^R (e^(-t y)-e^(-t)) frac(dif t,t), quad
 E_1(b)=integral_b^infinity e^(-t) frac(dif t,t) . $
The uncut identity follows by differentiation and the value at one. Thus
$ abs(L(y)+log y)<=(y+1)/R+E_1(R y)+E_1(R). $
Use $R=2^72$ for $a=b=1$ through degree 36, and $2^88$ for the general rate through degree 24. With $T_f<=513$ and all $x_i>=2^(-40)$ the change in $Z$ is less than $10^(-8)$ since $E_1(t)<=e^(-t)/t$.

#heading(level:2,numbering:none)[Two errors in each log moment]
Let $tilde(Z)$ denote the truncated statistic. In the continuous one-plane transform on $abs(s)=4$, interpolate in the exponent between the two log terms. For $y<=1$ use $0<=L(y)<=-log y$. For $y>=1$ use $-log y<=L(y)<=0$. The unscaled statistic inside the sum has absolute value at most $1+gamma_E-log y$ in the first range and $y+gamma_E$ in the second. Thus the modulus before the density is at most $2max(1,y^(-1/4))e^(y/4)$.

The one-plane difference after integrating against $e^(-y)$ is bounded by
$ delta=20/R+2 R^(-3/4). $
Indeed multiply the truncation error by $max(1,y^(-1/4)) e^(-3y/4)/2$ from differentiation along the interpolation. For the regular terms use $integral_0^1 y^(-1/4) dif y=4/3$ and $integral_0^infinity (1+y)e^(-0.65y) dif y<4$. Above one use $E_1(R y)<=1/R$. For the singular term use
$ integral_0^infinity y^(-1/4) E_1(R y) dif y=4/3 Gamma(3/4) R^(-3/4) $
by exchanging the integrals, with $Gamma(3/4)<4/3+e^(-1)$. Telescope the $d$ factors and apply Cauchy's formula. The moment error at $j>0$ is at most
$ d delta (exp(M/d)+delta)^(d-1) j!/4^j, $
using $M=8$ or 16 as above. The power is below 8,200 or $10^7$, respectively. There is no truncation error at degree zero.

#heading(level:2,numbering:none)[The dual comparison]
In expanding $tilde(Z)^j$ generate the energy factors by $exp(omega b sum_i y_i/16)$ with $abs(omega)=1$. Every other nonconstant term of $L(y_i)$ places a factor $e^(-t y_i)$ at a plane. Conditional on these integration variables the Gaussian has relative complex rates $b_i=1+sum t-b omega/16$, with the sum over factors at that plane.

#heading(level:2,numbering:none)[Paying for dependence in the sampled slots]
Theorem 29 and Poisson on the odd coset give the following error relative to the continuous calculation in *absolute* units:
$ 2^(-360) 2^(33/32) a^264 product_i abs(b_i)^(-1) (op("Re")(1/b_i))^(-33/32). $
Indeed the dual weights are $(2pi^2 v/a) op("Re")(1/b_i)$ and $2pi^2 v>324$. The volume factor two cancels. The disk of radius $1/16$ about a positive real centre at least one gives $cos^2(arg b_i)>=255/256$ by the tangent. Also $abs(b_i)<=(17/16) product (1+t)$ for the factors at plane $i$. Thus the displayed expression is bounded by
$ 2^(-357) a^264 product_"factors" (1+t)^(1/32), $
since $2^(33/32)(17/16)^8(256/255)^132<8$. This estimate is also valid with the energy variable zero, where the angular cost disappears.

For $R=2^72,2^88$ use respectively $C=3700,5100$ to bound
$ 16(1.58+integral_(1/R)^R (e^(-t)+(1+t)^(1/32)) frac(dif t,t)) . $
Split at one, using $log R<50,62$ respectively, $2^(1/32)<1.023$ and $R^(1/32)<4.76,6.73$ respectively. The leading 16 includes summing over $d$ positions and scaling by $1/16$. For $r$ energy factors use Cauchy's formula on the unit circle, costing $r!$. The remaining $j-r$ factors use the preceding positive bound. Consequently the sampling error through the specified degree, including zero, is at most
$ 2^(-357) a^264 sum_(r=0)^j binom(j,r)r! C^(j-r)<=2^(-356) a^264 C^j. $
All integration ranges are bounded, the complex rates have uniformly positive real parts and the absolute estimates justify the exchanges. Combining with the continuous truncation error yields moment intervals for the truncated statistic on the actual odd lattice measure.

#heading(level:2,numbering:none)[Two tails of the first determinant]
At rate one the mass with some $x_i<2^(-40)$ is bounded by
$ 3d ((1+2^40)^(-1)+2^(-356)). $
Use $3 exp(-2^40 x_i)$ and the real Poisson comparison with one rate $1+2^40$. Its product cost is $(1+2^40)^(1/32)$. Add this charge only when the small planes are not already excluded.

#claim("Lemma 87 · Extreme shapes")[In $cal(D)_1$ subject to $T_f<=513$ the mass of $min_i x_i<2^(-40)$ or $D(f)>=0.90d$ is at most $691 dot 10^(-10)$. With the second condition replaced by $D(f)<=0.38d$ the upper bound is $206744 dot 10^(-10)$.]

*Proof.* At $a=b=1$ take the upper tail of $tilde(Z)$ at $16(0.90-0.577217)-10^(-8)$ for the first assertion. For the other take the upper tail of $-tilde(Z)$ at $16(0.57721-0.38)-10^(-8)$. Apply Lemma 86 after enclosing the moments as above. The calculation in #raw("log_shape.py") uses contact counts from seven through eighteen, rounding proposed roots to multiples of $2^(-16)$, deleting duplicates and coincidences with the cutoff. For the negative sign reflect the input threshold and proposed contacts when forming the candidate list. The final choices, applied with the small-plane charge in #raw("shape_joint.py") and #raw("shape_region.py"), give the two displayed bounds. $square$

Also use either tail of $W_c$ at $h$ for an already regular first input. Require $1<1/(a h)<=4$ and put $l=log(1/(a h))+c-c/a$ using the lower log. For the event $W_c<=h$ use $16(l-0.577217)$ and for $W_c>=h$ use $16(0.57721-l-10^(-14))$ with the reflected variable. Round each down on the $10^(-8)$ grid and subtract one extra unit. These are valid truncated thresholds by the identity for $Z$. Use the general-rate moment comparison and Lemma 86. The resulting bound $p_a$ on $cal(M)_a$ mass can always be capped by $1+10^(-14)$ using the zeroth moment.

#heading(level:2,numbering:none)[Nonnegative tests on the selected sets]
For Lemma 69 we require six functions $P$ of $J_f=T_f/d$. Use one, the combined function
$ Q_0^+ + 2L_* (Q_2^+ +d_1 Q_1^+)
 +sum_(j=3)^6 c_j a_(ceil(j/2)) Q_j^+, $
and the four squares $(Q_j^+)^2$ for $3<=j<=6$. In this formula $a_j,c_j,d_1$ have their meanings from Appendix AI. Only the displayed combination of the first moments is needed in that lemma. The corresponding combination of the residual bounds is added separately.

Given a partner with squared norm at least $u$, the integral of $P$ under the normalised odd first slot on the regular tail and $S$ is at most
$ (1+2^(-300)) min_a
 {p_a frac(exp((a-1)d),a^d)
 sup_(192<=t<300, 2v t<=16822-u) P(t/d) exp((a-1)(t-d))}. $
For an empty set take zero. This follows by the exact change of density from $cal(M)_1$ to $cal(M)_a$ and the single-slot normalisation. The partner is fixed before applying the shortness restriction. Thus the supremum belongs inside the minimum and the choice of $a$ can depend on the partner bin.

Use squared-norm bins of width 16 from Appendix AI. Keep every first bin which can meet the stated inequalities, using its lower integer endpoint for the upper cut. Use Bernstein upper bounds for each positive part, squaring the upper values for the last four functions. Maximise the exponential at the upper endpoint if $a>=1$ and the lower otherwise. For each partner bin use its lower integer endpoint for $u$. Sum against the upper masses of all partner bins meeting the selected energy interval. Their sum capped at one also bounds $h_A$ in Lemma 69.

The calculation #raw("guide_selected.py") uses $a=0.910,0.925,...,1.105$, contact parameter eleven, and upward units of $10^(-24)$ for the three scalar factors. For $omega$-weighted integrals one can always multiply by $5/4$ and cap the mass by $0.1162$. For unweighted omissions return to the unnormalised measure by a factor at most $1+2^(-300)$. We next obtain more precise bounds for certain changes by retaining a weight on the partner.

#heading(level:2,numbering:none)[Retaining both real predicates]
For this calculation write $a=1+s$, $0<=s<=0.05$, $0.07<=beta<=0.10$ and $0<=lambda<=0.10$. Use $lambda=0$ except in the ordered estimate below. Put
$ kappa=512.1s+239.36beta-d lambda, quad
 B=sum_i 1/(x_i+y_i), quad y_i=abs(g(z_i))^2/V. $
For $S,O$ the positive majorant is $exp(kappa-s(T_f+T_g)-beta B)$ with $lambda=0$, since $S$ implies $T_f+T_g<=512.1$. For the ordered estimate keep $S$ and use
$ bold(1)_S exp(beta (b_*-B)+lambda(T_f-d))
 <=exp(kappa+(lambda-s) T_f-s T_g-beta B). $

In the first comparison restrict $f$ initially to $T_f<=513$, $min_i x_i>=2^(-40)$, $D(f)<=0.90d$. On $S$ the cost of the omitted part is at most $m$ times the first bound of Lemma 87, before introducing the majorant. In the ordered estimate require regular $f$ from the start. It satisfies $D(f)<-d log(0.46)<0.90d$.

#claim("Lemma 88 · Eliminating the partner")[In either comparison one may replace the sum over the odd partner in the majorant by the following positive measure on the first input with absolute integrated error below $10^(-14)$,
$ 2 bold(1)_"odd"(f) G_(a-lambda)(f) e^kappa product_i J(x_i), quad
 J(x)=integral_0^infinity e^(-a y-beta/(x+y)) dif y. $
The bound allows an additional indicator on the first input. For the first comparison the same allowance covers the excess $m-1$ on the omitted part.]

*Proof.* Use Appendix O with $k(t)=beta J_1(2sqrt(beta t))/sqrt(beta t)$,
$ e^(-beta/u)=1-integral_0^infinity k(t)e^(-t u) dif t,
 quad abs(k(t))<=K(t)=min(beta,0.6 beta^(1/4)t^(-3/4)). $
Here $J_1$ denotes the Bessel function. Each $x_i>0$ so the expansion at $u=x_i+y_i$ has finite absolute mass.

#heading(level:2,numbering:none)[A uniform estimate before using the contact polynomial]
For each assignment of Laplace times use Poisson on the odd partner. For plane rates $b_i=a$ or $a+t$ the prefactor $product b_i^(-1)$ and dual weights $2pi^2v/b_i$ give error at most $2^(-360)2^(33/32) product b_i^(1/32)$ by Theorem 29. Integration gives the product of $J$ for the zero frequency. For the others it suffices to bound
$ R(x)=a^(1/32)+integral_0^infinity K(t)e^(-x t)(a+t)^(1/32) dif t, $
using $product_i R(x_i)$ in place of $product b_i^(1/32)$. The same comparison for absolute mixtures justifies the exchanges.

We show $log R(x)<=0.37+0.29(x-1-log x)$. Increase $a,beta$ to $1.05,0.10$ in this bound only. Using each branch of $K$ separately and Jensen for the concave power under gamma laws of shapes one and $1/4$ at rate $x$, obtain $R(x)<=1.004+$ the lesser of
$ (0.1/x)(1.05+1/x)^(1/32), $
$ 0.6 dot 3.63 (0.1/x)^(1/4)(1.05+1/(4x))^(1/32)-1.506+0.74x. $
For the second line $Gamma(1/4)<3.63$ follows by integrating the degree-96 upper Taylor polynomial for $e^(-t)$ against $t^(-3/4)$ up to 16 and adding $e^(-16)$. Also subtract the excess over the other branch on $0<=u=0.1t<=0.4$. On this interval $0.6u^(-3/4)-1>=0$, with integral above 1.506 and first moment below 0.074 by integration of powers. Drop the factor $(a+t)^(1/32)>=1$ and use $e^(-10x u)>=1-10x u$ to get the displayed subtraction.

For $x<=2^(-17)$ the second line including the constant costs at most $1.18 x^(-9/32)$. It suffices that $1.18^800 (2^(-17))^7 e^(-64)<1$. For $x>=0.3$ the first line with the constant costs less than $e^0.37$.

#heading(level:2,numbering:none)[The tilted mass on one slot]
In between, from each left endpoint $z$ add $z/64$ rounded up on the $2^(-42)$ grid, clipped at $0.3$, to obtain the right endpoint $t$. With $U(z)$ the upper bound just given, #raw("shape_joint.py") checks $U(z)^100 t^29 exp(-8-29t)<1$. This suffices since the integral defining $R$ decreases and $x-1-log x$ decreases up to one. Hence $product R(x_i)<=exp(0.631d)$ on the retained set.

In the first comparison $kappa-s T_f<=0.05 dot 512.1+0.10 dot 239.36$. In the ordered case use $T_f in [192,300)$ to bound $kappa+(lambda-s)T_f$ by
$ 0.05(512.1-192)+0.10 dot 239.36+0.10(300-d), $
which is smaller. With first mass at most $m$ the integrated error is below
$ 8 dot 2^(-360) exp(0.631d+0.05 dot 512.1+0.10 dot 239.36)<10^(-14), $
including the free partner excess. This proves Lemma 88. $square$

Apply Lemma 86 to a truncated version of
$ Z=1/16 sum_i (c(x_i-1)-log x_i-0.55). $
For $W_c<=h$ round $16(log(1/h)-0.55)$ down to $10^(-8)$ as above and subtract a further unit, using $R=2^72$ for the log cutoff. Apply the polynomial *after* bounding the preceding error with the original indicator. The measure of Lemma 88 is positive, so we can now drop the first-input restrictions in the polynomial integral. Treat $0<=c<=1$ when $lambda=0$ and $c=0.45$ in the ordered bound.

To compare moments on this measure use
$ J(x)=1/a-integral_0^infinity e^(-t x) k(t)/(a+t) dif t . $
Its absolute mixture cost with weight $(a+t)^(1/32)$ is bounded by
$ H=frac(a^(1/32),a)+1.61 beta (a+4)^(1/32)
 +0.6 beta^(1/4)(1+a/4)^(1/32) frac(32,23)4^(-23/32). $

#heading(level:2,numbering:none)[The joint transform]
For the bound on $H$ split at four and use $log((a+4)/a)<1.61$, then integrate the power $t^(-7/4+1/32)$. For a moment of degree $j<=20$ the absolute error of replacing the truncated moment by its continuous counterpart is at most
$ 2^(-355) e^kappa H^d 3700^j $
when $lambda=0$. Use $2^(-354)$ for the ordered calculation. Indeed the complex rates in the proof of Lemma 87 are now
$ a-lambda+t+sum t_i-c omega/16, $
where $t$ comes from $J$ and the $t_i$ from the logarithms. The real centre before inserting the generating variable is at least 0.90 and the relative radius at most $1/16$ in both cases. For the modulus bound use $(17/16)(a+t) product(1+t_i)$. The angular factor and derivative estimate of Lemma 87 apply unchanged, since $c+0.55<=1.58$. The marker integral is finite by $H$, even with the unbounded range of $t$. The zero frequency is absolutely integrable by positivity of the real rates and finite absolute mass of the mixture.

For the continuous, uncut one-plane integral, substitute $x+y=e^t$, $v'=x/(x+y)$ with Jacobian $e^(2t)$. With generating variable $z$ the integral is
$ integral_RR exp(2t+kappa/d-a e^t-beta e^(-t)-(t+c+0.55)z/16)
 sum_(l>=0) frac((e^t (lambda+c z/16))^l,l! (1+l-z/16)) dif t . $
Indeed expand the exponential in $v'$ and integrate $(v')^(l-z/16)$ on $[0,1]$. For $abs(z)=4$ and $abs(op("Im")t)<=1$ the absolute integrand including the sum of moduli is bounded at $w=op("Re")t$ by
$ 8 exp(2w+abs(w)/4-e^w/4-0.035 e^(-w)). $
Use $abs(lambda+c z/16)<=1/4$, $cos 1>1/2$, the integral $4/3$ of $(v')^(-1/4)$ and $e^(kappa/d)<1.22$. This also proves absolute convergence. The strip integral is below 1,100 by splitting at zero and using $r^(5/4)<=r^2$ above $r=e^w=1$.

#heading(level:2,numbering:none)[Finite evaluation of the joint transform]
Shift the contours by one as in Lemma 82. The Poisson error at mesh $1/16$ is at most $2200/(exp(32pi)-1)$. For $t<-8$ use $0.035e^8>100$ and the geometric sum on $e^(7t/4)$. For real $t>=6$ use $8 exp(2.25t-0.75e^t)<=8 exp(-0.70e^t)$. Successive exponents decrease by at least $280/16$. Thus the list $-8<=t<6$ has error at most $10^(-38)$ including both tails.

When $lambda=0$ only $l<=20$ affects the coefficients through degree 20. In the ordered case take $l<136$. On the circle, $abs(lambda+c z/16)<=0.225$. For the remaining terms double the argument of the series, extracting $2^(-136)$. On the real grid the resulting modulus is bounded by
$ 2^(-136) dot 8 exp(2t+abs(t)/4-0.55e^t). $
The exponential is at most one for $t<=0$ and at most $4^3$ otherwise by maximising $r^(9/4)e^(-0.55r)$. With total length 14 this costs below $10^(-36)$. Use $2 dot 10^(-36)$ including the original quadrature error.

To pass from the continuous log to the truncated one in a single block add
$ 30/R+6 R^(-3/4) quad "or" quad 50/R+10 R^(-3/4) $
respectively for the ordinary or ordered transform, only in positive degrees. More precisely every error on the generating circle is divided by $4^j$ for coefficient $j$ by Cauchy's formula. For the log error use the interpolation preceding Lemma 87 with centre 0.55 and $x$ in place of $y$. On $x<=1$ the same estimates apply. On $x>1$ again bound the unscaled absolute statistic by $x+0.55$ using $log x<=x$. Include $e^(kappa/d) J(x)<=1.22$ and use decay at least $e^(-0.65x)$ after including the observable. The integrals in that proof give both stated allowances.

#heading(level:2,numbering:none)[Applying the two tilted estimates]
Use the interval operations of Appendix N at scale $2^208$. Form the numerator of term $l$ in the series by successive multiplication by $e^t(lambda+c z/16)/l$ starting with one. For quotient $Q_l$ and numerator $R_l$, use
$ (1+l)[z^j]Q_l=[z^j]R_l+[z^(j-1)]Q_l/16, $
with the negative degree zero. After the one-plane allowances square eight times, retaining degrees through 20. Multiply by $j!$ and add the discrete error on each moment. Use the signed sum in Lemma 86.

For the first comparison use the best of $(a,beta)=(1,0.07),(1.025,0.08),(1.04,0.08),(1.05,0.10)$ at each threshold and contact counts from 4 to 10. Including the initial exclusion and the allowance in Lemma 88, #raw("shape_joint.py") gives
#tab((30%,30%,40%),
 [$c$],[$h$],[$10^10 cal(D)(S,O,W_c<=h)$ at most],
 [0],[0.41],[302547],
 [1],[0.46],[892249],
 [0.5],[0.44],[269020])

For the first assertion of Proposition 85 add these three bounds in each orientation. For the energy condition use $0.000015765$ per slot on table support and $S$ by Appendix AF. At $T_f>=300$ this already uses the upper cut on partner energy. For the upper $W_1$ and small-plane conditions use Lemma 87. Add the two divisor bounds at 27 and 425, the square and characteristic-three price, and the charge for three roots above $q$ just once. Thus with $C$ the sum of the three table entries in probability units, $q_3$ the last charge, and $p_1,...,p_4$ the unrounded upper prices for the reflection including small planes, the two divisor bounds and the squares including three,
$ 2 C + m(q_3+2(0.000015765+sum_(i=1)^4 p_i))<=0.0006881854 $
by #raw("shape_region.py"). This formula uses the rational costs before rounding the individual displayed prices. It charges no first-input exception to a signed character sum.

#heading(level:2,numbering:none)[An ordered estimate under the reciprocal weight]
For the changes $0 arrow 3$ and $3 arrow 4$ in Lemma 69 we need a bound under $omega$ after the restriction $O$ has been removed. The preceding table with an intersection with $O$ cannot be used directly. With $y=b_*-B$, Lemma 62 gives
$ omega<=bold(1)_S(H_beta e^(beta y)+0.00005),
 quad H_(0.07)=1.25, quad H_(0.08)=1.175. $
Indeed $w<=bold(1)_S min(1.25,1.103 e^(0.16y))$. For $beta=0.07$ split at zero and for $0.08$ take the geometric mean.

On the regular tail $W_(0.45)<=h$ use the ordered estimate of Lemma 88 with
$ (s,beta) in {(0,0.07),(0.02,0.08)}, quad lambda in {0,0.03,0.06,0.09}. $
The moment comparison with $c=0.45$, before multiplication by $H_beta$, prices
$ integral bold(1)_S bold(1)_"regular tail" e^(beta y+lambda(T_f-d)) dif cal(D) . $
Use the contact counts 8, 9 and 10, include the $10^(-14)$ partner error, multiply by $(1+2^(-300))H_beta$ for the normalised odd pair and round up to units of $10^(-14)$. The table #raw("shape_ordered.txt") covers $h=0.445,0.450,...,0.525$.

For each of the six nonnegative functions $P$ multiply by the upper bin bound for
$ sup_(192<=t<300) P(t/d) e^(-lambda(t-d)). $
Take the minimum of these products over the eight choices separately for each function. Add $0.00005$ times the unweighted bound on the same tail with $T_g>=192$, since only this partner range will be used. Also allow the earlier estimate using $5/4$ alone. This proves the comparison of #raw("guide_ordered.py"). For a union with additional strips, add the bounds on nonnegative functions before applying Lemma 69, taking $h_A=1$ when needed. No signed difference has been replaced by one on a larger event.

#heading(level:2,numbering:none)[Moments for a piecewise linear radial statistic]
It remains to justify two different kinds of exclusions. The pivot bounds involve a truncated logarithm of a small spectral value. The five price bounds of Lemma 84 involve continuous piecewise linear functions. We give a common calculation for both.

For one slot use Lemma 88 at $lambda=0$, putting
$ W(x)=e^(-a x) J(x)=integral_x^infinity e^(-a t-beta/t) dif t. $
For the plain odd slot instead set $a=1$, $beta=kappa=0$, $W(x)=e^(-x)$, with no partner replacement. Let $h$ be continuous, piecewise linear in $x$ with finitely many pieces, constant near zero and infinity. Write $l=log x$, $partial=d/d l$. For $j>0$ let
$ M_j=39 integral_RR e^(-l/32) abs(dif partial(W h^j)(e^l)). $
The second derivative in this formula is a measure, including jumps of the first derivative. Use $M_0=H$ of the joint transform or one in the plain case.

#claim("Lemma 89 · Radial transfer")[Let $I_j$ integrate $(sum_i h(x_i))^j$ on the stated odd measure including the common $exp(kappa)$, and put
$ I_j^c=e^kappa j! [z^j](integral_0^infinity W(x)e^(z h(x)) dif x)^d. $
Then
$ abs(I_j-I_j^c)<=2^(-358) e^kappa j! [z^j](sum_(i=0)^j M_i z^i/i!)^d . $]

*Proof.* At a dual point $lambda$ the single-plane transform of $F(x)=W(x) h(x)^j$ in the coordinates $zeta=f(z_i)/sqrt(V)$, $x=abs(zeta)^2$, is
$ hat(F)(u)=integral_0^infinity F(x) J_0(2sqrt(u x)) dif x, quad
 u=2pi^2 v abs(lambda(z_i))^2/d. $
Indeed use the angular integral of the complex exponential with squared frequency $8pi^2 v abs(lambda(z_i))^2/d$ and plane measure $dif^2 zeta/pi$. Its series gives the order-zero Bessel function $J_0$.

#heading(level:2,numbering:none)[A positive majorant off the zero frequency]
The series gives $partial^2 J_0(2sqrt(u x))=-u x J_0(2sqrt(u x))$. For $u>0$, integrating twice by parts gives
$ hat(F)(u)=-u^(-1) integral_RR J_0(2sqrt(u e^l)) dif partial F(e^l). $
The derivative of the Bessel factor in $l$ is $O(e^l)$ at the left end and $partial F$ also vanishes there. The terminal terms vanish by the exponential decay of $F$ and its derivative. The angular formula bounds the derivative of $J_0$ in its own argument by one.

We have $abs(J_0(2sqrt(z)))<=(1+z)^(-1/4)$ for $z>=0$. Up to one the alternating series gives bounds $1-z$ and $1-z+z^2/4<=1-z/4$ and we use the tangent at zero. For $r>=1$, $y(r)=sqrt(r) J_0(r)$ satisfies
$ y''+(1+1/(4r^2)) y=0 $
by the same series. Hence $(y')^2+(1+1/(4r^2))y^2$ is nonincreasing. At one, $0<J_0(1)<=49/64$ and $-1/2<=J_0'(1)<=0$ by the alternating series, so the energy is at most $1/4+(5/4)(49/64)^2<1$. For $z>=1$ use $r=2sqrt(z)$ and $r^2>=1+z$.

Consequently $abs(hat(F)(u))$ for $j>0$ is bounded by a positive mixture of $exp(-w u)$ with $w=t+x R$, integrated over $dif t$ on $t>0$, $R$ a gamma variable of shape $1/4$ and rate one, and the absolute derivative measure above. In fact $1/u$ supplies the integral in $t$ and $(1+u x)^(-1/4)$ the gamma average. Its cost under the weight $w^(-33/32)$ at each $x$ is
$ 32 x^(-1/32) frac(Gamma(7/32),Gamma(1/4))
 <=32 x^(-1/32) dot 8/7 dot 4^(1/32)<39 x^(-1/32). $
Use gamma recursion and Jensen on the $1/32$ power of the reciprocal of a gamma variable of shape $5/4$, whose reciprocal has mean four.

#heading(level:2,numbering:none)[Applying Poisson without smooth knots]
For an unoccupied plane use the mixture for $J$ with the Gaussian $e^(-a x)$, or a single Gaussian in the plain case. Its transform has the reciprocal rate as prefactor and as multiplier of $u$ in the exponent, giving exactly the marker bound $M_0$. At a nonzero dual point of the parity ideal, each plane has $u>0$. Indeed the dual vector is rational in the coefficient basis. A nonzero rational polynomial of degree below 512 cannot vanish at a root of $X^512+1$.

Expand the moment with one degree $j_i$ per plane. Use Theorem 29 on the index-two parity ideal at weights $2pi^2 v w_i$. The total absolute nonconstant transform for this monomial is at most
$ 2^(-360) 2^(33/32) product_i M_(j_i) $
before the common exponential. Tonelli applies to the nonnegative majorant away from zero. At the origin use the actual continuous integral. The spatial periodisation converges absolutely and locally uniformly by Gaussian decay, also at the knots. Its Fourier coefficients are therefore the calculated transforms with the usual volume factor, cancelled by the multiplier two for odd parity. Absolute summability and uniqueness identify this series everywhere. Summing by the multinomial theorem proves Lemma 89. $square$

#heading(level:2,numbering:none)[A bound for the derivative measure]
Use the mesh of Lemma 84 with $L=2^(-40)$ and $R=512$. On an interval $[x,u]$, $u=x+b$, put $m=max(abs(h(x)),abs(h(u)))$, $c=h(u)-h(x)$, $p=c/b$, and let $p_0$ be the previous slope, initially zero. Set
$ T=x^(-1/32) e^(-x), quad B_0=b(2+2u), quad
 B_1=(1+2u)abs(c)+x abs(p-p_0), quad B_2=abs(c) u abs(p). $
Add $u abs(p)$ to $B_1$ on the last interval. The contribution to $M_j/j!$ is at most
$ [z^j] 39 T (B_0+B_1 z+B_2 z^2) e^(z m) . $
To see this, use $W(t)<=e^(-t)$, $abs(partial W)<=t e^(-t)$ and $abs(partial^2 W)<=t(2+2t)e^(-t)$ from $(beta/t) e^(-beta/t)<=1/e$.

#heading(level:2,numbering:none)[A one-dimensional interval calculation]
On the open interval $partial h=partial^2 h=t p$. Apply the product rule to $W exp(z h)$ coefficientwise, integrate against $dif t/t$ and include the jump of the first derivative at each vertex once. These terms give $B_0$, the continuous and jump parts of $B_1$ and the square term $B_2$. The constant extensions cost at most the corresponding coefficients of
$ 39 (4 L^(31/32) exp(z abs(h(L)))+(4+2R)e^(-R) exp(z abs(h(R)))) $
by the same bounds. In degrees below two omit the inapplicable terms.

For the continuous integral we need $integral_x^u ((t-x)/b)^j W(t) dif t$. Starting with $W(u)$ from the previous step moving left, put
$ T_j=integral_0^1 q^j exp(-a(x+b q)-beta/(x+b q)) dif q. $
Then the required integral is $b(W(u)+b T_(j+1))/(j+1)$ and $W(x)=W(u)+b T_0$, by changing integration order. The exponential in $T_j$ has modulus at most one on $abs(q)=16$ since $32b<=x$. Use the first 47 Taylor coefficients computed by differentiating the exponential and a tail of $1/(15 dot 16^46)$ by Cauchy's estimate. For $beta/u>160$ use the real bound $e^(-160)$ instead, since $512e^(-160)<2^(-208)$. The value at $R$ and the right tail integral of $W$ are also below $2^(-208)$. On the left the integral lies in $L[W(L),W(L)+L]$.

On a cell use the polynomial $(h(x)+c q)^j/j!$ against the enclosed moments. The routine #raw("radial_score.py") multiplies by $h(x)+c q$ and divides by the new degree. In #raw("radial_fast.py") the same operation uses signed binomial coefficients on integer ordinates with a common denominator. For the derivative estimate the factors before division by $j!$ are $m^j,j m^(j-1),j(j-1)m^(j-2)$ for $B_0,B_1,B_2$ respectively. Raise each series to power 256 by eight squarings on the outward grid and multiply by $j!$ exactly once in Lemma 89.

#heading(level:2,numbering:none)[The principal-ideal exclusions]
We complete Proposition 85. Put $r=1/64$, $D=sum_i log^+(r/x_i)$. The second part of $L'$ is a function of $H'$ alone, namely
$ F(H')=512 log coth(d dot 0.16/(2H')). $
It extends by zero at the origin and is convex on $[0,9]$. As in Lemma 80 the sign of its second derivative on the interior is the sign of $q' coth(q')-2$ with $q'=d dot 0.16/H'>2$. At $H'=5,6,7,8,9$ use heights bounded upwards by the ceiling to $10^(-8)$ of $1024p/(1-p^2)$ with $p=e^(-q')$, by the series of $op("atanh")$. Use the checked upper exponential for $p$.

If $L'>=32$ and $H'<9$, then $D+b H'>=32-a$ for some chord $a+b H'$ of those heights with zero added. Test the five inequalities without a further restriction on $H'$ and separately test $H'>=9$. The mesh of Lemma 84 contains $r$. On either side the functions $log^+(r/x)$ and $1/max(x,r)$ are convex, so their secants dominate. Use the average $H'$ with denominator $d$. A convenient shift and divisor per plane for testing its sum are $4.5,160$. For the chord tests use $0.016+4.5 b/d,16$ and apply the corresponding shifts to the thresholds.

Apply Lemmas 86, 88 and 89 at $(a_"rate",beta)=(1.025,0.08)$ with at most ten contacts. Pay the initial exclusion of Lemma 87 and the partner error only once by splitting the set before the union of the six tests. The chord estimates are needed only for $x_i>=2^(-40)$, and $S$ gives $x_i<=T_f<512$ since the odd partner has squared norm at least one and $16821<2v dot 512$. In #raw("shift_pivot.py") the respective one-slot ceilings with both real tests, replacing 32 by $22,24,...,32$, in units of $10^(-10)$ are

#align(center)[7146657, 2502110, 814055, 243703, 73778, 24547.]

The last gives $0.0000024547$ per orientation as asserted. $square$

#heading(level:2,numbering:none)[Ninety tests with a single set of exceptions]
There are eighteen width options in all, distributed among the seven angular choices in Appendix AH. We impose five shared tests per option. Their indices and use in the summation are specified in Appendix AN. For each option keep the same width and marking choices across all three frequency bands. The affine vectors of Lemma 84 can vary with the band. Use the shared maximum of residual ordinates constructed there to define five common functions $E_j$. Denote each corresponding sum over the $d$ planes by $D_j(f)$, suppressing the option index.

For each sum take the stored integers $mu,sigma$ with $sigma>0$. They specify its origin and scale in units of $10^(-12)$ and require no assumption about a mean or variance. Use the threshold
$ t_j=10^(-12)(d mu+ceil(sigma h)), quad
 h=cases(7 & j=0, 5.5 & j=1,2,3,4). $
Require $D_j(f)<=t_j$ simultaneously for every option.

#claim("Proposition 90 · Shared exclusions")[The intersection of $S,O$, regularity of the specified first input and failure of at least one of the ninety requirements has $cal(D)$ mass at most $182688930 dot 10^(-12)$ per orientation.]

*Proof.* For a single sum form the piecewise linear function with ordinates $(10^12 E_j(x)-mu)/sigma$. A failure implies that its sum exceeds $h$. Apply Lemma 88 at $a=1.025,beta=0.08$, then Lemma 86 with the moment estimates of Lemma 89 through degree 20. Only the first input is regular, which suffices to apply the partner bound. Include $10^(-14)$ for that bound on each test. In #raw("width_shared.py") use the data of #raw("width_covers.txt") for the terminal band, recomputed by #raw("width_prices.py"), and check the two other sets of vectors before taking maxima on the mesh. Round the resulting individual mass bounds up to multiples of $10^(-12)$ and add. The row with threshold indices 700 and 550 gives the stated integer. $square$

In particular there is no additional factor three on this exclusion. The same first input can now use each of the three sets of bounds. Each band still has its own nonzero-frequency contribution.

#heading(level:2,numbering:none)[A mean bound for the diagonal]
We need one more number per option and diagonal column $j=2,3,4$. In Lemma 84 replacing the actual sum $D_j(f)$ by $t_j$ permits us to keep the following factor in the integral of the diagonal cost,
$ r_i(f)=bold(1)_(D_j(f)<=t_j) exp(D_j(f)-t_j), $
where $i$ denotes an option together with its column. On the allowed set the indicator is one. Use the same continuous extensions of the scores on all other inputs. Put $h_l=l/4$, $z_l=10^(-12)ceil(sigma h_l)$ for $0<=l<=22$. Let $p_l$ bound the *plain* first mass of
$ D_j(f)-10^(-12)d mu>=10^(-12)sigma h_l . $

#claim("Lemma 91 · Clipped exponential")[On the full unnormalised odd first measure,
$ integral r_i(f) dif cal(D)_1(f)<=
 e^(-z_22) (m+sum_(l=0)^21 p_l(e^(z_(l+1))-e^(z_l))) =: b_i' . $]

*Proof.* Write $x=D_j(f)-10^(-12)d mu$. For $x<=0$ the term $m$ suffices after integration. For $0<x<=z_22$ telescope to the first rounded upper endpoint reaching $x$. Each included increment has previous rounded endpoint below $x$ and thus the unrounded test at its lower index holds. On $x>z_22$ the clipped value vanishes. This proves the claim. $square$

Apply Lemmas 86 and 89 on the plain slot with six, eight or ten candidate contacts. Take the minimum of the upper prices rounded up on the $10^(-14)$ grid, the original mass and any earlier bounds on these nested tails. In each positive increment take an upper exponential minus the reciprocal of an upper exponential for the negative of the previous endpoint. The resulting logs are rounded upwards to millionths by #raw("width_diagonal.py") in the common calculation. No claim about the mean within a selected energy or determinant cell has been made. In Appendix AN we sum these bounds over a short list of options after normalising each by its own upper mean.

#pagebreak()
#heading(numbering:none)[Appendix AN · Putting the range estimate together]
We complete the estimate for $A=H_17 inter cal(R)$ from Appendix AG. Costs in this appendix refer to $cal(D)$ unless specified. All choices below affect the proof only. In particular, neither the sampling law nor any decision of the range test depends on the choice of polynomial below.

#heading(level:2,numbering:none)[Which polynomial to use]
In each orientation $(f,g)$ put $U'=1000 W_(0.45)$ and $V'=1000G$. Use eight consecutive partner bands in $T_g$ whose lower limits are given below, excluding the right endpoint of each. End the last one at 321.

#tab((24%,19%,19%,19%,19%),[$T_g$ from],[$a$],[$b$],[$c$],[$d_0$],
 [198],[500],[530],[606],[688],
 [205],[490],[520],[630],[708],
 [212],[480],[510],[650],[726],
 [220],[475],[500],[675],[750],
 [230],[470],[495],[701],[782],
 [240],[470],[495],[725],[814],
 [248],[470],[495],[745],[814],
 [256],[470],[495],[745],[814])

Require all the conditions of Propositions 85 and 90, including those on $H',L'$, in both orientations. Also require $T_f,T_g>=198$ and $V'<d_0$ in both orientations. The upper partner endpoint is redundant since $T_f+T_g<512.1$ on $S$.

For this orientation use polynomial 4 on $U'<=a$, polynomial 3 on $a<U'<=b$, and on $U'>b$ use polynomial 5 if $V'>=c$ and polynomial 0 otherwise. Divide 0 into two groups at $V'=650$ and 5 at $V'=666$, assigning equality to the upper part. Thus there are six groups. Use this same rule for all frequencies and signed rows of the orientation.

#heading(level:2,numbering:none)[Exclusions and a positive extension]
Propositions 85 and 90 give the first two costs below.
$ 0.0006881854+2 dot 0.0000024547, quad 2 dot 0.000182688930. $
For the low energies sum the odd histogram of Appendix AM through the last bin meeting $T_f<198$. For each $d_0<813$ apply the nonnegative test of Appendix AM with $P=1$, upper tail $W_0>=d_0/1000$, $S$ and the indicated partner interval. For greater $d_0$ the failure is empty by Proposition 85. Charge each of these two calculations twice and convert to $cal(D)$ with multiplier $1+2^(-300)$. The bounds are $0.000094280$ and $0.000056739$. Consequently the total excluded mass on $H_17$ is below $0.001209492$.

At each remaining pair there are $2 dot 512 dot 2$ signed positions. Apply the upper square of Lemma 61 and the weight $w$ of Lemma 62 to each. Their sum dominates the range failure indicator, including at all rounding ties. In the sum for one orientation retain the first input restrictions, including first table support, the partner band and group rules, $T_g>=198$ and $S$. Coprimality ensures that the second input is a unit modulo the first. Drop the other restrictions, including partner table support and the conditions with reversed slots. Both inputs still have odd parity.

Extend the *whole nonnegative expression* using one common random inverse value at each local nonunit as in Appendix AH. We can now drop the unit condition, then take Fourier coefficients. There is no unit indicator in a resulting signed integral.

For fixed $f$ and group the retained partner energies form one interval, possibly empty. Indeed $a,b$ never increase and $c,d_0$ never decrease. Each required comparison thus selects a prefix or a suffix. The further cut from $S$ is a prefix. Take this intersection on the odd squared norm lattice. For a nonempty interval let $ell$ be the beginning of its first occupied band, determined with $f$ fixed, before summing over the partner. This is the lower bound on energy used in the interval transform.

#heading(level:2,numbering:none)[One torus average for each group]
For the constant term integrate on the torus before expanding the transverse factor. The result is nonnegative at every fixed pair. At all omitted pairs in the orientation insert the torus average with polynomial 0 and the common weight. This can only increase the integral. Use polynomial 0 throughout as the baseline, then add differences on the selected subsets. Wherever 4 is selected pass through 3. The signed exchange of slots preserves the measure and the rule.

The three differences have the following costs under $cal(G)$, already summed over all 2,048 signed positions.
#tab((21%,55%,24%),[Change],[Tests used for positive bounds],[Upper cost],
 [$0 arrow 3$],[$U'<=495$, extra strips at $b>495$],[$0.000865556$],
 [$3 arrow 4$],[$U'<=470$, extra strips at $a>470$],[$0.000451279$],
 [$0 arrow 5$],[$V'>=c$ in each band],[$0.000201581$])

For the first line, including the set assigned 4, use the ordered estimate at $h=0.495$ in Appendix AM. In each band with $b>495$ add the estimate for the whole tail $U'<=b$ on that band, with the moment bound at $c=0.45$ in $W_c$. Overlap is allowed in pricing the six *nonnegative* functions. Use the same procedure for the second line with $a$ and $h=0.470$. For the third line take the upper tail of $W_0$. Apply Lemma 69 once per line after aggregating the tests, so that the residual term is also charged once per line. This justifies the numbers from #raw("guide_ordered.py") and #raw("guide_selected.py") used in #raw("width_total.py").

By Proposition 66 add $(4/5) dot 0.021203742$ to the sum of these costs, and multiply the resulting bound by $1+2^(-300)$. Even with the separate upward roundings the zero frequency costs less than $0.018481410$ under $cal(D)$.

#heading(level:2,numbering:none)[A finite cover for the first input]
Partition $[410,813) times [192,300)$ in the coordinates $(V',T_f)$ into unit cells closed on the left. Write $[g,h] times [t,u]$ for a cell's closure. For the initial list discard cells satisfying at least one of
$ d(log(g/1000)+0.38)>=u-d, $
$ d log(h/460)<=t-d, quad 2d log(h/440)<=t-d. $
Test the first with a lower log and the last two with upper logs. This leaves 22,770 cells. Pair the remaining cells with the eight possible $ell$ values. Require $u>198$, $t+ell<=512$, $g<d_0$ and test the inequalities defining a group in this band as follows.

+ For $U'<=z$ require $20d log(g/z)<=9(u-d)$ with a lower log. For $U'>z$ require $20d log(h/z)>=9(t-d)$ with an upper log.
+ For $V'<z$ require $g<z$. For $V'>=z$ require $h>=z$. This applies to the extra group splits too.

#claim("Lemma 92 · Coverage")[For each retained first input in a group with nonempty interval, its cell and first occupied band appear in this group's list.]

*Proof.* By Proposition 85 the point lies in the half-open grid. Each initial discard would force respectively $W_1>=e^(-0.38)$, $W_1<=0.46$ or $W_(1/2)<=0.44$ throughout the cell. Take an actual partner energy in the first occupied band. The integer $t+ell$ is below $512.1$. All the remaining tests are necessary by monotonicity in each of the two coordinates. This proves the claim. $square$

In particular, the list is allowed to contain many possible bands for one cell. In applying Proposition 78 partition the first inputs according to their *actual* cell and first occupied band, with a single choice of parameters for the entire partner interval of each such input. Additional candidates can weaken a uniform bound. They do not repeat an input in the integral.

#heading(level:2,numbering:none)[Disjoint classes with a common angular choice]
Fix one group and one of the three bands of Lemma 62. Index the seven angular triples of Appendix AH by $p=0,...,6$ in their stated order. The corresponding consecutive lists of width options in #raw("width_shared.txt") have lengths $3,2,2,4,3,2,2$, respectively. Thus there are eighteen options in all and five shared tests per option in Proposition 90. Each option gives three choices of diagonal column in Lemma 84. Write $n_p$ for three times the length of the list for $p$.

For a cell and its lower partner endpoint $ell$ use the expressions of Proposition 78. For readability omit the class index. For this $p$ take one of the $n_p$ choices, denoted by $i$. For $u in {0.38,0.40,...,0.80}$ and $0<=k<=694$ form
$ Q=24 e^(-(0.80-u)ell) (d_u e^(b_D) n_p b_i'
  +e^b(y_u+max_(0<=j<=k) A_j^*) $
$ +1390e^(b_U) sum_(k<j<=695) L_j). $
Here $d_u,y_u$ denote $d_i,y_i$ of Proposition 78 at rate $u$. Use the cheaper late rule at each $j$ where both are allowed. Use the band-specific vertex estimates of Lemma 84 with the *shared* thresholds of Proposition 90. The adjustment $n_p b_i'$ uses Lemma 91. All three band calculations use the same group list from Lemma 92.

#claim("Lemma 93 · Uniform bound after selection")[Suppose for this $p$ every member of the group list admits a choice with $Q<=e^(-2h)$. Then in Lemma 65 we may use
$ U_*=sqrt(4/3) e^(-h). $]

#heading(level:2,numbering:none)[Why the diagonal correction is valid]
*Proof.* Separate the diagonal and deletion terms in Proposition 78. For any fixed integral frequency to which that proposition applies, put $q_*=e^(-2h)/3$. Fix the choices in the hypothesis before integrating over each class. Each of the deletion and early suprema costs at most $q_*$ by the corresponding summand of $Q$, since $24/8=3$. For any specified $j,w$ the late supremum is at most $q_* /1390$ by its positive summand, even though its maximiser may depend on $j,w$. There are at most $695 dot 2$ such terms.

On a retained input in a class using choice $i$ keep the actual diagonal score in the proof of Lemma 84. It saves the factor $r_i(f)$ from Lemma 91 in the sense that the integrand is bounded by the old diagonal ceiling times $r_i(f)$, before the mass factor $m>=1$. By the definition of $Q$ it is thus at most $q_* r_i(f)/(m n_p b_i')$. Bound the selected ratio by the sum over all $n_p$ possible choices. Disjointness of the first classes and nonnegativity permit using the full plain first measure, at cost
$ frac(q_*,m n_p) sum_i frac(1,b_i') integral r_i(f) dif cal(D)_1(f)<=q_* . $
This step uses no mean under a cell restriction. In particular one could not have kept deletion in the same supremum and then assumed a unit mean for the maximum of one and the selected ratio.

The four costs give $U_*^2<=4q_*$ by Proposition 78. All estimates are uniform in the interval phase and in the placement and signs of labels as required by Lemma 65. $square$

For each retained cell and possible $ell$ take a lower bound on $-log(Q)/2$ for a tested choice. Use the greatest of the lower bounds for tested choices of the same $p$. Take the *least* result over the list of Lemma 92 to obtain $h_p$. Thus each group and band has seven numbers $h_p$. They do not depend on a particular label arrangement in a length bin.

#heading(level:2,numbering:none)[Finite arithmetic for the class bounds]
Here are details of the calculation of $h_p$ in #raw("shift_combine.py"), #raw("width_rect.py") and #raw("width_subbands.py"). Store upper natural logs in units of $10^(-6)$. For a positive sum pull out the largest log, replace the nonnegative differences by
$ j/1000, quad j=min(28000,floor(1000 " difference")). $
Use upper bounds for $exp(-j/1000)$ by successive multiplications rounded up to units $10^(-16)$. Take the upper log of their sum and add back the maximum. Each multiple sum so evaluated has at most 306 terms, and $306 dot 10^16<2^63$. The two-term table uses the same rule with one difference zero. Logs use Appendix AL. For $z<2^42$ bound $e^z$ by $(1-z/2^42)^(-2^42)$ with upward squaring in units of $2^(-110)$, completing exactly when the current value falls below $2^(-26)$ before final upward rounding.

For Lemma 73, take $Y$ as there, with $d Y$ rounded down to $10^(-5)$ in the traces using the reciprocal of an upper exponential for the index factor. Use the common downward grid of Appendix AK for $s$. Use the lower value $3.141592653589793238462643$ of $pi$ in denominators. A millionth of log suffices for each of $m$ and $1+e^(-72)$. Test all 22 rates $u$. Tabulate $max_(j<=k) A_j^*$ forward. Tabulate the sums of the cheaper late terms for $j>k$ backwards by doubling the number of entries covered at each log addition.

For each option find trial values of $k$ by binary search for where the upper log of the early maximum plus $b$ crosses that of the late sum plus $b_U+log(1390)$. Use the returned index and its predecessor, clamped to $[0,694]$. Evaluate both terms at the *same* index in each trial. Only the tested upper values matter, even if the rounded sequence misses the minimum. Take minus half the selected upper log rounded down to millionths.

#heading(level:2,numbering:none)[The last sum]
For a given polynomial denote by $a_(p J)$ the upper log for $L_J^+$ of Lemma 65 and by $l$ the upper log of its direct tail in Appendix AH. Write $h_(p r)$ for the result of Lemma 93 in frequency band $r$ and $M_r$ for the corresponding bound from Lemma 62. The contribution of each group, summed across signed positions and orientations, is at most
$ 2048 (e^l+6 dot 1.155 sum_(r=1)^3 M_r
 sum_(J=0)^(J_0-1) exp(min_p (a_(p J)-h_(p r)))) . $
Indeed $1.155^2>=4/3$. Choose $p$ for the entire bin before using the placement argument. All actual nonzero labels of that bin are covered, as their norm is below 512. The tail is taken before expanding $w$ or introducing the interval transform, hence occurs just once for this group. In particular the zero *frequency of the weight* in the first band does not refer to the zero *inverse character* priced separately above.

#tab((40%,30%,30%),[Polynomial],[Lower or only group],[Upper group],
 [4],[47,066],[ ],
 [3],[178,908],[ ],
 [0],[320,622],[5,769],
 [5],[9,982],[7,686])

These are upper bounds in units of $10^(-9)$. Use the row with thresholds 700, 550 and increments $0,-5,25$ in #raw("width_subbands.py"). The increments just encode the particular table at the start of this appendix. The sum of the six printed ceilings is $0.000570033$.

*Conclusion of the proof of Theorem 57.* Under the unnormalised odd law,
$ cal(D)(A)<0.001209492+0.018481410+0.000570033 $
$ =0.020260935<0.020261 . $
Apply the two distribution comparisons of Appendix AG. This proves all three assertions of Theorem 57. $square$

This proof bounds all canonical range failures together. It yields no separate bound of $0.00415$ on failures with small representatives. It does not assume that rounding is independent of the representative or that the offset on the torus is uniform.

#pagebreak()
#heading(level:2,numbering:none)[Why reselection alone cannot give the crossing bound]

#claim("Proposition 94 · Cost of the four fixed tests")[Choose any of $i in {0,3,4,5}$ for each pair and orientation, common to both signs and all positions in that orientation. Sum the 2,048 torus averages times $w$ over the full odd product $cal(G)$, using one of the tests also on every omitted pair as above. The integral exceeds $0.0074848$.]

This limits the estimate before allowing any further restriction on representatives. It gives no lower bound on a failure probability. The distinction matters for the separate $0.00415$ target of Appendix AF.

*Proof.* Use Appendix AI with design subscript $i$, $b=5/4$, $p=0.1162$. Since the full torus averages are nonnegative restrict to $Omega=S inter {192<=T_f,T_g<300}$. For one slot through squared norm 16,822 take bin upper masses as in Appendix AI with width 16. Sum over bins meeting $T_f<192$, $T_f>=300$, $T_f<213$ to get $l,r,u$ respectively. The check in #raw("guide_floor.py") gives $l+r u<0.00005$. Indeed on $S$ an energy at least 300 forces the other below 213, and the inputs are independent before restriction. By Lemma 62 and the last lower endpoint of $F$,
$ bb(E) w bold(1)_Omega>=W=0.10856865-0.00005-2b dot 0.00005. $

Set $P=Q_(0,0)$. On $192<=256x<=300$ the smallest Bernstein ordinates on each unit interval in $256x$ verify positivity of $P,P',P''$ and give positive lower bounds $g_i$ on $Q_(i,0)-P$ for $i!=0$ and $g_(i r)$ on $Q_(i r)$ for $1<=r<=6$. At order zero let $E_i$ be the residual of $H_(i,0)-H_(0,0)$ against $Q_(i,0)-P$, of norm at most $d_i$ from #raw("guide_switch.txt"). For the chosen $i$, use $g+z>=-z^2/(4g)$ to get
$ H_(i,0)>= P(J_f)+(H_(0,0)-P(J_f))-sum_(k!=0) E_k^2/(4g_k). $
The mean of the two predictors is at least $P(T/512)$ by convexity. Start at $h_0=384$, then use the 36 interior cuts of Appendix AI. A lower staircase for this function has weighted integral on $Omega$ at least
$ W P(h_0/512)+sum_(k=1)^36 (P(h_k/512)-P(h_(k-1)/512))(W-F^+(h_k))^+ $
since $w<=omega$. Subtract $sqrt(b p)e_(0,0)$ and $b sum_(i!=0) d_i^2/(4g_i)$ by Cauchy and the height bound.

#heading(level:2,numbering:none)[Errors after the signed average]

For higher powers the signed average with the $R_B^14$ factor is between zero and $c_r(t')^(2j)$, $j=ceil(r/2)$. Only the negative parts of the coefficients need payment. With the common weight $omega$, the following costs suffice per position after averaging.

+ For $r=1,2$ apply the same square inequality with $g_(i r)$ and the residual of each predictor. Use the deterministic second moment in one orientation. This costs $2 L_* b c_r sum_i e_(i r)^2/(4g_(i r))$.
+ For $3<=r<=6$ a selected negative part is at most the selected absolute residual. Its norm is at most $sqrt(sum_i e_(i r)^2)$ even under arbitrary choice on the pair. Lemma 67 and Cauchy give the cost $c_r sqrt(sum_i e_(i r)^2)(sqrt(b p)a_j+b w_j)$.
+ For $7<=r<=14$ take absolute values and sum over the four choices. Apply the final line of Lemma 69 with $p_A=p,h_A=1$, using the individual positive mean bounds $m_(i r)$ and standard deviations $s_(i r)$ for the centred terms. Absent powers cost zero.

After multiplication by 2,048 the staircase gives at least 10,082,603 in units of $10^(-9)$. The two errors at order zero and the three groups of errors above cost at most 1,205,763, 395,888, 673,080, 215,008 and 108,031 respectively in those units. Subtraction gives the assertion. $square$

#pagebreak()
#heading(numbering:none)[Appendix AO · Exact crossings and a sharp count test]
An inverse representative need not be close to the boundary of its range for rounding to cause a rejection. We give exact examples and then ask what inference the original public file supports. Neither step is needed for the acceptance theorem.

#claim("Proposition 95 · Crossings far from the representative cut")[For the unchanged law $B_94>2^(-4104)$. In particular $M<=93$ cannot replace the fifth test even on the support of $H$.]

*Proof.* Take the five complete range failures of Appendix M. Evaluate the public polynomials at $9^(i-1)$ for each one-based row $i$, directly by Horner's rule. Use the same parity table. Check the two energy tests with the integer adjugate, the coprime resultants and invertibility of *both* slots modulo $q$. For a proposed completion verify the determinant equation, subtract the exact nearest offset, verify the equation again and check that the resulting projection lies strictly between the two ties. This proves canonicity independently of the source of the proposed solution.

With $J_f$ the integral adjugate of $f$ compute $h=rnd(J_f F/nm(f))$. The representative is $R_F=F-f h$ and $h=-k$ in Appendix AF. Use the same formula with $g,G$. Check the centred residuals by integer products and both ties by strict comparisons. The table gives the two absolute maxima of the representatives, the signed position of the unique excursion (coefficient indices start at zero), its signed representative, the signed contribution of $f h$ or $g h$, and their sum.
#tab((15%,16%,19%,16%,16%,18%),[Row],[Maxima],[Position],[Rep.],[Change],[Output],
 [286],[71, 80],[$-G_404$],[2],[128],[130],
 [14,222],[89, 93],[$F_233$],[32],[97],[129],
 [14,565],[74, 93],[$F_418$],[$-3$],[136],[133],
 [27,939],[82, 77],[$-F_270$],[73],[55],[128],
 [29,445],[81, 87],[$G_360$],[16],[112],[128])

For instance at $F_418$ in the third row, 53 terms raise the signed coefficient and 24 lower it. The direct signed convolution in #raw("crossing_witness.py") sums each of these terms using integer arithmetic. The contribution of a term with offset index $j$ to unsigned position $i$ of $f h$ is $h_j f_((i-j) mod 512)$, negated if $i<j$. These values are a check on the direction of the correction.


#heading(level:2,numbering:none)[The mass of the examples]

Independently choose signed shifts $u,v$ among powers of $X$ modulo $X^512+1$ and apply
$ (f,g,F,G) arrow (u f,v g,v^(-1)F,u^(-1)G). $
Also allow the orientation change of Appendix AF and a common automorphism $X arrow X^a$ for odd $a$ modulo 1,024. Each action preserves the determinant and the input tests. The unit check in the second slot permits the exchange. In the first action the projection and both quotients are multiplied by $(u v)^(-1)$. In the others they are permuted or transformed by the automorphism. There are no ties. All these actions are signed permutations on the relevant coefficients, so they preserve the centred convention, representative maxima as an unordered pair, range failure and table mass.

#pagebreak()
The unordered input energies in integer squared norms are distinct, and within each pair the two energies differ. Thus the exchange is detected and different rows give disjoint families. For each first slot the subgroup of odd $a$ for which $f(X^a)$ is a signed shift of $f$ is trivial. Otherwise it would contain an element of order two since the group order is 512. Check $a=511,513,1023$ by comparing with the 1,024 consecutive windows of length 512 in $(f,-f)$. These are all possible nonidentity involutions by enumeration. A nonzero slot has no nontrivial stabilising shift in the field. Hence all $2 dot 512 dot 1024^2=2^30$ images per example are distinct. One may order the operations as automorphism, independent shifts, then exchange.

With $m_j$ the signed mass numerator at magnitude $j$ in §2, compute
$ 2^30 sum_((f,g)) product_(i=0)^511 m_(abs(f_i)) m_(abs(g_i)), $
where the sum uses the five rows. This is a 12,279-bit integer, strictly above $2^12278$. Divide by $2^16382$ for the two parity restrictions. This proves the claim. $square$

The size of this lower bound reflects the small list of examples. Counting these images as independent observations in the experiment would be incorrect. All the images of a row are determined by that row.

#heading(level:2,numbering:none)[A retrospective test at 0.00415]

Use the uniform-source premise of Proposition 21. Let $A_r=H inter cal(R) inter {M<r}$ and include $A_infinity=H inter cal(R)$, with $B_r=pr_T[A_r]$ also at infinity. Write $X_r$ for the number of complete rows in $A_r$. The same rows are used at every cut. The calculation in Appendix M and Proposition 95 give $X_128=X_infinity=5$.

#claim("Proposition 96 · Exact extremum for the count")[Let $n=32768$, $p=(9998/10000)(83/20000)$. For 160-wise independent bits with common success probability at least $p$, the largest possible probability of at most five successes is strictly between
$ 0.620573282 dot 2^(-160) quad "and" quad 0.620573283 dot 2^(-160). $
Consequently the procedure rejecting $B_r>=0.00415$ at cuts with $X_r<=5$ has probability below $2^(-160)$ of any false rejection across these nested cuts, under the stated source premise.]

*Proof.* First thin successes independently to marginal $p$. This preserves 160-wise independence and cannot increase the number of successes. For their count $Z$ and falling factorials $(z)_j=z(z-1)...(z-j+1)$,
$ bb(E) (Z)_j=(n)_j p^j, quad 0<=j<=160. $
Conversely given these moments on the integers 0 through $n$, choose a uniform subset of the given size. Any specified $j$ positions are then all ones with probability $p^j$ for $j<=160$. Inclusion-exclusion gives all assignments on those positions.

Use the following eighty integers as the set $L$.
#block(fill: rgb("#f1f6f7"),inset:8pt,width:100%)[
#set text(size:9pt)
#raw("13 18 22 26 29 33 37 40 44 48 51 55 58 62 65 69\n73 76 80 84 87 91 95 98 102 106 110 113 117 121 125 129\n133 137 141 145 149 153 157 161 165 170 174 178 182 187 191 196\n200 205 210 214 219 224 229 234 239 244 249 255 260 266 271 277\n283 289 295 301 308 314 321 328 336 343 351 360 369 380 391 405")
]
Set $S={5} union L union (L+1)$ and $P(x)=product_(u in S without {5})(x-u)$. Each pair of consecutive roots gives a nonnegative product on the integers. All roots exceed five, so $P(x)/P(5)$ majorises $bold(1)_(x<=5)$ at every possible count. The factorial moments therefore give an upper bound.


#pagebreak()
#heading(level:2,numbering:none)[Matching the upper estimate exactly]

Let $Lambda$ act on polynomials of degree at most 160 by $Lambda((x)_j)=(n)_j p^j$. For each node $s in S$ set
$ Q_s(x)=product_(u in S without {s})(x-u), quad
 w_s=Lambda(Q_s)/Q_s(s). $
The following rational checks give a probability law on these nodes,
$ w_s>=0, quad sum_(s in S) w_s (s)_j=(n)_j p^j quad (0<=j<=160), $
$ 620573282 < 10^9 dot 2^160 w_5 < 620573283 . $
This law attains the preceding upper bound, since $Q_5=P$ and its only node below six is five. It need not arise from the particular field generator of Appendix M.

*Checking the numbers.* Form $product_(s in S)(x-s)$ in falling factorials. Multiplication by $x-u$ sends $(x)_j$ to $(x)_(j+1)+(j-u)(x)_j$. Recover $Q_s$ by the reverse triangular recurrence starting at the highest coefficient, then check the constant coefficient as well. Evaluate $Lambda$ by this coefficient list. Verify all moment equalities again after clearing the denominators of the masses. As a second check of $w_5$, evaluate $P$ at integers 0 through 160 and verify
$ w_5 P(5)=sum_(j=0)^160 binom(n,j) p^j (Delta^j P)(0) $
by forward differences, using $Delta P(x)=P(x+1)-P(x)$. This is Newton interpolation. These steps specify #raw("count_pair.py") independently of the method of finding the nodes.

*Finding the nodes.* For reproducibility, with $p=a/b$ use the polynomials $D_j(x)=j! K(n,j,x)$ from Appendix M. Take changes of sign of
$ D_81(x)D_80(5)-D_80(x)D_81(5) $
between successive integers starting at six. Each change gives two candidate nodes. With the node $5$ adjoined, compute the weights as above. Drop the node with the most negative weight, taking the first in a tie. When this is the lower member of a pair, insert the next free integer to the right. For the upper member go left. Sort and pair again. Seven updates give the printed set. Only the final checks enter the proof. No convergence claim is needed for other parameters.

*The nested tests.* If any null is true, take the smallest cut with true mass at least $83/20000$. Use integer cuts since $M$ is integral, and include the unrestricted event. This choice is fixed by the law. By Appendix M the indicators of complete membership at this cut are 160-wise independent with marginal at least $p$. A false rejection at any cut implies a count of at most five here by inclusion. Apply the first assertion. $square$

This is an application of discrete moment bounds. Prékopa \[54\] treats event counts using linear programming. Peled, Yadin and Yehudayoff \[55, §2, Theorem 2.2\] discuss paired roots for the endpoint problem. Here a matching distribution and polynomial certify this particular small-count tail. The 0.00415 question is retrospective. Its level applies to this fixed rule and the stated family, with no guarantee for arbitrary choices of statistic after inspection. It gives no deterministic upper bound on $B_128$.

#pagebreak()
#heading(numbering:none)[Index of results] <result-index>
Each row links to the statement. The number on the right is its page in this edition. Numerical improvements to a theorem are stated separately so that the original hypotheses remain visible.
#v(4pt)
#results(0,35)

#pagebreak()
#heading(numbering:none,outlined:false)[Index of results · continued]
#results(35,71)

#pagebreak()
#heading(numbering:none,outlined:false)[Index of results · range calculation]
#results(71,107)
