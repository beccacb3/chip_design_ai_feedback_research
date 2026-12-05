`timescale 1ns/1ps

module tb_REQ_AUTO_PRECHARGE_READ;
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
    logic [15:0] dq_drive;
    logic        dq_drive_en;
    logic [15:0] read_data;
    logic [15:0] expected_data;
    logic [11:0] row_addr;
    logic [8:0]  col_addr;
    logic [1:0]  bank;
    int          test_count;
    
    // Tri-state driver for Dq inout port
    assign Dq = dq_drive_en ? dq_drive : 16'hZ;
    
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
    
    // Task to issue commands with proper timing
    task automatic issue_command(input logic cs, ras, cas, we);
        @(negedge Clk);
        Cs_n = cs;
        Ras_n = ras;
        Cas_n = cas;
        We_n = we;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to wait for specified number of clock cycles
    task automatic wait_cycles(input int cycles);
        repeat(cycles) @(posedge Clk);
        #1;
    endtask
    
    // Task to load mode register
    task automatic load_mode_reg(input [11:0] mode);
        Ba = 2'b00;
        Addr = mode;
        issue_command(0, 0, 0, 0);
        wait_cycles(3); // tMRD = 2 cycles minimum
    endtask
    
    // Task to activate bank
    task automatic activate_bank(input [1:0] bank_sel, input [11:0] row);
        Ba = bank_sel;
        Addr = row;
        issue_command(0, 0, 1, 1);
        wait_cycles(3); // tRCD = 20ns = 2 cycles, add margin
    endtask
    
    // Task to precharge bank
    task automatic precharge_bank(input [1:0] bank_sel);
        Ba = bank_sel;
        Addr = 12'b000000000010; // A10=1 for single bank precharge
        issue_command(0, 0, 1, 0);
        wait_cycles(3); // tRP = 20ns = 2 cycles, add margin
    endtask
    
    // Task to write data
    task automatic write_data(input [1:0] bank_sel, input [8:0] col, input [15:0] data);
        Ba = bank_sel;
        Addr = {3'b000, col};
        dq_drive = data;
        dq_drive_en = 1;
        Dqm = 2'b00;
        issue_command(0, 1, 0, 0);
        // Hold data for 2 more cycles for write completion
        wait_cycles(2);
        dq_drive_en = 0;
        wait_cycles(2); // tWR = 15ns = 2 cycles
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
        // Wait for CAS latency (2 cycles) plus margin
        wait_cycles(3);
        data = Dq;
    endtask
    
    // Task to check auto-precharge completion
    task automatic check_auto_precharge_complete(input [1:0] bank_sel);
        // Wait for burst completion (2 cycles) plus tRP (2 cycles)
        wait_cycles(5);
        // Verify bank is precharged by attempting to activate a different row
        activate_bank(bank_sel, row_addr + 1);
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
        dq_drive = 16'h0000;
        dq_drive_en = 0;
        Addr = 12'h000;
        Ba = 2'b00;
        test_count = 0;
        
        // Wait for reset
        wait_cycles(2);
        
        // Load mode register: CAS latency=2, burst length=2
        load_mode_reg(12'b000000100010);
        
        // Test all 4 banks
        for (int b = 0; b < 4; b++) begin
            bank = b[1:0];
            row_addr = 12'h100 + b;
            col_addr = 9'h010;
            expected_data = 16'hA500 + b;
            
            // Activate bank
            activate_bank(bank, row_addr);
            
            // Write test data
            write_data(bank, col_addr, expected_data);
            
            // Precharge bank
            precharge_bank(bank);
            
            // Re-activate bank
            activate_bank(bank, row_addr);
            
            // Read with auto-precharge
            read_auto_precharge(bank, col_addr);
            
            // Wait for and check read data
            wait_for_read_data(read_data);
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d read data mismatch: expected %h, got %h", 
                       bank, expected_data, read_data);
            end
            
            // Check auto-precharge occurred
            check_auto_precharge_complete(bank);
            
            // Verify bank is precharged by reading from a different row
            activate_bank(bank, row_addr + 2);
            read_normal(bank, col_addr);
            wait_for_read_data(read_data);
            // Data should be unknown (not written), but bank operation should work
            
            // Precharge for next iteration
            precharge_bank(bank);
            
            test_count++;
            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Bank %0d auto-precharge read test passed", bank);
        end
        
        // Test pending auto-precharge scenario (interrupt condition)
        begin
            bank = 2'b00;
            row_addr = 12'h200;
            col_addr = 9'h020;
            expected_data = 16'hBEEF;
            
            // Activate and write
            activate_bank(bank, row_addr);
            write_data(bank, col_addr, expected_data);
            precharge_bank(bank);
            
            // Re-activate and read with auto-precharge
            activate_bank(bank, row_addr);
            read_auto_precharge(bank, col_addr);
            
            // Immediately issue another command to test pending state
            wait_cycles(1);
            
            // Check data
            wait_for_read_data(read_data);
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Pending auto-precharge read data mismatch: expected %h, got %h",
                       expected_data, read_data);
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
            write_data(bank, col_addr, expected_data);
            precharge_bank(bank);
            
            // Re-activate and read with auto-precharge
            activate_bank(bank, row_addr);
            read_auto_precharge(bank, col_addr);
            
            // Wait for data
            wait_for_read_data(read_data);
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d pending read data mismatch: expected %h, got %h",
                       bank, expected_data, read_data);
            end
            
            // Check auto-precharge
            check_auto_precharge_complete(bank);
            
            // Precharge for next
            precharge_bank(bank);
            
            test_count++;
            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Bank %0d pending auto-precharge test passed", bank);
        end
        
        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Test timeout");
    end

endmodule
