// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model ZnSe_Heat_Capacitor_Test
  "Energy-conservation sanity test for ZnSe_Heat_Capacitor"

  import Modelica.Units.SI;

  // Component under test
  CryogenicHeatExchange.ZnSe_Heat_Capacitor cap(
    mass = 1,
    initial_temperature = 70)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  CryogenicHeatExchange.ZnSe_Heat_Capacitor cpProbe20(
    initial_temperature = 20,
    initializeTemperature = false);
  CryogenicHeatExchange.ZnSe_Heat_Capacitor cpProbeBelowTransition(
    initial_temperature = 299.999,
    initializeTemperature = false);
  CryogenicHeatExchange.ZnSe_Heat_Capacitor cpProbeAtTransition(
    initial_temperature = 300,
    initializeTemperature = false);
  CryogenicHeatExchange.ZnSe_Heat_Capacitor cpProbe1300(
    initial_temperature = 1300,
    initializeTemperature = false);

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature source20(T = 20);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature sourceBelowTransition(T = 299.999);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature sourceAtTransition(T = 300);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature source1300(T = 1300);

  // Boundary: fixed hot temperature coupled via a finite thermal resistance
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = 330)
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
  output SI.SpecificHeatCapacity Cp_final = cap.Cp "Final Cp(T_eval) (J/(kg.K))";
  output SI.Energy delta_E_state_final = delta_E_state "Final state-based energy (J)";
  output SI.Energy Q_integrated_final = Q_integrated "Final integrated port energy (J)";
  output Real energy_balance_error "Conservation check: state-based dE - integrated Q";
  output SI.SpecificHeatCapacity Cp_20 = cpProbe20.Cp;
  output SI.SpecificHeatCapacity Cp_below_transition = cpProbeBelowTransition.Cp;
  output SI.SpecificHeatCapacity Cp_at_transition = cpProbeAtTransition.Cp;
  output SI.SpecificHeatCapacity Cp_1300 = cpProbe1300.Cp;

equation
  // Physical connections
  connect(hotSide.port, thermalResistor.port_a)
    annotation(Line(points = {{-60, -20}, {-50, -20}}, color = {191, 0, 0}));
  connect(thermalResistor.port_b, cap.port)
    annotation(Line(points = {{-30, -20}, {0, -20}, {0, -10}}, color = {191, 0, 0}));
  connect(source20.port, cpProbe20.port);
  connect(sourceBelowTransition.port, cpProbeBelowTransition.port);
  connect(sourceAtTransition.port, cpProbeAtTransition.port);
  connect(source1300.port, cpProbe1300.port);

  // Energy conservation: for a lumped capacitance with Cp(T)
  der(delta_E_state) = cap.mass * cap.Cp * der(cap.T);

  // Integrated heat flow through the heat port
  der(Q_integrated) = cap.port.Q_flow;

  // Difference between state-based energy and integrated port heat
  energy_balance_error = delta_E_state - Q_integrated;

  // Sanity check: energies should agree within a small tolerance
  assert(abs(energy_balance_error) < 1e-4,
    "ZnSe_Heat_Capacitor_Test: energy conservation violation detected.");

  annotation(
    experiment(StartTime = 0, StopTime = 1000, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Verification model for <code>ZnSe_Heat_Capacitor</code>. A 1&nbsp;kg ZnSe
        thermal mass is connected to a 330&nbsp;K reservoir through a 1&nbsp;K/W
        thermal resistor.
      </p>
      <p>
        The test integrates both the internal energy change <code>m*Cp(T)*dT</code>
        and the heat flow through the port, and asserts the two are numerically
        equal.
      </p>
    </html>"));

end ZnSe_Heat_Capacitor_Test;
