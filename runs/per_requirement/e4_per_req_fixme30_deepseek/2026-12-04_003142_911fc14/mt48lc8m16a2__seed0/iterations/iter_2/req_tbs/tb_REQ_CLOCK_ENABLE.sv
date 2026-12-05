`timescale 1ns/1ps

module tb_REQ_CLOCK_ENABLE;
    // DUT interface signals
    wire [15:0] Dq;
    logic [15:0] dq_drive;
    logic dq_enable;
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
    integer      errors;
    
    // Bidirectional data bus
    assign Dq = dq_enable ? dq_drive : 16'hZ;
    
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
            dq_drive = 16'h0000;
            dq_enable = 1'b0;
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
            Addr = 12'h000;
            Ba = 2'b00;
        end
    endtask
    
    // Task to issue precharge all command
    task precharge_all();
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Addr = 12'h400; // A10=1 for all banks
            Ba = 2'b00;
            #10;
            nop_command();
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
            #10;
            nop_command();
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
            #10;
            nop_command();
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
            dq_enable = 1'b0;
            #10;
            nop_command();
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
            dq_enable = 1'b1;
            #10;
            dq_enable = 1'b0;
            nop_command();
        end
    endtask
    
    // Task to issue precharge command for specific bank
    task precharge_bank(input [1:0] bank);
        begin
            @(negedge Clk);
            Cs_n = 1'b0;
            Ras_n = 1'b0;
            Cas_n = 1'b1;
            We_n = 1'b0;
            Addr = 12'h000; // A10=0 for single bank
            Ba = bank;
            #10;
            nop_command();
        end
    endtask
    
    // Task to wait for specified time
    task wait_time(input real time_ns);
        begin
            #time_ns;
        end
    endtask
    
    // Task to setup SDRAM for operation
    task setup_sdram();
        begin
            // Initialize and precharge all banks
            precharge_all();
            #70; // Wait tRP (20ns) + margin
            
            // Load mode register: CAS latency 2, burst length 1
            load_mode_register(12'h020);
            #30; // Wait tMRD (20ns) + margin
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
            
            // Setup SDRAM
            setup_sdram();
            
            // Activate bank 0, row 0
            activate_command(2'b00, 12'h000);
            #30; // Wait tRCD (20ns) + margin
            
            // Write data
            write_command(2'b00, 12'h000, 16'hA5A5);
            #30; // Wait for write to complete
            
            // Read data
            read_command(2'b00, 12'h000);
            #30; // Wait for CAS latency (2 cycles = 20ns)
            
            // Check if data was read correctly
            if (Dq !== 16'hA5A5) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled - Data mismatch: expected 0xA5A5, got 0x%04h", Dq);
            end
            
            // Precharge bank
            precharge_bank(2'b00);
            #30;
            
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
            #30;
            
            // Verify no operation occurred by checking DQ remains high-Z
            if (Dq !== 16'hZ) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled - DQ should be high-Z when disabled");
            end
            
            // Try to activate and write while disabled
            activate_command(2'b00, 12'h000);
            #30;
            write_command(2'b00, 12'h000, 16'hA5A5);
            #30;
            
            // Re-enable clock
            Cke = 1'b1;
            #30;
            
            // Setup SDRAM properly
            setup_sdram();
            
            // Activate bank 0, row 0
            activate_command(2'b00, 12'h000);
            #30;
            
            // Read back - should not have data since commands were ignored
            read_command(2'b00, 12'h000);
            #30;
            
            if (Dq === 16'hA5A5) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled - Commands should be ignored when CKE is low");
            end
            
            // Precharge bank
            precharge_bank(2'b00);
            #30;
            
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
            
            // Setup SDRAM
            setup_sdram();
            
            // Activate bank 0, row 1
            activate_command(2'b00, 12'h001);
            #30;
            
            // Write data
            write_command(2'b00, 12'h001, 16'h1234);
            #30;
            
            // Read data
            read_command(2'b00, 12'h001);
            #30;
            
            // Verify data
            if (Dq !== 16'h1234) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high - Data mismatch: expected 0x1234, got 0x%04h", Dq);
            end
            
            // Precharge bank
            precharge_bank(2'b00);
            #30;
            
            $display("PASS: internal_clock_high");
        end
    endtask
    
    // Test 4: disabled_during_read
    task test_disabled_during_read();
        begin
            $display("Testing disabled_during_read...");
            initialize_signals();
            
            // Setup: enable clock
            Cke = 1'b1;
            #10;
            
            // Setup SDRAM
            setup_sdram();
            
            // Activate bank 0, row 2
            activate_command(2'b00, 12'h002);
            #30;
            
            // Write data
            write_command(2'b00, 12'h002, 16'hDEAD);
            #30;
            
            // Start read operation
            read_command(2'b00, 12'h002);
            #10;
            
            // Disable clock during read
            Cke = 1'b0;
            #30;
            
            // Verify read is paused - DQ should not have valid data
            if (Dq === 16'hDEAD) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read - Read should be paused when CKE is low");
            end
            
            // Re-enable clock
            Cke = 1'b1;
            #30;
            
            // Now read should complete
            if (Dq !== 16'hDEAD) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read - Data mismatch after re-enable: expected 0xDEAD, got 0x%04h", Dq);
            end
            
            // Precharge bank
            precharge_bank(2'b00);
            #30;
            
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
            
            // Setup SDRAM
            setup_sdram();
            
            // Activate bank 0, row 3
            activate_command(2'b00, 12'h003);
            #30;
            
            // Start write operation
            write_command(2'b00, 12'h003, 16'hBEEF);
            #10;
            
            // Disable clock during write
            Cke = 1'b0;
            #30;
            
            // Re-enable clock
            Cke = 1'b1;
            #30;
            
            // Read back to verify write completed correctly
            read_command(2'b00, 12'h003);
            #30;
            
            if (Dq !== 16'hBEEF) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write - Data mismatch: expected 0xBEEF, got 0x%04h", Dq);
            end
            
            // Precharge bank
            precharge_bank(2'b00);
            #30;
            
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] Simulation timeout");
    end
    
endmodule
