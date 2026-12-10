# Third-Party Notices

This repository depends on, invokes, or uses data and publications from third-party sources. Those materials remain subject to their own terms. See `LICENSE` for the licence covering this project's BSD-3-Clause code. The source inventory below is reconciled against citations in production Modelica component documentation; test-model citations are excluded.

## Modelica Standard Library

The Modelica models require Modelica Standard Library 4.0.0, as declared in `CryogenicHeatExchange/package.mo`. The library is developed by the Modelica Association and is distributed separately under the BSD 3-Clause License. It is not bundled in this repository.

Source: https://github.com/modelica/ModelicaStandardLibrary

## OpenModelica

The verification tools invoke OpenModelica as an external application. OpenModelica is developed by the Open Source Modelica Consortium and is distributed separately under the OSMC Public License and applicable GNU General Public License terms. It is not bundled in this repository.

Source: https://openmodelica.org/

## MathJax

Generated HTML verification reports load MathJax 3 from jsDelivr. MathJax is copyright the MathJax Consortium and is available under the Apache License 2.0. MathJax source is not bundled in this repository.

Source: https://www.mathjax.org/

## pytest

The test suite uses pytest 8.x as a development dependency. pytest is distributed separately under the MIT License and is not bundled in this repository.

Source: https://pytest.org/

## NIST cryogenic material-property data

The component annotations cite equations, coefficients, or data from the National Institute of Standards and Technology (NIST) Cryogenics Technologies Group. Applicable NIST notices and disclaimers remain in force.

| Source material | Annotated repository use |
| --- | --- |
| 1100 aluminum thermal conductivity | `CryogenicHeatExchange/Al_Conductor_1100.mo`, `CryogenicHeatExchange/Al_Conductor_Nodal_1100_Apiezon.mo` |
| 6061-T6 aluminum thermal conductivity and specific heat | `CryogenicHeatExchange/Al_Conductor_6061.mo`, `CryogenicHeatExchange/Al_Heat_Capacitor_6061.mo`, `CryogenicHeatExchange/Al_Conductor_Nodal_6061.mo`, `CryogenicHeatExchange/Al_Conductor_Nodal_6061_Apiezon.mo` |
| G-10 CR conductivity and specific heat | `CryogenicHeatExchange/G10_Conductor_Normal.mo`, `CryogenicHeatExchange/G10_Conductor_Warp.mo`, `CryogenicHeatExchange/G10_Heat_Capacitor.mo`, `CryogenicHeatExchange/G10_Conductor_Nodal_Normal.mo`, `CryogenicHeatExchange/G10_Conductor_Nodal_Warp.mo`, `CryogenicHeatExchange/G10_Supports.mo` |
| OFHC copper conductivity and specific heat | `CryogenicHeatExchange/Cu_Conductivity.mo`, `CryogenicHeatExchange/Cu_Heat_Capacitor.mo`, `CryogenicHeatExchange/Cu_Heat_Conductor.mo`, `CryogenicHeatExchange/Cu_Straps.mo`, `CryogenicHeatExchange/Cu_Straps_Nodal.mo` |
| 304 stainless-steel conductivity and specific heat | `CryogenicHeatExchange/SS304_Conductor.mo`, `CryogenicHeatExchange/SS304_Heat_Capacitor.mo`, `CryogenicHeatExchange/SS304_Conductor_Nodal.mo` |
| Teflon conductivity and specific heat | `CryogenicHeatExchange/Teflon_conductor.mo`, `CryogenicHeatExchange/Teflon_heat_capacitor.mo` |
| Invar 36 thermal-conductivity source page | `CryogenicHeatExchange/Invar36_Conductor.mo` |
| Indium specific heat | `CryogenicHeatExchange/Indium_Heat_Capacitor.mo` |



Source: https://trc.nist.gov/cryogenics/materials/materialproperties.htm

## Other material-property publications and data

The production component annotations also cite these sources for material-property correlations or data:

- **Aluminum 1100 specific heat:** B. J. McBride, S. Gordon, and M. A. Reno, *Thermodynamic Data for Fifty Reference Elements*, NASA Technical Paper 3287 (1993); and J. E. Jensen, W. A. Tuttle, R. B. Stewart, H. Brechna, and A. G. Prodell, *Brookhaven National Laboratory Selected Cryogenics Data Handbook*, volume 1 (1980). Used by `CryogenicHeatExchange/Al_Heat_Capacitor_1100.mo` and `CryogenicHeatExchange/Al_Conductor_Nodal_1100_Apiezon.mo`.
- **G-10 CR:** *Thermal Properties Database for Materials at Cryogenic Temperatures*, edited by Holly M. Veres, p. 4.503; J. C. Hust, *Thermal Conductivity of Glass Fiber/Epoxy Composite Support Bands for Cryogenic Dewars*, Phase II, National Bureau of Standards (1984); and G. Child, L. J. Erics, and R. L. Powell, *Thermal Conductivity of Solids at Room Temperature and Below*, NBS Monograph 131 (1973). Cited by the G-10 CR conductor, heat-capacitor, nodal, and support models.
- **Ti-6Al-4V:** O. Umezawa and K. Ishikawa, “Electrical and Thermal Conductivities and Magnetization of Some Austenitic Steels, Titanium and Titanium Alloys at Cryogenic Temperatures,” *Cryogenics*, 32(10), 873–880 (1992); H. W. Deem, W. D. Wood, and C. F. Lucks, “The Relationship Between Electrical and Thermal Conductivities of Titanium Alloys,” *Transactions of the Metallurgical Society of AIME*, 212, 520–523 (1958); W. T. Ziegler and J. C. Mullins, *Investigation of Fundamental Properties of Elements and Their Compounds Including the Rare Earths at Very Low Temperatures with Particular Emphasis upon Superconductivity*, Georgia Institute of Technology Final Report, Project A-504, AD0033651 (1961); and A. Cezairliyan, J. L. McClure, and R. Taylor, “Thermophysical Measurements on 90Ti-6Al-4V Alloy Above 1450 K Using a Transient (Subsecond) Technique,” *Journal of Research of the National Bureau of Standards* A, 81A(2/3), 251 (1977), DOI: 10.6028/jres.081a.014. Used by the Ti-6Al-4V conductor and heat-capacitor models.
- **ZnSe:** E. R. Schleiger and L. A. Webb, “Total Hemispherical Emittance of Irtran 2, 4, and 6 at Low Temperatures,” *Applied Optics*, 7(1), 33 (1968), DOI: 10.1364/AO.7.000033; J. C. Irwin and J. LaCombe, “Specific heats of ZnTe, ZnSe, and GaP,” *Journal of Applied Physics*, 45(2), 567 (1974), DOI: 10.1063/1.1663285; and K. C. Mills, *Thermodynamic Data for Inorganic Sulphides, Selenides and Tellurides* (1974). Used by `CryogenicHeatExchange/ZnSe_Heat_Capacitor.mo` for the cited Kodak Irtran 4 data.
- **Invar 36:** T. W. Watson and H. E. Robinson, “Thermal Conductivity of Some Commercial Iron-Nickel Alloys,” *Journal of Heat Transfer*, 83(4), 403–407 (1961), DOI: 10.1115/1.3683651; used by `CryogenicHeatExchange/Invar36_Conductor.mo`.
- **Calcium fluoride (CaF2):** Y.-Y. Qi et al., “Lattice dynamics and thermal conductivity of calcium fluoride via first-principles investigation,” *Journal of Applied Physics*, 119(9), 095103 (2016), DOI: 10.1063/1.4942841; and Corning Incorporated, *Calcium Fluoride (CaF2) Optical Material Product Information / Specification Sheet*, H0607. Used by `CryogenicHeatExchange/CaF2_Heat_Capacitor.mo` and `CryogenicHeatExchange/CaF2_Conductor.mo`; calibrated source tables and derivations are maintained in local reference materials.
- **Polycrystalline indium thermal conductivity:** C. Y. Ho, R. W. Powell, and P. E. Liley, *Thermal Conductivity of the Elements*, *Journal of Physical and Chemical Reference Data*, 1(2), 279–421 (1972), DOI: 10.1063/1.3253100; the indium table values reported in W/(cm·K) are converted to W/(m·K) and used by `CryogenicHeatExchange/Indium_Conductor.mo`.
- **Zerodur:** R. B. Roberts, R. J. Tainsh, and G. K. White, “Thermal properties of Zerodur at low temperatures,” *Cryogenics*, 22(11), 566–568 (1982), DOI: 10.1016/0011-2275(82)90002-9; cited by the Zerodur conductor model.
- **ZnSe thermal conductivity:** J. R. Koenig, *Thermostructural Evaluation of Four Infrared Seeker Dome Materials, Part 2. Thermal and Mechanical Properties*, NWC TP 6539 (1985); used by `CryogenicHeatExchange/ZnSe_Conductor.mo`.



## Manufacturer, supplier, and product data

The component annotations identify the following source documents, curves, or product data:

- **Apiezon N grease:** M and I Materials Ltd., *Apiezon N Vacuum Greases Properties Table*, conductivity data used by `CryogenicHeatExchange/ApiezonN_Heat_Conductor.mo` and the optional grease conductors in `CryogenicHeatExchange/Cu_Straps_Nodal.mo`. Source: https://www.apiezon.com/products/vacuum-greases/vacuum-greases-properties-table
- **Bluefors/Cryomech AL230:** *Cryocooler Capacity Curves: AL230 with CPA2850*, user-supplied 60 Hz and 50 Hz graph images, used by `CryogenicHeatExchange/Cryomech_AL230.mo`. The model also cites R. Radebaugh, A. O'Gallagher, and J. Gary (2007), “Proposed Rapid Cooldown Technique for Pulse Tube Cryocoolers,” *Cryocoolers 14*, pp. 231–240, and the Oerlikon Leybold Vacuum *Cryogenics & Cryopumps Catalog* (2010), section C12. Transfer of the AL300 normalized plateau to AL230 is identified in the model as an engineering assumption, not AL230 manufacturer data.
- **Bluefors/Cryomech AL300:** AL300 Gifford–McMahon Cryocooler Specifications, cited with the Radebaugh et al. (2007) paper above for the capacity curve and warm-end mass-flow formulation; used by `CryogenicHeatExchange/Cryomech_AL300.mo`.
- **Bluefors/Cryomech AL600:** *Cryocooler Capacity Curve: AL600 with CPA1114* (2024), with the Radebaugh et al. (2007) paper as an AL300 full-range benchmark and the Oerlikon Leybold Vacuum *Cryogenics & Cryopumps Catalog* (2010), section C12; used by `CryogenicHeatExchange/Cryomech_AL600.mo`. Its annotation describes high-temperature points as estimates rather than manufacturer ratings.
- **Bluefors PT60 and PT90:** Bluefors Cryocooler Technologies Inc., *PT60 with CP103 Cryocooler Capacity Curve* (July 28, 2025), used by `CryogenicHeatExchange/Cryomech_PT60_CP103.mo`; and *Cryomech Cryocooler Capacity Curve: PT90 with CPA2850* (July 28, 2025), used by `CryogenicHeatExchange/Cryomech_PT90.mo`. The PT60 annotation says its extrapolation above 80 K scales PT60 capacity using the PT90 curve and is an engineering estimate, not manufacturer-certified PT60 performance.
- **Sunpower CryoTel GT:** Sunpower, Inc. (AMETEK), *CryoTel GT and GTLT Stirling Cryocoolers: Specification & Performance Curve*; *Installation and Operation Manual for the CryoTel GT Cryocooler and Gen II Controller*, Rev. 8 (2016); *CryoTel Family Free-Piston Stirling Cryocoolers Operating Instructions*, Version 5 (2010); and *CryoTel Cryocoolers Integral Series Product Brochure* (2021). The model also cites V. Kotsubo et al., “The GTLT cryocooler, a low temperature variant of CryoTel GT,” *IOP Conference Series: Materials Science and Engineering*, 1240(1), 012126 (2022), DOI: 10.1088/1757-899X/1240/1/012126; and I. M. McKinley, D. L. Johnson, and J. I. Rodriguez, “Thermal Vacuum Performance and Characterization Testing of the Sunpower CryoTel GT Cryocooler,” *Cryocoolers 24* (2026), pp. 179–188. Used by `CryogenicHeatExchange/Cryotel_GT.mo`.
- **Leybold COOLPOWER 140 T:** Leybold GmbH, *Full Line Catalog*, Edition 2025/2, Chapter 040, pp. 109–110; *High Vacuum Pumps Catalog* (2016/2018 editions), load map archived by Ideal Vacuum; and A. Neumann and M. Brchnelova, “Modelling of Cryopumps for Space Electric Propulsion Usage,” German Aerospace Center (DLR) (February 2024), Fig. 9. Used by `CryogenicHeatExchange/Leybold_140T.mo`; the annotation distinguishes catalog ratings and load-map data from its high-temperature engineering estimate.
- **Coolcat 2 NW multilayer insulation:** RUAG Space GmbH, *Thermal Insulation Products*, product catalogue, footer identifier 05/14 (May 2014), p. 9, “Coolcat 2 NW”; used by `CryogenicHeatExchange/Coolcat_2_NW_MLI_Empirical.mo` and `CryogenicHeatExchange/Coolcat_2_NW_MLI_Network.mo`. The annotations note that catalogue heat-flux entries are greater-than thresholds, not exact measured predictions.
- **Zerodur:** SCHOTT *Optical Glass Product Brochure* (specific-heat data) and SCHOTT Zerodur datasheet (conductivity data); used by the Zerodur heat-capacitor and conductor models, respectively.

Manufacturer, supplier, and product names are used for identification and attribution. Except for the PT60/PT90 curve dates and other editions explicitly stated above, source versions are not identified in the component annotations. The annotations do not identify licences for these materials. Original manufacturer documents and graphics are not included in the Git release.
