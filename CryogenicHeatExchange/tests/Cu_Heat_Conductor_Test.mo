// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Cu_Heat_Conductor_Test
  "Check Cu_Heat_Conductor geometry and all NIST RRR conductivity fits"

  import Modelica.Units.SI;

  parameter SI.Length length(displayUnit = "mm") = 0.10 "Conductor length (mm)";
  parameter SI.Area A(displayUnit = "mm2") = 1e-4 "Conductor cross-sectional area (mm2)";
  parameter SI.Temperature T_hot = 300 "Temperature at port_a (K)";
  parameter SI.Temperature T_cold = 100 "Temperature at port_b (K)";

  CryogenicHeatExchange.Cu_Heat_Conductor cond(
    length = length,
    A = A)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));
  CryogenicHeatExchange.Cu_Heat_Conductor cond50(length = length, A = A, RRR = 50);
  CryogenicHeatExchange.Cu_Heat_Conductor cond100(length = length, A = A, RRR = 100);
  CryogenicHeatExchange.Cu_Heat_Conductor cond300(length = length, A = A, RRR = 300);
  CryogenicHeatExchange.Cu_Heat_Conductor cond500(length = length, A = A, RRR = 500);

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = T_hot)
    annotation(Placement(transformation(origin = {-60, 0}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature coldSide(T = T_cold)
    annotation(Placement(transformation(origin = {60, 0}, extent = {{-10, -10}, {10, 10}})));

  // Exposed outputs for Python-based analytic comparison
  output SI.Temperature T_mean_sim = cond.T_avg "Mean temperature used in the model (K)";
  output SI.ThermalConductivity k_sim = cond.k_cu "Model thermal conductivity (W/(m.K))";
  output SI.ThermalConductance G_sim = cond.thermalConductance "Model thermal conductance (W/K)";
  output SI.HeatFlowRate Q_sim = cond.Q_flow "Model heat flow (W)";
  output Integer RRR_default_sim = cond.RRR;

equation
  connect(hotSide.port, cond.port_a)
    annotation(Line(points = {{-50, 0}, {-10, 0}}, color = {191, 0, 0}));
  connect(cond.port_b, coldSide.port)
    annotation(Line(points = {{10, 0}, {50, 0}}, color = {191, 0, 0}));
  connect(hotSide.port, cond50.port_a);
  connect(cond50.port_b, coldSide.port);
  connect(hotSide.port, cond100.port_a);
  connect(cond100.port_b, coldSide.port);
  connect(hotSide.port, cond300.port_a);
  connect(cond300.port_b, coldSide.port);
  connect(hotSide.port, cond500.port_a);
  connect(cond500.port_b, coldSide.port);

  assert(noEvent(Q_sim > 0),
    "Cu_Heat_Conductor_Test: Expected positive heat flow from hot to cold side (Q_sim > 0)." );

  annotation(
    experiment(StartTime = 0, StopTime = 1, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>Test model for <code>CryogenicHeatExchange.Cu_Heat_Conductor</code> across all five RRR values reported by the NIST OFHC copper page. The default instance verifies RRR=150.</p>
      <p>
        The companion Python script computes an independent analytical reference using
        Q = (k(T_mean) * A / L) * (T_hot - T_cold) with the documented NIST copper correlation,
        and compares against OpenModelica results.
      </p>
    </html>")
  );

end Cu_Heat_Conductor_Test;
