`timescale 1ns / 1ps
module carry_lookhead_tb;
reg [7:0] a;
reg [7:0] b;
reg control;
wire [7:0] result;
carry_lookhead uut (
    .a(a),
    .b(b),
    .control(control),
    .result(result),
);
initial begin 
    a = 0; b = 0;
    #10; 
    a=8'b11000000;b=8'b11000000;c=0;#10;
    $display("Add: result %b", result);
    #10; 
    a=8'b00000001;b=8'b00001000;c=0;#10;
    $display("Add: result %b", result);
    #10; 
    a=8'b10000010;b=8'b10000010;c=0;#10;
    $display("Add: result %b", result);
end

endmodule