module tb_REQ_BRANCH_SKIP;
    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i, rst_i;
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0]     iwb_dat_o;
    logic            iwb_stb_o, iwb_we_o;
    logic [1:0]      iwb_sel_o;
    logic [15:0]     iwb_dat_i;
    logic            iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0]      dwb_dat_o;
    logic            dwb_stb_o, dwb_we_o;
    logic [7:0]      dwb_dat_i;
    logic            dwb_ack_i;
    logic [1:0]      int_i;
    logic [7:6]      inte_i;

    // DUT instantiation
    ae18_core #(.ISIZ(ISIZ), .DSIZ(DSIZ), .WSIZ(WSIZ)) dut (
        .clk_i(clk_i), .rst_i(rst_i),
        .wb_clk_o(wb_clk_o), .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o), .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o), .iwb_we_o(iwb_we_o), .iwb_sel_o(iwb_sel_o),
        .iwb_dat_i(iwb_dat_i), .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o), .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o), .dwb_we_o(dwb_we_o),
        .dwb_dat_i(dwb_dat_i), .dwb_ack_i(dwb_ack_i),
        .int_i(int_i), .inte_i(inte_i)
    );

    // Instruction memory model
    logic [15:0] imem [0:1023];
    // Data memory model
    logic [7:0]  dmem [0:4095];

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Wishbone response for instruction memory
    always_ff @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_ack_i) begin
            iwb_ack_i <= 1'b1;
            iwb_dat_i <= imem[iwb_adr_o[ISIZ-1:1]];
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end

    // Wishbone response for data memory
    always_ff @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_ack_i) begin
            dwb_ack_i <= 1'b1;
            if (!dwb_we_o) dwb_dat_i <= dmem[dwb_adr_o];
        end else begin
            dwb_ack_i <= 1'b0;
        end
    end

    // Data memory write
    always_ff @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o && dwb_ack_i)
            dmem[dwb_adr_o] <= dwb_dat_o;
    end

    // DUT opcode parameters (from specification)
    localparam [2:0] MXSKP_SZ  = 3'o1;
    localparam [2:0] MXSKP_SNZ = 3'o2;
    localparam [2:0] MXSKP_SNC = 3'o3;
    localparam [2:0] MXSKP_SU  = 3'o4;
    localparam [2:0] MXSKP_SCC = 3'o7;
    localparam [2:0] MXSKP_NON = 3'o0;

    localparam [2:0] MXBCC_BZ   = 3'o0;
    localparam [2:0] MXBCC_BNZ  = 3'o1;
    localparam [2:0] MXBCC_BC   = 3'o2;
    localparam [2:0] MXBCC_BNC  = 3'o3;
    localparam [2:0] MXBCC_BOV  = 3'o4;
    localparam [2:0] MXBCC_BNOV = 3'o5;
    localparam [2:0] MXBCC_BN   = 3'o6;
    localparam [2:0] MXBCC_BNN  = 3'o7;

    localparam [2:0] MXNPC_BCC = 3'o7;
    localparam [2:0] MXNPC_INC = 3'o0;

    localparam [2:0] MXSTA_ALL  = 3'o7;
    localparam [2:0] MXSTA_CZN = 3'o1;
    localparam [2:0] MXSTA_ZN  = 3'o2;
    localparam [2:0] MXSTA_Z   = 3'o3;
    localparam [2:0] MXSTA_C   = 3'o4;
    localparam [2:0] MXSTA_NONE = 3'o0;

    localparam [3:0] MXALU_ADD  = 4'h4;
    localparam [3:0] MXALU_SUB  = 4'h6;
    localparam [3:0] MXALU_XOR  = 4'h0;
    localparam [3:0] MXALU_IOR  = 4'h1;
    localparam [3:0] MXALU_AND  = 4'h2;
    localparam [3:0] MXALU_ADDC = 4'h5;
    localparam [3:0] MXALU_SUBC = 4'h7;
    localparam [3:0] MXALU_RLC  = 4'h9;
    localparam [3:0] MXALU_RRC  = 4'hB;

    localparam [1:0] MXSRC_WREG = 2'h0;
    localparam [1:0] MXSRC_LIT  = 2'h3;
    localparam [1:0] MXTGT_WREG = 2'h0;
    localparam [1:0] MXDST_WREG = 2'h2;
    localparam [1:0] MXDST_NULL = 2'h0;

    // Instruction encoding helpers
    function logic [15:0] make_alu_lit(input logic [3:0] alu_op, input logic [7:0] lit);
        // MOVLW-like: opcode 0x0E for literal move to WREG
        logic [15:0] instr;
        instr = {4'h0, 4'hE, lit};
        return instr;
    endfunction

    function logic [15:0] make_alu_lit_op(input logic [3:0] alu_op, input logic [7:0] lit, input logic [2:0] sta_sel);
        // ALU operation with literal: ADDLW, SUBLW, etc.
        logic [15:0] instr;
        logic [3:0] opcode;
        case (alu_op)
            MXALU_ADD:  opcode = 4'hF;  // ADDLW
            MXALU_SUB:  opcode = 4'hC;  // SUBLW
            MXALU_AND:  opcode = 4'hB;  // ANDLW
            MXALU_IOR:  opcode = 4'h9;  // IORLW
            MXALU_XOR:  opcode = 4'hA;  // XORLW
            default:    opcode = 4'hE;  // MOVLW
        endcase
        instr = {4'h0, opcode, lit};
        return instr;
    endfunction

    function logic [15:0] make_skip_instr(input logic [2:0] skip_type);
        // Skip instruction encoding
        // Format: 11_10_0_sss_0000_0000 where sss=skip type
        logic [15:0] instr;
        instr = {2'b11, 2'b10, 1'b0, skip_type, 8'h00};
        return instr;
    endfunction

    function logic [15:0] make_branch_instr(input logic [2:0] bcc_type, input logic [7:0] offset);
        // Branch instruction encoding
        // Format: 11_10_1_ccc_nnnn_nnnn where ccc=condition, n=offset
        logic [15:0] instr;
        instr = {2'b11, 2'b10, 1'b1, bcc_type, offset};
        return instr;
    endfunction

    function logic [15:0] make_nop();
        return 16'h0000;
    endfunction

    // Initialize memory with a program
    task load_program(input int addr, input logic [15:0] instr);
        imem[addr] = instr;
    endtask

    // Wait for specific number of cycles
    task wait_cycles(input int n);
        repeat(n) @(posedge clk_i);
    endtask

    // Apply reset
    task do_reset();
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(10) @(posedge clk_i);
    endtask

    // Read PC from memory-mapped registers
    task read_pc(output logic [20:0] pc);
        @(negedge clk_i);
        pc = {dmem[16'hFFFB][4:0], dmem[16'hFFFA], dmem[16'hFFF9]};
    endtask

    // Read WREG from memory-mapped register
    task read_wreg(output logic [7:0] wreg_val);
        @(negedge clk_i);
        wreg_val = dmem[16'hFFE8];
    endtask

    // Execute a test for skip conditions
    task test_skip_condition(
        input string cond_name,
        input logic [15:0] setup_instr,
        input logic [2:0] skip_type,
        input logic expected_skip
    );
        logic [20:0] pc_final;
        logic [7:0]  wreg_final;
        logic [15:0] skip_instr;
        logic [15:0] marker_instr;
        logic [15:0] nop_instr;

        // Clear memory
        foreach(imem[i]) imem[i] = 16'h0000;
        foreach(dmem[i]) dmem[i] = 8'h00;

        skip_instr = make_skip_instr(skip_type);
        marker_instr = make_alu_lit(4'h0, 8'hAA);  // MOVLW 0xAA as marker
        nop_instr = make_nop();

        // Load program
        load_program(0, setup_instr);   // Setup instruction
        load_program(1, skip_instr);    // Skip instruction
        load_program(2, marker_instr);  // Should be skipped if expected_skip=1
        load_program(3, nop_instr);
        load_program(4, nop_instr);

        do_reset();

        // Execute setup, skip, and potentially marker instructions
        wait_cycles(30);
        read_pc(pc_final);
        read_wreg(wreg_final);

        if (expected_skip) begin
            // If skipped, marker should NOT execute, WREG should not be 0xAA
            if (wreg_final == 8'hAA)
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: expected skip but WREG=0xAA (marker executed)", cond_name);
            // PC should be past marker (addr 3 or beyond)
            if (pc_final < 21'h3)
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: expected skip but PC=0x%h (should be >= 3)", cond_name, pc_final);
        end else begin
            // If not skipped, marker should execute, WREG should be 0xAA
            if (wreg_final != 8'hAA)
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: expected no skip but WREG=0x%h (expected 0xAA)", cond_name, wreg_final);
            // PC should be past marker (addr 3 or beyond)
            if (pc_final < 21'h3)
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: expected no skip but PC=0x%h (should be >= 3)", cond_name, pc_final);
        end

        $display("PASS: [REQ_BRANCH_SKIP] %s", cond_name);
    endtask

    // Execute a test for branch conditions
    task test_branch_condition(
        input string cond_name,
        input logic [15:0] setup_instr,
        input logic [2:0] bcc_type,
        input logic expected_branch
    );
        logic [20:0] pc_after_branch;
        logic [7:0]  wreg_after_branch;
        logic [15:0] branch_instr;
        logic [15:0] target_instr;
        logic [15:0] fallthrough_instr;
        logic [15:0] nop_instr;
        logic [7:0]  branch_offset;

        // Clear memory
        foreach(imem[i]) imem[i] = 16'h0000;
        foreach(dmem[i]) dmem[i] = 8'h00;

        // Branch target at address 0x10
        target_instr = make_alu_lit(4'h0, 8'hBB);  // MOVLW 0xBB at target
        fallthrough_instr = make_alu_lit(4'h0, 8'hCC);  // MOVLW 0xCC at fallthrough
        nop_instr = make_nop();

        // Calculate branch offset (signed, in words from next PC)
        // Next PC after branch instr = 2, target = 0x10, offset = 0x10 - 2 = 14
        branch_offset = 8'd14;
        branch_instr = make_branch_instr(bcc_type, branch_offset);

        // Load program
        load_program(0, setup_instr);       // Setup instruction
        load_program(1, branch_instr);      // Branch instruction
        load_program(2, fallthrough_instr); // Fallthrough if branch not taken
        load_program(3, nop_instr);
        load_program(4, nop_instr);
        // Target
        load_program(16, target_instr);     // Branch target
        load_program(17, nop_instr);

        do_reset();

        // Execute setup, branch, and target/fallthrough instructions
        wait_cycles(30);
        read_pc(pc_after_branch);
        read_wreg(wreg_after_branch);

        if (expected_branch) begin
            // PC should be at or past target (0x10)
            if (pc_after_branch < 21'h10)
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: branch should be taken but PC=0x%h (expected >= 0x10)", cond_name, pc_after_branch);
            // WREG should be 0xBB (target executed)
            if (wreg_after_branch != 8'hBB)
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: branch taken but WREG=0x%h (expected 0xBB from target)", cond_name, wreg_after_branch);
        end else begin
            // PC should be at fallthrough path (addr 2 or beyond)
            if (pc_after_branch >= 21'h10)
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: branch should NOT be taken but PC=0x%h (expected < 0x10)", cond_name, pc_after_branch);
            // WREG should be 0xCC (fallthrough executed)
            if (wreg_after_branch != 8'hCC)
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: branch not taken but WREG=0x%h (expected 0xCC from fallthrough)", cond_name, wreg_after_branch);
        end

        $display("PASS: [REQ_BRANCH_SKIP] %s", cond_name);
    endtask

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;

        // Initialize all memory
        foreach(imem[i]) imem[i] = 16'h0000;
        foreach(dmem[i]) dmem[i] = 8'h00;

        repeat(20) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(20) @(posedge clk_i);

        // ============================================
        // SKIP TESTS - Skip taken scenarios
        // ============================================

        // skip_if_zero (SZ): skip if Z=1
        // MOVLW 0x00 sets Z=1
        test_skip_condition("skip_if_zero_taken",
                           make_alu_lit(4'h0, 8'h00),  // MOVLW 0x00 -> Z=1
                           MXSKP_SZ,
                           1'b1);

        // skip_if_not_zero (SNZ): skip if Z=0
        // MOVLW 0x01 sets Z=0
        test_skip_condition("skip_if_not_zero_taken",
                           make_alu_lit(4'h0, 8'h01),  // MOVLW 0x01 -> Z=0
                           MXSKP_SNZ,
                           1'b1);

        // skip_if_not_carry (SNC): skip if C=0
        // After reset C=0, so SNC should skip
        test_skip_condition("skip_if_not_carry_taken",
                           make_nop(),  // NOP, C remains 0
                           MXSKP_SNC,
                           1'b1);

        // skip_unconditional (SU): always skip
        test_skip_condition("skip_unconditional_taken",
                           make_nop(),
                           MXSKP_SU,
                           1'b1);

        // ============================================
        // SKIP TESTS - Skip NOT taken scenarios
        // ============================================

        // skip_if_zero (SZ): do NOT skip if Z=0
        // MOVLW 0x01 sets Z=0
        test_skip_condition("skip_if_zero_not_taken",
                           make_alu_lit(4'h0, 8'h01),  // MOVLW 0x01 -> Z=0
                           MXSKP_SZ,
                           1'b0);

        // skip_if_not_zero (SNZ): do NOT skip if Z=1
        // MOVLW 0x00 sets Z=1
        test_skip_condition("skip_if_not_zero_not_taken",
                           make_alu_lit(4'h0, 8'h00),  // MOVLW 0x00 -> Z=1
                           MXSKP_SNZ,
                           1'b0);

        // skip_if_not_carry (SNC): do NOT skip if C=1
        // ADDLW 0xFF with WREG=0x01 sets C=1
        test_skip_condition("skip_if_not_carry_not_taken",
                           make_alu_lit_op(MXALU_ADD, 8'hFF, MXSTA_C),  // ADDLW 0xFF -> C=1
                           MXSKP_SNC,
                           1'b0);

        // ============================================
        // SKIP-IF-BCC (SCC) TESTS
        // ============================================

        // SCC with BZ condition true (Z=1) -> should skip
        test_skip_condition("skip_if_bcc_bz_true",
                           make_alu_lit(4'h0, 8'h00),  // MOVLW 0x00 -> Z=1
                           MXSKP_SCC,
                           1'b1);

        // SCC with BZ condition false (Z=0) -> should NOT skip
        test_skip_condition("skip_if_bcc_bz_false",
                           make_alu_lit(4'h0, 8'h01),  // MOVLW 0x01 -> Z=0
                           MXSKP_SCC,
                           1'b0);

        // SCC with BC condition true (C=1) -> should skip
        test_skip_condition("skip_if_bcc_bc_true",
                           make_alu_lit_op(MXALU_ADD, 8'hFF, MXSTA_C),  // ADDLW 0xFF -> C=1
                           MXSKP_SCC,
                           1'b1);

        // SCC with BC condition false (C=0) -> should NOT skip
        test_skip_condition("skip_if_bcc_bc_false",
                           make_nop(),  // C=0
                           MXSKP_SCC,
                           1'b0);

        // SCC with BOV condition true (OV=1) -> should skip
        test_skip_condition("skip_if_bcc_bov_true",
                           make_alu_lit_op(MXALU_ADD, 8'h40, MXSTA_CZN),  // ADDLW 0x40 -> OV=1
                           MXSKP_SCC,
                           1'b1);

        // SCC with BOV condition false (OV=0) -> should NOT skip
        test_skip_condition("skip_if_bcc_bov_false",
                           make_nop(),  // OV=0
                           MXSKP_SCC,
                           1'b0);

        // SCC with BN condition true (N=1) -> should skip
        test_skip_condition("skip_if_bcc_bn_true",
                           make_alu_lit(4'h0, 8'h80),  // MOVLW 0x80 -> N=1
                           MXSKP_SCC,
                           1'b1);

        // SCC with BN condition false (N=0) -> should NOT skip
        test_skip_condition("skip_if_bcc_bn_false",
                           make_alu_lit(4'h0, 8'h01),  // MOVLW 0x01 -> N=0
                           MXSKP_SCC,
                           1'b0);

        // ============================================
        // BRANCH CONDITION TESTS
        // ============================================

        // bz_condition_true: branch if zero, Z=1
        test_branch_condition("bz_condition_true",
                             make_alu_lit(4'h0, 8'h00),  // MOVLW 0x00 -> Z=1
                             MXBCC_BZ,
                             1'b1);

        // bz_condition_false: branch if zero, Z=0
        test_branch_condition("bz_condition_false",
                             make_alu_lit(4'h0, 8'h01),  // MOVLW 0x01 -> Z=0
                             MXBCC_BZ,
                             1'b0);

        // bnz_condition_true: branch if not zero, Z=0
        test_branch_condition("bnz_condition_true",
                             make_alu_lit(4'h0, 8'h01),  // MOVLW 0x01 -> Z=0
                             MXBCC_BNZ,
                             1'b1);

        // bnz_condition_false: branch if not zero, Z=1
        test_branch_condition("bnz_condition_false",
                             make_alu_lit(4'h0, 8'h00),  // MOVLW 0x00 -> Z=1
                             MXBCC_BNZ,
                             1'b0);

        // bc_condition_true: branch if carry, C=1
        // ADDLW 0xFF with WREG=0x01 sets C=1 (0x01 + 0xFF = 0x100)
        test_branch_condition("bc_condition_true",
                             make_alu_lit_op(MXALU_ADD, 8'hFF, MXSTA_C),  // ADDLW 0xFF -> C=1
                             MXBCC_BC,
                             1'b1);

        // bc_condition_false: branch if carry, C=0
        test_branch_condition("bc_condition_false",
                             make_nop(),  // C=0 by default
                             MXBCC_BC,
                             1'b0);

        // bnc_condition_true: branch if not carry, C=0
        test_branch_condition("bnc_condition_true",
                             make_nop(),  // C=0 by default
                             MXBCC_BNC,
                             1'b1);

        // bnc_condition_false: branch if not carry, C=1
        test_branch_condition("bnc_condition_false",
                             make_alu_lit_op(MXALU_ADD, 8'hFF, MXSTA_C),  // ADDLW 0xFF -> C=1
                             MXBCC_BNC,
                             1'b0);

        // bov_condition_true: branch if overflow, OV=1
        // 0x40 + 0x40 = 0x80 sets OV for signed overflow
        test_branch_condition("bov_condition_true",
                             make_alu_lit_op(MXALU_ADD, 8'h40, MXSTA_CZN),  // ADDLW 0x40 -> OV=1
                             MXBCC_BOV,
                             1'b1);

        // bov_condition_false: branch if overflow, OV=0
        test_branch_condition("bov_condition_false",
                             make_nop(),  // OV=0 by default
                             MXBCC_BOV,
                             1'b0);

        // bnov_condition_true: branch if not overflow, OV=0
        test_branch_condition("bnov_condition_true",
                             make_nop(),  // OV=0 by default
                             MXBCC_BNOV,
                             1'b1);

        // bnov_condition_false: branch if not overflow, OV=1
        test_branch_condition("bnov_condition_false",
                             make_alu_lit_op(MXALU_ADD, 8'h40, MXSTA_CZN),  // ADDLW 0x40 -> OV=1
                             MXBCC_BNOV,
                             1'b0);

        // bn_condition_true: branch if negative, N=1
        // MOVLW 0x80 sets N=1 (bit 7 = 1)
        test_branch_condition("bn_condition_true",
                             make_alu_lit(4'h0, 8'h80),  // MOVLW 0x80 -> N=1
                             MXBCC_BN,
                             1'b1);

        // bn_condition_false: branch if negative, N=0
        test_branch_condition("bn_condition_false",
                             make_alu_lit(4'h0, 8'h01),  // MOVLW 0x01 -> N=0
                             MXBCC_BN,
                             1'b0);

        // bnn_condition_true: branch if not negative, N=0
        test_branch_condition("bnn_condition_true",
                             make_alu_lit(4'h0, 8'h01),  // MOVLW 0x01 -> N=0
                             MXBCC_BNN,
                             1'b1);

        // bnn_condition_false: branch if not negative, N=1
        test_branch_condition("bnn_condition_false",
                             make_alu_lit(4'h0, 8'h80),  // MOVLW 0x80 -> N=1
                             MXBCC_BNN,
                             1'b0);

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_BRANCH_SKIP]");
        $finish;
    end

endmodule
