within CryogenicHeatExchange;

model CaF2_Conductor "Temperature-dependent 1D heat conductor for calcium fluoride"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;
  extends Element1D;
  parameter SI.Area A(min = 0, displayUnit = "mm2") "Conductor cross-sectional area";
  parameter SI.Length length(min = 0, displayUnit = "mm") "Conductor length (distance between port_a and port_b)";
  final parameter SI.Temperature T_min_data = 30 "Lower temperature limit of the conductivity data";
  final parameter SI.Temperature T_max_operating = 350 "Maximum operating temperature";
  SI.Temperature T_mean(start = 200, min = 0.01, max = 350) "Average temperature between ports";
  SI.TemperatureDifference deltaT "Temperature difference (port_a.T - port_b.T)";
  SI.ThermalConductivity k_CaF2 "Span-averaged thermal conductivity between ports";
  SI.ThermalConductance G "Effective conductance from the span-integrated conductivity";
protected
  function buildIntegralTable
    input SI.Temperature temperatures[:];
    input SI.ThermalConductivity conductivities[:];
    output Real cumulative[size(temperatures, 1)](each unit = "W/m");
  algorithm
    cumulative[1] := 0;
    for index in 1:size(temperatures, 1) - 1 loop
      cumulative[index + 1] := cumulative[index] + 0.5*(conductivities[index] + conductivities[index + 1])*(temperatures[index + 1] - temperatures[index]);
    end for;
  end buildIntegralTable;
  function conductivityPrimitive
    input SI.Temperature temperature;
    input SI.Temperature temperatures[:];
    input SI.ThermalConductivity conductivities[:];
    input Real cumulative[size(temperatures, 1)](each unit = "W/m");
    output Real integral(unit = "W/m");
  protected
    Integer lowerIndex;
    Integer upperIndex;
    Integer middleIndex;
    SI.TemperatureDifference offset;
  algorithm
    if temperature <= temperatures[1] then
      integral := conductivities[1]*(temperature - temperatures[1]);
    elseif temperature >= temperatures[size(temperatures, 1)] then
      integral := cumulative[size(temperatures, 1)] + conductivities[size(conductivities, 1)]*(temperature - temperatures[size(temperatures, 1)]);
    else
      lowerIndex := 1;
      upperIndex := size(temperatures, 1);
      while upperIndex - lowerIndex > 1 loop
        middleIndex := div(lowerIndex + upperIndex, 2);
        if temperature >= temperatures[middleIndex] then
          lowerIndex := middleIndex;
        else
          upperIndex := middleIndex;
        end if;
      end while;
      offset := temperature - temperatures[lowerIndex];
      integral := cumulative[lowerIndex] + conductivities[lowerIndex]*offset + 0.5*(conductivities[lowerIndex + 1] - conductivities[lowerIndex])/(temperatures[lowerIndex + 1] - temperatures[lowerIndex])*offset^2;
    end if;
  end conductivityPrimitive;
  function interpolateConductivity
    input SI.Temperature temperature;
    input SI.Temperature temperatures[:];
    input SI.ThermalConductivity conductivities[:];
    output SI.ThermalConductivity conductivity;
  protected
    Integer lowerIndex;
    Integer upperIndex;
    Integer middleIndex;
  algorithm
    lowerIndex := 1;
    upperIndex := size(temperatures, 1);
    while upperIndex - lowerIndex > 1 loop
      middleIndex := div(lowerIndex + upperIndex, 2);
      if temperature >= temperatures[middleIndex] then
        lowerIndex := middleIndex;
      else
        upperIndex := middleIndex;
      end if;
    end while;
    conductivity := conductivities[lowerIndex] + (conductivities[lowerIndex + 1] - conductivities[lowerIndex])*(temperature - temperatures[lowerIndex])/(temperatures[lowerIndex + 1] - temperatures[lowerIndex]);
  end interpolateConductivity;
  final parameter Integer n_data = 59;
  final parameter SI.Temperature T_data[n_data] = {30, 35, 40, 45, 50, 55, 60, 65, 70, 75, 80, 85, 88, 90, 95, 100, 105, 110, 115, 120, 125, 130, 135, 140, 145, 150, 155, 160, 165, 170, 175, 180, 185, 190, 195, 200, 205, 210, 215, 220, 225, 230, 235, 240, 245, 250, 255, 260, 265, 270, 275, 280, 285, 290, 295, 300, 320, 325, 350};
  final parameter SI.ThermalConductivity k_data[n_data] = {338.5797, 264.6102, 213.6665, 177.1447, 150.0857, 129.4333, 113.1328, 99.8948, 88.9005, 79.6061, 71.6364, 64.7239, 61, 58.6729, 53.3573, 48.6948, 44.6073, 41.0222, 37.874, 35.1052, 32.6655, 30.5116, 28.606, 26.9167, 25.4162, 24.0809, 22.8907, 21.8282, 20.8784, 20.0285, 19.2675, 18.5857, 17.9748, 17.4276, 16.9379, 16.5, 16.1088, 15.7576, 15.4404, 15.1522, 14.8886, 14.646, 14.4212, 14.2117, 14.0149, 13.829, 13.6522, 13.483, 13.32, 13.1621, 13.0084, 12.858, 12.71, 12.5639, 12.4191, 12.2751, 11.7, 11.5551, 10.8332};
  final parameter Real k_integral_data[n_data](each unit = "W/m") = buildIntegralTable(T_data, k_data);
  SI.Temperature T_eval "Temperature used for evaluating k";
  Real conductivity_integral(unit = "W/m") "Integral of conductivity over the boundary-temperature span";
equation
  deltaT = port_a.T - port_b.T;
  T_mean = (port_a.T + port_b.T)/2;
  assert(noEvent(length > 0), "CaF2_Conductor: parameter length must be > 0 m.");
  assert(noEvent(A > 0), "CaF2_Conductor: parameter A must be > 0 m2.");
  assert(noEvent(port_a.T > 0 and port_b.T > 0), "CaF2_Conductor: boundary temperatures must be > 0 K.", AssertionLevel.error);
  assert(noEvent(port_a.T <= T_max_operating and port_b.T <= T_max_operating), "CaF2_Conductor: both boundary temperatures must not exceed 350 K.", AssertionLevel.error);
  assert(noEvent(port_a.T >= T_min_data and port_b.T >= T_min_data), "CaF2_Conductor: a boundary temperature is below the 30 K lower limit of the conductivity data; endpoint values are held.", AssertionLevel.warning);
  T_eval = noEvent(min(max(T_mean, T_min_data), T_max_operating));
  conductivity_integral = conductivityPrimitive(port_a.T, T_data, k_data, k_integral_data) - conductivityPrimitive(port_b.T, T_data, k_data, k_integral_data);
  k_CaF2 = if noEvent(deltaT == 0) then interpolateConductivity(T_eval, T_data, k_data) else conductivity_integral/deltaT;
  assert(noEvent(k_CaF2 > 0), "CaF2_Conductor: computed conductivity must be > 0 W/(m.K).");
  G = k_CaF2*A/length;
  Q_flow = conductivity_integral*A/length;
  annotation(
    Icon(coordinateSystem(initialScale = 0.1), graphics = {Text(origin = {-1, 42}, textColor = {52, 152, 219}, extent = {{-96, 55}, {98, 32}}, textString = "%name"), Text(origin = {-3, -59}, textColor = {52, 152, 219}, extent = {{-76, 8}, {78, -25}}, textString = "A=%A\nL=%length"), Line(origin = {-73.1, -18.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Rectangle(lineColor = {52, 152, 219}, fillColor = {228, 239, 245}, fillPattern = FillPattern.Solid, lineThickness = 3, extent = {{-100, 100}, {100, -100}}, radius = 20), Line(origin = {-73.1, -42.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6), Line(origin = {-73.1, -66.1}, points = {{13.0996, 42.0996}, {125.1, 42.0996}}, color = {220, 220, 220}, thickness = 6, arrow = {Arrow.None, Arrow.Filled}, arrowSize = 6)}),
    Documentation(info = "<html><body><p>One-dimensional calcium fluoride conductor using piecewise-linear interpolation of the supplied calibrated lattice-conductivity table.</p>
      <h4>Model</h4>
      <p>Heat flow integrates conductivity along the boundary-temperature interval: <code>Q_flow = A/length * integral(k(T), T=port_b.T..port_a.T)</code>. <code>k_CaF2</code> is the span-averaged conductivity and <code>G = k_CaF2*A/length</code>; for equal boundary temperatures it is the table-interpolated value at that temperature. <code>T_mean</code> is provided as a diagnostic.</p>
      <h4>Connectors and key parameters</h4>
      <p><code>port_a</code> and <code>port_b</code> are the conductor ends. <code>A</code> is cross-sectional area, <code>length</code> is the distance between ports, <code>k_CaF2</code> is the evaluated conductivity, and <code>G</code> is the resulting conductance.</p>
      <h4>Validity range</h4>
      <p>The tabulated data cover 30–350 K. Either boundary above 350 K is an error. Below 30 K the endpoint conductivity is held for the out-of-range part of the integral and a warning is issued.</p>
      <h4>References</h4>
      <ul>
        <li>Qi, Y.-Y. et al., “Lattice dynamics and thermal conductivity of calcium fluoride via first-principles investigation,” <i>Journal of Applied Physics</i>, 119(9), 095103 (2016), <a href=\"https://doi.org/10.1063/1.4942841\">doi:10.1063/1.4942841</a>.</li>
        <li>Corning Incorporated, <i>Calcium Fluoride (CaF2) Optical Material Product Information / Specification Sheet</i>, H0607; conductivity points available from <a href=\"https://lightmachinery.com/media/1542/h0607_caf2_product_sheet.pdf\">LightMachinery</a>.</li>
        <li>Calibrated table and derivation: <code>CaF2_thermal_conductivity_Corning_calibrated-v2.csv</code> and <code>CaF2 Thermal Conductivity.md</code> in the project reference materials.</li>
      </ul>
    </body></html>"));
end CaF2_Conductor;
