// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Al_Foil_MLI_Test
  "Sanity-check test for Al_Foil_MLI (radiation chain through multiple layers)"

  import Modelica.Units.SI;

  parameter SI.Length Foil_Thickness(displayUnit = "mm") = 1e-6 "Foil thickness (m)";
  parameter Integer n = 6 "Number of layers";
  parameter SI.Area SurfaceArea(displayUnit = "m2") = 0.1 "Radiating area (m2)";
  parameter Real Emission(min = 0, max = 1) = 0.07 "Emissivity";
  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  // Initialization helper: start both boundaries at the same temperature to avoid
  // inconsistent initialization with internal heat capacitors connected to fixed-T ports.
  parameter SI.Temperature T_init = (T_hot + T_cold)/2 "Initial boundary temperature (K)";
  parameter SI.Time t_step = 0.5 "Time to apply the hot/cold boundary temperatures (s)";
  parameter SI.Time t_ramp = 0.5 "Ramp duration for boundary temperatures (s)";

  CryogenicHeatExchange.Al_Foil_MLI mli(
    Foil_Thickness = Foil_Thickness,
    n = n,
    SurfaceArea = SurfaceArea,
    Emission = Emission,
    initial_temperature = T_init)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.Ramp hot_T(
    height = T_hot - T_init,
    duration = t_ramp,
    offset = T_init,
    startTime = t_step)
    annotation(Placement(transformation(origin = {-90, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Blocks.Sources.Ramp cold_T(
    height = T_cold - T_init,
    duration = t_ramp,
    offset = T_init,
    startTime = t_step)
    annotation(Placement(transformation(origin = {90, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature hotSide
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature coldSide
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  // Outputs for Python CSV parsing
  output Real sigma_sim = Modelica.Constants.sigma "Stefan-Boltzmann constant used by MSL";
  output SI.Area Gr_sim = SurfaceArea * Emission / (2 - Emission)
    "Effective Gr between adjacent layers (m2)";
  output SI.HeatFlowRate Q_sim = mli.port_a.Q_flow "Heat flow into the MLI at the hot side (W)";

equation
  connect(hot_T.y, hotSide.T)
    annotation(Line(points = {{-79, 0}, {-72, 0}}, color = {0, 0, 127}));
  connect(cold_T.y, coldSide.T)
    annotation(Line(points = {{79, 0}, {72, 0}}, color = {0, 0, 127}));

  connect(hotSide.port, mli.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(mli.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  // Note:
  // - At initialization both boundaries are equal (T_init) so Q_sim = 0.
  // - The boundary temperatures are ramped to avoid impulse-like behavior in lumped heat capacitors.
  // We keep the sign check as a WARNING only (the Python test is the hard gate).
  assert(time < t_step + t_ramp or noEvent(Q_sim > 0),
    "Al_Foil_MLI_Test: Expected positive heat flow from hot to cold side after the ramp.",
    AssertionLevel.warning);

  annotation(
    experiment(StartTime = 0, StopTime = 50, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Al_Foil_MLI</code>. The test uses a small
        foil thickness so transient states settle quickly.
      </p>
      <p>
        With identical radiative links, the steady-state heat flow satisfies
        \\(Q = \\frac{Gr\\,\\sigma}{n-1}(T_{hot}^4 - T_{cold}^4)\\), because the equation is linear in \\(T^4\\)
        for series links.
      </p>
    </html>"));

end Al_Foil_MLI_Test;
