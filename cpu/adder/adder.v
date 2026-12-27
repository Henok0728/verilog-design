module adder(
    input [7:0] a,b,
    input control,
    output [7:0] result,
    output overflow
    );
    wire [7:0] b_mode,carry;
    assign b_mode = b ^ {8{control}};


endmodule
