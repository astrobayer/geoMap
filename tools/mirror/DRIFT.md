# Reference drift register

**Every value that may differ between one environment and another, with the
bound it must stay inside and the condition that closes the row.**

Audit finding **A-2**: the `reference` tier asserts against
`geomap_mirror/out/reference_values.json` — a **checked-in artefact** — while
CI regenerates that file in a separate job, on a fresh checkout, and uploads
it as an artefact. The two never met. The independence of oracles O1 and O4
was real when it was established and has since been **frozen into a file**,
and the freshness of that file was unchecked.

It is not hypothetical. Re-running the mirror in a second environment moved
values in a fully green tree (PV-132): GDAL 3.10.3 → 3.12.4, and the regrid
mass-closure floor 2.150e-14 → 3.936e-14. Both legs stayed green because
neither was looking.

`check_reference_sync.py` closes that. It compares the file the mirror has
just written against the one in the repository, and **an unregistered
difference is red**. The default is exact: measured across two environments
and two GDAL versions, **40 of 48 values are bit-identical**, so anything else
is a claim that needs a reason.

## Why a register and not a tolerance

A single global tolerance would have to be as loose as the loosest value here
— 8.3e-1 for the mass-closure floor — and would then wave through a
projection value that had moved by a factor of two. The rows below say which
value may move, why the arithmetic permits it, and what the bound is a
statement *about*.

## What may move

| key pattern | why it moves | bound | closes when |
|---|---|---|---|
| `*/version` | The GDAL version stamped beside each measurement that used it. Provenance, not a measurement. | reported, never asserted | never — it is provenance |
| `*/route` | Which GDAL entry point served the measurement: `cli` where the runner has root and installs `gdal-bin`, `ctypes` where a sandbox reaches the libgdal bundled in the rasterio wheel. **Both routes are deliberate** — `requirements.txt` says so — and which one ran is recorded with every number precisely so the two can be compared rather than assumed equivalent. | reported, never asserted | never — it is provenance |
| `oracle_gdal`, `oracle_gdal_self_test` | The route's own provenance block and its self-test on an analytically known plane. A version change is **information, recorded with every number**; treating it as a failure would make every runner image bump a red gate. | reported, never asserted | never — it is provenance |
| `regrid_mass_closure_floor/*` | The achievable floor of an area-weighted remap is a summation-order question, and the order is the numpy build's, not the algorithm's. Measured 2.150e-14 and 3.936e-14 in two environments. | **≤ 1e-13**, the `TolMass` it feeds. The bound is the tolerance the toolbox actually asserts, not the value last seen — a floor that stays a decade under its tolerance is doing its job however it moves. | never — but a floor that ever **exceeds** `TolMass` is a finding, not a re-derivation (§4.6) |
| `*/forms_agree_on_equator_max_deg` | A maximum over five configurations of an angle that is zero in exact arithmetic, so what is left is last-bit noise: measured 9.002e-14 and 7.478e-14 on two hosts. Sharpening the instrument (arccos to the cross product's norm) moved it from 1e-6 to 1e-13 but could not make a maximum of rounding reproducible - **a better instrument still measures noise when the true value is zero.** | **≤ 1e-12**, the bound `acceptance.json` asserts. | never |
| `*/area_scale_max_abs_error` | PV-184. A maximum over a grid of CENTRAL DIFFERENCES with a 1e-6 step on a quantity that is EXACT in the algebra: for a cylindrical equal-area projection dx/dlam = cos(phi_ts) and dy/dphi = cos(phi)/cos(phi_ts), so the Jacobian is cos(phi) and the area scale is 1 at every latitude. What is measured is the difference quotient's own roundoff - roundoff divided by the step - and its size is the libm's, not the projection's. Measured 1.583e-06 (cylindrical equal-area, three standard parallels) and 1.349e-06 (Equal Earth). | **<= 1e-5**, the ceiling `acceptance.json` asserts. | never - a projection that is equal-area in the algebra cannot be made more so by a tighter difference quotient |
| `*/parallel_scale_at_standard_parallel_max_abs_error` | PV-184. The same character as the row above and a different quantity: k = cos(phi_ts)/cos(phi) is 1 AT the standard parallel by construction, so this too is the step's roundoff. It is the parallel scale and not the meridian scale - h is 1/cos(phi_ts) there, not 1 - which is the half a test of this family is most likely to assert wrongly. Measured 2.525e-09. | **<= 1e-7**, the ceiling `acceptance.json` asserts. | never |
| `*/conformality_h_over_k_max_abs_error` | A maximum over a grid of FINITE DIFFERENCES with a 1e-6 step, so the residual is roundoff divided by the step and its size is the libm's, not the projection's. Measured across two hosts: 2.096e-08 -> 2.211e-08. The projection is conformal exactly; this number is how well a difference quotient can say so. | **≤ 1e-6**, the bound `acceptance.json` asserts. | never |
| `*/vs_O4_max_abs_x`, `*/vs_O4_max_abs_y` | The same statistic as `round_trips/*` one row down, and it moves for the same reason: a **maximum over 4000 sampled residuals** against PROJ, so it is a noise statistic and not a constant. Measured across two hosts: `vs_O4_max_abs_y` 6.661e-16 → 4.441e-16 — one ULP of the coordinate, which is the largest of 4000 last-bit disagreements moving with the libm and the PROJ build underneath it. The AGREEMENT is the claim; its last bit is not. | **≤ 1e-14** for the two forward maxima and **≤ 1e-9** for the round trip, which are the bounds `acceptance.json` already asserts — this row answers *may it move*, that file answers *is it small enough* (PV-184). | never |
| `*/round_trip_max_deg` | The same, for the inverse: a maximum over the same 4000 points, Newton iterated to convergence, so the residual is last-bit noise about the true value. | **≤ 1e-9**, the bound `acceptance.json` asserts. | never |
| `round_trips/*` | A **maximum over 10 000 sampled residuals**, so it is a noise statistic and not a constant: the largest of ten thousand last-bit errors moves with the libm underneath it. Measured across two hosts: polar stereographic 8.88e-16 → 6.66e-16, transverse Mercator 5.97e-13 → 4.26e-13. | **≤ 1e-8**, the loosest frozen round-trip criterion (`acceptance.json`, Lambert azimuthal). Deliberately generous here, because **`check_acceptance.py` already asserts each projection against its own bound** — this row answers "may it move", that file answers "is it small enough", and duplicating the second would give one fact two authorities. | never |
| `projection_oblique_mercator_pv183/orientation_deficit_max`, `.../O4_rectified_orientation_deficit_max`, `.../O4_no_rot_left_handed_margin` | PV-244. Each is a **maximum over a 25 x 25 grid of central-difference residuals** of sin(east->north) from +1 or -1, which is exactly 1 in exact arithmetic for a conformal map - so the number is last-bit noise (3.3e-16, 5.6e-16, 3.3e-16 on 06-Nov-2026) and moves with the libm. What it guards is the SIGN, which a reflection moves by 2. | **<= 1e-6**, the bound `acceptance.json` asserts. | never |
| `equal_area_integral/*` | A quadrature sum over 10⁶ samples, so the last bits follow the numpy/scipy build. Measured drift 5.6e-12 and 1.4e-16 relative. | **1e-9 relative** — three orders above the observed drift, three below the 1e-6 the suite asserts these against, so it can move freely without ever reaching the claim it supports. | never |

## What may not

Everything else, exactly. The projection kernels, the published point values,
the round trips, the domain limits, the scale factors and the wrap
formulation are arithmetic on a sphere; they do not depend on which machine
evaluates them, and a difference in any of them means either the mirror
changed or the oracle did.

Adding a row is a decision. If a value has started to drift, the first
question is whether the drift is a property of the arithmetic or a defect
that has just become visible — and the second is whether the tolerance the
suite asserts it against is still honest.

---

*geoMap v2.0 | 22-Aug-2026 | Claude Opus 5 (Anthropic)*
