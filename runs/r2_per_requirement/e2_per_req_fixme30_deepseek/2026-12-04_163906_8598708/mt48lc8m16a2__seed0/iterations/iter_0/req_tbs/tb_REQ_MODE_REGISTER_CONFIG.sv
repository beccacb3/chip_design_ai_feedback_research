`timescale 1ns/1ps

module tb_REQ_MODE_REGISTER_CONFIG;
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
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Mode register mismatch. Expected: %h, Got: %h", 
                       test_name, expected_mode, dut.Mode_reg);
            end
            
            // Check derived signals
            case (expected_mode[2:0])
                3'b000: begin
                    if (dut.Burst_length !== 1) 
                        $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst length should be 1", test_name);
                end
                3'b001: begin
                    if (dut.Burst_length !== 2) 
                        $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst length should be 2", test_name);
                end
                3'b010: begin
                    if (dut.Burst_length !== 4) 
                        $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst length should be 4", test_name);
                end
                3'b011: begin
                    if (dut.Burst_length !== 8) 
                        $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst length should be 8", test_name);
                end
                default: begin
                    $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Invalid burst length code", test_name);
                end
            endcase
            
            // Check CAS latency
            case (expected_mode[6:4])
                3'b010: begin
                    if (dut.Cas_latency !== 2) 
                        $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - CAS latency should be 2", test_name);
                end
                3'b011: begin
                    if (dut.Cas_latency !== 3) 
                        $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - CAS latency should be 3", test_name);
                end
                default: begin
                    $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Invalid CAS latency code", test_name);
                end
            endcase
            
            // Check burst type
            if (expected_mode[3] == 0) begin
                if (dut.Burst_type !== 0) 
                    $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst type should be sequential", test_name);
            end else begin
                if (dut.Burst_type !== 1) 
                    $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst type should be interleaved", test_name);
            end
            
            // Check write burst mode
            if (expected_mode[9] == 0) begin
                if (dut.Write_burst_mode !== 0) 
                    $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Write burst mode should be programmed length", test_name);
            end else begin
                if (dut.Write_burst_mode !== 1) 
                    $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Write burst mode should be single location", test_name);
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
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Mode register updated while bank active");
        end
        test_count++;
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] mode_register_not_loaded_when_bank_active - PASSED");
        
        // Summary
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] Total tests passed: %0d", test_count);
        $display("PASS: [REQ_MODE_REGISTER_CONFIG]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Simulation timeout");
    end

endmodule
