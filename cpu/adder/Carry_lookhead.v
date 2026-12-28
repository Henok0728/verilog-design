module carry_lookhead(
    input [7:0] a,
    input [7:0] b,
    input control,
    output [7:0] result,
    output overflow
    );
    wire [7:0] b_mode,carry;
    xor_gate complement(
       .a(b),
       .b({8{control}}),
       .out(b_mode)
    );
    
