`timescale 1ns/1ps

module tb_REQ_DATA_BUS_CONTROL;
    // DUT interface
    wire [15:0] Dq;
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
    logic [15:0] dq_drive;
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
    
    // Drive Dq through continuous assignment
    assign Dq = dq_drive;
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to issue commands
    task issue_command(input logic cs, ras, we);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = 0;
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
        dq_drive = 16'hZ;
        
        // Wait for stabilization
        repeat (10) @(posedge Clk);
        
        // Load mode register: CAS latency = 2, burst length = 1
        issue_command(0, 0, 0);
        Addr = 12'b000000100000; // CL=2, BL=1
        Ba = 2'b00;
        @(posedge Clk);
        #1;
        
        // Precharge all banks
        issue_command(0, 1, 0);
        Addr[10] = 1; // Precharge all
        @(posedge Clk);
        #1;
        
        // Wait for tRP
        repeat (4) @(posedge Clk);
        
        // Activate bank 0, row 0
        issue_command(0, 1, 1);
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
        issue_command(0, 0, 0);
        Addr = {3'b000, col};
        Ba = 2'b00;
        Dqm = dqm;
        @(posedge Clk);
        #1;
        
        // Drive data
        dq_drive = data;
        @(posedge Clk);
        #1;
        dq_drive = 16'hZ;
        Dqm = 2'b00;
    endtask
    
    // Task to read data
    task perform_read(input [8:0] col, input [1:0] dqm);
        // Read command
        issue_command(0, 0, 1);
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
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s - Expected %h, got %h", check_name, expected, Dq);
        end
    endtask
    
    // Task to check high-impedance state
    task check_high_z(input string check_name);
        // Wait for output to be disabled
        repeat (2) @(posedge Clk);
        #1;
        
        if (Dq !== 16'hZ) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s - Expected high-Z, got %h", check_name, Dq);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_sdram();
        
        // Test 1: read_output_enabled - Verify DQ is driven during read
        write_data(9'h000, 16'hA5A5, 2'b00);
        perform_read(9'h000, 2'b00);
        check_dq(16'hA5A5, "read_output_enabled");
        
        // Test 2: output_disabled_driver_released - Verify DQ goes high-Z after read
        // Issue NOP command
        issue_command(1, 1, 1);
        check_high_z("output_disabled_driver_released");
        
        // Test 3: read_unmasked - Verify full data read without masking
        write_data(9'h001, 16'h3C3C, 2'b00);
        perform_read(9'h001, 2'b00);
        check_dq(16'h3C3C, "read_unmasked");
        
        // Test 4: read_low_byte_masked - Verify low byte is masked
        write_data(9'h002, 16'hF0F0, 2'b00);
        perform_read(9'h002, 2'b01); // Mask low byte
        check_dq(16'hF000, "read_low_byte_masked");
        
        // Test 5: read_high_byte_masked - Verify high byte is masked
        write_data(9'h003, 16'h0F0F, 2'b00);
        perform_read(9'h003, 2'b10); // Mask high byte
        check_dq(16'h000F, "read_high_byte_masked");
        
        // Test 6: read_both_bytes_masked - Verify both bytes are masked
        write_data(9'h004, 16'hFFFF, 2'b00);
        perform_read(9'h004, 2'b11); // Mask both bytes
        check_dq(16'h0000, "read_both_bytes_masked");
        
        // Test write masking
        // Test 7: write_low_byte_masked - Verify low byte is masked during write
        write_data(9'h005, 16'h1234, 2'b01); // Mask low byte
        perform_read(9'h005, 2'b00);
        check_dq(16'h1200, "write_low_byte_masked");
        
        // Test 8: write_high_byte_masked - Verify high byte is masked during write
        write_data(9'h006, 16'h5678, 2'b10); // Mask high byte
        perform_read(9'h006, 2'b00);
        check_dq(16'h0078, "write_high_byte_masked");
        
        // Test 9: write_both_bytes_masked - Verify both bytes are masked during write
        write_data(9'h007, 16'h9ABC, 2'b11); // Mask both bytes
        perform_read(9'h007, 2'b00);
        check_dq(16'h0000, "write_both_bytes_masked");
        
        // Test 10: DQ high-Z before any operation
        issue_command(1, 1, 1);
        check_high_z("dq_high_z_before_operation");
        
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Testbench timeout");
    end

endmodule
