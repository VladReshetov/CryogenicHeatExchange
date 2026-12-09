// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Indium_Heat_Capacitor_Test "Specific-heat and energy-balance test for Indium_Heat_Capacitor"
  import Modelica.Units.SI;
  CryogenicHeatExchange.Indium_Heat_Capacitor cap(
    mass = 1,
    initial_temperature = 70)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = 125)
    annotation(Placement(transformation(origin = {-70, -20}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Components.ThermalResistor thermalResistor(R = 1)
    annotation(Placement(transformation(origin = {-40, -20}, extent = {{-10, -10}, {10, 10}})));
  SI.Energy delta_E_state(start = 0, fixed = true) "Integrated state-based energy change";
  SI.Energy Q_integrated(start = 0, fixed = true) "Integrated heat flow through the port";
  output SI.Temperature T_final = cap.T "Final capacitor temperature";
  output SI.SpecificHeatCapacity Cp_final = cap.Cp "Final specific heat capacity";
  output SI.Energy delta_E_state_final = delta_E_state "Final state-based energy change";
  output SI.Energy Q_integrated_final = Q_integrated "Final heat input through the port";
  output SI.Energy energy_balance_error "Difference between state-based energy and integrated port heat";
  CryogenicHeatExchange.Indium_Heat_Capacitor externalInit(initial_temperature = 70, initializeTemperature = false);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature externalBath(T = 90);
  output SI.Temperature T_external = externalInit.T "Temperature supplied by the connected boundary";
  parameter SI.Temperature T_samples[6] = {4, 20, 50, 100, 200, 295} "Temperatures used to check the specific heat fit";
  CryogenicHeatExchange.Indium_Heat_Capacitor cp_samples[6](each initializeTemperature = false);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature cp_baths[6](T = T_samples);
  output SI.SpecificHeatCapacity Cp_samples_sim[6] "Specific heat values at the sample temperatures";
equation
  connect(externalInit.port, externalBath.port);
  for index in 1:6 loop
    connect(cp_samples[index].port, cp_baths[index].port);
    Cp_samples_sim[index] = cp_samples[index].Cp;
  end for;
  connect(hotSide.port, thermalResistor.port_a)
    annotation(Line(points = {{-60, -20}, {-50, -20}}, color = {191, 0, 0}));
  connect(thermalResistor.port_b, cap.port)
    annotation(Line(points = {{-30, -20}, {0, -20}, {0, -10}}, color = {191, 0, 0}));
  der(delta_E_state) = cap.mass*cap.Cp*der(cap.T);
  der(Q_integrated) = cap.port.Q_flow;
  energy_balance_error = delta_E_state - Q_integrated;
  assert(abs(energy_balance_error) < 1e-4, "Indium_Heat_Capacitor_Test: energy conservation violation detected.");
  annotation(
    experiment(StartTime = 0, StopTime = 300, Interval = 1, Tolerance = 1e-7),
    Documentation(info = "<html><p>Verification model for <code>Indium_Heat_Capacitor</code>. A 1 kg indium thermal mass starts at 70 K and is connected to a 125 K reservoir through a 1 K/W thermal resistor. Fixed-temperature probes check the specific-heat equation from 4 K to 295 K, and an externally supplied boundary temperature checks initialization with <code>initializeTemperature=false</code>.</p><p>The model integrates the internal energy change <code>mass * Cp(T) * der(T)</code> and the heat flow through the port, and asserts that they agree.</p></html>"));
end Indium_Heat_Capacitor_Test;
