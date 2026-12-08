from __future__ import annotations

import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "src"))

from component_test_utils import compare, write_html_report
from modelica_reviewer import config, omc
from modelica_reviewer.result_csv import parse_final_values
from modelica_reviewer.thermal_reference import coolcat_flux


def flow_comparisons(
    label: str,
    vals: dict[str, float],
    n: int,
    a: float,
    b: float,
    area: float,
    f_D: float = 1.0,
    use_exact_calibration: bool = True,
):
    flux = coolcat_flux(n, a, b, use_exact_calibration=use_exact_calibration)
    flow = area * f_D * flux
    return [
        compare(f"{label} {name}", target, vals[name], abs_tol=1e-10, rel_tol=1e-9)
        for name, target in (("q_flux_sim", abs(flux)), ("Q_sim", flow),
                             ("Q_a", flow), ("Q_b", -flow))
    ] + [compare(f"{label} connector conservation", 0.0, vals["Q_a"] + vals["Q_b"], abs_tol=1e-12, rel_tol=0.0)]


def main() -> int:
    model = "CryogenicHeatExchange.tests.Coolcat_2_NW_MLI_Empirical_Test"
    comparisons = []
    outputs = []
    with omc.simulate_modelica_model_by_name_csv(model, file_name_prefix="Coolcat_2_NW_MLI_Empirical_Test") as execution:
        output, csv_path = execution
        outputs.append(output)
        vals = parse_final_values(csv_path, ["Q_sim", "q_flux_sim", "Q_a", "Q_b"]).values
        comparisons.extend(flow_comparisons("Registered", vals, 20, 300.0, 100.0, 0.37))
    cases = [(10, 300.0, 77.0, 1.0, 1.0, 1.0, True),
             (20, 300.0, 77.0, 1.0, None, 1.0, True),
             (30, 300.0, 77.0, 1.0, None, 1.0, True),
             (40, 300.0, 77.0, 1.0, 0.55, 1.0, True),
             (10, 77.0, 4.2, 1.0, 0.02, 1.0, True),
             (20, 300.0, 77.0, 0.37, None, 1.5, True),
             (20, 77.0, 300.0, 0.37, None, 1.0, True),
             (20, 100.0, 100.0, 0.37, None, 1.0, True),
             (10, 300.0, 77.0, 1.0, None, 1.0, False)]
    with tempfile.TemporaryDirectory(prefix="coolcat-oracles-") as directory:
        for index, (n, a, b, area, threshold_target, f_D, use_exact) in enumerate(cases):
            name = f"CoolcatOracle{index}"
            path = Path(directory, name + ".mo")
            path.write_text(f"""within CryogenicHeatExchange.tests;
model {name}
  CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical mli(N={n}, A={area}, f_D={f_D}, useExactCalibration={str(use_exact).lower()});
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature a(T={a});
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature b(T={b});
  output Real Q_sim = mli.Q_flow;
  output Real q_flux_sim = mli.q_flux;
  output Real Q_a = mli.port_a.Q_flow;
  output Real Q_b = mli.port_b.Q_flow;
equation
  connect(a.port, mli.port_a);
  connect(b.port, mli.port_b);
  annotation(experiment(StopTime=1, Tolerance=1e-8));
end {name};
""", encoding="utf-8")
            with omc.simulate_modelica_model_by_name_csv(
                f"CryogenicHeatExchange.tests.{name}", extra_load_files=[str(path)], file_name_prefix=name,
            ) as execution:
                output, csv_path = execution
                outputs.append(output)
                vals = parse_final_values(csv_path, ["Q_sim", "q_flux_sim", "Q_a", "Q_b"]).values
                comparisons.extend(flow_comparisons(name, vals, n, a, b, area, f_D, use_exact))
            if threshold_target is not None:
                comparisons.append(compare(f"Catalogue threshold target n={n}, {a}->{b}", threshold_target, abs(coolcat_flux(n, a, b)), abs_tol=1e-6, rel_tol=0.03))
    write_html_report(
        str(Path(config.MODELICA_DIR, "tests", "reports", "Coolcat_2_NW_MLI_Empirical_Test.html")),
        model_name=model, params={"Registered area (m2)": 0.37}, comparisons=comparisons,
        omc_output="\n".join(outputs),
        test_description="Registered model plus three RUAG catalogue-threshold targets, design-factor scaling, nonunit area, reversed and equal-temperature cases; connector flows and conservation are hard gates.",
        reference_description="The catalogue prints greater-than thresholds, which the provisional calibration treats as equality targets. Python/Modelica agreement is checked separately from area scaling, design-factor scaling, reciprocity, sign and connector conservation.",
    )
    for comparison in comparisons:
        print(f"{comparison.name}: {'PASS' if comparison.passed else 'FAIL'}")
    return 0 if all(comparison.passed for comparison in comparisons) else 2


if __name__ == "__main__":
    raise SystemExit(main())
