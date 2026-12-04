`timescale 1ns/1ps

module tb_REQ_MODE_REGISTER_CONFIG;
    // DUT interface signals
    wire [15:0] Dq;
    logic [15:0] Dq_drive;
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
    
    // Drive Dq bus
    assign Dq = Dq_drive;
    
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
    
    // Task to issue NOP command
    task nop_cmd;
        @(negedge Clk);
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 12'h000;
        Ba = 2'b00;
        Dqm = 2'b00;
        @(posedge Clk);
        #1;
    endtask
    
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
        // Wait for precharge time (tRP = 20ns) plus one clock edge
        #20;
        @(posedge Clk);
        #1;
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
        // Wait for tRCD (20ns) plus one clock edge
        #20;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to check mode register internal state
    task check_mode_register(input [11:0] expected_mode, input string test_name);
        // Access internal signals through hierarchical reference
        if (dut.Mode_reg !== expected_mode) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Mode_reg = %h, expected %h", 
                   test_name, dut.Mode_reg, expected_mode);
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
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst length = %0d, expected %0d", 
                   test_name, actual_bl, expected_bl);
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
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - CAS latency = %0d, expected %0d", 
                   test_name, actual_cl, expected_cl);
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
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Burst type = %0d, expected %0d", 
                   test_name, actual_type, expected_type);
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
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] %s - Write burst mode = %0d, expected %0d", 
                   test_name, actual_mode, expected_mode);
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
        Dq_drive = 16'hZZZZ;
        
        // Wait for initial stabilization
        #20;
        
        // Initialize DUT with NOP commands and CKE assertion
        Cke = 1;
        repeat(3) nop_cmd;
        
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
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] mode register loaded while bank active");
        end
        test_count = test_count + 1;
        $display("INFO: [REQ_MODE_REGISTER_CONFIG] mode_register_not_loaded_when_bank_active passed");
        
        // Precharge to clean up
        precharge_all;
        
        // All tests passed
        $display("PASS: [REQ_MODE_REGISTER_CONFIG]");
        $finish;
    end
    
endmodule
