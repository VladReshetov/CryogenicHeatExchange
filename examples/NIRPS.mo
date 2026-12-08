package NIRPS
  model OPT_BENCH_NODAL
    // Developed by Vlad Reshetov, 2026.
    // SPDX-License-Identifier: BSD-3-Clause
    parameter Modelica.Units.SI.Temperature initial_temperature = 293.15;
    parameter Modelica.Units.SI.Mass mass_of_optics = 98;
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b heatport_1 annotation(
      Placement(visible = true, transformation(origin = {73.4499, -42.2434}, extent = {{-10, -10}, {10, 10}}, rotation = 0), iconTransformation(origin = {73.4499, -40.2434}, extent = {{-16, -16}, {16, 16}}, rotation = 0)));
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b heatport_2 annotation(
      Placement(visible = true, transformation(origin = {73.67489999999999, -0.568932}, extent = {{-10, -10}, {10, 10}}, rotation = 0), iconTransformation(origin = {73.67489999999999, -0.568932}, extent = {{-16, -16}, {16, 16}}, rotation = 0)));
    Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_b heatport_3 annotation(
      Placement(visible = true, transformation(origin = {72.55, 39.4691}, extent = {{-10, -10}, {10, 10}}, rotation = 0), iconTransformation(origin = {72.55, 39.4691}, extent = {{-16, -16}, {16, 16}}, rotation = 0)));
    CryogenicHeatExchange.Al_Heat_Capacitor_6061 mass_of_everything_else(T(start = initial_temperature), mass = mass_of_optics) "mass of everything else" annotation(
      Placement(visible = true, transformation(origin = {52, 82}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Al_Conductor_Nodal_6061 OB_2_TO_3(initial_temperature = initial_temperature, length = 0.6525, thickness = 0.1482, width = 0.1482) annotation(
      Placement(visible = true, transformation(origin = {14, 0}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Al_Conductor_Nodal_6061 OB_1_TO_2(initial_temperature = initial_temperature, length = 0.6525, thickness = 0.14825, width = 0.14825) annotation(
      Placement(visible = true, transformation(origin = {14, -60}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
  equation
    connect(OB_1_TO_2.port_b, heatport_2) annotation(
      Line(points = {{7.333333, -60}, {-20, -60}, {-20, -22}, {74, -22}, {74, -0.094822}, {73.945817, -0.094822}}, color = {191, 0, 0}));
    connect(OB_1_TO_2.port_a, heatport_1) annotation(
      Line(points = {{20.666667, -60}, {74, -60}, {74, -42.040567}, {73.908317, -42.040567}}, color = {191, 0, 0}));
    connect(OB_2_TO_3.port_b, heatport_3) annotation(
      Line(points = {{7.333333, 0}, {-20, 0}, {-20, 39.911517}, {72.091667, 39.911517}}, color = {191, 0, 0}));
    connect(OB_2_TO_3.port_a, heatport_2) annotation(
      Line(points = {{20.666667, 0}, {20.666667, -0.094822}, {73.945817, -0.094822}}, color = {191, 0, 0}));
    connect(mass_of_everything_else.port, heatport_2) annotation(
      Line(points = {{52, 72}, {105, 72}, {105, -0.094822}, {73.945817, -0.094822}}, color = {191, 0, 0}));
    annotation(
      experiment(StartTime = 0, StopTime = 1e+06, Tolerance = 1e-07, Interval = 1000));
  end OPT_BENCH_NODAL;

  model NIRPS_BE
    // Developed by Vlad Reshetov, 2026.
    // SPDX-License-Identifier: BSD-3-Clause
    parameter Modelica.Units.SI.Temperature global_ini_temp = initial_T.k;
    //  Modelica.SIunits.Time Time_days;
    Modelica.Units.SI.Time Time_To_Cool "optimization objective function";
    CryogenicHeatExchange.Cryomech_PT90 cRYOMECH_PT901(T(displayUnit = "K", start = global_ini_temp), initial_temperature = global_ini_temp) annotation(
      Placement(transformation(origin = {-250, 141}, extent = {{-10, -10}, {10, 10}})));
    CryogenicHeatExchange.Cu_Straps_Nodal COLD_HEAD_ADAPT1(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.025, n = 4, thickness = 0.1, width = 0.110) annotation(
      Placement(visible = true, transformation(origin = {-221, 141}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    Modelica.Blocks.Sources.BooleanExpression booleanExpression1(y = true) annotation(
      Placement(transformation(origin = {-280, 141}, extent = {{-10, -10}, {10, 10}})));
    NIRPS.OPT_BENCH_NODAL OPT_BENCH_NODAL1(initial_temperature(displayUnit = "K") = global_ini_temp, mass_of_optics = 93.2) annotation(
      Placement(visible = true, transformation(origin = {-2.75, 89}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    Modelica.Blocks.Sources.Constant initial_T(k = 293.15) annotation(
      Placement(visible = true, transformation(origin = {228, 150}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Cu_Straps_Nodal FLEX_LINK_CH1(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.194, n = 10, thickness = 0.018, width = 0.14) annotation(
      Placement(visible = true, transformation(origin = {-202, 141}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Cu_Straps_Nodal COLD_BUS_0(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.0169, n = 10, thickness = 0.0254, width = CB_width.k) annotation(
      Placement(visible = true, transformation(origin = {-135.5, 126.5}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Cu_Straps_Nodal COLD_STRAP_OB3(contact_area_port_A = 0.008, contact_area_port_B = 0.008, initial_temperature(displayUnit = "K") = global_ini_temp, interface_layer_thickness = 0.0002, length = 0.344, n = 10, thickness = 0.006, width = 0.038) "(as-built thickness: 6 mm)" annotation(
      Placement(visible = true, transformation(origin = {248, 18}, extent = {{10, -10}, {-10, 10}}, rotation = -90)));
    CryogenicHeatExchange.Al_Conductor_Nodal_6061 COLD_SHIELD_1(initial_temperature = global_ini_temp, length = 0.252, n = 10, thickness = 0.167, width = 0.167) annotation(
      Placement(transformation(origin = {-42, -21}, extent = {{-10, -10}, {10, 10}})));
    CryogenicHeatExchange.Cu_Straps_Nodal STRAP_CB_CS_NEAR(contact_area_port_A = 0.008, contact_area_port_B = 0.008, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.07667305, n = 10, thickness = 0.016, width = 0.04) "Four flexible links at the fixed end. Connect CB to the base of the cold shield." annotation(
      Placement(visible = true, transformation(origin = {-148, 20}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Cu_Straps_Nodal STRAP_CB_CS_1(contact_area_port_A = 0.008, contact_area_port_B = 0.008, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.0645, n = 10, thickness = 0.001, width = 0.08) annotation(
      Placement(visible = true, transformation(origin = {20, -46}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.G10_Conductor_Warp G10_COLD_SHIELD_SUPP(A = 0.01143, T_avg(start = global_ini_temp), length = 0.08) annotation(
      Placement(visible = true, transformation(origin = {-81, -108}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    CryogenicHeatExchange.G10_Conductor_Warp G10_HORIZ_FLEXURE(A = 0.002054, T_avg(start = global_ini_temp), length = 0.2) annotation(
      Placement(visible = true, transformation(origin = {-88, 10}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    CryogenicHeatExchange.G10_Conductor_Warp G10_BIPOD_FRONT(A = 0.00354696, T_avg(start = global_ini_temp), length = 0.16) annotation(
      Placement(visible = true, transformation(origin = {-114, 10}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    CryogenicHeatExchange.G10_Conductor_Warp G10_BIPOD_BACK(A = 0.00354696, T_avg(start = global_ini_temp), length = 0.16) annotation(
      Placement(visible = true, transformation(origin = {183, 9}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    CryogenicHeatExchange.Cu_Straps_Nodal COLD_STRAP_OB1(contact_area_port_A = 0.008, contact_area_port_B = 0.008, initial_temperature(displayUnit = "K") = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.107, n = 10, thickness = 0.004, width = 0.038) "as-built thickness 4mm" annotation(
      Placement(visible = true, transformation(origin = {-72, 81}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Cryomech_PT90 cRYOMECH_PT902(T(displayUnit = "", start = global_ini_temp), initial_temperature = global_ini_temp) annotation(
      Placement(transformation(origin = {-249, 108}, extent = {{-10, -10}, {10, 10}})));
    Modelica.Blocks.Sources.BooleanExpression booleanExpression2(y = true) annotation(
      Placement(visible = true, transformation(origin = {-280, 108}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Cu_Straps_Nodal COLD_HEAD_ADAPT2(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.025, n = 4, thickness = 0.1, width = 0.110) annotation(
      Placement(visible = true, transformation(origin = {-221, 108}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Cu_Straps_Nodal FLEX_LINK_CH2(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.194, n = 10, thickness = 0.018, width = 0.14) annotation(
      Placement(visible = true, transformation(origin = {-202, 108}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Cu_Straps_Nodal CB_CROSS_1(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.18432231, n = 10, thickness = 0.0254, width = CB_width.k) annotation(
      Placement(visible = true, transformation(origin = {-136.5, 95.5}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Cu_Straps_Nodal COLD_BUS_1(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.316, n = 10, thickness = 0.0254, width = CB_width.k) annotation(
      Placement(transformation(origin = {-41.5, -56.5}, extent = {{-10, -10}, {10, 10}})));
    CryogenicHeatExchange.Cu_Straps_Nodal CB_CROSS_3(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.18926701, n = 10, thickness = 0.0254, width = CB_width.k) annotation(
      Placement(visible = true, transformation(origin = {231.5, -61.5}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.G10_Conductor_Warp SUPP_COLD_BUS_1(A = 0.0096, T_avg(start = global_ini_temp), length = 0.0508) annotation(
      Placement(visible = true, transformation(origin = {-6, -46}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical INT_coolcat_1(SurfaceArea = 3, n = 20) annotation(
      Placement(visible = true, transformation(origin = {-18, 14}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical EXT_coolcat_1(SurfaceArea = 3, n = 20) annotation(
      Placement(visible = true, transformation(origin = {-18, -102}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    Modelica.Thermal.HeatTransfer.Sources.PrescribedTemperature Ambient_T annotation(
      Placement(visible = true, transformation(origin = {-238, -139}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    Modelica.Blocks.Sources.Sine Amb_T_Variation(amplitude = 2.5, f = 1.38889e-4, offset = 293, phase(displayUnit = "rad") = 4.71239) annotation(
      Placement(visible = true, transformation(origin = {-279, -139}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Cu_Straps_Nodal COLD_BUS_2(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.57, n = 10, thickness = 0.0254, width = CB_width.k) annotation(
      Placement(visible = true, transformation(origin = {46.5, -63.5}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Al_Conductor_Nodal_6061 COLD_SHIELD_2(initial_temperature = global_ini_temp, length = 0.822, n = 10, thickness = 0.167, width = 0.167) annotation(
      Placement(visible = true, transformation(origin = {46.5, -29.5}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Al_Conductor_Nodal_6061 COLD_SHIELD_3(initial_temperature = global_ini_temp, length = 0.69, n = 10, thickness = 0.167, width = 0.167) annotation(
      Placement(visible = true, transformation(origin = {122.5, -28.5}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical EXT_coolcat_2(SurfaceArea = 3, n = 20) annotation(
      Placement(visible = true, transformation(origin = {92, -102}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical INT_coolcat_2(SurfaceArea = 3, n = 20) annotation(
      Placement(transformation(origin = {160, 0}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    Modelica.Blocks.Sources.Constant CB_width(k = 0.254) annotation(
      Placement(visible = true, transformation(origin = {200, 150}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    Modelica.Blocks.Sources.Constant Termination_T(k = 75) annotation(
      Placement(visible = true, transformation(origin = {139, 149}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    Modelica.Blocks.Sources.BooleanExpression boolean_AUX_HEAD_SWITCH_CONDITION(y = if time < 420000 then true else false) annotation(
      Placement(visible = true, transformation(origin = {216, -109}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Cu_Straps_Nodal COLD_STRAP_140T(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.194, n = 10, thickness = 0.018, width = 0.14) annotation(
      Placement(transformation(origin = {273, -88}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    CryogenicHeatExchange.Cu_Straps_Nodal CB_CROSS_2(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.16289034, n = 10, thickness = 0.0254, width = CB_width.k) annotation(
      Placement(visible = true, transformation(origin = {-101.5, 94.5}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Cu_Straps_Nodal cu_Straps_rigid(contact_area_port_A = 0.02, contact_area_port_B = 0.02, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.21216193, n = 10, thickness = 0.0254, width = 0.0508) "Two copper bars 0.25 x 2 in, 531 mm length. Located at the fixed end." annotation(
      Placement(visible = true, transformation(origin = {-148, 44}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Cu_Straps_Nodal COLD_BUS_3(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.457, n = 10, thickness = 0.0254, width = CB_width.k) annotation(
      Placement(visible = true, transformation(origin = {122.5, -63.5}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.G10_Conductor_Warp g10_Conductor1(A = 0.0096, T_avg(start = global_ini_temp), length = 0.0508) annotation(
      Placement(visible = true, transformation(origin = {71, -46}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    CryogenicHeatExchange.Cu_Straps_Nodal STRAP_CB_CS_2(contact_area_port_A = 0.008, contact_area_port_B = 0.008, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.0645, n = 10, thickness = 0.001, width = 0.08) annotation(
      Placement(visible = true, transformation(origin = {97, -46}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.G10_Conductor_Warp g10_Conductor2(A = 0.0096, T_avg(start = global_ini_temp), length = 0.0508) annotation(
      Placement(transformation(origin = {151, -43}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    CryogenicHeatExchange.Cu_Straps_Nodal COLD_BUS_4(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.4445, n = 10, thickness = 0.0254, width = CB_width.k) annotation(
      Placement(transformation(origin = {179.5, -62.5}, extent = {{-10, -10}, {10, 10}})));
    CryogenicHeatExchange.Cu_Straps_Nodal STRAP_CB_CS_3(contact_area_port_A = 0.008, contact_area_port_B = 0.008, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.0645, n = 10, thickness = 0.004, width = 0.08) annotation(
      Placement(transformation(origin = {205, -35}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Cu_Straps_Nodal cu_Straps_Nodal1(contact_area_port_A = 0.008, contact_area_port_B = 0.008, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.106, n = 10, thickness = 0.003, width = 0.038) "as-built thickness 3mm" annotation(
      Placement(visible = true, transformation(origin = {-72, 62}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical MLI_CB1(SurfaceArea = 0.0963, n = 20) annotation(
      Placement(visible = true, transformation(origin = {-52, -101}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical coolcat_2_NW1(SurfaceArea = 0.1737, n = 20) annotation(
      Placement(visible = true, transformation(origin = {33, -104}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical coolcat_2_NW2(SurfaceArea = 0.1393, n = 20) annotation(
      Placement(visible = true, transformation(origin = {117, -101}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical coolcat_2_NW3(SurfaceArea = 0.1355, n = 20) annotation(
      Placement(visible = true, transformation(origin = {161, -102}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Coolcat_2_NW_MLI_Empirical coolcat_2_NW4(SurfaceArea = 0.0576, n = 20) annotation(
      Placement(visible = true, transformation(origin = {186, -103}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Cu_Straps_Nodal COLD_STRAP_CAMERA(contact_area_port_A = 0.008, contact_area_port_B = 0.008, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.3842457, n = 10, thickness = 0.002, width = 0.038) annotation(
      Placement(visible = true, transformation(origin = {-45, 140}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Cu_Straps_Nodal CB_ADAPT_PLATE(contact_area_port_A = 0.1, contact_area_port_B = 0.1, initial_temperature = global_ini_temp, interface_layer_thickness = 0.00007, length = 0.245, n = 10, thickness = 0.0254, width = 0.2) "NI-000-04100-02 COLD BUS 1" annotation(
      Placement(visible = true, transformation(origin = {-166.5, 126.5}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.G10_Conductor_Warp G10_CS_5TH_POINT_SUPP(A = 0.003556, T_avg(start = global_ini_temp), length = 0.06) annotation(
      Placement(visible = true, transformation(origin = {288, -51}, extent = {{10, -10}, {-10, 10}}, rotation = -90)));
    CryogenicHeatExchange.Leybold_140T leybold_140t annotation(
      Placement(visible = true, transformation(origin = {248, -109}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    Modelica.Blocks.Sources.Constant OPERATING_T(k = 75) annotation(
      Placement(visible = true, transformation(origin = {170, 150}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Min_T_Clamp_Input PID_OB3_ annotation(
      Placement(visible = true, transformation(origin = {31, 66}, extent = {{10, -10}, {-10, 10}}, rotation = 0)));
    Modelica.Blocks.Sources.RealExpression PID_SWITCH(y = if OPT_BENCH_NODAL1.mass_of_everything_else.T > OPERATING_T.k + 0.1 then 5 else OPERATING_T.k) annotation(
      Placement(visible = true, transformation(origin = {71, 106}, extent = {{10, -10}, {-10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Min_T_Clamp_Input PID_DETECTOR annotation(
      Placement(visible = true, transformation(origin = {30, 140}, extent = {{10, -10}, {-10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Min_T_Clamp_Input PID_OB1 annotation(
      Placement(visible = true, transformation(origin = {29, 105}, extent = {{10, -10}, {-10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Min_T_Clamp_Input PD_CS_SUPPORTS annotation(
      Placement(visible = true, transformation(origin = {-55, 10}, extent = {{-10, -10}, {10, 10}}, rotation = -90)));
    CryogenicHeatExchange.Min_T_Clamp_Input PID_CS_1 annotation(
      Placement(visible = true, transformation(origin = {17, 10}, extent = {{10, -10}, {-10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Min_T_Clamp_Input PID_CS_2 annotation(
      Placement(visible = true, transformation(origin = {80, 1}, extent = {{10, -10}, {-10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Min_T_Clamp_Input PID_CS_3 annotation(
      Placement(visible = true, transformation(origin = {122, 2}, extent = {{-10, -10}, {10, 10}}, rotation = 0)));
    CryogenicHeatExchange.ZnSe_Heat_Capacitor prism(initial_temperature = global_ini_temp, mass = 2.4) annotation(
      Placement(transformation(origin = {142, 110}, extent = {{-10, -10}, {10, 10}})));
    CryogenicHeatExchange.Cu_Straps_Nodal Cu_Strap(initial_temperature(displayUnit = "K") = global_ini_temp, length = 0.2, n = 10, thickness = 0.1, useApiezonN = false, width = 4.385e-6) annotation(
      Placement(transformation(origin = {117, 85}, extent = {{-10, -10}, {10, 10}})));
    CryogenicHeatExchange.Rad_To_Enclosure rad_to_enclosure(Emmisivity = 0.2, Surface_Area = 0.04731608) annotation(
      Placement(visible = true, transformation(origin = {117.5, 60.5}, extent = {{10, -10}, {-10, 10}}, rotation = 0)));
    Modelica.Blocks.Sources.RealExpression PID_SWITCH_CS3(y = if OPT_BENCH_NODAL1.mass_of_everything_else.T > OPERATING_T.k + 0.1 then 5 else OPERATING_T.k + 1) annotation(
      Placement(visible = true, transformation(origin = {122, 21}, extent = {{10, -10}, {-10, 10}}, rotation = 0)));
    CryogenicHeatExchange.Zerodur_Heat_Capacitor GRATING(initial_temperature(displayUnit = "K"), mass = 3.38) annotation(
      Placement(transformation(origin = {184, 109}, extent = {{-10, -10}, {10, 10}})));
    CryogenicHeatExchange.Rad_To_Enclosure RAD_GRATING_BACK(Emmisivity = 0.9, Surface_Area = 0.06559207) annotation(
      Placement(transformation(origin = {184.5, 76.5}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Rad_To_Enclosure RAD_GRATING_FRONT(Emmisivity = 0.1, Surface_Area = 0.0288) annotation(
      Placement(transformation(origin = {213.5, 76.5}, extent = {{-10, -10}, {10, 10}}, rotation = 90)));
    CryogenicHeatExchange.Invar36_Conductor INVAR_FLEX_3X_RESIST(A = 0.00165095, length = 1) annotation(
      Placement(transformation(origin = {162, 77}, extent = {{10, -10}, {-10, 10}}, rotation = -90)));
  equation
    connect(booleanExpression1.y, cRYOMECH_PT901.On_Off) annotation(
      Line(points = {{-269, 141}, {-262, 141}}, color = {255, 0, 255}));
    connect(INT_coolcat_1.port_a, OPT_BENCH_NODAL1.heatport_2) annotation(
      Line(points = {{-18, 25}, {-18, 30}, {-3, 30}, {-3, 85.190476}, {-2.90873, 85.190476}}, color = {191, 0, 0}));
    connect(INT_coolcat_1.port_b, COLD_SHIELD_1.port_a) annotation(
      Line(points = {{-18, 3}, {-18, -21}, {-35, -21}}, color = {191, 0, 0}));
    connect(G10_BIPOD_FRONT.port_b, COLD_SHIELD_1.port_b) annotation(
      Line(points = {{-114, 0}, {-114, -21}, {-49, -21}}, color = {191, 0, 0}));
    connect(G10_HORIZ_FLEXURE.port_b, COLD_SHIELD_1.port_b) annotation(
      Line(points = {{-88, 0}, {-88, -21}, {-49, -21}}, color = {191, 0, 0}));
    connect(STRAP_CB_CS_NEAR.port_b, COLD_SHIELD_1.port_b) annotation(
      Line(points = {{-148, 13}, {-148, -21}, {-49, -21}}, color = {191, 0, 0}));
    connect(G10_COLD_SHIELD_SUPP.port_a, COLD_SHIELD_1.port_b) annotation(
      Line(points = {{-81, -98}, {-81, -21}, {-49, -21}}, color = {191, 0, 0}));
    connect(COLD_SHIELD_2.port_b, COLD_SHIELD_1.port_a) annotation(
      Line(points = {{39.576923, -29.5}, {4, -29.5}, {4, -21}, {-35, -21}}, color = {191, 0, 0}));
    connect(COLD_SHIELD_1.port_a, SUPP_COLD_BUS_1.port_a) annotation(
      Line(points = {{-35, -21}, {-21, -21}, {-21, -36}, {-6, -36}}, color = {191, 0, 0}));
    connect(COLD_SHIELD_1.port_a, STRAP_CB_CS_1.port_a) annotation(
      Line(points = {{-35, -21}, {-10.5, -21}, {-10.5, -39}, {20, -39}}, color = {191, 0, 0}));
    connect(Ambient_T.port, G10_CS_5TH_POINT_SUPP.port_a) annotation(
      Line(points = {{-228, -139}, {288, -139}, {288, -61}}, color = {191, 0, 0}));
    connect(coolcat_2_NW4.port_a, Ambient_T.port) annotation(
      Line(points = {{186, -114}, {186, -139}, {-228, -139}}, color = {191, 0, 0}));
    connect(COLD_SHIELD_3.port_a, G10_CS_5TH_POINT_SUPP.port_b) annotation(
      Line(points = {{129.423077, -28.24359}, {129.423077, -28}, {183.25, -28}, {183.25, -12}, {288, -12}, {288, -41}}, color = {191, 0, 0}));
    connect(COLD_STRAP_OB3.port_a, OPT_BENCH_NODAL1.heatport_3) annotation(
      Line(points = {{248, 25}, {248, 47}, {3, 47}, {3, 85.507937}, {0.900794, 85.507937}}, color = {191, 0, 0}));
    connect(CB_CROSS_3.port_a, COLD_STRAP_OB3.port_b) annotation(
      Line(points = {{238.469697, -61.19697}, {238.469697, -61}, {248, -61}, {248, 11}}, color = {191, 0, 0}));
    connect(CB_CROSS_2.port_a, COLD_STRAP_CAMERA.port_b) annotation(
      Line(points = {{-94.530303, 94.80303}, {-94.530303, 95}, {-65, 95}, {-65, 140}, {-52, 140}}, color = {191, 0, 0}));
    connect(CB_ADAPT_PLATE.port_a, COLD_BUS_0.port_b) annotation(
      Line(points = {{-159.530303, 126.80303}, {-159.530303, 127}, {-146, 127}, {-146, 126.80303}, {-142.469697, 126.80303}}, color = {191, 0, 0}));
    connect(FLEX_LINK_CH2.port_a, CB_ADAPT_PLATE.port_b) annotation(
      Line(points = {{-195, 108}, {-187, 108}, {-187, 126}, {-178, 126}, {-178, 126.80303}, {-173.469697, 126.80303}}, color = {191, 0, 0}));
    connect(FLEX_LINK_CH1.port_a, CB_ADAPT_PLATE.port_b) annotation(
      Line(points = {{-195, 141}, {-187, 141}, {-187, 127}, {-178, 127}, {-178, 126.80303}, {-173.469697, 126.80303}}, color = {191, 0, 0}));
    connect(COLD_HEAD_ADAPT1.port_a, FLEX_LINK_CH1.port_b) annotation(
      Line(points = {{-214, 141}, {-209, 141}}, color = {191, 0, 0}));
    connect(COLD_HEAD_ADAPT2.port_a, FLEX_LINK_CH2.port_b) annotation(
      Line(points = {{-214, 108}, {-209, 108}}, color = {191, 0, 0}));
    connect(cRYOMECH_PT902.port, COLD_HEAD_ADAPT2.port_b) annotation(
      Line(points = {{-239, 108}, {-228, 108}}, color = {191, 0, 0}));
    connect(COLD_HEAD_ADAPT1.port_b, cRYOMECH_PT901.port) annotation(
      Line(points = {{-228, 141}, {-240, 141}}, color = {191, 0, 0}));
    connect(COLD_BUS_1.port_b, COLD_BUS_0.port_a) annotation(
      Line(points = {{-52.552632, -56.5}, {-84, -56.5}, {-84, -63}, {-274, -63}, {-274, 81}, {-155, 81}, {-155, 111}, {-103, 111}, {-103, 126.5}, {-128.530303, 126.5}}, color = {191, 0, 0}));
    connect(COLD_BUS_0.port_a, CB_CROSS_1.port_b) annotation(
      Line(points = {{-128.530303, 126.5}, {-117, 126.5}, {-117, 111}, {-155, 111}, {-155, 94}, {-148, 94}, {-148, 95.5}, {-143.469697, 95.5}}, color = {191, 0, 0}));
    connect(coolcat_2_NW4.port_b, CB_CROSS_3.port_b) annotation(
      Line(points = {{186, -92}, {186, -87}, {209, -87}, {209, -62}, {220, -62}, {220, -61.19697}, {224.530303, -61.19697}}, color = {191, 0, 0}));
    connect(coolcat_2_NW3.port_b, COLD_BUS_4.port_b) annotation(
      Line(points = {{161, -91}, {161, -62.5}, {168.287879, -62.5}}, color = {191, 0, 0}));
    connect(coolcat_2_NW3.port_a, Ambient_T.port) annotation(
      Line(points = {{161, -113}, {161, -139}, {-228, -139}}, color = {191, 0, 0}));
    connect(coolcat_2_NW2.port_b, COLD_BUS_3.port_b) annotation(
      Line(points = {{117, -90}, {118, -90}, {118, -82}, {105, -82}, {105, -64}, {111, -64}, {111, -63.19697}, {115.530303, -63.19697}}, color = {191, 0, 0}));
    connect(Ambient_T.port, coolcat_2_NW2.port_a) annotation(
      Line(points = {{-228, -139}, {117, -139}, {117, -112}}, color = {191, 0, 0}));
    connect(MLI_CB1.port_b, COLD_BUS_1.port_b) annotation(
      Line(points = {{-52, -90}, {-52, -56.5}, {-52.552632, -56.5}}, color = {191, 0, 0}));
    connect(coolcat_2_NW1.port_b, COLD_BUS_2.port_b) annotation(
      Line(points = {{33, -93}, {32, -93}, {32, -63.19697}, {39.530303, -63.19697}}, color = {191, 0, 0}));
    connect(coolcat_2_NW1.port_a, Ambient_T.port) annotation(
      Line(points = {{33, -115}, {33, -139}, {-228, -139}}, color = {191, 0, 0}));
    connect(MLI_CB1.port_a, Ambient_T.port) annotation(
      Line(points = {{-52, -112}, {-52, -139}, {-228, -139}}, color = {191, 0, 0}));
    connect(cu_Straps_Nodal1.port_b, OPT_BENCH_NODAL1.heatport_1) annotation(
      Line(points = {{-72, 55}, {-72, 39}, {-9, 39}, {-9, 85.190476}, {-6.718254, 85.190476}}, color = {191, 0, 0}));
    connect(COLD_STRAP_OB1.port_b, cu_Straps_Nodal1.port_a) annotation(
      Line(points = {{-72, 74}, {-72, 69}}, color = {191, 0, 0}));
    connect(CB_CROSS_2.port_a, COLD_STRAP_OB1.port_a) annotation(
      Line(points = {{-94.530303, 94.80303}, {-94.530303, 95}, {-72, 95}, {-72, 88}}, color = {191, 0, 0}));
    connect(EXT_coolcat_2.port_b, COLD_SHIELD_2.port_a) annotation(
      Line(points = {{92, -91}, {92, -65}, {90, -65}, {90, -61}, {92, -61}, {92, -56}, {85, -56}, {85, -29}, {60, -29}, {60, -29.24359}, {53.423077, -29.24359}}, color = {191, 0, 0}));
    connect(EXT_coolcat_2.port_a, Ambient_T.port) annotation(
      Line(points = {{92, -113}, {92, -139}, {-228, -139}}, color = {191, 0, 0}));
    connect(COLD_STRAP_140T.port_b, CB_CROSS_3.port_a) annotation(
      Line(points = {{273, -77}, {273, -61.19697}, {238.469697, -61.19697}}, color = {191, 0, 0}));
    connect(COLD_BUS_4.port_a, STRAP_CB_CS_3.port_b) annotation(
      Line(points = {{190.712121, -62.5}, {205, -62.5}, {205, -46}}, color = {191, 0, 0}));
    connect(COLD_BUS_4.port_a, CB_CROSS_3.port_b) annotation(
      Line(points = {{190.712121, -62.5}, {209.5, -62.5}, {209.5, -61.5}, {224.530303, -61.5}}, color = {191, 0, 0}));
    connect(COLD_BUS_3.port_a, COLD_BUS_4.port_b) annotation(
      Line(points = {{129.469697, -63.19697}, {129.469697, -63}, {152.5, -63}, {152.5, -62.5}, {168.287879, -62.5}}, color = {191, 0, 0}));
    connect(g10_Conductor2.port_a, COLD_SHIELD_3.port_a) annotation(
      Line(points = {{151, -33}, {151, -28.24359}, {129.423077, -28.24359}}, color = {191, 0, 0}));
    connect(COLD_BUS_3.port_a, g10_Conductor2.port_b) annotation(
      Line(points = {{129.469697, -63.19697}, {129.469697, -63}, {151, -63}, {151, -53}}, color = {191, 0, 0}));
    connect(COLD_BUS_2.port_a, STRAP_CB_CS_2.port_b) annotation(
      Line(points = {{53.469697, -63.19697}, {53.469697, -63}, {97, -63}, {97, -53}}, color = {191, 0, 0}));
    connect(COLD_SHIELD_2.port_a, STRAP_CB_CS_2.port_a) annotation(
      Line(points = {{53.423077, -29.24359}, {53.423077, -29}, {97, -29}, {97, -39}}, color = {191, 0, 0}));
    connect(COLD_SHIELD_2.port_a, g10_Conductor1.port_a) annotation(
      Line(points = {{53.423077, -29.24359}, {53.423077, -29}, {71, -29}, {71, -36}}, color = {191, 0, 0}));
    connect(COLD_BUS_2.port_a, g10_Conductor1.port_b) annotation(
      Line(points = {{53.469697, -63.19697}, {53.469697, -63}, {71, -63}, {71, -56}}, color = {191, 0, 0}));
    connect(COLD_BUS_1.port_a, STRAP_CB_CS_1.port_b) annotation(
      Line(points = {{-30.447368, -56.5}, {20, -56.5}, {20, -53}}, color = {191, 0, 0}));
    connect(COLD_BUS_1.port_a, SUPP_COLD_BUS_1.port_b) annotation(
      Line(points = {{-30.447368, -56.5}, {-6, -56.5}, {-6, -56}}, color = {191, 0, 0}));
    connect(COLD_BUS_2.port_a, COLD_BUS_3.port_b) annotation(
      Line(points = {{53.469697, -63.19697}, {53.469697, -63}, {111, -63}, {111, -63.5}, {115.530303, -63.5}}, color = {191, 0, 0}));
    connect(COLD_BUS_1.port_a, COLD_BUS_2.port_b) annotation(
      Line(points = {{-30.447368, -56.5}, {7.5, -56.5}, {7.5, -63.19697}, {39.530303, -63.19697}}, color = {191, 0, 0}));
    connect(EXT_coolcat_1.port_b, COLD_SHIELD_2.port_b) annotation(
      Line(points = {{-18, -91}, {-18, -29.5}, {39.576923, -29.5}}, color = {191, 0, 0}));
    connect(COLD_SHIELD_3.port_b, COLD_SHIELD_2.port_a) annotation(
      Line(points = {{115.576923, -28.5}, {89, -28.5}, {89, -29.5}, {53.423077, -29.5}}, color = {191, 0, 0}));
    connect(INT_coolcat_2.port_b, COLD_SHIELD_3.port_a) annotation(
      Line(points = {{160, -10}, {160, -28}, {136, -28}, {136, -28.5}, {129.423077, -28.5}}, color = {191, 0, 0}));
    connect(INT_coolcat_2.port_a, OPT_BENCH_NODAL1.heatport_2) annotation(
      Line(points = {{160, 10}, {160, 30}, {-3, 30}, {-3, 85.190476}, {-2.90873, 85.190476}}, color = {191, 0, 0}));
    connect(G10_BIPOD_BACK.port_a, OPT_BENCH_NODAL1.heatport_3) annotation(
      Line(points = {{183, 19}, {183, 39}, {3, 39}, {3, 85.507937}, {0.900794, 85.507937}}, color = {191, 0, 0}));
    connect(G10_HORIZ_FLEXURE.port_a, OPT_BENCH_NODAL1.heatport_1) annotation(
      Line(points = {{-88, 20}, {-88, 39}, {-9, 39}, {-9, 85.190476}, {-6.718254, 85.190476}}, color = {191, 0, 0}));
    connect(G10_BIPOD_FRONT.port_a, OPT_BENCH_NODAL1.heatport_1) annotation(
      Line(points = {{-114, 20}, {-114, 39}, {-9, 39}, {-9, 85.190476}, {-6.718254, 85.190476}}, color = {191, 0, 0}));
    connect(cu_Straps_rigid.port_a, CB_CROSS_1.port_a) annotation(
      Line(points = {{-148, 51}, {-148, 70}, {-119, 70}, {-119, 95}, {-125, 95}, {-125, 95.5}, {-129.530303, 95.5}}, color = {191, 0, 0}));
    connect(CB_CROSS_1.port_a, CB_CROSS_2.port_b) annotation(
      Line(points = {{-129.530303, 95.5}, {-118.5, 95.5}, {-118.5, 94.80303}, {-108.469697, 94.80303}}, color = {191, 0, 0}));
    connect(STRAP_CB_CS_NEAR.port_a, cu_Straps_rigid.port_b) annotation(
      Line(points = {{-148, 27}, {-148, 37}}, color = {191, 0, 0}));
    connect(EXT_coolcat_1.port_a, Ambient_T.port) annotation(
      Line(points = {{-18, -112}, {-18, -139}, {-228, -139}}, color = {191, 0, 0}));
    connect(G10_COLD_SHIELD_SUPP.port_b, Ambient_T.port) annotation(
      Line(points = {{-81, -118}, {-81, -139}, {-228, -139}}, color = {191, 0, 0}));
    connect(Amb_T_Variation.y, Ambient_T.T) annotation(
      Line(points = {{-268, -139}, {-250, -139}}, color = {0, 0, 127}));
    connect(booleanExpression2.y, cRYOMECH_PT902.On_Off) annotation(
      Line(points = {{-269, 108}, {-261, 108}}, color = {255, 0, 255}));
//  Time_days = Modelica.SIunits.Conversions.to_day(time);
//when OPT_BENCH_NODAL1.mass_of_everything_else.T  < Termination_T.k then
//terminate("Operational temperature reached, simulation finished.");
// keep objective in seconds to avoid unit warnings
    Time_To_Cool = time;
//end when;
    connect(leybold_140t.port, COLD_STRAP_140T.port_a) annotation(
      Line(points = {{258, -109}, {273, -109}, {273, -99}}, color = {191, 0, 0}));
    connect(boolean_AUX_HEAD_SWITCH_CONDITION.y, leybold_140t.On_Off) annotation(
      Line(points = {{227, -109}, {236, -109}}, color = {255, 0, 255}));
    connect(PID_OB3_.port, OPT_BENCH_NODAL1.heatport_3) annotation(
      Line(points = {{21, 66}, {21, 81.698413}, {0.900794, 81.698413}}, color = {191, 0, 0}));
    connect(PID_OB3_.SETPOINT_T, PID_SWITCH.y) annotation(
      Line(points = {{43, 66}, {45.5, 66}, {45.5, 106}, {60, 106}}, color = {0, 0, 127}));
    connect(PID_DETECTOR.port, COLD_STRAP_CAMERA.port_a) annotation(
      Line(points = {{20, 140}, {-38, 140}}, color = {191, 0, 0}));
    connect(PID_SWITCH.y, PID_DETECTOR.SETPOINT_T) annotation(
      Line(points = {{60, 106}, {45, 106}, {45, 140}, {42, 140}}, color = {0, 0, 127}));
    connect(PID_SWITCH.y, PID_OB1.SETPOINT_T) annotation(
      Line(points = {{60, 106}, {42, 106}, {42, 105}, {41, 105}}, color = {0, 0, 127}));
    connect(PID_OB1.port, OPT_BENCH_NODAL1.heatport_1) annotation(
      Line(points = {{19, 105}, {15, 105}, {15, 131}, {-28, 131}, {-28, 66}, {-9, 66}, {-9, 81.698413}, {-6.718254, 81.698413}}, color = {191, 0, 0}));
    connect(PD_CS_SUPPORTS.port, COLD_SHIELD_1.port_b) annotation(
      Line(points = {{-55, 0}, {-55, -8.375}, {-61, -8.375}, {-61, -20.75}, {-49, -20.75}, {-49, -21}}, color = {191, 0, 0}));
    connect(PD_CS_SUPPORTS.SETPOINT_T, PID_SWITCH.y) annotation(
      Line(points = {{-55, 22}, {-55, 35}, {54, 35}, {54, 106}, {60, 106}}, color = {0, 0, 127}));
    connect(PID_CS_1.port, COLD_SHIELD_1.port_a) annotation(
      Line(points = {{7, 10}, {0, 10}, {0, -21}, {-35, -21}}, color = {191, 0, 0}));
    connect(PID_CS_1.SETPOINT_T, PID_SWITCH.y) annotation(
      Line(points = {{29, 10}, {54, 10}, {54, 106}, {60, 106}}, color = {0, 0, 127}));
    connect(PID_CS_2.port, COLD_SHIELD_2.port_a) annotation(
      Line(points = {{80, -9}, {80, -29}, {60, -29}, {60, -29.24359}, {53.423077, -29.24359}}, color = {191, 0, 0}));
    connect(PID_CS_2.SETPOINT_T, PID_SWITCH.y) annotation(
      Line(points = {{80, 13}, {80, 23}, {54, 23}, {54, 106}, {60, 106}}, color = {0, 0, 127}));
    connect(PID_CS_3.port, COLD_SHIELD_3.port_a) annotation(
      Line(points = {{132, 2}, {140, 2}, {140, -28.24359}, {129.423077, -28.24359}}, color = {191, 0, 0}));
    connect(Cu_Strap.port_a, prism.port) annotation(
      Line(points = {{128, 85}, {142, 85}, {142, 100}}, color = {191, 0, 0}));
    connect(Cu_Strap.port_b, OPT_BENCH_NODAL1.heatport_2) annotation(
      Line(points = {{106, 85}, {74, 85}, {74, 51}, {6, 51}, {6, 54}, {0, 54}, {0, 51}, {-3, 51}, {-3, 81.698413}, {-2.90873, 81.698413}}, color = {191, 0, 0}));
    connect(rad_to_enclosure.port_a, prism.port) annotation(
      Line(points = {{127.5, 61.166667}, {127.5, 61}, {142, 61}, {142, 100}}, color = {191, 0, 0}));
    connect(rad_to_enclosure.port_b, Cu_Strap.port_b) annotation(
      Line(points = {{107.5, 61.166667}, {107.5, 61}, {100, 61}, {100, 85}, {106, 85}}, color = {191, 0, 0}));
    connect(PID_CS_3.SETPOINT_T, PID_SWITCH_CS3.y) annotation(
      Line(points = {{110, 2}, {100, 2}, {100, 21}, {111, 21}}, color = {0, 0, 127}));
    connect(GRATING.port, RAD_GRATING_BACK.port_b) annotation(
      Line(points = {{184, 99}, {184, 86.5}, {184.5, 86.5}}, color = {191, 0, 0}));
    connect(RAD_GRATING_BACK.port_a, INT_coolcat_2.port_a) annotation(
      Line(points = {{184.5, 66.5}, {184.5, 69}, {185, 69}, {185, 55}, {149, 55}, {149, 51}, {145, 51}, {145, 27}, {149, 27}, {149, 10}, {160, 10}}, color = {191, 0, 0}));
    connect(RAD_GRATING_FRONT.port_b, GRATING.port) annotation(
      Line(points = {{213.5, 86.5}, {213.5, 84}, {213.75, 84}, {213.75, 92}, {184, 92}, {184, 99}}, color = {191, 0, 0}));
    connect(RAD_GRATING_FRONT.port_a, INT_coolcat_2.port_a) annotation(
      Line(points = {{213.5, 66.5}, {213.5, 55}, {149, 55}, {149, 51}, {145, 51}, {145, 27}, {149, 27}, {149, 10}, {160, 10}}, color = {191, 0, 0}));
    connect(GRATING.port, INVAR_FLEX_3X_RESIST.port_b) annotation(
      Line(points = {{184, 99}, {184, 92}, {162, 92}, {162, 87}}, color = {191, 0, 0}));
    connect(INVAR_FLEX_3X_RESIST.port_a, OPT_BENCH_NODAL1.heatport_2) annotation(
      Line(points = {{162, 67}, {162, 70}, {160, 70}, {160, 60}, {146, 60}, {146, 54}, {131, 54}, {131, 51}, {6, 51}, {6, 54}, {0, 54}, {0, 51}, {-3, 51}, {-3, 81.698413}, {-2.90873, 81.698413}}, color = {191, 0, 0}));
    connect(STRAP_CB_CS_3.port_a, COLD_SHIELD_3.port_a) annotation(
      Line(points = {{205, -24}, {205, -12}, {183, -12}, {183, -28.24359}, {129.423077, -28.24359}}, color = {191, 0, 0}));
    connect(G10_BIPOD_BACK.port_b, COLD_SHIELD_3.port_a) annotation(
      Line(points = {{183, -1}, {183, -28.24359}, {129.423077, -28.24359}}, color = {191, 0, 0}));
  protected
    annotation(
      Documentation(info = "<html><p>NIRPS (Near-Infrared Planet Searcher) is a high-resolution near-infrared spectrograph on the European Southern Observatory's 3.6-metre telescope at La Silla Observatory in Chile. It measures stellar radial velocities to search for exoplanets, especially around cool, low-mass M-dwarf stars, and operates alongside the visible-light HARPS spectrograph for simultaneous observations.</p><p>This model represents the thermal behavior of the NIRPS Back End (BE) system. It was developed and used in the instrument design process at NRC Herzberg Astronomy and Astrophysics Research Centre.</p></html>"),
      uses(Modelica(version = "4.0.0")),
      Diagram(coordinateSystem(extent = {{-300, -160}, {300, 160}}, initialScale = 0.3, grid = {1, 1})),
      Icon(coordinateSystem(extent = {{-900, -400}, {900, 700}}, preserveAspectRatio = true, initialScale = 0.3, grid = {1, 1})),
      experiment(StartTime = 0, StopTime = 1e+06, Tolerance = 1e-6, Interval = 100),
      __OpenModelica_simulationFlags(lv = "LOG_STDOUT,LOG_ASSERT,LOG_STATS", s = "dassl", variableFilter = ".*"));
  end NIRPS_BE;
  annotation(
      uses(Modelica(version = "4.0.0")));
end NIRPS;
