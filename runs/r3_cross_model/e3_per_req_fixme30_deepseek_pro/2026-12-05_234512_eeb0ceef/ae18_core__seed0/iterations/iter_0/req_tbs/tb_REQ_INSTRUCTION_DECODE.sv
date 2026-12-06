// Testbench for REQ_INSTRUCTION_DECODE
// Verifies instruction decode control signals latched into rMX* registers
module tb_REQ_INSTRUCTION_DECODE;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

    logic wb_clk_o;
    logic wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o;
    logic iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o;
    logic dwb_we_o;

    // DUT internal state parameters (from specification)
    localparam [2:0] FSM_RUN = 4'h0;
    localparam [1:0] FSM_Q0 = 2'h0;
    localparam [1:0] FSM_Q1 = 2'h1;
    localparam [1:0] FSM_Q2 = 2'h2;
    localparam [1:0] FSM_Q3 = 2'h3;

    // MX control signal parameters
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

    // Instruction opcode definitions (from specification context)
    // ADDWF: 00 0111 dfff ffff
    // SUBWF: 00 0101 dfff ffff
    // ANDWF: 00 0100 dfff ffff
    // XORWF: 00 0110 dfff ffff
    // MOVLW: 0000 1110 kkkk kkkk
    // CALL:  1110 11kk kkkk kkkk  (or similar)
    // BRA:   1101 0nnn nnnn nnnn
    // TBLRD: 0000 0000 0000 1000 variants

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

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Task to apply reset
    task automatic apply_reset();
        rst_i = 1'b1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    // Task to feed an instruction and advance through fetch/decode
    // The DUT fetches instruction, then decodes it. We need to provide
    // the instruction on iwb_dat_i when iwb_stb_o is asserted.
    // After fetch, the decode happens and rMX* registers are updated.
    task automatic feed_instruction(input [15:0] instr);
        // Wait for instruction fetch strobe
        while (iwb_stb_o !== 1'b1) @(posedge clk_i);
        // Provide instruction data
        iwb_dat_i = instr;
        iwb_ack_i = 1'b1;
        @(posedge clk_i);
        // Deassert ack after one cycle
        iwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        // Wait a few cycles for decode to complete and rMX* to latch
        repeat(3) @(posedge clk_i);
    endtask

    // Task to check rMX* internal signals via hierarchical access
    // We'll check the decoded control signals after instruction feed
    task automatic check_decode(
        input string test_name,
        input [1:0] exp_mxsrc,
        input [1:0] exp_mxtgt,
        input [1:0] exp_mxdst,
        input [3:0] exp_mxalu,
        input [1:0] exp_mxbsr,
        input [2:0] exp_mxskp,
        input [2:0] exp_mxnpc,
        input [2:0] exp_mxsta,
        input [2:0] exp_mxbcc,
        input [1:0] exp_mxstk,
        input [1:0] exp_mxsha,
        input [3:0] exp_mxtbl
    );
        // Check each signal
        if (dut.rMXSRC !== exp_mxsrc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXSRC expected %0d, got %0d",
                   test_name, exp_mxsrc, dut.rMXSRC);
        if (dut.rMXTGT !== exp_mxtgt)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXTGT expected %0d, got %0d",
                   test_name, exp_mxtgt, dut.rMXTGT);
        if (dut.rMXDST !== exp_mxdst)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXDST expected %0d, got %0d",
                   test_name, exp_mxdst, dut.rMXDST);
        if (dut.rMXALU !== exp_mxalu)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXALU expected %0d, got %0d",
                   test_name, exp_mxalu, dut.rMXALU);
        if (dut.rMXBSR !== exp_mxbsr)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXBSR expected %0d, got %0d",
                   test_name, exp_mxbsr, dut.rMXBSR);
        if (dut.rMXSKP !== exp_mxskp)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXSKP expected %0d, got %0d",
                   test_name, exp_mxskp, dut.rMXSKP);
        if (dut.rMXNPC !== exp_mxnpc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXNPC expected %0d, got %0d",
                   test_name, exp_mxnpc, dut.rMXNPC);
        if (dut.rMXSTA !== exp_mxsta)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXSTA expected %0d, got %0d",
                   test_name, exp_mxsta, dut.rMXSTA);
        if (dut.rMXBCC !== exp_mxbcc)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXBCC expected %0d, got %0d",
                   test_name, exp_mxbcc, dut.rMXBCC);
        if (dut.rMXSTK !== exp_mxstk)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXSTK expected %0d, got %0d",
                   test_name, exp_mxstk, dut.rMXSTK);
        if (dut.rMXSHA !== exp_mxsha)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXSHA expected %0d, got %0d",
                   test_name, exp_mxsha, dut.rMXSHA);
        if (dut.rMXTBL !== exp_mxtbl)
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s: rMXTBL expected %0d, got %0d",
                   test_name, exp_mxtbl, dut.rMXTBL);
    endtask

    // Test scenarios
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;

        apply_reset();

        // =============================================
        // Test 1: decode_alu_add (ADDWF instruction)
        // ADDWF f,d: 00 0111 dfff ffff
        // d=0: destination WREG, d=1: destination FILE
        // =============================================
        // ADDWF 0x20, W (d=0)
        feed_instruction(16'b00_0111_0_0_0010_0000); // ADDWF 0x20, W
        check_decode("decode_alu_add_wreg",
                      MXSRC_FILE, MXTGT_WREG, MXDST_WREG,
                      MXALU_ADD, MXBSR_BSR, MXSKP_NON,
                      MXNPC_INC, MXSTA_CZN, MXBCC_BZ,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_NOP);

        // ADDWF 0x20, F (d=1)
        feed_instruction(16'b00_0111_1_0_0010_0000); // ADDWF 0x20, F
        check_decode("decode_alu_add_file",
                      MXSRC_FILE, MXTGT_FILE, MXDST_FILE,
                      MXALU_ADD, MXBSR_BSR, MXSKP_NON,
                      MXNPC_INC, MXSTA_CZN, MXBCC_BZ,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_NOP);

        // =============================================
        // Test 2: decode_alu_sub (SUBWF instruction)
        // SUBWF f,d: 00 0101 dfff ffff
        // =============================================
        feed_instruction(16'b00_0101_0_0_0010_0000); // SUBWF 0x20, W
        check_decode("decode_alu_sub_wreg",
                      MXSRC_FILE, MXTGT_WREG, MXDST_WREG,
                      MXALU_SUB, MXBSR_BSR, MXSKP_NON,
                      MXNPC_INC, MXSTA_CZN, MXBCC_BZ,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_NOP);

        feed_instruction(16'b00_0101_1_0_0010_0000); // SUBWF 0x20, F
        check_decode("decode_alu_sub_file",
                      MXSRC_FILE, MXTGT_FILE, MXDST_FILE,
                      MXALU_SUB, MXBSR_BSR, MXSKP_NON,
                      MXNPC_INC, MXSTA_CZN, MXBCC_BZ,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_NOP);

        // =============================================
        // Test 3: decode_alu_and (ANDWF instruction)
        // ANDWF f,d: 00 0100 dfff ffff
        // =============================================
        feed_instruction(16'b00_0100_0_0_0010_0000); // ANDWF 0x20, W
        check_decode("decode_alu_and_wreg",
                      MXSRC_FILE, MXTGT_WREG, MXDST_WREG,
                      MXALU_AND, MXBSR_BSR, MXSKP_NON,
                      MXNPC_INC, MXSTA_ZN, MXBCC_BZ,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_NOP);

        feed_instruction(16'b00_0100_1_0_0010_0000); // ANDWF 0x20, F
        check_decode("decode_alu_and_file",
                      MXSRC_FILE, MXTGT_FILE, MXDST_FILE,
                      MXALU_AND, MXBSR_BSR, MXSKP_NON,
                      MXNPC_INC, MXSTA_ZN, MXBCC_BZ,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_NOP);

        // =============================================
        // Test 4: decode_alu_xor (XORWF instruction)
        // XORWF f,d: 00 0110 dfff ffff
        // =============================================
        feed_instruction(16'b00_0110_0_0_0010_0000); // XORWF 0x20, W
        check_decode("decode_alu_xor_wreg",
                      MXSRC_FILE, MXTGT_WREG, MXDST_WREG,
                      MXALU_XOR, MXBSR_BSR, MXSKP_NON,
                      MXNPC_INC, MXSTA_ZN, MXBCC_BZ,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_NOP);

        feed_instruction(16'b00_0110_1_0_0010_0000); // XORWF 0x20, F
        check_decode("decode_alu_xor_file",
                      MXSRC_FILE, MXTGT_FILE, MXDST_FILE,
                      MXALU_XOR, MXBSR_BSR, MXSKP_NON,
                      MXNPC_INC, MXSTA_ZN, MXBCC_BZ,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_NOP);

        // =============================================
        // Test 5: decode_branch (BRA instruction)
        // BRA n: 1101 0nnn nnnn nnnn
        // =============================================
        feed_instruction(16'b1101_0_000_0000_0101); // BRA 0x005
        check_decode("decode_branch",
                      MXSRC_MASK, MXTGT_MASK, MXDST_NULL,
                      MXALU_XOR, MXBSR_NUL, MXSKP_NON,
                      MXNPC_BCC, MXSTA_NONE, MXBCC_BNN,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_NOP);

        // =============================================
        // Test 6: decode_call (CALL instruction)
        // CALL k: 1110 11kk kkkk kkkk (or similar encoding)
        // Based on typical PIC18: CALL is 1110 11kk kkkk kkkk
        // =============================================
        feed_instruction(16'b1110_1100_0000_0101); // CALL 0x005 (lower bits)
        check_decode("decode_call",
                      MXSRC_MASK, MXTGT_MASK, MXDST_NULL,
                      MXALU_XOR, MXBSR_NUL, MXSKP_NON,
                      MXNPC_FAR, MXSTA_NONE, MXBCC_BNN,
                      MXSTK_PUSH, MXSHA_CALL, MXTBL_NOP);

        // =============================================
        // Test 7: decode_movlw (MOVLW instruction)
        // MOVLW k: 0000 1110 kkkk kkkk
        // =============================================
        feed_instruction(16'b0000_1110_1010_0101); // MOVLW 0xA5
        check_decode("decode_movlw",
                      MXSRC_LIT, MXTGT_LIT, MXDST_WREG,
                      MXALU_XOR, MXBSR_NUL, MXSKP_NON,
                      MXNPC_INC, MXSTA_NONE, MXBCC_BNN,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_NOP);

        // =============================================
        // Test 8: decode_table_op (TBLRD* instructions)
        // TBLRD*: 0000 0000 0000 1000 variants
        // TBLRD*+ : 0000 0000 0000 1001
        // TBLRD*- : 0000 0000 0000 1010
        // TBLRD+* : 0000 0000 0000 1011
        // =============================================
        feed_instruction(16'b0000_0000_0000_1000); // TBLRD*
        check_decode("decode_table_op_rd",
                      MXSRC_MASK, MXTGT_MASK, MXDST_EXT,
                      MXALU_XOR, MXBSR_NUL, MXSKP_NON,
                      MXNPC_INC, MXSTA_NONE, MXBCC_BNN,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_RD);

        feed_instruction(16'b0000_0000_0000_1001); // TBLRD*+
        check_decode("decode_table_op_rdinc",
                      MXSRC_MASK, MXTGT_MASK, MXDST_EXT,
                      MXALU_XOR, MXBSR_NUL, MXSKP_NON,
                      MXNPC_INC, MXSTA_NONE, MXBCC_BNN,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_RDINC);

        feed_instruction(16'b0000_0000_0000_1010); // TBLRD*-
        check_decode("decode_table_op_rddec",
                      MXSRC_MASK, MXTGT_MASK, MXDST_EXT,
                      MXALU_XOR, MXBSR_NUL, MXSKP_NON,
                      MXNPC_INC, MXSTA_NONE, MXBCC_BNN,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_RDDEC);

        feed_instruction(16'b0000_0000_0000_1011); // TBLRD+*
        check_decode("decode_table_op_rdpre",
                      MXSRC_MASK, MXTGT_MASK, MXDST_EXT,
                      MXALU_XOR, MXBSR_NUL, MXSKP_NON,
                      MXNPC_INC, MXSTA_NONE, MXBCC_BNN,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_RDPRE);

        // TBLWT* variants
        feed_instruction(16'b0000_0000_0000_1100); // TBLWT*
        check_decode("decode_table_op_wt",
                      MXSRC_MASK, MXTGT_MASK, MXDST_EXT,
                      MXALU_XOR, MXBSR_NUL, MXSKP_NON,
                      MXNPC_INC, MXSTA_NONE, MXBCC_BNN,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_WT);

        feed_instruction(16'b0000_0000_0000_1101); // TBLWT*+
        check_decode("decode_table_op_wtinc",
                      MXSRC_MASK, MXTGT_MASK, MXDST_EXT,
                      MXALU_XOR, MXBSR_NUL, MXSKP_NON,
                      MXNPC_INC, MXSTA_NONE, MXBCC_BNN,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_WTINC);

        feed_instruction(16'b0000_0000_0000_1110); // TBLWT*-
        check_decode("decode_table_op_wtdec",
                      MXSRC_MASK, MXTGT_MASK, MXDST_EXT,
                      MXALU_XOR, MXBSR_NUL, MXSKP_NON,
                      MXNPC_INC, MXSTA_NONE, MXBCC_BNN,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_WTDEC);

        feed_instruction(16'b0000_0000_0000_1111); // TBLWT+*
        check_decode("decode_table_op_wtpre",
                      MXSRC_MASK, MXTGT_MASK, MXDST_EXT,
                      MXALU_XOR, MXBSR_NUL, MXSKP_NON,
                      MXNPC_INC, MXSTA_NONE, MXBCC_BNN,
                      MXSTK_NONE, MXSHA_NONE, MXTBL_WTPRE);

        // All tests passed
        $display("PASS: [REQ_INSTRUCTION_DECODE]");
        $finish;
    end

endmodule
