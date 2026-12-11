model Simple_Cryogenic_System_01
  CryogenicHeatExchange.Cryomech_AL230 cryomech_AL230 annotation(
    Placement(transformation(origin = {-54, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Sources.BooleanExpression booleanExpression1(y = true) annotation(
    Placement(transformation(origin = {-84, 0}, extent = {{-10, -10}, {10, 10}})));
  CryogenicHeatExchange.Cu_Straps_Nodal COLD_HEAD_ADAPT1(contact_area_port_A = 1e-4, contact_area_port_B = 1e-4, initial_temperature = initial_T.k, interface_layer_thickness = 0.00007, length = 0.1, n = 10, thickness = 0.02, width = 0.06) annotation(
    Placement(transformation(origin = {-22, 0}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Sources.Sine Amb_T_Variation(amplitude = 2.5, f = 1.38889e-4, offset = 293, phase(displayUnit = "rad") = 4.71239) annotation(
    Placement(transformation(origin = {-80, -71}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature Ambient_T annotation(
    Placement(transformation(origin = {-49, -71}, extent = {{-10, -10}, {10, 10}})));
  Modelica.Blocks.Sources.Constant initial_T(k = 293.15) annotation(
    Placement(transformation(origin = {-70, 70}, extent = {{-10, -10}, {10, 10}})));
  CryogenicHeatExchange.Al_Heat_Capacitor_6061 OPTICAL_BENCH(mass = 10, initial_temperature = initial_T.k)  annotation(
    Placement(transformation(origin = {22, 22}, extent = {{-10, -10}, {10, 10}})));
  CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical coolcat_2_NW1(SurfaceArea = 1, n = 20) annotation(
    Placement(transformation(origin = {23, -38}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
  CryogenicHeatExchange.G10_Supports g10_Supports(initial_Temperature = initial_T.k, width = 0.15, thickness = 0.005)  annotation(
    Placement(transformation(origin = {48, -38}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
equation
  connect(booleanExpression1.y, cryomech_AL230.On_Off) annotation(
    Line(points = {{-73, 0}, {-66, 0}}, color = {255, 0, 255}));
  connect(cryomech_AL230.port, COLD_HEAD_ADAPT1.port_b) annotation(
    Line(points = {{-44, 0}, {-34, 0}}, color = {191, 0, 0}));
  connect(Amb_T_Variation.y, Ambient_T.T) annotation(
    Line(points = {{-69, -71}, {-61, -71}}, color = {0, 0, 127}));
  connect(COLD_HEAD_ADAPT1.port_a, OPTICAL_BENCH.port) annotation(
    Line(points = {{-10, 0}, {22, 0}, {22, 12}}, color = {191, 0, 0}));
  connect(OPTICAL_BENCH.port, coolcat_2_NW1.port_b) annotation(
    Line(points = {{22, 12}, {22, -3}, {23, -3}, {23, -28}}, color = {191, 0, 0}));
  connect(coolcat_2_NW1.port_a, Ambient_T.port) annotation(
    Line(points = {{23, -48}, {23, -71}, {-39, -71}}, color = {191, 0, 0}));
  connect(g10_Supports.port_b, OPTICAL_BENCH.port) annotation(
    Line(points = {{48, -32}, {46, -32}, {46, 0}, {22, 0}, {22, 12}}, color = {191, 0, 0}));
  connect(g10_Supports.port_a, Ambient_T.port) annotation(
    Line(points = {{48, -44}, {48, -71}, {-39, -71}}, color = {191, 0, 0}));
  annotation(
    uses(CryogenicHeatExchange(version = "1.1.0")),
  experiment(StartTime = 0, StopTime = 250000, Tolerance = 1e-06, Interval = 36),
  Documentation(info = "<html>
    <p>This example models transient cooldown of a 10 kg aluminum optical bench from an always-enabled Cryomech AL230 cryocooler. The bench is thermally coupled to the cold head by a segmented copper strap and to a time-varying ambient boundary through an empirical multilayer-insulation blanket and a G-10CR support. The model combines lumped thermal storage with temperature-dependent material properties and quasi-steady heat-transfer paths.</p>
    <h4>Model</h4>
    <p>The optical bench is a single lumped Aluminum 6061-T6 heat capacitor. Its temperature is uniform, its heat capacity varies with temperature, and its energy balance is <code>mass * Cp(T) * der(T) = sum(port.Q_flow)</code>. It has a mass of 10 kg and starts at 293.15 K.</p>
    <p>The cooling path is the AL230 cold-head boundary, the copper strap, and the bench, in that order. The Boolean command is fixed true, so the cooler continuously applies its available cooling capacity as a function of the connected cold-head temperature. The strap is represented by ten copper thermal-storage nodes joined by nine temperature-dependent copper conductors. The specified geometry is 60 mm wide, 100 mm long, and 20 mm thick; the nodal masses sum to the strap's geometric copper mass. Apiezon N conductors at both ends model the configured interface layers (each contact area is 100 mm<sup>2</sup> and the layer thickness is 70 micrometres). The strap nodes and bench start at 293.15 K.</p>
    <p>Two parallel paths couple the bench to the prescribed ambient temperature. The 1 m<sup>2</sup>, 20-reflector Coolcat 2 NW component is a steady-state empirical MLI model: spacer/contact conduction, interlayer radiation, and effective bypass heat transfer contribute in parallel, with squared- and fourth-power temperature-difference scaling. It has no foil or spacer thermal storage. The G-10CR support is a one-dimensional, ten-node thermal conductor with distributed heat capacity and temperature-dependent warp-direction conductivity and specific heat. Its default conduction length is 50 mm and its cross section is 150 mm by 5 mm. Both paths connect directly between the bench and ambient.</p>
    <p>The ambient boundary follows a sinusoid with 293 K offset, 2.5 K amplitude, and frequency 1.38889e-4 Hz (approximately a two-hour period). Its phase makes the boundary approximately 290.5 K at the start, while the thermal masses are initialized at 293.15 K; the initial temperature difference therefore produces a startup heat flow. Thermal connectors enforce a common temperature at each connected junction and conserve the sum of heat flows.</p>
    <h4>Implementation and scope</h4>
    <p>The experiment runs from 0 to 250000 s with 36 s output intervals and a solver tolerance of 1e-6. The cooler, storage elements, and heat-transfer paths are the corresponding components in <code>CryogenicHeatExchange</code>; their component documentation specifies the property correlations, equations, and validity limitations. In particular, the AL230 curve is manufacturer-curve-based near 17-49.5 K and uses an engineering estimate above that range, while the MLI coefficients are calibrated to catalogue thresholds. These are component-level models, not a detailed simulation of the complete hardware: cooler startup/compressor dynamics and MLI foil heat capacity are not represented.</p>
    <h4>Connectors and key parameters</h4>
    <p>The cooler is enabled by a constant Boolean signal. The copper strap connects the cooler to the bench; the MLI blanket and G-10CR support each connect the bench to the ambient heat port. The prescribed-temperature source is driven by the sine signal. Material initial temperatures are set by the 293.15 K constant, and the experiment horizon is 250000 s.</p>
    <h4>See also</h4>
    <ul>
      <li><code>Cryomech_AL230</code> for the cooler capacity curve and warm-temperature estimate</li>
      <li><code>Cu_Straps_Nodal</code> for the segmented strap, nodal storage, and interface layers</li>
      <li><code>Coolcat_2_NW_MLI_Empirical</code> and <code>G10_Supports</code> for the ambient heat-leak paths</li>
    </ul>
  </html>"));
end Simple_Cryogenic_System_01;
