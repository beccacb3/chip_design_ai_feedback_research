`timescale 1ns/1ps

module tb_REQ_CLOCK_ENABLE;
    // DUT interface signals
    wire [15:0] Dq;
    logic [15:0] dq_drive;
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
    
    // Drive Dq as tri-state
    assign Dq = dq_drive;
    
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
    task initialize_signals;
        begin
            Addr = 12'h000;
            Ba = 2'b00;
            Cke = 1'b1;
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Dqm = 2'b00;
            dq_drive = 16'hZ;
            expected_data = 16'h0000;
            errors = 0;
        end
    endtask
    
    // Task to issue NOP command
    task nop_command;
        begin
            @(negedge Clk);
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            dq_drive = 16'hZ;
        end
    endtask
    
    // Task to issue precharge all banks command
    task precharge_all;
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Addr = 12'h400; // bit 10 = 1 for all banks
            Ba = 2'b00;
            dq_drive = 16'hZ;
            #20; // tRP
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
            dq_drive = 16'hZ;
            #20; // tMRD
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
            dq_drive = 16'hZ;
            #20; // tRCD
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
            dq_drive = 16'hZ;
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
            dq_drive = data;
            #20; // tWR
        end
    endtask
    
    // Task to issue precharge command for specific bank
    task precharge_command(input [1:0] bank);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Addr = 12'h000; // bit 10 = 0 for single bank
            Ba = bank;
            dq_drive = 16'hZ;
            #20; // tRP
        end
    endtask
    
    // Task to setup memory with data for testing
    task setup_memory(input [1:0] bank, input [11:0] row, input [11:0] col, input [15:0] data);
        begin
            // Ensure all banks are precharged
            precharge_all();
            
            // Load mode register with CAS latency 2, burst length 1
            load_mode_register(12'h020);
            
            // Activate bank
            activate_command(bank, row);
            
            // Write data
            write_command(bank, col, data);
            
            // NOP to complete write
            nop_command();
            #20;
        end
    endtask
    
    // Test scenario: external_clock_high_enabled
    task test_external_clock_high_enabled;
        begin
            $display("Testing external_clock_high_enabled...");
            initialize_signals();
            
            // Set CKE high and verify operations work
            Cke = 1'b1;
            #10;
            
            // Setup memory with data
            setup_memory(2'b00, 12'h000, 12'h000, 16'hA5A5);
            
            // Read data back
            read_command(2'b00, 12'h000);
            #30; // CAS latency 2 + data valid
            
            // Check if data is correct
            if (Dq !== 16'hA5A5) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled - data mismatch");
            end
            
            // Precharge bank 0
            precharge_command(2'b00);
            
            $display("external_clock_high_enabled passed");
        end
    endtask
    
    // Test scenario: external_clock_high_disabled
    task test_external_clock_high_disabled;
        begin
            $display("Testing external_clock_high_disabled...");
            initialize_signals();
            
            // Set CKE low and verify operations are paused
            Cke = 1'b0;
            #10;
            
            // Try to load mode register (should be ignored)
            load_mode_register(12'h020);
            #30;
            
            // Try to activate bank 0 (should be ignored)
            activate_command(2'b00, 12'h000);
            #30;
            
            // Try to write data (should be ignored)
            write_command(2'b00, 12'h000, 16'hA5A5);
            #30;
            
            // Try to read data (should be ignored)
            read_command(2'b00, 12'h000);
            #30;
            
            // Set CKE high and verify operations resume
            Cke = 1'b1;
            #10;
            
            // Now setup memory properly
            setup_memory(2'b00, 12'h000, 12'h000, 16'h5A5A);
            
            // Read data back
            read_command(2'b00, 12'h000);
            #30;
            
            // Check if data is correct
            if (Dq !== 16'h5A5A) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled - data mismatch after resume");
            end
            
            // Precharge bank 0
            precharge_command(2'b00);
            
            $display("external_clock_high_disabled passed");
        end
    endtask
    
    // Test scenario: internal_clock_high
    task test_internal_clock_high;
        begin
            $display("Testing internal_clock_high...");
            initialize_signals();
            
            // Verify internal clock is active when CKE is high
            Cke = 1'b1;
            #10;
            
            // Perform a complete write-read cycle
            setup_memory(2'b01, 12'h100, 12'h100, 16'h1234);
            
            // Read data back
            read_command(2'b01, 12'h100);
            #30;
            
            if (Dq !== 16'h1234) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high - data mismatch");
            end
            
            precharge_command(2'b01);
            
            $display("internal_clock_high passed");
        end
    endtask
    
    // Test scenario: disabled_during_read
    task test_disabled_during_read;
        begin
            $display("Testing disabled_during_read...");
            initialize_signals();
            
            // Setup memory with data
            setup_memory(2'b10, 12'h200, 12'h200, 16'hDEAD);
            
            // Issue read command
            read_command(2'b10, 12'h200);
            #10;
            
            // Disable clock during read operation
            Cke = 1'b0;
            #30;
            
            // Re-enable clock
            Cke = 1'b1;
            #30;
            
            // Check if data is still valid
            if (Dq !== 16'hDEAD) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read - data mismatch");
            end
            
            precharge_command(2'b10);
            
            $display("disabled_during_read passed");
        end
    endtask
    
    // Test scenario: disabled_during_write
    task test_disabled_during_write;
        begin
            $display("Testing disabled_during_write...");
            initialize_signals();
            
            // Setup memory
            precharge_all();
            load_mode_register(12'h020);
            
            activate_command(2'b11, 12'h300);
            
            // Issue write command
            write_command(2'b11, 12'h300, 16'hBEEF);
            #10;
            
            // Disable clock during write operation
            Cke = 1'b0;
            #30;
            
            // Re-enable clock
            Cke = 1'b1;
            #30;
            
            // Read back data to verify write completed
            read_command(2'b11, 12'h300);
            #30;
            
            if (Dq !== 16'hBEEF) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write - data mismatch");
            end
            
            precharge_command(2'b11);
            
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
