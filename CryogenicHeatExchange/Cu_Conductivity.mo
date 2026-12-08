within CryogenicHeatExchange;

function Cu_Conductivity "Thermal conductivity of OFHC copper from the NIST RRR-dependent correlation"
  // Developed by Vlad Reshetov, 2026.
  // SPDX-License-Identifier: BSD-3-Clause
  // Source: NIST, Material Properties: OFHC Copper (UNS C10100/C10200),
  // references/cryogenic material properties OFHC Copper.htm, revised 02/03/2010.
  import Modelica.Units.SI;
  input SI.Temperature T "Copper temperature";
  input Integer RRR "Residual-resistivity ratio selecting the conductivity fit";
  output SI.ThermalConductivity k "Thermal conductivity";
protected
  Real a;
  Real b;
  Real c;
  Real d;
  Real e;
  Real f;
  Real g;
  Real h;
  Real i;
  Real sqrtT;
  Real T32;
  Real T2;
algorithm
  assert(RRR == 50 or RRR == 100 or RRR == 150 or RRR == 300 or RRR == 500, "Cu_Conductivity: RRR must be one of 50, 100, 150, 300, or 500.");
  if RRR == 50 then
    a := 1.8743;
    b := -0.41538;
    c := -0.6018;
    d := 0.13294;
    e := 0.26426;
    f := -0.0219;
    g := -0.051276;
    h := 0.0014871;
    i := 0.003723;
  elseif RRR == 100 then
    a := 2.2154;
    b := -0.47461;
    c := -0.88068;
    d := 0.13871;
    e := 0.29505;
    f := -0.02043;
    g := -0.04831;
    h := 0.001281;
    i := 0.003207;
  elseif RRR == 150 then
    a := 2.3797;
    b := -0.4918;
    c := -0.98615;
    d := 0.13942;
    e := 0.30475;
    f := -0.019713;
    g := -0.046897;
    h := 0.0011969;
    i := 0.0029988;
  elseif RRR == 300 then
    a := 1.357;
    b := 0.3981;
    c := 2.669;
    d := -0.1346;
    e := -0.6683;
    f := 0.01342;
    g := 0.05773;
    h := 0.0002147;
    i := 0;
  else
    a := 2.8075;
    b := -0.54074;
    c := -1.2777;
    d := 0.15362;
    e := 0.36444;
    f := -0.02105;
    g := -0.051727;
    h := 0.0012226;
    i := 0.0030964;
  end if;
  sqrtT := sqrt(T);
  T32 := T*sqrtT;
  T2 := T*T;
  k := 10^((a + c*sqrtT + e*T + g*T32 + i*T2)/(1 + b*sqrtT + d*T + f*T32 + h*T2));
  annotation(
    Documentation(info = "<html><head></head><body><p>Calculates the thermal conductivity of OFHC copper using the NIST correlation for a selected residual-resistivity ratio (RRR).</p>
    <h4>Model</h4>
    <p>The function evaluates <code>k = 10^((a + c*sqrt(T) + e*T + g*T*sqrt(T) + i*T^2)/(1 + b*sqrt(T) + d*T + f*T*sqrt(T) + h*T^2))</code>. The coefficients are selected from the NIST fit for the supplied RRR.</p>
    <h4>Connectors and key parameters</h4>
    <p><code>T</code> is the copper temperature, <code>RRR</code> selects the residual-resistivity-ratio fit, and <code>k</code> is the resulting thermal conductivity. Supported RRR values are 50, 100, 150, 300, and 500; other values trigger an assertion.</p>
    <h4>Validity range</h4>
    <p>The NIST fit is specified from 4 K to 300 K. The function does not clamp or warn for temperatures outside this interval and evaluates the equation at the supplied temperature when its square root is defined.</p>
    <h4>Accuracy</h4>
    <p>NIST reports curve-fit errors relative to data of 2% for RRR 50, 1% for RRR 100, 2% for RRR 150, 1% for RRR 300, and 2% for RRR 500.</p>
    <h4>References</h4>
    <ul>
      <li>Reference: NIST Cryogenics Technologies Group, <i>Material Properties: OFHC Copper (UNS C10100/C10200)</i>, revised 02/03/2010; thermal-conductivity correlation and coefficients for RRR 50, 100, 150, 300, and 500.&nbsp;</li>
    </ul>
    <h4>See also</h4>
    <ul>
      <li><a href=\"modelica://CryogenicHeatExchange.Cu_Heat_Conductor\">Copper heat conductor</a></li>
      <li><a href=\"modelica://CryogenicHeatExchange.Cu_Straps\">Copper thermal straps</a></li>
    </ul>
  </body></html>"));
end Cu_Conductivity;
