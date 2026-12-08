// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Zerodur_Heat_Capacitor_Test
  "Energy-conservation sanity test for Zerodur_Heat_Capacitor"

  import Modelica.Units.SI;

  // Component under test
  CryogenicHeatExchange.Zerodur_Heat_Capacitor cap(
    mass = 1,
    initial_temperature = 70)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  parameter SI.Temperature probeTemperatures[12] = {1.99, 2, 4.679, 4.68, 18.719, 18.72, 71.499, 71.50, 313.999, 314, 1000, 1000.01};
  CryogenicHeatExchange.Zerodur_Heat_Capacitor cpProbes[12](initial_temperature = probeTemperatures);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature probeSources[12](T = probeTemperatures);

  // Boundary: fixed hot temperature coupled via a finite thermal resistance
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = 300)
    annotation(Placement(transformation(origin = {-70, -20}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Components.ThermalResistor thermalResistor(R = 1)
    annotation(Placement(transformation(origin = {-40, -20}, extent = {{-10, -10}, {10, 10}})));

  // Energy tracking
  SI.Energy delta_E_state(start = 0, fixed = true)
    "Energy change based on m*Cp*dT integration";
  SI.Energy Q_integrated(start = 0, fixed = true)
    "Time-integrated heat flow through the port";

  // Exposed outputs for CSV parsing
  output SI.Temperature T_final = cap.T "Final capacitor temperature (K)";
  output SI.SpecificHeatCapacity Cp_final = cap.Cp "Cp(T) (J/(kg.K))";
  output SI.SpecificHeatCapacity Cp_probes[12] = cpProbes.Cp "Cp at branch and validity-bound probes (J/(kg.K))";
  output SI.Energy delta_E_state_final = delta_E_state "Final state-based energy (J)";
  output SI.Energy Q_integrated_final = Q_integrated "Final integrated port energy (J)";
  output Real energy_balance_error "Conservation check: state-based dE - integrated Q";

equation
  for i in 1:12 loop
    connect(probeSources[i].port, cpProbes[i].port);
  end for;

  // Physical connections
  connect(hotSide.port, thermalResistor.port_a)
    annotation(Line(points = {{-60, -20}, {-50, -20}}, color = {191, 0, 0}));
  connect(thermalResistor.port_b, cap.port)
    annotation(Line(points = {{-30, -20}, {0, -20}, {0, -10}}, color = {191, 0, 0}));

  // Energy conservation: for a lumped capacitance with temperature-dependent Cp
  der(delta_E_state) = cap.mass * cap.Cp * der(cap.T);

  // Integrated heat flow through the heat port
  der(Q_integrated) = cap.port.Q_flow;

  // Difference between state-based energy and integrated port heat
  energy_balance_error = delta_E_state - Q_integrated;

  // Sanity check: energies should agree within a small tolerance
  assert(abs(energy_balance_error) < 1e-4,
    "Zerodur_Heat_Capacitor_Test: energy conservation violation detected.");

  annotation(
    experiment(StartTime = 0, StopTime = 1000, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Verification model for <code>Zerodur_Heat_Capacitor</code>. A 1&nbsp;kg Zerodur
        thermal mass is connected to a 300&nbsp;K reservoir through a 1&nbsp;K/W
        thermal resistor.
      </p>
      <p>
        The test integrates both the internal energy change <code>m*Cp(T)*dT</code>
        and the heat flow through the port, and asserts the two are numerically
        equal.
      </p>
    </html>"));

end Zerodur_Heat_Capacitor_Test;
