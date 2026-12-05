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
    logic [15:0] expected_data;
    logic [15:0] data_out;
    integer      errors;
    
    // Drive Dq with tri-state logic
    assign Dq = dq_drive_en ? dq_drive : 16'hZ;
    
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
    
    // Task to issue commands
    task automatic issue_command;
        input cs, ras, cas, we;
        input [11:0] addr;
        input [1:0] ba;
        input cke;
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Addr = addr;
            Ba = ba;
            Cke = cke;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to initialize SDRAM
    task automatic init_sdram;
        begin
            // Initial state: all signals high, CKE high
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            Addr = 0; Ba = 0; Dqm = 0; Cke = 1;
            dq_drive = 16'hZ;
            dq_drive_en = 0;
            
            // Wait for stabilization
            repeat (10) @(posedge Clk);
            
            // Load mode register: CAS latency 2, burst length 1
            issue_command(0, 0, 0, 0, 12'h020, 2'b00, 1);
            
            // Precharge all banks
            issue_command(0, 0, 1, 0, 12'h400, 2'b00, 1);
            
            // Wait for precharge time (tRP = 20ns)
            #25;
        end
    endtask
    
    // Task to activate a bank
    task automatic activate_bank;
        input [1:0] bank;
        input [11:0] row;
        begin
            issue_command(0, 0, 1, 1, row, bank, 1);
            #25; // Wait for tRCD
        end
    endtask
    
    // Task to write data
    task automatic write_data;
        input [1:0] bank;
        input [11:0] col;
        input [15:0] data;
        begin
            // Write command
            issue_command(0, 1, 0, 0, col, bank, 1);
            // Drive data
            @(negedge Clk);
            dq_drive = data;
            dq_drive_en = 1;
            @(posedge Clk);
            #1;
            dq_drive_en = 0;
            dq_drive = 16'hZ;
        end
    endtask
    
    // Task to read data
    task automatic read_data_task;
        input [1:0] bank;
        input [11:0] col;
        output [15:0] data;
        begin
            // Read command
            issue_command(0, 1, 0, 1, col, bank, 1);
            // Wait for CAS latency (2 cycles)
            @(posedge Clk);
            @(posedge Clk);
            #1;
            data = Dq;
        end
    endtask
    
    // Task to issue auto-refresh
    task automatic auto_refresh;
        begin
            issue_command(0, 0, 0, 1, 12'h000, 2'b00, 1);
        end
    endtask
    
    // Task to check refresh with all banks precharged
    task automatic check_refresh_all_precharged;
        begin
            $display("Checking auto-refresh with all banks precharged...");
            
            // Initialize SDRAM
            init_sdram();
            
            // Issue auto-refresh command
            auto_refresh();
            
            // Wait for refresh time (tRC = 66ns)
            #70;
            
            // Verify we can still access memory after refresh
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'hA5A5);
            
            // Read back and verify
            read_data_task(2'b00, 12'h000, data_out);
            if (data_out !== 16'hA5A5) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data mismatch after refresh with all banks precharged. Expected 0xA5A5, got 0x%04h", data_out);
            end
            
            // Precharge bank 0
            issue_command(0, 0, 1, 0, 12'h000, 2'b00, 1);
            #25;
            
            $display("Auto-refresh with all banks precharged: PASSED");
        end
    endtask
    
    // Task to check refresh with active bank
    task automatic check_refresh_with_active_bank;
        begin
            $display("Checking auto-refresh with active bank...");
            
            // Initialize SDRAM
            init_sdram();
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data before refresh
            write_data(2'b00, 12'h000, 16'h5A5A);
            
            // Try to issue auto-refresh while bank is active
            // According to SDRAM spec, refresh should only be issued when all banks are precharged
            // The DUT may ignore this command or behave in a defined manner
            auto_refresh();
            
            // Wait for refresh time
            #70;
            
            // Verify data is still intact (refresh should not corrupt data)
            read_data_task(2'b00, 12'h000, data_out);
            if (data_out !== 16'h5A5A) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corrupted after refresh with active bank. Expected 0x5A5A, got 0x%04h", data_out);
            end
            
            // Precharge bank 0
            issue_command(0, 0, 1, 0, 12'h000, 2'b00, 1);
            #25;
            
            $display("Auto-refresh with active bank: PASSED");
        end
    endtask
    
    // Main test sequence
    initial begin
        errors = 0;
        dq_drive = 16'hZ;
        dq_drive_en = 0;
        
        // Run test scenarios
        check_refresh_all_precharged();
        check_refresh_with_active_bank();
        
        // All tests passed
        $display("PASS: [REQ_AUTO_REFRESH]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Test timeout");
    end
    
endmodule
