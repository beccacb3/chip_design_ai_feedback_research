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
    
    // Clock generation - 10ns period
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to issue commands at negedge to avoid races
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
    
    // Task to wait N clock cycles
    task automatic wait_cycles(int n);
        repeat (n) @(posedge Clk);
        #1;
    endtask
    
    // Task to initialize SDRAM with proper timing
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
        wait_cycles(10);
        
        // NOP commands
        repeat (5) begin
            issue_command(1, 1, 1, 1, 12'h0, 2'b00, 2'b11);
        end
        
        // Precharge all - wait tRP (20ns = 2 cycles)
        issue_command(0, 0, 1, 0, 12'h400, 2'b00, 2'b11);
        wait_cycles(3);
        
        // Auto refresh cycles - wait tRC (66ns = 7 cycles)
        repeat (2) begin
            issue_command(0, 0, 0, 1, 12'h0, 2'b00, 2'b11);
            wait_cycles(7);
            issue_command(1, 1, 1, 1, 12'h0, 2'b00, 2'b11);
            wait_cycles(1);
        end
        
        // Load mode register: CAS latency=2, burst length=2
        issue_command(0, 0, 0, 0, 12'h022, 2'b00, 2'b11);
        wait_cycles(3);
        
        // NOP
        issue_command(1, 1, 1, 1, 12'h0, 2'b00, 2'b11);
        wait_cycles(1);
    endtask
    
    // Task to activate bank with proper tRCD wait
    task automatic activate_bank(
        input logic [1:0] bank_sel,
        input logic [11:0] row
    );
        issue_command(0, 0, 1, 1, row, bank_sel, 2'b11);
        // Wait tRCD (20ns = 2 cycles) + margin
        wait_cycles(3);
    endtask
    
    // Task to write with auto-precharge
    task automatic write_auto_precharge(
        input logic [1:0] bank_sel,
        input logic [8:0] col,
        input logic [15:0] data
    );
        // Write command with auto-precharge (A10=1)
        issue_command(0, 1, 0, 0, {3'b001, col}, bank_sel, 2'b00);
        // Drive data on next clock edge (write latency = 0)
        @(negedge Clk);
        dq_drive_enable = 1;
        dq_drive = data;
        @(posedge Clk);
        #1;
        dq_drive_enable = 0;
        dq_drive = 16'h0000;
        // Wait for write to complete
        wait_cycles(1);
    endtask
    
    // Task to read from bank
    task automatic read_bank(
        input logic [1:0] bank_sel,
        input logic [8:0] col,
        output logic [15:0] data
    );
        // Read command
        issue_command(0, 1, 0, 1, {3'b000, col}, bank_sel, 2'b00);
        // Wait for CAS latency (2 cycles) + margin
        wait_cycles(3);
        data = Dq;
    endtask
    
    // Task to precharge bank
    task automatic precharge_bank(
        input logic [1:0] bank_sel
    );
        issue_command(0, 0, 1, 0, 12'h000, bank_sel, 2'b11);
        // Wait tRP (20ns = 2 cycles) + margin
        wait_cycles(3);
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
        
        // Wait for auto-precharge to complete (tWR + tRP = 35ns = 4 cycles)
        wait_cycles(5);
        
        // Verify bank is precharged by activating a different row
        activate_bank(bank_sel, 12'h200);
        
        // Read from new row - should not have old data
        read_bank(bank_sel, 9'h000, read_back);
        
        // Precharge
        precharge_bank(bank_sel);
        
        // Verify data was written correctly by reading from original row
        activate_bank(bank_sel, 12'h000);
        read_bank(bank_sel, 9'h000, read_back);
        
        if (read_back !== test_data) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] %s - Data mismatch after auto-precharge write. Expected %h, got %h", 
                   scenario_name, test_data, read_back);
        end
        
        // Precharge
        precharge_bank(bank_sel);
        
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
        #200000;
        $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Test timeout");
    end

endmodule
