`timescale 1ns/1ps

module tb_mt48lc8m16a2;

    // DUT interface
    wire [15:0] Dq;
    logic [15:0] dq_drive;
    logic [15:0] dq_read;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Bidirectional DQ handling
    assign Dq = dq_drive;
    assign dq_read = Dq;
    
    // Testbench constants
    localparam CLK_PERIOD = 10.0;
    localparam tRCD_CYCLES = 2;  // tRCD = 20ns, CLK = 10ns
    localparam tRP_CYCLES = 2;   // tRP = 20ns
    localparam tRAS_CYCLES = 5;  // tRAS = 44ns, min 5 cycles
    localparam tRC_CYCLES = 7;   // tRC = 66ns
    localparam tRRD_CYCLES = 2;  // tRRD = 15ns, min 2 cycles
    localparam tMRD_CYCLES = 2;  // tMRD = 2 cycles
    localparam tWR_CYCLES = 2;   // tWR = 15ns, min 2 cycles
    
    // Commands
    localparam CMD_NOP      = 4'b0111;
    localparam CMD_ACT      = 4'b0011;
    localparam CMD_READ     = 4'b0101;
    localparam CMD_WRITE    = 4'b0100;
    localparam CMD_PRECHARGE= 4'b0010;
    localparam CMD_REFRESH  = 4'b0001;
    localparam CMD_LMR      = 4'b0000;
    
    // Mode register settings
    localparam CAS_LATENCY = 2;
    localparam BURST_LENGTH = 1;
    localparam MODE_REG = (CAS_LATENCY << 4) | (BURST_LENGTH);
    
    // Test data
    logic [15:0] test_data [0:3];
    logic [15:0] read_data_var;
    logic [15:0] expected_data;
    
    // Error tracking
    int error_count = 0;
    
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
        forever #(CLK_PERIOD/2) Clk = ~Clk;
    end
    
    // Task to issue command - signals held stable through clock edge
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
    
    // Task to initialize SDRAM
    task automatic init_sdram();
        begin
            // Initial state
            Cke = 1;
            Dqm = 2'b00;
            dq_drive = 16'hZ;
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            Addr = 0; Ba = 0;
            
            // Wait for power stabilization
            repeat(10) @(posedge Clk);
            
            // Precharge all banks
            issue_cmd(CMD_PRECHARGE, 12'h400, 2'b00);
            repeat(tRP_CYCLES) @(posedge Clk);
            
            // Auto refresh (2 cycles)
            issue_cmd(CMD_REFRESH, 12'h000, 2'b00);
            repeat(tRC_CYCLES) @(posedge Clk);
            issue_cmd(CMD_REFRESH, 12'h000, 2'b00);
            repeat(tRC_CYCLES) @(posedge Clk);
            
            // Load mode register
            issue_cmd(CMD_LMR, MODE_REG, 2'b00);
            repeat(tMRD_CYCLES) @(posedge Clk);
        end
    endtask
    
    // Task to activate bank
    task automatic activate_bank(input [1:0] bank, input [11:0] row);
        begin
            issue_cmd(CMD_ACT, row, bank);
            repeat(tRCD_CYCLES) @(posedge Clk);
        end
    endtask
    
    // Task to write data - drive data at same time as command
    task automatic write_data(input [1:0] bank, input [11:0] col, input [15:0] data, input [1:0] dqm);
        begin
            @(negedge Clk);
            Cs_n = CMD_WRITE[3];
            Ras_n = CMD_WRITE[2];
            Cas_n = CMD_WRITE[1];
            We_n = CMD_WRITE[0];
            Addr = col;
            Ba = bank;
            dq_drive = data;
            Dqm = dqm;
            @(posedge Clk);
            #1;
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            dq_drive = 16'hZ;
            Dqm = 2'b00;
        end
    endtask
    
    // Task to read data
    task automatic perform_read(input [1:0] bank, input [11:0] col, output [15:0] data);
        begin
            issue_cmd(CMD_READ, col, bank);
            repeat(CAS_LATENCY) @(posedge Clk);
            #1;
            data = dq_read;
        end
    endtask
    
    // Task to precharge bank with proper timing
    task automatic precharge_bank(input [1:0] bank);
        begin
            // Wait for tWR after write operations
            repeat(tWR_CYCLES) @(posedge Clk);
            issue_cmd(CMD_PRECHARGE, 12'h000, bank);
            repeat(tRP_CYCLES) @(posedge Clk);
        end
    endtask
    
    // Check task
    task automatic check_value(input [15:0] actual, input [15:0] expected, input string msg);
        begin
            if (actual !== expected) begin
                $display("ERROR: %s - Expected: %h, Actual: %h", msg, expected, actual);
                error_count++;
                $fatal(1, "FAIL: %s", msg);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        logic [15:0] temp_data;
        logic [15:0] test_patterns [0:7];
        
        // Initialize test patterns
        test_patterns[0] = 16'h0000;
        test_patterns[1] = 16'hFFFF;
        test_patterns[2] = 16'hAAAA;
        test_patterns[3] = 16'h5555;
        test_patterns[4] = 16'h1234;
        test_patterns[5] = 16'h5678;
        test_patterns[6] = 16'h9ABC;
        test_patterns[7] = 16'hDEF0;
        
        // Initialize DUT
        init_sdram();
        
        // Test 1: Basic write/read in Bank 0
        $display("Test 1: Basic write/read in Bank 0");
        activate_bank(2'b00, 12'h000);
        write_data(2'b00, 12'h000, test_patterns[0], 2'b00);
        perform_read(2'b00, 12'h000, temp_data);
        check_value(temp_data, test_patterns[0], "Basic write/read Bank 0");
        precharge_bank(2'b00);
        
        // Test 2: Write/read in all banks
        $display("Test 2: Write/read in all banks");
        for (int bank = 0; bank < 4; bank++) begin
            activate_bank(bank[1:0], 12'h001);
            write_data(bank[1:0], 12'h000, test_patterns[bank+1], 2'b00);
            perform_read(bank[1:0], 12'h000, temp_data);
            check_value(temp_data, test_patterns[bank+1], $sformatf("Write/read Bank %0d", bank));
            precharge_bank(bank[1:0]);
        end
        
        // Test 3: Multiple rows in same bank
        $display("Test 3: Multiple rows in same bank");
        activate_bank(2'b00, 12'h002);
        write_data(2'b00, 12'h000, test_patterns[0], 2'b00);
        precharge_bank(2'b00);
        
        activate_bank(2'b00, 12'h003);
        write_data(2'b00, 12'h000, test_patterns[1], 2'b00);
        perform_read(2'b00, 12'h000, temp_data);
        check_value(temp_data, test_patterns[1], "Row 3 data");
        precharge_bank(2'b00);
        
        activate_bank(2'b00, 12'h002);
        perform_read(2'b00, 12'h000, temp_data);
        check_value(temp_data, test_patterns[0], "Row 2 data preserved");
        precharge_bank(2'b00);
        
        // Test 4: Data mask functionality
        $display("Test 4: Data mask functionality");
        activate_bank(2'b01, 12'h004);
        // First write known data to both locations
        write_data(2'b01, 12'h000, 16'hFFFF, 2'b00);
        write_data(2'b01, 12'h001, 16'hFFFF, 2'b00);
        // Now mask all bits on second write
        write_data(2'b01, 12'h001, 16'h0000, 2'b11);  // Mask all bits
        perform_read(2'b01, 12'h000, temp_data);
        check_value(temp_data, 16'hFFFF, "Masked write - byte 0");
        perform_read(2'b01, 12'h001, temp_data);
        check_value(temp_data, 16'hFFFF, "Masked write - byte 1 (should retain old value)");
        precharge_bank(2'b01);
        
        // Test 5: Partial data mask
        $display("Test 5: Partial data mask");
        activate_bank(2'b10, 12'h005);
        write_data(2'b10, 12'h000, 16'hAAAA, 2'b00);
        write_data(2'b10, 12'h000, 16'h5555, 2'b01);  // Mask lower byte
        perform_read(2'b10, 12'h000, temp_data);
        check_value(temp_data, 16'h55AA, "Partial mask lower byte");
        precharge_bank(2'b10);
        
        // Test 6: Auto precharge (write with AP)
        $display("Test 6: Auto precharge");
        activate_bank(2'b11, 12'h006);
        write_data(2'b11, 12'h000 | 12'h400, test_patterns[2], 2'b00);  // Write with AP
        repeat(tRP_CYCLES + tWR_CYCLES + 2) @(posedge Clk);
        
        // Bank should be precharged now, try to activate different row
        activate_bank(2'b11, 12'h007);
        perform_read(2'b11, 12'h000, temp_data);
        check_value(temp_data, test_patterns[2], "Auto precharge write data");
        precharge_bank(2'b11);
        
        // Test 7: Burst read (BL=1, so single data)
        $display("Test 7: Burst read");
        activate_bank(2'b00, 12'h008);
        write_data(2'b00, 12'h000, test_patterns[3], 2'b00);
        write_data(2'b00, 12'h001, test_patterns[4], 2'b00);
        perform_read(2'b00, 12'h000, temp_data);
        check_value(temp_data, test_patterns[3], "Burst read first data");
        perform_read(2'b00, 12'h001, temp_data);
        check_value(temp_data, test_patterns[4], "Burst read second data");
        precharge_bank(2'b00);
        
        // Test 8: Refresh operation
        $display("Test 8: Refresh operation");
        activate_bank(2'b00, 12'h009);
        write_data(2'b00, 12'h000, test_patterns[5], 2'b00);
        precharge_bank(2'b00);
        
        // Perform refresh
        issue_cmd(CMD_REFRESH, 12'h000, 2'b00);
        repeat(tRC_CYCLES) @(posedge Clk);
        
        // Verify data after refresh
        activate_bank(2'b00, 12'h009);
        perform_read(2'b00, 12'h000, temp_data);
        check_value(temp_data, test_patterns[5], "Data after refresh");
        precharge_bank(2'b00);
        
        // Test 9: CKE low (clock suspend)
        $display("Test 9: CKE low");
        activate_bank(2'b01, 12'h00A);
        write_data(2'b01, 12'h000, test_patterns[6], 2'b00);
        
        // Suspend clock
        Cke = 0;
        repeat(5) @(posedge Clk);
        Cke = 1;
        repeat(2) @(posedge Clk);
        
        perform_read(2'b01, 12'h000, temp_data);
        check_value(temp_data, test_patterns[6], "Data after clock suspend");
        precharge_bank(2'b01);
        
        // Test 10: Multiple writes to same location
        $display("Test 10: Multiple writes to same location");
        activate_bank(2'b10, 12'h00B);
        write_data(2'b10, 12'h000, test_patterns[0], 2'b00);
        write_data(2'b10, 12'h000, test_patterns[1], 2'b00);
        write_data(2'b10, 12'h000, test_patterns[2], 2'b00);
        perform_read(2'b10, 12'h000, temp_data);
        check_value(temp_data, test_patterns[2], "Last write wins");
        precharge_bank(2'b10);
        
        // Test 11: Different columns in same row
        $display("Test 11: Different columns in same row");
        activate_bank(2'b11, 12'h00C);
        for (int col = 0; col < 4; col++) begin
            write_data(2'b11, col[11:0], test_patterns[col], 2'b00);
        end
        for (int col = 0; col < 4; col++) begin
            perform_read(2'b11, col[11:0], temp_data);
            check_value(temp_data, test_patterns[col], $sformatf("Column %0d data", col));
        end
        precharge_bank(2'b11);
        
        // Test 12: Bank isolation
        $display("Test 12: Bank isolation");
        activate_bank(2'b00, 12'h00D);
        write_data(2'b00, 12'h000, test_patterns[0], 2'b00);
        
        activate_bank(2'b01, 12'h00D);
        write_data(2'b01, 12'h000, test_patterns[1], 2'b00);
        
        perform_read(2'b00, 12'h000, temp_data);
        check_value(temp_data, test_patterns[0], "Bank 0 data isolated");
        
        perform_read(2'b01, 12'h000, temp_data);
        check_value(temp_data, test_patterns[1], "Bank 1 data isolated");
        
        precharge_bank(2'b00);
        precharge_bank(2'b01);
        
        // Test 13: Read after precharge
        $display("Test 13: Read after precharge");
        activate_bank(2'b00, 12'h00E);
        write_data(2'b00, 12'h000, test_patterns[7], 2'b00);
        precharge_bank(2'b00);
        
        // Try to read from precharged bank (should fail or return unknown)
        issue_cmd(CMD_READ, 12'h000, 2'b00);
        repeat(CAS_LATENCY) @(posedge Clk);
        #1;
        temp_data = dq_read;
        // Data should be high-Z or unknown since bank is precharged
        if (temp_data !== 16'hZ && temp_data !== 16'hXXXX) begin
            $display("ERROR: Read from precharged bank returned %h", temp_data);
            $fatal(1, "FAIL: Read from precharged bank should return high-Z");
        end
        
        // Test 14: Mode register settings
        $display("Test 14: Mode register settings");
        // Verify CAS latency by checking read timing
        activate_bank(2'b00, 12'h00F);
        write_data(2'b00, 12'h000, test_patterns[0], 2'b00);
        
        // Read with CAS latency 2
        issue_cmd(CMD_READ, 12'h000, 2'b00);
        repeat(1) @(posedge Clk);  // 1 cycle after read
        #1;
        temp_data = dq_read;
        if (temp_data !== 16'hZ) begin
            $display("ERROR: Data available too early (CAS latency violation)");
            $fatal(1, "FAIL: CAS latency violation");
        end
        repeat(1) @(posedge Clk);  // 2 cycles after read
        #1;
        temp_data = dq_read;
        check_value(temp_data, test_patterns[0], "CAS latency 2 read");
        precharge_bank(2'b00);
        
        // Test 15: NOP operation
        $display("Test 15: NOP operation");
        issue_cmd(CMD_NOP, 12'h000, 2'b00);
        repeat(2) @(posedge Clk);
        
        // Test 16: Write with DQM masking during write
        $display("Test 16: Write with DQM masking");
        activate_bank(2'b00, 12'h010);
        write_data(2'b00, 12'h000, 16'hFFFF, 2'b00);
        write_data(2'b00, 12'h000, 16'h0000, 2'b10);  // Mask upper byte
        perform_read(2'b00, 12'h000, temp_data);
        check_value(temp_data, 16'h00FF, "Upper byte masked");
        precharge_bank(2'b00);
        
        // Test 17: Consecutive reads
        $display("Test 17: Consecutive reads");
        activate_bank(2'b01, 12'h011);
        write_data(2'b01, 12'h000, test_patterns[0], 2'b00);
        write_data(2'b01, 12'h001, test_patterns[1], 2'b00);
        
        perform_read(2'b01, 12'h000, temp_data);
        check_value(temp_data, test_patterns[0], "First consecutive read");
        perform_read(2'b01, 12'h001, temp_data);
        check_value(temp_data, test_patterns[1], "Second consecutive read");
        precharge_bank(2'b01);
        
        // Test 18: Write then read different data
        $display("Test 18: Write then read different data");
        activate_bank(2'b10, 12'h012);
        write_data(2'b10, 12'h000, test_patterns[0], 2'b00);
        write_data(2'b10, 12'h001, test_patterns[1], 2'b00);
        write_data(2'b10, 12'h002, test_patterns[2], 2'b00);
        
        perform_read(2'b10, 12'h001, temp_data);
        check_value(temp_data, test_patterns[1], "Middle data");
        perform_read(2'b10, 12'h000, temp_data);
        check_value(temp_data, test_patterns[0], "First data");
        perform_read(2'b10, 12'h002, temp_data);
        check_value(temp_data, test_patterns[2], "Last data");
        precharge_bank(2'b10);
        
        // Test 19: All banks active simultaneously
        $display("Test 19: All banks active simultaneously");
        for (int bank = 0; bank < 4; bank++) begin
            activate_bank(bank[1:0], 12'h013);
            write_data(bank[1:0], 12'h000, test_patterns[bank], 2'b00);
        end
        
        // Read from all banks
        for (int bank = 0; bank < 4; bank++) begin
            perform_read(bank[1:0], 12'h000, temp_data);
            check_value(temp_data, test_patterns[bank], $sformatf("All banks active - Bank %0d", bank));
        end
        
        // Precharge all
        for (int bank = 0; bank < 4; bank++) begin
            precharge_bank(bank[1:0]);
        end
        
        // Test 20: Data integrity with random patterns
        $display("Test 20: Data integrity with random patterns");
        activate_bank(2'b00, 12'h014);
        for (int i = 0; i < 8; i++) begin
            write_data(2'b00, i[11:0], test_patterns[i], 2'b00);
        end
        for (int i = 0; i < 8; i++) begin
            perform_read(2'b00, i[11:0], temp_data);
            check_value(temp_data, test_patterns[i], $sformatf("Pattern %0d", i));
        end
        precharge_bank(2'b00);
        
        // Test 21: Write with all DQM combinations
        $display("Test 21: Write with all DQM combinations");
        activate_bank(2'b01, 12'h015);
        // Initialize all locations with known data first
        write_data(2'b01, 12'h000, 16'hFFFF, 2'b00);
        write_data(2'b01, 12'h001, 16'hFFFF, 2'b00);
        write_data(2'b01, 12'h002, 16'hFFFF, 2'b00);
        write_data(2'b01, 12'h003, 16'hFFFF, 2'b00);
        
        // Now apply masked writes
        write_data(2'b01, 12'h001, 16'h0000, 2'b01);
        write_data(2'b01, 12'h002, 16'h0000, 2'b10);
        write_data(2'b01, 12'h003, 16'h0000, 2'b11);
        
        perform_read(2'b01, 12'h000, temp_data);
        check_value(temp_data, 16'hFFFF, "DQM=00");
        perform_read(2'b01, 12'h001, temp_data);
        check_value(temp_data, 16'hFF00, "DQM=01");
        perform_read(2'b01, 12'h002, temp_data);
        check_value(temp_data, 16'h00FF, "DQM=10");
        perform_read(2'b01, 12'h003, temp_data);
        check_value(temp_data, 16'hFFFF, "DQM=11 (retains old value)");
        precharge_bank(2'b01);
        
        // Test 22: Row activation with different rows
        $display("Test 22: Row activation with different rows");
        for (int row = 0; row < 4; row++) begin
            activate_bank(2'b10, row[11:0]);
            write_data(2'b10, 12'h000, test_patterns[row], 2'b00);
            precharge_bank(2'b10);
        end
        
        for (int row = 0; row < 4; row++) begin
            activate_bank(2'b10, row[11:0]);
            perform_read(2'b10, 12'h000, temp_data);
            check_value(temp_data, test_patterns[row], $sformatf("Row %0d data", row));
            precharge_bank(2'b10);
        end
        
        // Test 23: Write to same row different columns
        $display("Test 23: Write to same row different columns");
        activate_bank(2'b11, 12'h016);
        for (int col = 0; col < 4; col++) begin
            write_data(2'b11, col[11:0], test_patterns[col], 2'b00);
        end
        
        // Read back in reverse order
        for (int col = 3; col >= 0; col--) begin
            perform_read(2'b11, col[11:0], temp_data);
            check_value(temp_data, test_patterns[col], $sformatf("Reverse read col %0d", col));
        end
        precharge_bank(2'b11);
        
        // Test 24: Verify data persistence across operations
        $display("Test 24: Data persistence across operations");
        activate_bank(2'b00, 12'h017);
        write_data(2'b00, 12'h000, test_patterns[0], 2'b00);
        precharge_bank(2'b00);
        
        // Perform other operations
        activate_bank(2'b01, 12'h018);
        write_data(2'b01, 12'h000, test_patterns[1], 2'b00);
        precharge_bank(2'b01);
        
        // Verify original data
        activate_bank(2'b00, 12'h017);
        perform_read(2'b00, 12'h000, temp_data);
        check_value(temp_data, test_patterns[0], "Data persistence");
        precharge_bank(2'b00);
        
        // Test 25: High-Z state when not reading
        $display("Test 25: High-Z state when not reading");
        activate_bank(2'b00, 12'h019);
        write_data(2'b00, 12'h000, test_patterns[0], 2'b00);
        
        // After write, DQ should be high-Z
        #1;
        if (dq_read !== 16'hZ) begin
            $display("ERROR: DQ not high-Z after write");
            $fatal(1, "FAIL: DQ should be high-Z after write");
        end
        precharge_bank(2'b00);
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $display("ERROR: Simulation timeout");
        $fatal(1, "FAIL: Simulation timeout");
    end

endmodule
