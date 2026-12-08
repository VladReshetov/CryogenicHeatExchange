// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange.tests;

model Teflon_heat_capacitor_Test
  "Energy-conservation sanity test for Teflon_heat_capacitor"

  import Modelica.Units.SI;

  CryogenicHeatExchange.Teflon_heat_capacitor cap(
    mass = 1,
    initial_temperature = 70)
    annotation(Placement(transformation(extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature hotSide(T = 300)
    annotation(Placement(transformation(origin = {-70, -20}, extent = {{-10, -10}, {10, 10}})));

  Modelica.Thermal.HeatTransfer.Components.ThermalResistor thermalResistor(R = 1)
    annotation(Placement(transformation(origin = {-40, -20}, extent = {{-10, -10}, {10, 10}})));

  SI.Energy delta_E_state(start = 0, fixed = true)
    "Energy change based on m*Cp(T)*dT integration";
  SI.Energy Q_integrated(start = 0, fixed = true)
    "Time-integrated heat flow through the port";

  output SI.Temperature T_final = cap.T "Final capacitor temperature (K)";
  output SI.SpecificHeatCapacity Cp_final = cap.Cp "Final Cp(T) (J/(kg.K))";
  output SI.Energy delta_E_state_final = delta_E_state "Final state-based energy (J)";
  output SI.Energy Q_integrated_final = Q_integrated "Final integrated port energy (J)";
  output Real energy_balance_error "Conservation check: state-based dE - integrated Q";

equation
  connect(hotSide.port, thermalResistor.port_a)
    annotation(Line(points = {{-60, -20}, {-50, -20}}, color = {191, 0, 0}));
  connect(thermalResistor.port_b, cap.port)
    annotation(Line(points = {{-30, -20}, {0, -20}, {0, -10}}, color = {191, 0, 0}));

  der(delta_E_state) = cap.mass * cap.Cp * der(cap.T);
  der(Q_integrated) = cap.port.Q_flow;
  energy_balance_error = delta_E_state - Q_integrated;

  assert(abs(energy_balance_error) < 1e-4,
    "Teflon_heat_capacitor_Test: energy conservation violation detected.");

  annotation(
    experiment(StartTime = 0, StopTime = 1000, Tolerance = 1e-6),
    Documentation(info = "<html>
      <p>
        Verification model for <code>Teflon_heat_capacitor</code>. A 1&nbsp;kg Teflon thermal mass is
        connected to a 300&nbsp;K reservoir through a 1&nbsp;K/W thermal resistor.
      </p>
      <p>
        The test integrates both the internal energy change <code>m*Cp(T)*dT</code> and the heat flow
        through the port, and asserts that the two remain numerically equal.
      </p>
    </html>"));

end Teflon_heat_capacitor_Test;
