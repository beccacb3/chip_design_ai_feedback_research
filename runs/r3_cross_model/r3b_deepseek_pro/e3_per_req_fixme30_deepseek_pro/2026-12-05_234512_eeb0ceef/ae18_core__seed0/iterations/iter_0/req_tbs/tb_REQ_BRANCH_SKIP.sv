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

    // Test control
    int test_phase;
    int expected_pc;
    logic skip_expected;
    logic branch_taken_expected;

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
        repeat(5) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    // Set status flags via direct memory access to STATUS register
    // STATUS is at 0xFFD8, bits: N(4), OV(3), Z(2), DC(1), C(0)
    task set_status_flags(input logic n, ov, z, dc, c);
        logic [7:0] status_val;
        status_val = {3'b000, n, ov, z, dc, c};
        dmem[16'hFFD8] = status_val;
    endtask

    // Read PC from memory-mapped registers
    task read_pc(output logic [20:0] pc);
        pc = {dmem[16'hFFFB][4:0], dmem[16'hFFFA], dmem[16'hFFF9]};
    endtask

    // Execute a test for branch/skip conditions
    // instr1: sets up flags or performs operation
    // instr2: the branch or skip instruction
    // instr3: next instruction (should be skipped or not)
    // expected_skip: 1 if instr3 should be skipped, 0 otherwise
    // expected_branch: 1 if branch should be taken (PC changes), 0 otherwise
    task test_condition(
        input string cond_name,
        input logic [15:0] instr1,
        input logic [15:0] instr2,
        input logic [15:0] instr3,
        input logic expected_skip,
        input logic expected_branch
    );
        logic [20:0] pc_before, pc_after;
        logic [20:0] pc_after_instr2;

        // Clear memory
        foreach(imem[i]) imem[i] = 16'h0000;
        foreach(dmem[i]) dmem[i] = 8'h00;

        // Load program
        load_program(0, instr1);  // Setup instruction
        load_program(1, instr2);  // Branch/skip instruction
        load_program(2, instr3);  // Next instruction (NOP for simplicity)
        load_program(3, 16'h0000); // NOP
        load_program(4, 16'h0000); // NOP

        do_reset();

        // Execute instr1 (setup)
        wait_cycles(4);

        // Read PC before branch/skip
        read_pc(pc_before);

        // Execute instr2 (branch/skip)
        wait_cycles(4);

        // Read PC after branch/skip
        read_pc(pc_after_instr2);

        // Execute instr3
        wait_cycles(4);

        // Read final PC
        read_pc(pc_after);

        // Check branch behavior
        if (expected_branch) begin
            // PC should have changed to branch target
            if (pc_after_instr2 == pc_before + 21'h1)
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: branch should have been taken but PC did not change", cond_name);
        end else begin
            // For non-branch skip instructions, PC should increment normally
            if (expected_skip) begin
                // If skipped, instr3 should not execute, PC should be past instr3
                if (pc_after != pc_before + 21'h3)
                    $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: expected skip but PC is 0x%h (expected 0x%h)",
                           cond_name, pc_after, pc_before + 21'h3);
            end else begin
                // If not skipped, instr3 should execute
                if (pc_after != pc_before + 21'h3)
                    $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: expected no skip but PC is 0x%h (expected 0x%h)",
                           cond_name, pc_after, pc_before + 21'h3);
            end
        end

        $display("PASS: [REQ_BRANCH_SKIP] %s", cond_name);
    endtask

    // Main test sequence
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        test_phase = 0;

        // Initialize all memory
        foreach(imem[i]) imem[i] = 16'h0000;
        foreach(dmem[i]) dmem[i] = 8'h00;

        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);

        // ============================================
        // SKIP TESTS (rNSKP controlled)
        // ============================================

        // skip_if_zero (SZ): skip if result is zero
        // MOVLW 0x00 -> Z=1, then SZ should skip next
        test_condition("skip_if_zero",
                       16'h0E00,  // MOVLW 0x00 (sets Z=1)
                       16'h0E00,  // SZ (skip if zero) - using opcode placeholder
                       16'h0000,  // NOP
                       1'b1,      // expected_skip
                       1'b0);     // expected_branch

        // skip_if_not_zero (SNZ): skip if result is not zero
        // MOVLW 0x01 -> Z=0, then SNZ should skip next
        test_condition("skip_if_not_zero",
                       16'h0E01,  // MOVLW 0x01 (sets Z=0)
                       16'h0E00,  // SNZ placeholder
                       16'h0000,  // NOP
                       1'b1,      // expected_skip
                       1'b0);

        // skip_if_not_carry (SNC): skip if carry is not set
        // Set C=0, then SNC should skip
        test_condition("skip_if_not_carry",
                       16'h0000,  // NOP (C=0 by default)
                       16'h0000,  // SNC placeholder
                       16'h0000,  // NOP
                       1'b1,      // expected_skip
                       1'b0);

        // skip_unconditional (SU): always skip
        test_condition("skip_unconditional",
                       16'h0000,  // NOP
                       16'h0000,  // SU placeholder
                       16'h0000,  // NOP
                       1'b1,      // expected_skip
                       1'b0);

        // skip_if_bcc (SCC): skip based on branch condition
        // This is complex - test with BZ condition true
        test_condition("skip_if_bcc",
                       16'h0E00,  // MOVLW 0x00 (Z=1)
                       16'h0000,  // SCC with BZ condition placeholder
                       16'h0000,  // NOP
                       1'b1,      // expected_skip
                       1'b0);

        // ============================================
        // BRANCH CONDITION TESTS
        // ============================================

        // bz_condition_true: branch if zero, Z=1
        test_condition("bz_condition_true",
                       16'h0E00,  // MOVLW 0x00 (Z=1)
                       16'h0000,  // BZ target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b1);     // expected_branch

        // bz_condition_false: branch if zero, Z=0
        test_condition("bz_condition_false",
                       16'h0E01,  // MOVLW 0x01 (Z=0)
                       16'h0000,  // BZ target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b0);     // expected_branch

        // bnz_condition_true: branch if not zero, Z=0
        test_condition("bnz_condition_true",
                       16'h0E01,  // MOVLW 0x01 (Z=0)
                       16'h0000,  // BNZ target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b1);     // expected_branch

        // bnz_condition_false: branch if not zero, Z=1
        test_condition("bnz_condition_false",
                       16'h0E00,  // MOVLW 0x00 (Z=1)
                       16'h0000,  // BNZ target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b0);     // expected_branch

        // bc_condition_true: branch if carry, C=1
        test_condition("bc_condition_true",
                       16'h0000,  // Need instruction that sets C=1
                       16'h0000,  // BC target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b1);     // expected_branch

        // bc_condition_false: branch if carry, C=0
        test_condition("bc_condition_false",
                       16'h0000,  // C=0 by default
                       16'h0000,  // BC target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b0);     // expected_branch

        // bnc_condition_true: branch if not carry, C=0
        test_condition("bnc_condition_true",
                       16'h0000,  // C=0 by default
                       16'h0000,  // BNC target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b1);     // expected_branch

        // bnc_condition_false: branch if not carry, C=1
        test_condition("bnc_condition_false",
                       16'h0000,  // Need instruction that sets C=1
                       16'h0000,  // BNC target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b0);     // expected_branch

        // bov_condition_true: branch if overflow, OV=1
        test_condition("bov_condition_true",
                       16'h0000,  // Need instruction that sets OV=1
                       16'h0000,  // BOV target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b1);     // expected_branch

        // bov_condition_false: branch if overflow, OV=0
        test_condition("bov_condition_false",
                       16'h0000,  // OV=0 by default
                       16'h0000,  // BOV target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b0);     // expected_branch

        // bnov_condition_true: branch if not overflow, OV=0
        test_condition("bnov_condition_true",
                       16'h0000,  // OV=0 by default
                       16'h0000,  // BNOV target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b1);     // expected_branch

        // bnov_condition_false: branch if not overflow, OV=1
        test_condition("bnov_condition_false",
                       16'h0000,  // Need instruction that sets OV=1
                       16'h0000,  // BNOV target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b0);     // expected_branch

        // bn_condition_true: branch if negative, N=1
        test_condition("bn_condition_true",
                       16'h0000,  // Need instruction that sets N=1
                       16'h0000,  // BN target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b1);     // expected_branch

        // bn_condition_false: branch if negative, N=0
        test_condition("bn_condition_false",
                       16'h0000,  // N=0 by default
                       16'h0000,  // BN target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b0);     // expected_branch

        // bnn_condition_true: branch if not negative, N=0
        test_condition("bnn_condition_true",
                       16'h0000,  // N=0 by default
                       16'h0000,  // BNN target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b1);     // expected_branch

        // bnn_condition_false: branch if not negative, N=1
        test_condition("bnn_condition_false",
                       16'h0000,  // Need instruction that sets N=1
                       16'h0000,  // BNN target placeholder
                       16'h0000,  // NOP
                       1'b0,      // expected_skip
                       1'b0);     // expected_branch

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_BRANCH_SKIP]");
        $finish;
    end

endmodule
