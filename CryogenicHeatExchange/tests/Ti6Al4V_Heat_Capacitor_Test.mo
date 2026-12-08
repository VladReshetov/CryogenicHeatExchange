// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Ti6Al4V_Heat_Capacitor_Test
  "Energy-conservation sanity test for Ti6Al4V_Heat_Capacitor"

  import Modelica.Units.SI;

  // Component under test
  CryogenicHeatExchange.Ti6Al4V_Heat_Capacitor cap(
    mass = 1,
    initial_temperature = 70)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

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
  output SI.Temperature T_final = cap.T "Final capacitor temperature (K)";
  output SI.SpecificHeatCapacity Cp_final = cap.Cp "Final Cp(T) (J/(kg.K))";
  output SI.Energy delta_E_state_final = delta_E_state "Final state-based energy (J)";
  output SI.Energy Q_integrated_final = Q_integrated "Final integrated port energy (J)";
  output Real energy_balance_error "Conservation check: state-based dE - integrated Q";
  parameter SI.Temperature sampleTemperatures[6] = {1, 21, 95, 303, 1900, 2000};
  CryogenicHeatExchange.Ti6Al4V_Heat_Capacitor samples[6](each initializeTemperature = false);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature baths[6](T = sampleTemperatures);
  output SI.SpecificHeatCapacity Cp_samples[6] = samples.Cp;
  output SI.Temperature T_samples[6] = samples.T;

equation
  for i in 1:6 loop
    connect(samples[i].port, baths[i].port);
  end for;
  // Physical connections
  connect(hotSide.port, thermalResistor.port_a)
    annotation(Line(points = {{-60, -20}, {-50, -20}}, color = {191, 0, 0}));
  connect(thermalResistor.port_b, cap.port)
    annotation(Line(points = {{-30, -20}, {0, -20}, {0, -10}}, color = {191, 0, 0}));

  // Energy conservation: for a lumped capacitance with Cp(T)
  //   d(delta_E_state)/dt = m * Cp(T) * dT/dt
  der(delta_E_state) = cap.mass * cap.Cp * der(cap.T);

  // Integrated heat flow through the heat port
  der(Q_integrated) = cap.port.Q_flow;

  // Difference between state-based energy and integrated port heat
  energy_balance_error = delta_E_state - Q_integrated;

  // Sanity check: energies should agree within a small tolerance
  assert(abs(energy_balance_error) < 1e-4,
    "Ti6Al4V_Heat_Capacitor_Test: energy conservation violation detected.");

  annotation(
    experiment(StartTime = 0, StopTime = 1000, Interval = 1, Tolerance = 1e-7),
    Documentation(info = "<html>
      <p>
        Verification model for <code>Ti6Al4V_Heat_Capacitor</code>. A 1&nbsp;kg Ti-6Al-4V
        thermal mass is connected to a 300&nbsp;K reservoir through a 1&nbsp;K/W
        thermal resistor.
      </p>
      <p>
        The test integrates both the internal energy change <code>m*Cp(T)*dT</code>
        and the heat flow through the port, and asserts the two are numerically
        equal.
      </p>
    </html>"));

end Ti6Al4V_Heat_Capacitor_Test;
