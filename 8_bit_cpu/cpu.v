// 8-bit ALU for the educational CPU project
// SEL: 000 ADD, 001 SUB, 010 AND, 011 OR,
//      100 NOT, 101 SHL, 110 SHR, 111 PASS A
`timescale 1ns / 1ps
module cpu(
    input  wire [7:0] A,
    input  wire [7:0] B,
    input  wire [2:0] SEL,
    output reg  [7:0] Y,
    output reg        Z,
    output reg        N,
    output reg        V
);
    reg [8:0] ext;
    reg signed_overflow;

    always @* begin
        Y = 8'h00;
        ext = 9'h000;
        signed_overflow = 1'b0;
        V = 1'b0;

        case (SEL)
            3'b000: begin // ADD
                ext = {1'b0,A} + {1'b0,B};
                Y = ext[7:0];
                signed_overflow = (~(A[7] ^ B[7])) & (A[7] ^ Y[7]);
                V = signed_overflow;
            end
            3'b001: begin // SUB
                ext = {1'b0,A} - {1'b0,B};
                Y = ext[7:0];
                signed_overflow = (A[7] ^ B[7]) & (A[7] ^ Y[7]);
                V = signed_overflow;
            end
            3'b010: Y = A & B;
            3'b011: Y = A | B;
            3'b100: Y = ~A;
            3'b101: Y = {A[6:0],1'b0};
            3'b110: Y = {1'b0,A[7:1]};
            3'b111: Y = A;
            default: Y = 8'h00;
        endcase

        Z = (Y == 8'h00);
        N = Y[7];
    end
endmodule

// Simple 8-bit educational CPU with manual switch instruction entry.
// One clock edge with EXECUTE=1 executes the currently selected instruction.
// Opcode and register fields are entered with switches; IMM is an 8-bit switch bank.
module cpu8(
    input  wire       CLK,
    input  wire       RESET,
    input  wire       EXECUTE,
    input  wire [3:0] OPCODE,
    input  wire [1:0] RD,
    input  wire [1:0] RS,
    input  wire [1:0] MODE,      // 00 immediate, 01 direct, 10 indirect
    input  wire [7:0] IMM,
    output reg  [7:0] BUS,
    output reg  [7:0] PC,
    output reg  [7:0] IR,
    output reg  [7:0] MAR,
    output reg  [7:0] MBR,
    output reg        ZERO,
    output reg        NEGATIVE,
    output reg        OVERFLOW,
    output reg  [7:0] A,
    output reg  [7:0] B,
    output reg  [7:0] C,
    output reg  [7:0] D
);
    // 256 x 8 external memory
    reg [7:0] MEM [0:255];

    reg [7:0] regs [0:3];
    reg [7:0] operand;
    reg [7:0] effective_addr;
    reg [7:0] result;
    reg [8:0] ext_result;
    reg [7:0] rd_value;
    reg [7:0] rs_value;
    reg [7:0] address_value;
    reg ov;

    integer i;

    // Opcodes
    localparam OP_ADD   = 4'h0;
    localparam OP_SUB   = 4'h1;
    localparam OP_AND   = 4'h2;
    localparam OP_OR    = 4'h3;
    localparam OP_NOT   = 4'h4;
    localparam OP_SHL   = 4'h5;
    localparam OP_SHR   = 4'h6;
    localparam OP_LOAD  = 4'h7;
    localparam OP_STORE = 4'h8;
    localparam OP_MOV   = 4'h9;
    localparam OP_JMP   = 4'hA;
    localparam OP_JZ    = 4'hB;
    localparam OP_LDI   = 4'hC;
    localparam OP_CMP   = 4'hD;
    localparam OP_INC   = 4'hE;
    localparam OP_DEC   = 4'hF;

    // Read ports for the four general-purpose registers.
    always @* begin
        rd_value = regs[RD];
        rs_value = regs[RS];

        // Addressing-mode interpretation:
        // immediate: IMM itself; direct: MEM[IMM]; indirect: MEM[MEM[IMM]]
        effective_addr = IMM;
        operand = IMM;
        if (MODE == 2'b01) begin
            effective_addr = IMM;
            operand = MEM[IMM];
        end else if (MODE == 2'b10) begin
            effective_addr = MEM[IMM];
            operand = MEM[MEM[IMM]];
        end

        address_value = (MODE == 2'b10) ? MEM[IMM] : IMM;
    end

    // Sequential execution. Memory is byte-addressed.
    always @(posedge CLK or posedge RESET) begin
        if (RESET) begin
            PC <= 8'h00;
            IR <= 8'h00;
            MAR <= 8'h00;
            MBR <= 8'h00;
            BUS <= 8'h00;
            ZERO <= 1'b0;
            NEGATIVE <= 1'b0;
            OVERFLOW <= 1'b0;
            for (i=0; i<4; i=i+1) regs[i] <= 8'h00;
            // Initialize memory to zero for deterministic simulation.
            for (i=0; i<256; i=i+1) MEM[i] <= 8'h00;
        end else if (EXECUTE) begin
            IR <= {OPCODE, RD, RS};
            PC <= PC + 8'h01;
            ov = 1'b0;
            result = 8'h00;
            ext_result = 9'h000;

            case (OPCODE)
                OP_ADD: begin
                    ext_result = {1'b0,rd_value} + {1'b0,rs_value};
                    result = ext_result[7:0];
                    ov = (~(rd_value[7]^rs_value[7])) & (rd_value[7]^result[7]);
                    regs[RD] <= result;
                    BUS <= result;
                    ZERO <= (result == 0);
                    NEGATIVE <= result[7];
                    OVERFLOW <= ov;
                end
                OP_SUB: begin
                    ext_result = {1'b0,rd_value} - {1'b0,rs_value};
                    result = ext_result[7:0];
                    ov = (rd_value[7]^rs_value[7]) & (rd_value[7]^result[7]);
                    regs[RD] <= result;
                    BUS <= result;
                    ZERO <= (result == 0);
                    NEGATIVE <= result[7];
                    OVERFLOW <= ov;
                end
                OP_AND: begin
                    result = rd_value & rs_value;
                    regs[RD] <= result; BUS <= result;
                    ZERO <= (result == 0); NEGATIVE <= result[7]; OVERFLOW <= 1'b0;
                end
                OP_OR: begin
                    result = rd_value | rs_value;
                    regs[RD] <= result; BUS <= result;
                    ZERO <= (result == 0); NEGATIVE <= result[7]; OVERFLOW <= 1'b0;
                end
                OP_NOT: begin
                    result = ~rd_value;
                    regs[RD] <= result; BUS <= result;
                    ZERO <= (result == 0); NEGATIVE <= result[7]; OVERFLOW <= 1'b0;
                end
                OP_SHL: begin
                    result = {rd_value[6:0],1'b0};
                    regs[RD] <= result; BUS <= result;
                    ZERO <= (result == 0); NEGATIVE <= result[7]; OVERFLOW <= 1'b0;
                end
                OP_SHR: begin
                    result = {1'b0,rd_value[7:1]};
                    regs[RD] <= result; BUS <= result;
                    ZERO <= (result == 0); NEGATIVE <= result[7]; OVERFLOW <= 1'b0;
                end
                OP_LOAD: begin
                    MAR <= address_value;
                    MBR <= operand;
                    regs[RD] <= operand;
                    BUS <= operand;
                    ZERO <= (operand == 0);
                    NEGATIVE <= operand[7];
                    OVERFLOW <= 1'b0;
                end
                OP_STORE: begin
                    if (MODE == 2'b01)
                        MAR <= IMM;
                    else if (MODE == 2'b10)
                        MAR <= MEM[IMM];
                    else
                        MAR <= IMM;
                    MBR <= rd_value;
                    MEM[(MODE == 2'b10) ? MEM[IMM] : IMM] <= rd_value;
                    BUS <= rd_value;
                end
                OP_MOV: begin
                    regs[RD] <= rs_value;
                    BUS <= rs_value;
                    ZERO <= (rs_value == 0);
                    NEGATIVE <= rs_value[7];
                    OVERFLOW <= 1'b0;
                end
                OP_JMP: begin
                    PC <= address_value;
                end
                OP_JZ: begin
                    if (ZERO)
                        PC <= address_value;
                end
                OP_LDI: begin
                    regs[RD] <= IMM;
                    BUS <= IMM;
                    ZERO <= (IMM == 0);
                    NEGATIVE <= IMM[7];
                    OVERFLOW <= 1'b0;
                end
                OP_CMP: begin
                    result = rd_value - rs_value;
                    ov = (rd_value[7]^rs_value[7]) & (rd_value[7]^result[7]);
                    ZERO <= (result == 0);
                    NEGATIVE <= result[7];
                    OVERFLOW <= ov;
                    BUS <= result;
                end
                OP_INC: begin
                    result = rd_value + 8'h01;
                    ov = (rd_value == 8'h7F);
                    regs[RD] <= result; BUS <= result;
                    ZERO <= (result == 0); NEGATIVE <= result[7]; OVERFLOW <= ov;
                end
                OP_DEC: begin
                    result = rd_value - 8'h01;
                    ov = (rd_value == 8'h80);
                    regs[RD] <= result; BUS <= result;
                    ZERO <= (result == 0); NEGATIVE <= result[7]; OVERFLOW <= ov;
                end
                default: begin
                    BUS <= 8'h00;
                end
            endcase
        end
    end

    // Expose register contents for observation in Logisim-style test benches.
    always @* begin
        A = regs[0];
        B = regs[1];
        C = regs[2];
        D = regs[3];
    end
endmodule