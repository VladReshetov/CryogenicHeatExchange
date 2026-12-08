// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model NodeHeatCapacitor_Test
  "Sanity-check test for NodeHeatCapacitor: dT/dt = Q/C"

  import Modelica.Units.SI;

  parameter SI.Mass mass = 2.0 "Mass (kg)";
  parameter SI.SpecificHeatCapacity cp = 500.0 "Specific heat (J/(kg.K))";
  parameter SI.Temperature T0 = 100.0 "Initial temperature (K)";
  parameter SI.HeatFlowRate Q_in = 10.0 "Constant heat flow into the node (W)";

  CryogenicHeatExchange.NodeHeatCapacitor cap(
    mass = mass,
    cp = cp,
    initial_temperature = T0)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedHeatFlow heater(Q_flow = Q_in)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));

  // Outputs for Python CSV reading
  output SI.Temperature T_sim = cap.T "Node temperature (K)";

equation
  connect(heater.port, cap.port)
    annotation(Line(points = {{-50, 0}, {0, 0}}, color = {191, 0, 0}));

  annotation(
    experiment(StartTime = 0, StopTime = 10, Tolerance = 1e-8),
    Documentation(info = "<html>
      <p>
        Test model for <code>CryogenicHeatExchange.NodeHeatCapacitor</code>.
        A constant heat flow is applied:
      </p>
      <p style=\"margin-left:20px;\">
        \\(C = m c_p\\), \\(T(t) = T_0 + \\frac{Q}{C} t\\)
      </p>
      <p>
        The Python test script compares the simulated final temperature against
        this analytic expression.
      </p>
    </html>"));

end NodeHeatCapacitor_Test;
