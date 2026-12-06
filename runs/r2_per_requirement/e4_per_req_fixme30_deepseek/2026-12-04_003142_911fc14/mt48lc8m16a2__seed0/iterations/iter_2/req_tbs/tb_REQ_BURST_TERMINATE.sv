`timescale 1ns/1ps

module tb_REQ_BURST_TERMINATE;
    // DUT interface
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
    
    // Drive Dq through continuous assignment
    assign Dq = dq_drive;
    
    // Testbench control
    logic [15:0] read_data;
    logic [15:0] expected_data;
    logic [15:0] write_data;
    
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
    
    // Command definitions
    localparam CMD_NOP      = 4'b0111;
    localparam CMD_ACTIVE   = 4'b0011;
    localparam CMD_READ     = 4'b0101;
    localparam CMD_WRITE    = 4'b0100;
    localparam CMD_PRECHARGE= 4'b0010;
    localparam CMD_BT       = 4'b0110;
    localparam CMD_LMR      = 4'b0000;
    localparam CMD_REF      = 4'b0001;
    
    // Mode register settings
    localparam CL3_BL2      = 12'b000000100010; // CAS=3, BL=2
    localparam CL2_BL2      = 12'b000000010010; // CAS=2, BL=2
    
    // Timing parameters (in clock cycles)
    localparam tRCD_CYCLES  = 2;
    localparam tRP_CYCLES   = 2;
    localparam tRC_CYCLES   = 7;  // 66ns / 10ns = 6.6, round up to 7
    localparam tWR_CYCLES   = 2;  // 15ns / 10ns = 1.5, round up to 2
    
    // Test state
    logic [11:0] row_addr;
    logic [8:0]  col_addr;
    logic [1:0]  bank;
    
    // Task to issue command
    task automatic issue_cmd(input [3:0] cmd, input [11:0] addr, input [1:0] ba);
        begin
            @(negedge Clk);
            Cs_n = cmd[3];
            Ras_n = cmd[2];
            Cas_n = cmd[1];
            We_n = cmd[0];
            Addr = addr;
            Ba = ba;
            @(posedge Clk);
            #1;
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
        end
    endtask
    
    // Task to wait for tRC timing
    task automatic wait_tRC;
        begin
            repeat(tRC_CYCLES) @(negedge Clk);
        end
    endtask
    
    // Task to wait for tWR timing
    task automatic wait_tWR;
        begin
            repeat(tWR_CYCLES) @(negedge Clk);
        end
    endtask
    
    // Task to initialize SDRAM
    task automatic init_sdram(input [11:0] mode_reg);
        begin
            // Initial state
            Cke = 1;
            Dqm = 2'b00;
            dq_drive = 16'hZ;
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            Addr = 0; Ba = 0;
            
            // Wait for stabilization
            repeat(10) @(negedge Clk);
            
            // Precharge all banks
            issue_cmd(CMD_PRECHARGE, 12'h400, 2'b00);
            wait_tRC;
            
            // Auto refresh (2 cycles with tRC between)
            issue_cmd(CMD_REF, 12'h000, 2'b00);
            wait_tRC;
            issue_cmd(CMD_REF, 12'h000, 2'b00);
            wait_tRC;
            
            // Load mode register
            issue_cmd(CMD_LMR, mode_reg, 2'b00);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Task to activate bank
    task automatic activate_bank(input [1:0] ba, input [11:0] row);
        begin
            issue_cmd(CMD_ACTIVE, row, ba);
            repeat(tRCD_CYCLES) @(negedge Clk);
        end
    endtask
    
    // Task to precharge bank
    task automatic precharge_bank(input [1:0] ba);
        begin
            issue_cmd(CMD_PRECHARGE, 12'h000, ba);
            wait_tRC;
        end
    endtask
    
    // Task to write data
    task automatic write_data_burst(input [1:0] ba, input [8:0] col, input [15:0] data);
        begin
            issue_cmd(CMD_WRITE, {3'b000, col}, ba);
            @(negedge Clk);
            dq_drive = data;
            @(posedge Clk);
            #1;
            dq_drive = 16'hZ;
            wait_tWR;
        end
    endtask
    
    // Task to read data
    task automatic read_data_burst(input [1:0] ba, input [8:0] col);
        begin
            issue_cmd(CMD_READ, {3'b000, col}, ba);
        end
    endtask
    
    // Task to issue burst terminate
    task automatic burst_terminate;
        begin
            issue_cmd(CMD_BT, 12'h000, 2'b00);
        end
    endtask
    
    // Test 1: burst_terminate_cas_latency_3
    task automatic test_burst_terminate_cl3;
        begin
            $display("Testing burst terminate with CAS latency 3...");
            
            // Initialize with CL=3
            init_sdram(CL3_BL2);
            
            // Setup test data
            row_addr = 12'h000;
            col_addr = 9'h000;
            bank = 2'b00;
            write_data = 16'hA5A5;
            
            // Activate bank
            activate_bank(bank, row_addr);
            
            // Write data
            write_data_burst(bank, col_addr, write_data);
            
            // Precharge and re-activate for read
            precharge_bank(bank);
            activate_bank(bank, row_addr);
            
            // Start read burst
            read_data_burst(bank, col_addr);
            
            // Issue burst terminate after 2 cycles (before data output at CL=3)
            repeat(2) @(negedge Clk);
            burst_terminate();
            
            // Check that data output is disabled at the cycle when data would appear
            repeat(1) @(posedge Clk);
            #1;
            if (Dq !== 16'hZ) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Data output not disabled after burst terminate with CL=3");
            end
            
            // Cleanup
            precharge_bank(bank);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Test 2: burst_terminate_cas_latency_2
    task automatic test_burst_terminate_cl2;
        begin
            $display("Testing burst terminate with CAS latency 2...");
            
            // Initialize with CL=2
            init_sdram(CL2_BL2);
            
            // Setup test data
            row_addr = 12'h100;
            col_addr = 9'h010;
            bank = 2'b01;
            write_data = 16'h5A5A;
            
            // Activate bank
            activate_bank(bank, row_addr);
            
            // Write data
            write_data_burst(bank, col_addr, write_data);
            
            // Precharge and re-activate for read
            precharge_bank(bank);
            activate_bank(bank, row_addr);
            
            // Start read burst
            read_data_burst(bank, col_addr);
            
            // Issue burst terminate after 1 cycle (before data output at CL=2)
            repeat(1) @(negedge Clk);
            burst_terminate();
            
            // Check that data output is disabled at the cycle when data would appear
            repeat(1) @(posedge Clk);
            #1;
            if (Dq !== 16'hZ) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Data output not disabled after burst terminate with CL=2");
            end
            
            // Cleanup
            precharge_bank(bank);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Test 3: terminate_active_read
    task automatic test_terminate_active_read;
        begin
            $display("Testing burst terminate during active read...");
            
            // Initialize with CL=3
            init_sdram(CL3_BL2);
            
            // Setup test data
            row_addr = 12'h200;
            col_addr = 9'h020;
            bank = 2'b10;
            write_data = 16'h1234;
            
            // Activate bank
            activate_bank(bank, row_addr);
            
            // Write data
            write_data_burst(bank, col_addr, write_data);
            
            // Precharge and re-activate for read
            precharge_bank(bank);
            activate_bank(bank, row_addr);
            
            // Start read burst
            read_data_burst(bank, col_addr);
            
            // Wait for first data to appear (CL=3)
            repeat(3) @(posedge Clk);
            #1;
            
            // Verify first data
            if (Dq !== write_data) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Read data mismatch before terminate: expected %h, got %h", write_data, Dq);
            end
            
            // Issue burst terminate during active read
            @(negedge Clk);
            burst_terminate();
            
            // Check that data output is disabled after terminate
            repeat(1) @(posedge Clk);
            #1;
            if (Dq !== 16'hZ) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Data output not disabled after terminating active read");
            end
            
            // Cleanup
            precharge_bank(bank);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Test 4: terminate_active_write
    task automatic test_terminate_active_write;
        begin
            $display("Testing burst terminate during active write...");
            
            // Initialize with CL=3
            init_sdram(CL3_BL2);
            
            // Setup test data
            row_addr = 12'h300;
            col_addr = 9'h030;
            bank = 2'b11;
            write_data = 16'h5678;
            
            // Activate bank
            activate_bank(bank, row_addr);
            
            // Start write burst
            issue_cmd(CMD_WRITE, {3'b000, col_addr}, bank);
            @(negedge Clk);
            dq_drive = write_data;
            
            // Issue burst terminate during write
            @(negedge Clk);
            burst_terminate();
            dq_drive = 16'hZ;
            
            // Wait for pipeline to clear
            repeat(3) @(posedge Clk);
            
            // Verify Dq is high-Z immediately after burst terminate
            #1;
            if (Dq !== 16'hZ) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Data output not disabled after terminating active write");
            end
            
            // Wait for tWR before precharge
            wait_tWR;
            
            // Cleanup
            precharge_bank(bank);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        dq_drive = 16'hZ;
        Addr = 0;
        Ba = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        
        // Run tests
        test_burst_terminate_cl3;
        test_burst_terminate_cl2;
        test_terminate_active_read;
        test_terminate_active_write;
        
        // All tests passed
        $display("PASS: [REQ_BURST_TERMINATE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_BURST_TERMINATE] Testbench timeout");
    end

endmodule
