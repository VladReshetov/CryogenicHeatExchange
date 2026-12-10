within CryogenicHeatExchange;

model CaF2_Heat_Capacitor "Lumped calcium fluoride thermal mass with tabulated Cp(T)"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  parameter SI.Mass mass = 1.0 "Mass of the calcium fluoride component" annotation(
    Dialog(tab = "Component", group = "Component"));
  parameter SI.Temperature initial_temperature = 293.15 "Initial temperature for prescribed initialization" annotation(
    Dialog(tab = "Component", group = "Initialization"));
  parameter Boolean initializeTemperature = true "Prescribe the initial temperature during initialization" annotation(
    Dialog(tab = "Component", group = "Initialization"));
  final parameter SI.Temperature T_min_data = 30 "Lower temperature limit of the specific heat data";
  final parameter SI.Temperature T_max_operating = 350 "Maximum operating temperature";
  SI.Temperature T(start = initial_temperature, stateSelect = StateSelect.prefer) "Temperature of the component";
  Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a port "Thermal connection to the calcium fluoride component" annotation(
    Placement(visible = true, transformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90), iconTransformation(origin = {0, -100}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));
  SI.SpecificHeatCapacity Cp "Specific heat capacity evaluated at the clamped temperature";
protected
  final parameter Integer n_data = 63;
  final parameter SI.Temperature T_data[n_data] = {30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 85.32, 90, 95, 100, 104.51, 105, 110, 115, 120, 125, 130, 135, 140, 145, 150, 155, 160, 165, 170, 175, 180, 185, 186, 190, 195, 200, 205, 210, 215, 216.4, 220, 225, 230, 235, 240, 245, 250, 255, 260, 265, 270, 275, 276, 280, 285, 290, 295, 296.5, 300, 325, 350};
  final parameter SI.SpecificHeatCapacity Cp_data[n_data] = {16.87, 26.75, 39.78, 56.14, 75.82, 98.6, 124.06, 151.69, 180.93, 211.23, 242.06, 272.99, 274.96, 303.64, 333.73, 363.02, 388.62, 391.35, 418.61, 444.72, 469.65, 493.39, 515.94, 537.32, 557.58, 576.76, 594.89, 612.04, 628.25, 643.57, 658.05, 671.75, 684.71, 696.97, 699.34, 708.58, 719.58, 730, 739.89, 749.27, 758.18, 760.59, 766.65, 774.7, 782.37, 789.66, 796.62, 803.26, 809.59, 815.63, 821.42, 826.94, 832.24, 837.31, 838.29, 842.16, 846.83, 851.3, 855.59, 856.85, 859.72, 878.16, 893.58};
  SI.Temperature T_eval "Temperature used for evaluating Cp";
  Integer tableIndex "Index of the bracketing specific-heat table interval";
initial equation
  if initializeTemperature then
    T = initial_temperature;
  end if;
equation
  T = port.T;
  assert(mass > 0, "Parameter mass must be > 0 kg.");
  assert(initial_temperature > 0 and initial_temperature <= T_max_operating, "CaF2_Heat_Capacitor: initial_temperature must be > 0 K and no greater than 350 K.");
  assert(noEvent(T <= T_max_operating), "CaF2_Heat_Capacitor: operating temperature must not exceed 350 K.", AssertionLevel.error);
  T_eval = noEvent(min(max(T, T_min_data), T_max_operating));
  tableIndex = min(n_data - 1, max(1, sum(if noEvent(T_eval >= T_data[i]) then 1 else 0 for i in 1:n_data)));
  Cp = Cp_data[tableIndex] + (Cp_data[tableIndex + 1] - Cp_data[tableIndex])*(T_eval - T_data[tableIndex])/(T_data[tableIndex + 1] - T_data[tableIndex]);
  assert(noEvent(Cp > 0), "CaF2_Heat_Capacitor: computed Cp must be > 0 J/(kg.K).");
  mass*Cp*der(T) = port.Q_flow;
  assert(noEvent(T >= T_min_data), "CaF2_Heat_Capacitor: temperature is below the 30 K lower limit of the specific-heat data; endpoint values are held.", AssertionLevel.warning);
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-8, -14}, textColor = {52, 152, 219}, extent = {{-129, 121}, {131, 70}}, textString = "%name"), Text(origin = {-8, -62}, textColor = {52, 152, 219}, extent = {{-69, 7}, {71, -24}}, textString = "m=%mass"), Ellipse(origin = {0, -40}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Ellipse(origin = {0, 38}, lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{44, -16}, {-44, 16}}), Line(origin = {30.9, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {52, 152, 219}, thickness = 3), Line(origin = {-57.1, -4.1}, points = {{13.0996, 42.0996}, {13.0996, -35.9004}}, color = {52, 152, 219}, thickness = 3), Rectangle(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Ellipse(origin = {0, -9}, lineColor = {52, 152, 219}, fillColor = {52, 152, 219}, pattern = LinePattern.None, fillPattern = FillPattern.Solid, extent = {{-28, 27}, {28, -27}})}),
    Documentation(info = "<html><head></head><body><p>Lumped calcium fluoride thermal mass using the calibrated tabulated isobaric specific heat capacity <code>Cp(T)</code>.</p>
      <h4>Model</h4>
      <p>The component temperature equals <code>port.T</code>, and its energy balance is <code>mass * Cp * der(T) = port.Q_flow</code>. Positive heat flow enters the component. The tabulated values are linearly interpolated; source values in J/(g.K) are converted to J/(kg.K).</p>
      <h4>Connectors and key parameters</h4>
      <p><code>port</code> connects the thermal mass to the surrounding network. <code>mass</code> sets the component mass. <code>initial_temperature</code> supplies the initial state when <code>initializeTemperature</code> is true; disable it when initialization is supplied externally. <code>Cp</code> reports the evaluated specific heat.</p>
      <h4>Validity range</h4>
      <p>The tabulated data cover 30–350 K. Operation above 350 K is an error. Below 30 K the evaluation is held at the 30 K endpoint and a warning is issued. The derivation notes identify the original 104.51 K Corning datasheet value as anomalous and exclude it from regression; the CSV entry at that temperature is the calibrated model value.</p>
      <h4>Accuracy</h4>
      <p>The supplied calibration notes report a Debye-temperature fit to selected Corning data and a model residual within 0.005 J/(g.K) for the listed calibration points; this is not an uncertainty statement for all temperatures.</p>
      <h4>References</h4>
      <ul>
        <li>Qi, Y.-Y. et al., “Lattice dynamics and thermal conductivity of calcium fluoride via first-principles investigation,” <i>Journal of Applied Physics</i>, 119(9), 095103 (2016), <a href=\"https://doi.org/10.1063/1.4942841\">doi:10.1063/1.4942841</a>.</li>
        <li>Corning Incorporated, <i>Calcium Fluoride (CaF2) Optical Material Product Information / Specification Sheet</i>, H0607; specific-heat points available from <a href=\"https://lightmachinery.com/media/1542/h0607_caf2_product_sheet.pdf\">LightMachinery</a>.</li>
      </ul>
    </body></html>"));
end CaF2_Heat_Capacitor;
