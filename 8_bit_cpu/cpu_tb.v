`timescale 1ns/1ps

module cpu_tb;
    // -----------------------------
    // 1. alu8 signals
    // -----------------------------
    reg  [7:0] alu_A;
    reg  [7:0] alu_B;
    reg  [2:0] alu_SEL;
    wire [7:0] alu_Y;
    wire       alu_Z;
    wire       alu_N;
    wire       alu_V;

    cpu u_alu (
        .A(alu_A),
        .B(alu_B),
        .SEL(alu_SEL),
        .Y(alu_Y),
        .Z(alu_Z),
        .N(alu_N),
        .V(alu_V)
    );

    // -----------------------------
    // 2. cpu8 signals
    // -----------------------------
    reg        CLK;
    reg        RESET;
    reg        EXECUTE;
    reg  [3:0] OPCODE;
    reg  [1:0] RD;
    reg  [1:0] RS;
    reg  [1:0] MODE;
    reg  [7:0] IMM;

    wire [7:0] BUS;
    wire [7:0] PC;
    wire [7:0] IR;
    wire [7:0] MAR;
    wire [7:0] MBR;
    wire       ZERO;
    wire       NEGATIVE;
    wire       OVERFLOW;
    wire [7:0] A;
    wire [7:0] B;
    wire [7:0] C;
    wire [7:0] D;

  cpu8 uut (
        .CLK(CLK),
        .RESET(RESET),
        .EXECUTE(EXECUTE),
        .OPCODE(OPCODE),
        .RD(RD),
        .RS(RS),
        .MODE(MODE),
        .IMM(IMM),
        .BUS(BUS),
        .PC(PC),
        .IR(IR),
        .MAR(MAR),
        .MBR(MBR),
        .ZERO(ZERO),
        .NEGATIVE(NEGATIVE),
        .OVERFLOW(OVERFLOW),
        .A(A),
        .B(B),
        .C(C),
        .D(D)
    );  

    // 100 MHz test clock (10 ns period)
    initial CLK = 1'b0;
    always #5 CLK = ~CLK;

    // Helper task for ALU directed checks
    task check_alu(
        input [7:0] a,
        input [7:0] b,
        input [2:0] sel,
        input [7:0] exp_y,
        input       exp_z,
        input       exp_n,
        input       exp_v,
        input [8*20-1:0] label
    );
    begin
        alu_A = a;
        alu_B = b;
        alu_SEL = sel;
        #1;
        if (alu_Y !== exp_y || alu_Z !== exp_z || alu_N !== exp_n || alu_V !== exp_v) begin
            $display("[FAIL][ALU %0s] A=%h B=%h SEL=%b -> Y=%h Z=%b N=%b V=%b (exp Y=%h Z=%b N=%b V=%b)",
                     label, a, b, sel, alu_Y, alu_Z, alu_N, alu_V, exp_y, exp_z, exp_n, exp_v);
            $fatal(1);
        end else begin
            $display("[PASS][ALU %0s] A=%h B=%h SEL=%b -> Y=%h Z=%b N=%b V=%b",
                     label, a, b, sel, alu_Y, alu_Z, alu_N, alu_V);
        end
    end
    endtask

    // Helper task to execute one manual-switch CPU instruction
    task step_cpu(
        input [3:0] op,
        input [1:0] rd,
        input [1:0] rs,
        input [1:0] mode,
        input [7:0] imm,
        input [8*24-1:0] label
    );
    begin
        @(negedge CLK);
        OPCODE  = op;
        RD      = rd;
        RS      = rs;
        MODE    = mode;
        IMM     = imm;
        EXECUTE = 1'b1;

        @(posedge CLK);
        #1;
        $display("[CPU %-20s] PC=%h IR=%h MAR=%h MBR=%h BUS=%h | A=%h B=%h C=%h D=%h | Z=%b N=%b V=%b",
                 label, PC, IR, MAR, MBR, BUS, A, B, C, D, ZERO, NEGATIVE, OVERFLOW);

        @(negedge CLK);
        EXECUTE = 1'b0;
    end
    endtask

    initial begin
        // Waveform dump for GTKWave / Surfer / EDA Playground
        $dumpfile("alu8_cpu8.vcd");
        $dumpvars(0, cpu_tb);

        // Initialize inputs
        alu_A = 8'h00; alu_B = 8'h00; alu_SEL = 3'b000;
        RESET = 1'b1; EXECUTE = 1'b0;
        OPCODE = 4'h0; RD = 2'd0; RS = 2'd0; MODE = 2'd0; IMM = 8'h00;

        // -----------------------------
        // Part A: Directed ALU tests
        // -----------------------------
        check_alu(8'h15, 8'h22, 3'b000, 8'h37, 1'b0, 1'b0, 1'b0, "ADD_OK");
        check_alu(8'h7F, 8'h01, 3'b000, 8'h80, 1'b0, 1'b1, 1'b1, "ADD_OVF");
        check_alu(8'h10, 8'h10, 3'b001, 8'h00, 1'b1, 1'b0, 1'b0, "SUB_ZERO");
        check_alu(8'h80, 8'h01, 3'b001, 8'h7F, 1'b0, 1'b0, 1'b1, "SUB_OVF");
        check_alu(8'hF0, 8'h3C, 3'b010, 8'h30, 1'b0, 1'b0, 1'b0, "AND");
        check_alu(8'hF0, 8'h0F, 3'b011, 8'hFF, 1'b0, 1'b1, 1'b0, "OR");
        check_alu(8'h00, 8'h00, 3'b100, 8'hFF, 1'b0, 1'b1, 1'b0, "NOT_FF");
        check_alu(8'h81, 8'h00, 3'b101, 8'h02, 1'b0, 1'b0, 1'b0, "SHL");
        check_alu(8'h81, 8'h00, 3'b110, 8'h40, 1'b0, 1'b0, 1'b0, "SHR");
        check_alu(8'hA5, 8'h00, 3'b111, 8'hA5, 1'b0, 1'b1, 1'b0, "PASS_A");

        // -----------------------------
        // Part B: Reset & CPU program
        // -----------------------------
        #12;
        RESET = 1'b0;
        @(posedge CLK);

        // LDI R0(A), 0x7E
        step_cpu(4'hC, 2'd0, 2'd0, 2'b00, 8'h7E, "LDI A, 7E");
        // INC R0(A) -> 0x7F
        step_cpu(4'hE, 2'd0, 2'd0, 2'b00, 8'h00, "INC A -> 7F");
        // LDI R1(B), 0x01
        step_cpu(4'hC, 2'd1, 2'd0, 2'b00, 8'h01, "LDI B, 01");
        // ADD R0, R1 -> 0x80, OVERFLOW=1, NEGATIVE=1
        step_cpu(4'h0, 2'd0, 2'd1, 2'b00, 8'h00, "ADD A,B (OVF)");

        // STORE A to direct addr 0x20
        step_cpu(4'h8, 2'd0, 2'd0, 2'b01, 8'h20, "STORE A -> [20]");
        // LDI R2(C), 0x20 (pointer for indirect addressing)
        step_cpu(4'hC, 2'd2, 2'd0, 2'b00, 8'h20, "LDI C, 20");
        // STORE C to direct addr 0x21 (MEM[0x21] = 0x20)
        step_cpu(4'h8, 2'd2, 2'd0, 2'b01, 8'h21, "STORE C -> [21]");

        // LOAD R3(D) indirect via IMM=0x21 -> MEM[MEM[0x21]] = MEM[0x20] = 0x80
        step_cpu(4'h7, 2'd3, 2'd0, 2'b10, 8'h21, "LOAD D, [[21]]");

        // CMP R3(D), R0(A) -> 0x80 - 0x80 = 0x00, ZERO=1
        step_cpu(4'hD, 2'd3, 2'd0, 2'b00, 8'h00, "CMP D, A (Z=1)");
        // JZ to 0x50 (should jump because ZERO=1)
        step_cpu(4'hB, 2'd0, 2'd0, 2'b00, 8'h50, "JZ 50 (taken)");

        // DEC R1(B) -> 0x00, ZERO=1
        step_cpu(4'hF, 2'd1, 2'd0, 2'b00, 8'h00, "DEC B -> 00");
        // JMP to 0x10
        step_cpu(4'hA, 2'd0, 2'd0, 2'b00, 8'h10, "JMP 10");

        // Logical & shift checks on A
        step_cpu(4'h2, 2'd0, 2'd3, 2'b00, 8'h00, "AND A, D");
        step_cpu(4'h3, 2'd0, 2'd1, 2'b00, 8'h00, "OR A, B");
        step_cpu(4'h5, 2'd0, 2'd0, 2'b00, 8'h00, "SHL A");
        step_cpu(4'h6, 2'd0, 2'd0, 2'b00, 8'h00, "SHR A");
        step_cpu(4'h4, 2'd0, 2'd0, 2'b00, 8'h00, "NOT A");
        step_cpu(4'h9, 2'd2, 2'd0, 2'b00, 8'h00, "MOV C, A");

        // Basic assertions on final CPU state
        if (A !== 8'hFF || PC !== 8'h16 || ZERO !== 1'b0 || NEGATIVE !== 1'b1) begin
            $display("[FAIL][CPU ASSERT] Unexpected final state A=%h PC=%h ZERO=%b NEGATIVE=%b",
                     A, PC, ZERO, NEGATIVE);
            $fatal(1);
        end else begin
            $display("[PASS][CPU ASSERT] Final state A=%h PC=%h ZERO=%b NEGATIVE=%b",
                     A, PC, ZERO, NEGATIVE);
        end
        $display("ALL ALU AND CPU TESTS PASSED.");
        #20;
        $finish;
    end
endmodule