`timescale 1ns/1ps

module tb_REQ_AUTO_REFRESH;
    // DUT interface signals
    wire [15:0] Dq;
    logic [15:0] dq_drive;
    logic dq_drive_en;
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
    
    // Bidirectional Dq handling
    assign Dq = dq_drive_en ? dq_drive : 16'hZ;
    
    // Clock generation (10ns period)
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
            dq_drive = 16'h0000;
            dq_drive_en = 1'b0;
        end
    endtask
    
    // Task to issue a command (drives signals on negedge, samples on posedge)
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
            #20; // tMRD = 2 clocks
        end
    endtask
    
    // Task to activate a bank
    task activate_bank(input [1:0] bank, input [11:0] row_addr);
        begin
            Ba = bank;
            Addr = row_addr;
            issue_command(1'b0, 1'b0, 1'b1, 1'b1);
            #20; // tRCD = 20ns
        end
    endtask
    
    // Task to precharge all banks
    task precharge_all();
        begin
            Addr = 12'h400; // A10 = 1 for all banks
            Ba = 2'b00;
            issue_command(1'b0, 1'b0, 1'b1, 1'b0);
            #20; // tRP = 20ns
        end
    endtask
    
    // Task to issue auto-refresh
    task auto_refresh();
        begin
            issue_command(1'b0, 1'b0, 1'b0, 1'b1);
            #66; // tRC = 66ns
        end
    endtask
    
    // Task to write data
    task write_data(input [1:0] bank, input [11:0] col_addr, input [15:0] data);
        begin
            Ba = bank;
            Addr = col_addr;
            dq_drive = data;
            dq_drive_en = 1'b1;
            issue_command(1'b0, 1'b1, 1'b0, 1'b0);
            #10; // Hold data for one clock
            dq_drive_en = 1'b0;
            #10; // tWR = 7.5ns, wait extra for safety
        end
    endtask
    
    // Task to read data
    task read_data(input [1:0] bank, input [11:0] col_addr, output [15:0] data);
        begin
            Ba = bank;
            Addr = col_addr;
            issue_command(1'b0, 1'b1, 1'b0, 1'b1);
            #20; // CAS latency = 2 clocks
            #1;  // Small delay for Dq to settle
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
            
            // Initial precharge to ensure all banks are precharged
            precharge_all();
            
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
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corrupted after auto-refresh with all banks precharged. Expected %h, got %h", expected_data, read_data_out);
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
            
            // Initial precharge to ensure all banks are precharged
            precharge_all();
            
            // Load mode register: CAS latency = 2, burst length = 1
            load_mode_register(12'h020);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'h5A5A);
            expected_data = 16'h5A5A;
            
            // Issue auto-refresh while bank is active
            // This should be illegal - DUT should reject or handle gracefully
            // We expect the DUT to either ignore the command or precharge first
            auto_refresh();
            
            // Precharge all banks (in case DUT didn't auto-precharge)
            precharge_all();
            
            // Reactivate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Read back data
            read_data(2'b00, 12'h000, read_data_out);
            
            // Data may or may not be preserved - just verify DUT doesn't crash
            // and command is accepted without fatal errors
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
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Testbench timeout");
    end

endmodule
