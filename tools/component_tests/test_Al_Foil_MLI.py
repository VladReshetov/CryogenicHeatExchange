"""Component-level test for CryogenicHeatExchange.Al_Foil_MLI."""

from __future__ import annotations

import os
import sys
from pathlib import Path

_THIS_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(_THIS_DIR))

_REPO_ROOT = Path(__file__).resolve().parents[2]
_SRC_DIR = _REPO_ROOT / "src"
if _SRC_DIR.is_dir():
    sys.path.insert(0, str(_SRC_DIR))

from component_test_utils import compare, write_html_report  # noqa: E402
from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.cleanup import clean_openmodelica_artifacts  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Al_Foil_MLI_Test"

    # Must match defaults in Al_Foil_MLI_Test.mo
    n = 6
    SurfaceArea = 0.1
    Emission = 0.07
    T_hot = 300.0
    T_cold = 100.0

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Al_Foil_MLI_Test",
    )

    vals = parse_final_values(csv_path, ["sigma_sim", "Gr_sim", "Q_sim"]).values

    sigma = vals["sigma_sim"]
    Gr = vals["Gr_sim"]

    # For identical radiation links in series:
    #   Q = (Gr*sigma/(n-1)) * (T_hot^4 - T_cold^4)
    Q_ref = (Gr * sigma / (n - 1)) * (T_hot**4 - T_cold**4)

    # Radiation chain with lumped thermal masses can take time to fully settle; tolerate small
    # residual transient mismatch.
    abs_tol = 1e-8
    rel_tol = 1e-2
    comparisons = (
        compare("Gr (m^2)", SurfaceArea * Emission / (2 - Emission), Gr, abs_tol=1e-12, rel_tol=1e-12),
        compare("Q (W)", Q_ref, vals["Q_sim"], abs_tol=abs_tol, rel_tol=rel_tol),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Al_Foil_MLI_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "n": n,
            "SurfaceArea (m^2)": SurfaceArea,
            "Emission": Emission,
            "T_hot (K)": T_hot,
            "T_cold (K)": T_cold,
            "sigma (W/m^2/K^4)": sigma,
            "Gr (m^2)": Gr,
            "Q_ref (W)": Q_ref,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[r"Q = \frac{Gr\,\sigma}{n-1}\left(T_{hot}^4 - T_{cold}^4\right)"],
    )

    clean_openmodelica_artifacts(config.MODELICA_DIR, recursive=True, dry_run=False)

    all_passed = all(c.passed for c in comparisons)
    print(f"Report written: {report_path}")
    for c in comparisons:
        print(
            f"{c.name}: analytic={c.analytic:.12g} sim={c.simulation:.12g} "
            f"abs_err={c.abs_err:.3g} rel_err={c.rel_err:.3g} -> {'OK' if c.passed else 'FAIL'}"
        )
    return 0 if all_passed else 2


if __name__ == "__main__":
    raise SystemExit(main())
