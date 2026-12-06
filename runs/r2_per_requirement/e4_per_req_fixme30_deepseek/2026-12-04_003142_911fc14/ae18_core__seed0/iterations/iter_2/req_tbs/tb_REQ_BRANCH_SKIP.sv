`timescale 1ns/1ps

module tb_REQ_BRANCH_SKIP;
    // DUT interface signals
    logic clk_i, rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    
    logic wb_clk_o, wb_rst_o;
    logic [19:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [11:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    
    // DUT instantiation
    ae18_core #(
        .ISIZ(20),
        .DSIZ(12),
        .WSIZ(16)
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
    
    // Testbench control
    logic [15:0] instr_mem [0:1023];
    logic [7:0] data_mem [0:4095];
    logic [19:0] expected_pc;
    int test_count;
    int current_pc;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task to reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 0;
        dwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        repeat (4) @(posedge clk_i);
        rst_i = 0;
        @(posedge clk_i);
        expected_pc = 0;
        current_pc = 0;
    endtask
    
    // Task to load instruction memory
    task load_instr_mem();
        for (int i = 0; i < 1024; i++) begin
            instr_mem[i] = 16'h0000; // NOP
        end
    endtask
    
    // Task to wait for instruction fetch request and provide data
    task wait_for_fetch(output logic [19:0] fetched_addr);
        // Wait for strobe
        @(posedge clk_i);
        while (!iwb_stb_o) @(posedge clk_i);
        fetched_addr = iwb_adr_o;
        // Provide data and acknowledge
        iwb_dat_i = instr_mem[fetched_addr];
        iwb_ack_i = 1;
        @(posedge clk_i);
        iwb_ack_i = 0;
    endtask
    
    // Task to wait for data bus access and handle it
    task handle_data_access();
        if (dwb_stb_o) begin
            @(posedge clk_i);
            dwb_ack_i = 1;
            if (dwb_we_o) begin
                data_mem[dwb_adr_o] = dwb_dat_o;
            end else begin
                dwb_dat_i = data_mem[dwb_adr_o];
            end
            @(posedge clk_i);
            dwb_ack_i = 0;
        end
    endtask
    
    // Task to execute a single instruction and wait for completion
    task run_instruction();
        logic [19:0] fetched_addr;
        wait_for_fetch(fetched_addr);
        // Wait for execution to complete (multi-cycle instructions)
        repeat (10) begin
            @(posedge clk_i);
            handle_data_access();
        end
    endtask
    
    // Task to set status flags through legal DUT operations
    // Write to STATUS register (0xFFD8) via data bus
    task set_status_flags(input bit c, z, n, ov, dc);
        // Wait for data bus write request
        @(posedge clk_i);
        while (!(dwb_stb_o && dwb_we_o)) @(posedge clk_i);
        // Check address is STATUS register
        if (dwb_adr_o != 12'hFD8) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] set_status_flags - unexpected address %h", dwb_adr_o);
        end
        // Provide data
        dwb_dat_i = {dc, n, ov, z, c, 3'b000};
        dwb_ack_i = 1;
        @(posedge clk_i);
        dwb_ack_i = 0;
        // Wait for write to complete
        @(posedge clk_i);
    endtask
    
    // Task to check skip behavior
    task check_skip(input string test_name, input bit expected_skip);
        logic [19:0] next_addr;
        // Wait for next instruction fetch
        wait_for_fetch(next_addr);
        if (expected_skip) begin
            // PC should have advanced by 2 (skip next instruction)
            if (next_addr != expected_pc + 2) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - expected skip, PC=%0d expected=%0d", 
                       test_name, next_addr, expected_pc + 2);
            end
            expected_pc = expected_pc + 2;
        end else begin
            // PC should have advanced by 1 (no skip)
            if (next_addr != expected_pc + 1) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - expected no skip, PC=%0d expected=%0d", 
                       test_name, next_addr, expected_pc + 1);
            end
            expected_pc = expected_pc + 1;
        end
        test_count++;
    endtask
    
    // Task to check branch behavior
    task check_branch(input string test_name, input bit expected_taken);
        logic [19:0] next_addr;
        // Wait for next instruction fetch
        wait_for_fetch(next_addr);
        if (expected_taken) begin
            // PC should have changed to branch target
            if (next_addr != expected_pc + 2) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - expected branch taken, PC=%0d expected=%0d", 
                       test_name, next_addr, expected_pc + 2);
            end
            expected_pc = expected_pc + 2;
        end else begin
            // PC should have advanced by 1 (no branch)
            if (next_addr != expected_pc + 1) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - expected no branch, PC=%0d expected=%0d", 
                       test_name, next_addr, expected_pc + 1);
            end
            expected_pc = expected_pc + 1;
        end
        test_count++;
    endtask
    
    // Task to setup a test scenario
    task setup_test(input int start_addr, input bit c, z, n, ov, dc);
        current_pc = start_addr;
        expected_pc = start_addr;
        set_status_flags(c, z, n, ov, dc);
        @(posedge clk_i);
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        current_pc = 0;
        expected_pc = 0;
        
        // Initialize memory
        load_instr_mem();
        
        // Reset DUT
        reset_dut();
        
        // Test 1: skip_if_zero (Z=1, should skip)
        setup_test(0, 0, 1, 0, 0, 0);
        instr_mem[0] = 16'h3C00; // SKPZ instruction
        instr_mem[1] = 16'h0000; // NOP (should be skipped)
        instr_mem[2] = 16'h0000; // NOP
        run_instruction();
        check_skip("skip_if_zero_Z1", 1);
        
        // Test 2: skip_if_zero (Z=0, should not skip)
        setup_test(3, 0, 0, 0, 0, 0);
        instr_mem[3] = 16'h3C00; // SKPZ instruction
        instr_mem[4] = 16'h0000; // NOP (should execute)
        instr_mem[5] = 16'h0000; // NOP
        run_instruction();
        check_skip("skip_if_zero_Z0", 0);
        
        // Test 3: skip_if_not_zero (Z=0, should skip)
        setup_test(6, 0, 0, 0, 0, 0);
        instr_mem[6] = 16'h3D00; // SKPNZ instruction
        instr_mem[7] = 16'h0000; // NOP (should be skipped)
        instr_mem[8] = 16'h0000; // NOP
        run_instruction();
        check_skip("skip_if_not_zero_Z0", 1);
        
        // Test 4: skip_if_not_zero (Z=1, should not skip)
        setup_test(9, 0, 1, 0, 0, 0);
        instr_mem[9] = 16'h3D00; // SKPNZ instruction
        instr_mem[10] = 16'h0000; // NOP (should execute)
        instr_mem[11] = 16'h0000; // NOP
        run_instruction();
        check_skip("skip_if_not_zero_Z1", 0);
        
        // Test 5: skip_if_not_carry (C=0, should skip)
        setup_test(12, 0, 0, 0, 0, 0);
        instr_mem[12] = 16'h3E00; // SKPNC instruction
        instr_mem[13] = 16'h0000; // NOP (should be skipped)
        instr_mem[14] = 16'h0000; // NOP
        run_instruction();
        check_skip("skip_if_not_carry_C0", 1);
        
        // Test 6: skip_if_not_carry (C=1, should not skip)
        setup_test(15, 1, 0, 0, 0, 0);
        instr_mem[15] = 16'h3E00; // SKPNC instruction
        instr_mem[16] = 16'h0000; // NOP (should execute)
        instr_mem[17] = 16'h0000; // NOP
        run_instruction();
        check_skip("skip_if_not_carry_C1", 0);
        
        // Test 7: skip_unconditional (should always skip)
        setup_test(18, 0, 0, 0, 0, 0);
        instr_mem[18] = 16'h3F00; // SKP instruction
        instr_mem[19] = 16'h0000; // NOP (should be skipped)
        instr_mem[20] = 16'h0000; // NOP
        run_instruction();
        check_skip("skip_unconditional", 1);
        
        // Test 8: skip_if_bcc (branch condition true, should skip)
        setup_test(21, 0, 1, 0, 0, 0); // Z=1
        instr_mem[21] = 16'h3B00; // SKPBZ instruction (skip if Z)
        instr_mem[22] = 16'h0000; // NOP (should be skipped)
        instr_mem[23] = 16'h0000; // NOP
        run_instruction();
        check_skip("skip_if_bcc_true", 1);
        
        // Test 9: skip_if_bcc (branch condition false, should not skip)
        setup_test(24, 0, 0, 0, 0, 0); // Z=0
        instr_mem[24] = 16'h3B00; // SKPBZ instruction
        instr_mem[25] = 16'h0000; // NOP (should execute)
        instr_mem[26] = 16'h0000; // NOP
        run_instruction();
        check_skip("skip_if_bcc_false", 0);
        
        // Test 10: bz_condition_true (Z=1, branch taken)
        setup_test(27, 0, 1, 0, 0, 0);
        instr_mem[27] = 16'hE000; // BZ instruction
        instr_mem[28] = 16'h0000; // NOP
        run_instruction();
        check_branch("bz_condition_true", 1);
        
        // Test 11: bz_condition_false (Z=0, no branch)
        setup_test(29, 0, 0, 0, 0, 0);
        instr_mem[29] = 16'hE000; // BZ instruction
        instr_mem[30] = 16'h0000; // NOP
        run_instruction();
        check_branch("bz_condition_false", 0);
        
        // Test 12: bnz_condition_true (Z=0, branch taken)
        setup_test(31, 0, 0, 0, 0, 0);
        instr_mem[31] = 16'hE100; // BNZ instruction
        instr_mem[32] = 16'h0000; // NOP
        run_instruction();
        check_branch("bnz_condition_true", 1);
        
        // Test 13: bnz_condition_false (Z=1, no branch)
        setup_test(33, 0, 1, 0, 0, 0);
        instr_mem[33] = 16'hE100; // BNZ instruction
        instr_mem[34] = 16'h0000; // NOP
        run_instruction();
        check_branch("bnz_condition_false", 0);
        
        // Test 14: bc_condition_true (C=1, branch taken)
        setup_test(35, 1, 0, 0, 0, 0);
        instr_mem[35] = 16'hE200; // BC instruction
        instr_mem[36] = 16'h0000; // NOP
        run_instruction();
        check_branch("bc_condition_true", 1);
        
        // Test 15: bc_condition_false (C=0, no branch)
        setup_test(37, 0, 0, 0, 0, 0);
        instr_mem[37] = 16'hE200; // BC instruction
        instr_mem[38] = 16'h0000; // NOP
        run_instruction();
        check_branch("bc_condition_false", 0);
        
        // Test 16: bnc_condition_true (C=0, branch taken)
        setup_test(39, 0, 0, 0, 0, 0);
        instr_mem[39] = 16'hE300; // BNC instruction
        instr_mem[40] = 16'h0000; // NOP
        run_instruction();
        check_branch("bnc_condition_true", 1);
        
        // Test 17: bnc_condition_false (C=1, no branch)
        setup_test(41, 1, 0, 0, 0, 0);
        instr_mem[41] = 16'hE300; // BNC instruction
        instr_mem[42] = 16'h0000; // NOP
        run_instruction();
        check_branch("bnc_condition_false", 0);
        
        // Test 18: bov_condition_true (OV=1, branch taken)
        setup_test(43, 0, 0, 0, 1, 0);
        instr_mem[43] = 16'hE400; // BOV instruction
        instr_mem[44] = 16'h0000; // NOP
        run_instruction();
        check_branch("bov_condition_true", 1);
        
        // Test 19: bov_condition_false (OV=0, no branch)
        setup_test(45, 0, 0, 0, 0, 0);
        instr_mem[45] = 16'hE400; // BOV instruction
        instr_mem[46] = 16'h0000; // NOP
        run_instruction();
        check_branch("bov_condition_false", 0);
        
        // Test 20: bnov_condition_true (OV=0, branch taken)
        setup_test(47, 0, 0, 0, 0, 0);
        instr_mem[47] = 16'hE500; // BNOV instruction
        instr_mem[48] = 16'h0000; // NOP
        run_instruction();
        check_branch("bnov_condition_true", 1);
        
        // Test 21: bnov_condition_false (OV=1, no branch)
        setup_test(49, 0, 0, 0, 1, 0);
        instr_mem[49] = 16'hE500; // BNOV instruction
        instr_mem[50] = 16'h0000; // NOP
        run_instruction();
        check_branch("bnov_condition_false", 0);
        
        // Test 22: bn_condition_true (N=1, branch taken)
        setup_test(51, 0, 0, 1, 0, 0);
        instr_mem[51] = 16'hE600; // BN instruction
        instr_mem[52] = 16'h0000; // NOP
        run_instruction();
        check_branch("bn_condition_true", 1);
        
        // Test 23: bn_condition_false (N=0, no branch)
        setup_test(53, 0, 0, 0, 0, 0);
        instr_mem[53] = 16'hE600; // BN instruction
        instr_mem[54] = 16'h0000; // NOP
        run_instruction();
        check_branch("bn_condition_false", 0);
        
        // Test 24: bnn_condition_true (N=0, branch taken)
        setup_test(55, 0, 0, 0, 0, 0);
        instr_mem[55] = 16'hE700; // BNN instruction
        instr_mem[56] = 16'h0000; // NOP
        run_instruction();
        check_branch("bnn_condition_true", 1);
        
        // Test 25: bnn_condition_false (N=1, no branch)
        setup_test(57, 0, 0, 1, 0, 0);
        instr_mem[57] = 16'hE700; // BNN instruction
        instr_mem[58] = 16'h0000; // NOP
        run_instruction();
        check_branch("bnn_condition_false", 0);
        
        // All tests passed
        $display("PASS: [REQ_BRANCH_SKIP]");
        $finish;
    end
    
endmodule
