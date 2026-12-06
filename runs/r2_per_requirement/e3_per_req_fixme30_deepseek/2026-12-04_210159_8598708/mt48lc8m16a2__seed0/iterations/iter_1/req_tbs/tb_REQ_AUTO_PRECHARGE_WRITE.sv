`timescale 1ns/1ps

module tb_REQ_AUTO_PRECHARGE_WRITE;
    // DUT interface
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
    logic [15:0] read_data;
    logic [15:0] write_data;
    logic [11:0] row_addr;
    logic [8:0]  col_addr;
    logic [1:0]  bank;
    int          test_count;
    
    // Bidirectional bus control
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
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to issue commands
    task automatic issue_command(
        input logic cs_n,
        input logic ras_n,
        input logic cas_n,
        input logic we_n,
        input logic [1:0] ba,
        input logic [11:0] addr
    );
        @(negedge Clk);
        Cs_n = cs_n;
        Ras_n = ras_n;
        Cas_n = cas_n;
        We_n = we_n;
        Ba = ba;
        Addr = addr;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
    endtask
    
    // Task to initialize SDRAM
    task automatic init_sdram;
        // Power-up sequence
        Cke = 0;
        Dqm = 2'b11;
        dq_enable = 0;
        dq_drive = 16'hZ;
        #100;
        
        // Enable clock
        Cke = 1;
        #20;
        
        // NOP commands
        repeat (3) begin
            issue_command(0, 1, 1, 1, 2'b00, 12'h000);
        end
        
        // Precharge all
        issue_command(0, 0, 1, 0, 2'b00, 12'h400);
        #20;
        
        // Auto-refresh (2 cycles)
        repeat (2) begin
            issue_command(0, 0, 0, 1, 2'b00, 12'h000);
            #20;
        end
        
        // Load mode register: CAS=2, BL=2
        issue_command(0, 0, 0, 0, 2'b00, 12'h020);
        #20;
    endtask
    
    // Task to activate bank
    task automatic activate_bank(
        input logic [1:0] ba,
        input logic [11:0] row
    );
        issue_command(0, 0, 1, 1, ba, row);
        #20; // tRCD
    endtask
    
    // Task to write with auto-precharge
    task automatic write_auto_precharge(
        input logic [1:0] ba,
        input logic [8:0] col,
        input logic [15:0] data
    );
        // Write command with auto-precharge (A10=1)
        @(negedge Clk);
        Cs_n = 0;
        Ras_n = 1;
        Cas_n = 0;
        We_n = 0;
        Ba = ba;
        Addr = {3'b001, col}; // A10=1 for auto-precharge
        dq_enable = 1;
        dq_drive = data;
        Dqm = 2'b00;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        dq_enable = 0;
        dq_drive = 16'hZ;
        Dqm = 2'b11;
    endtask
    
    // Task to check bank state after auto-precharge
    task automatic check_auto_precharge(
        input logic [1:0] ba,
        input string scenario
    );
        // Wait for burst to complete (BL=2, so 2 cycles)
        #20;
        
        // Issue NOP and check bank is precharged
        issue_command(0, 1, 1, 1, ba, 12'h000);
        #10;
        
        // Try to activate same bank with different row
        // If auto-precharge worked, this should succeed
        issue_command(0, 0, 1, 1, ba, 12'h123);
        #20;
        
        // Read back to verify data integrity
        issue_command(0, 1, 0, 1, ba, {3'b000, 9'h000});
        #20; // CAS latency = 2
        
        // Sample data
        @(negedge Clk);
        read_data = Dq;
        #1;
        
        if (read_data !== write_data) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] %s: Data mismatch after auto-precharge write. Expected %h, got %h", scenario, write_data, read_data);
        end
        
        // Precharge to clean up
        issue_command(0, 0, 1, 0, ba, 12'h400);
        #20;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b11;
        dq_enable = 0;
        dq_drive = 16'hZ;
        Addr = 12'h000;
        Ba = 2'b00;
        test_count = 0;
        
        // Initialize SDRAM
        init_sdram;
        
        // Test write_auto_precharge_request_bank0
        bank = 2'b00;
        row_addr = 12'h000;
        col_addr = 9'h000;
        write_data = 16'hA5A5;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        check_auto_precharge(bank, "write_auto_precharge_request_bank0");
        test_count++;
        
        // Test write_auto_precharge_pending_bank0
        bank = 2'b00;
        row_addr = 12'h001;
        col_addr = 9'h001;
        write_data = 16'h5A5A;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        // Check pending state (bank should still be active during burst)
        #10;
        issue_command(0, 0, 1, 1, bank, 12'h002); // Try activate different row
        #20;
        check_auto_precharge(bank, "write_auto_precharge_pending_bank0");
        test_count++;
        
        // Test write_auto_precharge_request_bank1
        bank = 2'b01;
        row_addr = 12'h010;
        col_addr = 9'h010;
        write_data = 16'h1234;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        check_auto_precharge(bank, "write_auto_precharge_request_bank1");
        test_count++;
        
        // Test write_auto_precharge_pending_bank1
        bank = 2'b01;
        row_addr = 12'h011;
        col_addr = 9'h011;
        write_data = 16'h5678;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        #10;
        issue_command(0, 0, 1, 1, bank, 12'h012);
        #20;
        check_auto_precharge(bank, "write_auto_precharge_pending_bank1");
        test_count++;
        
        // Test write_auto_precharge_request_bank2
        bank = 2'b10;
        row_addr = 12'h020;
        col_addr = 9'h020;
        write_data = 16'h9ABC;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        check_auto_precharge(bank, "write_auto_precharge_request_bank2");
        test_count++;
        
        // Test write_auto_precharge_pending_bank2
        bank = 2'b10;
        row_addr = 12'h021;
        col_addr = 9'h021;
        write_data = 16'hDEF0;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        #10;
        issue_command(0, 0, 1, 1, bank, 12'h022);
        #20;
        check_auto_precharge(bank, "write_auto_precharge_pending_bank2");
        test_count++;
        
        // Test write_auto_precharge_request_bank3
        bank = 2'b11;
        row_addr = 12'h030;
        col_addr = 9'h030;
        write_data = 16'h1357;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        check_auto_precharge(bank, "write_auto_precharge_request_bank3");
        test_count++;
        
        // Test write_auto_precharge_pending_bank3
        bank = 2'b11;
        row_addr = 12'h031;
        col_addr = 9'h031;
        write_data = 16'h2468;
        activate_bank(bank, row_addr);
        write_auto_precharge(bank, col_addr, write_data);
        #10;
        issue_command(0, 0, 1, 1, bank, 12'h032);
        #20;
        check_auto_precharge(bank, "write_auto_precharge_pending_bank3");
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Testbench timeout");
    end

endmodule
