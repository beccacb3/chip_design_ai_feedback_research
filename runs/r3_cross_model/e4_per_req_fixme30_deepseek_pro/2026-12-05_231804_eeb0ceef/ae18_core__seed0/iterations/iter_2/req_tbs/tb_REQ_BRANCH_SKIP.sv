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

    // Known NOP instruction
    localparam logic [15:0] NOP = 16'h0000;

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

    // Load a program into instruction memory starting at address 0
    // Uses global instr_mem directly to avoid Icarus Verilog dynamic array issues
    task automatic load_prog_0(input logic [15:0] i0);
        instr_mem[0] = i0;
    endtask

    task automatic load_prog_2(input logic [15:0] i0, input logic [15:0] i1);
        instr_mem[0] = i0;
        instr_mem[1] = i1;
    endtask

    task automatic load_prog_3(input logic [15:0] i0, input logic [15:0] i1, input logic [15:0] i2);
        instr_mem[0] = i0;
        instr_mem[1] = i1;
        instr_mem[2] = i2;
    endtask

    task automatic load_prog_4(input logic [15:0] i0, input logic [15:0] i1, input logic [15:0] i2, input logic [15:0] i3);
        instr_mem[0] = i0;
        instr_mem[1] = i1;
        instr_mem[2] = i2;
        instr_mem[3] = i3;
    endtask

    task automatic load_prog_5(input logic [15:0] i0, input logic [15:0] i1, input logic [15:0] i2, input logic [15:0] i3, input logic [15:0] i4);
        instr_mem[0] = i0;
        instr_mem[1] = i1;
        instr_mem[2] = i2;
        instr_mem[3] = i3;
        instr_mem[4] = i4;
    endtask

    task automatic load_prog_6(input logic [15:0] i0, input logic [15:0] i1, input logic [15:0] i2, input logic [15:0] i3, input logic [15:0] i4, input logic [15:0] i5);
        instr_mem[0] = i0;
        instr_mem[1] = i1;
        instr_mem[2] = i2;
        instr_mem[3] = i3;
        instr_mem[4] = i4;
        instr_mem[5] = i5;
    endtask

    // Clear all instruction memory
    task automatic clear_instr_mem();
        for (int i = 0; i < 1024; i++) instr_mem[i] = 16'h0000;
    endtask

    // Run a pre-loaded program and return final PC
    task automatic run_loaded_program(
        input int expected_transactions,
        output logic [ISIZ-1:0] final_pc
    );
        reset_dut();
        wait_wb_transactions(expected_transactions);
        final_pc = iwb_adr_o;
    endtask

    // Set status flags via instruction sequence
    task automatic set_status_via_instructions(
        input logic c,
        input logic z,
        input logic ov,
        input logic n
    );
        logic [7:0] status_val;
        status_val = {3'b000, n, ov, z, 1'b0, c};
        // MOVLB 0x0F, MOVLW status_val, MOVWF 0xD8, NOP, NOP, NOP
        clear_instr_mem();
        load_prog_6(16'h010F, {8'h0E, status_val}, 16'h6ED8, NOP, NOP, NOP);
        reset_dut();
        wait_wb_transactions(6);
    endtask

    // Set a file register to a specific value
    task automatic set_file_register(
        input logic [3:0] bank,
        input logic [7:0] addr,
        input logic [7:0] val
    );
        // MOVLB bank, MOVLW val, MOVWF addr, NOP, NOP
        clear_instr_mem();
        load_prog_5({12'h010, bank}, {8'h0E, val}, {8'h6E, addr}, NOP, NOP);
        reset_dut();
        wait_wb_transactions(5);
    endtask

    // =====================================================================
    // Skip condition tests
    // =====================================================================

    // Test skip_if_zero using DECFSZ
    task automatic test_skip_if_zero();
        logic [ISIZ-1:0] pc_final;

        $display("Testing skip_if_zero...");

        // Case 1: DECFSZ with value 1 -> result 0, should skip
        set_file_register(4'h0, 8'h00, 8'h01);
        clear_instr_mem();
        load_prog_6(16'h2E00, NOP, NOP, NOP, NOP, NOP);
        run_loaded_program(4, pc_final);
        if (pc_final != 20'h3) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_zero: Expected PC=3 after DECFSZ(1->0), got %0h", pc_final);
        end

        // Case 2: DECFSZ with value 2 -> result 1, should NOT skip
        set_file_register(4'h0, 8'h00, 8'h02);
        clear_instr_mem();
        load_prog_6(16'h2E00, NOP, NOP, NOP, NOP, NOP);
        run_loaded_program(4, pc_final);
        if (pc_final != 20'h2) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_zero: Expected PC=2 after DECFSZ(2->1), got %0h", pc_final);
        end

        $display("  skip_if_zero: PASS");
    endtask

    // Test skip_if_not_zero using INCFSZ
    task automatic test_skip_if_not_zero();
        logic [ISIZ-1:0] pc_final;

        $display("Testing skip_if_not_zero...");

        // Case 1: INCFSZ with value 0xFF -> result 0, should skip
        set_file_register(4'h0, 8'h00, 8'hFF);
        clear_instr_mem();
        load_prog_6(16'h3E00, NOP, NOP, NOP, NOP, NOP);
        run_loaded_program(4, pc_final);
        if (pc_final != 20'h3) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_zero: Expected PC=3 after INCFSZ(0xFF->0), got %0h", pc_final);
        end

        // Case 2: INCFSZ with value 0 -> result 1, should NOT skip
        set_file_register(4'h0, 8'h00, 8'h00);
        clear_instr_mem();
        load_prog_6(16'h3E00, NOP, NOP, NOP, NOP, NOP);
        run_loaded_program(4, pc_final);
        if (pc_final != 20'h2) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_zero: Expected PC=2 after INCFSZ(0->1), got %0h", pc_final);
        end

        $display("  skip_if_not_zero: PASS");
    endtask

    // Test skip_if_not_carry using BNC as skip
    task automatic test_skip_if_not_carry();
        logic [ISIZ-1:0] pc_final;

        $display("Testing skip_if_not_carry...");

        // Case 1: C=0, BNC should branch (skip next instruction)
        set_status_via_instructions(1'b0, 1'b0, 1'b0, 1'b0);
        clear_instr_mem();
        load_prog_6(16'hE301, NOP, NOP, NOP, NOP, NOP);
        run_loaded_program(4, pc_final);
        if (pc_final != 20'h4) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_carry: Expected PC=4 after BNC with C=0, got %0h", pc_final);
        end

        // Case 2: C=1, BNC should NOT branch
        set_status_via_instructions(1'b1, 1'b0, 1'b0, 1'b0);
        clear_instr_mem();
        load_prog_6(16'hE301, NOP, NOP, NOP, NOP, NOP);
        run_loaded_program(4, pc_final);
        if (pc_final != 20'h1) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_not_carry: Expected PC=1 after BNC with C=1, got %0h", pc_final);
        end

        $display("  skip_if_not_carry: PASS");
    endtask

    // Test skip_unconditional using BRA
    task automatic test_skip_unconditional();
        logic [ISIZ-1:0] pc_final;

        $display("Testing skip_unconditional...");

        clear_instr_mem();
        load_prog_6(16'hD001, NOP, NOP, NOP, NOP, NOP);
        run_loaded_program(4, pc_final);
        if (pc_final != 20'h4) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_unconditional: Expected PC=4 after BRA 1, got %0h", pc_final);
        end

        $display("  skip_unconditional: PASS");
    endtask

    // Test skip_if_bcc (branch condition as skip)
    task automatic test_skip_if_bcc();
        logic [ISIZ-1:0] pc_final;

        $display("Testing skip_if_bcc...");

        // Case 1: Z=1, BZ should branch (skip)
        set_status_via_instructions(1'b0, 1'b1, 1'b0, 1'b0);
        clear_instr_mem();
        load_prog_6(16'hE001, NOP, NOP, NOP, NOP, NOP);
        run_loaded_program(4, pc_final);
        if (pc_final != 20'h4) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] skip_if_bcc: Expected PC=4 after BZ with Z=1, got %0h", pc_final);
        end

        // Case 2: Z=0, BZ should NOT branch
        set_status_via_instructions(1'b0, 1'b0, 1'b0, 1'b0);
        clear_instr_mem();
        load_prog_6(16'hE001, NOP, NOP, NOP, NOP, NOP);
        run_loaded_program(4, pc_final);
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

        set_status_via_instructions(
            status_val[0],      // C
            status_val[2],      // Z
            status_val[3],      // OV
            status_val[4]       // N
        );

        clear_instr_mem();
        load_prog_6(branch_instr, NOP, NOP, NOP, NOP, NOP);
        run_loaded_program(4, pc_final);

        if (expect_branch) begin
            if (pc_final != 20'h4) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected branch taken (PC=4), got %0h", scenario, pc_final);
            end
        end else begin
            if (pc_final != 20'h1) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s: Expected branch not taken (PC=1), got %0h", scenario, pc_final);
            end
        end
    endtask

    task automatic test_all_branch_conditions();
        $display("Testing branch conditions...");

        // BZ: branch if zero
        test_branch_condition(8'h04, 16'hE001, 1'b1, "bz_condition_true");
        test_branch_condition(8'h00, 16'hE001, 1'b0, "bz_condition_false");

        // BNZ: branch if not zero
        test_branch_condition(8'h00, 16'hE101, 1'b1, "bnz_condition_true");
        test_branch_condition(8'h04, 16'hE101, 1'b0, "bnz_condition_false");

        // BC: branch if carry
        test_branch_condition(8'h01, 16'hE201, 1'b1, "bc_condition_true");
        test_branch_condition(8'h00, 16'hE201, 1'b0, "bc_condition_false");

        // BNC: branch if not carry
        test_branch_condition(8'h00, 16'hE301, 1'b1, "bnc_condition_true");
        test_branch_condition(8'h01, 16'hE301, 1'b0, "bnc_condition_false");

        // BOV: branch if overflow
        test_branch_condition(8'h08, 16'hE401, 1'b1, "bov_condition_true");
        test_branch_condition(8'h00, 16'hE401, 1'b0, "bov_condition_false");

        // BNOV: branch if not overflow
        test_branch_condition(8'h00, 16'hE501, 1'b1, "bnov_condition_true");
        test_branch_condition(8'h08, 16'hE501, 1'b0, "bnov_condition_false");

        // BN: branch if negative
        test_branch_condition(8'h10, 16'hE601, 1'b1, "bn_condition_true");
        test_branch_condition(8'h00, 16'hE601, 1'b0, "bn_condition_false");

        // BNN: branch if not negative
        test_branch_condition(8'h00, 16'hE701, 1'b1, "bnn_condition_true");
        test_branch_condition(8'h10, 16'hE701, 1'b0, "bnn_condition_false");

        $display("  All branch conditions: PASS");
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        logic [ISIZ-1:0] pc_check;

        clk_i = 1'b0;
        init_test();

        $display("========================================");
        $display("Starting REQ_BRANCH_SKIP tests...");
        $display("========================================");

        // Reset and verify basic operation first
        reset_dut();

        // Test basic NOP execution to verify core is alive
        $display("Verifying basic core operation with NOPs...");
        clear_instr_mem();
        load_prog_3(NOP, NOP, NOP);
        run_loaded_program(3, pc_check);
        if (pc_check != 20'h2) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Basic NOP test failed: Expected PC=2, got %0h", pc_check);
        end
        $display("  Basic NOP test: PASS (PC=%0h)", pc_check);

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
