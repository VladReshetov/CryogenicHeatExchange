// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Al_Heat_Capacitor_1100_Test
  "Energy-conservation sanity test for Al_Heat_Capacitor_1100"

  import Modelica.Units.SI;

  // Component under test
  CryogenicHeatExchange.Al_Heat_Capacitor_1100 alCap(
    mass = 1,
    initial_temperature = 70)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  parameter SI.Temperature probeTemperatures[10] = {9, 10, 25.999, 26, 107.999, 108, 299.999, 300, 400, 450};
  CryogenicHeatExchange.Al_Heat_Capacitor_1100 cpProbes[10](initial_temperature = probeTemperatures);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature probeSources[10](T = probeTemperatures);

  // Boundary: fixed hot temperature coupled via a finite thermal resistance
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = 300)
    annotation(Placement(transformation(origin = {-70, -20}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Components.ThermalResistor thermalResistor(R = 1)
    annotation(Placement(transformation(origin = {-40, -20}, extent = {{-10, -10}, {10, 10}})));

  // Energy tracking
  SI.Energy delta_E_state(start = 0, fixed = true)
    "Energy change based on m*Cp(T)*dT integration";
  SI.Energy Q_integrated(start = 0, fixed = true)
    "Time-integrated heat flow through the port";

  // Exposed outputs for CSV parsing
  output SI.Temperature T_final = alCap.T "Final capacitor temperature (K)";
  output SI.SpecificHeatCapacity Cp_final = alCap.Cp "Final Cp(T_eval) (J/(kg.K))";
  output SI.SpecificHeatCapacity Cp_probes[10] = cpProbes.Cp "Cp at correlation branch and model-limit probes (J/(kg.K))";
  output SI.Energy delta_E_state_final = delta_E_state "Final state-based energy (J)";
  output SI.Energy Q_integrated_final = Q_integrated "Final integrated port energy (J)";
  output Real energy_balance_error "Conservation check: state-based dE - integrated Q";

equation
  // Physical connections
  connect(hotSide.port, thermalResistor.port_a)
    annotation(Line(points = {{-60, -20}, {-50, -20}}, color = {191, 0, 0}));
  connect(thermalResistor.port_b, alCap.port)
    annotation(Line(points = {{-30, -20}, {0, -20}, {0, -10}}, color = {191, 0, 0}));

  for i in 1:10 loop
    connect(probeSources[i].port, cpProbes[i].port);
  end for;

  // Energy conservation: for a lumped capacitance with Cp(T)
  //   d(delta_E_state)/dt = m * Cp(T) * dT/dt
  der(delta_E_state) = alCap.mass * alCap.Cp * der(alCap.T);

  // Integrated heat flow through the heat port
  der(Q_integrated) = alCap.port.Q_flow;

  // Difference between state-based energy and integrated port heat
  energy_balance_error = delta_E_state - Q_integrated;

  // Sanity check: energies should agree within a small tolerance
  assert(abs(energy_balance_error) < 1e-4,
    "Al_Heat_Capacitor_1100_Test: energy conservation violation detected.");

  annotation(
    experiment(StartTime = 0, StopTime = 1000, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Verification model for <code>Al_Heat_Capacitor_1100</code>. A 1&nbsp;kg aluminum
        1100 thermal mass is connected to a 300&nbsp;K reservoir through a 1&nbsp;K/W
        thermal resistor. The test integrates both the internal energy change
        <code>m*Cp(T)*dT</code> and the heat flow through the port, and asserts that
        the two are numerically equal, providing an energy-conservation sanity check.
      </p>
    </html>"));
end Al_Heat_Capacitor_1100_Test;
