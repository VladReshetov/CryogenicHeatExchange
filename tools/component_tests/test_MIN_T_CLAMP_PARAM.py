"""Component-level test for CryogenicHeatExchange.Min_T_Clamp_Param."""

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
from modelica_reviewer.thermal_reference import clamp_reference, read_series, sample_at


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Min_T_Clamp_Param_Test"

    Cond_T = 100.0
    T_high = 100.1
    T_low = 99.9

    Rc_on = 1e-6
    Rc_off = 1e6

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="Min_T_Clamp_Param_Test",
    )

    vals = parse_final_values(csv_path, ["T_port_sim", "Rc_sim", "Q_sim"]).values

    Q_ref = (T_high - Cond_T) / Rc_off

    abs_tol = 1e-6
    rel_tol = 1e-9
    comparisons = (
        compare("T_port (K)", T_high, vals["T_port_sim"], abs_tol=1e-9, rel_tol=1e-9),
        compare("Rc (K/W)", Rc_off, vals["Rc_sim"], abs_tol=1e-12, rel_tol=0.0),
        compare("Q_port (W)", Q_ref, vals["Q_sim"], abs_tol=1e-13, rel_tol=rel_tol),
    )
    rows = read_series(csv_path, ["time", "T_port_sim", "T_set", "Rc_sim", "Q_sim"])
    for time, temperature in ((0.1, 100.1), (0.4, 100.0), (0.6, 99.9), (0.9, 100.1)):
        resistance, flow = clamp_reference(temperature, Cond_T)
        comparisons += tuple(compare(f"t={time} {name}", target, sample_at(rows, time, name),
                                     abs_tol=tolerance, rel_tol=1e-9)
                             for name, target, tolerance in (("T_port_sim", temperature, 1e-10),
                                 ("T_set", Cond_T, 1e-10), ("Rc_sim", resistance, 1e-12),
                                 ("Q_sim", flow, 1e-13 if resistance == Rc_off else 1e-6)))

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "Min_T_Clamp_Param_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "Cond_T (K)": Cond_T,
            "T_high (K)": T_high,
            "T_low (K)": T_low,
            "Rc_on (K/W)": Rc_on,
            "Rc_off (K/W)": Rc_off,
            "Q_ref (W)": Q_ref,
            "abs_tol": abs_tol,
            "rel_tol": rel_tol,
        },
        comparisons=comparisons,
        omc_output=omc_output,
        mathjax_blocks=[r"Q_{port} = \frac{T_{port}-T_{set}}{R_c}"],
        extra_html=(
            "<h2>Notes</h2>"
            "<p>This component behaves like a lower-temperature clamp: when the external port temperature drops below the setpoint, "
            "it enables a very small convective resistance (large heat exchange to the internal fixed temperature). "
            "When above, it uses a very large resistance (effectively inactive).</p>"
        ),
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
