# CryogenicHeatExchange

CryogenicHeatExchange is an open-source Modelica library for cryogenic thermal heat-transfer modeling. It combines reusable physical components with an OpenModelica-based Python verification harness.

## Library contents

- Temperature-dependent conductors for aluminum, copper, stainless steel 304, Invar 36, Ti-6Al-4V, Zerodur, G10, Teflon, and other materials
- Lumped heat capacitors with temperature-dependent specific heat, `Cp(T)`
- Surface-radiation and multilayer-insulation (MLI) models
- Cryocooler performance-map and curve-fit components for Cryomech, Cryotel, and Leybold hardware
- Boundary and source components, including `Min_T_Clamp_Param` and `Min_T_Clamp_Input`
- Nodal and segmented components for assembling larger cryogenic thermal networks

## Repository layout

- `CryogenicHeatExchange/`: Modelica package and component test models
- `CryogenicHeatExchange/tests/`: deterministic Modelica verification scenarios
- `CryogenicHeatExchange/tests/reports/`: generated human-readable HTML reports
- `tools/component_tests/`: per-component Python reference checks
- `tools/run_component_tests.py`: aggregate component-test runner
- `src/modelica_reviewer/`: OpenModelica execution, CSV parsing, reporting, and artifact-cleanup utilities

## Requirements

- OpenModelica with `omc.exe` on `PATH` or installed in a common location
- Modelica Standard Library 4.0.0
- Python 3 for the verification harness
- `pytest` for the harness unit-test suite

The component verification scripts otherwise use only the Python standard library.

## Using the Modelica package

Open `CryogenicHeatExchange/package.mo` in OMEdit. The package appears as `CryogenicHeatExchange` and its components can be added to thermal-network models through the package browser.

## Verification

Each component is paired with a minimal Modelica test model and a Python check. The harness runs the model in an isolated OpenModelica build directory, reads selected final scalar values from the CSV result, compares them with analytic or algorithmic Python references, writes an HTML report, and removes generated OpenModelica build artifacts.

Run all registered component scenarios:

```powershell
python tools\run_component_tests.py
```

Run the Python test suite:

```powershell
.venv\Scripts\python.exe -m pytest
```

Run one component check directly:

```powershell
python tools\component_tests\test_<Component>.py
```

To keep generated reports outside the package tree, use:

```powershell
python tools\run_component_tests.py --report-output-dir build\reports
```

HTML reports document the scenario, equations, reference calculation, numerical comparison, and OpenModelica output. A passing report confirms agreement with its implemented reference; it does not by itself establish independent physical validation of the underlying correlation.

## Numerical robustness

Material-property correlations are valid over defined temperature ranges. Components clamp correlation evaluation temperatures, guard nonlinear expressions against nonphysical solver trial values, and suppress unnecessary events where appropriate. Out-of-range warnings indicate that a model state or an intermediate nonlinear-solver state is outside the correlation's intended range.

Copper conductors and straps use the NIST OFHC copper conductivity correlations for RRR 50, 100, 150, 300, or 500; RRR defaults to 150 and can be selected on the component or nodal strap. Copper heat capacity uses the RRR-independent NIST fit over 4–300 K.

Endpoint-held material values are numerical safeguards, not validated extensions of the source data. The AL600 capacity cutoff below 24 K is a model boundary, and its 80–300 K capacity points are estimates rather than manufacturer ratings. Aluminum 1100 uses the NIST log-polynomial fit over 4–300 K and integrates its endpoint-held conductivity over the boundary-temperature interval by default; `useIntegratedConductivity=false` selects the midpoint approximation. The public `k_Al1100` diagnostic remains the midpoint value, while `k_effective` determines conductance.

Material heat capacitors prescribe `initial_temperature` when `initializeTemperature=true` (the default). Set it to false when a directly connected temperature boundary determines initialization. Nodal components forward their initial-temperature parameters to internal thermal masses.

Reference solvers reject nonfinite inputs and unsuccessful convergence rather than returning fallback values. Archived reports with missing or contradictory execution evidence are unverified; normalization does not manufacture passing status or replace historical reference-code snapshots.

## License

This project is licensed under the BSD 3-Clause License. See the LICENSE file for details.

Third-party dependencies and data sources are described in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Authors & Attribution

This library was developed by **Vladimir Reshetov** at **NRC Herzberg Astronomy and Astrophysics**, a division of the National Research Council of Canada (NRC).

## How to Cite

If you use this library for calculations, simulations, or data generation that result in a publication (such as a scientific paper, conference proceeding, or thesis), we kindly request that you cite this repository to support open science:

> **Reshetov, V. (2026).** *Cryogenic Heat Exchange (Version 1.1.0)*. NRC Herzberg Astronomy and Astrophysics. Available at: https://github.com/VladReshetov/CryogenicHeatExchange

Alternatively, you can export the citation in BibTeX format using the `CITATION.cff` file included in this repository.
