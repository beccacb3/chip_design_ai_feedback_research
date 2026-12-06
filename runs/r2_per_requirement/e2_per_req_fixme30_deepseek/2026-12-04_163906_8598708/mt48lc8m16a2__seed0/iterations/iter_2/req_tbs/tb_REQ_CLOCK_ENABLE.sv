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
    
    // Drive Dq bus
    assign Dq = dq_drive;
    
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
        end
    endtask
    
    // Task to issue NOP command
    task nop_command;
        begin
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            @(posedge Clk);
            #1;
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
            @(posedge Clk);
            #1;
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
            @(posedge Clk);
            #1;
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
            @(posedge Clk);
            #1;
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
            dq_drive = data;
            @(posedge Clk);
            #1;
            dq_drive = 16'hZ;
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
            @(posedge Clk);
            #1;
            nop_command();
            nop_command();
        end
    endtask
    
    // Task to wait for read data with proper timing
    task wait_for_read_data(output [15:0] data);
        begin
            // Wait for CAS latency (2 cycles) plus pipeline delay
            repeat (4) @(posedge Clk);
            #1;
            data = Dq;
        end
    endtask
    
    // Task to wait for timing constraints
    task wait_time(input integer delay_ns);
        begin
            repeat (delay_ns / 10) @(posedge Clk);
        end
    endtask
    
    // Test 1: external_clock_high_enabled
    task test_external_clock_high_enabled;
        begin
            $display("  Testing external_clock_high_enabled...");
            initialize_signals();
            
            // Wait for initialization
            repeat (5) @(posedge Clk);
            
            // Load mode register with CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Wait for mode register set
            wait_time(20);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Wait for tRCD (20ns)
            wait_time(20);
            
            // Write data to bank 0, column 0
            write_data = 16'hA5A5;
            write_command(2'b00, 12'h000, write_data);
            
            // Wait for tWR (15ns)
            wait_time(15);
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Wait for tRP (20ns)
            wait_time(20);
            
            // Activate bank 0, row 0 again
            activate_bank(2'b00, 12'h000);
            
            // Wait for tRCD (20ns)
            wait_time(20);
            
            // Read data back
            read_command(2'b00, 12'h000);
            wait_for_read_data(read_data);
            
            // Check if data matches
            if (read_data !== write_data) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled: Data mismatch. Expected %h, got %h", write_data, read_data);
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            $display("  external_clock_high_enabled passed");
        end
    endtask
    
    // Test 2: external_clock_high_disabled
    task test_external_clock_high_disabled;
        begin
            $display("  Testing external_clock_high_disabled...");
            initialize_signals();
            
            // Wait for initialization
            repeat (5) @(posedge Clk);
            
            // Load mode register with CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Wait for mode register set
            wait_time(20);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Wait for tRCD (20ns)
            wait_time(20);
            
            // Write data to bank 0, column 0
            write_data = 16'h5A5A;
            write_command(2'b00, 12'h000, write_data);
            
            // Wait for tWR (15ns)
            wait_time(15);
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Wait for tRP (20ns)
            wait_time(20);
            
            // Activate bank 0, row 0 again
            activate_bank(2'b00, 12'h000);
            
            // Wait for tRCD (20ns)
            wait_time(20);
            
            // Disable clock enable
            Cke = 1'b0;
            
            // Try to issue read command while CKE is low
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b1;
            Ba = 2'b00;
            Addr = 12'h000;
            @(posedge Clk);
            #1;
            
            // Re-enable CKE
            Cke = 1'b1;
            
            // Issue NOP to clear any pending command
            nop_command();
            
            // Now issue proper read command
            read_command(2'b00, 12'h000);
            wait_for_read_data(read_data);
            
            // Check if data matches
            if (read_data !== write_data) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled: Data mismatch. Expected %h, got %h", write_data, read_data);
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            $display("  external_clock_high_disabled passed");
        end
    endtask
    
    // Test 3: internal_clock_high
    task test_internal_clock_high;
        begin
            $display("  Testing internal_clock_high...");
            initialize_signals();
            
            // Wait for initialization
            repeat (5) @(posedge Clk);
            
            // Set CKE high
            Cke = 1'b1;
            
            // Load mode register with CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Wait for mode register set
            wait_time(20);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Wait for tRCD (20ns)
            wait_time(20);
            
            // Write data to bank 0, column 0
            write_data = 16'h1234;
            write_command(2'b00, 12'h000, write_data);
            
            // Wait for tWR (15ns)
            wait_time(15);
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Wait for tRP (20ns)
            wait_time(20);
            
            // Activate bank 0, row 0 again
            activate_bank(2'b00, 12'h000);
            
            // Wait for tRCD (20ns)
            wait_time(20);
            
            // Read data back
            read_command(2'b00, 12'h000);
            wait_for_read_data(read_data);
            
            // Check if data matches
            if (read_data !== write_data) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high: Data mismatch. Expected %h, got %h", write_data, read_data);
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            $display("  internal_clock_high passed");
        end
    endtask
    
    // Test 4: disabled_during_read
    task test_disabled_during_read;
        begin
            $display("  Testing disabled_during_read...");
            initialize_signals();
            
            // Wait for initialization
            repeat (5) @(posedge Clk);
            
            // Load mode register with CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Wait for mode register set
            wait_time(20);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Wait for tRCD (20ns)
            wait_time(20);
            
            // Write data to bank 0, column 0
            write_data = 16'hDEAD;
            write_command(2'b00, 12'h000, write_data);
            
            // Wait for tWR (15ns)
            wait_time(15);
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Wait for tRP (20ns)
            wait_time(20);
            
            // Activate bank 0, row 0 again
            activate_bank(2'b00, 12'h000);
            
            // Wait for tRCD (20ns)
            wait_time(20);
            
            // Issue read command
            read_command(2'b00, 12'h000);
            
            // Disable CKE during read latency period
            Cke = 1'b0;
            repeat (2) @(posedge Clk);
            
            // Re-enable CKE
            Cke = 1'b1;
            
            // Wait for read data
            wait_for_read_data(read_data);
            
            // Check if data matches
            if (read_data !== write_data) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read: Data mismatch. Expected %h, got %h", write_data, read_data);
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            $display("  disabled_during_read passed");
        end
    endtask
    
    // Test 5: disabled_during_write
    task test_disabled_during_write;
        begin
            $display("  Testing disabled_during_write...");
            initialize_signals();
            
            // Wait for initialization
            repeat (5) @(posedge Clk);
            
            // Load mode register with CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Wait for mode register set
            wait_time(20);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Wait for tRCD (20ns)
            wait_time(20);
            
            // Issue write command
            write_data = 16'hBEEF;
            Cs_n = 1'b0;
            Ras_n = 1'b1;
            Cas_n = 1'b0;
            We_n = 1'b0;
            Ba = 2'b00;
            Addr = 12'h000;
            dq_drive = write_data;
            @(posedge Clk);
            #1;
            
            // Disable CKE during write
            Cke = 1'b0;
            repeat (2) @(posedge Clk);
            
            // Re-enable CKE
            Cke = 1'b1;
            dq_drive = 16'hZ;
            nop_command();
            
            // Wait for tWR (15ns)
            wait_time(15);
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Wait for tRP (20ns)
            wait_time(20);
            
            // Activate bank 0, row 0 again
            activate_bank(2'b00, 12'h000);
            
            // Wait for tRCD (20ns)
            wait_time(20);
            
            // Read data back
            read_command(2'b00, 12'h000);
            wait_for_read_data(read_data);
            
            // Check if data matches
            if (read_data !== write_data) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write: Data mismatch. Expected %h, got %h", write_data, read_data);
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] Testbench timeout");
    end

endmodule
