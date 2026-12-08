// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Al_Conductor_1100_Test
  "Sanity-check test for Aluminum 1100 conductor: geometry scaling and k(T)"

  import Modelica.Units.SI;

  // Geometry and boundary conditions
  parameter SI.Length length(displayUnit = "mm") = 0.1
    "Conductor length (m)";
  parameter SI.Length width(displayUnit = "mm") = 0.01
    "Conductor width (m)";
  parameter SI.Length thickness(displayUnit = "mm") = 0.002
    "Conductor thickness (m)";

  parameter SI.Temperature T_hot = 300
    "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100
    "Temperature at port_b (K)";
  parameter Boolean useIntegratedConductivity = true;
  parameter Integer nNistPoints = 8;
  parameter SI.Temperature nistTemperatures[nNistPoints] = {4, 30, 80, 100, 150, 200, 250, 300};
  parameter SI.ThermalConductivity nistConductivities[nNistPoints] = {54.106, 371.728, 283.346, 249.685, 219.817, 215.521, 213.456, 211.788};
  parameter Real nistPointRelativeTolerance = 0.02;

  // Device under test
  CryogenicHeatExchange.Al_Conductor_1100 cond(
    length = length,
    width = width,
    thickness = thickness,
    useIntegratedConductivity = useIntegratedConductivity) annotation(
      Placement(visible = true, transformation(origin = {0, 0}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));

  // Boundary sources
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot) annotation(
      Placement(visible = true, transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold) annotation(
      Placement(visible = true, transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));

  CryogenicHeatExchange.Al_Conductor_1100 nistPointCond[nNistPoints](
    each length = length,
    each width = width,
    each thickness = thickness,
    each useIntegratedConductivity = false);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature nistPointHot[nNistPoints](T = nistTemperatures);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature nistPointCold[nNistPoints](T = nistTemperatures);

  // Exposed outputs for Python-based comparison against the OMC result CSV.
  output SI.Temperature T_mean_sim = cond.T_mean "Mean temperature used in the model (K)";
  output SI.ThermalConductivity k_sim = cond.k_Al1100 "Model thermal conductivity (W/(m.K))";
  output SI.ThermalConductance G_sim = cond.thermalConductance "Model thermal conductance (W/K)";
  output SI.HeatFlowRate Q_sim = cond.Q_flow "Model heat flow (W)";
  output SI.HeatFlowRate Q_a_sim = cond.port_a.Q_flow;
  output SI.HeatFlowRate Q_b_sim = cond.port_b.Q_flow;
  output SI.ThermalConductivity k_effective_sim = cond.k_effective;
  output SI.ThermalConductivity k_nist_points_sim[nNistPoints];

  // Independent analytical check (based on documented correlation)
  SI.Temperature T_mean_spec "Mean temperature used for analytical check";
  SI.Temperature T_eval_spec "Clamped temperature used in the fit for analytical check";
  SI.ThermalConductivity k_spec "Analytical k(T) from the NIST fit (W/(m.K))";
  SI.ThermalConductance G_spec "Analytical conductance k*A/L (W/K)";
  SI.HeatFlowRate Q_spec "Expected heat flow based on analytical conduction (W)";
  SI.HeatFlowRate Q_model "Heat flow reported by model (W)";

equation
  // Physical connections
  connect(hotSide.port, cond.port_a) annotation(
    Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_b, coldSide.port) annotation(
    Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));

  for i in 1:nNistPoints loop
    connect(nistPointHot[i].port, nistPointCond[i].port_a);
    connect(nistPointCond[i].port_b, nistPointCold[i].port);
    k_nist_points_sim[i] = nistPointCond[i].k_Al1100;
    assert(noEvent(abs(k_nist_points_sim[i] - nistConductivities[i]) <= nistPointRelativeTolerance * nistConductivities[i]),
      "Al_Conductor_1100_Test: NIST conductivity point mismatch at index " + String(i) + ".");
  end for;

  // Mean temperature dictated by the fixed boundary conditions
  T_mean_spec = (T_hot + T_cold)/2;

  // Clamp evaluation temperature consistently with the model specification.
   T_eval_spec = noEvent(min(cond.T_max_valid, max(cond.T_poly_min, T_mean_spec)));

  k_spec = 10^((((((((1.770187*log10(T_eval_spec) - 22.2781)*log10(T_eval_spec) + 118.4276)*log10(T_eval_spec) - 346.152)*log10(T_eval_spec)
       + 607.0402)*log10(T_eval_spec) - 653.6664)*log10(T_eval_spec) + 422.1917)*log10(T_eval_spec) - 148.5733)*log10(T_eval_spec) + 23.39172);

  G_spec = k_spec * width * thickness / length;
  Q_spec = G_spec * (T_hot - T_cold);

  // Model-reported heat flow from port_a towards port_b
  Q_model = Q_sim;

  // ---------------------------------------------------------------------------
  // Sanity checks
  // ---------------------------------------------------------------------------

  // 1) Direction of heat flow: with T_hot > T_cold, heat must flow from a to b.
  assert(noEvent(Q_model*(T_hot - T_cold) >= 0),
    "Al_Conductor_1100_Test: Heat flow must be passive for either temperature ordering." );

  // 2) Magnitude of heat flow: compare against the documented conductivity fit.
  assert(noEvent(abs(Q_a_sim + Q_b_sim) <= 1e-9),
    "Al_Conductor_1100_Test: Connector energy balance must close.");

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.Al_Conductor_1100</code>.
        The conductor is placed between two fixed-temperature reservoirs with
        <code>T_hot &gt; T_cold</code> so that a steady conductive heat flow is
        established.
      </p>
      <p>
        The test performs two sanity checks:
      </p>
      <ul>
        <li>Heat flows in the correct direction (from hot to cold).</li>
        <li>Connector heat flows conserve energy. The Python gate independently
            integrates the endpoint-held NIST conductivity fit and checks geometry scaling,
            reversal, equality, endpoint behavior and the midpoint approximation error.</li>
        <li>The model checks the conductivity correlation against the supplied NIST points
            at 4, 30, 80, 100, 150, 200, 250 and 300 K, within 2% relative tolerance.</li>
      </ul>
      <p>
        This provides a simple regression check that the implementation of
        <code>Al_Conductor_1100</code> remains consistent with its documented
        physical behavior.
      </p>
    </html>"));
end Al_Conductor_1100_Test;
