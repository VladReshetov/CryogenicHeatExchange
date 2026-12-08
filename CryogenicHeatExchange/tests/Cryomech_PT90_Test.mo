within CryogenicHeatExchange.tests;

model Cryomech_PT90_Test "Cooldown test for Cryomech_PT90 (cooling a lumped mass through a contact resistance)"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  // Initial condition and simple load model
  parameter SI.Temperature T_init = 293.15 "Initial temperature of the load thermal mass (K)";
  parameter SI.Temperature T_target = 80 "Target equilibrium cold-head temperature (K)";
  // Parasitic heat load chosen to match the PT90 capacity curve at T_target.
  // (This keeps the equilibrium near T_target; the contact resistor will introduce a small offset.)
  parameter SI.HeatFlowRate Q_load = 90 "Constant parasitic heat load applied to the thermal mass (W)";
  parameter SI.HeatCapacity C_load = 500 "Lumped heat capacity (J/K)";
  parameter SI.ThermalResistance R_contact = 0.01 "Thermal contact resistance (K/W)";
  // Steady-state criterion (requested): |dT/dt| < 0.001 K/min
  parameter Real dT_tol_K_per_min = 0.001 "Steady-state criterion for the load temperature rate";
  CryogenicHeatExchange.Cryomech_PT90 cooler(initial_temperature = T_init) annotation(
    Placement(transformation(origin = {84, 0}, extent = {{-40, -10}, {-60, 10}}, rotation = -0)));
  Modelica.Thermal.HeatTransfer.Components.HeatCapacitor loadCap(C = C_load, T(start = T_init, fixed = true)) annotation(
    Placement(transformation(origin = {10, 18}, extent = {{-60, -10}, {-40, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.FixedHeatFlow heatLoad(Q_flow = Q_load) annotation(
    Placement(transformation(origin = {-66, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Components.ThermalResistor contact(R = R_contact) annotation(
    Placement(transformation(origin = {-8, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Sources.BooleanConstant on_cmd(k = true) annotation(
    Placement(transformation(origin = {76, 0}, extent = {{10, -10}, {-10, 10}}, rotation = -0)));
  Modelica.Blocks.Sources.BooleanConstant off_cmd(k = false);
  CryogenicHeatExchange.Cryomech_PT90 sample32_0001;
  CryogenicHeatExchange.Cryomech_PT90 sample50;
  CryogenicHeatExchange.Cryomech_PT90 sample60;
  CryogenicHeatExchange.Cryomech_PT90 sample70;
  CryogenicHeatExchange.Cryomech_PT90 sample80;
  CryogenicHeatExchange.Cryomech_PT90 sample100;
  CryogenicHeatExchange.Cryomech_PT90 sample150;
  CryogenicHeatExchange.Cryomech_PT90 sample200;
  CryogenicHeatExchange.Cryomech_PT90 sample250;
  CryogenicHeatExchange.Cryomech_PT90 sample293_15;
  CryogenicHeatExchange.Cryomech_PT90 sample320;
  CryogenicHeatExchange.Cryomech_PT90 sample330;
  CryogenicHeatExchange.Cryomech_PT90 sampleOff;
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz30(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz33(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz35(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz40(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz45(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz50(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz55(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz60(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz65(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz70(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz75(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz80(driveFrequency = 50);
  CryogenicHeatExchange.Cryomech_PT90 sample50Hz100(driveFrequency = 50);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath32_0001(T = 32.0001);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50(T = 50);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath60(T = 60);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath70(T = 70);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath80(T = 80);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath100(T = 100);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath150(T = 150);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath200(T = 200);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath250(T = 250);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath293_15(T = 293.15);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath320(T = 320);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath330(T = 330);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bathOff(T = 80);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz30(T = 30);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz33(T = 33);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz35(T = 35);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz40(T = 40);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz45(T = 45);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz50(T = 50);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz55(T = 55);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz60(T = 60);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz65(T = 65);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz70(T = 70);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz75(T = 75);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz80(T = 80);
  Modelica.Thermal.HeatTransfer.Sources.FixedTemperature bath50Hz100(T = 100);
  // Outputs for Python CSV parsing
  output SI.Temperature T_load = loadCap.T "Load temperature (K)";
  output SI.Temperature T_coldHead = cooler.T "Cold-head temperature (K)";
  output SI.HeatFlowRate Q_cooler = cooler.port.Q_flow "Cooler heat flow (W, positive into cooler)";
  output SI.HeatFlowRate Q_32_0001 = sample32_0001.port.Q_flow;
  output SI.HeatFlowRate Q_50 = sample50.port.Q_flow;
  output SI.HeatFlowRate Q_60 = sample60.port.Q_flow;
  output SI.HeatFlowRate Q_70 = sample70.port.Q_flow;
  output SI.HeatFlowRate Q_80 = sample80.port.Q_flow;
  output SI.HeatFlowRate Q_100 = sample100.port.Q_flow;
  output SI.HeatFlowRate Q_150 = sample150.port.Q_flow;
  output SI.HeatFlowRate Q_200 = sample200.port.Q_flow;
  output SI.HeatFlowRate Q_250 = sample250.port.Q_flow;
  output SI.HeatFlowRate Q_293_15 = sample293_15.port.Q_flow;
  output SI.HeatFlowRate Q_320 = sample320.port.Q_flow;
  output SI.HeatFlowRate Q_330 = sample330.port.Q_flow;
  output SI.HeatFlowRate Q_off = sampleOff.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_30 = sample50Hz30.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_33 = sample50Hz33.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_35 = sample50Hz35.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_40 = sample50Hz40.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_45 = sample50Hz45.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_50 = sample50Hz50.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_55 = sample50Hz55.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_60 = sample50Hz60.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_65 = sample50Hz65.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_70 = sample50Hz70.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_75 = sample50Hz75.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_80 = sample50Hz80.port.Q_flow;
  output SI.HeatFlowRate Q_50Hz_100 = sample50Hz100.port.Q_flow;
  output Real dTdt_load(unit = "K/s") "Load temperature rate (K/s)";
  output Real abs_dTdt_load_K_per_min(unit = "K/min") "|dT/dt| (K/min)";
equation
  dTdt_load = der(loadCap.T);
  abs_dTdt_load_K_per_min = abs(dTdt_load)*60;
  connect(heatLoad.port, loadCap.port) annotation(
    Line(points = {{-56, 0}, {-51, 0}, {-51, 8}, {-40, 8}}, color = {191, 0, 0}));
  connect(loadCap.port, contact.port_a) annotation(
    Line(points = {{-40, 8}, {-29, 8}, {-29, 0}, {-18, 0}}, color = {191, 0, 0}));
  connect(contact.port_b, cooler.port) annotation(
    Line(points = {{2, 0}, {24, 0}}, color = {191, 0, 0}));
  connect(on_cmd.y, cooler.On_Off) annotation(
    Line(points = {{65, 0}, {46, 0}}, color = {255, 0, 255}));
  connect(bath32_0001.port, sample32_0001.port);
  connect(bath50.port, sample50.port);
  connect(bath60.port, sample60.port);
  connect(bath70.port, sample70.port);
  connect(bath80.port, sample80.port);
  connect(bath100.port, sample100.port);
  connect(bath150.port, sample150.port);
  connect(bath200.port, sample200.port);
  connect(bath250.port, sample250.port);
  connect(bath293_15.port, sample293_15.port);
  connect(bath320.port, sample320.port);
  connect(bath330.port, sample330.port);
  connect(bathOff.port, sampleOff.port);
  connect(bath50Hz30.port, sample50Hz30.port);
  connect(bath50Hz33.port, sample50Hz33.port);
  connect(bath50Hz35.port, sample50Hz35.port);
  connect(bath50Hz40.port, sample50Hz40.port);
  connect(bath50Hz45.port, sample50Hz45.port);
  connect(bath50Hz50.port, sample50Hz50.port);
  connect(bath50Hz55.port, sample50Hz55.port);
  connect(bath50Hz60.port, sample50Hz60.port);
  connect(bath50Hz65.port, sample50Hz65.port);
  connect(bath50Hz70.port, sample50Hz70.port);
  connect(bath50Hz75.port, sample50Hz75.port);
  connect(bath50Hz80.port, sample50Hz80.port);
  connect(bath50Hz100.port, sample50Hz100.port);
  connect(on_cmd.y, sample32_0001.On_Off);
  connect(on_cmd.y, sample50.On_Off);
  connect(on_cmd.y, sample60.On_Off);
  connect(on_cmd.y, sample70.On_Off);
  connect(on_cmd.y, sample80.On_Off);
  connect(on_cmd.y, sample100.On_Off);
  connect(on_cmd.y, sample150.On_Off);
  connect(on_cmd.y, sample200.On_Off);
  connect(on_cmd.y, sample250.On_Off);
  connect(on_cmd.y, sample293_15.On_Off);
  connect(on_cmd.y, sample320.On_Off);
  connect(on_cmd.y, sample330.On_Off);
  connect(off_cmd.y, sampleOff.On_Off);
  connect(on_cmd.y, sample50Hz30.On_Off);
  connect(on_cmd.y, sample50Hz33.On_Off);
  connect(on_cmd.y, sample50Hz35.On_Off);
  connect(on_cmd.y, sample50Hz40.On_Off);
  connect(on_cmd.y, sample50Hz45.On_Off);
  connect(on_cmd.y, sample50Hz50.On_Off);
  connect(on_cmd.y, sample50Hz55.On_Off);
  connect(on_cmd.y, sample50Hz60.On_Off);
  connect(on_cmd.y, sample50Hz65.On_Off);
  connect(on_cmd.y, sample50Hz70.On_Off);
  connect(on_cmd.y, sample50Hz75.On_Off);
  connect(on_cmd.y, sample50Hz80.On_Off);
  connect(on_cmd.y, sample50Hz100.On_Off);
  annotation(
    experiment(StartTime = 0, StopTime = 20000, Interval = 40, Tolerance = 1e-7),
    Documentation(info = "<html>
      <p>
        Verification model for <code>CryogenicHeatExchange.Cryomech_PT90</code> using a simple cool-down
        scenario:
      </p>
      <ul>
        <li>A lumped thermal mass (Modelica <code>HeatCapacitor</code>) starts at <code>T_init</code>.</li>
        <li>The cryocooler is enabled from the start and connected through a finite contact resistance
            (<code>ThermalResistor</code>).</li>
        <li>A constant parasitic heat load <code>Q_load</code> is injected into the mass.</li>
        <li><code>Q_load</code> is chosen as the PT90 cooling-capacity curve evaluated at <code>T_target</code>, so the
            model should settle near <code>T_target</code> (with a small offset across <code>R_contact</code>).</li>
        <li>The Python test checks that the final temperature rate satisfies
            <code>|dT/dt| &lt; dT_tol_K_per_min</code> (K/min).</li>
         <li>Fixed-temperature samples verify the 60 Hz curve, all supplied 50 Hz points, above-80 K scaling, the constant branch above 320 K, and disabled operation.</li>
      </ul>
    </html>"));
end Cryomech_PT90_Test;
