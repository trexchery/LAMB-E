# LAMB-E

**Exact Dealerless NTRU Trapdoor Sampling with Statistical Simulation**

Nicolas Stimac · Independent researcher · December 17, 2026

[Read the paper (PDF)](paper/LAMB-E-preprint.pdf) · [Release v1.1](../../releases/tag/v1.1) · [Reproduce the results](artifact/manuscript/ARTIFACT.md)

LAMB-E is a research construction for dealerless Falcon-type NTRU trapdoor sampling in degree 512 in an ideal authenticated arithmetic hybrid, with static malicious corruptions and aborts.

## Results

- Exact conditional key law on uninterrupted honest delivery for the recovery construction.
- Statistical interaction gap below 2^(-140.47) with the exact public solver, independently of the quantitative acceptance estimate, over the stated 64-session, 16-grant enrolment.
- Refined interaction bounds below 2^(-141.35) (discard) and 2^(-141.36) (recovery), using the additional Appendix AA estimate.
- Five-predicate acceptance probability between 0.06401 and 0.09912 under the stated numerical assumptions.
- Lean 4.36.0 verification of substantial arithmetic, mask geometry, finite probability, recovery and security-budget components (66 proof modules).

## Files

- [LaTeX manuscript and build guide](paper/BUILD.md)
- [Standalone research artifact](artifact/), including the clear reference port, numerical certificates, frozen Typst manuscript and Lean sources.
- [Reproducibility guide](artifact/manuscript/ARTIFACT.md)
- [Public-release verification and scope](verification/PUBLIC-RELEASE.md)

## Scope

This preprint has not undergone external peer review. The manuscript records the use of language models, their contributions, and the formalization boundaries. The complete protocol refinement, analytic acceptance argument and quantum-observer argument have not been fully formalized in Lean. The construction is not a real-network MPC implementation, a signing protocol, or a production-ready key-generation system. The acceptance and sharper interaction results depend on the premises stated in the paper.

The reference implementation is for synthetic research inputs only. Do not use it with production keys or wallets.

## Citation

Nicolas Stimac. *Exact Dealerless NTRU Trapdoor Sampling with Statistical Simulation*. LAMB-E v1.1 research preprint, 2026.

## Licensing

The manuscript is released under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Original code and formal proof sources are offered under the [MIT License](LICENSE-MIT), to the extent the author has rights to grant it. Third-party materials and dependencies retain their respective terms. No third-party papers or dependency binaries are distributed here.
