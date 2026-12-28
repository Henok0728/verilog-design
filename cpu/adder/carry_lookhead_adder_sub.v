module carry_lookhead_adder_sub(
    input [7:0] a,
    input [7:0] b,
    input control,
    output [7:0] result
    );
    wire [7:0] b_mode,c,carry,generator,propagator;
    wire zero,negative,sign,overflow;
    xor_gate complement(
       .a(b),
       .b({8{control}}),
       .out(b_mode)
    );
    xor_gate gen(
        .a(a),
        .b(b_mode),
        .out(generator)
    );
    and_gate prop(
        .a(a),
        .b(b_mode),
        .result(propagator)
    );
    assign c[0] = control;
    always @(*) begin
        c[0] = control;
        for (i = 1; i < 8; i = i + 1) begin
            c[i] = propagator[i-1] | (generator[i-1] & c[i-1]);
        end
    end
    assign carry = generator ^ c;
    assign result = propagator ^ carry;
    assign overflow = c[7] ^ c[6];
    assign sign = result[7];
    assign zero = ~|result;
endmodule