// Testbench for REQ_INSTRUCTION_DECODE
// Verifies instruction decode control signals latched into rMX* registers
// Uses Icarus Verilog compatible constructs

`timescale 1ns / 1ps

module tb_REQ_INSTRUCTION_DECODE;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    reg clk_i;
    reg rst_i;
    reg [15:0] iwb_dat_i;
    reg iwb_ack_i;
    reg [7:0] dwb_dat_i;
    reg dwb_ack_i;
    reg [1:0] int_i;
    reg [7:6] inte_i;

    wire wb_clk_o;
    wire wb_rst_o;
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0] iwb_dat_o;
    wire iwb_stb_o;
    wire iwb_we_o;
    wire [1:0] iwb_sel_o;
    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0] dwb_dat_o;
    wire dwb_stb_o;
    wire dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );

    // DUT internal state machine parameters (from specification)
    localparam [2:0] FSM_RUN = 4'h0;
    localparam [1:0] FSM_Q0 = 2'h0;
    localparam [1:0] FSM_Q1 = 2'h1;
    localparam [1:0] FSM_Q2 = 2'h2;
    localparam [1:0] FSM_Q3 = 2'h3;

    // DUT decode control signal parameters
    localparam [1:0] MXSRC_MASK = 2'h2;
    localparam [1:0] MXSRC_LIT  = 2'h3;
    localparam [1:0] MXSRC_WREG = 2'h0;
    localparam [1:0] MXSRC_FILE = 2'h1;

    localparam [1:0] MXTGT_MASK = 2'h2;
    localparam [1:0] MXTGT_LIT  = 2'h3;
    localparam [1:0] MXTGT_WREG = 2'h0;
    localparam [1:0] MXTGT_FILE = 2'h1;

    localparam [1:0] MXDST_NULL = 2'h0;
    localparam [1:0] MXDST_EXT  = 2'h1;
    localparam [1:0] MXDST_WREG = 2'h2;
    localparam [1:0] MXDST_FILE = 2'h3;

    localparam [3:0] MXALU_XOR  = 4'h0;
    localparam [3:0] MXALU_IOR  = 4'h1;
    localparam [3:0] MXALU_AND  = 4'h2;
    localparam [3:0] MXALU_SWAP = 4'h3;
    localparam [3:0] MXALU_ADD  = 4'h4;
    localparam [3:0] MXALU_ADDC = 4'h5;
    localparam [3:0] MXALU_SUB  = 4'h6;
    localparam [3:0] MXALU_SUBC = 4'h7;
    localparam [3:0] MXALU_RLNC = 4'h8;
    localparam [3:0] MXALU_RLC  = 4'h9;
    localparam [3:0] MXALU_RRNC = 4'hA;
    localparam [3:0] MXALU_RRC  = 4'hB;
    localparam [3:0] MXALU_NEG  = 4'hC;
    localparam [3:0] MXALU_MOVLB = 4'hC;
    localparam [3:0] MXALU_DAW  = 4'hD;
    localparam [3:0] MXALU_LFSR = 4'hE;
    localparam [3:0] MXALU_MUL  = 4'hF;

    localparam [1:0] MXBSR_BSR = 2'o3;
    localparam [1:0] MXBSR_BSA = 2'o2;
    localparam [1:0] MXBSR_LIT = 2'o1;
    localparam [1:0] MXBSR_NUL = 2'o0;

    localparam [2:0] MXSKP_SZ  = 3'o1;
    localparam [2:0] MXSKP_SNZ = 3'o2;
    localparam [2:0] MXSKP_SNC = 3'o3;
    localparam [2:0] MXSKP_SU  = 3'o4;
    localparam [2:0] MXSKP_SCC = 3'o7;
    localparam [2:0] MXSKP_NON = 3'o0;

    localparam [2:0] MXNPC_FAR   = 3'o3;
    localparam [2:0] MXNPC_NEAR  = 3'o2;
    localparam [2:0] MXNPC_BCC   = 3'o7;
    localparam [2:0] MXNPC_RET   = 3'o1;
    localparam [2:0] MXNPC_RESET = 3'o4;
    localparam [2:0] MXNPC_ISRH  = 3'o5;
    localparam [2:0] MXNPC_ISRL  = 3'o6;
    localparam [2:0] MXNPC_INC   = 3'o0;

    localparam [2:0] MXSTA_ALL  = 3'o7;
    localparam [2:0] MXSTA_CZN  = 3'o1;
    localparam [2:0] MXSTA_ZN   = 3'o2;
    localparam [2:0] MXSTA_Z    = 3'o3;
    localparam [2:0] MXSTA_C    = 3'o4;
    localparam [2:0] MXSTA_NONE = 3'o0;

    localparam [2:0] MXBCC_BZ   = 3'o0;
    localparam [2:0] MXBCC_BNZ  = 3'o1;
    localparam [2:0] MXBCC_BC   = 3'o2;
    localparam [2:0] MXBCC_BNC  = 3'o3;
    localparam [2:0] MXBCC_BOV  = 3'o4;
    localparam [2:0] MXBCC_BNOV = 3'o5;
    localparam [2:0] MXBCC_BN   = 3'o6;
    localparam [2:0] MXBCC_BNN  = 3'o7;

    localparam [1:0] MXSTK_PUSH = 2'o2;
    localparam [1:0] MXSTK_POP  = 2'o1;
    localparam [1:0] MXSTK_NONE = 2'o0;

    localparam [1:0] MXSHA_CALL = 2'o2;
    localparam [1:0] MXSHA_RET  = 2'o1;
    localparam [1:0] MXSHA_NONE = 2'o0;

    localparam [3:0] MXTBL_RD     = 4'h8;
    localparam [3:0] MXTBL_RDINC  = 4'h9;
    localparam [3:0] MXTBL_RDDEC  = 4'hA;
    localparam [3:0] MXTBL_RDPRE  = 4'hB;
    localparam [3:0] MXTBL_WT     = 4'hC;
    localparam [3:0] MXTBL_WTINC  = 4'hD;
    localparam [3:0] MXTBL_WTDEC  = 4'hE;
    localparam [3:0] MXTBL_WTPRE  = 4'hF;
    localparam [3:0] MXTBL_NOP    = 4'h0;

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // Task to apply reset and wait for core to enter FSM_RUN
    task automatic apply_reset;
        begin
            rst_i <= 1'b1;
            iwb_dat_i <= 16'h0000;
            iwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
            dwb_ack_i <= 1'b0;
            int_i <= 2'b00;
            inte_i <= 2'b00;
            repeat(10) @(posedge clk_i);
            rst_i <= 1'b0;
            // Wait for core to exit reset and start fetching
            repeat(10) @(posedge clk_i);
        end
    endtask

    // Task to drive an instruction and wait for decode latch
    // The core fetches in Q1, decodes in Q2, latches rMX* at end of Q2/start of Q3
    // We synchronize with iwb_stb_o to ensure proper fetch timing
    task automatic drive_instruction(input [15:0] instruction);
        reg [15:0] captured_instr;
        integer timeout;
        reg stb_seen;
        begin
            captured_instr = instruction;
            stb_seen = 1'b0;
            timeout = 0;
            // Wait for iwb_stb_o to be asserted (core requesting instruction)
            // Use while loop with timeout instead of break
            while ((stb_seen == 1'b0) && (timeout < 50)) begin
                @(posedge clk_i);
                timeout = timeout + 1;
                if (iwb_stb_o === 1'b1) begin
                    stb_seen = 1'b1;
                end
            end
            if (stb_seen == 1'b1) begin
                // Drive instruction on next negedge to avoid races
                @(negedge clk_i);
                iwb_dat_i <= captured_instr;
                iwb_ack_i <= 1'b1;
                @(posedge clk_i);
                @(negedge clk_i);
                iwb_ack_i <= 1'b0;
                iwb_dat_i <= 16'h0000;
                @(posedge clk_i);
            end else begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Timeout waiting for iwb_stb_o");
            end
            // Wait for decode to complete and rMX* to be latched
            // The core goes through Q2 (decode) then Q3 (latch)
            // We need to wait until the core is in Q3 or later
            // Wait several cycles to ensure decode is complete
            repeat(5) @(posedge clk_i);
        end
    endtask

    // Task to check rMX* decode signals via hierarchical access
    task automatic check_decode_alu_add;
        begin
            // ADDWF instruction: 00 0111 dfff ffff
            // ADDWF 0x20, W (d=0): 0001_1100_0010_0000 = 0x1C20
            drive_instruction(16'h1C20);
            
            // Check internal rMX* signals
            if (dut.rMXALU !== MXALU_ADD) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_add: rMXALU expected %h, got %h", MXALU_ADD, dut.rMXALU);
            end
            if (dut.rMXSRC !== MXSRC_FILE) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_add: rMXSRC expected %h, got %h", MXSRC_FILE, dut.rMXSRC);
            end
            if (dut.rMXTGT !== MXTGT_WREG) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_add: rMXTGT expected %h, got %h", MXTGT_WREG, dut.rMXTGT);
            end
            if (dut.rMXDST !== MXDST_WREG) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_add: rMXDST expected %h, got %h", MXDST_WREG, dut.rMXDST);
            end
            
            // Test ADDWF with d=1 (destination file register)
            // ADDWF 0x20, F: 00 0111 1 010 0000 = 0x1D20
            drive_instruction(16'h1D20);
            
            if (dut.rMXALU !== MXALU_ADD) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_add d=1: rMXALU expected %h, got %h", MXALU_ADD, dut.rMXALU);
            end
            if (dut.rMXDST !== MXDST_FILE) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_add d=1: rMXDST expected %h, got %h", MXDST_FILE, dut.rMXDST);
            end
        end
    endtask

    task automatic check_decode_alu_sub;
        begin
            // SUBWF instruction: 00 0101 dfff ffff
            // SUBWF 0x20, W (d=0): 00 0101 0 010 0000 = 0x1420
            drive_instruction(16'h1420);
            
            if (dut.rMXALU !== MXALU_SUB) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_sub: rMXALU expected %h, got %h", MXALU_SUB, dut.rMXALU);
            end
            if (dut.rMXSRC !== MXSRC_FILE) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_sub: rMXSRC expected %h, got %h", MXSRC_FILE, dut.rMXSRC);
            end
            if (dut.rMXTGT !== MXTGT_WREG) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_sub: rMXTGT expected %h, got %h", MXTGT_WREG, dut.rMXTGT);
            end
            if (dut.rMXDST !== MXDST_WREG) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_sub: rMXDST expected %h, got %h", MXDST_WREG, dut.rMXDST);
            end
            
            // SUBWF 0x20, F (d=1): 00 0101 1 010 0000 = 0x1520
            drive_instruction(16'h1520);
            
            if (dut.rMXALU !== MXALU_SUB) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_sub d=1: rMXALU expected %h, got %h", MXALU_SUB, dut.rMXALU);
            end
            if (dut.rMXDST !== MXDST_FILE) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_sub d=1: rMXDST expected %h, got %h", MXDST_FILE, dut.rMXDST);
            end
        end
    endtask

    task automatic check_decode_alu_and;
        begin
            // ANDLW instruction: 0000 1011 kkkk kkkk
            // ANDLW 0x55: 0000 1011 0101 0101 = 0x0B55
            drive_instruction(16'h0B55);
            
            if (dut.rMXALU !== MXALU_AND) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_and: rMXALU expected %h, got %h", MXALU_AND, dut.rMXALU);
            end
            if (dut.rMXSRC !== MXSRC_LIT) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_and: rMXSRC expected %h, got %h", MXSRC_LIT, dut.rMXSRC);
            end
            if (dut.rMXTGT !== MXTGT_WREG) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_and: rMXTGT expected %h, got %h", MXTGT_WREG, dut.rMXTGT);
            end
            if (dut.rMXDST !== MXDST_WREG) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_and: rMXDST expected %h, got %h", MXDST_WREG, dut.rMXDST);
            end
        end
    endtask

    task automatic check_decode_alu_xor;
        begin
            // XORLW instruction: 0000 1010 kkkk kkkk
            // XORLW 0xAA: 0000 1010 1010 1010 = 0x0AAA
            drive_instruction(16'h0AAA);
            
            if (dut.rMXALU !== MXALU_XOR) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_xor: rMXALU expected %h, got %h", MXALU_XOR, dut.rMXALU);
            end
            if (dut.rMXSRC !== MXSRC_LIT) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_xor: rMXSRC expected %h, got %h", MXSRC_LIT, dut.rMXSRC);
            end
            if (dut.rMXTGT !== MXTGT_WREG) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_xor: rMXTGT expected %h, got %h", MXTGT_WREG, dut.rMXTGT);
            end
            if (dut.rMXDST !== MXDST_WREG) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_alu_xor: rMXDST expected %h, got %h", MXDST_WREG, dut.rMXDST);
            end
        end
    endtask

    task automatic check_decode_branch;
        begin
            // BRA instruction (branch always): 1101 0nnn nnnn nnnn
            // BRA 0x10: 1101 0000 0001 0000 = 0xD010
            drive_instruction(16'hD010);
            
            // For branch, rMXNPC should not be MXNPC_INC
            if (dut.rMXNPC === MXNPC_INC) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_branch: rMXNPC should not be MXNPC_INC for branch");
            end
            // For BRA, rMXSKP is MXSKP_NON (unconditional)
            if (dut.rMXSKP !== MXSKP_NON) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_branch: rMXSKP expected %h, got %h", MXSKP_NON, dut.rMXSKP);
            end
            
            // BZ instruction (branch if zero): 1110 0000 nnnn nnnn
            // BZ 0x10: 1110 0000 0001 0000 = 0xE010
            drive_instruction(16'hE010);
            
            if (dut.rMXSKP !== MXSKP_SZ) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_branch BZ: rMXSKP expected %h, got %h", MXSKP_SZ, dut.rMXSKP);
            end
            if (dut.rMXBCC !== MXBCC_BZ) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_branch BZ: rMXBCC expected %h, got %h", MXBCC_BZ, dut.rMXBCC);
            end
            if (dut.rMXNPC !== MXNPC_BCC) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_branch BZ: rMXNPC expected %h, got %h", MXNPC_BCC, dut.rMXNPC);
            end
            
            // BNC instruction (branch if not carry): 1110 0011 nnnn nnnn
            // BNC 0x10: 1110 0011 0001 0000 = 0xE310
            drive_instruction(16'hE310);
            
            if (dut.rMXSKP !== MXSKP_SNC) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_branch BNC: rMXSKP expected %h, got %h", MXSKP_SNC, dut.rMXSKP);
            end
            if (dut.rMXBCC !== MXBCC_BNC) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_branch BNC: rMXBCC expected %h, got %h", MXBCC_BNC, dut.rMXBCC);
            end
        end
    endtask

    task automatic check_decode_call;
        begin
            // RCALL instruction (relative call): 1101 1nnn nnnn nnnn
            // RCALL 0x10: 1101 1000 0001 0000 = 0xD810
            drive_instruction(16'hD810);
            
            // For call, rMXSTK should be MXSTK_PUSH
            if (dut.rMXSTK !== MXSTK_PUSH) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_call: rMXSTK expected %h, got %h", MXSTK_PUSH, dut.rMXSTK);
            end
            // rMXSHA should be MXSHA_CALL
            if (dut.rMXSHA !== MXSHA_CALL) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_call: rMXSHA expected %h, got %h", MXSHA_CALL, dut.rMXSHA);
            end
            // rMXNPC should be MXNPC_NEAR for relative call
            if (dut.rMXNPC !== MXNPC_NEAR) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_call: rMXNPC expected %h, got %h", MXNPC_NEAR, dut.rMXNPC);
            end
        end
    endtask

    task automatic check_decode_movlw;
        begin
            // MOVLW instruction: 0000 1110 kkkk kkkk
            // MOVLW 0x55: 0000 1110 0101 0101 = 0x0E55
            drive_instruction(16'h0E55);
            
            // For MOVLW, rMXSRC should be MXSRC_LIT
            if (dut.rMXSRC !== MXSRC_LIT) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_movlw: rMXSRC expected %h, got %h", MXSRC_LIT, dut.rMXSRC);
            end
            // rMXTGT should be MXTGT_WREG
            if (dut.rMXTGT !== MXTGT_WREG) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_movlw: rMXTGT expected %h, got %h", MXTGT_WREG, dut.rMXTGT);
            end
            // rMXDST should be MXDST_WREG
            if (dut.rMXDST !== MXDST_WREG) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_movlw: rMXDST expected %h, got %h", MXDST_WREG, dut.rMXDST);
            end
            // rMXALU should not be an arithmetic operation
            if (dut.rMXALU === MXALU_ADD || dut.rMXALU === MXALU_SUB || 
                dut.rMXALU === MXALU_AND || dut.rMXALU === MXALU_XOR) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_movlw: rMXALU should not be arithmetic for MOVLW");
            end
        end
    endtask

    task automatic check_decode_table_op;
        begin
            // TBLRD*+ (post-increment): 0000 0000 0000 1001 = 0x0009
            drive_instruction(16'h0009);
            
            if (dut.rMXTBL !== MXTBL_RDINC) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_table_op RDINC: rMXTBL expected %h, got %h", MXTBL_RDINC, dut.rMXTBL);
            end
            
            // TBLRD*- (post-decrement): 0000 0000 0000 1010 = 0x000A
            drive_instruction(16'h000A);
            
            if (dut.rMXTBL !== MXTBL_RDDEC) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_table_op RDDEC: rMXTBL expected %h, got %h", MXTBL_RDDEC, dut.rMXTBL);
            end
            
            // TBLRD+* (pre-increment): 0000 0000 0000 1011 = 0x000B
            drive_instruction(16'h000B);
            
            if (dut.rMXTBL !== MXTBL_RDPRE) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_table_op RDPRE: rMXTBL expected %h, got %h", MXTBL_RDPRE, dut.rMXTBL);
            end
            
            // TBLRD* (no change): 0000 0000 0000 1000 = 0x0008
            drive_instruction(16'h0008);
            
            if (dut.rMXTBL !== MXTBL_RD) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_table_op RD: rMXTBL expected %h, got %h", MXTBL_RD, dut.rMXTBL);
            end
            
            // TBLWT*+ (write post-increment): 0000 0000 0000 1101 = 0x000D
            drive_instruction(16'h000D);
            
            if (dut.rMXTBL !== MXTBL_WTINC) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_table_op WTINC: rMXTBL expected %h, got %h", MXTBL_WTINC, dut.rMXTBL);
            end
            
            // TBLWT*- (write post-decrement): 0000 0000 0000 1110 = 0x000E
            drive_instruction(16'h000E);
            
            if (dut.rMXTBL !== MXTBL_WTDEC) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_table_op WTDEC: rMXTBL expected %h, got %h", MXTBL_WTDEC, dut.rMXTBL);
            end
            
            // TBLWT+* (write pre-increment): 0000 0000 0000 1111 = 0x000F
            drive_instruction(16'h000F);
            
            if (dut.rMXTBL !== MXTBL_WTPRE) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_table_op WTPRE: rMXTBL expected %h, got %h", MXTBL_WTPRE, dut.rMXTBL);
            end
            
            // TBLWT* (write no change): 0000 0000 0000 1100 = 0x000C
            drive_instruction(16'h000C);
            
            if (dut.rMXTBL !== MXTBL_WT) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] decode_table_op WT: rMXTBL expected %h, got %h", MXTBL_WT, dut.rMXTBL);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk_i = 0;
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Apply reset
        apply_reset();
        
        // Run all decode tests
        $display("Starting REQ_INSTRUCTION_DECODE tests...");
        
        check_decode_alu_add();
        $display("  decode_alu_add PASSED");
        
        check_decode_alu_sub();
        $display("  decode_alu_sub PASSED");
        
        check_decode_alu_and();
        $display("  decode_alu_and PASSED");
        
        check_decode_alu_xor();
        $display("  decode_alu_xor PASSED");
        
        check_decode_branch();
        $display("  decode_branch PASSED");
        
        check_decode_call();
        $display("  decode_call PASSED");
        
        check_decode_movlw();
        $display("  decode_movlw PASSED");
        
        check_decode_table_op();
        $display("  decode_table_op PASSED");
        
        $display("PASS: [REQ_INSTRUCTION_DECODE]");
        $finish;
    end

endmodule
