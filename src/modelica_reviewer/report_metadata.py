"""Canonical metadata for HTML component-test reports.

This module is the single source of truth for report-level explanatory text used by:

- runtime HTML generation (`tools/component_tests/component_test_utils.py`)
- archived report normalization utilities in `tools/`

Keys are matched case-insensitively against report filenames.
"""

from __future__ import annotations

from dataclasses import dataclass
import os
import re


@dataclass(frozen=True)
class ReportMetadata:
    description: str
    reference: str = ""


def _norm(name: str) -> str:
    return os.path.basename(name).strip().lower()


_DESCRIPTIONS: dict[str, str] = {
    "Al_Conductor_1100_Test.html": (
        "Steady-state one-dimensional conduction through an Aluminum 1100 bar of known length, width, and thickness between two fixed boundary temperatures. "
        "The conductivity uses the NIST 1100 Aluminum log-polynomial fit over its 4–300 K equation range, and the default heat flow integrates that conductivity across the boundary-temperature interval. "
        "The report compares the midpoint diagnostic, effective conductivity, conductance, and resulting heat flow against an independent quadrature reference."
    ),
    "Al_Conductor_6061_Test.html": (
        "Steady-state one-dimensional conduction through an Aluminum 6061 bar between fixed hot and cold boundary temperatures. "
        "The physical setup is a simple bar conduction problem with prescribed geometry and no internal dynamics, so the Modelica result should match the analytic Fourier-law prediction when the same piecewise Aluminum 6061 conductivity fit is evaluated at the mean temperature."
    ),
    "Al_Conductor_Nodal_1100_Apiezon_Test.html": (
        "A discretized nodal model of an Al1100 strap with Apiezon N interface layers at both ends to represent contact resistance between the strap and the boundary hardware. "
        "Physically, the test is a one-dimensional series thermal path made of grease layers plus multiple aluminum segments, all carrying the same steady-state heat flow between fixed hot and cold temperatures. "
        "The report checks that the total heat leak predicted by the Modelica nodal network matches the independently solved series network in Python."
    ),
    "Al_Conductor_Nodal_1100_Test.html": (
        "A discretized nodal model of an Al1100 strap split into multiple constant-conductivity segments between fixed hot and cold boundaries. "
        "This is still the same physical one-dimensional steady conduction problem as the lumped bar test, but represented as a chain of thermal nodes and segment conductors instead of a single element. "
        "The purpose is to confirm that the nodal implementation reproduces the expected total steady-state heat flow for the same geometry and temperature difference."
    ),
    "Al_Conductor_Nodal_6061_Apiezon_Test.html": (
        "A discretized nodal model of an Aluminum 6061 strap with Apiezon N interface layers at both ends to represent finite thermal contact resistance. "
        "The physical system is a series thermal network composed of end grease layers and intermediate aluminum strap segments, all spanning fixed hot and cold temperatures. "
        "The test checks the net steady-state heat leak through the full series path rather than only an individual segment property."
    ),
    "Al_Conductor_Nodal_6061_Test.html": (
        "A discretized nodal model of an Aluminum 6061 strap with temperature-dependent conductivity evaluated segment-by-segment between fixed hot and cold boundaries. "
        "Physically, the strap is treated as a one-dimensional distributed conductor whose internal node temperatures settle so that the same heat flow passes through every segment. "
        "The Python reference solves the equivalent series problem and the report compares the total steady-state heat flow."
    ),
    "Al_Foil_MLI_Test.html": (
        "Multi-layer insulation represented as a stack of radiating foil sheets between a warm boundary and a cold boundary. "
        "Each gap is treated with a parallel-plate gray-surface radiation approximation, so the test isolates the radiative shielding effect of adding layers while holding the geometry and emissivity assumptions fixed. "
        "The report verifies that the total heat leak follows the expected dependence on effective radiative conductance and layer count."
    ),
    "Al_Heat_Capacitor_1100_Test.html": (
        "Transient heating of a lumped Aluminum 1100 thermal mass with temperature-dependent heat capacity, connected to a hot boundary through a finite thermal resistance. "
        "Physically, this is a first-order thermal charging problem: heat flows in through the resistor while the body temperature rises and its stored energy increases according to m·Cp(T). "
        "The report checks both the final temperature trajectory and the consistency between integrated heat input and stored thermal energy."
    ),
    "Al_Heat_Capacitor_6061_Test.html": (
        "Transient heating of a lumped Aluminum 6061 thermal mass driven from a hot boundary through a finite thermal resistance. "
        "The physical behavior is that of a single thermal node with temperature-dependent heat capacity, so the body warms gradually as heat is deposited into the mass. "
        "The test validates the final temperature and energy balance against an independent Python integration of the same lumped thermal model."
    ),
    "ApiezonN_Heat_Conductor_Test.html": (
        "Steady-state planar conduction through a thin Apiezon N grease layer of known thickness and area between two fixed temperatures. "
        "This represents an interface material rather than a structural bar, so the relevant physics is through-thickness conduction across a thin bond line. "
        "The report compares conductivity, conductance, and heat flow against the analytic plane-wall conduction formula using the same k(T) correlation as the Modelica component."
    ),
    "Coolcat_2_NW_MLI_Empirical_Test.html": (
        "Coolcat 2 NW multilayer insulation represented by a steady-state, three-term heat-flux correlation between fixed-temperature boundaries. "
        "The RUAG catalogue prints the heat-flux data as greater-than thresholds; the provisional calibration treats three thresholds as equality targets. "
        "The report compares Modelica against the Python correlation and those threshold targets, and checks area/design-factor scaling, flow reversal, equality, and connector conservation."
    ),
    "Coolcat_2_NW_MLI_Network_Test.html": (
        "Coolcat 2 NW spacered MLI represented as a one-dimensional stack of foil layers between a hot boundary and a cold boundary. "
        "Adjacent layers are coupled by identical gaps, each modeled as a parallel combination of radiation exchange between gray surfaces and spacer conduction through an effective gap conductance, so the overall heat leak emerges from a nonlinear distributed network rather than a single algebraic formula. "
        "The Modelica test ramps the boundaries from a common initial temperature to avoid fragile initialization and then runs long enough for the internal foil heat capacities to settle near steady state before comparison with vendor performance points."
    ),
    "CRYOMECH_AL230_Test.html": (
        "A fixed-temperature thermal bath is connected to the Cryomech AL230 cold-head port, and the cryocooler enable input is stepped ON after initialization. "
        "Physically, this samples the cooler's fitted cooling-power curve at a known cold-head temperature while avoiding extra system dynamics beyond the enable transition. "
        "The report explicitly checks the manufacturer-marked 60 W at 30 K (60 Hz) and 50 W at 30 K (50 Hz) ratings, along with an independent Python evaluation of the vendor-fit performance curve."
    ),
    "CRYOMECH_AL600_Test.html": (
        "A fixed-temperature thermal bath is connected to the Cryomech AL600 cold-head port, and the cryocooler enable input is stepped ON after initialization. "
        "The physical intent is to probe the cooler as a temperature-dependent heat sink at a prescribed operating point, so the only quantity under test is the fitted cooling power delivered at the chosen cold-head temperature. "
        "The report compares the Modelica port heat flow to an independent Python evaluation of the same fitted performance curve."
    ),
    "Cryomech_PT60_CP103_Test.html": (
        "Fixed-temperature thermal baths sample the Cryomech PT60 with CP103 compressor at representative points on both the 50 Hz and 60 Hz manufacturer curves, including their certified 80 K capacities. "
        "Additional 100 K cases verify the documented engineering extrapolation that scales the Cryomech PT90 curve shape to the selected PT60 capacity at 80 K, while a disabled case verifies zero heat flow."
    ),
    "CRYOMECH_PT90_Test.html": (
        "A lumped thermal mass starts warm and is connected to the Cryomech PT90 cryocooler through a finite contact resistance while a constant parasitic heat load is applied. "
        "Unlike the fixed-bath cryocooler tests, this is a physically meaningful cool-down transient: the load, contact resistance, and cooler curve interact until the system approaches a steady operating temperature where absorbed cooling balances the parasitic load. "
        "The report focuses on whether the load temperature rate has decayed to a very small value by the end of the run, which demonstrates that the model has reached a near-steady cryogenic operating point."
    ),
    "CRYOTEL_GT_Test.html": (
        "A fixed-temperature thermal bath is connected to the Cryotel GT cold-head port and the enable input is stepped ON after initialization. "
        "Physically, the test samples the cryocooler's fitted cooling-power map at a known cold-head temperature with minimal surrounding system dynamics. "
        "The report checks that the simulated heat extraction at the port matches an independent Python evaluation of the same performance fit."
    ),
    "Cu_Heat_Capacitor_Test.html": (
        "Transient heating of a lumped copper thermal mass with the NIST 4–300 K heat-capacity fit, connected to a hot boundary through a finite thermal resistance. "
        "The report checks energy storage against an independent trajectory calculation and compares the Modelica heat capacity with fixed NIST-correlation regression values at six temperatures."
    ),
    "Cu_Heat_Conductor_Test.html": (
        "Steady-state one-dimensional conduction through a copper bar between fixed hot and cold temperatures, checking all five NIST RRR-specific conductivity fits and the default RRR=150. "
        "The report compares mean-temperature conductivity, overall conductance, and heat flow against the NIST fit and Fourier-law reference."
    ),
    "Cu_Straps_Nodal_Test.html": (
        "A discretized nodal model of a copper strap with Apiezon N interface layers at both ends to represent contact resistance between the strap and attached hardware. "
        "The complete thermal path is therefore a series network of grease layers plus copper segments carrying a common steady-state heat flow between fixed hot and cold temperatures. "
        "The report compares the total predicted heat leak, not just individual segment conductances, against an independent Python series-network solution."
    ),
    "Cu_Straps_Test.html": (
        "Steady-state one-dimensional conduction through a copper strap element between fixed boundary temperatures using the strap conductivity correlation. "
        "The setup is equivalent to a bar-conduction test with strap geometry, and the report checks conductivity, conductance, and heat flow against the analytic conduction law."
    ),
    "G10_Conductor_Nodal_Normal_Test.html": (
        "A discretized nodal model of a G10 conductor in the normal material direction between fixed hot and cold boundaries. "
        "Physically, the temperature drop is distributed over multiple segments rather than collapsed into a single mean-temperature element, so the nodal chain better reflects a distributed conductor while still representing a one-dimensional steady conduction problem. "
        "The report compares the total heat flow against an equivalent reference constructed from the same per-segment physics."
    ),
    "G10_Conductor_Nodal_Warp_Test.html": (
        "A discretized nodal model of a G10 conductor in the warp material direction between fixed hot and cold boundaries. "
        "The physical setup is again a one-dimensional distributed conduction path, but using the directional warp conductivity correlation appropriate for anisotropic G10 material. "
        "The report checks that the nodal implementation produces the expected overall steady-state heat flow within the tolerance appropriate for the chosen reference approximation."
    ),
    "G10_Conductor_Normal_Test.html": (
        "Steady-state one-dimensional conduction through a G10 bar in the normal material direction between fixed hot and cold boundary temperatures. "
        "The test isolates anisotropic material behavior by checking the normal-direction conductivity correlation, resulting conductance, and heat flow for a simple bar geometry with no transient dynamics."
    ),
    "G10_Conductor_Test.html": (
        "Steady-state one-dimensional conduction through a G10 bar between fixed hot and cold boundary temperatures using the G10 conductivity correlation. "
        "The physical situation is a simple bar conduction problem with prescribed geometry and a temperature-dependent thermal conductivity evaluated at the mean bar temperature. "
        "The report checks that the simulated conductivity, conductance, and heat flow follow the expected Fourier-law behavior for the documented G10 material fit."
    ),
    "G10_Conductor_Warp_Test.html": (
        "Steady-state one-dimensional conduction through a G10 bar in the warp material direction between fixed hot and cold boundary temperatures. "
        "This test mirrors the normal-direction case but exercises the warp-direction conductivity correlation, confirming that the directional G10 material model produces the correct conductance and heat leak for a simple bar geometry."
    ),
    "G10_Heat_Capacitor_Test.html": (
        "Transient heating of a lumped G10 thermal mass with temperature-dependent heat capacity, connected to a hot boundary through a thermal resistance. "
        "The physical behavior is that of a single thermal storage element whose temperature rises as energy is deposited, with the rate governed by both the driving resistance and the changing Cp(T). "
        "The report validates the final temperature response and energy accounting against an independent Python reference."
    ),
    "G10_supports_Test.html": (
        "Steady-state conduction through a G10 structural support element of specified geometry between fixed warm and cold boundaries. "
        "Physically, the support behaves as a parasitic conductive heat leak path in a cryogenic structure, so the report verifies the resulting conductance and heat flow against the same analytic conduction relation used to interpret such supports in system models."
    ),
    "Heat_Conductor_Nodal_Test.html": (
        "A discretized nodal conduction model with constant thermal conductivity between fixed hot and cold boundaries. "
        "This is the simplest possible distributed one-dimensional conduction benchmark: a chain of identical linear segments that should reproduce the same total heat flow as the closed-form constant-k bar equation."
    ),
    "Invar36_Conductor_Test.html": (
        "Steady-state one-dimensional conduction through an Invar 36 bar between fixed hot and cold temperatures. "
        "The report checks the temperature-dependent Invar conductivity correlation, resulting conductance, and net heat flow against the corresponding analytic conduction law for the same geometry."
    ),
    "Indium_Conductor_Test.html": (
        "Steady-state one-dimensional conduction through solid polycrystalline indium between fixed-temperature boundaries, covering cryogenic, peak-conductivity, mid-range, and near-melting conditions. "
        "The report checks mean temperature, conductance, and heat flow against an independently interpolated Ho-Powell-Liley conductivity table, including reversed heat-flow direction and isothermal interpolation probes."
    ),
    "LEYBOLD_140T_Test.html": (
        "A fixed-temperature thermal bath is connected to the Leybold 140T cold-head port and the cryocooler is enabled after initialization. "
        "This probes the fitted Leybold performance map at a single prescribed operating temperature, so the physical quantity under test is the cooling power absorbed at the cold head. "
        "The report compares the simulated port heat flow against an independent Python evaluation of the same fitted curve."
    ),
    "Min_T_Clamp_Input_Test.html": (
        "A conditional minimum-temperature clamp boundary that couples a thermal port to a target setpoint temperature only when the external port becomes colder than that setpoint. "
        "Physically, the component behaves like a protective clamp that turns on a strong thermal link below the threshold and effectively turns off above it. "
        "The test drives the port slightly below the setpoint and verifies the resulting heat flow in the active state."
    ),
    "Min_T_Clamp_Param_Test.html": (
        "A parameterized minimum-temperature clamp that activates a strong thermal connection to an internal fixed temperature only when the external port temperature falls below the setpoint. "
        "The physical purpose is to prevent a node from cooling below a prescribed minimum by switching in a low-resistance thermal path when needed. "
        "The report checks the active-state heat flow against the expected ON resistance."
    ),
    "MLI_Gap_RadCond_Test.html": (
        "A direct single-gap MLI verification between fixed hot and cold boundary temperatures. "
        "The component combines spacer conduction with gray-surface radiation using temperature-dependent emissivity and spacer conductance evaluated at the gap mean temperature. "
        "The report checks the resulting heat flow against the same closed-form one-gap equation evaluated independently in Python."
    ),
    "NodeHeatCapacitor_Test.html": (
        "Lumped heat-capacity test with constant heat capacity C = m·cp and a constant applied heat input. "
        "Physically, this is the textbook single-node thermal storage problem with no temperature-dependent material properties, so temperature should rise linearly in time with slope Q_in/C. "
        "The report verifies that the Modelica component reproduces that exact linear heating behavior."
    ),
    "RAD_PARALL_PLATES_Test.html": (
        "Two large parallel plates exchanging thermal radiation with view factor approximately equal to one. "
        "The physical setup isolates radiative exchange between diffuse-gray surfaces of known emissivity and area, allowing the effective radiative conductance area and resulting heat flow to be checked against the standard parallel-plate formula."
    ),
    "RAD_TO_ENCLOSURE_Test.html": (
        "Radiation from a gray surface to an isothermal black enclosure at a fixed temperature. "
        "This is the simplest enclosure-radiation benchmark, where the entire surroundings are treated as a black sink and the expected heat flow is given directly by εAσ(T_hot^4 − T_cold^4)."
    ),
    "RAD_TWO_SURFACES_Test.html": (
        "Radiative exchange between two gray surfaces with specified areas, emissivities, and view factor. "
        "The physical test represents the general two-surface radiation problem, where the net exchange depends on both surface properties and geometric coupling rather than only on temperatures. "
        "The report verifies the effective radiative conductance area and resulting heat flow against the standard two-surface radiation equations."
    ),
    "SegmentConductor_Test.html": (
        "Simple linear conduction segment with constant conductivity and prescribed geometry between fixed boundary temperatures. "
        "This is the most basic bar-conduction benchmark in the library and serves as a sanity check that the component reports G = kA/L and Q = G·ΔT for a constant-k element."
    ),
    "SS304_Conductor_Nodal_Test.html": (
        "A discretized nodal model of a stainless-steel SS304 conductor between fixed hot and cold boundaries. "
        "Physically, the bar is represented as a distributed one-dimensional chain rather than a single lumped conductor, so the internal temperature gradient is resolved segment-by-segment while carrying a common steady-state heat flow. "
        "The report compares the total nodal heat leak against an equivalent SS304 reference and documents that small differences are acceptable because the reference is a mean-temperature approximation."
    ),
    "SS304_Conductor_Test.html": (
        "Steady-state one-dimensional conduction through an SS304 bar between fixed hot and cold temperatures using the SS304 conductivity correlation. "
        "The report checks conductivity, conductance, and heat flow against the analytic Fourier-law reference for the same geometry and boundary temperatures."
    ),
    "SS304_Heat_Capacitor_Test.html": (
        "Transient heating of a lumped SS304 thermal mass with temperature-dependent heat capacity, connected to a hot boundary through a finite thermal resistance. "
        "The physical system is a single thermal storage node whose temperature and stored energy evolve during heating, and the report compares that behavior to an independent Python reference integration."
    ),
    "TEST_CRYOSTAT_Test.html": (
        "Integration test for a full cryostat thermal chain combining the PT90 cryocooler, copper straps, and an Aluminum 6061 load. "
        "Physically, this is not a single closed-form component benchmark but a coupled system-level cool-down model in which the cryocooler curve, conductive links, and thermal mass interact through nonlinear temperatures. "
        "The report emphasizes simulation robustness and physically reasonable temperature bounds so that the assembled cryostat chain can be trusted as an integrated example rather than only as isolated components."
    ),
    "Ti6Al4V_Conductor_Nodal_Test.html": (
        "A discretized nodal model of a Ti-6Al-4V conductor between fixed hot and cold boundaries. "
        "The physical situation is a one-dimensional distributed conduction path resolved into multiple segments, allowing the internal temperature profile to emerge while the same net heat flow passes through the chain. "
        "The report compares the total steady-state heat leak against an independently solved series-network reference using the same per-segment conductivity law."
    ),
    "Ti6Al4V_Conductor_Test.html": (
        "Steady-state one-dimensional conduction through a Ti-6Al-4V bar between fixed hot and cold temperatures. "
        "The report checks the temperature-dependent titanium-alloy conductivity correlation, resulting conductance, and heat flow against the corresponding analytic conduction formula for the same bar geometry."
    ),
    "Ti6Al4V_Heat_Capacitor_Test.html": (
        "Transient heating of a lumped Ti-6Al-4V thermal mass with temperature-dependent heat capacity, connected to a hot boundary through a finite thermal resistance. "
        "The physical behavior is that of a single thermal storage element warming under a resistive thermal drive, and the report compares the simulated temperature rise and energy balance to an independent Python integration."
    ),
    "Zerodur_Conductor_Nodal_Test.html": (
        "A discretized nodal model of a Zerodur conductor with temperature-dependent conductivity between fixed temperatures. "
        "Physically, the nodal chain approximates the continuous one-dimensional conduction problem by evaluating conductivity over many local segment mean temperatures rather than at a single global average. "
        "The report compares the resulting total heat flow to the continuous identity Q = (A/L)·∫k(T)dT, which is the natural reference for strongly temperature-dependent materials."
    ),
    "Zerodur_Conductor_Test.html": (
        "Steady-state one-dimensional conduction through a Zerodur bar between fixed hot and cold temperatures using the Zerodur conductivity correlation. "
        "The report verifies the corresponding mean-temperature conductivity, conductance, and heat flow against the analytic conduction law for the same geometry."
    ),
    "Zerodur_Heat_Capacitor_Test.html": (
        "Transient heating of a lumped Zerodur thermal mass with temperature-dependent heat capacity, driven from a hot boundary through a thermal resistance. "
        "The report checks that the final temperature rise and stored thermal energy are consistent with an independent Python reference calculation based on the same Cp(T) data."
    ),
    "ZnSe_Heat_Capacitor_Test.html": (
        "Transient heating of a lumped ZnSe thermal mass with temperature-dependent heat capacity, connected to a hot boundary through a finite thermal resistance. "
        "The physical test is a single-node thermal charging problem, and the report compares final temperature and energy balance against an independent Python integration of the same lumped model."
    ),
    "ZnSe_Conductor_Test.html": (
        "Steady-state one-dimensional conduction through a ZnSe bar between fixed hot and cold temperatures using the Koenig thermal conductivity correlation. "
        "The report verifies mean-temperature conductivity, geometry scaling, and heat flow against the analytic conduction law."
    ),
}


_REFERENCE_OVERRIDES: dict[str, str] = {
    "Al_Conductor_1100_Test.html": "The reference uses independent composite Simpson quadrature of the NIST 1100 Aluminum log-polynomial conductivity fit with the same endpoint-holding policy, then applies Q = (A/L)·∫k(T)dT.",
    "Al_Conductor_6061_Test.html": "The reference is computed analytically from Fourier's law using the same Aluminum 6061 conductivity fit evaluated at the mean temperature.",
    "Al_Conductor_Nodal_1100_Apiezon_Test.html": "The reference is computed by solving the equivalent one-dimensional series network made of constant-G Apiezon N interface layers plus Al1100 conduction segments with temperature-dependent conductivity.",
    "Al_Conductor_Nodal_1100_Test.html": "The reference is the closed-form constant-conductivity bar result Q = (kA/L)·(T_hot − T_cold), which the nodal chain should reproduce at steady state.",
    "Al_Conductor_Nodal_6061_Apiezon_Test.html": "The reference is computed from the total series resistance of the Apiezon interface layers plus the Aluminum 6061 conduction path represented in the test model.",
    "Al_Conductor_Nodal_6061_Test.html": "The reference is computed by solving the equivalent one-dimensional series network using the same per-segment Aluminum 6061 conductivity law as the Modelica nodal model.",
    "Al_Foil_MLI_Test.html": "The reference is computed analytically from the parallel-plate gray-radiation model used for the foil stack, including the layer-count dependence of the effective radiative conductance.",
    "Al_Heat_Capacitor_1100_Test.html": "The reference is computed by numerically integrating the same lumped energy balance with the Aluminum 1100 Cp(T) correlation and then comparing final temperature and energy consistency.",
    "Al_Heat_Capacitor_6061_Test.html": "The reference is computed by numerically integrating the same lumped energy balance with the Aluminum 6061 Cp(T) correlation and then comparing final temperature and energy consistency.",
    "ApiezonN_Heat_Conductor_Test.html": "The reference is computed analytically from the plane-wall conduction relation Q = kA·ΔT/L using the same Apiezon N conductivity correlation evaluated at the mean layer temperature.",
    "Coolcat_2_NW_MLI_Empirical_Test.html": "The reference is the direct Python re-evaluation of the same empirical Coolcat heat-flux correlation used by the Modelica component. Selected outputs are compared with catalogue thresholds treated provisionally as equality targets; those comparisons do not validate against exact manufacturer measurements.",
    "Coolcat_2_NW_MLI_Network_Test.html": "The reference is computed by solving the nonlinear one-dimensional foil-stack network in Python using the same radiation and spacer-conduction link physics that define each Modelica gap.",
    "CRYOMECH_AL230_Test.html": "The reference includes literal manufacturer-marked AL230 ratings of 60 W at 30 K for 60 Hz and 50 W at 30 K for 50 Hz, plus direct Python evaluations of the fitted cooling-power curve at the remaining test temperatures.",
    "CRYOMECH_AL600_Test.html": "The reference is a direct Python evaluation of the Cryomech AL600 fitted cooling-power curve at the prescribed cold-head temperature.",
    "Cryomech_PT60_CP103_Test.html": "The 33–80 K reference values are digitized points from the July 28, 2025 PT60/CP103 manufacturer capacity curves. Values above 80 K independently apply the documented PT90 curve ratio to the certified PT60 capacity at 80 K.",
    "CRYOMECH_PT90_Test.html": "The acceptance criterion is not a closed-form heat-flow value. Instead, the reference is the requirement that the final load temperature-rate magnitude remain below the prescribed threshold, demonstrating near-steady operation.",
    "CRYOTEL_GT_Test.html": "The reference is a direct Python evaluation of the Cryotel GT fitted cooling-power curve at the prescribed cold-head temperature.",
    "Cu_Heat_Capacitor_Test.html": "The energy reference numerically integrates the NIST copper Cp(T) log-polynomial. Fixed values at 4, 15, 20, 50, 100, and 300 K independently anchor the coefficient transcription.",
    "Cu_Heat_Conductor_Test.html": "The reference applies Fourier's law with the NIST OFHC copper conductivity fit for each selected RRR (50, 100, 150, 300, 500); regression also confirms the default RRR is 150.",
    "Cu_Straps_Nodal_Test.html": "The reference is computed by solving the equivalent one-dimensional series network of Apiezon N interface layers plus copper segments using the same per-segment conduction law as the Modelica strap model.",
    "Cu_Straps_Test.html": "The reference is computed analytically from Fourier's law using the strap conductivity correlation evaluated at the mean strap temperature.",
    "G10_Conductor_Nodal_Normal_Test.html": "The reference is an equivalent one-dimensional G10 normal-direction conduction calculation used to predict the total steady-state heat flow of the nodal chain.",
    "G10_Conductor_Nodal_Warp_Test.html": "The reference is an equivalent one-dimensional G10 warp-direction conduction calculation used to predict the total steady-state heat flow of the nodal chain.",
    "G10_Conductor_Normal_Test.html": "The reference is computed analytically from Fourier's law using the G10 normal-direction conductivity correlation evaluated at the mean temperature.",
    "G10_Conductor_Test.html": "The reference is computed analytically from the mathematical model shown above.",
    "G10_Conductor_Warp_Test.html": "The reference is computed analytically from Fourier's law using the G10 warp-direction conductivity correlation evaluated at the mean temperature.",
    "G10_Heat_Capacitor_Test.html": "The reference is computed by numerically integrating the same lumped energy balance with the G10 Cp(T) correlation and then comparing final temperature and energy consistency.",
    "G10_supports_Test.html": "The reference is computed analytically from the same conduction law and geometry used to interpret the G10 support as a parasitic heat-leak path.",
    "Heat_Conductor_Nodal_Test.html": "The reference is the closed-form constant-k conduction result Q = (kA/L)·(T_hot − T_cold), which the nodal chain should reproduce at steady state.",
    "Invar36_Conductor_Test.html": "The reference is computed analytically from Fourier's law using the Invar 36 conductivity correlation evaluated at the mean temperature.",
    "Indium_Conductor_Test.html": "The Python reference independently applies piecewise-linear interpolation to the published Ho-Powell-Liley indium conductivity table, checks the mean-temperature element through G = kA/L and Q = G·ΔT, and reports the difference from the exact integral of the same interpolant as a non-gating approximation note.",
    "LEYBOLD_140T_Test.html": "The reference is a direct Python evaluation of the Leybold 140T fitted cooling-power curve at the prescribed cold-head temperature.",
    "Min_T_Clamp_Input_Test.html": "The reference is computed from the active clamp resistance and the imposed temperature difference between the port and setpoint when the clamp turns on.",
    "Min_T_Clamp_Param_Test.html": "The reference is computed from the active clamp resistance and the imposed temperature difference between the port and the internal fixed-temperature setpoint.",
    "MLI_Gap_RadCond_Test.html": "The reference is a direct Python evaluation of the MLI gap equation using the same emissivity clamp, spacer-conduction power law, and Stefan-Boltzmann radiation term.",
    "NodeHeatCapacitor_Test.html": "The reference is the exact linear heating solution T(t) = T0 + (Q_in/C)·t for a lumped node with constant heat capacity.",
    "RAD_PARALL_PLATES_Test.html": "The reference is computed analytically from the standard diffuse-gray parallel-plate radiation formulas for effective conductance area and net heat flow.",
    "RAD_TO_ENCLOSURE_Test.html": "The reference is computed analytically from Q = εAσ(T_hot^4 − T_cold^4) for radiation to an isothermal black enclosure.",
    "RAD_TWO_SURFACES_Test.html": "The reference is computed analytically from the standard two-surface diffuse-gray radiation equations using the specified emissivities, areas, and view factor.",
    "SegmentConductor_Test.html": "The reference is the exact constant-conductivity relation G = kA/L and Q = G·(T_hot − T_cold).",
    "SS304_Conductor_Nodal_Test.html": "The reference uses an equivalent single SS304 conductor evaluated at representative temperature conditions; small differences are expected because the nodal chain resolves the distributed temperature profile.",
    "SS304_Conductor_Test.html": "The reference is computed analytically from Fourier's law using the SS304 conductivity correlation evaluated at the mean temperature.",
    "SS304_Heat_Capacitor_Test.html": "The reference is computed by numerically integrating the same lumped energy balance with the SS304 Cp(T) correlation and then comparing final temperature and energy consistency.",
    "TEST_CRYOSTAT_Test.html": "This integration test does not target a single analytic number. Instead, the reference criteria are successful simulation completion and physically plausible temperature bounds for the assembled cryostat chain.",
    "Ti6Al4V_Conductor_Nodal_Test.html": "The reference is computed by solving the equivalent one-dimensional series network using the same per-segment Ti-6Al-4V conductivity law as the Modelica nodal model.",
    "Ti6Al4V_Conductor_Test.html": "The reference is computed analytically from Fourier's law using the Ti-6Al-4V conductivity correlation evaluated at the mean temperature.",
    "Ti6Al4V_Heat_Capacitor_Test.html": "The reference is computed by numerically integrating the same lumped energy balance with the Ti-6Al-4V Cp(T) correlation and then comparing final temperature and energy consistency.",
    "Zerodur_Conductor_Nodal_Test.html": "The reference uses the continuous one-dimensional conduction identity Q = (A/L)·∫k(T)dT, while the nodal chain approximates that integral segment-by-segment.",
    "Zerodur_Conductor_Test.html": "The reference is computed analytically from Fourier's law using the Zerodur conductivity correlation evaluated at the mean temperature.",
    "Zerodur_Heat_Capacitor_Test.html": "The reference is computed by numerically integrating the same lumped energy balance with the Zerodur Cp(T) correlation and then comparing final temperature and energy consistency.",
    "ZnSe_Heat_Capacitor_Test.html": "The reference is computed by numerically integrating the same lumped energy balance with the ZnSe Cp(T) correlation and then comparing final temperature and energy consistency.",
    "ZnSe_Conductor_Test.html": "The reference evaluates the Koenig quartic conductivity correlation at the mean temperature, then computes G = kA/L and Q = G(T_hot - T_cold).",
}


def _derive_reference(description: str) -> str:
    s = (description or "").strip()
    if not s:
        return ""
    if re.search(r"\banalytic\b|\bFourier\b|\bclosed-form\b", s, flags=re.IGNORECASE):
        return "The reference is computed analytically from the mathematical model shown above."
    return "The reference is computed in Python using the same governing equations or correlations as the Modelica component."


REPORT_METADATA: dict[str, ReportMetadata] = {
    _norm(name): ReportMetadata(
        description=description,
        reference=_REFERENCE_OVERRIDES.get(name, _derive_reference(description)),
    )
    for name, description in _DESCRIPTIONS.items()
}


def get_report_metadata(report_name: str) -> ReportMetadata | None:
    return REPORT_METADATA.get(_norm(report_name))
