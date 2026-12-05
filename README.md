# RV32I Core

WIP single-cycle RISC-V (RV32I) core.

<!-- TODO: 2–3 sentences. What it is, what it runs on, how it's used. -->

| | |
|---|---|
| Board | Digilent Basys 3 (Artix-7 XC7A35T) |
| Clock | 100 MHz |
| Fmax (est.) | <!-- from `make bit`: TIMING line / timing_summary.rpt --> |
| Resources | <!-- LUTs / FFs / BRAM from util.rpt --> |
| Verification | Verilator + cocotb |

## Block diagram

```mermaid
flowchart LR
    a[Input] --> b[Block] --> c[Output]
```

## How it works

<!-- TODO: the core idea, in your own words. -->

## Design decisions

<!-- TODO: one short paragraph or bullet per trade-off. Interviewers read this section most closely. -->

## Verification

| Test | Checks |
|---|---|
| <!-- name --> | <!-- what it proves --> |

## Results

| Resource | Used | Available |
|---|---|---|
| Slice LUTs | | 20800 |
| Slice registers | | 41600 |
| Block RAM tiles | | 50 |

| Timing | |
|---|---|
| WNS | ns |
| WHS | ns |

## Building and running

Requirements: Vivado 2026.1, Verilator 5, [uv](https://docs.astral.sh/uv/).

```sh
make lint    # Verilator lint of the full design
make test    # cocotb tests (WAVES=1 make test to dump waveforms)
make bit     # Vivado build: bitstream + reports in build/impl/
make clean
```

```
rtl/          design sources (.v / .sv)
constraints/  XDC (Basys 3 master file, unused pins commented out)
mem/          $readmemh memory init files
scripts/      Vivado non-project build script
tb/           cocotb tests
docs/         diagrams, notes, plots
```

## Limitations and roadmap

- [ ] <!-- TODO -->
