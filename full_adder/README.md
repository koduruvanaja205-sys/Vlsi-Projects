# Full Adder

1-bit full adder in Verilog with a self-checking testbench.

## Waveform
![Waveform](waveform.png)

## Run
    iverilog -o sim full_adder.v tb.v
    vvp sim
    gtkwave dump.vcd
