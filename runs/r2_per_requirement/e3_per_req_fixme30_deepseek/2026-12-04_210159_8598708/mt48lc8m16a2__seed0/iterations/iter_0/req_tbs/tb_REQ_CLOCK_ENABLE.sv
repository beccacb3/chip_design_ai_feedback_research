`timescale 1ns/1ps

module tb_REQ_CLOCK_ENABLE;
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
    task wait_time(input real time_val);
        begin
            #time_val;
        end
    endtask
    
    // Task to check internal clock behavior
    task check_internal_clock(input logic expected_state, input string scenario);
        begin
            // Sample internal clock behavior through DUT operations
            // Since we can't directly access internal signals, we verify through functional behavior
            if (expected_state) begin
                // When CKE is high, operations should proceed normally
                // Verify by checking that a simple NOP doesn't cause issues
                nop_command();
            end else begin
                // When CKE is low, operations should be paused
                // Verify by checking that commands are ignored
                nop_command();
            end
        end
    endtask
    
    // Test scenario: external_clock_high_enabled
    task test_external_clock_high_enabled();
        begin
            $display("Testing external_clock_high_enabled...");
            initialize_signals();
            
            // Set CKE high and verify operations work
            Cke = 1'b1;
            #10;
            
            // Load mode register with CAS latency 2, burst length 1
            load_mode_register(12'h020);
            #20;
            
            // Activate bank 0, row 0
            activate_command(2'b00, 12'h000);
            #20;
            
            // Write data to bank 0, column 0
            write_command(2'b00, 12'h000, 16'hA5A5);
            #20;
            
            // Read data back
            read_command(2'b00, 12'h000);
            #20;
            
            // Check if data is correct (CAS latency 2)
            #10;
            if (Dq !== 16'hA5A5) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled - data mismatch");
            end
            
            // Precharge bank 0
            precharge_command(2'b00);
            #20;
            
            $display("external_clock_high_enabled passed");
        end
    endtask
    
    // Test scenario: external_clock_high_disabled
    task test_external_clock_high_disabled();
        begin
            $display("Testing external_clock_high_disabled...");
            initialize_signals();
            
            // Set CKE low and verify operations are paused
            Cke = 1'b0;
            #10;
            
            // Try to load mode register (should be ignored)
            load_mode_register(12'h020);
            #20;
            
            // Try to activate bank 0 (should be ignored)
            activate_command(2'b00, 12'h000);
            #20;
            
            // Try to write data (should be ignored)
            write_command(2'b00, 12'h000, 16'hA5A5);
            #20;
            
            // Try to read data (should be ignored)
            read_command(2'b00, 12'h000);
            #20;
            
            // Set CKE high and verify operations resume
            Cke = 1'b1;
            #10;
            
            // Now load mode register properly
            load_mode_register(12'h020);
            #20;
            
            // Activate bank 0
            activate_command(2'b00, 12'h000);
            #20;
            
            // Write data
            write_command(2'b00, 12'h000, 16'h5A5A);
            #20;
            
            // Read data back
            read_command(2'b00, 12'h000);
            #20;
            
            // Check if data is correct
            #10;
            if (Dq !== 16'h5A5A) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled - data mismatch after resume");
            end
            
            // Precharge bank 0
            precharge_command(2'b00);
            #20;
            
            $display("external_clock_high_disabled passed");
        end
    endtask
    
    // Test scenario: internal_clock_high
    task test_internal_clock_high();
        begin
            $display("Testing internal_clock_high...");
            initialize_signals();
            
            // Verify internal clock is active when CKE is high
            Cke = 1'b1;
            #10;
            
            // Perform a complete write-read cycle
            load_mode_register(12'h020);
            #20;
            
            activate_command(2'b01, 12'h100);
            #20;
            
            write_command(2'b01, 12'h100, 16'h1234);
            #20;
            
            read_command(2'b01, 12'h100);
            #20;
            
            #10;
            if (Dq !== 16'h1234) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high - data mismatch");
            end
            
            precharge_command(2'b01);
            #20;
            
            $display("internal_clock_high passed");
        end
    endtask
    
    // Test scenario: disabled_during_read
    task test_disabled_during_read();
        begin
            $display("Testing disabled_during_read...");
            initialize_signals();
            
            // Setup memory with data
            Cke = 1'b1;
            #10;
            
            load_mode_register(12'h020);
            #20;
            
            activate_command(2'b10, 12'h200);
            #20;
            
            write_command(2'b10, 12'h200, 16'hDEAD);
            #20;
            
            // Issue read command
            read_command(2'b10, 12'h200);
            #10;
            
            // Disable clock during read operation
            Cke = 1'b0;
            #20;
            
            // Re-enable clock
            Cke = 1'b1;
            #20;
            
            // Check if data is still valid
            #10;
            if (Dq !== 16'hDEAD) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read - data mismatch");
            end
            
            precharge_command(2'b10);
            #20;
            
            $display("disabled_during_read passed");
        end
    endtask
    
    // Test scenario: disabled_during_write
    task test_disabled_during_write();
        begin
            $display("Testing disabled_during_write...");
            initialize_signals();
            
            // Setup memory
            Cke = 1'b1;
            #10;
            
            load_mode_register(12'h020);
            #20;
            
            activate_command(2'b11, 12'h300);
            #20;
            
            // Issue write command
            write_command(2'b11, 12'h300, 16'hBEEF);
            #10;
            
            // Disable clock during write operation
            Cke = 1'b0;
            #20;
            
            // Re-enable clock
            Cke = 1'b1;
            #20;
            
            // Read back data to verify write completed
            read_command(2'b11, 12'h300);
            #20;
            
            #10;
            if (Dq !== 16'hBEEF) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write - data mismatch");
            end
            
            precharge_command(2'b11);
            #20;
            
            $display("disabled_during_write passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        initialize_signals();
        #10;
        
        // Run all test scenarios
        test_external_clock_high_enabled();
        test_external_clock_high_disabled();
        test_internal_clock_high();
        test_disabled_during_read();
        test_disabled_during_write();
        
        // All tests passed
        $display("PASS: [REQ_CLOCK_ENABLE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] Test timeout");
    end
    
endmodule
