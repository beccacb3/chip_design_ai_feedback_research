`timescale 1ns/1ps

module tb_REQ_AUTO_PRECHARGE_WRITE;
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
    logic [15:0] read_data;
    logic [15:0] write_data;
    int test_count;
    
    // Drive Dq with tri-state
    assign Dq = dq_drive;
    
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
        dq_drive = 16'hZZZZ;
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
    
    // Task to precharge all banks
    task precharge_all();
        issue_command(0, 0, 1, 0, 2'b00, 12'h400); // A10=1 for all banks
        #20; // tRP
    endtask
    
    // Task to load mode register (CAS=2, BL=2)
    task load_mode_register();
        issue_command(0, 0, 0, 0, 2'b00, 12'h020); // BL=2, CAS=2
        #20; // tMRD
    endtask
    
    // Task to activate bank
    task activate_bank(input logic [1:0] bank, input logic [11:0] row);
        issue_command(0, 0, 1, 1, bank, row);
        #20; // tRCD
    endtask
    
    // Task to write with auto-precharge
    task write_auto_precharge(input logic [1:0] bank, input logic [11:0] col, input logic [15:0] data);
        logic [11:0] addr;
        // Set data before command
        @(negedge Clk);
        dq_drive = data;
        // Write command with auto-precharge (A10=1)
        addr = {1'b0, col[8:0], 1'b1, 1'b0}; // A10=1 for auto-precharge
        issue_command(0, 1, 0, 0, bank, addr);
        @(posedge Clk);
        #1;
        dq_drive = 16'hZZZZ;
    endtask
    
    // Task to read with auto-precharge
    task read_auto_precharge(input logic [1:0] bank, input logic [11:0] col);
        logic [11:0] addr;
        addr = {1'b0, col[8:0], 1'b1, 1'b0}; // A10=1 for auto-precharge
        issue_command(0, 1, 0, 1, bank, addr);
    endtask
    
    // Task to precharge bank
    task precharge_bank(input logic [1:0] bank);
        issue_command(0, 0, 1, 0, bank, 12'h400); // A10=1 for all banks
        #20; // tRP
    endtask
    
    // Task to check bank state after auto-precharge
    task check_auto_precharge(input logic [1:0] bank, input logic [11:0] row, input logic [11:0] col, input logic [15:0] expected_data);
        logic [15:0] actual_data;
        
        // Wait for auto-precharge to complete (tRAS + tRP + burst)
        #100;
        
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
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank %0d data mismatch after auto-precharge write. Expected %h, got %h", bank, expected_data, actual_data);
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
        #100;
        
        // Try to read without activation (should fail or return unknown)
        read_auto_precharge(bank, test_col);
        #20;
        @(negedge Clk);
        read_data = Dq;
        #1;
        
        // Since bank is precharged, data should be unknown
        if (read_data !== 16'hZZZZ) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank %0d not precharged after auto-precharge write. Read returned %h", bank, read_data);
        end
        
        // Clean up
        precharge_bank(bank);
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        
        // Initialize DUT
        initialize_dut();
        
        // Precharge all banks before LMR
        precharge_all();
        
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
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 0 auto-precharge flag not set during pending state");
        end
        #70; // Wait for completion
        if (dut.Auto_precharge[0] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 0 auto-precharge flag not cleared after completion");
        end
        precharge_bank(2'b00);
        test_count++;
        
        // Bank 1 pending
        activate_bank(2'b01, 12'h101);
        write_auto_precharge(2'b01, 12'h011, 16'h2222);
        #30;
        if (dut.Auto_precharge[1] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 1 auto-precharge flag not set during pending state");
        end
        #70;
        if (dut.Auto_precharge[1] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 1 auto-precharge flag not cleared after completion");
        end
        precharge_bank(2'b01);
        test_count++;
        
        // Bank 2 pending
        activate_bank(2'b10, 12'h102);
        write_auto_precharge(2'b10, 12'h012, 16'h3333);
        #30;
        if (dut.Auto_precharge[2] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 2 auto-precharge flag not set during pending state");
        end
        #70;
        if (dut.Auto_precharge[2] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 2 auto-precharge flag not cleared after completion");
        end
        precharge_bank(2'b10);
        test_count++;
        
        // Bank 3 pending
        activate_bank(2'b11, 12'h103);
        write_auto_precharge(2'b11, 12'h013, 16'h4444);
        #30;
        if (dut.Auto_precharge[3] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 3 auto-precharge flag not set during pending state");
        end
        #70;
        if (dut.Auto_precharge[3] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Bank 3 auto-precharge flag not cleared after completion");
        end
        precharge_bank(2'b11);
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Test timeout");
    end

endmodule
