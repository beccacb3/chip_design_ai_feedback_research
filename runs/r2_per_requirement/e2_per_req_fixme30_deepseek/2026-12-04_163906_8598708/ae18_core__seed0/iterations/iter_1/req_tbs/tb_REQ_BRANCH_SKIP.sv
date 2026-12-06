`timescale 1ns/1ps

module tb_REQ_BRANCH_SKIP;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Testbench signals
    logic [15:0] instr_mem [0:4095];
    logic [7:0] data_mem [0:4095];
    logic [15:0] pc_val;
    logic [15:0] expected_pc;
    logic [15:0] current_instr;
    logic [15:0] next_instr;
    logic [7:0] status_val;
    logic [15:0] wreg_val;
    integer test_count;
    integer timeout_count;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
    
    // Instruction memory model with proper Wishbone timing
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            #1;
            iwb_dat_i = instr_mem[iwb_adr_o[11:0]];
            iwb_ack_i = 1;
        end else begin
            iwb_ack_i = 0;
        end
    end
    
    // Data memory model with proper Wishbone timing
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            #1;
            if (dwb_we_o) begin
                data_mem[dwb_adr_o[11:0]] = dwb_dat_o;
            end else begin
                dwb_dat_i = data_mem[dwb_adr_o[11:0]];
            end
            dwb_ack_i = 1;
        end else begin
            dwb_ack_i = 0;
        end
    end
    
    // Timeout watchdog
    initial begin
        timeout_count = 0;
        forever begin
            #100;
            timeout_count++;
            if (timeout_count > 1000) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Simulation timeout");
            end
        end
    end
    
    // Helper task to load instruction
    task load_instr(input [15:0] addr, input [15:0] instr);
        instr_mem[addr[11:0]] = instr;
    endtask
    
    // Helper task to load data
    task load_data(input [15:0] addr, input [7:0] data);
        data_mem[addr[11:0]] = data;
    endtask
    
    // Helper task to reset DUT
    task reset_dut;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        @(posedge clk_i);
        #1;
        rst_i = 0;
        @(posedge clk_i);
        #1;
        pc_val = 0;
        expected_pc = 0;
    endtask
    
    // Helper task to wait for instruction fetch
    task wait_for_fetch;
        integer wait_count;
        wait_count = 0;
        while (!(iwb_stb_o && !iwb_we_o)) begin
            @(posedge clk_i);
            #1;
            wait_count++;
            if (wait_count > 100) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] Timeout waiting for fetch");
            end
        end
        @(posedge clk_i);
        #1;
    endtask
    
    // Helper task to execute one instruction
    task execute_instruction;
        wait_for_fetch;
        current_instr = iwb_dat_i;
        @(posedge clk_i);
        #1;
    endtask
    
    // Helper task to set status flags through legal ALU operations
    task set_status(input logic c, input logic z, input logic n, input logic ov);
        // Use MOVLW to load WREG, then use ADDWF to set flags
        // First, load WREG with 0x00
        load_instr(pc_val, 16'h3000); // MOVLW 0x00
        load_instr(pc_val+1, 16'h0000); // NOP
        execute_instruction;
        pc_val = pc_val + 1;
        
        // Use ADDWF with WREG to set flags based on WREG value
        // For Z=1: WREG=0, add 0
        // For Z=0: WREG=1, add 0
        // For C=1: WREG=0xFF, add 1
        // For N=1: WREG=0x80, add 0
        // For OV=1: WREG=0x7F, add 1
        if (z) begin
            load_instr(pc_val, 16'h3000); // MOVLW 0x00
        end else if (n) begin
            load_instr(pc_val, 16'h3080); // MOVLW 0x80
        end else if (c) begin
            load_instr(pc_val, 16'h30FF); // MOVLW 0xFF
        end else if (ov) begin
            load_instr(pc_val, 16'h307F); // MOVLW 0x7F
        end else begin
            load_instr(pc_val, 16'h3001); // MOVLW 0x01
        end
        load_instr(pc_val+1, 16'h0000); // NOP
        execute_instruction;
        pc_val = pc_val + 1;
        
        // Execute ADDWF to set flags
        load_instr(pc_val, 16'h2700); // ADDWF 0x00, W (add WREG to file 0)
        load_instr(pc_val+1, 16'h0000); // NOP
        execute_instruction;
        pc_val = pc_val + 1;
        
        // Store expected status
        status_val = {4'b0000, n, ov, z, c};
    endtask
    
    // Helper task to check skip behavior
    task check_skip(input string test_name, input logic expected_skip);
        logic [15:0] observed_pc;
        integer wait_count;
        
        // Wait for next fetch
        wait_count = 0;
        while (!(iwb_stb_o && !iwb_we_o)) begin
            @(posedge clk_i);
            #1;
            wait_count++;
            if (wait_count > 100) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - Timeout waiting for fetch", test_name);
            end
        end
        observed_pc = iwb_adr_o;
        
        // Calculate expected PC
        expected_pc = pc_val + (expected_skip ? 2 : 1);
        
        if (observed_pc != expected_pc) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - PC mismatch. Expected %h, got %h", 
                   test_name, expected_pc, observed_pc);
        end
        pc_val = expected_pc;
        @(posedge clk_i);
        #1;
    endtask
    
    // Helper task to check branch behavior
    task check_branch(input string test_name, input logic expected_taken, input [15:0] target);
        logic [15:0] observed_pc;
        integer wait_count;
        
        // Wait for next fetch
        wait_count = 0;
        while (!(iwb_stb_o && !iwb_we_o)) begin
            @(posedge clk_i);
            #1;
            wait_count++;
            if (wait_count > 100) begin
                $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - Timeout waiting for fetch", test_name);
            end
        end
        observed_pc = iwb_adr_o;
        
        // Calculate expected PC
        expected_pc = expected_taken ? target : pc_val + 1;
        
        if (observed_pc != expected_pc) begin
            $fatal(1, "FAIL: [REQ_BRANCH_SKIP] %s - PC mismatch. Expected %h, got %h", 
                   test_name, expected_pc, observed_pc);
        end
        pc_val = expected_pc;
        @(posedge clk_i);
        #1;
    endtask
    
    // Test scenarios
    initial begin
        test_count = 0;
        pc_val = 0;
        expected_pc = 0;
        wreg_val = 0;
        status_val = 0;
        
        // Initialize memory
        for (int i = 0; i < 4096; i++) begin
            instr_mem[i] = 16'h0000;
            data_mem[i] = 8'h00;
        end
        
        reset_dut;
        
        // Test 1: skip_if_zero (Z=1)
        begin
            set_status(0, 1, 0, 0);
            load_instr(pc_val, 16'h3C00); // SKPZ instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(pc_val+2, 16'h0000); // NOP
            execute_instruction;
            check_skip("skip_if_zero_Z1", 1);
            test_count++;
        end
        
        // Test 2: skip_if_zero (Z=0)
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'h3C00); // SKPZ instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_skip("skip_if_zero_Z0", 0);
            test_count++;
        end
        
        // Test 3: skip_if_not_zero (Z=0)
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'h3C01); // SKPNZ instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(pc_val+2, 16'h0000); // NOP
            execute_instruction;
            check_skip("skip_if_not_zero_Z0", 1);
            test_count++;
        end
        
        // Test 4: skip_if_not_zero (Z=1)
        begin
            set_status(0, 1, 0, 0);
            load_instr(pc_val, 16'h3C01); // SKPNZ instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_skip("skip_if_not_zero_Z1", 0);
            test_count++;
        end
        
        // Test 5: skip_if_not_carry (C=0)
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'h3C02); // SKPNC instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(pc_val+2, 16'h0000); // NOP
            execute_instruction;
            check_skip("skip_if_not_carry_C0", 1);
            test_count++;
        end
        
        // Test 6: skip_if_not_carry (C=1)
        begin
            set_status(1, 0, 0, 0);
            load_instr(pc_val, 16'h3C02); // SKPNC instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_skip("skip_if_not_carry_C1", 0);
            test_count++;
        end
        
        // Test 7: skip_unconditional
        begin
            load_instr(pc_val, 16'h3C03); // SKP instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(pc_val+2, 16'h0000); // NOP
            execute_instruction;
            check_skip("skip_unconditional", 1);
            test_count++;
        end
        
        // Test 8: skip_if_bcc (BZ taken)
        begin
            set_status(0, 1, 0, 0);
            load_instr(pc_val, 16'h3C04); // SKPBZ instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(pc_val+2, 16'h0000); // NOP
            execute_instruction;
            check_skip("skip_if_bcc_BZ_taken", 1);
            test_count++;
        end
        
        // Test 9: skip_if_bcc (BZ not taken)
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'h3C04); // SKPBZ instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_skip("skip_if_bcc_BZ_not_taken", 0);
            test_count++;
        end
        
        // Test 10: bz_condition_true
        begin
            set_status(0, 1, 0, 0);
            load_instr(pc_val, 16'hE000); // BZ instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(16'h0010, 16'h0000); // Target
            execute_instruction;
            check_branch("bz_condition_true", 1, 16'h0010);
            test_count++;
        end
        
        // Test 11: bz_condition_false
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'hE000); // BZ instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_branch("bz_condition_false", 0, 0);
            test_count++;
        end
        
        // Test 12: bnz_condition_true
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'hE001); // BNZ instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(16'h0020, 16'h0000); // Target
            execute_instruction;
            check_branch("bnz_condition_true", 1, 16'h0020);
            test_count++;
        end
        
        // Test 13: bnz_condition_false
        begin
            set_status(0, 1, 0, 0);
            load_instr(pc_val, 16'hE001); // BNZ instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_branch("bnz_condition_false", 0, 0);
            test_count++;
        end
        
        // Test 14: bc_condition_true
        begin
            set_status(1, 0, 0, 0);
            load_instr(pc_val, 16'hE002); // BC instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(16'h0030, 16'h0000); // Target
            execute_instruction;
            check_branch("bc_condition_true", 1, 16'h0030);
            test_count++;
        end
        
        // Test 15: bc_condition_false
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'hE002); // BC instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_branch("bc_condition_false", 0, 0);
            test_count++;
        end
        
        // Test 16: bnc_condition_true
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'hE003); // BNC instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(16'h0040, 16'h0000); // Target
            execute_instruction;
            check_branch("bnc_condition_true", 1, 16'h0040);
            test_count++;
        end
        
        // Test 17: bnc_condition_false
        begin
            set_status(1, 0, 0, 0);
            load_instr(pc_val, 16'hE003); // BNC instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_branch("bnc_condition_false", 0, 0);
            test_count++;
        end
        
        // Test 18: bov_condition_true
        begin
            set_status(0, 0, 0, 1);
            load_instr(pc_val, 16'hE004); // BOV instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(16'h0050, 16'h0000); // Target
            execute_instruction;
            check_branch("bov_condition_true", 1, 16'h0050);
            test_count++;
        end
        
        // Test 19: bov_condition_false
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'hE004); // BOV instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_branch("bov_condition_false", 0, 0);
            test_count++;
        end
        
        // Test 20: bnov_condition_true
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'hE005); // BNOV instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(16'h0060, 16'h0000); // Target
            execute_instruction;
            check_branch("bnov_condition_true", 1, 16'h0060);
            test_count++;
        end
        
        // Test 21: bnov_condition_false
        begin
            set_status(0, 0, 0, 1);
            load_instr(pc_val, 16'hE005); // BNOV instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_branch("bnov_condition_false", 0, 0);
            test_count++;
        end
        
        // Test 22: bn_condition_true
        begin
            set_status(0, 0, 1, 0);
            load_instr(pc_val, 16'hE006); // BN instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(16'h0070, 16'h0000); // Target
            execute_instruction;
            check_branch("bn_condition_true", 1, 16'h0070);
            test_count++;
        end
        
        // Test 23: bn_condition_false
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'hE006); // BN instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_branch("bn_condition_false", 0, 0);
            test_count++;
        end
        
        // Test 24: bnn_condition_true
        begin
            set_status(0, 0, 0, 0);
            load_instr(pc_val, 16'hE007); // BNN instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            load_instr(16'h0080, 16'h0000); // Target
            execute_instruction;
            check_branch("bnn_condition_true", 1, 16'h0080);
            test_count++;
        end
        
        // Test 25: bnn_condition_false
        begin
            set_status(0, 0, 1, 0);
            load_instr(pc_val, 16'hE007); // BNN instruction
            load_instr(pc_val+1, 16'h0000); // NOP
            execute_instruction;
            check_branch("bnn_condition_false", 0, 0);
            test_count++;
        end
        
        $display("PASS: [REQ_BRANCH_SKIP]");
        $finish;
    end
    
endmodule
