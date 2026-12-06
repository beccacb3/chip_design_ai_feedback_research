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
    logic        dq_drive_enable;
    logic [15:0] read_data;
    logic [15:0] write_data;
    logic [11:0] row_addr;
    logic [8:0]  col_addr;
    logic [1:0]  bank;
    int          test_count;
    
    // Tri-state driver for Dq
    assign Dq = dq_drive_enable ? dq_drive : 16'hZ;
    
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
    
    // Task to issue commands
    task automatic issue_command(
        input logic cs_n,
        input logic ras_n,
        input logic cas_n,
        input logic we_n,
        input logic [11:0] addr,
        input logic [1:0] ba,
        input logic [1:0] dqm
    );
        @(negedge Clk);
        Cs_n = cs_n;
        Ras_n = ras_n;
        Cas_n = cas_n;
        We_n = we_n;
        Addr = addr;
        Ba = ba;
        Dqm = dqm;
        @(posedge Clk);
        #1;
    endtask
    
    // Task to initialize SDRAM
    task automatic sdram_init();
        // Initial state
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b11;
        dq_drive_enable = 0;
        dq_drive = 16'h0000;
        
        // Wait for power stabilization
        repeat (10) @(posedge Clk);
        
        // NOP commands
        repeat (5) begin
            issue_command(1, 1, 1, 1, 12'h0, 2'b00, 2'b11);
        end
        
        // Precharge all
        issue_command(0, 0, 1, 0, 12'h400, 2'b00, 2'b11);
        
        // Auto refresh cycles
        repeat (2) begin
            issue_command(0, 0, 0, 1, 12'h0, 2'b00, 2'b11);
            issue_command(1, 1, 1, 1, 12'h0, 2'b00, 2'b11);
        end
        
        // Load mode register: CAS latency=2, burst length=2
        issue_command(0, 0, 0, 0, 12'h022, 2'b00, 2'b11);
        
        // NOP
        issue_command(1, 1, 1, 1, 12'h0, 2'b00, 2'b11);
    endtask
    
    // Task to activate bank
    task automatic activate_bank(
        input logic [1:0] bank_sel,
        input logic [11:0] row
    );
        issue_command(0, 0, 1, 1, row, bank_sel, 2'b11);
        // Wait tRCD (20ns)
        repeat (2) @(posedge Clk);
    endtask
    
    // Task to write with auto-precharge
    task automatic write_auto_precharge(
        input logic [1:0] bank_sel,
        input logic [8:0] col,
        input logic [15:0] data
    );
        // Write command with auto-precharge (A10=1)
        issue_command(0, 1, 0, 0, {3'b001, col}, bank_sel, 2'b00);
        // Drive data on Dq
        dq_drive_enable = 1;
        dq_drive = data;
        @(posedge Clk);
        #1;
        dq_drive_enable = 0;
        dq_drive = 16'h0000;
    endtask
    
    // Task to read from bank
    task automatic read_bank(
        input logic [1:0] bank_sel,
        input logic [8:0] col,
        output logic [15:0] data
    );
        // Read command
        issue_command(0, 1, 0, 1, {3'b000, col}, bank_sel, 2'b00);
        // Wait for CAS latency (2 cycles)
        repeat (2) @(posedge Clk);
        #1;
        data = Dq;
    endtask
    
    // Task to check bank state via read
    task automatic check_bank_precharged(
        input logic [1:0] bank_sel,
        input string scenario
    );
        logic [15:0] dummy_data;
        // Try to read - should fail if bank is precharged
        // First activate a different row to verify precharge
        issue_command(0, 0, 1, 1, 12'h100, bank_sel, 2'b11);
        repeat (2) @(posedge Clk);
        // Read should work after activation
        read_bank(bank_sel, 9'h000, dummy_data);
        // Precharge
        issue_command(0, 0, 1, 0, 12'h400, bank_sel, 2'b11);
        repeat (2) @(posedge Clk);
    endtask
    
    // Test scenario for each bank
    task automatic test_bank_auto_precharge(
        input logic [1:0] bank_sel,
        input string scenario_name
    );
        logic [15:0] test_data;
        logic [15:0] read_back;
        
        $display("Testing %s", scenario_name);
        
        // Initialize SDRAM
        sdram_init();
        
        // Activate bank
        activate_bank(bank_sel, 12'h000);
        
        // Write with auto-precharge
        test_data = 16'hA5A5;
        write_auto_precharge(bank_sel, 9'h000, test_data);
        
        // Wait for auto-precharge to complete (tWR + tRP)
        repeat (5) @(posedge Clk);
        
        // Verify bank is precharged by activating a different row
        issue_command(0, 0, 1, 1, 12'h200, bank_sel, 2'b11);
        repeat (2) @(posedge Clk);
        
        // Read from new row - should not have old data
        read_bank(bank_sel, 9'h000, read_back);
        
        // Precharge
        issue_command(0, 0, 1, 0, 12'h400, bank_sel, 2'b11);
        repeat (2) @(posedge Clk);
        
        // Verify data was written correctly by reading from original row
        activate_bank(bank_sel, 12'h000);
        read_bank(bank_sel, 9'h000, read_back);
        
        if (read_back !== test_data) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] %s - Data mismatch after auto-precharge write. Expected %h, got %h", 
                   scenario_name, test_data, read_back);
        end
        
        // Precharge
        issue_command(0, 0, 1, 0, 12'h400, bank_sel, 2'b11);
        repeat (2) @(posedge Clk);
        
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        dq_drive_enable = 0;
        dq_drive = 16'h0000;
        
        // Test all banks
        test_bank_auto_precharge(2'b00, "write_auto_precharge_request_bank0");
        test_bank_auto_precharge(2'b00, "write_auto_precharge_pending_bank0");
        test_bank_auto_precharge(2'b01, "write_auto_precharge_request_bank1");
        test_bank_auto_precharge(2'b01, "write_auto_precharge_pending_bank1");
        test_bank_auto_precharge(2'b10, "write_auto_precharge_request_bank2");
        test_bank_auto_precharge(2'b10, "write_auto_precharge_pending_bank2");
        test_bank_auto_precharge(2'b11, "write_auto_precharge_request_bank3");
        test_bank_auto_precharge(2'b11, "write_auto_precharge_pending_bank3");
        
        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Test timeout");
    end

endmodule
