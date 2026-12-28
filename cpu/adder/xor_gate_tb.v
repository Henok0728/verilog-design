`timescale 1ns/1ps
module xor_gate_tb;

    // Inputs
    reg [7:0] a, b;

    // Outputs
    wire [7:0] result;

    // Instantiate the Unit Under Test (UUT)
    xor_gate uut (
        .a(a), 
        .b(b), 
        .result(result)
    );

    initial begin
        // Initialize Inputs
        a = 0; b = 0;
        #10; // Wait for global reset and -8+(-8) = overflow
        a=8'b11000000;b=8'b11000000;#10;
        $display("Add: result %b", result);
        #10; // Wait for global reset and 0 < 3== less = 1
        a=8'b00000001;b=8'b00001000;#10;
        $display("Add: result %b", result);
        #10; // Wait for global reset and -2 - (- 2) = 0
        a=8'b10000010;b=8'b10000010;#10;
        $display("Add: result %b", result);
    end
endmodule