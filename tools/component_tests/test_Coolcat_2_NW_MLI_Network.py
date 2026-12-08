"""Component-level test for CryogenicHeatExchange.Coolcat_2_NW_MLI_Network.

This test validates the MLI *network* model against the manufacturer performance
points for Coolcat 2 NW.

Model structure:
  - n foil layers (thermal nodes)
  - (n-1) identical *gaps* in series
  - each gap is modeled as parallel:
      * spacer conduction: dg(T_mean)*A*(T_in - T_out)
      * radiation:         Gr(T_mean)*sigma*(T_in^4 - T_out^4)

where properties are evaluated at the adjacent-layer mean temperature
T_mean = (T_in + T_out)/2.
"""

from __future__ import annotations

import math
import os
import sys
from pathlib import Path

_THIS_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(_THIS_DIR))

_REPO_ROOT = Path(__file__).resolve().parents[2]
_SRC_DIR = _REPO_ROOT / "src"
if _SRC_DIR.is_dir():
    sys.path.insert(0, str(_SRC_DIR))

from component_test_utils import (  # noqa: E402
    Comparison,
    TempDepRadCondSegment,
    compare,
    solve_series_heat_flow,
    write_html_report,
)
from modelica_reviewer import config, omc  # noqa: E402
from modelica_reviewer.cleanup import clean_openmodelica_artifacts  # noqa: E402
from modelica_reviewer.result_csv import parse_final_values  # noqa: E402


def compare_upper_bound(
    name: str,
    *,
    bound: float,
    value: float,
    abs_tol: float,
    rel_tol: float,
) -> Comparison:
    config.validate_tolerances(abs_tol, rel_tol)
    allowed = bound + abs_tol + rel_tol * max(abs(bound), 1e-12)
    passed = math.isfinite(bound) and math.isfinite(value) and value <= allowed
    exceed = max(0.0, value - bound)
    denom = max(abs(bound), abs(value), 1e-12)
    rel_err = exceed / denom
    return Comparison(
        name=name,
        analytic=bound,
        simulation=value,
        abs_err=exceed,
        rel_err=rel_err,
        passed=passed,
    )


def main() -> int:
    test_model = "CryogenicHeatExchange.tests.Coolcat_2_NW_MLI_Network_Test"

    # ------------------------------------------------------------------
    # Calibration parameters (must match Modelica defaults)
    # ------------------------------------------------------------------
    SurfaceArea = 1.0
    sigma = 5.670374419184431e-8

    # emissivity(T) polynomial (user-provided)
    eps_a = 0.012
    eps_b = 4.5e-5
    eps_c = 7.0e-8

    # dg_base(T) power-law coefficients (fitted)
    dg_k = 1.5164793257680264e-6
    dg_m = 1.3233333333333333

    # Manufacturer points (interpreted as heat flux W/m^2; we use A=1 so W == W/m^2)
    vendor_points = [
        (10, 300.0, 77.0, 1.00),
        (20, 300.0, 77.0, 0.75),
        (30, 300.0, 77.0, 0.60),
        (40, 300.0, 77.0, 0.55),
        (10, 77.0, 4.0, 0.02),
    ]

    # Emissivity approximation check (requested): confirm eps(T)=a+bT+cT^2
    # produces the expected values at common reference temperatures.
    def emissivity_at(T: float) -> float:
        return min(0.999999, max(1e-6, eps_a + eps_b * T + eps_c * T * T))

    abs_tol = 1e-6
    rel_tol = 0.10

    comparisons = []
    extra_rows = []

    # ------------------------------------------------------------------
    # Check the emissivity approximation at key temperatures (requested)
    # ------------------------------------------------------------------
    comparisons.extend(
        [
            compare(
                "eps(300K) matches expected",
                0.0318,
                emissivity_at(300.0),
                abs_tol=1e-10,
                rel_tol=1e-9,
            ),
            compare(
                "eps(77K) matches expected",
                0.01588003,
                emissivity_at(77.0),
                abs_tol=1e-10,
                rel_tol=1e-9,
            ),
            compare(
                "eps(4K) matches expected",
                0.01218112,
                emissivity_at(4.0),
                abs_tol=1e-10,
                rel_tol=1e-9,
            ),
        ]
    )

    for n, T_hot, T_cold, q_target in vendor_points:
        T_ref = 0.5 * (T_hot + T_cold)
        # Reference solve: mirror the actual Modelica physics in variable-property mode.
        segments = [
            TempDepRadCondSegment(
                A=SurfaceArea,
                n_layers=n,
                sigma=sigma,
                eps_a=eps_a,
                eps_b=eps_b,
                eps_c=eps_c,
                dg_k=dg_k,
                dg_m=dg_m,
                name=f"gap_{i}",
            )
            for i in range(n - 1)
        ]
        Q_ref = solve_series_heat_flow(segments, T_hot=T_hot, T_cold=T_cold)

        # ------------------------------------------------------------------
        # Simulate a per-case Modelica wrapper model.
        #
        # OpenModelica does not reliably support overriding *structural* parameters
        # (like the number of layers "n" that determines array sizes) via -override.
        # Therefore we generate a small temporary Modelica model with n baked in.
        # ------------------------------------------------------------------

        tmp_model_name = f"Coolcat_2_NW_MLI_Network_VendorCase_n{n}_{int(T_hot)}_{int(T_cold)}"
        tmp_file_name = tmp_model_name + ".mo"
        tmp_dir = Path(config.MODELICA_DIR) / "tests"
        tmp_path = tmp_dir / tmp_file_name

        T_init = 0.5 * (T_hot + T_cold)

        # Longer runs are required for the internal foil heat capacities to settle,
        # especially for low-temperature cases where the net heat flow is very small.
        if T_hot <= 100.0:
            stop_time = 500000
        else:
            stop_time = 200000 if n > 10 else 100000
        interval = max(20.0, stop_time / 500)

        tmp_model_src = f"""// Auto-generated by tools/component_tests/test_Coolcat_2_NW_MLI_Network.py
within CryogenicHeatExchange.tests;

model {tmp_model_name}
  import Modelica.Units.SI;

  parameter Integer n = {n};
  parameter SI.Area SurfaceArea = {SurfaceArea};
  parameter SI.Temperature T_hot = {T_hot};
  parameter SI.Temperature T_cold = {T_cold};
  parameter SI.Temperature T_init = {T_init};

   CryogenicHeatExchange.Coolcat_2_NW_MLI_Network mli(
     n = n,
     SurfaceArea = SurfaceArea,
     initial_temperature = T_init,
     use_variable_properties = true);

  Modelica.Blocks.Sources.Ramp hot_T(
    height = T_hot - T_init,
    duration = 0.5,
    offset = T_init,
    startTime = 0.5);

  Modelica.Blocks.Sources.Ramp cold_T(
    height = T_cold - T_init,
    duration = 0.5,
    offset = T_init,
    startTime = 0.5);

  Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature hotSide;
  Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature coldSide;

  output SI.HeatFlowRate Q_sim = mli.port_a.Q_flow;

equation
  connect(hot_T.y, hotSide.T);
  connect(cold_T.y, coldSide.T);
  connect(hotSide.port, mli.port_a);
  connect(mli.port_b, coldSide.port);

  assert(time < 1.5 or noEvent(Q_sim > 0),
    \"{tmp_model_name}: Expected positive heat flow after ramp.\",
    AssertionLevel.warning);

  annotation(experiment(StartTime = 0, StopTime = {stop_time}, Tolerance = 1e-6, Interval = {interval}));
end {tmp_model_name};
"""

        tmp_dir.mkdir(parents=True, exist_ok=True)
        tmp_path.write_text(tmp_model_src, encoding="utf-8")

        try:
            omc_output, csv_path = omc.simulate_modelica_model_by_name_csv(
                f"CryogenicHeatExchange.tests.{tmp_model_name}",
                extra_load_files=[str(tmp_path)],
                file_name_prefix=tmp_model_name,
                simflags="-emit_protected",
            )
            vals = parse_final_values(csv_path, ["Q_sim"]).values
        finally:
            # Keep the repo clean: remove the generated Modelica file.
            try:
                tmp_path.unlink(missing_ok=True)  # py>=3.8
            except TypeError:
                # Python < 3.8 compatibility (shouldn't be needed, but harmless).
                if tmp_path.exists():
                    tmp_path.unlink()

        # Compare model vs reference solve (sanity) AND vs vendor (performance)
        comparisons.append(
            compare(
                f"Q_sim vs Q_ref (n={n}, {T_hot}->{T_cold}K)",
                Q_ref,
                vals["Q_sim"],
                abs_tol=abs_tol,
                rel_tol=2e-2,
            )
        )
        # Datasheets often present these numbers as "better than" / upper bounds.
        # We therefore treat the vendor values as an upper limit.
        comparisons.append(
            compare_upper_bound(
                f"Q_ref <= vendor (n={n}, {T_hot}->{T_cold}K)",
                bound=q_target,
                value=Q_ref,
                abs_tol=5e-3,
                rel_tol=rel_tol,
            )
        )

        extra_rows.append(
            {
                "n": n,
                "T_hot": T_hot,
                "T_cold": T_cold,
                "T_ref": T_ref,
                "eps(T_ref)": emissivity_at(T_ref),
                "Q_vendor": q_target,
                "Q_ref": Q_ref,
                "Q_sim": vals["Q_sim"],
            }
        )

    report_path = os.path.join(
        config.MODELICA_DIR, "tests", "reports", "Coolcat_2_NW_MLI_Network_Test.html"
    )
    write_html_report(
        report_path,
        model_name=test_model,
        test_description=(
            "Coolcat 2 NW spacered MLI is represented as a 1D stack of n foil layers (thermal nodes) between a hot boundary and a cold boundary. "
            "Adjacent layers are coupled by (n−1) identical gaps, each modeled as a parallel combination of: "
            "(1) radiation exchange between two equal-area gray surfaces (using Gr = A·ε/(2−ε) with view factor ≈ 1), and "
            "(2) spacer conduction represented by an effective heat-transfer coefficient dg(T_mean) [W/(m²·K)] multiplied by the area. "
            "Both ε(T_mean) and dg(T_mean) are evaluated at the mean temperature of each adjacent layer pair, T_mean=(T_in+T_out)/2, making the model nonlinear. "
            "The Modelica test drives the boundary temperatures using Ramp sources (starting from a common initial temperature) to avoid fragile initialization, "
            "then runs long enough for the internal foil heat capacities to reach steady state. "
            "The vendor performance table is evaluated at several (T_hot, T_cold, n) points; because the datasheet uses ‘>’ notation, the values are treated as upper bounds (Q_model ≤ Q_vendor)."
        ),
        params={
            "SurfaceArea (m^2)": SurfaceArea,
            "eps_a": eps_a,
            "eps_b": eps_b,
            "eps_c": eps_c,
            "dg_k": dg_k,
            "dg_m": dg_m,
            "eps(300K)": emissivity_at(300.0),
            "eps(77K)": emissivity_at(77.0),
            "eps(4K)": emissivity_at(4.0),
            "abs_tol": abs_tol,
            "rel_tol(vendor)": rel_tol,
        },
        comparisons=tuple(comparisons),
        omc_output=omc_output,
        mathjax_blocks=[
            r"Q = G(T_{mean})\Delta T + Gr(T_{mean})\,\sigma\,(T_{in}^4-T_{out}^4)\ \text{(per link)}",
            r"\varepsilon(T)=a+bT+cT^2",
            r"dg_{base}(T)=dg_k\,T^{dg_m},\quad dg(T)=n\,dg_{base}(T)",
        ],
        extra_html=(
            "<h2>Manufacturer performance points</h2>"
            "<p>We interpret the datasheet values as heat flux (W/m^2). "
            "This test uses SurfaceArea=1 m^2, so Q [W] equals heat flux [W/m^2].</p>"
            "<p><b>Vendor points:</b> <code>" + str(vendor_points) + "</code></p>"
            "<h3>Computed per-point parameters</h3>"
            "<pre>"
            + "\n".join(str(r) for r in extra_rows)
            + "</pre>"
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
