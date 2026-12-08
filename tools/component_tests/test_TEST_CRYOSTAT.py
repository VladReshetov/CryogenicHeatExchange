"""Integration test for CryogenicHeatExchange.tests.TEST_CRYOSTAT_Test.

This test exists to ensure the coupled system:
  Cryomech_PT90 + Cu_Straps_Nodal + Al_Heat_Capacitor_6061
simulates robustly for a long enough horizon.
"""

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
from modelica_reviewer.thermal_reference import read_series
from test_Al_Heat_Capacitor_6061 import cp_al_6061


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.TEST_CRYOSTAT_Test"

    # This integration scenario can run into solver trouble at ~9.5 hours in the
    # full user model. We therefore run a long horizon here to catch regressions.
    stop_time_s = 360000
    step_size_s = 360

    omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
        test_model,
        file_name_prefix="TEST_CRYOSTAT_Test",
        simflags=(
            f"-override=startTime=0,stopTime={stop_time_s},stepSize={step_size_s},"
            "tolerance=1e-06,solver=dassl"
        ),
    )

    names = ["time", "T_cold", "T_load", "Q_cooler", "Q_load", "Q_strap_a", "Q_strap_b", "E_load", "E_removed"]
    vals = parse_final_values(csv_path, names).values
    rows = read_series(csv_path, names)
    initial = 293.15
    n = 50000
    h = (vals["T_load"] - initial) / n
    enthalpy = 15.0 * h * (0.5 * (cp_al_6061(initial) + cp_al_6061(vals["T_load"]))
                           + sum(cp_al_6061(initial + i * h) for i in range(1, n)))
    bounded = all(32.0001 - 1e-3 <= row["T_cold"] <= row["T_load"] + 1e-3
                  and row["T_load"] <= initial + 1e-3 for row in rows)
    cooling = vals["T_load"] < rows[0]["T_load"] - 1e-3 and vals["E_load"] < 0 and vals["E_removed"] > 0
    monotone = all(b["T_load"] <= a["T_load"] + 1e-3 for a, b in zip(rows, rows[1:]))
    max_load_flow = max(rows, key=lambda row: row["Q_load"])

    comparisons = (
        compare("Prescribed initial load (K)", initial, rows[0]["T_load"], abs_tol=1e-6, rel_tol=0.0),
        compare("Passive temperature bounds over trajectory", 1.0, float(bounded), abs_tol=0.0, rel_tol=0.0),
        compare("Actual cooling and energy removal", 1.0, float(cooling and monotone), abs_tol=0.0, rel_tol=0.0),
        compare("Load enthalpy vs integrated heat (J)", enthalpy, vals["E_load"], abs_tol=1.0, rel_tol=1e-5),
        compare("Load connection conservation (W)", 0.0, max(abs(row["Q_load"] + row["Q_strap_a"]) for row in rows), abs_tol=1e-8, rel_tol=0.0),
        compare("Cold connection conservation (W)", 0.0, max(abs(row["Q_cooler"] + row["Q_strap_b"]) for row in rows), abs_tol=1e-8, rel_tol=0.0),
        compare(
            f"Load heat extraction sign at t={max_load_flow['time']:g}s (W)",
            0.0,
            max(0.0, max_load_flow["Q_load"]),
            abs_tol=1e-4,
            rel_tol=0.0,
        ),
        compare("Passive manufacturer capacity bounds (0–110 W)", 1.0,
                float(all(-1e-7 <= row["Q_cooler"] <= 110.0 + 1e-7 for row in rows)), abs_tol=0.0, rel_tol=0.0),
        compare(
            "t_final (s)",
            float(stop_time_s),
            vals["time"],
            abs_tol=1e-3,
            rel_tol=0.0,
        ),
        compare("T_cold > 0 (K)", 1.0, 1.0 if vals["T_cold"] > 0 else 0.0, abs_tol=0.0, rel_tol=0.0),
        compare("T_load > 0 (K)", 1.0, 1.0 if vals["T_load"] > 0 else 0.0, abs_tol=0.0, rel_tol=0.0),
    )

    report_path = os.path.join(
        config.MODELICA_DIR,
        "tests",
        "reports",
        "TEST_CRYOSTAT_Test.html",
    )

    write_html_report(
        report_path,
        model_name=test_model,
        params={
            "StopTime (s)": stop_time_s,
            "StepSize (s)": step_size_s,
            "t_final (s)": vals["time"],
            "T_cold_final (K)": vals["T_cold"],
            "T_load_final (K)": vals["T_load"],
            "Q_cooler_final (W)": vals["Q_cooler"],
        },
        comparisons=comparisons,
        omc_output=omc_output,
        test_description="Long-horizon cryostat integration smoke test with independent passive bounds, cooling direction, connector conservation and load enthalpy checks.",
        reference_description="Energy uses independent Cp quadrature; capacity bounds use the manufacturer table endpoints. Detailed curve transcription is tested separately by PT90. This is not an independent prediction of the coupled nodal cooldown trajectory or validation of material/manufacturer data; no unsupported equilibrium or cooldown-time target is imposed.",
        mathjax_blocks=[],
        extra_html=(
            "<h2>Validation scope</h2>"
            "<p>Integration test for the full cryostat chain (PT90 + Cu straps + Al 6061 load). "
            "The test mainly asserts simulation robustness and physical temperature bounds.</p>"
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
