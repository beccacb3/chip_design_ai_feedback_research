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
    logic [15:0] read_data_out;
    logic [15:0] expected_data;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DQ bus control
    assign Dq = dq_drive_en ? dq_drive : 16'hZZZZ;
    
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
    task load_mode_reg(input [11:0] mode_value);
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
    
    // Task to precharge a bank
    task precharge_bank(input [1:0] bank);
        begin
            Ba = bank;
            Addr = 12'h400; // A10 = 1 for single bank precharge
            issue_command(1'b0, 1'b1, 1'b1, 1'b0);
            #20; // tRP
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
            #10;
            dq_drive_en = 1'b0;
        end
    endtask
    
    // Task to read data
    task read_mem_data(input [1:0] bank, input [11:0] col_addr, output [15:0] data);
        begin
            Ba = bank;
            Addr = col_addr;
            issue_command(1'b0, 1'b1, 1'b0, 1'b1);
            #30; // CAS latency 3
            data = Dq;
        end
    endtask
    
    // Task to issue auto-refresh
    task auto_refresh();
        begin
            issue_command(1'b0, 1'b0, 1'b0, 1'b1);
            #66; // tRC
        end
    endtask
    
    // Test 1: Refresh with all banks precharged
    task test_refresh_all_banks_precharged();
        begin
            $display("Testing refresh with all banks precharged...");
            
            // Initialize
            initialize_signals();
            #20;
            
            // Load mode register (CAS latency 3, burst length 1)
            load_mode_reg(12'h030);
            
            // Activate bank 0 and write data
            activate_bank(2'b00, 12'h000);
            write_data(2'b00, 12'h000, 16'hA5A5);
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            // Issue auto-refresh
            auto_refresh();
            
            // Verify data integrity after refresh
            activate_bank(2'b00, 12'h000);
            read_mem_data(2'b00, 12'h000, read_data_out);
            
            if (read_data_out !== 16'hA5A5) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data mismatch after refresh with precharged banks. Expected 0xA5A5, got 0x%04h", read_data_out);
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            $display("  Refresh with all banks precharged: PASSED");
        end
    endtask
    
    // Test 2: Refresh with active bank
    task test_refresh_with_active_bank();
        begin
            $display("Testing refresh with active bank...");
            
            // Initialize
            initialize_signals();
            #20;
            
            // Load mode register (CAS latency 3, burst length 1)
            load_mode_reg(12'h030);
            
            // Activate bank 0 and write data
            activate_bank(2'b00, 12'h000);
            write_data(2'b00, 12'h000, 16'h5A5A);
            
            // Issue auto-refresh while bank 0 is still active
            auto_refresh();
            
            // Verify data integrity after refresh
            activate_bank(2'b00, 12'h000);
            read_mem_data(2'b00, 12'h000, read_data_out);
            
            if (read_data_out !== 16'h5A5A) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data mismatch after refresh with active bank. Expected 0x5A5A, got 0x%04h", read_data_out);
            end
            
            // Precharge bank 0
            precharge_bank(2'b00);
            
            $display("  Refresh with active bank: PASSED");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        initialize_signals();
        #20;
        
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
