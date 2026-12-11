// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model CaF2_Heat_Capacitor_Test "Specific-heat, energy-balance, and initialization test for CaF2_Heat_Capacitor"
  import Modelica.Units.SI;
  CryogenicHeatExchange.CaF2_Heat_Capacitor cap(mass = 1, initial_temperature = 70)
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
  CryogenicHeatExchange.CaF2_Heat_Capacitor externalInit(initial_temperature = 70, initializeTemperature = false);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature externalBath(T = 90);
  output SI.Temperature T_external = externalInit.T "Temperature supplied by the connected boundary";
  parameter SI.Temperature T_samples[66] = {30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 85.32, 90, 95, 100, 104.51, 105, 110, 115, 120, 125, 130, 135, 140, 145, 150, 155, 160, 165, 170, 175, 180, 185, 186, 190, 195, 200, 205, 210, 215, 216.4, 220, 225, 230, 235, 240, 245, 250, 255, 260, 265, 270, 275, 276, 280, 285, 290, 295, 296.5, 300, 310, 320, 330, 340, 350} "Every tabulated temperature for Cp parity checks";
  CryogenicHeatExchange.CaF2_Heat_Capacitor cp_samples[66](each initializeTemperature = false);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature cp_baths[66](T = T_samples);
  output SI.SpecificHeatCapacity Cp_samples_sim[66] "Specific heat values at every table temperature";
equation
  connect(externalInit.port, externalBath.port);
  for index in 1:66 loop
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
  assert(abs(energy_balance_error) < 1e-4, "CaF2_Heat_Capacitor_Test: energy conservation violation detected.");
  annotation(
    experiment(StartTime = 0, StopTime = 300, Interval = 1, Tolerance = 1e-9),
    Documentation(info = "<html><p>Verification model for <code>CaF2_Heat_Capacitor</code>. A 1 kg calcium fluoride thermal mass starts at 70 K and is heated through a 1 K/W resistor from a 125 K reservoir. Fixed-temperature probes check every tabulated value from 30 K through the 350 K operating limit; a boundary-driven instance checks initialization with <code>initializeTemperature=false</code>.</p><p>The model integrates <code>mass * Cp(T) * der(T)</code> and the heat-port flow and asserts energy conservation.</p></html>"));
end CaF2_Heat_Capacitor_Test;
