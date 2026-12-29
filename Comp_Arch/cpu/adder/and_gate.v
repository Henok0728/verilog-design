module and_gate(
    input [7:0] a,
    input [7:0] b,
    output reg [7:0] result
);

integer i;

always @(*) begin
    result = 0;

    for (i = 0; i < 8; i = i + 1) begin
        result[i] = a[i] & b[i];
    end
end

endmodule