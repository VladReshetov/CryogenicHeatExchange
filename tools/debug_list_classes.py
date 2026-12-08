"""Debug helper: list classes that OpenModelica sees in CryogenicHeatExchange.

This is intended to help diagnose cases where OMEdit doesn't show newly-added
models even though the files exist on disk.
"""

from __future__ import annotations

import sys


def main() -> int:
    # Make local package importable without requiring installation.
    sys.path.insert(0, "src")

    from modelica_reviewer import config, omc  # pylint: disable=import-error

    modelica_dir_posix = omc._to_posix_path(config.MODELICA_DIR)
    script = "\n".join(
        [
            "loadModel(Modelica);",
            f'cd("{modelica_dir_posix}");',
            'loadFile("package.mo");',
            "getClassNames(CryogenicHeatExchange, recursive=false);",
            "getErrorString();",
            "",
        ]
    )

    print("MODELICA_DIR:", config.MODELICA_DIR)
    print("--- OMC getClassNames(CryogenicHeatExchange) ---")
    print(omc._run_omc_script(script, timeout_seconds=60))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
