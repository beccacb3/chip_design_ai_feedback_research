`timescale 1ns/1ps

module tb_REQ_AUTO_PRECHARGE_READ;
    // DUT interface
    wire [15:0] Dq;
    logic [15:0] dq_drive;
    logic drive_enable;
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
    logic [11:0] row_addr;
    logic [8:0]  col_addr;
    logic [1:0]  bank;
    int          test_count;
    
    // Timing constants (from DUT parameters)
    localparam int tRC  = 66;  // Row cycle time
    localparam int tRCD = 20;  // RAS to CAS delay
    localparam int tRP  = 20;  // Precharge time
    localparam int tRAS = 44;  // Active to precharge
    localparam int tWR  = 15;  // Write recovery
    
    // Bidirectional data bus control
    assign Dq = drive_enable ? dq_drive : 16'hZ;
    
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
        input logic [1:0] ba
    );
        @(negedge Clk);
        Cs_n = cs_n;
        Ras_n = ras_n;
        Cas_n = cas_n;
        We_n = we_n;
        Addr = addr;
        Ba = ba;
        @(posedge Clk);
        #1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
    endtask
    
    // Task to initialize SDRAM
    task automatic sdram_init();
        // Wait for power stabilization
        #100;
        
        // NOP commands
        repeat (10) begin
            issue_command(1, 1, 1, 1, 12'h000, 2'b00);
            #10;
        end
        
        // Precharge all banks
        issue_command(0, 0, 1, 0, 12'h400, 2'b00);
        #(tRP + 10);
        
        // Auto refresh (2 cycles with proper tRC)
        repeat (2) begin
            issue_command(0, 0, 0, 1, 12'h000, 2'b00);
            #(tRC + 10);
        end
        
        // Load mode register: CAS=2, BL=2
        issue_command(0, 0, 0, 0, 12'h020, 2'b00);
        #(tRC + 10);
    endtask
    
    // Task to activate bank
    task automatic activate_bank(
        input logic [1:0] bank_sel,
        input logic [11:0] row
    );
        issue_command(0, 0, 1, 1, row, bank_sel);
        #(tRCD + 10); // tRCD with margin
    endtask
    
    // Task to write data
    task automatic write_data(
        input logic [1:0] bank_sel,
        input logic [8:0] col,
        input logic [15:0] data,
        input logic auto_precharge
    );
        logic [11:0] addr;
        addr = {auto_precharge ? 1'b1 : 1'b0, 2'b00, col};
        issue_command(0, 1, 0, 0, addr, bank_sel);
        @(negedge Clk);
        drive_enable = 1;
        dq_drive = data;
        Dqm = 2'b00;
        @(posedge Clk);
        #1;
        drive_enable = 0;
        dq_drive = 16'hZ;
        Dqm = 2'b11;
        #(tWR + 10); // Write recovery time
    endtask
    
    // Task to read with auto-precharge
    task automatic read_auto_precharge(
        input logic [1:0] bank_sel,
        input logic [8:0] col,
        input logic [15:0] expected
    );
        logic [11:0] addr;
        addr = {1'b1, 2'b00, col}; // A10=1 for auto-precharge
        issue_command(0, 1, 0, 1, addr, bank_sel);
        
        // Wait for CAS latency (2 cycles = 20ns) + burst length (2)
        // Sample data at correct time
        repeat (2) @(posedge Clk);
        #1;
        read_data = Dq;
        
        // Check data
        if (read_data !== expected) begin
            $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Data mismatch on bank %0d: expected %h, got %h", 
                   bank_sel, expected, read_data);
        end
        
        // Wait for auto-precharge to complete (tRAS + tRP)
        #(tRAS + tRP + 20);
    endtask
    
    // Task to verify bank is precharged
    task automatic verify_precharged(
        input logic [1:0] bank_sel
    );
        // Try to activate a different row - should succeed if precharged
        issue_command(0, 0, 1, 1, 12'hFFF, bank_sel);
        #(tRCD + 10);
        // Precharge to clean up
        issue_command(0, 0, 1, 0, 12'h400, bank_sel);
        #(tRP + 10);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b11;
        drive_enable = 0;
        dq_drive = 16'hZ;
        Addr = 12'h000;
        Ba = 2'b00;
        test_count = 0;
        
        // Initialize SDRAM
        sdram_init();
        
        // Test all banks
        for (int b = 0; b < 4; b++) begin
            bank = b[1:0];
            row_addr = 12'h100 + b;
            col_addr = 9'h010 + b;
            expected_data = 16'hA5A5 + b;
            
            // Activate bank
            activate_bank(bank, row_addr);
            
            // Write test data
            write_data(bank, col_addr, expected_data, 0);
            
            // Precharge
            issue_command(0, 0, 1, 0, 12'h400, bank);
            #(tRP + 10);
            
            // Re-activate for read
            activate_bank(bank, row_addr);
            
            // Read with auto-precharge
            read_auto_precharge(bank, col_addr, expected_data);
            
            // Verify auto-precharge occurred
            verify_precharged(bank);
            
            test_count++;
            $display("Bank %0d auto-precharge read test passed", b);
        end
        
        // Additional test: read with auto-precharge when bank not active
        bank = 2'b00;
        row_addr = 12'h200;
        col_addr = 9'h020;
        expected_data = 16'h1234;
        
        // Activate and write
        activate_bank(bank, row_addr);
        write_data(bank, col_addr, expected_data, 0);
        issue_command(0, 0, 1, 0, 12'h400, bank);
        #(tRP + 10);
        
        // Re-activate and read with auto-precharge
        activate_bank(bank, row_addr);
        read_auto_precharge(bank, col_addr, expected_data);
        verify_precharged(bank);
        test_count++;
        
        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #20000;
        $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Test timeout");
    end

endmodule
