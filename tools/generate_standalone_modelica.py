import re
from pathlib import Path


def extract_block(text: str, name: str) -> str:
    """Extract a complete class/model block by name from monolithic text.

    Matches either:
      class <name> ... end <name>;
    or
      model <name> ... end <name>;
    using a non-greedy DOTALL pattern.
    """

    pattern = re.compile(
        rf"(?s)\b(class|model)\s+{re.escape(name)}\b.*?end\s+{re.escape(name)};"
    )
    m = pattern.search(text)
    if not m:
        raise SystemExit(f"ERROR: Could not find definition for {name} in monolithic file")
    return m.group(0)


def main() -> None:
    base = Path("CryogenicHeatExchange")
    mono = base / "CryogenicHeatExchange, MODELICA 4.0.mo"

    if not mono.is_file():
        raise SystemExit(f"Monolithic file not found: {mono}")

    text = mono.read_text(encoding="utf-8")

    # Canonical definitions that should exist as standalone .mo files
    names = [
        "Zerodur_Heat_Capacitor",
        "Cu_Heat_Capacitor",
        "Cu_Heat_Conductor",
        "G10_Conductor",
        "ApiezonN_Heat_Conductor",
        "Min_T_Clamp_Param",
        "Min_T_Clamp_Input",
        "Rad_To_Enclosure",
        "Rad_Two_Surfaces",
        "Al_Foil_MLI",
        "Coolcat_2_NW_MLI_Network",
        "Coolcat_2_NW_MLI_Empirical",
        "Cu_Straps",
        "Al_Conductor_1100",
    ]

    created: list[Path] = []

    for name in names:
        out_path = base / f"{name}.mo"
        if out_path.exists():
            continue

        block = extract_block(text, name)
        out_text = "within CryogenicHeatExchange;\n\n" + block + "\n"
        out_path.write_text(out_text, encoding="utf-8")
        created.append(out_path)

    # Now promote nested helper models from Al_Conductor_Nodal_1100.mo
    nodal_path = base / "Al_Conductor_Nodal_1100.mo"
    if not nodal_path.is_file():
        raise SystemExit(f"Nodal helper host file not found: {nodal_path}")

    nodal_text = nodal_path.read_text(encoding="utf-8")

    for helper in ["SegmentConductor", "NodeHeatCapacitor"]:
        out_path = base / f"{helper}.mo"
        if out_path.exists():
            continue

        pat = re.compile(rf"(?s)model\s+{re.escape(helper)}\b.*?end\s+{re.escape(helper)};")
        m = pat.search(nodal_text)
        if not m:
            raise SystemExit(
                f"ERROR: Could not find nested model {helper} in {nodal_path}"
            )
        block = m.group(0)
        out_text = "within CryogenicHeatExchange;\n\n" + block + "\n"
        out_path.write_text(out_text, encoding="utf-8")
        created.append(out_path)

    if created:
        print("CREATED_FILES_START")
        for p in created:
            print(p)
        print("CREATED_FILES_END")
    else:
        print("NO_FILES_CREATED")


if __name__ == "__main__":
    main()
