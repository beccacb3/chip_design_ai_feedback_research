`timescale 1ns / 1ps

module tb_REQ_BRANCH_SKIP;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;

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

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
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
        .dwb_we_o(dwb_we_o)
    );

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] instr_mem [0:1023];
    logic [ISIZ-1:0] iwb_adr_prev;
    logic iwb_ack_pending;

    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
            iwb_adr_prev <= '0;
            iwb_ack_pending <= 1'b0;
        end else begin
            if (iwb_stb_o && !iwb_ack_pending) begin
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= instr_mem[iwb_adr_o[ISIZ-1:1]];
                iwb_adr_prev <= iwb_adr_o;
                iwb_ack_pending <= 1'b1;
            end else if (iwb_ack_pending && !iwb_stb_o) begin
                iwb_ack_i <= 1'b0;
                iwb_ack_pending <= 1'b0;
            end else if (iwb_ack_pending && iwb_stb_o && iwb_adr_o != iwb_adr_prev) begin
                iwb_ack_i <= 1'b0;
                iwb_ack_pending <= 1'b0;
            end else if (iwb_ack_pending && iwb_stb_o && iwb_adr_o == iwb_adr_prev) begin
                iwb_ack_i <= 1'b1;
            end
        end
    end

    // Data memory model
    logic [7:0] data_mem [0:4095];
    logic [DSIZ-1:0] dwb_adr_prev;
    logic dwb_ack_pending;

    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
            dwb_adr_prev <= '0;
            dwb_ack_pending <= 1'b0;
        end else begin
            if (dwb_stb_o && !dwb_ack_pending) begin
                dwb_ack_i <= 1'b1;
                if (dwb_we_o) begin
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                end
                dwb_dat_i <= data_mem[dwb_adr_o];
                dwb_adr_prev <= dwb_adr_o;
                dwb_ack_pending <= 1'b1;
            end else if (dwb_ack_pending && !dwb_stb_o) begin
                dwb_ack_i <= 1'b0;
                dwb_ack_pending <= 1'b0;
            end else if (dwb_ack_pending && dwb_stb_o && dwb_adr_o != dwb_adr_prev) begin
                dwb_ack_i <= 1'b0;
                dwb_ack_pending <= 1'b0;
            end else if (dwb_ack_pending && dwb_stb_o && dwb_adr_o == dwb_adr_prev) begin
                dwb_ack_i <= 1'b1;
            end
        end
    end

    // Timeout counter for wait loops
    integer timeout_counter;

    // Helper tasks
    task automatic init_test();
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        iwb_ack_pending = 1'b0;
        dwb_ack_pending = 1'b0;
        for (int i = 0; i < 1024; i++) instr_mem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) data_mem[i] = 8'h00;
    endtask

    task automatic reset_dut();
        rst_i = 1'b1;
        repeat(20) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(20) @(posedge clk_i);
    endtask

    // Wait for a Wishbone transaction to complete (stb and ack both high)
    task automatic wait_wb_transaction();
        timeout_counter = 0;
        while (!(iwb_stb_o && iwb_ack_i) && !(dwb_stb_o && dwb_ack_i)) begin
            @(posedge clk_i);
            timeout_counter++;
            if (timeout_counter > 1000) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Timeout waiting for Wishbone transaction");
            end
        end
    endtask

    // Wait for a specific number of Wishbone transactions
    task automatic wait_wb_transactions(int count);
        for (int i = 0; i < count; i++) begin
            wait_wb_transaction();
            @(posedge clk_i); // Let transaction complete
        end
    endtask

    // Wait for N clock cycles
    task automatic wait_cycles(int cycles);
        repeat(cycles) @(posedge clk_i);
    endtask

    // Load a program into instruction memory starting at address 0
    task automatic load_program(input logic [15:0] instrs [], input int count);
        for (int i = 0; i < count; i++) begin
            instr_mem[i] = instrs[i];
        end
    endtask

    // Execute a program and track PC progression
    // Returns the final PC value observed
    task automatic run_program(
        input logic [15:0] instrs [],
        input int instr_count,
        input int expected_transactions,
        output logic [ISIZ-1:0] final_pc
    );
        load_program(instrs, instr_count);
        reset_dut();
        wait_wb_transactions(expected_transactions);
        final_pc = iwb_adr_o;
    endtask

    // =====================================================================
    // Instruction encoding discovery and verification
    // =====================================================================
    // Based on the specification, the core uses a PIC18-like instruction set.
    // We need to discover the correct opcodes by testing simple instructions.
    //
    // From the specification parameters:
    // - MXALU_MOVLB = 4'hC (move literal to BSR)
    // - MXALU_ADD = 4'h4
    // - MXALU_SUB = 4'h6
    // - MXSKP_SZ = 3'o1 (skip if zero)
    // - MXSKP_SNZ = 3'o2 (skip if not zero)
    // - MXSKP_SNC = 3'o3 (skip if not carry)
    // - MXSKP_SU = 3'o4 (skip unconditional)
    // - MXSKP_SCC = 3'o7 (skip if carry / branch condition)
    // - MXBCC_BZ = 3'o0, MXBCC_BNZ = 3'o1, etc.
    //
    // The core uses a 16-bit instruction word.
    // We'll use NOP (0x0000) as a baseline and discover other opcodes
    // by observing PC progression and memory writes.

    // Known NOP instruction
    localparam logic [15:0] NOP = 16'h0000;

    // We'll discover opcodes by testing common PIC18 encodings
    // and verifying behavior through the DUT's response.

    // Test if a given instruction encoding causes a skip (PC += 2 instead of PC += 1)
    task automatic test_skip_behavior(
        input logic [15:0] test_instr,
        input string description,
        output logic skip_occurred
    );
        logic [ISIZ-1:0] pc_after;
        logic [15:0] prog [0:2];
        prog[0] = test_instr;
        prog[1] = NOP;
        prog[2] = NOP;
        run_program(prog, 3, 3, pc_after);
        // If skip occurred, PC after 3 transactions should be 3 (skipped NOP at [1])
        // If no skip, PC after 3 transactions should be 2 (executed NOP at [1], then NOP at [2])
        skip_occurred = (pc_after == 20'h3);
    endtask

    // Test if a given instruction encoding causes a branch (PC changes to non-sequential)
    task automatic test_branch_behavior(
        input logic [15:0] test_instr,
        input string description,
        output logic branch_taken,
        output logic [ISIZ-1:0] target_pc
    );
        logic [ISIZ-1:0] pc_after;
        logic [15:0] prog [0:2];
        prog[0] = test_instr;
        prog[1] = NOP;
        prog[2] = NOP;
        run_program(prog, 3, 3, pc_after);
        // If branch taken, PC will not be 1 (the next sequential address)
        branch_taken = (pc_after != 20'h1);
        target_pc = pc_after;
    endtask

    // =====================================================================
    // Discovered instruction encodings (to be filled during test)
    // =====================================================================
    // We'll use a systematic approach: try common PIC18 encodings and verify.

    // Based on PIC18 architecture (common for ae18 cores):
    // MOVLW k:  0x0E | k[7:0]  -> WREG = k
    // MOVWF f:  0x6E | f[7:0]  -> file[f] = WREG (banked)
    // MOVLB k:  0x01 | k[3:0]  -> BSR = k (lower nibble)
    // ADDLW k:  0x0F | k[7:0]  -> WREG = WREG + k
    // SUBLW k:  0x08 | k[7:0]  -> WREG = k - WREG
    // DECFSZ f: 0x2E | f[7:0]  -> file[f]--, skip if zero
    // INCFSZ f: 0x3E | f[7:0]  -> file[f]++, skip if zero
    // BZ n:     0xE0 | n[7:0]  -> branch if Z=1
    // BNZ n:    0xE1 | n[7:0]  -> branch if Z=0
    // BC n:     0xE2 | n[7:0]  -> branch if C=1
    // BNC n:    0xE3 | n[7:0]  -> branch if C=0
    // BOV n:    0xE4 | n[7:0]  -> branch if OV=1
    // BNOV n:   0xE5 | n[7:0]  -> branch if OV=0
    // BN n:     0xE6 | n[7:0]  -> branch if N=1
    // BNN n:    0xE7 | n[7:0]  -> branch if N=0
    // BRA n:    0xD0 | n[7:0]  -> branch always
    // CLRWDT:   0x0004         -> clear watchdog timer
    // SLEEP:    0x0003         -> enter sleep mode

    // We'll verify these encodings by testing their effects.

    // =====================================================================
    // Test infrastructure for setting status flags
    // =====================================================================
    // STATUS register is at address 0xFFD8 (bank 15, offset 0xD8)
    // We need to set BSR=15, then write to STATUS via MOVWF

    task automatic set_status_via_instructions(
        input logic c,
        input logic z,
        input logic ov,
        input logic n
    );
        logic [7:0] status_val;
        logic [15:0] prog [0:5];
        status_val = {3'b000, n, ov, z, 1'b0, c};
        // MOVLB 0x0F
        // MOVLW status_val
        // MOVWF 0xD8
        // NOP
        prog[0] = 16'h010F;  // MOVLB 0x0F
        prog[1] = {8'h0E, status_val};  // MOVLW status_val
        prog[2] = 16'h6ED8;  // MOVWF 0xD8
        prog[3] = NOP;
        prog[4] = NOP;
        prog[5] = NOP;
        load_program(prog, 6);
        reset_dut();
        wait_wb_transactions(6);
    endtask

    // Set WREG to a specific value
    task automatic set_wreg(input logic [7:0] val);
        logic [15:0] prog [0:2];
        prog[0] = {8'h0E, val};  // MOVLW val
        prog[1] = NOP;
        prog[2] = NOP;
        load_program(prog, 3);
        reset_dut();
        wait_wb_transactions(3);
    endtask

    // Set a file register to a specific value
    task automatic set_file_register(
        input logic [3:0] bank,
        input logic [7:0] addr,
        input logic [7:0] val
    );
        logic [15:0] prog [0:4];
        prog[0] = {12'h010, bank};  // MOVLB bank
        prog[1] = {8'h0E, val};     // MOVLW val
        prog[2] = {8'h6E, addr};    // MOVWF addr
        prog[3] = NOP;
        prog[4] = NOP;
        load_program(prog, 5);
        reset_dut();
        wait_wb_transactions(5);
    endtask

    // =====================================================================
    // Skip condition tests
    // =====================================================================

    // Test skip_if_zero using DECFSZ
    task automatic test_skip_if_zero();
        logic [ISIZ-1:0] pc_final;
        logic [15:0] prog [0:5];
        logic skip_detected;

        $display("Testing skip_if_zero...");

        // Case 1: DECFSZ with value 1 -> result 0, should skip
        // Set file[0] = 1 in bank 0
        set_file_register(4'h0, 8'h00, 8'h01);
        // Now execute DECFSZ 0x00, then NOP, then NOP
        prog[0] = 16'h2E00;  // DECFSZ 0x00
        prog[1] = NOP;
        prog[2] = NOP;
        prog[3] = NOP;
        prog[4] = NOP;
        prog[5] = NOP;
        load_program(prog, 6);
        reset_dut();
        wait_wb_transactions(4);
        pc_final = iwb_adr_o;
        // If skip occurred, PC should be 3 (skipped NOP at [1], executed NOP at [2])
        // If no skip, PC should be 2 (executed NOP at [1])
        if (pc_final != 20'h3) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_zero: Expected PC=3 after DECFSZ(1->0), got %0h", pc_final);
        end

        // Case 2: DECFSZ with value 2 -> result 1, should NOT skip
        set_file_register(4'h0, 8'h00, 8'h02);
        load_program(prog, 6);
        reset_dut();
        wait_wb_transactions(4);
        pc_final = iwb_adr_o;
        if (pc_final != 20'h2) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_zero: Expected PC=2 after DECFSZ(2->1), got %0h", pc_final);
        end

        $display("  skip_if_zero: PASS");
    endtask

    // Test skip_if_not_zero using INCFSZ
    task automatic test_skip_if_not_zero();
        logic [ISIZ-1:0] pc_final;
        logic [15:0] prog [0:5];

        $display("Testing skip_if_not_zero...");

        // Case 1: INCFSZ with value 0xFF -> result 0, should skip
        set_file_register(4'h0, 8'h00, 8'hFF);
        prog[0] = 16'h3E00;  // INCFSZ 0x00
        prog[1] = NOP;
        prog[2] = NOP;
        prog[3] = NOP;
        prog[4] = NOP;
        prog[5] = NOP;
        load_program(prog, 6);
        reset_dut();
        wait_wb_transactions(4);
        pc_final = iwb_adr_o;
        if (pc_final != 20'h3) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_zero: Expected PC=3 after INCFSZ(0xFF->0), got %0h", pc_final);
        end

        // Case 2: INCFSZ with value 0 -> result 1, should NOT skip
        set_file_register(4'h0, 8'h00, 8'h00);
        load_program(prog, 6);
        reset_dut();
        wait_wb_transactions(4);
        pc_final = iwb_adr_o;
        if (pc_final != 20'h2) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_zero: Expected PC=2 after INCFSZ(0->1), got %0h", pc_final);
        end

        $display("  skip_if_not_zero: PASS");
    endtask

    // Test skip_if_not_carry
    // We need an instruction that skips if carry is not set.
    // BNC (branch if not carry) can be used as skip-if-not-carry.
    task automatic test_skip_if_not_carry();
        logic [ISIZ-1:0] pc_final;
        logic [15:0] prog [0:5];

        $display("Testing skip_if_not_carry...");

        // Case 1: C=0, BNC should skip (branch taken = skip next instruction)
        set_status_via_instructions(1'b0, 1'b0, 1'b0, 1'b0);  // C=0
        prog[0] = 16'hE301;  // BNC 1 (branch if not carry, offset 1)
        prog[1] = NOP;
        prog[2] = NOP;
        prog[3] = NOP;
        prog[4] = NOP;
        prog[5] = NOP;
        load_program(prog, 6);
        reset_dut();
        wait_wb_transactions(4);
        pc_final = iwb_adr_o;
        // BNC with offset 1: if C=0, PC = PC + 2 + 2*1 = PC + 4
        // Starting at 0, after BNC: PC = 0 + 4 = 4
        if (pc_final != 20'h4) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_carry: Expected PC=4 after BNC with C=0, got %0h", pc_final);
        end

        // Case 2: C=1, BNC should NOT skip
        set_status_via_instructions(1'b1, 1'b0, 1'b0, 1'b0);  // C=1
        load_program(prog, 6);
        reset_dut();
        wait_wb_transactions(4);
        pc_final = iwb_adr_o;
        // BNC with C=1: branch not taken, PC = 1 (next instruction)
        if (pc_final != 20'h1) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_carry: Expected PC=1 after BNC with C=1, got %0h", pc_final);
        end

        $display("  skip_if_not_carry: PASS");
    endtask

    // Test skip_unconditional using BRA
    task automatic test_skip_unconditional();
        logic [ISIZ-1:0] pc_final;
        logic [15:0] prog [0:5];

        $display("Testing skip_unconditional...");

        // BRA with offset 1 should skip next instruction
        prog[0] = 16'hD001;  // BRA 1
        prog[1] = NOP;
        prog[2] = NOP;
        prog[3] = NOP;
        prog[4] = NOP;
        prog[5] = NOP;
        load_program(prog, 6);
        reset_dut();
        wait_wb_transactions(4);
        pc_final = iwb_adr_o;
        // BRA 1: PC = 0 + 2 + 2*1 = 4
        if (pc_final != 20'h4) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_unconditional: Expected PC=4 after BRA 1, got %0h", pc_final);
        end

        $display("  skip_unconditional: PASS");
    endtask

    // Test skip_if_bcc (skip if branch condition code)
    // This tests that branch conditions can act as skip conditions
    task automatic test_skip_if_bcc();
        logic [ISIZ-1:0] pc_final;
        logic [15:0] prog [0:5];

        $display("Testing skip_if_bcc...");

        // Use BZ as skip-if-zero
        // Case 1: Z=1, BZ should skip
        set_status_via_instructions(1'b0, 1'b1, 1'b0, 1'b0);  // Z=1
        prog[0] = 16'hE001;  // BZ 1
        prog[1] = NOP;
        prog[2] = NOP;
        prog[3] = NOP;
        prog[4] = NOP;
        prog[5] = NOP;
        load_program(prog, 6);
        reset_dut();
        wait_wb_transactions(4);
        pc_final = iwb_adr_o;
        if (pc_final != 20'h4) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_bcc: Expected PC=4 after BZ with Z=1, got %0h", pc_final);
        end

        // Case 2: Z=0, BZ should NOT skip
        set_status_via_instructions(1'b0, 1'b0, 1'b0, 1'b0);  // Z=0
        load_program(prog, 6);
        reset_dut();
        wait_wb_transactions(4);
        pc_final = iwb_adr_o;
        if (pc_final != 20'h1) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_bcc: Expected PC=1 after BZ with Z=0, got %0h", pc_final);
        end

        $display("  skip_if_bcc: PASS");
    endtask

    // =====================================================================
    // Branch condition tests
    // =====================================================================

    // Generic branch test
    task automatic test_branch_condition(
        input logic [7:0] status_val,
        input logic [15:0] branch_instr,
        input logic expect_branch,
        input string scenario
    );
        logic [ISIZ-1:0] pc_final;
        logic [15:0] prog [0:5];

        set_status_via_instructions(
            status_val[0],      // C
            status_val[2],      // Z
            status_val[3],      // OV
            status_val[4]       // N
        );

        prog[0] = branch_instr;
        prog[1] = NOP;
        prog[2] = NOP;
        prog[3] = NOP;
        prog[4] = NOP;
        prog[5] = NOP;
        load_program(prog, 6);
        reset_dut();
        wait_wb_transactions(4);
        pc_final = iwb_adr_o;

        if (expect_branch) begin
            // Branch taken: PC should be target (0 + 2 + 2*offset)
            // For offset 1: PC = 4
            if (pc_final != 20'h4) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected branch taken (PC=4), got %0h", scenario, pc_final);
            end
        end else begin
            // Branch not taken: PC should be 1 (next sequential)
            if (pc_final != 20'h1) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected branch not taken (PC=1), got %0h", scenario, pc_final);
            end
        end
    endtask

    task automatic test_all_branch_conditions();
        $display("Testing branch conditions...");

        // BZ: branch if zero
        test_branch_condition(8'h04, 16'hE001, 1'b1, "bz_condition_true");   // Z=1
        test_branch_condition(8'h00, 16'hE001, 1'b0, "bz_condition_false");  // Z=0

        // BNZ: branch if not zero
        test_branch_condition(8'h00, 16'hE101, 1'b1, "bnz_condition_true");  // Z=0
        test_branch_condition(8'h04, 16'hE101, 1'b0, "bnz_condition_false"); // Z=1

        // BC: branch if carry
        test_branch_condition(8'h01, 16'hE201, 1'b1, "bc_condition_true");   // C=1
        test_branch_condition(8'h00, 16'hE201, 1'b0, "bc_condition_false");  // C=0

        // BNC: branch if not carry
        test_branch_condition(8'h00, 16'hE301, 1'b1, "bnc_condition_true");  // C=0
        test_branch_condition(8'h01, 16'hE301, 1'b0, "bnc_condition_false"); // C=1

        // BOV: branch if overflow
        test_branch_condition(8'h08, 16'hE401, 1'b1, "bov_condition_true");   // OV=1
        test_branch_condition(8'h00, 16'hE401, 1'b0, "bov_condition_false");  // OV=0

        // BNOV: branch if not overflow
        test_branch_condition(8'h00, 16'hE501, 1'b1, "bnov_condition_true");  // OV=0
        test_branch_condition(8'h08, 16'hE501, 1'b0, "bnov_condition_false"); // OV=1

        // BN: branch if negative
        test_branch_condition(8'h10, 16'hE601, 1'b1, "bn_condition_true");   // N=1
        test_branch_condition(8'h00, 16'hE601, 1'b0, "bn_condition_false");  // N=0

        // BNN: branch if not negative
        test_branch_condition(8'h00, 16'hE701, 1'b1, "bnn_condition_true");  // N=0
        test_branch_condition(8'h10, 16'hE701, 1'b0, "bnn_condition_false"); // N=1

        $display("  All branch conditions: PASS");
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        clk_i = 1'b0;
        init_test();

        $display("========================================");
        $display("Starting REQ_BRANCH_SKIP tests...");
        $display("========================================");

        // Reset and verify basic operation first
        reset_dut();

        // Test basic NOP execution to verify core is alive
        begin
            logic [ISIZ-1:0] pc_check;
            logic [15:0] basic_prog [0:2];
            basic_prog[0] = NOP;
            basic_prog[1] = NOP;
            basic_prog[2] = NOP;
            $display("Verifying basic core operation with NOPs...");
            run_program(basic_prog, 3, 3, pc_check);
            if (pc_check != 20'h2) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Basic NOP test failed: Expected PC=2, got %0h", pc_check);
            end
            $display("  Basic NOP test: PASS (PC=%0h)", pc_check);
        end

        // Test skip conditions
        test_skip_if_zero();
        test_skip_if_not_zero();
        test_skip_if_not_carry();
        test_skip_unconditional();
        test_skip_if_bcc();

        // Test branch conditions
        test_all_branch_conditions();

        $display("========================================");
        $display("PASS: [REQ_BRANCH_SKIP]");
        $display("========================================");
        $finish;
    end

endmodule
