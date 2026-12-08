// Developed by Vlad Reshetov, 2026.
// SPDX-License-Identifier: BSD-3-Clause

within CryogenicHeatExchange;

package tests
  "Test models for CryogenicHeatExchange components"

  annotation(
    uses(Modelica(version = "4.0.0")),
    Documentation(info = "<html>
      <p>
        This subpackage contains verification and regression test models for
        the classes in <code>CryogenicHeatExchange</code>. Each component
        should have at least one corresponding test model that exercises its
        behaviour with simple, physically interpretable scenarios.
      </p>
    </html>"));
end tests;
