module generate(
    input [7:0] a,b,
    output [7:0] result,
);
integer i;
always @(*) begin
    result = 0;
    for (i = 0; i < 8; i = i + 1) begin
        result[i] = a[i] ^ b[i];
    end
end
