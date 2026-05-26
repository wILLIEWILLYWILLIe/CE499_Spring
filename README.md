# CE499 Spring — Phase-Locked Loop (PLL)

A charge-pump PLL designed in Cadence Virtuoso with the **gsclib045**
standard-cell library and the **gpdk045** 45 nm PDK.

## Goal

Build a PLL that generates a **4.8 GHz** clock locked to a **100 MHz**
reference, using a ÷48 feedback divider.

```
ref ─▶ PFD ─▶ Charge Pump ─▶ Loop Filter ─▶ VCO ─▶ out (4.8 GHz)
        ▲                                          │
        └──────────────  ÷48 Divider  ◀────────────┘
```

## Current state

| Block | Status |
|-------|--------|
| PFD (NOR-based) | schematic + synthesis + layout |
| Charge pump | schematic |
| Loop filter (R1=125k, C1=0.53p, C2=0.053p) | schematic |
| VCO (current-starved ring) | schematic + characterized |
| Divider ÷48 (TSPC DFFs) | schematic |
| **Closed-loop PLL** | **locks at 4.8 GHz / 100 MHz** ✅ |

VCO characterization sweep:

![VCO sweep](Fig/vco_inv_div_tb_figure.png)

## Notes

Full design log, formulas, and decisions are in **[note.md](note.md)**.

Virtuoso and Genus environments conflict — source in separate shells:

```sh
source env.sh         # Virtuoso
source env_genus.sh   # Genus
```
