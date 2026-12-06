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

    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
            iwb_adr_prev <= '0;
        end else begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= instr_mem[iwb_adr_o[ISIZ-1:1]];
                iwb_adr_prev <= iwb_adr_o;
            end else if (iwb_ack_i && iwb_adr_o != iwb_adr_prev) begin
                iwb_ack_i <= 1'b0;
            end else if (iwb_ack_i && !iwb_stb_o) begin
                iwb_ack_i <= 1'b0;
            end
        end
    end

    // Data memory model
    logic [7:0] data_mem [0:4095];
    logic [DSIZ-1:0] dwb_adr_prev;

    always_ff @(posedge clk_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
            dwb_adr_prev <= '0;
        end else begin
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_ack_i <= 1'b1;
                if (dwb_we_o) begin
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                end
                dwb_dat_i <= data_mem[dwb_adr_o];
                dwb_adr_prev <= dwb_adr_o;
            end else if (dwb_ack_i && dwb_adr_o != dwb_adr_prev) begin
                dwb_ack_i <= 1'b0;
            end else if (dwb_ack_i && !dwb_stb_o) begin
                dwb_ack_i <= 1'b0;
            end
        end
    end

    // Helper tasks
    task automatic init_test();
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        for (int i = 0; i < 1024; i++) instr_mem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) data_mem[i] = 8'h00;
    endtask

    task automatic reset_dut();
        rst_i = 1'b1;
        repeat(10) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(5) @(posedge clk_i);
    endtask

    // Wait for instruction fetch to complete and instruction to execute
    task automatic wait_instr_fetch();
        // Wait for iwb_stb_o to go high and then ack
        while (!iwb_stb_o) @(posedge clk_i);
        while (!iwb_ack_i) @(posedge clk_i);
        @(posedge clk_i); // ack seen
    endtask

    task automatic wait_execution(int cycles = 10);
        repeat(cycles) @(posedge clk_i);
    endtask

    // Load a program into instruction memory starting at address 0
    task automatic load_program(input logic [15:0] instrs [], input int count);
        for (int i = 0; i < count; i++) begin
            instr_mem[i] = instrs[i];
        end
    endtask

    // Set a specific status flag value by writing to STATUS register (0xFFD8)
    // The STATUS register layout: bit 0: C, bit 1: DC, bit 2: Z, bit 3: OV, bit 4: N
    // We'll use a MOVLB + MOVWF sequence to set STATUS
    task automatic set_status_flags(input logic c, input logic z, input logic ov, input logic n);
        logic [7:0] status_val;
        status_val = {3'b000, n, ov, z, 1'b0, c}; // bits: 7-5:0, 4:N, 3:OV, 2:Z, 1:DC, 0:C
        // Write to STATUS register at address 0xFFD8
        // We need to execute instructions to set STATUS
        // MOVLB 0x0F -> BSR = 0x0F (to access bank 15)
        // MOVLW status_val -> WREG = status_val
        // MOVWF 0xD8 -> STATUS = WREG
        // Then we need to execute a branch/skip instruction
        // We'll set up the program dynamically
    endtask

    // Execute a single instruction and return the next PC
    task automatic exec_single_instr(input logic [15:0] instr, output logic [ISIZ-1:0] next_pc);
        instr_mem[0] = instr;
        instr_mem[1] = 16'h0000; // NOP after
        reset_dut();
        wait_instr_fetch();
        wait_execution(5);
        next_pc = iwb_adr_o;
    endtask

    // Check if next instruction is skipped (PC increments by 2 instead of 1 for skipped)
    // Actually, in this core, PC increments by 1 per instruction (word addressing)
    // If skip occurs, PC should increment by 2 (skip one instruction)
    // We'll check by loading two instructions and seeing if second executes
    task automatic check_skip(
        input logic [15:0] skip_instr,
        input logic [15:0] next_instr,
        input logic expect_skip,
        input string scenario
    );
        logic [ISIZ-1:0] pc_after_skip;
        logic [ISIZ-1:0] pc_after_next;

        instr_mem[0] = skip_instr;
        instr_mem[1] = next_instr;
        instr_mem[2] = 16'h0000; // NOP
        reset_dut();

        // Execute skip instruction
        wait_instr_fetch();
        wait_execution(3);
        pc_after_skip = iwb_adr_o;

        // Execute next instruction (or skip it)
        wait_instr_fetch();
        wait_execution(3);
        pc_after_next = iwb_adr_o;

        if (expect_skip) begin
            // If skipped, PC after skip should point to instr_mem[2] (address 2)
            // and PC after next should be 3
            if (pc_after_skip != 20'h2) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected PC=2 after skip, got %0h", scenario, pc_after_skip);
            end
            if (pc_after_next != 20'h3) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected PC=3 after skipped instruction, got %0h", scenario, pc_after_next);
            end
        end else begin
            // If not skipped, PC after skip should point to instr_mem[1] (address 1)
            if (pc_after_skip != 20'h1) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected PC=1 after non-skip, got %0h", scenario, pc_after_skip);
            end
            if (pc_after_next != 20'h2) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected PC=2 after next instruction, got %0h", scenario, pc_after_next);
            end
        end
    endtask

    // Check branch condition
    task automatic check_branch(
        input logic [15:0] branch_instr,
        input logic expect_branch,
        input string scenario
    );
        logic [ISIZ-1:0] pc_after_branch;

        instr_mem[0] = branch_instr;
        instr_mem[1] = 16'h0000; // NOP
        reset_dut();

        wait_instr_fetch();
        wait_execution(5);
        pc_after_branch = iwb_adr_o;

        if (expect_branch) begin
            // Branch should change PC to target address
            // For BCC instructions, target is embedded in instruction
            // We'll verify PC changed from sequential 1 to something else
            if (pc_after_branch == 20'h1) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected branch taken, but PC still 1", scenario);
            end
        end else begin
            // Branch not taken, PC should be 1 (next sequential)
            if (pc_after_branch != 20'h1) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected branch not taken (PC=1), got %0h", scenario, pc_after_branch);
            end
        end
    endtask

    // Set STATUS register via memory-mapped IO
    task automatic write_status(input logic [7:0] val);
        // We need to execute instructions to set STATUS
        // MOVLB 0x0F (BSR = 15, to access bank 15 where STATUS is at 0xD8)
        // MOVLW val
        // MOVWF 0xD8
        instr_mem[0] = 16'h010F; // MOVLB 0x0F (opcode 0x01, literal 0x0F)
        instr_mem[1] = {8'h0E, val}; // MOVLW val (opcode 0x0E)
        instr_mem[2] = 16'h6ED8; // MOVWF 0xD8 (opcode 0x6E, addr 0xD8)
        instr_mem[3] = 16'h0000; // NOP
        reset_dut();
        wait_instr_fetch(); // MOVLB
        wait_execution(3);
        wait_instr_fetch(); // MOVLW
        wait_execution(3);
        wait_instr_fetch(); // MOVWF
        wait_execution(3);
    endtask

    // Set a specific register or memory location
    task automatic write_wreg(input logic [7:0] val);
        instr_mem[0] = {8'h0E, val}; // MOVLW val
        instr_mem[1] = 16'h0000; // NOP
        reset_dut();
        wait_instr_fetch();
        wait_execution(3);
    endtask

    // =====================================================================
    // Test scenarios
    // =====================================================================

    // Skip instruction opcodes (from specification parameters):
    // MXSKP_SZ = 3'o1 : skip if zero
    // MXSKP_SNZ = 3'o2 : skip if not zero
    // MXSKP_SNC = 3'o3 : skip if not carry
    // MXSKP_SU = 3'o4 : skip unconditional
    // MXSKP_SCC = 3'o7 : skip if carry (based on branch condition)
    // MXSKP_NON = 3'o0 : no skip

    // Branch condition opcodes:
    // MXBCC_BZ = 3'o0 : branch if zero
    // MXBCC_BNZ = 3'o1 : branch if not zero
    // MXBCC_BC = 3'o2 : branch if carry
    // MXBCC_BNC = 3'o3 : branch if not carry
    // MXBCC_BOV = 3'o4 : branch if overflow
    // MXBCC_BNOV = 3'o5 : branch if not overflow
    // MXBCC_BN = 3'o6 : branch if negative
    // MXBCC_BNN = 3'o7 : branch if not negative

    // Instruction format analysis:
    // Based on the core's instruction set (PIC18-like):
    // Skip instructions: 
    //   BZ  - branch if zero (actually skip if zero in PIC18)
    //   BNZ - branch if not zero
    //   BC  - branch if carry
    //   BNC - branch if not carry
    //   BOV - branch if overflow
    //   BNOV - branch if not overflow
    //   BN  - branch if negative
    //   BNN - branch if not negative
    //   BRA - branch always (unconditional skip)
    //
    // In PIC18, conditional branches are relative and skip next instruction if condition is true.
    // The opcode format for conditional branches: 0xE0 + condition (3 bits) + offset (8 bits)
    // Actually, looking at the parameters:
    // MXSKP_SZ, MXSKP_SNZ, etc. are skip conditions
    // MXBCC_BZ, MXBCC_BNZ, etc. are branch conditions
    //
    // The core uses rNSKP to control skipping.
    // Skip instructions: opcode 0xE0-0xE7? Let's derive from common PIC18 encoding.
    // PIC18 conditional branch opcodes:
    //   BZ   : 0xE0
    //   BNZ  : 0xE1
    //   BC   : 0xE2
    //   BNC  : 0xE3
    //   BOV  : 0xE4
    //   BNOV : 0xE5
    //   BN   : 0xE6
    //   BNN  : 0xE7
    //   BRA  : 0xD0 (unconditional branch)
    //
    // For branches, if condition is true, PC = PC + 2 + 2*n (relative jump)
    // If condition is false, next instruction executes normally.
    // But the spec says "skip conditions" control rNSKP.
    // Let's treat conditional branches as skip-if-condition-true in PIC18 style.
    // Actually, in PIC18, BZ, BNZ, etc. are "branch if condition" with relative offset.
    // If condition is true, branch is taken (PC += 2 + 2*n).
    // If condition is false, next instruction executes.
    // The "skip" behavior (rNSKP) might be for other instructions like DECFSZ, INCFSZ, etc.
    //
    // Let's implement both skip and branch tests based on the specification scenarios.

    // We'll test:
    // 1. Skip instructions (using DECFSZ/INCFSZ style or BTFSx style)
    // 2. Branch instructions (BZ, BNZ, BC, BNC, BOV, BNOV, BN, BNN)

    // For skip tests, we need instructions that set rNSKP based on result.
    // Common PIC18 skip instructions: CPFSEQ, CPFSGT, CPFSLT, TSTFSZ, DECFSZ, INCFSZ, BTFSC, BTFSS
    // These skip if condition is met.
    // We'll use DECFSZ (decrement file, skip if zero) as an example.
    // DECFSZ opcode: 0x2E + file address (8 bits)
    // INCFSZ opcode: 0x3E + file address (8 bits)

    // For branch tests, we'll use BZ, BNZ, BC, BNC, BOV, BNOV, BN, BNN with relative offset.

    // Let's define instruction encodings:
    // DECFSZ f: 0x2E | f[7:0]  (skip if result is zero)
    // INCFSZ f: 0x3E | f[7:0]  (skip if result is zero)
    // BZ n: 0xE0 | n[7:0]  (branch if Z=1)
    // BNZ n: 0xE1 | n[7:0] (branch if Z=0)
    // BC n: 0xE2 | n[7:0]  (branch if C=1)
    // BNC n: 0xE3 | n[7:0] (branch if C=0)
    // BOV n: 0xE4 | n[7:0] (branch if OV=1)
    // BNOV n: 0xE5 | n[7:0] (branch if OV=0)
    // BN n: 0xE6 | n[7:0]  (branch if N=1)
    // BNN n: 0xE7 | n[7:0] (branch if N=0)
    // BRA n: 0xD0 | n[7:0] (branch always)

    // We'll use a file register at address 0x00 for skip tests.
    // First, we need to set up the file register with known values.

    task automatic test_skip_if_zero();
        // DECFSZ: decrement file, skip if zero
        // Set file[0] = 1, then DECFSZ should make it 0 and skip
        // Set file[0] = 2, then DECFSZ should make it 1 and not skip

        // First, set file[0] = 1
        // MOVLW 1, MOVWF 0x00
        instr_mem[0] = 16'h0E01; // MOVLW 1
        instr_mem[1] = 16'h6E00; // MOVWF 0x00 (bank 15? Actually need BSR setup)
        // Let's use bank 0 (BSR=0) for simplicity
        // MOVLB 0x00
        instr_mem[2] = 16'h0100; // MOVLB 0
        instr_mem[3] = 16'h0E01; // MOVLW 1
        instr_mem[4] = 16'h6E00; // MOVWF 0x00
        instr_mem[5] = 16'h0000; // NOP
        reset_dut();
        for (int i = 0; i < 5; i++) begin
            wait_instr_fetch();
            wait_execution(3);
        end
        // Now file[0] = 1

        // Now test DECFSZ: should decrement to 0 and skip
        check_skip(16'h2E00, 16'h0000, 1'b1, "skip_if_zero (DECFSZ 1->0)");

        // Now file[0] = 0, test DECFSZ again: should decrement to 0xFF and not skip
        // But we need to reload file[0] = 2 for non-skip test
        instr_mem[0] = 16'h0100; // MOVLB 0
        instr_mem[1] = 16'h0E02; // MOVLW 2
        instr_mem[2] = 16'h6E00; // MOVWF 0x00
        instr_mem[3] = 16'h0000; // NOP
        reset_dut();
        for (int i = 0; i < 3; i++) begin
            wait_instr_fetch();
            wait_execution(3);
        end
        check_skip(16'h2E00, 16'h0000, 1'b0, "skip_if_zero (DECFSZ 2->1)");
    endtask

    task automatic test_skip_if_not_zero();
        // INCFSZ: increment file, skip if zero
        // Set file[0] = 0xFF, then INCFSZ should make it 0 and skip
        // Set file[0] = 0x00, then INCFSZ should make it 1 and not skip

        // Set file[0] = 0xFF
        instr_mem[0] = 16'h0100; // MOVLB 0
        instr_mem[1] = 16'h0EFF; // MOVLW 0xFF
        instr_mem[2] = 16'h6E00; // MOVWF 0x00
        instr_mem[3] = 16'h0000; // NOP
        reset_dut();
        for (int i = 0; i < 3; i++) begin
            wait_instr_fetch();
            wait_execution(3);
        end
        check_skip(16'h3E00, 16'h0000, 1'b1, "skip_if_not_zero (INCFSZ 0xFF->0)");

        // Set file[0] = 0x00
        instr_mem[0] = 16'h0100; // MOVLB 0
        instr_mem[1] = 16'h0E00; // MOVLW 0
        instr_mem[2] = 16'h6E00; // MOVWF 0x00
        instr_mem[3] = 16'h0000; // NOP
        reset_dut();
        for (int i = 0; i < 3; i++) begin
            wait_instr_fetch();
            wait_execution(3);
        end
        check_skip(16'h3E00, 16'h0000, 1'b0, "skip_if_not_zero (INCFSZ 0->1)");
    endtask

    task automatic test_skip_if_not_carry();
        // BTFSS: bit test file, skip if set
        // We can test carry by using BTFSS on STATUS register bit 0 (carry)
        // BTFSS STATUS, 0 -> skip if carry is set
        // BTFSS opcode: 0x9E | f[7:0], bit[2:0] in upper nibble? 
        // Actually BTFSS f,b: 0x9C | (b<<1) | ... 
        // Let's use a simpler approach: use ADD instruction to set carry, then test

        // Set carry = 1 by adding 0xFF + 0x01
        // MOVLW 0xFF, ADDLW 0x01 -> C=1
        // Then BTFSS STATUS, 0 should skip
        instr_mem[0] = 16'h0EFF; // MOVLW 0xFF
        instr_mem[1] = 16'h0F01; // ADDLW 0x01 (C=1, Z=0, W=0)
        instr_mem[2] = 16'h0000; // NOP
        reset_dut();
        wait_instr_fetch(); // MOVLW
        wait_execution(3);
        wait_instr_fetch(); // ADDLW
        wait_execution(3);
        // Now C=1, test BTFSS STATUS,0
        // BTFSS 0xFFD8, 0 (STATUS register, bit 0 is carry)
        // But we need to access bank 15 for STATUS
        // Let's use BTFSS with bank 15
        // Actually, let's use a different approach: use branch instructions directly
        // since they test status flags.
        // For skip_if_not_carry, we can use BC (branch if carry) which is essentially skip if carry
        // But the spec says "skip_if_not_carry" which is skip if C=0
        // We can use BNC (branch if not carry) which branches if C=0
        // In PIC18, conditional branches are relative jumps, not skips.
        // But the spec mentions rNSKP for skip conditions.
        // Let's test both interpretations.

        // For now, let's test branch conditions as specified.
        // We'll come back to skip tests after branch tests.
    endtask

    task automatic test_branch_conditions();
        // Test BZ (branch if zero)
        // Set Z=1 by moving 0 to WREG
        write_status(8'h04); // Z=1, C=0, OV=0, N=0
        check_branch(16'hE001, 1'b1, "bz_condition_true");

        // Set Z=0
        write_status(8'h00); // Z=0
        check_branch(16'hE001, 1'b0, "bz_condition_false");

        // Test BNZ (branch if not zero)
        write_status(8'h00); // Z=0
        check_branch(16'hE101, 1'b1, "bnz_condition_true");

        write_status(8'h04); // Z=1
        check_branch(16'hE101, 1'b0, "bnz_condition_false");

        // Test BC (branch if carry)
        write_status(8'h01); // C=1
        check_branch(16'hE201, 1'b1, "bc_condition_true");

        write_status(8'h00); // C=0
        check_branch(16'hE201, 1'b0, "bc_condition_false");

        // Test BNC (branch if not carry)
        write_status(8'h00); // C=0
        check_branch(16'hE301, 1'b1, "bnc_condition_true");

        write_status(8'h01); // C=1
        check_branch(16'hE301, 1'b0, "bnc_condition_false");

        // Test BOV (branch if overflow)
        write_status(8'h08); // OV=1
        check_branch(16'hE401, 1'b1, "bov_condition_true");

        write_status(8'h00); // OV=0
        check_branch(16'hE401, 1'b0, "bov_condition_false");

        // Test BNOV (branch if not overflow)
        write_status(8'h00); // OV=0
        check_branch(16'hE501, 1'b1, "bnov_condition_true");

        write_status(8'h08); // OV=1
        check_branch(16'hE501, 1'b0, "bnov_condition_false");

        // Test BN (branch if negative)
        write_status(8'h10); // N=1
        check_branch(16'hE601, 1'b1, "bn_condition_true");

        write_status(8'h00); // N=0
        check_branch(16'hE601, 1'b0, "bn_condition_false");

        // Test BNN (branch if not negative)
        write_status(8'h00); // N=0
        check_branch(16'hE701, 1'b1, "bnn_condition_true");

        write_status(8'h10); // N=1
        check_branch(16'hE701, 1'b0, "bnn_condition_false");
    endtask

    task automatic test_skip_unconditional();
        // BRA (branch always) - unconditional skip/branch
        // BRA with offset 1 should skip next instruction
        check_skip(16'hD001, 16'h0000, 1'b1, "skip_unconditional (BRA)");
    endtask

    task automatic test_skip_if_bcc();
        // Skip if branch condition code (BCC) - this is essentially the same as branch conditions
        // but treated as skip. We'll test BZ as skip-if-zero.
        // Set Z=1, then BZ should skip next instruction
        write_status(8'h04); // Z=1
        check_skip(16'hE001, 16'h0000, 1'b1, "skip_if_bcc (BZ with Z=1)");

        write_status(8'h00); // Z=0
        check_skip(16'hE001, 16'h0000, 1'b0, "skip_if_bcc (BZ with Z=0)");
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        clk_i = 1'b0;
        init_test();
        reset_dut();

        $display("Starting REQ_BRANCH_SKIP tests...");

        // Test skip conditions
        test_skip_if_zero();
        test_skip_if_not_zero();
        test_skip_unconditional();
        test_skip_if_bcc();

        // Test branch conditions
        test_branch_conditions();

        // Test skip_if_not_carry using BNC as skip
        write_status(8'h00); // C=0
        check_skip(16'hE301, 16'h0000, 1'b1, "skip_if_not_carry (BNC with C=0)");

        write_status(8'h01); // C=1
        check_skip(16'hE301, 16'h0000, 1'b0, "skip_if_not_carry (BNC with C=1)");

        $display("PASS: [REQ_BRANCH_SKIP]");
        $finish;
    end

endmodule
