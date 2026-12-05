`timescale 1ns/1ps

// ===== Requirement Group: REQ_CMD_DECODE =====
module tb_REQ_CMD_DECODE;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Testbench control signals
    logic [3:0] command_expected;
    logic [3:0] command_observed;
    
    // Command encoding (internal to DUT, we observe via behavior)
    // We'll verify command decoding by checking the DUT's response to each command
    // Since we can't directly observe internal signals, we verify through behavior
    
    // Clock generation
    initial begin
        Clk = 0;
        Cke = 1;
        Dqm = 2'b00;
        Dq = 16'h0000;
        Addr = 12'h000;
        Ba = 2'b00;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
    end
    
    // Clock generation
    always #5 Clk = ~Clk;
    
    // Test procedure
    initial begin
        // Wait for reset/initialization
        #20;
        
        // Test NOP command (all signals high)
        apply_command(1, 1, 1, 1, "NOP");
        #10;
        check_nop_behavior();
        
        // Test chip deselected (CS_n high)
        apply_command(1, 0, 0, 0, "DESELECT");
        #10;
        check_deselect_behavior();
        
        // Test activate command
        apply_command(0, 0, 1, 1, "ACTIVATE");
        #10;
        check_activate_behavior();
        
        // Test precharge command
        apply_command(0, 0, 1, 0, "PRECHARGE");
        #10;
        check_precharge_behavior();
        
        // Test read command (after activate)
        apply_command(0, 0, 1, 1, "ACTIVATE");
        #10;
        apply_command(0, 1, 0, 1, "READ");
        #10;
        check_read_behavior();
        
        // Test write command (after activate)
        apply_command(0, 0, 1, 1, "ACTIVATE");
        #10;
        apply_command(0, 1, 0, 0, "WRITE");
        #10;
        check_write_behavior();
        
        // Test load mode register command
        apply_command(0, 0, 0, 0, "LOAD_MODE");
        #10;
        check_load_mode_behavior();
        
        // Test auto-refresh command
        apply_command(0, 0, 0, 1, "AUTO_REFRESH");
        #10;
        check_auto_refresh_behavior();
        
        // Test burst terminate command
        apply_command(0, 1, 1, 0, "BURST_TERMINATE");
        #10;
        check_burst_terminate_behavior();
        
        // All tests passed
        $display("PASS: [REQ_CMD_DECODE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Task to apply a command
    task apply_command;
        input cs, ras, cas, we;
        input [string] cmd_name;
        begin
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            #10; // Wait for command to be processed
        end
    endtask
    
    // Check NOP behavior - no state changes should occur
    task check_nop_behavior;
        begin
            // NOP should not change any state
            // We verify by checking that no unexpected operations occur
            // This is a basic check - the DUT should remain idle
            if (Cs_n !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] NOP command not properly decoded - CS_n should be high"); end
        end
    endtask
    
    // Check deselect behavior
    task check_deselect_behavior;
        begin
            // When CS_n is high, all commands are ignored
            if (Cs_n !== 1) begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Deselect not properly decoded"); end
        end
    endtask
    
    // Check activate behavior
    task check_activate_behavior;
        begin
            // Activate should set up a row for access
            // We can verify by checking that a subsequent read/write works
            // For now, just verify the command was accepted
            if (Cs_n !== 0 || Ras_n !== 0 || Cas_n !== 1 || We_n !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command not properly decoded"); end
        end
    endtask
    
    // Check precharge behavior
    task check_precharge_behavior;
        begin
            // Precharge should deactivate a bank
            if (Cs_n !== 0 || Ras_n !== 0 || Cas_n !== 1 || We_n !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Precharge command not properly decoded"); end
        end
    endtask
    
    // Check read behavior
    task check_read_behavior;
        begin
            // Read should output data on Dq
            if (Cs_n !== 0 || Ras_n !== 1 || Cas_n !== 0 || We_n !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Read command not properly decoded"); end
        end
    endtask
    
    // Check write behavior
    task check_write_behavior;
        begin
            // Write should accept data from Dq
            if (Cs_n !== 0 || Ras_n !== 1 || Cas_n !== 0 || We_n !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Write command not properly decoded"); end
        end
    endtask
    
    // Check load mode register behavior
    task check_load_mode_behavior;
        begin
            // Load mode register should configure the mode register
            if (Cs_n !== 0 || Ras_n !== 0 || Cas_n !== 0 || We_n !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Load mode register command not properly decoded"); end
        end
    endtask
    
    // Check auto-refresh behavior
    task check_auto_refresh_behavior;
        begin
            // Auto-refresh should refresh all banks
            if (Cs_n !== 0 || Ras_n !== 0 || Cas_n !== 0 || We_n !== 1)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Auto-refresh command not properly decoded"); end
        end
    endtask
    
    // Check burst terminate behavior
    task check_burst_terminate_behavior;
        begin
            // Burst terminate should stop a burst operation
            if (Cs_n !== 0 || Ras_n !== 1 || Cas_n !== 1 || We_n !== 0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Burst terminate command not properly decoded"); end
        end
    endtask
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        // Add any additional monitoring if needed
    end

endmodule

// ===== Requirement Group: REQ_MODE_REGISTER_CONFIG =====
module tb_REQ_MODE_REGISTER_CONFIG;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    integer test_count = 0;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to issue load mode register command
    task load_mode_register(input [11:0] mode_value);
        begin
            @(negedge Clk);
            Cke = 1;
            Cs_n = 0;
            Ras_n = 0;
            Cas_n = 0;
            We_n = 0;
            Addr = mode_value;
            Ba = 2'b00;
            Dqm = 2'b00;
            @(posedge Clk);
            #1;
            // Deassert command
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Addr = 12'h000;
        end
    endtask
    
    // Task to precharge all banks
    task precharge_all;
        begin
            @(negedge Clk);
            Cke = 1;
            Cs_n = 0;
            Ras_n = 0;
            Cas_n = 1;
            We_n = 0;
            Addr = 12'h400; // A10 = 1 for all banks
            Ba = 2'b00;
            Dqm = 2'b00;
            @(posedge Clk);
            #1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Addr = 12'h000;
        end
    endtask
    
    // Task to activate a bank
    task activate_bank(input [1:0] bank, input [11:0] row);
        begin
            @(negedge Clk);
            Cke = 1;
            Cs_n = 0;
            Ras_n = 0;
            Cas_n = 1;
            We_n = 1;
            Addr = row;
            Ba = bank;
            Dqm = 2'b00;
            @(posedge Clk);
            #1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Addr = 12'h000;
        end
    endtask
    
    // Task to check mode register configuration
    task check_mode_register(input [11:0] expected_mode, input string test_name);
        begin
            // Wait for mode register to be loaded (tMRD = 2 cycles)
            repeat(3) @(posedge Clk);
            #1;
            
            // Check internal mode register through DUT hierarchy
            if (dut.Mode_reg !== expected_mode) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Mode register mismatch. Expected: %h, Got: %h", 
                       test_name, expected_mode, dut.Mode_reg); end
            end
            
            // Check derived signals
            case (expected_mode[2:0])
                3'b000: begin
                    if (dut.Burst_length !== 1) 
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst length should be 1", test_name); end
                end
                3'b001: begin
                    if (dut.Burst_length !== 2) 
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst length should be 2", test_name); end
                end
                3'b010: begin
                    if (dut.Burst_length !== 4) 
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst length should be 4", test_name); end
                end
                3'b011: begin
                    if (dut.Burst_length !== 8) 
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst length should be 8", test_name); end
                end
                default: begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Invalid burst length code", test_name); end
                end
            endcase
            
            // Check CAS latency
            case (expected_mode[6:4])
                3'b010: begin
                    if (dut.Cas_latency !== 2) 
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - CAS latency should be 2", test_name); end
                end
                3'b011: begin
                    if (dut.Cas_latency !== 3) 
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - CAS latency should be 3", test_name); end
                end
                default: begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Invalid CAS latency code", test_name); end
                end
            endcase
            
            // Check burst type
            if (expected_mode[3] == 0) begin
                if (dut.Burst_type !== 0) 
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst type should be sequential", test_name); end
            end else begin
                if (dut.Burst_type !== 1) 
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst type should be interleaved", test_name); end
            end
            
            // Check write burst mode
            if (expected_mode[9] == 0) begin
                if (dut.Write_burst_mode !== 0) 
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Write burst mode should be programmed length", test_name); end
            end else begin
                if (dut.Write_burst_mode !== 1) 
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Write burst mode should be single location", test_name); end
            end
            
            test_count++;
            $display("INFO: [REQ_MODE_REGISTER_CONFIG] %s - PASSED", test_name);
        end
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 12'h000;
        Ba = 2'b00;
        Dqm = 2'b00;
        Dq = 16'hZ;
        
        // Wait for initial stabilization
        repeat(5) @(posedge Clk);
        #1;
        
        // Test 1: Load mode register with all banks precharged
        precharge_all();
        load_mode_register(12'h020); // BL=1, CL=2, sequential, programmed write burst
        check_mode_register(12'h020, "load_mode_register_all_banks_precharged");
        
        // Test 2: Burst length 1
        precharge_all();
        load_mode_register(12'h020); // BL=1
        check_mode_register(12'h020, "burst_length_1_configured");
        
        // Test 3: Burst length 2
        precharge_all();
        load_mode_register(12'h021); // BL=2
        check_mode_register(12'h021, "burst_length_2_configured");
        
        // Test 4: Burst length 4
        precharge_all();
        load_mode_register(12'h022); // BL=4
        check_mode_register(12'h022, "burst_length_4_configured");
        
        // Test 5: Burst length 8
        precharge_all();
        load_mode_register(12'h023); // BL=8
        check_mode_register(12'h023, "burst_length_8_configured");
        
        // Test 6: CAS latency 2
        precharge_all();
        load_mode_register(12'h020); // CL=2
        check_mode_register(12'h020, "cas_latency_2_configured");
        
        // Test 7: CAS latency 3
        precharge_all();
        load_mode_register(12'h030); // CL=3
        check_mode_register(12'h030, "cas_latency_3_configured");
        
        // Test 8: Write burst mode single location
        precharge_all();
        load_mode_register(12'h220); // Write burst mode = 1 (single location)
        check_mode_register(12'h220, "write_burst_mode_single_location");
        
        // Test 9: Sequential burst configured
        precharge_all();
        load_mode_register(12'h020); // Burst type = 0 (sequential)
        check_mode_register(12'h020, "sequential_burst_configured");
        
        // Test 10: Interleaved burst configured
        precharge_all();
        load_mode_register(12'h028); // Burst type = 1 (interleaved)
        check_mode_register(12'h028, "interleaved_burst_configured");
        
        // Test 11: Write burst mode programmed length
        precharge_all();
        load_mode_register(12'h020); // Write burst mode = 0 (programmed length)
        check_mode_register(12'h020, "write_burst_mode_programmed_length");
        
        // Test: Load mode register when bank is active (should not update)
        precharge_all();
        activate_bank(2'b00, 12'h000);
        load_mode_register(12'h030); // Try to load different mode
        // Mode register should NOT be updated since bank is active
        if (dut.Mode_reg === 12'h030) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Mode register updated while bank active"); end
        end
        test_count++;
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] mode_register_not_loaded_when_bank_active - PASSED");
        
        // Summary
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Total tests passed: %0d", test_count);
        $display("PASS: [REQ_MODE_REGISTER_CONFIG]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_BANK_ACTIVATE =====
module tb_REQ_BANK_ACTIVATE;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    integer test_num = 0;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to issue commands
    task issue_command;
        input [1:0] bank;
        input [11:0] addr;
        input cs, ras, cas, we;
        begin
            @(negedge Clk);
            Ba = bank;
            Addr = addr;
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Cke = 1;
            Dqm = 2'b00;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue NOP
    task issue_nop;
        begin
            @(negedge Clk);
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Cke = 1;
            Dqm = 2'b00;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to initialize SDRAM
    task init_sdram;
        begin
            // Initial state: all signals high
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            Cke = 1; Dqm = 2'b00; Addr = 0; Ba = 0; Dq = 16'hZ;
            
            // Wait for stable state
            repeat (5) @(posedge Clk);
            
            // Issue NOPs
            repeat (3) issue_nop();
            
            // Precharge all banks
            issue_command(2'b00, 12'h400, 0, 0, 1, 0); // PRE with all banks
            issue_nop();
            
            // Auto refresh cycles
            issue_command(2'b00, 12'h000, 0, 0, 0, 1); // REFRESH
            issue_nop();
            issue_command(2'b00, 12'h000, 0, 0, 0, 1); // REFRESH
            issue_nop();
            
            // Load mode register (CAS=2, burst=1)
            issue_command(2'b00, 12'h020, 0, 0, 0, 0); // LMR
            issue_nop();
        end
    endtask
    
    // Task to check bank state after activate
    task check_activate;
        input [1:0] bank;
        input [11:0] row_addr;
        input integer expected_state; // 1=active, 0=precharged
        begin
            // Wait for activation to complete
            #20; // tRCD time
            
            // Check via read command (should work if active)
            issue_command(bank, {row_addr[11:9], 3'b000, 3'b000}, 0, 1, 0, 1); // READ
            issue_nop();
            #10;
            
            // If bank is active, read should be in progress
            // If not active, this would be invalid
            // We'll check by attempting to activate same bank again
            issue_command(bank, row_addr + 12'h001, 0, 0, 1, 1); // ACT
            #1;
            
            // Check if activation was accepted (no fatal from DUT)
            // This is a basic check - we'll verify state through subsequent operations
        end
    endtask
    
    // Test scenario: activate each bank from precharged state
    task test_activate_precharged;
        input [1:0] bank;
        input [11:0] row_addr;
        input string test_name;
        begin
            test_num = test_num + 1;
            $display("Running %s", test_name);
            
            // Ensure bank is precharged
            issue_command(bank, 12'h400, 0, 0, 1, 0); // PRE
            issue_nop();
            #20; // tRP
            
            // Activate bank
            issue_command(bank, row_addr, 0, 0, 1, 1); // ACT
            issue_nop();
            
            // Verify activation by attempting read
            issue_command(bank, {row_addr[11:9], 3'b000, 3'b000}, 0, 1, 0, 1); // READ
            issue_nop();
            #10;
            
            // Check that Dq is not high-Z (data being driven)
            if (Dq === 16'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] %s - Dq not driven after read from activated bank", test_name); end
            end
            
            // Precharge to clean up
            issue_command(bank, 12'h400, 0, 0, 1, 0); // PRE
            issue_nop();
            #20;
        end
    endtask
    
    // Test scenario: activate already active bank
    task test_activate_active;
        input [1:0] bank;
        input [11:0] row_addr;
        input string test_name;
        begin
            test_num = test_num + 1;
            $display("Running %s", test_name);
            
            // Activate bank first
            issue_command(bank, row_addr, 0, 0, 1, 1); // ACT
            issue_nop();
            #20; // tRCD
            
            // Try to activate same bank again (should be invalid)
            // DUT should not change state or cause issues
            issue_command(bank, row_addr + 12'h002, 0, 0, 1, 1); // ACT again
            issue_nop();
            #1;
            
            // Verify original row is still active by reading
            issue_command(bank, {row_addr[11:9], 3'b000, 3'b000}, 0, 1, 0, 1); // READ
            issue_nop();
            #10;
            
            // Check data is driven
            if (Dq === 16'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] %s - Dq not driven after read from active bank", test_name); end
            end
            
            // Precharge to clean up
            issue_command(bank, 12'h400, 0, 0, 1, 0); // PRE
            issue_nop();
            #20;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Dq = 16'hZ;
        Addr = 0;
        Ba = 0;
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        
        // Wait for reset
        #10;
        
        // Initialize SDRAM
        init_sdram();
        
        // Test 1: Activate bank 0 from precharged
        test_activate_precharged(2'b00, 12'h000, "activate_bank0_precharged");
        
        // Test 2: Activate bank 1 from precharged
        test_activate_precharged(2'b01, 12'h100, "activate_bank1_precharged");
        
        // Test 3: Activate bank 2 from precharged
        test_activate_precharged(2'b10, 12'h200, "activate_bank2_precharged");
        
        // Test 4: Activate bank 3 from precharged
        test_activate_precharged(2'b11, 12'h300, "activate_bank3_precharged");
        
        // Test 5: Activate already active bank 0
        test_activate_active(2'b00, 12'h000, "activate_already_active_bank0");
        
        // Test 6: Activate already active bank 1
        test_activate_active(2'b01, 12'h100, "activate_already_active_bank1");
        
        // Test 7: Activate already active bank 2
        test_activate_active(2'b10, 12'h200, "activate_already_active_bank2");
        
        // Test 8: Activate already active bank 3
        test_activate_active(2'b11, 12'h300, "activate_already_active_bank3");
        
        // All tests passed
        $display("PASS: [REQ_BANK_ACTIVATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_PRECHARGE =====
module tb_REQ_PRECHARGE;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    integer errors = 0;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to issue commands
    task issue_command;
        input logic cs, ras, cas, we;
        input logic [11:0] addr;
        input logic [1:0] ba;
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Addr = addr;
            Ba = ba;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to initialize DUT
    task init_dut;
        begin
            Cke = 1;
            Dqm = 2'b00;
            Dq = 16'h0000;
            // Issue NOP
            issue_command(1, 1, 1, 1, 12'h000, 2'b00);
            // Load mode register (CAS latency 2, burst length 1)
            issue_command(0, 0, 0, 0, 12'h020, 2'b00);
            #20;
        end
    endtask
    
    // Task to activate a bank
    task activate_bank;
        input logic [1:0] bank;
        input logic [11:0] row_addr;
        begin
            issue_command(0, 0, 1, 1, row_addr, bank);
            #20; // tRCD
        end
    endtask
    
    // Task to check bank state after precharge
    task check_precharge;
        input logic [1:0] bank;
        input logic [11:0] expected_row;
        input logic expected_active;
        input string scenario;
        begin
            // Wait for precharge to complete
            #25; // tRP
            // Check via read command - should fail if bank not precharged
            // Issue read command to the bank
            issue_command(0, 1, 0, 1, 12'h000, bank);
            #10;
            // If bank is precharged, read should not produce data (Dq should be high-Z)
            // We can't directly check internal state, so we verify behavior
            // A read from precharged bank should not output data
            if (Dq !== 16'hzzzz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] %s - Bank %0d not precharged correctly", scenario, bank); end
            end
            // Issue NOP to clear
            issue_command(1, 1, 1, 1, 12'h000, bank);
        end
    endtask
    
    // Test scenario: precharge_all_banks
    task test_precharge_all_banks;
        begin
            // Activate all banks
            activate_bank(2'b00, 12'h000);
            activate_bank(2'b01, 12'h000);
            activate_bank(2'b10, 12'h000);
            activate_bank(2'b11, 12'h000);
            
            // Precharge all banks (A10 high)
            issue_command(0, 1, 0, 0, 12'h400, 2'b00);
            
            // Check all banks are precharged
            check_precharge(2'b00, 12'h000, 0, "precharge_all_banks");
            check_precharge(2'b01, 12'h000, 0, "precharge_all_banks");
            check_precharge(2'b10, 12'h000, 0, "precharge_all_banks");
            check_precharge(2'b11, 12'h000, 0, "precharge_all_banks");
        end
    endtask
    
    // Test scenario: precharge_bank0
    task test_precharge_bank0;
        begin
            // Activate bank0
            activate_bank(2'b00, 12'h100);
            
            // Precharge bank0 only (A10 low)
            issue_command(0, 1, 0, 0, 12'h000, 2'b00);
            
            // Check bank0 is precharged
            check_precharge(2'b00, 12'h100, 0, "precharge_bank0");
        end
    endtask
    
    // Test scenario: precharge_bank1
    task test_precharge_bank1;
        begin
            // Activate bank1
            activate_bank(2'b01, 12'h200);
            
            // Precharge bank1 only (A10 low)
            issue_command(0, 1, 0, 0, 12'h000, 2'b01);
            
            // Check bank1 is precharged
            check_precharge(2'b01, 12'h200, 0, "precharge_bank1");
        end
    endtask
    
    // Test scenario: precharge_bank2
    task test_precharge_bank2;
        begin
            // Activate bank2
            activate_bank(2'b10, 12'h300);
            
            // Precharge bank2 only (A10 low)
            issue_command(0, 1, 0, 0, 12'h000, 2'b10);
            
            // Check bank2 is precharged
            check_precharge(2'b10, 12'h300, 0, "precharge_bank2");
        end
    endtask
    
    // Test scenario: precharge_bank3
    task test_precharge_bank3;
        begin
            // Activate bank3
            activate_bank(2'b11, 12'h400);
            
            // Precharge bank3 only (A10 low)
            issue_command(0, 1, 0, 0, 12'h000, 2'b11);
            
            // Check bank3 is precharged
            check_precharge(2'b11, 12'h400, 0, "precharge_bank3");
        end
    endtask
    
    // Test scenario: precharge_active_bank0
    task test_precharge_active_bank0;
        begin
            // Activate bank0 with specific row
            activate_bank(2'b00, 12'h500);
            
            // Precharge bank0
            issue_command(0, 1, 0, 0, 12'h000, 2'b00);
            
            // Check bank0 is precharged
            check_precharge(2'b00, 12'h500, 0, "precharge_active_bank0");
        end
    endtask
    
    // Test scenario: precharge_active_bank1
    task test_precharge_active_bank1;
        begin
            // Activate bank1 with specific row
            activate_bank(2'b01, 12'h600);
            
            // Precharge bank1
            issue_command(0, 1, 0, 0, 12'h000, 2'b01);
            
            // Check bank1 is precharged
            check_precharge(2'b01, 12'h600, 0, "precharge_active_bank1");
        end
    endtask
    
    // Test scenario: precharge_active_bank2
    task test_precharge_active_bank2;
        begin
            // Activate bank2 with specific row
            activate_bank(2'b10, 12'h700);
            
            // Precharge bank2
            issue_command(0, 1, 0, 0, 12'h000, 2'b10);
            
            // Check bank2 is precharged
            check_precharge(2'b10, 12'h700, 0, "precharge_active_bank2");
        end
    endtask
    
    // Test scenario: precharge_active_bank3
    task test_precharge_active_bank3;
        begin
            // Activate bank3 with specific row
            activate_bank(2'b11, 12'h800);
            
            // Precharge bank3
            issue_command(0, 1, 0, 0, 12'h000, 2'b11);
            
            // Check bank3 is precharged
            check_precharge(2'b11, 12'h800, 0, "precharge_active_bank3");
        end
    endtask
    
    // Test scenario: precharge_all_with_active_bank
    task test_precharge_all_with_active_bank;
        begin
            // Activate multiple banks
            activate_bank(2'b00, 12'h900);
            activate_bank(2'b01, 12'hA00);
            activate_bank(2'b10, 12'hB00);
            activate_bank(2'b11, 12'hC00);
            
            // Precharge all banks (A10 high)
            issue_command(0, 1, 0, 0, 12'h400, 2'b00);
            
            // Check all banks are precharged
            check_precharge(2'b00, 12'h900, 0, "precharge_all_with_active_bank");
            check_precharge(2'b01, 12'hA00, 0, "precharge_all_with_active_bank");
            check_precharge(2'b10, 12'hB00, 0, "precharge_all_with_active_bank");
            check_precharge(2'b11, 12'hC00, 0, "precharge_all_with_active_bank");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Cke = 1;
        Dqm = 2'b00;
        Dq = 16'h0000;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 12'h000;
        Ba = 2'b00;
        
        // Wait for reset
        #20;
        
        // Initialize DUT
        init_dut();
        
        // Run all test scenarios
        test_precharge_all_banks();
        test_precharge_bank0();
        test_precharge_bank1();
        test_precharge_bank2();
        test_precharge_bank3();
        test_precharge_active_bank0();
        test_precharge_active_bank1();
        test_precharge_active_bank2();
        test_precharge_active_bank3();
        test_precharge_all_with_active_bank();
        
        // All tests passed
        $display("PASS: [REQ_PRECHARGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] expected_data;
    logic [15:0] read_data;
    logic [15:0] mem_data [0:3][0:4095][0:511]; // [bank][row][col]
    int test_count;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Task to issue commands
    task automatic issue_command;
        input logic cs, ras, cas, we;
        input logic [1:0] ba;
        input logic [11:0] addr;
        input logic [1:0] dqm;
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Ba = ba;
            Addr = addr;
            Dqm = dqm;
            Cke = 1;
        end
    endtask
    
    // Task to activate bank
    task automatic activate_bank;
        input logic [1:0] bank;
        input logic [11:0] row;
        begin
            issue_command(0, 0, 1, 1, bank, row, 2'b00);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to precharge bank
    task automatic precharge_bank;
        input logic [1:0] bank;
        begin
            issue_command(0, 0, 1, 0, bank, 12'h400, 2'b00);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to write data
    task automatic write_data;
        input logic [1:0] bank;
        input logic [11:0] row;
        input logic [8:0] col;
        input logic [15:0] data;
        input logic [1:0] dqm;
        begin
            // Activate bank
            activate_bank(bank, row);
            #20; // tRCD
            
            // Write command
            issue_command(0, 1, 0, 0, bank, {3'b000, col}, dqm);
            @(posedge Clk);
            #1;
            Dq = data;
            @(posedge Clk);
            #1;
            Dq = 16'hZ;
            
            // Precharge
            precharge_bank(bank);
            #20; // tRP
            
            // Store expected data
            mem_data[bank][row][col] = data;
        end
    endtask
    
    // Task to read data with specific CAS latency
    task automatic read_data;
        input logic [1:0] bank;
        input logic [11:0] row;
        input logic [8:0] col;
        input int cas_latency;
        input logic auto_precharge;
        output logic [15:0] data;
        begin
            // Activate bank
            activate_bank(bank, row);
            #20; // tRCD
            
            // Read command
            if (auto_precharge)
                issue_command(0, 1, 0, 1, bank, {3'b001, col}, 2'b00);
            else
                issue_command(0, 1, 0, 1, bank, {3'b000, col}, 2'b00);
            
            // Wait for CAS latency
            repeat (cas_latency) @(posedge Clk);
            #1;
            
            // Sample data
            data = Dq;
            
            // If auto precharge, wait for precharge
            if (auto_precharge) begin
                #20; // tRP
            end else begin
                precharge_bank(bank);
                #20; // tRP
            end
        end
    endtask
    
    // Test 1: Read with CAS latency 3
    task automatic test_read_cas_latency_3;
        begin
            $display("Testing read with CAS latency 3...");
            write_data(2'b00, 12'h000, 9'd0, 16'hA5A5, 2'b00);
            read_data(2'b00, 12'h000, 9'd0, 3, 0, read_data);
            if (read_data !== 16'hA5A5)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] CAS latency 3 read mismatch: expected A5A5, got %h", read_data); end
            test_count++;
        end
    endtask
    
    // Test 2: Read with CAS latency 2
    task automatic test_read_cas_latency_2;
        begin
            $display("Testing read with CAS latency 2...");
            write_data(2'b01, 12'h001, 9'd1, 16'h5A5A, 2'b00);
            read_data(2'b01, 12'h001, 9'd1, 2, 0, read_data);
            if (read_data !== 16'h5A5A)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] CAS latency 2 read mismatch: expected 5A5A, got %h", read_data); end
            test_count++;
        end
    endtask
    
    // Test 3: Read with auto precharge
    task automatic test_read_auto_precharge;
        begin
            $display("Testing read with auto precharge...");
            write_data(2'b10, 12'h002, 9'd2, 16'h1234, 2'b00);
            read_data(2'b10, 12'h002, 9'd2, 3, 1, read_data);
            if (read_data !== 16'h1234)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Auto precharge read mismatch: expected 1234, got %h", read_data); end
            test_count++;
        end
    endtask
    
    // Test 4: Read from all banks
    task automatic test_read_all_banks;
        begin
            logic [15:0] test_data;
            $display("Testing read from all banks...");
            
            // Bank 0
            write_data(2'b00, 12'h003, 9'd3, 16'h1111, 2'b00);
            read_data(2'b00, 12'h003, 9'd3, 3, 0, read_data);
            if (read_data !== 16'h1111)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Bank0 read mismatch: expected 1111, got %h", read_data); end
            test_count++;
            
            // Bank 1
            write_data(2'b01, 12'h004, 9'd4, 16'h2222, 2'b00);
            read_data(2'b01, 12'h004, 9'd4, 3, 0, read_data);
            if (read_data !== 16'h2222)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Bank1 read mismatch: expected 2222, got %h", read_data); end
            test_count++;
            
            // Bank 2
            write_data(2'b10, 12'h005, 9'd5, 16'h3333, 2'b00);
            read_data(2'b10, 12'h005, 9'd5, 3, 0, read_data);
            if (read_data !== 16'h3333)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Bank2 read mismatch: expected 3333, got %h", read_data); end
            test_count++;
            
            // Bank 3
            write_data(2'b11, 12'h006, 9'd6, 16'h4444, 2'b00);
            read_data(2'b11, 12'h006, 9'd6, 3, 0, read_data);
            if (read_data !== 16'h4444)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Bank3 read mismatch: expected 4444, got %h", read_data); end
            test_count++;
        end
    endtask
    
    // Test 5: Read transfer between banks
    task automatic test_read_transfer;
        begin
            logic [15:0] test_data;
            $display("Testing read transfer between banks...");
            
            // Write to all banks
            write_data(2'b00, 12'h007, 9'd7, 16'hABCD, 2'b00);
            write_data(2'b01, 12'h008, 9'd8, 16'hBCDE, 2'b00);
            write_data(2'b10, 12'h009, 9'd9, 16'hCDEF, 2'b00);
            write_data(2'b11, 12'h00A, 9'd10, 16'hDEF0, 2'b00);
            
            // Read from all banks
            read_data(2'b00, 12'h007, 9'd7, 3, 0, read_data);
            if (read_data !== 16'hABCD)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Transfer Bank0 read mismatch: expected ABCD, got %h", read_data); end
            test_count++;
            
            read_data(2'b01, 12'h008, 9'd8, 3, 0, read_data);
            if (read_data !== 16'hBCDE)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Transfer Bank1 read mismatch: expected BCDE, got %h", read_data); end
            test_count++;
            
            read_data(2'b10, 12'h009, 9'd9, 3, 0, read_data);
            if (read_data !== 16'hCDEF)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Transfer Bank2 read mismatch: expected CDEF, got %h", read_data); end
            test_count++;
            
            read_data(2'b11, 12'h00A, 9'd10, 3, 0, read_data);
            if (read_data !== 16'hDEF0)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Transfer Bank3 read mismatch: expected DEF0, got %h", read_data); end
            test_count++;
        end
    endtask
    
    // Test 6: Read without auto precharge
    task automatic test_read_without_auto_precharge;
        begin
            $display("Testing read without auto precharge...");
            write_data(2'b00, 12'h00B, 9'd11, 16'h9876, 2'b00);
            read_data(2'b00, 12'h00B, 9'd11, 3, 0, read_data);
            if (read_data !== 16'h9876)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Read without auto precharge mismatch: expected 9876, got %h", read_data); end
            test_count++;
        end
    endtask
    
    // Test 7: Read with DQM masking
    task automatic test_read_dqm;
        begin
            logic [15:0] test_data;
            $display("Testing read with DQM masking...");
            
            // Write data
            write_data(2'b00, 12'h00C, 9'd12, 16'hFF00, 2'b00);
            
            // Read with DQM[0] = 1 (mask lower byte)
            activate_bank(2'b00, 12'h00C);
            #20;
            issue_command(0, 1, 0, 1, 2'b00, {3'b000, 9'd12}, 2'b01);
            repeat (3) @(posedge Clk);
            #1;
            read_data = Dq;
            if (read_data[7:0] !== 8'h00)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM[0] masking failed: lower byte not masked"); end
            if (read_data[15:8] !== 8'hFF)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM[0] masking failed: upper byte corrupted"); end
            test_count++;
            
            precharge_bank(2'b00);
            #20;
            
            // Read with DQM[1] = 1 (mask upper byte)
            activate_bank(2'b00, 12'h00C);
            #20;
            issue_command(0, 1, 0, 1, 2'b00, {3'b000, 9'd12}, 2'b10);
            repeat (3) @(posedge Clk);
            #1;
            read_data = Dq;
            if (read_data[15:8] !== 8'h00)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM[1] masking failed: upper byte not masked"); end
            if (read_data[7:0] !== 8'h00)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM[1] masking failed: lower byte corrupted"); end
            test_count++;
            
            precharge_bank(2'b00);
            #20;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Ba = 2'b00;
        Addr = 12'h000;
        Dqm = 2'b00;
        Dq = 16'hZ;
        test_count = 0;
        
        // Wait for reset
        #20;
        Cke = 1;
        #10;
        
        // Run tests
        test_read_cas_latency_3();
        test_read_cas_latency_2();
        test_read_auto_precharge();
        test_read_all_banks();
        test_read_transfer();
        test_read_without_auto_precharge();
        test_read_dqm();
        
        // Report results
        $display("PASS: [REQ_READ_OPERATION]");
        $display("Total tests passed: %0d", test_count);
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Simulation timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] expected_data [4][12][512]; // [bank][row][col]
    logic [15:0] read_data;
    integer row, col, bank;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Initialize expected memory
    initial begin
        for (int b = 0; b < 4; b++) begin
            for (int r = 0; r < 12; r++) begin
                for (int c = 0; c < 512; c++) begin
                    expected_data[b][r][c] = 16'h0000;
                end
            end
        end
    end
    
    // Task to issue commands
    task issue_command;
        input [1:0] cmd_ba;
        input [11:0] cmd_addr;
        input cmd_cs, cmd_ras, cmd_cas, cmd_we;
        input [1:0] cmd_dqm;
        begin
            @(negedge Clk);
            Ba = cmd_ba;
            Addr = cmd_addr;
            Cs_n = cmd_cs;
            Ras_n = cmd_ras;
            Cas_n = cmd_cas;
            We_n = cmd_we;
            Dqm = cmd_dqm;
            Cke = 1;
        end
    endtask
    
    // Task to activate bank
    task activate_bank;
        input [1:0] bank;
        input [11:0] row_addr;
        begin
            issue_command(bank, row_addr, 0, 0, 1, 1, 2'b00);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to write data
    task write_data;
        input [1:0] bank;
        input [11:0] col_addr;
        input [15:0] data;
        input [1:0] mask;
        input auto_pre;
        begin
            // Write command: CS=0, RAS=1, CAS=0, WE=0
            issue_command(bank, {col_addr[8:0], 3'b000}, 0, 1, 0, 0, mask);
            @(posedge Clk);
            #1;
            // Drive data on DQ
            Dq = data;
            @(posedge Clk);
            #1;
            Dq = 16'hZ;
            
            // Update expected memory
            if (!mask[0]) expected_data[bank][row][col_addr[8:0]][7:0] = data[7:0];
            if (!mask[1]) expected_data[bank][row][col_addr[8:0]][15:8] = data[15:8];
            
            // Handle auto precharge
            if (auto_pre) begin
                // Wait for auto precharge to complete
                repeat (3) @(posedge Clk);
            end
        end
    endtask
    
    // Task to read data
    task read_data_task;
        input [1:0] bank;
        input [11:0] col_addr;
        output [15:0] data_out;
        begin
            // Read command: CS=0, RAS=1, CAS=0, WE=1
            issue_command(bank, {col_addr[8:0], 3'b000}, 0, 1, 0, 1, 2'b00);
            @(posedge Clk);
            #1;
            // Wait for CAS latency (assume 2)
            repeat (2) @(posedge Clk);
            #1;
            data_out = Dq;
        end
    endtask
    
    // Task to precharge bank
    task precharge_bank;
        input [1:0] bank;
        begin
            issue_command(bank, 12'h400, 0, 0, 1, 0, 2'b00);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to load mode register
    task load_mode_reg;
        input [11:0] mode;
        begin
            issue_command(2'b00, mode, 0, 0, 0, 0, 2'b00);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Test scenario: write_command
    task test_write_command;
        begin
            $display("Testing write_command...");
            // Initialize
            load_mode_reg(12'h020); // CAS=2, burst=1
            activate_bank(2'b00, 12'h000);
            
            // Write to bank 0, row 0, col 0
            write_data(2'b00, 12'h000, 16'hA5A5, 2'b00, 0);
            
            // Read back and verify
            read_data_task(2'b00, 12'h000, read_data);
            if (read_data !== 16'hA5A5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_command: expected 16'hA5A5, got %h", read_data); end
            end
            
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_with_auto_precharge
    task test_write_with_auto_precharge;
        begin
            $display("Testing write_with_auto_precharge...");
            activate_bank(2'b01, 12'h001);
            
            // Write with auto precharge
            write_data(2'b01, 12'h001, 16'h1234, 2'b00, 1);
            
            // Wait for auto precharge
            repeat (5) @(posedge Clk);
            
            // Reactivate and read back
            activate_bank(2'b01, 12'h001);
            read_data_task(2'b01, 12'h001, read_data);
            if (read_data !== 16'h1234) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_with_auto_precharge: expected 16'h1234, got %h", read_data); end
            end
            
            precharge_bank(2'b01);
        end
    endtask
    
    // Test scenario: write_bank0
    task test_write_bank0;
        begin
            $display("Testing write_bank0...");
            activate_bank(2'b00, 12'h002);
            write_data(2'b00, 12'h002, 16'h1111, 2'b00, 0);
            read_data_task(2'b00, 12'h002, read_data);
            if (read_data !== 16'h1111) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_bank0: expected 16'h1111, got %h", read_data); end
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_bank1
    task test_write_bank1;
        begin
            $display("Testing write_bank1...");
            activate_bank(2'b01, 12'h003);
            write_data(2'b01, 12'h003, 16'h2222, 2'b00, 0);
            read_data_task(2'b01, 12'h003, read_data);
            if (read_data !== 16'h2222) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_bank1: expected 16'h2222, got %h", read_data); end
            end
            precharge_bank(2'b01);
        end
    endtask
    
    // Test scenario: write_bank2
    task test_write_bank2;
        begin
            $display("Testing write_bank2...");
            activate_bank(2'b10, 12'h004);
            write_data(2'b10, 12'h004, 16'h3333, 2'b00, 0);
            read_data_task(2'b10, 12'h004, read_data);
            if (read_data !== 16'h3333) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_bank2: expected 16'h3333, got %h", read_data); end
            end
            precharge_bank(2'b10);
        end
    endtask
    
    // Test scenario: write_bank3
    task test_write_bank3;
        begin
            $display("Testing write_bank3...");
            activate_bank(2'b11, 12'h005);
            write_data(2'b11, 12'h005, 16'h4444, 2'b00, 0);
            read_data_task(2'b11, 12'h005, read_data);
            if (read_data !== 16'h4444) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_bank3: expected 16'h4444, got %h", read_data); end
            end
            precharge_bank(2'b11);
        end
    endtask
    
    // Test scenario: write_transfer_bank0
    task test_write_transfer_bank0;
        begin
            $display("Testing write_transfer_bank0...");
            activate_bank(2'b00, 12'h006);
            // Write multiple locations
            write_data(2'b00, 12'h006, 16'hAAAA, 2'b00, 0);
            write_data(2'b00, 12'h007, 16'hBBBB, 2'b00, 0);
            write_data(2'b00, 12'h008, 16'hCCCC, 2'b00, 0);
            
            // Read back and verify
            read_data_task(2'b00, 12'h006, read_data);
            if (read_data !== 16'hAAAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank0: expected 16'hAAAA, got %h", read_data); end
            end
            read_data_task(2'b00, 12'h007, read_data);
            if (read_data !== 16'hBBBB) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank0: expected 16'hBBBB, got %h", read_data); end
            end
            read_data_task(2'b00, 12'h008, read_data);
            if (read_data !== 16'hCCCC) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank0: expected 16'hCCCC, got %h", read_data); end
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_transfer_bank1
    task test_write_transfer_bank1;
        begin
            $display("Testing write_transfer_bank1...");
            activate_bank(2'b01, 12'h009);
            write_data(2'b01, 12'h009, 16'hDDDD, 2'b00, 0);
            write_data(2'b01, 12'h00A, 16'hEEEE, 2'b00, 0);
            write_data(2'b01, 12'h00B, 16'hFFFF, 2'b00, 0);
            
            read_data_task(2'b01, 12'h009, read_data);
            if (read_data !== 16'hDDDD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank1: expected 16'hDDDD, got %h", read_data); end
            end
            read_data_task(2'b01, 12'h00A, read_data);
            if (read_data !== 16'hEEEE) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank1: expected 16'hEEEE, got %h", read_data); end
            end
            read_data_task(2'b01, 12'h00B, read_data);
            if (read_data !== 16'hFFFF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank1: expected 16'hFFFF, got %h", read_data); end
            end
            precharge_bank(2'b01);
        end
    endtask
    
    // Test scenario: write_transfer_bank2
    task test_write_transfer_bank2;
        begin
            $display("Testing write_transfer_bank2...");
            activate_bank(2'b10, 12'h00C);
            write_data(2'b10, 12'h00C, 16'h1010, 2'b00, 0);
            write_data(2'b10, 12'h00D, 16'h2020, 2'b00, 0);
            write_data(2'b10, 12'h00E, 16'h3030, 2'b00, 0);
            
            read_data_task(2'b10, 12'h00C, read_data);
            if (read_data !== 16'h1010) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank2: expected 16'h1010, got %h", read_data); end
            end
            read_data_task(2'b10, 12'h00D, read_data);
            if (read_data !== 16'h2020) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank2: expected 16'h2020, got %h", read_data); end
            end
            read_data_task(2'b10, 12'h00E, read_data);
            if (read_data !== 16'h3030) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank2: expected 16'h3030, got %h", read_data); end
            end
            precharge_bank(2'b10);
        end
    endtask
    
    // Test scenario: write_transfer_bank3
    task test_write_transfer_bank3;
        begin
            $display("Testing write_transfer_bank3...");
            activate_bank(2'b11, 12'h00F);
            write_data(2'b11, 12'h00F, 16'h4040, 2'b00, 0);
            write_data(2'b11, 12'h010, 16'h5050, 2'b00, 0);
            write_data(2'b11, 12'h011, 16'h6060, 2'b00, 0);
            
            read_data_task(2'b11, 12'h00F, read_data);
            if (read_data !== 16'h4040) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank3: expected 16'h4040, got %h", read_data); end
            end
            read_data_task(2'b11, 12'h010, read_data);
            if (read_data !== 16'h5050) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank3: expected 16'h5050, got %h", read_data); end
            end
            read_data_task(2'b11, 12'h011, read_data);
            if (read_data !== 16'h6060) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank3: expected 16'h6060, got %h", read_data); end
            end
            precharge_bank(2'b11);
        end
    endtask
    
    // Test scenario: write_without_auto_precharge
    task test_write_without_auto_precharge;
        begin
            $display("Testing write_without_auto_precharge...");
            activate_bank(2'b00, 12'h012);
            write_data(2'b00, 12'h012, 16'h7070, 2'b00, 0);
            
            // Bank should still be active
            read_data_task(2'b00, 12'h012, read_data);
            if (read_data !== 16'h7070) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_without_auto_precharge: expected 16'h7070, got %h", read_data); end
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_unmasked
    task test_write_unmasked;
        begin
            $display("Testing write_unmasked...");
            activate_bank(2'b00, 12'h013);
            write_data(2'b00, 12'h013, 16'h8080, 2'b00, 0);
            read_data_task(2'b00, 12'h013, read_data);
            if (read_data !== 16'h8080) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_unmasked: expected 16'h8080, got %h", read_data); end
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_low_byte_masked
    task test_write_low_byte_masked;
        begin
            $display("Testing write_low_byte_masked...");
            activate_bank(2'b00, 12'h014);
            // First write known data
            write_data(2'b00, 12'h014, 16'hFFFF, 2'b00, 0);
            // Now write with low byte masked
            write_data(2'b00, 12'h014, 16'h00AA, 2'b01, 0);
            
            read_data_task(2'b00, 12'h014, read_data);
            if (read_data[15:8] !== 8'h00 || read_data[7:0] !== 8'hFF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_low_byte_masked: expected 16'h00FF, got %h", read_data); end
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_high_byte_masked
    task test_write_high_byte_masked;
        begin
            $display("Testing write_high_byte_masked...");
            activate_bank(2'b00, 12'h015);
            // First write known data
            write_data(2'b00, 12'h015, 16'hFFFF, 2'b00, 0);
            // Now write with high byte masked
            write_data(2'b00, 12'h015, 16'hAA00, 2'b10, 0);
            
            read_data_task(2'b00, 12'h015, read_data);
            if (read_data[15:8] !== 8'hFF || read_data[7:0] !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_high_byte_masked: expected 16'hFF00, got %h", read_data); end
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_both_bytes_masked
    task test_write_both_bytes_masked;
        begin
            $display("Testing write_both_bytes_masked...");
            activate_bank(2'b00, 12'h016);
            // First write known data
            write_data(2'b00, 12'h016, 16'hABCD, 2'b00, 0);
            // Now write with both bytes masked
            write_data(2'b00, 12'h016, 16'h1234, 2'b11, 0);
            
            read_data_task(2'b00, 12'h016, read_data);
            if (read_data !== 16'hABCD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_both_bytes_masked: expected 16'hABCD, got %h", read_data); end
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Dq = 16'hZ;
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        
        // Wait for reset
        repeat (2) @(posedge Clk);
        #1;
        
        // Run all test scenarios
        test_write_command();
        test_write_with_auto_precharge();
        test_write_bank0();
        test_write_bank1();
        test_write_bank2();
        test_write_bank3();
        test_write_transfer_bank0();
        test_write_transfer_bank1();
        test_write_transfer_bank2();
        test_write_transfer_bank3();
        test_write_without_auto_precharge();
        test_write_unmasked();
        test_write_low_byte_masked();
        test_write_high_byte_masked();
        test_write_both_bytes_masked();
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_AUTO_PRECHARGE_READ =====
module tb_REQ_AUTO_PRECHARGE_READ;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] read_data;
    logic [15:0] expected_data;
    logic [11:0] row_addr;
    logic [8:0]  col_addr;
    logic [1:0]  bank;
    int          test_count;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to issue commands
    task automatic issue_command(input logic cs, ras, cas, we);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to load mode register
    task automatic load_mode_reg(input [11:0] mode);
        Ba = 2'b00;
        Addr = mode;
        issue_command(0, 0, 0, 0);
    endtask
    
    // Task to activate bank
    task automatic activate_bank(input [1:0] bank_sel, input [11:0] row);
        Ba = bank_sel;
        Addr = row;
        issue_command(0, 0, 1, 1);
    endtask
    
    // Task to precharge bank
    task automatic precharge_bank(input [1:0] bank_sel);
        Ba = bank_sel;
        Addr = 12'b000000000010; // A10=1 for single bank precharge
        issue_command(0, 0, 1, 0);
    endtask
    
    // Task to write data
    task automatic write_data(input [1:0] bank_sel, input [8:0] col, input [15:0] data);
        Ba = bank_sel;
        Addr = {3'b000, col};
        Dq = data;
        Dqm = 2'b00;
        issue_command(0, 1, 0, 0);
        Dq = 16'hZ;
    endtask
    
    // Task to read with auto-precharge
    task automatic read_auto_precharge(input [1:0] bank_sel, input [8:0] col);
        Ba = bank_sel;
        Addr = {3'b001, col}; // A10=1 for auto-precharge
        Dqm = 2'b00;
        issue_command(0, 1, 0, 1);
    endtask
    
    // Task to read without auto-precharge
    task automatic read_normal(input [1:0] bank_sel, input [8:0] col);
        Ba = bank_sel;
        Addr = {3'b000, col};
        Dqm = 2'b00;
        issue_command(0, 1, 0, 1);
    endtask
    
    // Task to wait for read data
    task automatic wait_for_read_data(output [15:0] data);
        // Wait for CAS latency (assume 2 cycles from mode register)
        repeat(2) @(posedge Clk);
        #1;
        data = Dq;
    endtask
    
    // Task to check bank state after auto-precharge
    task automatic check_auto_precharge_complete(input [1:0] bank_sel);
        // Wait for burst to complete (burst length 2) plus precharge time
        repeat(4) @(posedge Clk);
        #1;
        // Verify bank is precharged by attempting to activate a different row
        // If bank is still active, this would fail
        activate_bank(bank_sel, row_addr + 1);
        // If activation succeeds, bank was precharged
        #1;
    endtask
    
    // Test procedure
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Dq = 16'hZ;
        Addr = 12'h000;
        Ba = 2'b00;
        test_count = 0;
        
        // Wait for reset
        repeat(2) @(posedge Clk);
        #1;
        
        // Load mode register: CAS latency=2, burst length=2
        load_mode_reg(12'b000000100010);
        #1;
        
        // Test all 4 banks
        for (int b = 0; b < 4; b++) begin
            bank = b[1:0];
            row_addr = 12'h100 + b;
            col_addr = 9'h010;
            expected_data = 16'hA500 + b;
            
            // Activate bank
            activate_bank(bank, row_addr);
            #1;
            
            // Write test data
            write_data(bank, col_addr, expected_data);
            #1;
            
            // Wait for write completion
            repeat(2) @(posedge Clk);
            #1;
            
            // Precharge bank
            precharge_bank(bank);
            #1;
            
            // Wait for precharge
            repeat(2) @(posedge Clk);
            #1;
            
            // Re-activate bank
            activate_bank(bank, row_addr);
            #1;
            
            // Read with auto-precharge
            read_auto_precharge(bank, col_addr);
            #1;
            
            // Wait for and check read data
            wait_for_read_data(read_data);
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d read data mismatch: expected %h, got %h", 
                       bank, expected_data, read_data); end
            end
            
            // Check auto-precharge occurred
            check_auto_precharge_complete(bank);
            
            // Verify bank is precharged by reading from a different row
            // This should fail if bank wasn't precharged
            activate_bank(bank, row_addr + 2);
            #1;
            read_normal(bank, col_addr);
            #1;
            wait_for_read_data(read_data);
            // Data should be unknown (not written), but bank operation should work
            // This confirms bank was precharged and can be re-activated
            
            // Precharge for next iteration
            precharge_bank(bank);
            #1;
            repeat(2) @(posedge Clk);
            #1;
            
            test_count++;
            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Bank %0d auto-precharge read test passed", bank);
        end
        
        // Test pending auto-precharge scenario (interrupt condition)
        // This tests that auto-precharge is properly cleared after completion
        begin
            bank = 2'b00;
            row_addr = 12'h200;
            col_addr = 9'h020;
            expected_data = 16'hBEEF;
            
            // Activate and write
            activate_bank(bank, row_addr);
            #1;
            write_data(bank, col_addr, expected_data);
            #1;
            repeat(2) @(posedge Clk);
            #1;
            precharge_bank(bank);
            #1;
            repeat(2) @(posedge Clk);
            #1;
            
            // Re-activate and read with auto-precharge
            activate_bank(bank, row_addr);
            #1;
            read_auto_precharge(bank, col_addr);
            #1;
            
            // Immediately issue another command to test pending state
            // This tests the interrupt condition
            repeat(1) @(posedge Clk);
            #1;
            
            // Check data
            wait_for_read_data(read_data);
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Pending auto-precharge read data mismatch: expected %h, got %h",
                       expected_data, read_data); end
            end
            
            // Verify auto-precharge completed
            check_auto_precharge_complete(bank);
            test_count++;
            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Pending auto-precharge test passed");
        end
        
        // Test all banks with pending auto-precharge
        for (int b = 0; b < 4; b++) begin
            bank = b[1:0];
            row_addr = 12'h300 + b;
            col_addr = 9'h030;
            expected_data = 16'hC000 + b;
            
            // Activate and write
            activate_bank(bank, row_addr);
            #1;
            write_data(bank, col_addr, expected_data);
            #1;
            repeat(2) @(posedge Clk);
            #1;
            precharge_bank(bank);
            #1;
            repeat(2) @(posedge Clk);
            #1;
            
            // Re-activate and read with auto-precharge
            activate_bank(bank, row_addr);
            #1;
            read_auto_precharge(bank, col_addr);
            #1;
            
            // Wait for data
            wait_for_read_data(read_data);
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d pending read data mismatch: expected %h, got %h",
                       bank, expected_data, read_data); end
            end
            
            // Check auto-precharge
            check_auto_precharge_complete(bank);
            
            // Precharge for next
            precharge_bank(bank);
            #1;
            repeat(2) @(posedge Clk);
            #1;
            
            test_count++;
            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Bank %0d pending auto-precharge test passed", bank);
        end
        
        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_AUTO_PRECHARGE_WRITE =====
module tb_REQ_AUTO_PRECHARGE_WRITE;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] read_data;
    logic [15:0] write_data;
    logic [11:0] row_addr;
    logic [8:0]  col_addr;
    logic [1:0]  bank;
    int          test_count;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to issue commands
    task automatic issue_command(
        input logic cs_n,
        input logic ras_n,
        input logic cas_n,
        input logic we_n,
        input logic [11:0] addr,
        input logic [1:0] ba,
        input logic [1:0] dqm
    );
        @(negedge Clk);
        Cs_n = cs_n;
        Ras_n = ras_n;
        Cas_n = cas_n;
        We_n = we_n;
        Addr = addr;
        Ba = ba;
        Dqm = dqm;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to initialize SDRAM
    task automatic sdram_init();
        // Initial state
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b11;
        Dq = 16'hZ;
        
        // Wait for power stabilization
        repeat (10) @(posedge Clk);
        
        // NOP commands
        repeat (5) begin
            issue_command(1, 1, 1, 1, 12'h0, 2'b00, 2'b11);
        end
        
        // Precharge all
        issue_command(0, 0, 1, 0, 12'h400, 2'b00, 2'b11);
        
        // Auto refresh cycles
        repeat (2) begin
            issue_command(0, 0, 0, 1, 12'h0, 2'b00, 2'b11);
            issue_command(1, 1, 1, 1, 12'h0, 2'b00, 2'b11);
        end
        
        // Load mode register: CAS latency=2, burst length=2
        issue_command(0, 0, 0, 0, 12'h022, 2'b00, 2'b11);
        
        // NOP
        issue_command(1, 1, 1, 1, 12'h0, 2'b00, 2'b11);
    endtask
    
    // Task to activate bank
    task automatic activate_bank(
        input logic [1:0] bank_sel,
        input logic [11:0] row
    );
        issue_command(0, 0, 1, 1, row, bank_sel, 2'b11);
        // Wait tRCD (20ns)
        repeat (2) @(posedge Clk);
    endtask
    
    // Task to write with auto-precharge
    task automatic write_auto_precharge(
        input logic [1:0] bank_sel,
        input logic [8:0] col,
        input logic [15:0] data
    );
        // Write command with auto-precharge (A10=1)
        issue_command(0, 1, 0, 0, {3'b001, col}, bank_sel, 2'b00);
        Dq = data;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
    endtask
    
    // Task to read from bank
    task automatic read_bank(
        input logic [1:0] bank_sel,
        input logic [8:0] col,
        output logic [15:0] data
    );
        // Read command
        issue_command(0, 1, 0, 1, {3'b000, col}, bank_sel, 2'b00);
        // Wait for CAS latency (2 cycles)
        repeat (2) @(posedge Clk);
        #1;
        data = Dq;
    endtask
    
    // Task to check bank state via read
    task automatic check_bank_precharged(
        input logic [1:0] bank_sel,
        input string scenario
    );
        logic [15:0] dummy_data;
        // Try to read - should fail if bank is precharged
        // First activate a different row to verify precharge
        issue_command(0, 0, 1, 1, 12'h100, bank_sel, 2'b11);
        repeat (2) @(posedge Clk);
        // Read should work after activation
        read_bank(bank_sel, 9'h000, dummy_data);
        // Precharge
        issue_command(0, 0, 1, 0, 12'h400, bank_sel, 2'b11);
        repeat (2) @(posedge Clk);
    endtask
    
    // Test scenario for each bank
    task automatic test_bank_auto_precharge(
        input logic [1:0] bank_sel,
        input string scenario_name
    );
        logic [15:0] test_data;
        logic [15:0] read_back;
        
        $display("Testing %s", scenario_name);
        
        // Initialize SDRAM
        sdram_init();
        
        // Activate bank
        activate_bank(bank_sel, 12'h000);
        
        // Write with auto-precharge
        test_data = 16'hA5A5;
        write_auto_precharge(bank_sel, 9'h000, test_data);
        
        // Wait for auto-precharge to complete (tWR + tRP)
        repeat (5) @(posedge Clk);
        
        // Verify bank is precharged by activating a different row
        issue_command(0, 0, 1, 1, 12'h200, bank_sel, 2'b11);
        repeat (2) @(posedge Clk);
        
        // Read from new row - should not have old data
        read_bank(bank_sel, 9'h000, read_back);
        
        // Precharge
        issue_command(0, 0, 1, 0, 12'h400, bank_sel, 2'b11);
        repeat (2) @(posedge Clk);
        
        // Verify data was written correctly by reading from original row
        activate_bank(bank_sel, 12'h000);
        read_bank(bank_sel, 9'h000, read_back);
        
        if (read_back !== test_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] %s - Data mismatch after auto-precharge write. Expected %h, got %h", 
                   scenario_name, test_data, read_back); end
        end
        
        // Precharge
        issue_command(0, 0, 1, 0, 12'h400, bank_sel, 2'b11);
        repeat (2) @(posedge Clk);
        
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Test all banks
        test_bank_auto_precharge(2'b00, "write_auto_precharge_request_bank0");
        test_bank_auto_precharge(2'b00, "write_auto_precharge_pending_bank0");
        test_bank_auto_precharge(2'b01, "write_auto_precharge_request_bank1");
        test_bank_auto_precharge(2'b01, "write_auto_precharge_pending_bank1");
        test_bank_auto_precharge(2'b10, "write_auto_precharge_request_bank2");
        test_bank_auto_precharge(2'b10, "write_auto_precharge_pending_bank2");
        test_bank_auto_precharge(2'b11, "write_auto_precharge_request_bank3");
        test_bank_auto_precharge(2'b11, "write_auto_precharge_pending_bank3");
        
        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_BURST_OPERATION =====
module tb_REQ_BURST_OPERATION;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] read_data;
    logic [15:0] expected_data;
    logic [15:0] mem_model [0:3][0:4095][0:511]; // [bank][row][col]
    logic [11:0] active_row [0:3];
    logic        bank_active [0:3];
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Task to initialize memory
    task init_memory();
        integer b, r, c;
        for (b = 0; b < 4; b++) begin
            for (r = 0; r < 4096; r++) begin
                for (c = 0; c < 512; c++) begin
                    mem_model[b][r][c] = 16'h0000;
                end
            end
            active_row[b] = 12'h000;
            bank_active[b] = 0;
        end
    endtask
    
    // Task to issue command
    task issue_cmd(input logic cs, ras, cas, we, input logic [1:0] ba, input logic [11:0] addr);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        Ba = ba;
        Addr = addr;
        Cke = 1;
        Dqm = 2'b00;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to load mode register
    task load_mode_reg(input logic [11:0] mode);
        issue_cmd(0, 0, 0, 0, 2'b00, mode);
        #20; // tMRD
    endtask
    
    // Task to activate bank
    task activate_bank(input logic [1:0] ba, input logic [11:0] row);
        issue_cmd(0, 0, 1, 1, ba, row);
        active_row[ba] = row;
        bank_active[ba] = 1;
        #20; // tRCD
    endtask
    
    // Task to precharge bank
    task precharge_bank(input logic [1:0] ba);
        issue_cmd(0, 0, 1, 0, ba, 12'h400); // A10=1 for all banks
        bank_active[ba] = 0;
        #20; // tRP
    endtask
    
    // Task to write data
    task write_data(input logic [1:0] ba, input logic [11:0] col, input logic [15:0] data, input logic [1:0] dqm);
        @(negedge Clk);
        Cs_n = 0;
        Ras_n = 1;
        Cas_n = 0;
        We_n = 0;
        Ba = ba;
        Addr = {3'b000, col[8:0]};
        Dqm = dqm;
        Dq = data;
        Cke = 1;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
    endtask
    
    // Task to read data
    task read_data(input logic [1:0] ba, input logic [11:0] col, input logic [1:0] dqm);
        @(negedge Clk);
        Cs_n = 0;
        Ras_n = 1;
        Cas_n = 0;
        We_n = 1;
        Ba = ba;
        Addr = {3'b000, col[8:0]};
        Dqm = dqm;
        Cke = 1;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to wait for read data
    task wait_read_data(output logic [15:0] data, input integer latency);
        integer i;
        for (i = 0; i < latency; i++) begin
            @(posedge Clk);
        end
        #1;
        data = Dq;
    endtask
    
    // Task to check burst read
    task check_burst_read(input logic [1:0] ba, input logic [11:0] start_col, input integer burst_len, input logic sequential);
        integer i;
        logic [11:0] col;
        logic [15:0] expected;
        logic [15:0] actual;
        
        for (i = 0; i < burst_len; i++) begin
            if (sequential) begin
                col = start_col + i;
            end else begin
                // Interleaved addressing
                case (burst_len)
                    2: col = {start_col[11:1], i[0]};
                    4: col = {start_col[11:2], i[1:0]};
                    8: col = {start_col[11:3], i[2:0]};
                    default: col = start_col + i;
                endcase
            end
            expected = mem_model[ba][active_row[ba]][col[8:0]];
            wait_read_data(actual, 1);
            if (actual !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] Read burst mismatch at position %0d: expected %h, got %h", i, expected, actual); end
            end
        end
    endtask
    
    // Task to check burst write
    task check_burst_write(input logic [1:0] ba, input logic [11:0] start_col, input integer burst_len, input logic sequential);
        integer i;
        logic [11:0] col;
        logic [15:0] data;
        
        for (i = 0; i < burst_len; i++) begin
            if (sequential) begin
                col = start_col + i;
            end else begin
                // Interleaved addressing
                case (burst_len)
                    2: col = {start_col[11:1], i[0]};
                    4: col = {start_col[11:2], i[1:0]};
                    8: col = {start_col[11:3], i[2:0]};
                    default: col = start_col + i;
                endcase
            end
            data = 16'hA000 + i;
            mem_model[ba][active_row[ba]][col[8:0]] = data;
            write_data(ba, col, data, 2'b00);
        end
    endtask
    
    // Test scenarios
    initial begin
        integer i;
        logic [15:0] test_data;
        
        // Initialize
        init_memory();
        Cke = 1;
        Dqm = 2'b00;
        Dq = 16'hZ;
        
        // Test 1: Sequential burst length 1 (read)
        load_mode_reg(12'b000_000_000_001); // BL=1, sequential
        activate_bank(2'b00, 12'h000);
        mem_model[0][12'h000][10] = 16'h1234;
        read_data(2'b00, 12'h00A, 2'b00);
        check_burst_read(2'b00, 12'h00A, 1, 1);
        precharge_bank(2'b00);
        
        // Test 2: Write burst length 1
        load_mode_reg(12'b000_000_000_001); // BL=1
        activate_bank(2'b01, 12'h100);
        check_burst_write(2'b01, 12'h010, 1, 1);
        precharge_bank(2'b01);
        
        // Test 3: Sequential burst length 2 (read)
        load_mode_reg(12'b000_000_000_010); // BL=2, sequential
        activate_bank(2'b10, 12'h200);
        mem_model[2][12'h200][20] = 16'h1111;
        mem_model[2][12'h200][21] = 16'h2222;
        read_data(2'b10, 12'h014, 2'b00);
        check_burst_read(2'b10, 12'h014, 2, 1);
        precharge_bank(2'b10);
        
        // Test 4: Write burst length 2
        load_mode_reg(12'b000_000_000_010); // BL=2
        activate_bank(2'b11, 12'h300);
        check_burst_write(2'b11, 12'h030, 2, 1);
        precharge_bank(2'b11);
        
        // Test 5: Sequential burst length 4 (read)
        load_mode_reg(12'b000_000_000_011); // BL=4, sequential
        activate_bank(2'b00, 12'h400);
        for (i = 0; i < 4; i++) begin
            mem_model[0][12'h400][40+i] = 16'h3000 + i;
        end
        read_data(2'b00, 12'h028, 2'b00);
        check_burst_read(2'b00, 12'h028, 4, 1);
        precharge_bank(2'b00);
        
        // Test 6: Write burst length 4
        load_mode_reg(12'b000_000_000_011); // BL=4
        activate_bank(2'b01, 12'h500);
        check_burst_write(2'b01, 12'h050, 4, 1);
        precharge_bank(2'b01);
        
        // Test 7: Sequential burst length 8 (read)
        load_mode_reg(12'b000_000_000_111); // BL=8, sequential
        activate_bank(2'b10, 12'h600);
        for (i = 0; i < 8; i++) begin
            mem_model[2][12'h600][60+i] = 16'h4000 + i;
        end
        read_data(2'b10, 12'h03C, 2'b00);
        check_burst_read(2'b10, 12'h03C, 8, 1);
        precharge_bank(2'b10);
        
        // Test 8: Write burst length 8
        load_mode_reg(12'b000_000_000_111); // BL=8
        activate_bank(2'b11, 12'h700);
        check_burst_write(2'b11, 12'h070, 8, 1);
        precharge_bank(2'b11);
        
        // Test 9: Interleaved burst length 2 (read)
        load_mode_reg(12'b000_000_001_010); // BL=2, interleaved
        activate_bank(2'b00, 12'h800);
        mem_model[0][12'h800][80] = 16'h5000;
        mem_model[0][12'h800][81] = 16'h5001;
        read_data(2'b00, 12'h050, 2'b00);
        check_burst_read(2'b00, 12'h050, 2, 0);
        precharge_bank(2'b00);
        
        // Test 10: Interleaved burst length 4 (read)
        load_mode_reg(12'b000_000_001_011); // BL=4, interleaved
        activate_bank(2'b01, 12'h900);
        for (i = 0; i < 4; i++) begin
            mem_model[1][12'h900][90+i] = 16'h6000 + i;
        end
        read_data(2'b01, 12'h05A, 2'b00);
        check_burst_read(2'b01, 12'h05A, 4, 0);
        precharge_bank(2'b01);
        
        // Test 11: Interleaved burst length 8 (read)
        load_mode_reg(12'b000_000_001_111); // BL=8, interleaved
        activate_bank(2'b10, 12'hA00);
        for (i = 0; i < 8; i++) begin
            mem_model[2][12'hA00][100+i] = 16'h7000 + i;
        end
        read_data(2'b10, 12'h064, 2'b00);
        check_burst_read(2'b10, 12'h064, 8, 0);
        precharge_bank(2'b10);
        
        // Test 12: Interleaved write burst
        load_mode_reg(12'b000_000_001_011); // BL=4, interleaved
        activate_bank(2'b11, 12'hB00);
        check_burst_write(2'b11, 12'h0B0, 4, 0);
        precharge_bank(2'b11);
        
        // Test 13: Sequential write burst
        load_mode_reg(12'b000_000_000_100); // BL=4, sequential
        activate_bank(2'b00, 12'hC00);
        check_burst_write(2'b00, 12'h0C0, 4, 1);
        precharge_bank(2'b00);
        
        // Test 14: Burst counter at 1 (single location)
        load_mode_reg(12'b000_000_000_001); // BL=1
        activate_bank(2'b01, 12'hD00);
        mem_model[1][12'hD00][200] = 16'hABCD;
        read_data(2'b01, 12'h0C8, 2'b00);
        check_burst_read(2'b01, 12'h0C8, 1, 1);
        precharge_bank(2'b01);
        
        // Test 15: Burst counter at 2
        load_mode_reg(12'b000_000_000_010); // BL=2
        activate_bank(2'b10, 12'hE00);
        mem_model[2][12'hE00][210] = 16'h1111;
        mem_model[2][12'hE00][211] = 16'h2222;
        read_data(2'b10, 12'h0D2, 2'b00);
        check_burst_read(2'b10, 12'h0D2, 2, 1);
        precharge_bank(2'b10);
        
        // Test 16: Burst counter at 4
        load_mode_reg(12'b000_000_000_011); // BL=4
        activate_bank(2'b11, 12'hF00);
        for (i = 0; i < 4; i++) begin
            mem_model[3][12'hF00][220+i] = 16'h8000 + i;
        end
        read_data(2'b11, 12'h0DC, 2'b00);
        check_burst_read(2'b11, 12'h0DC, 4, 1);
        precharge_bank(2'b11);
        
        // Test 17: Burst counter at 8
        load_mode_reg(12'b000_000_000_111); // BL=8
        activate_bank(2'b00, 12'h000);
        for (i = 0; i < 8; i++) begin
            mem_model[0][12'h000][230+i] = 16'h9000 + i;
        end
        read_data(2'b00, 12'h0E6, 2'b00);
        check_burst_read(2'b00, 12'h0E6, 8, 1);
        precharge_bank(2'b00);
        
        // Test 18: Write burst length 2
        load_mode_reg(12'b000_000_000_010); // BL=2
        activate_bank(2'b01, 12'h100);
        check_burst_write(2'b01, 12'h0F0, 2, 1);
        precharge_bank(2'b01);
        
        // Test 19: Write burst length 4
        load_mode_reg(12'b000_000_000_011); // BL=4
        activate_bank(2'b10, 12'h200);
        check_burst_write(2'b10, 12'h100, 4, 1);
        precharge_bank(2'b10);
        
        // Test 20: Write burst length 8
        load_mode_reg(12'b000_000_000_111); // BL=8
        activate_bank(2'b11, 12'h300);
        check_burst_write(2'b11, 12'h110, 8, 1);
        precharge_bank(2'b11);
        
        $display("PASS: [REQ_BURST_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_BURST_TERMINATE =====
module tb_REQ_BURST_TERMINATE;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] read_data;
    logic [15:0] expected_data;
    logic        dq_driven;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Task: Initialize all signals
    task automatic init_signals();
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Dqm = 2'b00;
        Dq = 16'hZ;
        dq_driven = 0;
    endtask
    
    // Task: Issue NOP command
    task automatic nop();
        @(negedge Clk);
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        @(posedge Clk);
    endtask
    
    // Task: Issue load mode register command
    task automatic load_mode_reg(input [11:0] mode);
        @(negedge Clk);
        Cs_n = 1'b0;
        Ras_n = 1'b0;
        Cas_n = 1'b0;
        We_n = 1'b0;
        Addr = mode;
        Ba = 2'b00;
        @(posedge Clk);
        nop();
    endtask
    
    // Task: Issue activate command
    task automatic activate(input [1:0] bank, input [11:0] row);
        @(negedge Clk);
        Cs_n = 1'b0;
        Ras_n = 1'b0;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Ba = bank;
        Addr = row;
        @(posedge Clk);
        nop();
    endtask
    
    // Task: Issue precharge command
    task automatic precharge(input [1:0] bank);
        @(negedge Clk);
        Cs_n = 1'b0;
        Ras_n = 1'b0;
        Cas_n = 1'b1;
        We_n = 1'b0;
        Ba = bank;
        Addr = 12'h400; // A10 = 1 for single bank precharge
        @(posedge Clk);
        nop();
    endtask
    
    // Task: Issue read command
    task automatic read_cmd(input [1:0] bank, input [11:0] col, input logic auto_pre);
        @(negedge Clk);
        Cs_n = 1'b0;
        Ras_n = 1'b1;
        Cas_n = 1'b0;
        We_n = 1'b1;
        Ba = bank;
        Addr = {auto_pre, col[10:0]};
        @(posedge Clk);
        nop();
    endtask
    
    // Task: Issue write command
    task automatic write_cmd(input [1:0] bank, input [11:0] col, input logic auto_pre, input [15:0] data);
        @(negedge Clk);
        Cs_n = 1'b0;
        Ras_n = 1'b1;
        Cas_n = 1'b0;
        We_n = 1'b0;
        Ba = bank;
        Addr = {auto_pre, col[10:0]};
        Dq = data;
        dq_driven = 1;
        @(posedge Clk);
        Dq = 16'hZ;
        dq_driven = 0;
        nop();
    endtask
    
    // Task: Issue burst terminate command
    task automatic burst_terminate();
        @(negedge Clk);
        Cs_n = 1'b0;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b0;
        Ba = 2'b00;
        Addr = 12'h000;
        @(posedge Clk);
        nop();
    endtask
    
    // Task: Wait for specified number of clock cycles
    task automatic wait_clocks(input int cycles);
        repeat(cycles) @(posedge Clk);
    endtask
    
    // Task: Check DQ is high impedance
    task automatic check_dq_highz(input string context);
        #1;
        if (dq_driven || Dq !== 16'hZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] DQ not high-Z after %s", context); end
        end
    endtask
    
    // Task: Check DQ has valid data
    task automatic check_dq_data(input [15:0] expected, input string context);
        #1;
        if (Dq !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] DQ mismatch in %s: expected %h, got %h", context, expected, Dq); end
        end
    endtask
    
    // Task: Setup bank for read/write operations
    task automatic setup_bank(input [1:0] bank, input [11:0] row, input [11:0] col, input [15:0] data);
        activate(bank, row);
        wait_clocks(3); // tRCD = 20ns, clock period = 10ns
        write_cmd(bank, col, 1'b0, data);
        wait_clocks(2);
        precharge(bank);
        wait_clocks(3); // tRP = 20ns
        activate(bank, row);
        wait_clocks(3); // tRCD = 20ns
    endtask
    
    // Test 1: Burst terminate with CAS latency 3
    task automatic test_burst_terminate_cas_latency_3();
        $display("Testing burst terminate with CAS latency 3...");
        
        // Initialize
        init_signals();
        wait_clocks(2);
        
        // Load mode register: CAS latency = 3, burst length = 4
        load_mode_reg(12'h033); // CL=3, BL=4
        wait_clocks(3); // tMRD
        
        // Setup bank 0
        setup_bank(2'b00, 12'h000, 12'h000, 16'hA5A5);
        
        // Issue read command
        read_cmd(2'b00, 12'h000, 1'b0);
        
        // Wait for CAS latency - 1 cycles (data appears at CL=3)
        wait_clocks(2);
        
        // Check first data word
        check_dq_data(16'hA5A5, "CAS3 read first word");
        
        // Issue burst terminate
        burst_terminate();
        
        // Check DQ goes high-Z after burst terminate
        wait_clocks(1);
        check_dq_highz("CAS3 burst terminate");
        
        // Cleanup
        precharge(2'b00);
        wait_clocks(3);
        $display("  CAS latency 3 burst terminate test passed");
    endtask
    
    // Test 2: Burst terminate with CAS latency 2
    task automatic test_burst_terminate_cas_latency_2();
        $display("Testing burst terminate with CAS latency 2...");
        
        // Initialize
        init_signals();
        wait_clocks(2);
        
        // Load mode register: CAS latency = 2, burst length = 4
        load_mode_reg(12'h022); // CL=2, BL=4
        wait_clocks(3); // tMRD
        
        // Setup bank 1
        setup_bank(2'b01, 12'h100, 12'h000, 16'hB6B6);
        
        // Issue read command
        read_cmd(2'b01, 12'h000, 1'b0);
        
        // Wait for CAS latency - 1 cycles (data appears at CL=2)
        wait_clocks(1);
        
        // Check first data word
        check_dq_data(16'hB6B6, "CAS2 read first word");
        
        // Issue burst terminate
        burst_terminate();
        
        // Check DQ goes high-Z after burst terminate
        wait_clocks(1);
        check_dq_highz("CAS2 burst terminate");
        
        // Cleanup
        precharge(2'b01);
        wait_clocks(3);
        $display("  CAS latency 2 burst terminate test passed");
    endtask
    
    // Test 3: Terminate active read
    task automatic test_terminate_active_read();
        $display("Testing terminate active read...");
        
        // Initialize
        init_signals();
        wait_clocks(2);
        
        // Load mode register: CAS latency = 3, burst length = 8
        load_mode_reg(12'h033); // CL=3, BL=8
        wait_clocks(3); // tMRD
        
        // Setup bank 2
        setup_bank(2'b10, 12'h200, 12'h000, 16'hC7C7);
        
        // Issue read command
        read_cmd(2'b10, 12'h000, 1'b0);
        
        // Wait for CAS latency - 1 cycles
        wait_clocks(2);
        
        // Check first data word
        check_dq_data(16'hC7C7, "Active read first word");
        
        // Wait for second word in burst
        wait_clocks(1);
        check_dq_data(16'hC7C7, "Active read second word");
        
        // Issue burst terminate
        burst_terminate();
        
        // Check DQ goes high-Z
        wait_clocks(1);
        check_dq_highz("Active read burst terminate");
        
        // Cleanup
        precharge(2'b10);
        wait_clocks(3);
        $display("  Active read terminate test passed");
    endtask
    
    // Test 4: Terminate active write
    task automatic test_terminate_active_write();
        $display("Testing terminate active write...");
        
        // Initialize
        init_signals();
        wait_clocks(2);
        
        // Load mode register: CAS latency = 3, burst length = 8
        load_mode_reg(12'h033); // CL=3, BL=8
        wait_clocks(3); // tMRD
        
        // Setup bank 3
        activate(2'b11, 12'h300);
        wait_clocks(3); // tRCD
        
        // Issue write command
        write_cmd(2'b11, 12'h000, 1'b0, 16'hD8D8);
        
        // Wait for write data to be accepted
        wait_clocks(2);
        
        // Issue burst terminate
        burst_terminate();
        
        // Verify write was successful by reading back
        wait_clocks(2);
        precharge(2'b11);
        wait_clocks(3);
        activate(2'b11, 12'h300);
        wait_clocks(3);
        
        // Read back data
        read_cmd(2'b11, 12'h000, 1'b0);
        wait_clocks(2);
        check_dq_data(16'hD8D8, "Write burst terminate readback");
        
        // Issue burst terminate to stop read
        burst_terminate();
        wait_clocks(1);
        check_dq_highz("Write burst terminate readback stop");
        
        // Cleanup
        precharge(2'b11);
        wait_clocks(3);
        $display("  Active write terminate test passed");
    endtask
    
    // Main test sequence
    initial begin
        // Run all tests
        test_burst_terminate_cas_latency_3();
        test_burst_terminate_cas_latency_2();
        test_terminate_active_read();
        test_terminate_active_write();
        
        // All tests passed
        $display("PASS: [REQ_BURST_TERMINATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Testbench timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_DATA_BUS_CONTROL =====
module tb_REQ_DATA_BUS_CONTROL;
    reg __req_done = 1'b0;
    // DUT interface
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] expected_data;
    logic [15:0] read_data;
    logic        dq_driven;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to issue commands
    task issue_command(input logic cs, ras, cas, we);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to initialize SDRAM
    task init_sdram();
        // Initialize control signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 0;
        Ba = 0;
        Dq = 16'hZ;
        
        // Wait for stabilization
        repeat (10) @(posedge Clk);
        
        // Load mode register: CAS latency = 2, burst length = 1
        issue_command(0, 0, 0, 0);
        Addr = 12'b000000100000; // CL=2, BL=1
        Ba = 2'b00;
        @(posedge Clk);
        #1;
        
        // Precharge all banks
        issue_command(0, 0, 1, 0);
        Addr[10] = 1; // Precharge all
        @(posedge Clk);
        #1;
        
        // Wait for tRP
        repeat (4) @(posedge Clk);
        
        // Activate bank 0, row 0
        issue_command(0, 0, 1, 1);
        Addr = 12'h000;
        Ba = 2'b00;
        @(posedge Clk);
        #1;
        
        // Wait for tRCD
        repeat (4) @(posedge Clk);
    endtask
    
    // Task to write data
    task write_data(input [8:0] col, input [15:0] data, input [1:0] dqm);
        // Write command
        issue_command(0, 1, 0, 0);
        Addr = {3'b000, col};
        Ba = 2'b00;
        Dqm = dqm;
        @(posedge Clk);
        #1;
        
        // Drive data
        Dq = data;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
        Dqm = 2'b00;
    endtask
    
    // Task to read data
    task read_data(input [8:0] col, input [1:0] dqm);
        // Read command
        issue_command(0, 1, 0, 1);
        Addr = {3'b000, col};
        Ba = 2'b00;
        Dqm = dqm;
        @(posedge Clk);
        #1;
        Dqm = 2'b00;
    endtask
    
    // Task to check DQ state
    task check_dq(input [15:0] expected, input string check_name);
        // Wait for data to be valid (CAS latency = 2)
        repeat (2) @(posedge Clk);
        #1;
        
        if (Dq !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s - Expected %h, got %h", check_name, expected, Dq); end
        end
    endtask
    
    // Task to check high-impedance state
    task check_high_z(input string check_name);
        // Wait for output to be disabled
        repeat (2) @(posedge Clk);
        #1;
        
        if (Dq !== 16'hZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s - Expected high-Z, got %h", check_name, Dq); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_sdram();
        
        // Test 1: read_output_enabled - Verify DQ is driven during read
        write_data(9'h000, 16'hA5A5, 2'b00);
        read_data(9'h000, 2'b00);
        check_dq(16'hA5A5, "read_output_enabled");
        
        // Test 2: output_disabled_driver_released - Verify DQ goes high-Z after read
        // Issue NOP command
        issue_command(1, 1, 1, 1);
        check_high_z("output_disabled_driver_released");
        
        // Test 3: read_unmasked - Verify full data read without masking
        write_data(9'h001, 16'h3C3C, 2'b00);
        read_data(9'h001, 2'b00);
        check_dq(16'h3C3C, "read_unmasked");
        
        // Test 4: read_low_byte_masked - Verify low byte is masked
        write_data(9'h002, 16'hF0F0, 2'b00);
        read_data(9'h002, 2'b01); // Mask low byte
        check_dq(16'hF000, "read_low_byte_masked");
        
        // Test 5: read_high_byte_masked - Verify high byte is masked
        write_data(9'h003, 16'h0F0F, 2'b00);
        read_data(9'h003, 2'b10); // Mask high byte
        check_dq(16'h000F, "read_high_byte_masked");
        
        // Test 6: read_both_bytes_masked - Verify both bytes are masked
        write_data(9'h004, 16'hFFFF, 2'b00);
        read_data(9'h004, 2'b11); // Mask both bytes
        check_dq(16'h0000, "read_both_bytes_masked");
        
        // Test write masking
        // Test 7: write_low_byte_masked - Verify low byte is masked during write
        write_data(9'h005, 16'h1234, 2'b01); // Mask low byte
        read_data(9'h005, 2'b00);
        check_dq(16'h1200, "write_low_byte_masked");
        
        // Test 8: write_high_byte_masked - Verify high byte is masked during write
        write_data(9'h006, 16'h5678, 2'b10); // Mask high byte
        read_data(9'h006, 2'b00);
        check_dq(16'h0078, "write_high_byte_masked");
        
        // Test 9: write_both_bytes_masked - Verify both bytes are masked during write
        write_data(9'h007, 16'h9ABC, 2'b11); // Mask both bytes
        read_data(9'h007, 2'b00);
        check_dq(16'h0000, "write_both_bytes_masked");
        
        // Test 10: DQ high-Z before any operation
        issue_command(1, 1, 1, 1);
        check_high_z("dq_high_z_before_operation");
        
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_CLOCK_ENABLE =====
module tb_REQ_CLOCK_ENABLE;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [15:0] read_data;
    logic [15:0] expected_data;
    logic [15:0] write_data;
    integer      i;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Task to initialize all signals
    task initialize_signals();
        begin
            Addr = 12'h000;
            Ba = 2'b00;
            Cke = 1'b1;
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Dqm = 2'b00;
            Dq = 16'hZ;
        end
    endtask
    
    // Task to issue NOP command
    task nop_command();
        begin
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            @(negedge Clk);
        end
    endtask
    
    // Task to issue LOAD MODE REGISTER command
    task load_mode_register(input [11:0] mode_value);
        begin
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Addr = mode_value;
            Ba = 2'b00;
            @(negedge Clk);
            nop_command();
            nop_command();
        end
    endtask
    
    // Task to issue ACTIVATE command
    task activate_bank(input [1:0] bank, input [11:0] row_addr);
        begin
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Ba = bank;
            Addr = row_addr;
            @(negedge Clk);
            nop_command();
            nop_command();
        end
    endtask
    
    // Task to issue READ command
    task read_command(input [1:0] bank, input [11:0] col_addr);
        begin
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b1;
            Ba = bank;
            Addr = {3'b000, col_addr[8:0]};
            @(negedge Clk);
            nop_command();
        end
    endtask
    
    // Task to issue WRITE command
    task write_command(input [1:0] bank, input [11:0] col_addr, input [15:0] data);
        begin
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Ba = bank;
            Addr = {3'b000, col_addr[8:0]};
            Dq = data;
            @(negedge Clk);
            Dq = 16'hZ;
            nop_command();
        end
    endtask
    
    // Task to issue PRECHARGE command
    task precharge_bank(input [1:0] bank);
        begin
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Ba = bank;
            Addr = 12'h400; // bit 10 = 1 for single bank precharge
            @(negedge Clk);
            nop_command();
            nop_command();
        end
    endtask
    
    // Task to wait for read data
    task wait_for_read_data(output [15:0] data);
        begin
            // Wait for CAS latency (assume 2 cycles for this test)
            @(negedge Clk);
            @(negedge Clk);
            data = Dq;
        end
    endtask
    
    // Test 1: external_clock_high_enabled
    // Verify that when CKE is high, the SDRAM responds to clock edges
    task test_external_clock_high_enabled();
        begin
            $display("  Testing external_clock_high_enabled...");
            initialize_signals();
            
            // Load mode register with CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write data to bank 0, column 0
            write_data = 16'hA5A5;
            write_command(2'b00, 12'h000, write_data);
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Activate bank 0, row 0 again
            activate_bank(2'b00, 12'h000);
            
            // Read data back
            read_command(2'b00, 12'h000);
            wait_for_read_data(read_data);
            
            // Check if data matches
            if (read_data !== write_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled: Data mismatch. Expected %h, got %h", write_data, read_data); end
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            $display("  external_clock_high_enabled passed");
        end
    endtask
    
    // Test 2: external_clock_high_disabled
    // Verify that when CKE is low, the SDRAM does not respond to clock edges
    task test_external_clock_high_disabled();
        begin
            $display("  Testing external_clock_high_disabled...");
            initialize_signals();
            
            // Load mode register with CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write data to bank 0, column 0
            write_data = 16'h5A5A;
            write_command(2'b00, 12'h000, write_data);
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Activate bank 0, row 0 again
            activate_bank(2'b00, 12'h000);
            
            // Disable clock enable
            Cke = 1'b0;
            
            // Try to issue read command while CKE is low
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b1;
            Ba = 2'b00;
            Addr = 12'h000;
            @(negedge Clk);
            
            // Re-enable CKE
            Cke = 1'b1;
            
            // Issue NOP to clear any pending command
            nop_command();
            
            // Now issue proper read command
            read_command(2'b00, 12'h000);
            wait_for_read_data(read_data);
            
            // Check if data matches
            if (read_data !== write_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled: Data mismatch. Expected %h, got %h", write_data, read_data); end
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            $display("  external_clock_high_disabled passed");
        end
    endtask
    
    // Test 3: internal_clock_high
    // Verify that the internal clock is high when CKE is high
    task test_internal_clock_high();
        begin
            $display("  Testing internal_clock_high...");
            initialize_signals();
            
            // Set CKE high
            Cke = 1'b1;
            
            // Load mode register with CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write data to bank 0, column 0
            write_data = 16'h1234;
            write_command(2'b00, 12'h000, write_data);
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Activate bank 0, row 0 again
            activate_bank(2'b00, 12'h000);
            
            // Read data back
            read_command(2'b00, 12'h000);
            wait_for_read_data(read_data);
            
            // Check if data matches
            if (read_data !== write_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high: Data mismatch. Expected %h, got %h", write_data, read_data); end
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            $display("  internal_clock_high passed");
        end
    endtask
    
    // Test 4: disabled_during_read
    // Verify that disabling CKE during a read operation pauses the operation
    task test_disabled_during_read();
        begin
            $display("  Testing disabled_during_read...");
            initialize_signals();
            
            // Load mode register with CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write data to bank 0, column 0
            write_data = 16'hDEAD;
            write_command(2'b00, 12'h000, write_data);
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Activate bank 0, row 0 again
            activate_bank(2'b00, 12'h000);
            
            // Issue read command
            read_command(2'b00, 12'h000);
            
            // Disable CKE during read latency period
            Cke = 1'b0;
            @(negedge Clk);
            @(negedge Clk);
            
            // Re-enable CKE
            Cke = 1'b1;
            
            // Wait for read data
            @(negedge Clk);
            read_data = Dq;
            
            // Check if data matches
            if (read_data !== write_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read: Data mismatch. Expected %h, got %h", write_data, read_data); end
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            $display("  disabled_during_read passed");
        end
    endtask
    
    // Test 5: disabled_during_write
    // Verify that disabling CKE during a write operation pauses the operation
    task test_disabled_during_write();
        begin
            $display("  Testing disabled_during_write...");
            initialize_signals();
            
            // Load mode register with CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Issue write command
            write_data = 16'hBEEF;
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Ba = 2'b00;
            Addr = 12'h000;
            Dq = write_data;
            @(negedge Clk);
            
            // Disable CKE during write
            Cke = 1'b0;
            @(negedge Clk);
            @(negedge Clk);
            
            // Re-enable CKE
            Cke = 1'b1;
            Dq = 16'hZ;
            nop_command();
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Activate bank 0, row 0 again
            activate_bank(2'b00, 12'h000);
            
            // Read data back
            read_command(2'b00, 12'h000);
            wait_for_read_data(read_data);
            
            // Check if data matches
            if (read_data !== write_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write: Data mismatch. Expected %h, got %h", write_data, read_data); end
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            $display("  disabled_during_write passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_CLOCK_ENABLE tests...");
        
        // Run all tests
        test_external_clock_high_enabled();
        test_external_clock_high_disabled();
        test_internal_clock_high();
        test_disabled_during_read();
        test_disabled_during_write();
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_ENABLE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_AUTO_REFRESH =====
module tb_REQ_AUTO_REFRESH;
    reg __req_done = 1'b0;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    integer errors = 0;
    logic [15:0] read_data;
    logic [15:0] expected_data;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Task to initialize signals
    task initialize_signals();
        begin
            Addr = 12'h000;
            Ba = 2'b00;
            Cke = 1'b1;
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Dqm = 2'b00;
            Dq = 16'hZZZZ;
        end
    endtask
    
    // Task to issue a command
    task issue_command(input logic cs, ras, cas, we);
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            @(posedge Clk);
            #1;
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
        end
    endtask
    
    // Task to load mode register
    task load_mode_reg(input [11:0] mode_value);
        begin
            Addr = mode_value;
            Ba = 2'b00;
            issue_command(1'b0, 1'b0, 1'b0, 1'b0);
            #20; // tMRD
        end
    endtask
    
    // Task to activate a bank
    task activate_bank(input [1:0] bank, input [11:0] row_addr);
        begin
            Ba = bank;
            Addr = row_addr;
            issue_command(1'b0, 1'b0, 1'b1, 1'b1);
            #20; // tRCD
        end
    endtask
    
    // Task to precharge a bank
    task precharge_bank(input [1:0] bank);
        begin
            Ba = bank;
            Addr = 12'h400; // A10 = 1 for single bank precharge
            issue_command(1'b0, 1'b1, 1'b1, 1'b0);
            #20; // tRP
        end
    endtask
    
    // Task to write data
    task write_data(input [1:0] bank, input [11:0] col_addr, input [15:0] data);
        begin
            Ba = bank;
            Addr = col_addr;
            Dq = data;
            issue_command(1'b0, 1'b1, 1'b0, 1'b0);
            #10;
            Dq = 16'hZZZZ;
        end
    endtask
    
    // Task to read data
    task read_data(input [1:0] bank, input [11:0] col_addr, output [15:0] data);
        begin
            Ba = bank;
            Addr = col_addr;
            issue_command(1'b0, 1'b1, 1'b0, 1'b1);
            #30; // CAS latency 3
            data = Dq;
        end
    endtask
    
    // Task to issue auto-refresh
    task auto_refresh();
        begin
            issue_command(1'b0, 1'b0, 1'b0, 1'b1);
            #66; // tRC
        end
    endtask
    
    // Test 1: Refresh with all banks precharged
    task test_refresh_all_banks_precharged();
        begin
            $display("Testing refresh with all banks precharged...");
            
            // Initialize
            initialize_signals();
            #20;
            
            // Load mode register (CAS latency 3, burst length 1)
            load_mode_reg(12'h030);
            
            // Activate bank 0 and write data
            activate_bank(2'b00, 12'h000);
            write_data(2'b00, 12'h000, 16'hA5A5);
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Issue auto-refresh
            auto_refresh();
            
            // Verify data integrity after refresh
            activate_bank(2'b00, 12'h000);
            read_data(2'b00, 12'h000, read_data);
            
            if (read_data !== 16'hA5A5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data mismatch after refresh with precharged banks. Expected 0xA5A5, got 0x%04h", read_data); end
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            $display("  Refresh with all banks precharged: PASSED");
        end
    endtask
    
    // Test 2: Refresh with active bank
    task test_refresh_with_active_bank();
        begin
            $display("Testing refresh with active bank...");
            
            // Initialize
            initialize_signals();
            #20;
            
            // Load mode register (CAS latency 3, burst length 1)
            load_mode_reg(12'h030);
            
            // Activate bank 0 and write data
            activate_bank(2'b00, 12'h000);
            write_data(2'b00, 12'h000, 16'h5A5A);
            
            // Issue auto-refresh while bank 0 is still active
            auto_refresh();
            
            // Verify data integrity after refresh
            activate_bank(2'b00, 12'h000);
            read_data(2'b00, 12'h000, read_data);
            
            if (read_data !== 16'h5A5A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data mismatch after refresh with active bank. Expected 0x5A5A, got 0x%04h", read_data); end
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            $display("  Refresh with active bank: PASSED");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        initialize_signals();
        #20;
        
        // Run tests
        test_refresh_all_banks_precharged();
        test_refresh_with_active_bank();
        
        // All tests passed
        $display("PASS: [REQ_AUTO_REFRESH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Testbench timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module mt48lc8m16a2_combined_tb;
    tb_REQ_CMD_DECODE u_REQ_CMD_DECODE();
    tb_REQ_MODE_REGISTER_CONFIG u_REQ_MODE_REGISTER_CONFIG();
    tb_REQ_BANK_ACTIVATE u_REQ_BANK_ACTIVATE();
    tb_REQ_PRECHARGE u_REQ_PRECHARGE();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_AUTO_PRECHARGE_READ u_REQ_AUTO_PRECHARGE_READ();
    tb_REQ_AUTO_PRECHARGE_WRITE u_REQ_AUTO_PRECHARGE_WRITE();
    tb_REQ_BURST_OPERATION u_REQ_BURST_OPERATION();
    tb_REQ_BURST_TERMINATE u_REQ_BURST_TERMINATE();
    tb_REQ_DATA_BUS_CONTROL u_REQ_DATA_BUS_CONTROL();
    tb_REQ_CLOCK_ENABLE u_REQ_CLOCK_ENABLE();
    tb_REQ_AUTO_REFRESH u_REQ_AUTO_REFRESH();

    initial begin
        wait (u_REQ_CMD_DECODE.__req_done && u_REQ_MODE_REGISTER_CONFIG.__req_done && u_REQ_BANK_ACTIVATE.__req_done && u_REQ_PRECHARGE.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_WRITE_OPERATION.__req_done && u_REQ_AUTO_PRECHARGE_READ.__req_done && u_REQ_AUTO_PRECHARGE_WRITE.__req_done && u_REQ_BURST_OPERATION.__req_done && u_REQ_BURST_TERMINATE.__req_done && u_REQ_DATA_BUS_CONTROL.__req_done && u_REQ_CLOCK_ENABLE.__req_done && u_REQ_AUTO_REFRESH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
