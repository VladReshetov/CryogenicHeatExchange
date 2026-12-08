# Third-Party Notices

This repository contains software that depends on, invokes, or uses data from third-party sources. Those materials remain subject to their own terms. See `LICENSE` for the licence covering this project's BSD-3-Clause code.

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

Several models use published equations, coefficients, or numerical material-property data from the National Institute of Standards and Technology Cryogenic Technologies Group. Applicable NIST notices and disclaimers remain in force.

| Source material | Repository usage | Version/licence information |
| --- | --- | --- |
| 6061-T6 aluminum properties | `CryogenicHeatExchange/Al_Conductor_6061.mo`, `CryogenicHeatExchange/Al_Heat_Capacitor_6061.mo` | Page revision and licence not identified |
| G-10CR properties | `CryogenicHeatExchange/G10_Conductor_Normal.mo`, `CryogenicHeatExchange/G10_Conductor_Warp.mo`, `CryogenicHeatExchange/G10_Heat_Capacitor.mo` | Page revision and licence not identified |
| OFHC copper properties and NIST Monograph 177 | Copper conductor and heat-capacitor models under `CryogenicHeatExchange/` | Monograph published 1992; source terms remain applicable |
| Stainless-steel properties | `CryogenicHeatExchange/SS304_Conductor.mo`, `CryogenicHeatExchange/SS304_Heat_Capacitor.mo` | Source version and licence not identified |
| Teflon properties | `CryogenicHeatExchange/Teflon_conductor.mo`, `CryogenicHeatExchange/Teflon_heat_capacitor.mo` | Page revision and licence not identified |

Local archived NIST pages are excluded from the Git release.

Source: https://trc.nist.gov/cryogenics/materials/materialproperties.htm

## Manufacturer performance and material data

Some models contain numerical performance points or fitted curves derived from manufacturer publications:

- Bluefors Cryocooler Technologies Inc., PT60 with CP103 Cryocooler Capacity Curve, issued July 28, 2025; used in `CryogenicHeatExchange/Cryomech_PT60_CP103.mo`; source document name is recorded in that file; licence not identified.
- Cryomech PT90 with CPA2850 Cryocooler Capacity Curve; used in `CryogenicHeatExchange/Cryomech_PT90.mo`; local source details are recorded in `memory-bank/reference_verification.md`; licence not identified.
- Cryomech AL230 and AL600 performance information; used in `CryogenicHeatExchange/Cryomech_AL230.mo` and `CryogenicHeatExchange/Cryomech_AL600.mo`; exact publication version and licence not identified.
- CryoTel GT performance information; used in `CryogenicHeatExchange/Cryotel_GT.mo`; exact publication version and licence not identified.
- Leybold 140T performance information; used in `CryogenicHeatExchange/Leybold_140T.mo`; exact publication version and licence not identified.
- RUAG Space GmbH, *Thermal Insulation Products*, product catalogue (footer identifier 05/14), p. 9, “Coolcat 2 NW”; performance information is used in `CryogenicHeatExchange/Coolcat_2_NW_MLI_Empirical.mo` and `CryogenicHeatExchange/Coolcat_2_NW_MLI_Network.mo`. The supplied PDF is external to this repository; its licence is not identified.
- SCHOTT Zerodur material information; used in the Zerodur files under `CryogenicHeatExchange/`; exact publication version and licence not identified.

Manufacturer and product names are used only for identification and attribution. Original manufacturer documents and graphics are not included in the Git release.

## Scientific references

Some material-property correlations are based on scientific publications cited in the relevant Modelica documentation. These include works by Watson and Robinson (1961), Simon, Drexler, and Reed (NIST Monograph 177, 1992), Ho, Powell, and Liley (1972), Umezawa and Ishikawa (1992), Roberts, Tainsh, and White (1982), Filoni and Rocchini (1987), Tye, Hayden, and Spinney (1972), Deem, Wood, and Lucks (1958), and J.R. Koenig (1985), *Thermostructural Evaluation of Four Infrared Seeker Dome Materials, Part 2. Thermal and Mechanical Properties*, NWC TP 6539. Their repository usage and available DOI information are recorded in `memory-bank/reference_verification.md` and in the relevant Modelica files. The publications are not bundled in this repository, their licences were not identified, and copyright remains with their respective authors and publishers.
