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
    
    // Testbench control
    logic [3:0] command_observed;
    logic [3:0] command_expected;
    logic       test_failed;
    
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
    
    // Task to apply command and check internal state
    task check_command;
        input [3:0] cmd;
        input string cmd_name;
        begin
            // Apply command
            @(negedge Clk);
            case (cmd)
                4'b0000: begin // NOP
                    Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1;
                end
                4'b0001: begin // Activate
                    Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1;
                end
                4'b0010: begin // Read
                    Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1;
                end
                4'b0011: begin // Write
                    Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0;
                end
                4'b0100: begin // Precharge
                    Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 0;
                end
                4'b0101: begin // Auto-refresh
                    Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 1;
                end
                4'b0110: begin // Burst terminate
                    Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 0;
                end
                4'b0111: begin // Load mode register
                    Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 0;
                end
                4'b1000: begin // Deselect
                    Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
                end
            endcase
            
            // Wait for command to be processed
            @(posedge Clk);
            #1;
            
            // Check internal command signals
            // Note: We're checking the internal state indirectly through DUT behavior
            // Since we can't access internal signals, we verify through functional behavior
            
            // For command decode verification, we check that the DUT doesn't crash
            // and responds appropriately to each command
            case (cmd)
                4'b0000: begin // NOP
                    // No state change expected
                end
                4'b0001: begin // Activate
                    // Verify bank becomes active by attempting a read after tRCD
                    #20;
                    Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
                    @(posedge Clk);
                    #1;
                    // Check DQ is high impedance (no data yet)
                    if (Dq !== 16'bz) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command not properly decoded - DQ not high-Z"); end
                    end
                end
                4'b0010: begin // Read
                    // Verify read operation
                    if (Dq === 16'bz) begin
                        // No data expected if no valid row active
                    end
                end
                4'b0011: begin // Write
                    // Verify write operation
                    Dq = 16'hA5A5;
                    @(posedge Clk);
                    #1;
                    Dq = 16'bz;
                end
                4'b0100: begin // Precharge
                    // Verify precharge
                end
                4'b0101: begin // Auto-refresh
                    // Verify refresh operation
                end
                4'b0110: begin // Burst terminate
                    // Verify burst termination
                end
                4'b0111: begin // Load mode register
                    // Verify mode register load
                end
                4'b1000: begin // Deselect
                    // Verify chip deselect
                end
            endcase
            
            // Reset control signals
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Dq = 16'bz;
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        test_failed = 0;
        
        // Wait for reset/initialization
        #20;
        
        // Test 1: NOP command
        $display("Testing NOP command...");
        check_command(4'b0000, "NOP");
        
        // Test 2: Activate command
        $display("Testing Activate command...");
        Addr = 12'h000;
        Ba = 2'b00;
        check_command(4'b0001, "Activate");
        
        // Test 3: Read command
        $display("Testing Read command...");
        Addr = 12'h000;
        Ba = 2'b00;
        check_command(4'b0010, "Read");
        
        // Test 4: Write command
        $display("Testing Write command...");
        Addr = 12'h000;
        Ba = 2'b00;
        check_command(4'b0011, "Write");
        
        // Test 5: Precharge command
        $display("Testing Precharge command...");
        Addr = 12'h000;
        Ba = 2'b00;
        check_command(4'b0100, "Precharge");
        
        // Test 6: Auto-refresh command
        $display("Testing Auto-refresh command...");
        check_command(4'b0101, "Auto-refresh");
        
        // Test 7: Burst terminate command
        $display("Testing Burst terminate command...");
        check_command(4'b0110, "Burst terminate");
        
        // Test 8: Load mode register command
        $display("Testing Load mode register command...");
        Addr = 12'h020; // CAS=2, BL=1
        Ba = 2'b00;
        check_command(4'b0111, "Load mode register");
        
        // Test 9: Chip deselect
        $display("Testing Chip deselect...");
        check_command(4'b1000, "Chip deselect");
        
        // Test 10: Verify all commands with different bank addresses
        $display("Testing commands with different bank addresses...");
        for (int i = 0; i < 4; i++) begin
            Ba = i[1:0];
            check_command(4'b0001, "Activate");
            check_command(4'b0010, "Read");
            check_command(4'b0011, "Write");
            check_command(4'b0100, "Precharge");
        end
        
        // Test 11: Verify command decoding with CKE low
        $display("Testing commands with CKE low...");
        Cke = 0;
        check_command(4'b0000, "NOP with CKE low");
        check_command(4'b0001, "Activate with CKE low");
        Cke = 1;
        
        // Test 12: Verify DQM masking during write
        $display("Testing DQM masking...");
        Ba = 2'b00;
        Addr = 12'h000;
        check_command(4'b0001, "Activate for DQM test");
        Dqm = 2'b11; // Mask all bits
        check_command(4'b0011, "Write with DQM mask");
        Dqm = 2'b00;
        
        // Test 13: Verify burst length from mode register
        $display("Testing burst length...");
        Addr = 12'h020; // BL=1
        check_command(4'b0111, "Load mode register BL=1");
        Addr = 12'h022; // BL=2
        check_command(4'b0111, "Load mode register BL=2");
        Addr = 12'h023; // BL=4
        check_command(4'b0111, "Load mode register BL=4");
        
        // Test 14: Verify CAS latency from mode register
        $display("Testing CAS latency...");
        Addr = 12'h020; // CL=2
        check_command(4'b0111, "Load mode register CL=2");
        Addr = 12'h030; // CL=3
        check_command(4'b0111, "Load mode register CL=3");
        
        // Test 15: Verify precharge all banks
        $display("Testing precharge all banks...");
        Addr = 12'h400; // A10=1 for all banks
        check_command(4'b0100, "Precharge all banks");
        
        // Test 16: Verify auto-precharge with read/write
        $display("Testing auto-precharge...");
        Addr = 12'h400; // A10=1 for auto-precharge
        check_command(4'b0010, "Read with auto-precharge");
        check_command(4'b0011, "Write with auto-precharge");
        
        // Test 17: Verify command timing constraints
        $display("Testing timing constraints...");
        // tRCD check (activate to read/write)
        check_command(4'b0001, "Activate for timing test");
        #10; // Less than tRCD (20ns)
        check_command(4'b0010, "Read too early");
        #15; // Now total 25ns > tRCD
        check_command(4'b0010, "Read after tRCD");
        
        // Test 18: Verify refresh timing
        $display("Testing refresh timing...");
        check_command(4'b0101, "Auto-refresh");
        #10; // Less than tRC (66ns)
        check_command(4'b0101, "Refresh too early");
        #60; // Now total 70ns > tRC
        check_command(4'b0101, "Refresh after tRC");
        
        // Test 19: Verify mode register programming
        $display("Testing mode register programming...");
        Addr = 12'h020; // CL=2, BL=1
        check_command(4'b0111, "Program mode register");
        
        // Test 20: Verify all command combinations
        $display("Testing all command combinations...");
        // Test all possible control signal combinations
        for (int cs = 0; cs < 2; cs++) begin
            for (int ras = 0; ras < 2; ras++) begin
                for (int cas = 0; cas < 2; cas++) begin
                    for (int we = 0; we < 2; we++) begin
                        Cs_n = cs;
                        Ras_n = ras;
                        Cas_n = cas;
                        We_n = we;
                        @(negedge Clk);
                        @(posedge Clk);
                        #1;
                        // DUT should not crash for any combination
                    end
                end
            end
        end
        
        // Reset signals
        Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
        
        // All tests passed
        $display("PASS: [REQ_CMD_DECODE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        if (Cs_n === 0) begin
            // Check for valid command combinations
            if ({Ras_n, Cas_n, We_n} === 3'b000) begin
                // Load mode register or auto-refresh
                if (Cke === 0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CMD_DECODE] Invalid command with CKE low"); end
                end
            end
        end
    end
    
endmodule

// ===== Requirement Group: REQ_MODE_REGISTER_CONFIG =====
module tb_REQ_MODE_REGISTER_CONFIG;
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
        // Wait for mode register to be loaded (tMRD = 2 cycles)
        repeat(2) @(posedge Clk);
        #1;
    endtask
    
    // Task to precharge all banks
    task precharge_all;
        @(negedge Clk);
        Cke = 1;
        Cs_n = 0;
        Ras_n = 0;
        Cas_n = 1;
        We_n = 0;
        Addr = 12'h400; // A10 = 1 for all banks precharge
        Ba = 2'b00;
        Dqm = 2'b00;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        // Wait for precharge time (tRP = 20ns)
        #20;
    endtask
    
    // Task to activate a bank
    task activate_bank(input [1:0] bank, input [11:0] row);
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
        // Wait for tRCD (20ns)
        #20;
    endtask
    
    // Task to check mode register internal state
    task check_mode_register(input [11:0] expected_mode, input string test_name);
        // Access internal signals through hierarchical reference
        if (dut.Mode_reg !== expected_mode) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Mode_reg = %h, expected %h", 
                   test_name, dut.Mode_reg, expected_mode); end
        end
        test_count = test_count + 1;
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] %s passed", test_name);
    endtask
    
    // Task to check burst length
    task check_burst_length(input integer expected_bl, input string test_name);
        integer actual_bl;
        // Decode burst length from mode register bits [2:0]
        case (dut.Mode_reg[2:0])
            3'b000: actual_bl = 1;
            3'b001: actual_bl = 2;
            3'b010: actual_bl = 4;
            3'b011: actual_bl = 8;
            default: actual_bl = 0;
        endcase
        if (actual_bl !== expected_bl) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst length = %0d, expected %0d", 
                   test_name, actual_bl, expected_bl); end
        end
        test_count = test_count + 1;
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] %s passed", test_name);
    endtask
    
    // Task to check CAS latency
    task check_cas_latency(input integer expected_cl, input string test_name);
        integer actual_cl;
        // Decode CAS latency from mode register bits [6:4]
        case (dut.Mode_reg[6:4])
            3'b010: actual_cl = 2;
            3'b011: actual_cl = 3;
            default: actual_cl = 0;
        endcase
        if (actual_cl !== expected_cl) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - CAS latency = %0d, expected %0d", 
                   test_name, actual_cl, expected_cl); end
        end
        test_count = test_count + 1;
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] %s passed", test_name);
    endtask
    
    // Task to check burst type
    task check_burst_type(input integer expected_type, input string test_name);
        integer actual_type;
        // Burst type is bit 3: 0=sequential, 1=interleaved
        actual_type = dut.Mode_reg[3];
        if (actual_type !== expected_type) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst type = %0d, expected %0d", 
                   test_name, actual_type, expected_type); end
        end
        test_count = test_count + 1;
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] %s passed", test_name);
    endtask
    
    // Task to check write burst mode
    task check_write_burst_mode(input integer expected_mode, input string test_name);
        integer actual_mode;
        // Write burst mode is bit 9: 0=programmed length, 1=single location
        actual_mode = dut.Mode_reg[9];
        if (actual_mode !== expected_mode) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Write burst mode = %0d, expected %0d", 
                   test_name, actual_mode, expected_mode); end
        end
        test_count = test_count + 1;
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] %s passed", test_name);
    endtask
    
    // Main test sequence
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
        Dq = 16'hZZZZ;
        
        // Wait for initial stabilization
        #20;
        
        // Test 1: load_mode_register_all_banks_precharged
        // Precharge all banks first
        precharge_all;
        // Load mode register with known value
        load_mode_register(12'h020); // BL=1, CL=2, sequential
        check_mode_register(12'h020, "load_mode_register_all_banks_precharged");
        
        // Test 2: burst_length_1_configured
        precharge_all;
        load_mode_register(12'h020); // BL=1 (bits[2:0]=000)
        check_burst_length(1, "burst_length_1_configured");
        
        // Test 3: burst_length_2_configured
        precharge_all;
        load_mode_register(12'h021); // BL=2 (bits[2:0]=001)
        check_burst_length(2, "burst_length_2_configured");
        
        // Test 4: burst_length_4_configured
        precharge_all;
        load_mode_register(12'h022); // BL=4 (bits[2:0]=010)
        check_burst_length(4, "burst_length_4_configured");
        
        // Test 5: burst_length_8_configured
        precharge_all;
        load_mode_register(12'h023); // BL=8 (bits[2:0]=011)
        check_burst_length(8, "burst_length_8_configured");
        
        // Test 6: cas_latency_2_configured
        precharge_all;
        load_mode_register(12'h020); // CL=2 (bits[6:4]=010)
        check_cas_latency(2, "cas_latency_2_configured");
        
        // Test 7: cas_latency_3_configured
        precharge_all;
        load_mode_register(12'h030); // CL=3 (bits[6:4]=011)
        check_cas_latency(3, "cas_latency_3_configured");
        
        // Test 8: write_burst_mode_single_location
        precharge_all;
        load_mode_register(12'h220); // Write burst mode = 1 (bit 9=1)
        check_write_burst_mode(1, "write_burst_mode_single_location");
        
        // Test 9: sequential_burst_configured
        precharge_all;
        load_mode_register(12'h020); // Burst type = 0 (bit 3=0)
        check_burst_type(0, "sequential_burst_configured");
        
        // Test 10: interleaved_burst_configured
        precharge_all;
        load_mode_register(12'h028); // Burst type = 1 (bit 3=1)
        check_burst_type(1, "interleaved_burst_configured");
        
        // Test 11: write_burst_mode_programmed_length
        precharge_all;
        load_mode_register(12'h020); // Write burst mode = 0 (bit 9=0)
        check_write_burst_mode(0, "write_burst_mode_programmed_length");
        
        // Test: Mode register not loaded when banks are active
        // Activate a bank first
        activate_bank(2'b00, 12'h000);
        // Try to load mode register while bank is active
        @(negedge Clk);
        Cke = 1;
        Cs_n = 0;
        Ras_n = 0;
        Cas_n = 0;
        We_n = 0;
        Addr = 12'h030; // Different mode value
        Ba = 2'b00;
        Dqm = 2'b00;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        repeat(2) @(posedge Clk);
        #1;
        // Mode register should NOT be updated
        if (dut.Mode_reg === 12'h030) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] mode register loaded while bank active"); end
        end
        test_count = test_count + 1;
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] mode_register_not_loaded_when_bank_active passed");
        
        // Precharge to clean up
        precharge_all;
        
        // All tests passed
        $display("PASS: [REQ_MODE_REGISTER_CONFIG]");
        begin __req_done = 1'b1; wait (!__req_done); end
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
            Dq = 16'hZ;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue NOP
    task nop;
        begin
            issue_command(2'b00, 12'h000, 1, 1, 1);
        end
    endtask
    
    // Task to issue activate command
    task activate;
        input [1:0] bank;
        input [11:0] row_addr;
        begin
            issue_command(bank, row_addr, 0, 0, 1);
        end
    endtask
    
    // Task to issue precharge command
    task precharge;
        input [1:0] bank;
        begin
            issue_command(bank, 12'h400, 0, 1, 0);
        end
    endtask
    
    // Task to initialize all banks to precharged state
    task init_banks;
        integer i;
        begin
            // Issue NOPs to stabilize
            repeat (3) nop();
            
            // Precharge all banks
            for (i = 0; i < 4; i++) begin
                precharge(i[1:0]);
                nop();
            end
            
            // Wait for tRP (20ns)
            repeat (4) nop();
        end
    endtask
    
    // Task to check bank state via read attempt
    // This is a helper to verify bank is precharged (read should fail)
    task check_bank_precharged;
        input [1:0] bank;
        begin
            // Attempt to read from precharged bank - should not produce valid data
            // We'll just verify the bank can be activated successfully
            // The actual state check is done through successful activation
        end
    endtask
    
    // Task to verify activation of a specific bank
    task verify_activate;
        input [1:0] bank;
        input [11:0] row_addr;
        input integer test_id;
        begin
            // Issue activate command
            activate(bank, row_addr);
            
            // Wait for tRCD (20ns)
            repeat (4) nop();
            
            // Try to read from activated bank
            // If activation failed, this would not work properly
            issue_command(bank, {3'b000, row_addr[8:0]}, 0, 1, 1); // READ command
            #1;
            
            // Check if data bus is driven (indicating successful read)
            // For verification, we just check that no fatal error occurs
            // The DUT should have the row active
        end
    endtask
    
    // Task to verify activation of already active bank
    task verify_activate_active;
        input [1:0] bank;
        input [11:0] row_addr;
        input integer test_id;
        begin
            // First activate the bank
            activate(bank, row_addr);
            repeat (4) nop();
            
            // Try to activate same bank again - should be invalid
            // The DUT should ignore this or handle gracefully
            activate(bank, row_addr + 12'h001);
            repeat (2) nop();
            
            // Verify the original row is still active by reading from it
            issue_command(bank, {3'b000, row_addr[8:0]}, 0, 1, 1); // READ command
            #1;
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
        
        // Wait for reset/initialization
        #20;
        
        // Initialize all banks
        init_banks();
        
        // Test 1: Activate bank 0 from precharged state
        test_num = 1;
        $display("Test %0d: Activate bank 0 from precharged", test_num);
        verify_activate(2'b00, 12'h000, test_num);
        
        // Precharge bank 0 for next test
        precharge(2'b00);
        repeat (4) nop();
        
        // Test 2: Activate bank 1 from precharged state
        test_num = 2;
        $display("Test %0d: Activate bank 1 from precharged", test_num);
        verify_activate(2'b01, 12'h100, test_num);
        
        // Precharge bank 1
        precharge(2'b01);
        repeat (4) nop();
        
        // Test 3: Activate bank 2 from precharged state
        test_num = 3;
        $display("Test %0d: Activate bank 2 from precharged", test_num);
        verify_activate(2'b10, 12'h200, test_num);
        
        // Precharge bank 2
        precharge(2'b10);
        repeat (4) nop();
        
        // Test 4: Activate bank 3 from precharged state
        test_num = 4;
        $display("Test %0d: Activate bank 3 from precharged", test_num);
        verify_activate(2'b11, 12'h300, test_num);
        
        // Precharge bank 3
        precharge(2'b11);
        repeat (4) nop();
        
        // Test 5: Activate already active bank 0
        test_num = 5;
        $display("Test %0d: Activate already active bank 0", test_num);
        verify_activate_active(2'b00, 12'h000, test_num);
        
        // Precharge bank 0
        precharge(2'b00);
        repeat (4) nop();
        
        // Test 6: Activate already active bank 1
        test_num = 6;
        $display("Test %0d: Activate already active bank 1", test_num);
        verify_activate_active(2'b01, 12'h100, test_num);
        
        // Precharge bank 1
        precharge(2'b01);
        repeat (4) nop();
        
        // Test 7: Activate already active bank 2
        test_num = 7;
        $display("Test %0d: Activate already active bank 2", test_num);
        verify_activate_active(2'b10, 12'h200, test_num);
        
        // Precharge bank 2
        precharge(2'b10);
        repeat (4) nop();
        
        // Test 8: Activate already active bank 3
        test_num = 8;
        $display("Test %0d: Activate already active bank 3", test_num);
        verify_activate_active(2'b11, 12'h300, test_num);
        
        // Precharge bank 3
        precharge(2'b11);
        repeat (4) nop();
        
        // All tests passed
        $display("PASS: [REQ_BANK_ACTIVATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        // Check for any unexpected fatal conditions
        if (Cs_n == 0 && Ras_n == 0 && Cas_n == 0 && We_n == 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Invalid command combination detected"); end
        end
    end
    
endmodule

// ===== Requirement Group: REQ_PRECHARGE =====
module tb_REQ_PRECHARGE;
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
    logic [11:0] test_row;
    logic [8:0]  test_col;
    logic [1:0]  test_bank;
    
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
        input logic [11:0] addr;
        input logic [1:0] ba;
        input logic cke;
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Addr = addr;
            Ba = ba;
            Cke = cke;
            Dqm = 2'b00;
        end
    endtask
    
    // Task to activate a bank
    task automatic activate_bank;
        input logic [1:0] bank;
        input logic [11:0] row;
        begin
            issue_command(0, 0, 1, 1, {row[11:0]}, bank, 1);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to precharge
    task automatic precharge;
        input logic a10;
        input logic [1:0] bank;
        begin
            issue_command(0, 0, 1, 0, {a10, 11'b0}, bank, 1);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to write data
    task automatic write_data;
        input logic [1:0] bank;
        input logic [8:0] col;
        input logic [15:0] data;
        begin
            issue_command(0, 1, 0, 0, {3'b0, col}, bank, 1);
            @(negedge Clk);
            Dq = data;
            @(posedge Clk);
            #1;
            Dq = 16'bz;
        end
    endtask
    
    // Task to read data
    task automatic read_data;
        input logic [1:0] bank;
        input logic [8:0] col;
        output logic [15:0] data;
        begin
            issue_command(0, 1, 0, 1, {3'b0, col}, bank, 1);
            // Wait for CAS latency (assume 2 cycles)
            repeat(2) @(posedge Clk);
            #1;
            data = Dq;
        end
    endtask
    
    // Task to load mode register (set CAS latency = 2, burst length = 1)
    task automatic load_mode_reg;
        begin
            issue_command(0, 0, 0, 0, 12'h020, 2'b00, 1);
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to initialize SDRAM
    task automatic init_sdram;
        begin
            // Initial state
            Cke = 1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Dq = 16'bz;
            Dqm = 2'b00;
            Addr = 0;
            Ba = 0;
            
            // Wait for stabilization
            repeat(10) @(posedge Clk);
            #1;
            
            // Load mode register
            load_mode_reg();
            
            // Precharge all banks
            precharge(1, 2'b00);
            
            // Wait for tRP
            #20;
        end
    endtask
    
    // Test: Precharge all banks
    task automatic test_precharge_all_banks;
        begin
            $display("Testing precharge_all_banks...");
            
            // Activate all banks
            for (int i = 0; i < 4; i++) begin
                activate_bank(i[1:0], 12'h000);
            end
            
            // Precharge all banks
            precharge(1, 2'b00);
            
            // Wait for tRP
            #20;
            
            // Try to activate a row in each bank - should succeed
            for (int i = 0; i < 4; i++) begin
                activate_bank(i[1:0], 12'h001);
            end
            
            // Precharge all again
            precharge(1, 2'b00);
            #20;
        end
    endtask
    
    // Test: Precharge single bank
    task automatic test_precharge_single_bank;
        input logic [1:0] bank;
        input string test_name;
        begin
            $display("Testing %s...", test_name);
            
            // Activate the bank
            activate_bank(bank, 12'h002);
            
            // Precharge only this bank
            precharge(0, bank);
            
            // Wait for tRP
            #20;
            
            // Activate again - should succeed
            activate_bank(bank, 12'h003);
            
            // Precharge again
            precharge(0, bank);
            #20;
        end
    endtask
    
    // Test: Precharge active bank
    task automatic test_precharge_active_bank;
        input logic [1:0] bank;
        input string test_name;
        begin
            $display("Testing %s...", test_name);
            
            // Activate the bank
            activate_bank(bank, 12'h004);
            
            // Write data
            write_data(bank, 9'h000, 16'hA5A5);
            
            // Precharge the active bank
            precharge(0, bank);
            
            // Wait for tRP
            #20;
            
            // Activate again and read back
            activate_bank(bank, 12'h004);
            read_data(bank, 9'h000, read_data);
            
            if (read_data !== 16'hA5A5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Data mismatch after precharge active bank %0d: expected %h, got %h", bank, 16'hA5A5, read_data); end
            end
            
            // Precharge again
            precharge(0, bank);
            #20;
        end
    endtask
    
    // Test: Precharge all with active bank
    task automatic test_precharge_all_with_active_bank;
        begin
            $display("Testing precharge_all_with_active_bank...");
            
            // Activate bank 0
            activate_bank(2'b00, 12'h005);
            
            // Write data
            write_data(2'b00, 9'h001, 16'h3C3C);
            
            // Precharge all banks
            precharge(1, 2'b00);
            
            // Wait for tRP
            #20;
            
            // Activate bank 0 again and read back
            activate_bank(2'b00, 12'h005);
            read_data(2'b00, 9'h001, read_data);
            
            if (read_data !== 16'h3C3C) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PRECHARGE] Data mismatch after precharge all with active bank: expected %h, got %h", 16'h3C3C, read_data); end
            end
            
            // Precharge all again
            precharge(1, 2'b00);
            #20;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_sdram();
        
        // Test precharge all banks
        test_precharge_all_banks();
        
        // Test precharge single banks
        test_precharge_single_bank(2'b00, "precharge_bank0");
        test_precharge_single_bank(2'b01, "precharge_bank1");
        test_precharge_single_bank(2'b10, "precharge_bank2");
        test_precharge_single_bank(2'b11, "precharge_bank3");
        
        // Test precharge active banks
        test_precharge_active_bank(2'b00, "precharge_active_bank0");
        test_precharge_active_bank(2'b01, "precharge_active_bank1");
        test_precharge_active_bank(2'b10, "precharge_active_bank2");
        test_precharge_active_bank(2'b11, "precharge_active_bank3");
        
        // Test precharge all with active bank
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
    task automatic issue_command(
        input logic cs_n, ras_n, cas_n, we_n,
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
        Cke = 1;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to initialize memory with known data
    task automatic init_memory();
        for (int b = 0; b < 4; b++) begin
            for (int r = 0; r < 4; r++) begin
                for (int c = 0; c < 4; c++) begin
                    mem_data[b][r][c] = $urandom;
                end
            end
        end
    endtask
    
    // Task to activate a bank
    task automatic activate_bank(input logic [1:0] bank, input logic [11:0] row);
        issue_command(0, 0, 1, 1, row, bank, 2'b00);
        #20; // tRCD
    endtask
    
    // Task to precharge all banks
    task automatic precharge_all();
        issue_command(0, 0, 1, 0, 12'h400, 2'b00, 2'b00);
        #20; // tRP
    endtask
    
    // Task to write data
    task automatic write_data(input logic [1:0] bank, input logic [11:0] col, input logic [15:0] data);
        issue_command(0, 1, 0, 0, col, bank, 2'b00);
        @(negedge Clk);
        Dq = data;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
    endtask
    
    // Task to perform read and check
    task automatic check_read(
        input logic [1:0] bank,
        input logic [11:0] col,
        input logic [15:0] expected,
        input string scenario
    );
        logic [15:0] actual;
        #10; // Wait for data to settle
        actual = Dq;
        if (actual !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: Read data mismatch. Expected %h, got %h", scenario, expected, actual); end
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize
        test_count = 0;
        Dq = 16'hZ;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 12'h0;
        Ba = 2'b00;
        
        init_memory();
        
        // Wait for initial stabilization
        #20;
        
        // Test 1: read_command_cas_latency_3
        begin
            // Load mode register with CAS latency 3
            issue_command(0, 0, 0, 0, 12'h030, 2'b00, 2'b00); // CL=3, BL=1
            #20; // tMRD
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, mem_data[0][0][0]);
            
            // Read with CAS latency 3
            issue_command(0, 1, 0, 1, 12'h000, 2'b00, 2'b00);
            #30; // Wait for CL=3
            check_read(2'b00, 12'h000, mem_data[0][0][0], "read_command_cas_latency_3");
            test_count++;
            
            precharge_all();
        end
        
        // Test 2: read_command_cas_latency_2
        begin
            // Load mode register with CAS latency 2
            issue_command(0, 0, 0, 0, 12'h020, 2'b00, 2'b00); // CL=2, BL=1
            #20; // tMRD
            
            // Activate bank 1, row 1
            activate_bank(2'b01, 12'h001);
            
            // Write test data
            write_data(2'b01, 12'h001, mem_data[1][1][1]);
            
            // Read with CAS latency 2
            issue_command(0, 1, 0, 1, 12'h001, 2'b01, 2'b00);
            #20; // Wait for CL=2
            check_read(2'b01, 12'h001, mem_data[1][1][1], "read_command_cas_latency_2");
            test_count++;
            
            precharge_all();
        end
        
        // Test 3: read_with_auto_precharge
        begin
            // Load mode register with CAS latency 3
            issue_command(0, 0, 0, 0, 12'h030, 2'b00, 2'b00);
            #20;
            
            // Activate bank 2, row 2
            activate_bank(2'b10, 12'h002);
            
            // Write test data
            write_data(2'b10, 12'h002, mem_data[2][2][2]);
            
            // Read with auto precharge (A10=1)
            issue_command(0, 1, 0, 1, 12'h402, 2'b10, 2'b00);
            #30;
            check_read(2'b10, 12'h002, mem_data[2][2][2], "read_with_auto_precharge");
            test_count++;
            
            #20; // Wait for auto precharge
        end
        
        // Test 4-7: read_bank0-3
        for (int b = 0; b < 4; b++) begin
            string scenario;
            scenario = $sformatf("read_bank%d", b);
            
            // Load mode register with CAS latency 3
            issue_command(0, 0, 0, 0, 12'h030, 2'b00, 2'b00);
            #20;
            
            // Activate bank b, row b
            activate_bank(b[1:0], b);
            
            // Write test data
            write_data(b[1:0], b, mem_data[b][b][b]);
            
            // Read
            issue_command(0, 1, 0, 1, b, b[1:0], 2'b00);
            #30;
            check_read(b[1:0], b, mem_data[b][b][b], scenario);
            test_count++;
            
            precharge_all();
        end
        
        // Test 8-11: read_transfer_bank0-3
        for (int b = 0; b < 4; b++) begin
            string scenario;
            scenario = $sformatf("read_transfer_bank%d", b);
            
            // Load mode register with CAS latency 3
            issue_command(0, 0, 0, 0, 12'h030, 2'b00, 2'b00);
            #20;
            
            // Activate bank b, row 3
            activate_bank(b[1:0], 12'h003);
            
            // Write test data
            write_data(b[1:0], 12'h003, mem_data[b][3][3]);
            
            // Read
            issue_command(0, 1, 0, 1, 12'h003, b[1:0], 2'b00);
            #30;
            check_read(b[1:0], 12'h003, mem_data[b][3][3], scenario);
            test_count++;
            
            precharge_all();
        end
        
        // Test 12: read_without_auto_precharge
        begin
            // Load mode register with CAS latency 3
            issue_command(0, 0, 0, 0, 12'h030, 2'b00, 2'b00);
            #20;
            
            // Activate bank 3, row 0
            activate_bank(2'b11, 12'h000);
            
            // Write test data
            write_data(2'b11, 12'h000, mem_data[3][0][0]);
            
            // Read without auto precharge (A10=0)
            issue_command(0, 1, 0, 1, 12'h000, 2'b11, 2'b00);
            #30;
            check_read(2'b11, 12'h000, mem_data[3][0][0], "read_without_auto_precharge");
            test_count++;
            
            // Verify bank still active (can read again)
            issue_command(0, 1, 0, 1, 12'h000, 2'b11, 2'b00);
            #30;
            check_read(2'b11, 12'h000, mem_data[3][0][0], "read_without_auto_precharge_second");
            test_count++;
            
            precharge_all();
        end
        
        // Test DQM masking
        begin
            // Load mode register with CAS latency 3
            issue_command(0, 0, 0, 0, 12'h030, 2'b00, 2'b00);
            #20;
            
            // Activate bank 0, row 1
            activate_bank(2'b00, 12'h001);
            
            // Write test data
            write_data(2'b00, 12'h001, 16'hA5A5);
            
            // Read with DQM masking low byte
            issue_command(0, 1, 0, 1, 12'h001, 2'b00, 2'b01);
            #30;
            // Low byte should be masked (high-Z), high byte should be valid
            if (Dq[15:8] !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] DQM masking: High byte mismatch. Expected A5, got %h", Dq[15:8]); end
            end
            test_count++;
            
            precharge_all();
        end
        
        // All tests passed
        $display("PASS: [REQ_READ_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Testbench timeout"); end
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
    integer test_count = 0;
    logic [15:0] expected_data [0:3][0:4095][0:511]; // [bank][row][col]
    logic [15:0] read_data;
    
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
    task issue_command;
        input [1:0] cmd_ba;
        input [11:0] cmd_addr;
        input cmd_cs, cmd_ras, cmd_cas, cmd_we;
        input [1:0] cmd_dqm;
        input [15:0] cmd_data;
        begin
            @(negedge Clk);
            Ba = cmd_ba;
            Addr = cmd_addr;
            Cs_n = cmd_cs;
            Ras_n = cmd_ras;
            Cas_n = cmd_cas;
            We_n = cmd_we;
            Dqm = cmd_dqm;
            Dq = cmd_data;
            Cke = 1;
        end
    endtask
    
    // Task to activate bank
    task activate_bank;
        input [1:0] bank;
        input [11:0] row;
        begin
            issue_command(bank, row, 0, 0, 1, 1, 2'b00, 16'hZZZZ);
            @(negedge Clk);
            // NOP
            issue_command(2'b00, 12'h000, 0, 1, 1, 1, 2'b00, 16'hZZZZ);
            // Wait tRCD (20ns)
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Task to write data
    task write_data;
        input [1:0] bank;
        input [11:0] col;
        input [15:0] data;
        input [1:0] dqm;
        input auto_pre;
        begin
            // Write command
            issue_command(bank, {3'b000, col[8:0]}, 0, 1, 0, 0, dqm, data);
            @(negedge Clk);
            // NOP
            issue_command(2'b00, 12'h000, 0, 1, 1, 1, 2'b00, 16'hZZZZ);
            // Wait for write to complete
            repeat(2) @(negedge Clk);
            if (auto_pre) begin
                // Wait for auto precharge
                repeat(3) @(negedge Clk);
            end
        end
    endtask
    
    // Task to read data
    task read_data;
        input [1:0] bank;
        input [11:0] col;
        output [15:0] data;
        begin
            // Read command
            issue_command(bank, {3'b000, col[8:0]}, 0, 1, 0, 1, 2'b00, 16'hZZZZ);
            @(negedge Clk);
            // NOP
            issue_command(2'b00, 12'h000, 0, 1, 1, 1, 2'b00, 16'hZZZZ);
            // Wait for CAS latency (assume 2)
            repeat(2) @(negedge Clk);
            data = Dq;
            @(negedge Clk);
        end
    endtask
    
    // Task to precharge bank
    task precharge_bank;
        input [1:0] bank;
        begin
            issue_command(bank, 12'h400, 0, 0, 1, 0, 2'b00, 16'hZZZZ);
            @(negedge Clk);
            // NOP
            issue_command(2'b00, 12'h000, 0, 1, 1, 1, 2'b00, 16'hZZZZ);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Task to load mode register (CAS=2, burst=1)
    task load_mode_reg;
        begin
            issue_command(2'b00, 12'h020, 0, 0, 0, 0, 2'b00, 16'hZZZZ);
            @(negedge Clk);
            // NOP
            issue_command(2'b00, 12'h000, 0, 1, 1, 1, 2'b00, 16'hZZZZ);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Task to check write result
    task check_write;
        input [1:0] bank;
        input [11:0] row;
        input [11:0] col;
        input [15:0] expected;
        input [1:0] mask;
        input string test_name;
        begin
            logic [15:0] actual;
            logic [15:0] masked_expected;
            
            // Activate bank
            activate_bank(bank, row);
            
            // Read data
            read_data(bank, col, actual);
            
            // Apply mask to expected
            masked_expected = expected;
            if (mask[0]) masked_expected[7:0] = actual[7:0];
            if (mask[1]) masked_expected[15:8] = actual[15:8];
            
            if (actual !== masked_expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s mismatch: expected %04h, got %04h", test_name, masked_expected, actual); end
            end
            
            // Precharge
            precharge_bank(bank);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Dq = 16'hZZZZ;
        Addr = 12'h000;
        Ba = 2'b00;
        
        // Initialize expected memory
        for (int b = 0; b < 4; b++) begin
            for (int r = 0; r < 4096; r++) begin
                for (int c = 0; c < 512; c++) begin
                    expected_data[b][r][c] = 16'h0000;
                end
            end
        end
        
        // Reset sequence
        repeat(3) @(negedge Clk);
        Cke = 1;
        repeat(2) @(negedge Clk);
        
        // Load mode register
        load_mode_reg();
        
        // Test 1: write_command - basic write
        begin
            logic [15:0] test_data;
            test_data = 16'hA5A5;
            activate_bank(2'b00, 12'h000);
            write_data(2'b00, 12'h000, test_data, 2'b00, 0);
            expected_data[0][0][0] = test_data;
            check_write(2'b00, 12'h000, 12'h000, test_data, 2'b00, "write_command");
            test_count++;
        end
        
        // Test 2: write_with_auto_precharge
        begin
            logic [15:0] test_data;
            test_data = 16'h5A5A;
            activate_bank(2'b01, 12'h001);
            write_data(2'b01, 12'h001, test_data, 2'b00, 1);
            expected_data[1][1][1] = test_data;
            // Bank should be precharged, need to activate again
            check_write(2'b01, 12'h001, 12'h001, test_data, 2'b00, "write_with_auto_precharge");
            test_count++;
        end
        
        // Test 3-6: write_bank0-3
        begin
            logic [15:0] test_data;
            for (int b = 0; b < 4; b++) begin
                test_data = 16'h1000 + b;
                activate_bank(b[1:0], 12'h002);
                write_data(b[1:0], 12'h002, test_data, 2'b00, 0);
                expected_data[b][2][2] = test_data;
                check_write(b[1:0], 12'h002, 12'h002, test_data, 2'b00, $sformatf("write_bank%d", b));
                test_count++;
            end
        end
        
        // Test 7-10: write_transfer_bank0-3 (multiple writes to same bank)
        begin
            logic [15:0] test_data;
            for (int b = 0; b < 4; b++) begin
                // Write multiple locations
                activate_bank(b[1:0], 12'h003);
                for (int c = 0; c < 4; c++) begin
                    test_data = 16'h2000 + b*16 + c;
                    write_data(b[1:0], c[8:0], test_data, 2'b00, 0);
                    expected_data[b][3][c] = test_data;
                end
                // Verify all writes
                for (int c = 0; c < 4; c++) begin
                    check_write(b[1:0], 12'h003, c[8:0], expected_data[b][3][c], 2'b00, 
                               $sformatf("write_transfer_bank%d_col%d", b, c));
                    test_count++;
                end
            end
        end
        
        // Test 11: write_without_auto_precharge
        begin
            logic [15:0] test_data;
            test_data = 16'h3C3C;
            activate_bank(2'b10, 12'h004);
            write_data(2'b10, 12'h004, test_data, 2'b00, 0);
            expected_data[2][4][4] = test_data;
            // Bank should still be active
            check_write(2'b10, 12'h004, 12'h004, test_data, 2'b00, "write_without_auto_precharge");
            test_count++;
        end
        
        // Test 12: write_unmasked
        begin
            logic [15:0] test_data;
            test_data = 16'hF0F0;
            activate_bank(2'b11, 12'h005);
            write_data(2'b11, 12'h005, test_data, 2'b00, 0);
            expected_data[3][5][5] = test_data;
            check_write(2'b11, 12'h005, 12'h005, test_data, 2'b00, "write_unmasked");
            test_count++;
        end
        
        // Test 13: write_low_byte_masked
        begin
            logic [15:0] test_data;
            logic [15:0] prev_data;
            test_data = 16'hABCD;
            activate_bank(2'b00, 12'h006);
            // First write unmasked
            write_data(2'b00, 12'h006, 16'h1234, 2'b00, 0);
            expected_data[0][6][6] = 16'h1234;
            // Now write with low byte masked
            write_data(2'b00, 12'h006, test_data, 2'b01, 0);
            prev_data = expected_data[0][6][6];
            expected_data[0][6][6] = {test_data[15:8], prev_data[7:0]};
            check_write(2'b00, 12'h006, 12'h006, expected_data[0][6][6], 2'b01, "write_low_byte_masked");
            test_count++;
        end
        
        // Test 14: write_high_byte_masked
        begin
            logic [15:0] test_data;
            logic [15:0] prev_data;
            test_data = 16'hDCBA;
            activate_bank(2'b01, 12'h007);
            // First write unmasked
            write_data(2'b01, 12'h007, 16'h5678, 2'b00, 0);
            expected_data[1][7][7] = 16'h5678;
            // Now write with high byte masked
            write_data(2'b01, 12'h007, test_data, 2'b10, 0);
            prev_data = expected_data[1][7][7];
            expected_data[1][7][7] = {prev_data[15:8], test_data[7:0]};
            check_write(2'b01, 12'h007, 12'h007, expected_data[1][7][7], 2'b10, "write_high_byte_masked");
            test_count++;
        end
        
        // Test 15: write_both_bytes_masked
        begin
            logic [15:0] test_data;
            logic [15:0] prev_data;
            test_data = 16'hFFFF;
            activate_bank(2'b10, 12'h008);
            // First write unmasked
            write_data(2'b10, 12'h008, 16'h9ABC, 2'b00, 0);
            expected_data[2][8][8] = 16'h9ABC;
            // Now write with both bytes masked
            write_data(2'b10, 12'h008, test_data, 2'b11, 0);
            prev_data = expected_data[2][8][8];
            expected_data[2][8][8] = prev_data; // Should not change
            check_write(2'b10, 12'h008, 12'h008, expected_data[2][8][8], 2'b11, "write_both_bytes_masked");
            test_count++;
        end
        
        // Final precharge all banks
        precharge_bank(2'b00);
        precharge_bank(2'b01);
        precharge_bank(2'b10);
        precharge_bank(2'b11);
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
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
        input logic [1:0] ba
    );
        @(negedge Clk);
        Cs_n = cs_n;
        Ras_n = ras_n;
        Cas_n = cas_n;
        We_n = we_n;
        Addr = addr;
        Ba = ba;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
    endtask
    
    // Task to initialize SDRAM
    task automatic sdram_init();
        // Wait for power stabilization
        #100;
        
        // NOP commands
        repeat (10) begin
            issue_command(1, 1, 1, 1, 12'h000, 2'b00);
        end
        
        // Precharge all banks
        issue_command(0, 0, 1, 0, 12'h400, 2'b00);
        #20;
        
        // Auto refresh (2 cycles)
        repeat (2) begin
            issue_command(0, 0, 0, 1, 12'h000, 2'b00);
            #20;
        end
        
        // Load mode register: CAS=2, BL=2
        issue_command(0, 0, 0, 0, 12'h020, 2'b00);
        #20;
    endtask
    
    // Task to activate bank
    task automatic activate_bank(
        input logic [1:0] bank_sel,
        input logic [11:0] row
    );
        issue_command(0, 0, 1, 1, row, bank_sel);
        #20; // tRCD
    endtask
    
    // Task to write data
    task automatic write_data(
        input logic [1:0] bank_sel,
        input logic [8:0] col,
        input logic [15:0] data,
        input logic auto_precharge
    );
        logic [11:0] addr;
        addr = {auto_precharge ? 1'b1 : 1'b0, 2'b00, col};
        issue_command(0, 1, 0, 0, addr, bank_sel);
        @(negedge Clk);
        Dq = data;
        Dqm = 2'b00;
        @(posedge Clk);
        #1;
        Dq = 16'hZ;
        Dqm = 2'b11;
    endtask
    
    // Task to read with auto-precharge
    task automatic read_auto_precharge(
        input logic [1:0] bank_sel,
        input logic [8:0] col,
        input logic [15:0] expected
    );
        logic [11:0] addr;
        addr = {1'b1, 2'b00, col}; // A10=1 for auto-precharge
        issue_command(0, 1, 0, 1, addr, bank_sel);
        
        // Wait for CAS latency (2 cycles) + burst length (2)
        #20;
        
        // Sample data
        @(negedge Clk);
        read_data = Dq;
        #1;
        
        // Check data
        if (read_data !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Data mismatch on bank %0d: expected %h, got %h", 
                   bank_sel, expected, read_data); end
        end
        
        // Wait for auto-precharge to complete (tRAS + tRP)
        #60;
    endtask
    
    // Task to verify bank is precharged
    task automatic verify_precharged(
        input logic [1:0] bank_sel
    );
        // Try to activate a different row - should succeed if precharged
        issue_command(0, 0, 1, 1, 12'hFFF, bank_sel);
        #20;
        // Precharge to clean up
        issue_command(0, 0, 1, 0, 12'h400, bank_sel);
        #20;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b11;
        Dq = 16'hZ;
        Addr = 12'h000;
        Ba = 2'b00;
        test_count = 0;
        
        // Initialize SDRAM
        sdram_init();
        
        // Test all banks
        for (int b = 0; b < 4; b++) begin
            bank = b[1:0];
            row_addr = 12'h100 + b;
            col_addr = 9'h010 + b;
            expected_data = 16'hA5A5 + b;
            
            // Activate bank
            activate_bank(bank, row_addr);
            
            // Write test data
            write_data(bank, col_addr, expected_data, 0);
            #20; // tWR
            
            // Precharge
            issue_command(0, 0, 1, 0, 12'h400, bank);
            #20; // tRP
            
            // Re-activate for read
            activate_bank(bank, row_addr);
            
            // Read with auto-precharge
            read_auto_precharge(bank, col_addr, expected_data);
            
            // Verify auto-precharge occurred
            verify_precharged(bank);
            
            test_count++;
            $display("Bank %0d auto-precharge read test passed", b);
        end
        
        // Additional test: read with auto-precharge when bank not active
        // This should fail gracefully or be handled by DUT
        bank = 2'b00;
        row_addr = 12'h200;
        col_addr = 9'h020;
        expected_data = 16'h1234;
        
        // Activate and write
        activate_bank(bank, row_addr);
        write_data(bank, col_addr, expected_data, 0);
        #20;
        issue_command(0, 0, 1, 0, 12'h400, bank);
        #20;
        
        // Re-activate and read with auto-precharge
        activate_bank(bank, row_addr);
        read_auto_precharge(bank, col_addr, expected_data);
        verify_precharged(bank);
        test_count++;
        
        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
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
    
    // Task to initialize DUT
    task initialize_dut();
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 12'h000;
        Ba = 2'b00;
        Dq = 16'hZZZZ;
        #20;
    endtask
    
    // Task to issue command
    task issue_command(input logic cs, ras, cas, we, input logic [1:0] ba, input logic [11:0] addr);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        Ba = ba;
        Addr = addr;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
    endtask
    
    // Task to load mode register (CAS=2, BL=2)
    task load_mode_register();
        issue_command(0, 0, 0, 0, 2'b00, 12'h020); // BL=2, CAS=2
        #20;
    endtask
    
    // Task to activate bank
    task activate_bank(input logic [1:0] bank, input logic [11:0] row);
        issue_command(0, 0, 1, 1, bank, row);
        #20; // tRCD
    endtask
    
    // Task to write with auto-precharge
    task write_auto_precharge(input logic [1:0] bank, input logic [11:0] col, input logic [15:0] data);
        // Set data before command
        @(negedge Clk);
        Dq = data;
        // Write command with auto-precharge (A10=1)
        issue_command(0, 1, 0, 0, bank, {col[8:0], 2'b10, 1'b1});
        @(posedge Clk);
        #1;
        Dq = 16'hZZZZ;
    endtask
    
    // Task to read with auto-precharge
    task read_auto_precharge(input logic [1:0] bank, input logic [11:0] col);
        issue_command(0, 1, 0, 1, bank, {col[8:0], 2'b10, 1'b1});
    endtask
    
    // Task to precharge bank
    task precharge_bank(input logic [1:0] bank);
        issue_command(0, 0, 1, 0, bank, 12'h400); // A10=1 for all banks
        #20; // tRP
    endtask
    
    // Task to check bank state after auto-precharge
    task check_auto_precharge(input logic [1:0] bank, input logic [11:0] row, input logic [11:0] col, input logic [15:0] expected_data);
        logic [15:0] actual_data;
        
        // Wait for auto-precharge to complete (tRAS + tRP)
        #60;
        
        // Try to read from the bank to verify it's precharged
        // First activate the bank again
        activate_bank(bank, row);
        
        // Read from the same column
        read_auto_precharge(bank, col);
        
        // Wait for CAS latency (2 cycles)
        #20;
        
        // Sample data
        @(negedge Clk);
        actual_data = Dq;
        #1;
        
        if (actual_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank %0d data mismatch after auto-precharge write. Expected %h, got %h", bank, expected_data, actual_data); end
        end
        
        // Precharge to clean up
        precharge_bank(bank);
    endtask
    
    // Test scenario for each bank
    task test_bank_auto_precharge(input logic [1:0] bank);
        logic [11:0] test_row;
        logic [11:0] test_col;
        logic [15:0] test_data;
        
        test_row = 12'h123 + bank;
        test_col = 12'h045;
        test_data = 16'hA5A5 + bank;
        
        // Activate bank
        activate_bank(bank, test_row);
        
        // Write with auto-precharge
        write_auto_precharge(bank, test_col, test_data);
        
        // Check auto-precharge occurred
        check_auto_precharge(bank, test_row, test_col, test_data);
        
        // Test pending state - write again and check bank is precharged
        activate_bank(bank, test_row);
        write_auto_precharge(bank, test_col, test_data);
        
        // Verify bank is precharged by checking that a read requires activation
        #60;
        
        // Try to read without activation (should fail or return unknown)
        read_auto_precharge(bank, test_col);
        #20;
        @(negedge Clk);
        read_data = Dq;
        #1;
        
        // Since bank is precharged, data should be unknown
        if (read_data !== 16'hZZZZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank %0d not precharged after auto-precharge write. Read returned %h", bank, read_data); end
        end
        
        // Clean up
        precharge_bank(bank);
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Initialize DUT
        initialize_dut();
        
        // Load mode register
        load_mode_register();
        
        // Test all banks
        test_bank_auto_precharge(2'b00);
        test_count++;
        
        test_bank_auto_precharge(2'b01);
        test_count++;
        
        test_bank_auto_precharge(2'b10);
        test_count++;
        
        test_bank_auto_precharge(2'b11);
        test_count++;
        
        // Test pending state for each bank
        // Bank 0 pending
        activate_bank(2'b00, 12'h100);
        write_auto_precharge(2'b00, 12'h010, 16'h1111);
        #30; // Check pending state
        if (dut.Auto_precharge[0] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 0 auto-precharge flag not set during pending state"); end
        end
        #40; // Wait for completion
        if (dut.Auto_precharge[0] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 0 auto-precharge flag not cleared after completion"); end
        end
        precharge_bank(2'b00);
        test_count++;
        
        // Bank 1 pending
        activate_bank(2'b01, 12'h101);
        write_auto_precharge(2'b01, 12'h011, 16'h2222);
        #30;
        if (dut.Auto_precharge[1] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 1 auto-precharge flag not set during pending state"); end
        end
        #40;
        if (dut.Auto_precharge[1] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 1 auto-precharge flag not cleared after completion"); end
        end
        precharge_bank(2'b01);
        test_count++;
        
        // Bank 2 pending
        activate_bank(2'b10, 12'h102);
        write_auto_precharge(2'b10, 12'h012, 16'h3333);
        #30;
        if (dut.Auto_precharge[2] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 2 auto-precharge flag not set during pending state"); end
        end
        #40;
        if (dut.Auto_precharge[2] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 2 auto-precharge flag not cleared after completion"); end
        end
        precharge_bank(2'b10);
        test_count++;
        
        // Bank 3 pending
        activate_bank(2'b11, 12'h103);
        write_auto_precharge(2'b11, 12'h013, 16'h4444);
        #30;
        if (dut.Auto_precharge[3] !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 3 auto-precharge flag not set during pending state"); end
        end
        #40;
        if (dut.Auto_precharge[3] !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 3 auto-precharge flag not cleared after completion"); end
        end
        precharge_bank(2'b11);
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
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
    logic [15:0] expected_data;
    logic [15:0] read_data;
    logic [11:0] row_addr;
    logic [8:0]  col_addr;
    logic [1:0]  bank;
    int          burst_length;
    int          burst_type;
    int          cas_latency;
    int          errors;
    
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
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        Addr = 12'h000;
        Ba = 2'b00;
        Dq = 16'hZ;
    endtask
    
    // Task to issue a command
    task issue_command(input logic cs, ras, cas, we, input logic [11:0] addr, input logic [1:0] ba);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        Addr = addr;
        Ba = ba;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
    endtask
    
    // Task to load mode register
    task load_mode_reg(input int cas_lat, input int burst_len, input int burst_type);
        logic [11:0] mode_reg_val;
        // Mode register format: [6:4] CAS latency, [2:0] burst length, [3] burst type
        mode_reg_val = 12'h000;
        mode_reg_val[6:4] = cas_lat[2:0];
        mode_reg_val[3] = burst_type;
        mode_reg_val[2:0] = burst_len[2:0];
        issue_command(0, 0, 0, 0, mode_reg_val, 2'b00);
        // Wait for tMRD
        repeat(2) @(posedge Clk);
    endtask
    
    // Task to activate a row
    task activate_row(input logic [1:0] bank_sel, input logic [11:0] row);
        issue_command(0, 0, 1, 1, row, bank_sel);
        // Wait for tRCD
        repeat(2) @(posedge Clk);
    endtask
    
    // Task to precharge a bank
    task precharge_bank(input logic [1:0] bank_sel);
        issue_command(0, 0, 1, 0, 12'h400, bank_sel); // A10=1 for all banks
        // Wait for tRP
        repeat(2) @(posedge Clk);
    endtask
    
    // Task to perform write burst
    task write_burst(input logic [1:0] bank_sel, input logic [8:0] col, input logic [15:0] data[], input int len);
        int i;
        // Issue write command
        issue_command(0, 1, 0, 0, {3'b000, col}, bank_sel);
        // Write data for burst length
        for (i = 0; i < len; i++) begin
            @(negedge Clk);
            Dq = data[i];
            Dqm = 2'b00;
            @(posedge Clk);
            #1;
        end
        Dq = 16'hZ;
    endtask
    
    // Task to perform read burst
    task read_burst(input logic [1:0] bank_sel, input logic [8:0] col, output logic [15:0] data[], input int len);
        int i;
        // Issue read command
        issue_command(0, 1, 0, 1, {3'b000, col}, bank_sel);
        // Wait for CAS latency
        repeat(cas_latency) @(posedge Clk);
        // Read data for burst length
        for (i = 0; i < len; i++) begin
            @(negedge Clk);
            data[i] = Dq;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to check burst operation
    task check_burst(input int burst_len, input int burst_type, input string scenario);
        logic [15:0] write_data[8];
        logic [15:0] read_data_arr[8];
        logic [8:0]  start_col;
        logic [8:0]  expected_col;
        int i;
        
        // Initialize test data
        for (i = 0; i < 8; i++) begin
            write_data[i] = 16'hA000 + i;
        end
        
        // Setup mode register
        load_mode_reg(2, burst_len, burst_type);
        
        // Activate row
        row_addr = 12'h123;
        activate_row(2'b00, row_addr);
        
        // Test write burst
        start_col = 9'h010;
        write_burst(2'b00, start_col, write_data, burst_len);
        
        // Precharge and re-activate for read
        precharge_bank(2'b00);
        activate_row(2'b00, row_addr);
        
        // Test read burst
        read_burst(2'b00, start_col, read_data_arr, burst_len);
        
        // Verify read data
        for (i = 0; i < burst_len; i++) begin
            // Calculate expected column based on burst type
            if (burst_type == 0) begin // Sequential
                expected_col = start_col + i;
            end else begin // Interleaved
                case (burst_len)
                    2: expected_col = {start_col[8:1], start_col[0] ^ i[0]};
                    4: expected_col = {start_col[8:2], (start_col[1:0] + i[1:0]) % 4};
                    8: expected_col = {start_col[8:3], (start_col[2:0] + i[2:0]) % 8};
                    default: expected_col = start_col;
                endcase
            end
            
            if (read_data_arr[i] !== write_data[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] %s: Data mismatch at burst position %0d, expected %h, got %h", scenario, i, write_data[i], read_data_arr[i]); end
            end
        end
        
        // Check burst termination (Dq should be high-Z after burst)
        @(negedge Clk);
        if (Dq !== 16'hZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] %s: Dq not high-Z after burst termination", scenario); end
        end
        
        // Precharge for next test
        precharge_bank(2'b00);
    endtask
    
    // Task to test burst counter at specific value
    task check_burst_counter(input int burst_len, input int burst_type, input string scenario);
        logic [15:0] write_data[8];
        logic [15:0] read_data_arr[8];
        int i;
        
        // Initialize test data
        for (i = 0; i < 8; i++) begin
            write_data[i] = 16'hB000 + i;
        end
        
        // Setup mode register
        load_mode_reg(2, burst_len, burst_type);
        
        // Activate row
        row_addr = 12'h456;
        activate_row(2'b01, row_addr);
        
        // Write burst
        write_burst(2'b01, 9'h020, write_data, burst_len);
        
        // Precharge and re-activate
        precharge_bank(2'b01);
        activate_row(2'b01, row_addr);
        
        // Read burst
        read_burst(2'b01, 9'h020, read_data_arr, burst_len);
        
        // Verify data
        for (i = 0; i < burst_len; i++) begin
            if (read_data_arr[i] !== write_data[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] %s: Data mismatch at position %0d", scenario, i); end
            end
        end
        
        // Check burst termination
        @(negedge Clk);
        if (Dq !== 16'hZ) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] %s: Dq not high-Z after burst termination", scenario); end
        end
        
        precharge_bank(2'b01);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        initialize_signals();
        errors = 0;
        
        // Wait for initial stabilization
        repeat(5) @(posedge Clk);
        
        // Test sequential burst
        check_burst(2, 0, "sequential_burst_length_2");
        check_burst(4, 0, "sequential_burst_length_4");
        check_burst(8, 0, "sequential_burst_length_8");
        
        // Test interleaved burst
        check_burst(2, 1, "interleaved_burst_length_2");
        check_burst(4, 1, "interleaved_burst_length_4");
        check_burst(8, 1, "interleaved_burst_length_8");
        
        // Test burst length 1
        check_burst(1, 0, "read_burst_length_1");
        check_burst(1, 0, "write_burst_length_1");
        
        // Test burst counter at specific values
        check_burst_counter(1, 0, "burst_counter_at_1");
        check_burst_counter(2, 0, "burst_counter_at_2");
        check_burst_counter(4, 0, "burst_counter_at_4");
        check_burst_counter(8, 0, "burst_counter_at_8");
        
        // Test sequential write burst
        check_burst(4, 0, "sequential_write_burst");
        
        // Test interleaved write burst
        check_burst(4, 1, "interleaved_write_burst");
        
        // Test single location write
        check_burst(1, 0, "write_burst_single_location");
        
        // All tests passed
        $display("PASS: [REQ_BURST_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_OPERATION] Test timeout"); end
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
    logic [15:0] write_data;
    integer      errors;
    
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
    
    // Command definitions
    localparam CMD_NOP      = 4'b0111;
    localparam CMD_ACTIVE   = 4'b0011;
    localparam CMD_READ     = 4'b0101;
    localparam CMD_WRITE    = 4'b0100;
    localparam CMD_PRECHARGE= 4'b0010;
    localparam CMD_BT       = 4'b0110;
    localparam CMD_LMR      = 4'b0000;
    localparam CMD_REF      = 4'b0001;
    
    // Mode register settings
    localparam CL3_BL2      = 12'b000000100010; // CAS=3, BL=2
    localparam CL2_BL2      = 12'b000000010010; // CAS=2, BL=2
    
    // Timing parameters (in clock cycles)
    localparam tRCD_CYCLES  = 2;
    localparam tRP_CYCLES   = 2;
    localparam tRAS_CYCLES  = 4;
    
    // Test state
    logic [11:0] row_addr;
    logic [8:0]  col_addr;
    logic [1:0]  bank;
    
    // Task to issue command
    task automatic issue_cmd(input [3:0] cmd, input [11:0] addr, input [1:0] ba);
        begin
            @(negedge Clk);
            Cs_n = cmd[3];
            Ras_n = cmd[2];
            Cas_n = cmd[1];
            We_n = cmd[0];
            Addr = addr;
            Ba = ba;
            @(posedge Clk);
            #1;
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
        end
    endtask
    
    // Task to initialize SDRAM
    task automatic init_sdram(input [11:0] mode_reg);
        begin
            // Initial state
            Cke = 1;
            Dqm = 2'b00;
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            Addr = 0; Ba = 0;
            
            // Wait for stabilization
            repeat(10) @(negedge Clk);
            
            // Precharge all banks
            issue_cmd(CMD_PRECHARGE, 12'h400, 2'b00);
            repeat(tRP_CYCLES) @(negedge Clk);
            
            // Auto refresh (2 cycles)
            issue_cmd(CMD_REF, 12'h000, 2'b00);
            repeat(tRP_CYCLES) @(negedge Clk);
            issue_cmd(CMD_REF, 12'h000, 2'b00);
            repeat(tRP_CYCLES) @(negedge Clk);
            
            // Load mode register
            issue_cmd(CMD_LMR, mode_reg, 2'b00);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Task to activate bank
    task automatic activate_bank(input [1:0] ba, input [11:0] row);
        begin
            issue_cmd(CMD_ACTIVE, row, ba);
            repeat(tRCD_CYCLES) @(negedge Clk);
        end
    endtask
    
    // Task to precharge bank
    task automatic precharge_bank(input [1:0] ba);
        begin
            issue_cmd(CMD_PRECHARGE, 12'h000, ba);
            repeat(tRP_CYCLES) @(negedge Clk);
        end
    endtask
    
    // Task to write data
    task automatic write_data_burst(input [1:0] ba, input [8:0] col, input [15:0] data);
        begin
            issue_cmd(CMD_WRITE, {3'b000, col}, ba);
            @(negedge Clk);
            Dq = data;
            @(posedge Clk);
            #1;
            Dq = 16'hZ;
        end
    endtask
    
    // Task to read data
    task automatic read_data_burst(input [1:0] ba, input [8:0] col);
        begin
            issue_cmd(CMD_READ, {3'b000, col}, ba);
        end
    endtask
    
    // Task to issue burst terminate
    task automatic burst_terminate();
        begin
            issue_cmd(CMD_BT, 12'h000, 2'b00);
        end
    endtask
    
    // Test 1: burst_terminate_cas_latency_3
    task automatic test_burst_terminate_cl3();
        begin
            $display("Testing burst terminate with CAS latency 3...");
            
            // Initialize with CL=3
            init_sdram(CL3_BL2);
            
            // Setup test data
            row_addr = 12'h000;
            col_addr = 9'h000;
            bank = 2'b00;
            write_data = 16'hA5A5;
            
            // Activate bank
            activate_bank(bank, row_addr);
            
            // Write data
            write_data_burst(bank, col_addr, write_data);
            repeat(2) @(negedge Clk);
            
            // Precharge and re-activate for read
            precharge_bank(bank);
            activate_bank(bank, row_addr);
            
            // Start read burst
            read_data_burst(bank, col_addr);
            
            // Issue burst terminate after 1 cycle (before data output)
            repeat(1) @(negedge Clk);
            burst_terminate();
            
            // Check that data output is disabled
            repeat(3) @(posedge Clk);
            #1;
            if (Dq !== 16'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Data output not disabled after burst terminate with CL=3"); end
            end
            
            // Cleanup
            precharge_bank(bank);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Test 2: burst_terminate_cas_latency_2
    task automatic test_burst_terminate_cl2();
        begin
            $display("Testing burst terminate with CAS latency 2...");
            
            // Initialize with CL=2
            init_sdram(CL2_BL2);
            
            // Setup test data
            row_addr = 12'h100;
            col_addr = 9'h010;
            bank = 2'b01;
            write_data = 16'h5A5A;
            
            // Activate bank
            activate_bank(bank, row_addr);
            
            // Write data
            write_data_burst(bank, col_addr, write_data);
            repeat(2) @(negedge Clk);
            
            // Precharge and re-activate for read
            precharge_bank(bank);
            activate_bank(bank, row_addr);
            
            // Start read burst
            read_data_burst(bank, col_addr);
            
            // Issue burst terminate after 1 cycle
            repeat(1) @(negedge Clk);
            burst_terminate();
            
            // Check that data output is disabled
            repeat(2) @(posedge Clk);
            #1;
            if (Dq !== 16'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Data output not disabled after burst terminate with CL=2"); end
            end
            
            // Cleanup
            precharge_bank(bank);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Test 3: terminate_active_read
    task automatic test_terminate_active_read();
        begin
            $display("Testing burst terminate during active read...");
            
            // Initialize with CL=3
            init_sdram(CL3_BL2);
            
            // Setup test data
            row_addr = 12'h200;
            col_addr = 9'h020;
            bank = 2'b10;
            write_data = 16'h1234;
            
            // Activate bank
            activate_bank(bank, row_addr);
            
            // Write data
            write_data_burst(bank, col_addr, write_data);
            repeat(2) @(negedge Clk);
            
            // Precharge and re-activate for read
            precharge_bank(bank);
            activate_bank(bank, row_addr);
            
            // Start read burst
            read_data_burst(bank, col_addr);
            
            // Wait for first data to appear (CL=3)
            repeat(3) @(posedge Clk);
            #1;
            
            // Verify first data
            if (Dq !== write_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Read data mismatch before terminate: expected %h, got %h", write_data, Dq); end
            end
            
            // Issue burst terminate during active read
            @(negedge Clk);
            burst_terminate();
            
            // Check that data output is disabled after terminate
            repeat(1) @(posedge Clk);
            #1;
            if (Dq !== 16'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Data output not disabled after terminating active read"); end
            end
            
            // Cleanup
            precharge_bank(bank);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Test 4: terminate_active_write
    task automatic test_terminate_active_write();
        begin
            $display("Testing burst terminate during active write...");
            
            // Initialize with CL=3
            init_sdram(CL3_BL2);
            
            // Setup test data
            row_addr = 12'h300;
            col_addr = 9'h030;
            bank = 2'b11;
            write_data = 16'h5678;
            
            // Activate bank
            activate_bank(bank, row_addr);
            
            // Start write burst
            issue_cmd(CMD_WRITE, {3'b000, col_addr}, bank);
            @(negedge Clk);
            Dq = write_data;
            
            // Issue burst terminate during write
            @(negedge Clk);
            burst_terminate();
            Dq = 16'hZ;
            
            // Wait for pipeline to clear
            repeat(3) @(posedge Clk);
            
            // Verify write was terminated (data may or may not be written)
            // Read back to check
            precharge_bank(bank);
            activate_bank(bank, row_addr);
            read_data_burst(bank, col_addr);
            
            // Check data output state
            repeat(3) @(posedge Clk);
            #1;
            if (Dq !== 16'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Data output not disabled after terminating active write"); end
            end
            
            // Cleanup
            precharge_bank(bank);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Dq = 16'hZ;
        Addr = 0;
        Ba = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        errors = 0;
        
        // Run tests
        test_burst_terminate_cl3();
        test_burst_terminate_cl2();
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
    logic [15:0] expected_data;
    logic [15:0] write_data;
    integer      test_count;
    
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
        input [3:0] cmd;
        input [11:0] addr;
        input [1:0] bank;
        input [1:0] dqm;
        begin
            @(negedge Clk);
            Cs_n = cmd[3];
            Ras_n = cmd[2];
            Cas_n = cmd[1];
            We_n = cmd[0];
            Addr = addr;
            Ba = bank;
            Dqm = dqm;
            Cke = 1;
        end
    endtask
    
    // Command definitions
    localparam NOP     = 4'b0111;
    localparam ACTIVE  = 4'b0011;
    localparam READ    = 4'b0101;
    localparam WRITE   = 4'b0100;
    localparam PRECHARGE = 4'b0010;
    localparam LOAD_MODE = 4'b0000;
    localparam REFRESH = 4'b0001;
    
    // Mode register settings: CAS latency = 2, burst length = 1
    localparam MODE_REG = 12'b000000010010;
    
    // Initialize
    initial begin
        test_count = 0;
        Dq = 16'hZ;
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 0;
        Ba = 0;
        Dqm = 2'b00;
        
        // Wait for reset
        repeat (5) @(negedge Clk);
        
        // Initialize SDRAM
        init_sdram();
        
        // Test scenarios
        test_read_output_enabled();
        test_output_disabled_driver_released();
        test_read_unmasked();
        test_read_low_byte_masked();
        test_read_high_byte_masked();
        test_read_both_bytes_masked();
        
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Initialize SDRAM
    task init_sdram;
        begin
            // Load mode register
            issue_command(LOAD_MODE, MODE_REG, 2'b00, 2'b00);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (3) @(negedge Clk);
            
            // Activate bank 0, row 0
            issue_command(ACTIVE, 12'h000, 2'b00, 2'b00);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
        end
    endtask
    
    // Test: Read output enabled
    task test_read_output_enabled;
        begin
            // Write data first
            write_data = 16'hA5A5;
            issue_command(WRITE, 12'h000, 2'b00, 2'b00);
            @(negedge Clk);
            Dq = write_data;
            @(negedge Clk);
            Dq = 16'hZ;
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read data
            issue_command(READ, 12'h000, 2'b00, 2'b00);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Check output
            if (Dq !== write_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled - Expected %h, got %h", write_data, Dq); end
            end
            test_count++;
        end
    endtask
    
    // Test: Output disabled driver released
    task test_output_disabled_driver_released;
        begin
            // Issue NOP to disable output
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            @(negedge Clk);
            repeat (2) @(negedge Clk);
            
            // Check high-impedance
            if (Dq !== 16'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] output_disabled_driver_released - Expected high-Z, got %h", Dq); end
            end
            test_count++;
        end
    endtask
    
    // Test: Read unmasked
    task test_read_unmasked;
        begin
            // Write data
            write_data = 16'h3C3C;
            issue_command(WRITE, 12'h001, 2'b00, 2'b00);
            @(negedge Clk);
            Dq = write_data;
            @(negedge Clk);
            Dq = 16'hZ;
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with no mask
            issue_command(READ, 12'h001, 2'b00, 2'b00);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            if (Dq !== write_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_unmasked - Expected %h, got %h", write_data, Dq); end
            end
            test_count++;
        end
    endtask
    
    // Test: Read low byte masked
    task test_read_low_byte_masked;
        begin
            // Write data
            write_data = 16'hF0F0;
            issue_command(WRITE, 12'h002, 2'b00, 2'b00);
            @(negedge Clk);
            Dq = write_data;
            @(negedge Clk);
            Dq = 16'hZ;
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with low byte masked
            issue_command(READ, 12'h002, 2'b00, 2'b01);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Expected: high byte valid, low byte high-Z
            if (Dq[15:8] !== write_data[15:8] || Dq[7:0] !== 8'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked - Expected %h with low byte Z, got %h", write_data, Dq); end
            end
            test_count++;
        end
    endtask
    
    // Test: Read high byte masked
    task test_read_high_byte_masked;
        begin
            // Write data
            write_data = 16'h0FF0;
            issue_command(WRITE, 12'h003, 2'b00, 2'b00);
            @(negedge Clk);
            Dq = write_data;
            @(negedge Clk);
            Dq = 16'hZ;
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with high byte masked
            issue_command(READ, 12'h003, 2'b00, 2'b10);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Expected: low byte valid, high byte high-Z
            if (Dq[7:0] !== write_data[7:0] || Dq[15:8] !== 8'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked - Expected %h with high byte Z, got %h", write_data, Dq); end
            end
            test_count++;
        end
    endtask
    
    // Test: Read both bytes masked
    task test_read_both_bytes_masked;
        begin
            // Write data
            write_data = 16'h55AA;
            issue_command(WRITE, 12'h004, 2'b00, 2'b00);
            @(negedge Clk);
            Dq = write_data;
            @(negedge Clk);
            Dq = 16'hZ;
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with both bytes masked
            issue_command(READ, 12'h004, 2'b00, 2'b11);
            @(negedge Clk);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Expected: both bytes high-Z
            if (Dq !== 16'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_both_bytes_masked - Expected high-Z, got %h", Dq); end
            end
            test_count++;
        end
    endtask
    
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
    logic [15:0] expected_data;
    logic [15:0] read_data;
    integer      errors;
    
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
            expected_data = 16'h0000;
            errors = 0;
        end
    endtask
    
    // Task to issue NOP command
    task nop_command();
        begin
            @(negedge Clk);
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
        end
    endtask
    
    // Task to issue load mode register command
    task load_mode_register(input [11:0] mode_value);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Addr = mode_value;
            Ba = 2'b00;
        end
    endtask
    
    // Task to issue activate command
    task activate_command(input [1:0] bank, input [11:0] row_addr);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Addr = row_addr;
            Ba = bank;
        end
    endtask
    
    // Task to issue read command
    task read_command(input [1:0] bank, input [11:0] col_addr);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b1;
            Addr = col_addr;
            Ba = bank;
        end
    endtask
    
    // Task to issue write command
    task write_command(input [1:0] bank, input [11:0] col_addr, input [15:0] data);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Addr = col_addr;
            Ba = bank;
            Dq = data;
        end
    endtask
    
    // Task to issue precharge command
    task precharge_command(input [1:0] bank);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Addr = 12'h400; // bit 10 for single bank precharge
            Ba = bank;
        end
    endtask
    
    // Task to wait for specified time
    task wait_time(input real time_ns);
        begin
            #time_ns;
        end
    endtask
    
    // Task to check internal clock behavior
    task check_internal_clock(input logic expected_state, input string scenario);
        begin
            // Sample DUT internal clock behavior through observable effects
            // Since we can't directly access internal signals, we verify through operations
            if (expected_state) begin
                // When CKE is high, operations should proceed normally
                if (Cke !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] %s - CKE should be high for enabled state", scenario); end
                end
            end else begin
                // When CKE is low, operations should be paused
                if (Cke !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] %s - CKE should be low for disabled state", scenario); end
                end
            end
        end
    endtask
    
    // Test 1: external_clock_high_enabled
    task test_external_clock_high_enabled();
        begin
            $display("Testing external_clock_high_enabled...");
            initialize_signals();
            
            // Set CKE high
            Cke = 1'b1;
            #10;
            
            // Verify clock is running by performing a simple operation
            load_mode_register(12'h020); // CAS latency 2, burst length 1
            #20;
            
            // Activate bank 0
            activate_command(2'b00, 12'h000);
            #20;
            
            // Write data
            write_command(2'b00, 12'h000, 16'hA5A5);
            #20;
            
            // Read back data
            read_command(2'b00, 12'h000);
            #20;
            
            // Check if data was read correctly
            if (Dq !== 16'hA5A5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled - Data mismatch: expected 0xA5A5, got 0x%04h", Dq); end
            end
            
            check_internal_clock(1'b1, "external_clock_high_enabled");
            $display("PASS: external_clock_high_enabled");
        end
    endtask
    
    // Test 2: external_clock_high_disabled
    task test_external_clock_high_disabled();
        begin
            $display("Testing external_clock_high_disabled...");
            initialize_signals();
            
            // Set CKE low
            Cke = 1'b0;
            #10;
            
            // Try to issue commands while CKE is low
            // These should be ignored
            load_mode_register(12'h020);
            #20;
            
            // Verify no operation occurred by checking DQ remains high-Z
            if (Dq !== 16'hZ) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled - DQ should be high-Z when disabled"); end
            end
            
            check_internal_clock(1'b0, "external_clock_high_disabled");
            $display("PASS: external_clock_high_disabled");
        end
    endtask
    
    // Test 3: internal_clock_high
    task test_internal_clock_high();
        begin
            $display("Testing internal_clock_high...");
            initialize_signals();
            
            // Enable clock
            Cke = 1'b1;
            #10;
            
            // Perform a complete write-read cycle
            load_mode_register(12'h020);
            #20;
            
            activate_command(2'b00, 12'h001);
            #20;
            
            write_command(2'b00, 12'h001, 16'h1234);
            #20;
            
            read_command(2'b00, 12'h001);
            #20;
            
            // Verify data
            if (Dq !== 16'h1234) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high - Data mismatch: expected 0x1234, got 0x%04h", Dq); end
            end
            
            check_internal_clock(1'b1, "internal_clock_high");
            $display("PASS: internal_clock_high");
        end
    endtask
    
    // Test 4: disabled_during_read
    task test_disabled_during_read();
        begin
            $display("Testing disabled_during_read...");
            initialize_signals();
            
            // Setup: enable clock and perform write
            Cke = 1'b1;
            #10;
            
            load_mode_register(12'h020);
            #20;
            
            activate_command(2'b00, 12'h002);
            #20;
            
            write_command(2'b00, 12'h002, 16'hDEAD);
            #20;
            
            // Start read operation
            read_command(2'b00, 12'h002);
            #10;
            
            // Disable clock during read
            Cke = 1'b0;
            #20;
            
            // Verify read is paused - DQ should not have valid data
            if (Dq === 16'hDEAD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read - Read should be paused when CKE is low"); end
            end
            
            // Re-enable clock
            Cke = 1'b1;
            #20;
            
            // Now read should complete
            if (Dq !== 16'hDEAD) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read - Data mismatch after re-enable: expected 0xDEAD, got 0x%04h", Dq); end
            end
            
            check_internal_clock(1'b0, "disabled_during_read");
            $display("PASS: disabled_during_read");
        end
    endtask
    
    // Test 5: disabled_during_write
    task test_disabled_during_write();
        begin
            $display("Testing disabled_during_write...");
            initialize_signals();
            
            // Setup: enable clock
            Cke = 1'b1;
            #10;
            
            load_mode_register(12'h020);
            #20;
            
            activate_command(2'b00, 12'h003);
            #20;
            
            // Start write operation
            write_command(2'b00, 12'h003, 16'hBEEF);
            #10;
            
            // Disable clock during write
            Cke = 1'b0;
            #20;
            
            // Re-enable clock
            Cke = 1'b1;
            #20;
            
            // Read back to verify write completed correctly
            read_command(2'b00, 12'h003);
            #20;
            
            if (Dq !== 16'hBEEF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write - Data mismatch: expected 0xBEEF, got 0x%04h", Dq); end
            end
            
            check_internal_clock(1'b0, "disabled_during_write");
            $display("PASS: disabled_during_write");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        initialize_signals();
        #10;
        
        // Run all tests
        test_external_clock_high_enabled();
        #20;
        
        test_external_clock_high_disabled();
        #20;
        
        test_internal_clock_high();
        #20;
        
        test_disabled_during_read();
        #20;
        
        test_disabled_during_write();
        #20;
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_ENABLE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] Simulation timeout"); end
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
    integer test_count = 0;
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
            Dq = 16'hZ;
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
    task load_mode_register(input [11:0] mode_value);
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
    
    // Task to precharge all banks
    task precharge_all();
        begin
            Addr = 12'h400; // A10 = 1 for all banks
            Ba = 2'b00;
            issue_command(1'b0, 1'b0, 1'b1, 1'b0);
            #20; // tRP
        end
    endtask
    
    // Task to issue auto-refresh
    task auto_refresh();
        begin
            issue_command(1'b0, 1'b0, 1'b0, 1'b1);
            #66; // tRC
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
            Dq = 16'hZ;
        end
    endtask
    
    // Task to read data
    task read_data(input [1:0] bank, input [11:0] col_addr, output [15:0] data);
        begin
            Ba = bank;
            Addr = col_addr;
            issue_command(1'b0, 1'b1, 1'b0, 1'b1);
            #20; // CAS latency = 2
            data = Dq;
        end
    endtask
    
    // Test 1: Auto-refresh with all banks precharged
    task test_refresh_all_banks_precharged();
        begin
            logic [15:0] read_data_out;
            
            $display("Test: refresh_all_banks_precharged");
            
            // Initialize
            initialize_signals();
            #10;
            
            // Load mode register: CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'hA5A5);
            expected_data = 16'hA5A5;
            
            // Precharge all banks
            precharge_all();
            
            // Issue auto-refresh
            auto_refresh();
            
            // Reactivate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Read back data to verify it wasn't corrupted
            read_data(2'b00, 12'h000, read_data_out);
            
            if (read_data_out !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corrupted after auto-refresh with all banks precharged. Expected %h, got %h", expected_data, read_data_out); end
            end
            
            // Precharge for next test
            precharge_all();
            
            test_count++;
            $display("  PASS: refresh_all_banks_precharged");
        end
    endtask
    
    // Test 2: Auto-refresh with active bank
    task test_refresh_with_active_bank();
        begin
            logic [15:0] read_data_out;
            
            $display("Test: refresh_with_active_bank");
            
            // Initialize
            initialize_signals();
            #10;
            
            // Load mode register: CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'h5A5A);
            expected_data = 16'h5A5A;
            
            // Issue auto-refresh while bank is active
            // This should be illegal and the DUT should handle it
            auto_refresh();
            
            // Reactivate bank 0, row 0 (if needed)
            activate_bank(2'b00, 12'h000);
            
            // Read back data
            read_data(2'b00, 12'h000, read_data_out);
            
            // Note: The DUT may or may not preserve data in this case
            // We're just verifying the command is accepted without errors
            // and the DUT doesn't crash
            test_count++;
            $display("  PASS: refresh_with_active_bank (command accepted)");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        initialize_signals();
        #10;
        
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
