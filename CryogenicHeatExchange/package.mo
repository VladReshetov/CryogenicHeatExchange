// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

/**
 * @package CryogenicHeatExchange
 * @brief   A library containing models and test cases for cryogenic heat exchange components.
 *
 * This package provides a collection of Modelica models designed for simulating heat transfer
 * in cryogenic systems. It includes various components like heat conductors, heat capacitors,
 * and specific material implementations (e.g., Aluminum, Copper, G10, Invar).
 * The library also contains numerous test models to validate the behavior and performance
 * of these components under different cryogenic conditions.
 */
package CryogenicHeatExchange

  // Import necessary Modelica standard library components and units for thermal modeling.
  import Modelica.Thermal.HeatTransfer.Interfaces.Element1D;
  import Modelica.Units.SI;
  import Modelica.Thermal.HeatTransfer.Components.HeatCapacitor;
  import Modelica.Thermal.HeatTransfer.Interfaces;
  import Modelica.Math.log10;
  import Modelica.Thermal.HeatTransfer.Interfaces.HeatPort_a;
  import Modelica.Constants;

  // Annotation specifying the Modelica language version this package is compatible with.
  annotation(
    version = "1.1.0",
    versionDate = "2026-12-10",
    uses(Modelica(version = "4.0.0")),
    Documentation(info = "<html>
<h2>Licensing</h2>
<p>See <code>LICENSE</code> in the project root for the full licensing terms.</p>
<h2>How to Cite</h2>
<p>If you use this library for calculations, simulations, or data generation that result in a publication (such as a scientific paper, conference proceeding, or thesis), we kindly request that you cite this repository to support open science:</p>
<blockquote><b>Reshetov, V. (2026).</b> <i>Cryogenic Heat Exchange (Version 1.1.0)</i>. NRC Herzberg Astronomy and Astrophysics. Available at: <a href=\"https://github.com\">https://github.com</a></blockquote>
<p>Alternatively, you can export the citation in BibTeX format using the <code>CITATION.cff</code> file included in this repository.</p>
</html>"));

  /**
   * @section Test_Models
   * @brief   Collection of test models for various cryogenic components.
   *
   * The following models are specific test configurations or implementations of various
   * heat exchange components, often for different materials or specific applications.
   * They are typically used for validation, characterization, or as building blocks
   * for larger cryogenic systems.
   */
  // No need to list the models here, as they are now in their own files.
  // The Modelica tool will automatically find and include them based on the file structure.

end CryogenicHeatExchange;
