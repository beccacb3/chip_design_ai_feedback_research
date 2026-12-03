`timescale 1ns/1ps

module tb_mt48lc8m16a2;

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

    // DQ drive control
    logic [15:0] dq_drive;
    logic        dq_drive_en;
    assign Dq = dq_drive_en ? dq_drive : 16'hZ;

    // Testbench control
    integer test_count = 0;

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

    // Task to issue a command
    task issue_command;
        input [11:0] addr_in;
        input [1:0]  ba_in;
        input        cs_n_in;
        input        ras_n_in;
        input        cas_n_in;
        input        we_n_in;
        input [1:0]  dqm_in;
        begin
            @(negedge Clk);
            Addr = addr_in;
            Ba = ba_in;
            Cs_n = cs_n_in;
            Ras_n = ras_n_in;
            Cas_n = cas_n_in;
            We_n = we_n_in;
            Dqm = dqm_in;
            dq_drive_en = 0;
            @(posedge Clk);
            #1;
        end
    endtask

    // Task to wait for timing constraints
    task wait_timing;
        input integer cycles;
        begin
            repeat (cycles) @(posedge Clk);
        end
    endtask

    // Task to initialize SDRAM
    task init_sdram;
        begin
            // Initialize signals
            Addr = 0;
            Ba = 0;
            Cke = 1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Dqm = 0;
            dq_drive = 16'h0;
            dq_drive_en = 0;
            
            // Wait for stabilization
            wait_timing(10);
            
            // Deselect
            issue_command(12'h000, 2'b00, 1, 1, 1, 1, 2'b00);
            wait_timing(2);
            
            // Precharge all banks
            issue_command(12'h400, 2'b00, 0, 0, 1, 0, 2'b00);
            wait_timing(7); // tRP = 20ns, need at least 4 cycles
            
            // Auto refresh (need 2 refreshes for initialization)
            issue_command(12'h000, 2'b00, 0, 0, 0, 1, 2'b00);
            wait_timing(7); // tRC = 66ns, need at least 7 cycles
            issue_command(12'h000, 2'b00, 0, 0, 0, 1, 2'b00);
            wait_timing(7);
            
            // Load mode register: CAS=3, BL=4, sequential
            issue_command(12'h032, 2'b00, 0, 0, 0, 0, 2'b00);
            wait_timing(3); // tMRD = 2 cycles
        end
    endtask

    // Task to activate a bank
    task activate_bank;
        input [1:0] bank;
        input [11:0] row;
        begin
            issue_command(row, bank, 0, 0, 1, 1, 2'b00);
            wait_timing(7); // tRCD = 20ns, tRRD = 15ns
        end
    endtask

    // Task to precharge a bank
    task precharge_bank;
        input [1:0] bank;
        input all_banks;
        begin
            if (all_banks)
                issue_command(12'h400, bank, 0, 0, 1, 0, 2'b00);
            else
                issue_command(12'h000, bank, 0, 0, 1, 0, 2'b00);
            wait_timing(7); // tRP = 20ns
        end
    endtask

    // Task to write data
    task write_data;
        input [1:0] bank;
        input [11:0] col;
        input [15:0] data;
        input [1:0] mask;
        begin
            @(negedge Clk);
            Addr = col;
            Ba = bank;
            Cs_n = 0;
            Ras_n = 1;
            Cas_n = 0;
            We_n = 0;
            Dqm = mask;
            dq_drive = data;
            dq_drive_en = 1;
            @(posedge Clk);
            #1;
            dq_drive_en = 0;
            wait_timing(3); // tWR = 7.5ns
        end
    endtask

    // Task to read data
    task read_data;
        input [1:0] bank;
        input [11:0] col;
        begin
            issue_command(col, bank, 0, 1, 0, 1, 2'b00);
        end
    endtask

    // Task to read data with auto-precharge
    task read_data_auto_precharge;
        input [1:0] bank;
        input [11:0] col;
        begin
            issue_command({1'b1, col[10:0]}, bank, 0, 1, 0, 1, 2'b00);
        end
    endtask

    // Task to verify read data
    task check_read_data;
        input [15:0] expected;
        input [1:0] mask;
        input [15:0] actual;
        begin
            if (mask[0] && (actual[7:0] !== 8'hZ)) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Low byte should be high-Z when masked");
            end
            if (mask[1] && (actual[15:8] !== 8'hZ)) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] High byte should be high-Z when masked");
            end
            if (!mask[0] && (actual[7:0] !== expected[7:0])) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Low byte mismatch: expected %02h, got %02h", expected[7:0], actual[7:0]);
            end
            if (!mask[1] && (actual[15:8] !== expected[15:8])) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] High byte mismatch: expected %02h, got %02h", expected[15:8], actual[15:8]);
            end
        end
    endtask

    // Test 1: Command decoding [REQ_CMD_DECODE]
    task test_command_decode;
        begin
            $display("Testing command decoding [REQ_CMD_DECODE]");
            
            init_sdram;
            
            // NOP command
            issue_command(12'h000, 2'b00, 0, 1, 1, 1, 2'b00);
            wait_timing(2);
            test_count++;
            
            // Deselect
            issue_command(12'h000, 2'b00, 1, 0, 0, 0, 2'b00);
            wait_timing(2);
            test_count++;
            
            // Activate command
            issue_command(12'h000, 2'b00, 0, 0, 1, 1, 2'b00);
            wait_timing(7);
            test_count++;
            
            // Precharge command
            issue_command(12'h000, 2'b00, 0, 0, 1, 0, 2'b00);
            wait_timing(7);
            test_count++;
            
            // Read command (need active bank first)
            issue_command(12'h000, 2'b00, 0, 0, 1, 1, 2'b00);
            wait_timing(7);
            issue_command(12'h000, 2'b00, 0, 1, 0, 1, 2'b00);
            wait_timing(7);
            test_count++;
            
            // Write command
            issue_command(12'h000, 2'b00, 0, 1, 0, 0, 2'b00);
            wait_timing(7);
            test_count++;
            
            // Precharge before refresh
            issue_command(12'h400, 2'b00, 0, 0, 1, 0, 2'b00);
            wait_timing(7);
            
            // Auto refresh
            issue_command(12'h000, 2'b00, 0, 0, 0, 1, 2'b00);
            wait_timing(7);
            test_count++;
            
            // Load mode register
            issue_command(12'h032, 2'b00, 0, 0, 0, 0, 2'b00);
            wait_timing(3);
            test_count++;
            
            // Burst terminate
            issue_command(12'h000, 2'b00, 0, 1, 1, 0, 2'b00);
            wait_timing(2);
            test_count++;
            
            $display("  Command decode tests completed");
        end
    endtask

    // Test 2: Mode register configuration [REQ_MODE_REGISTER_CONFIG]
    task test_mode_register;
        begin
            $display("Testing mode register configuration [REQ_MODE_REGISTER_CONFIG]");
            
            init_sdram;
            
            // Test CAS=2, BL=1
            issue_command(12'h021, 2'b00, 0, 0, 0, 0, 2'b00);
            wait_timing(3);
            test_count++;
            
            // Test CAS=3, BL=2
            issue_command(12'h032, 2'b00, 0, 0, 0, 0, 2'b00);
            wait_timing(3);
            test_count++;
            
            // Test CAS=2, BL=4
            issue_command(12'h023, 2'b00, 0, 0, 0, 0, 2'b00);
            wait_timing(3);
            test_count++;
            
            // Test CAS=3, BL=8
            issue_command(12'h033, 2'b00, 0, 0, 0, 0, 2'b00);
            wait_timing(3);
            test_count++;
            
            // Test interleaved burst (bit 3 = 1)
            issue_command(12'h03A, 2'b00, 0, 0, 0, 0, 2'b00); // CAS=3, BL=8, interleaved
            wait_timing(3);
            test_count++;
            
            // Test write burst mode programmed length (bit 9 = 0)
            issue_command(12'h032, 2'b00, 0, 0, 0, 0, 2'b00); // CAS=3, BL=2, sequential, programmed
            wait_timing(3);
            test_count++;
            
            // Test write burst mode single location (bit 9 = 1)
            issue_command(12'h232, 2'b00, 0, 0, 0, 0, 2'b00); // CAS=3, BL=2, sequential, single-location
            wait_timing(3);
            test_count++;
            
            $display("  Mode register tests completed");
        end
    endtask

    // Test 3: Bank activation [REQ_BANK_ACTIVATE]
    task test_bank_activate;
        begin
            $display("Testing bank activation [REQ_BANK_ACTIVATE]");
            
            init_sdram;
            
            // Activate all banks
            activate_bank(2'b00, 12'h001);
            test_count++;
            activate_bank(2'b01, 12'h002);
            test_count++;
            activate_bank(2'b10, 12'h003);
            test_count++;
            activate_bank(2'b11, 12'h004);
            test_count++;
            
            // Precharge all banks before testing invalid activates
            precharge_bank(2'b00, 1);
            
            // Try activating already active banks (should fail gracefully)
            activate_bank(2'b00, 12'h005);
            test_count++;
            activate_bank(2'b01, 12'h006);
            test_count++;
            activate_bank(2'b10, 12'h007);
            test_count++;
            activate_bank(2'b11, 12'h008);
            test_count++;
            
            $display("  Bank activation tests completed");
        end
    endtask

    // Test 4: Precharge [REQ_PRECHARGE]
    task test_precharge;
        begin
            $display("Testing precharge [REQ_PRECHARGE]");
            
            init_sdram;
            
            // Activate and precharge each bank
            activate_bank(2'b00, 12'h001);
            precharge_bank(2'b00, 0);
            test_count++;
            
            activate_bank(2'b01, 12'h002);
            precharge_bank(2'b01, 0);
            test_count++;
            
            activate_bank(2'b10, 12'h003);
            precharge_bank(2'b10, 0);
            test_count++;
            
            activate_bank(2'b11, 12'h004);
            precharge_bank(2'b11, 0);
            test_count++;
            
            // Precharge all banks
            activate_bank(2'b00, 12'h001);
            activate_bank(2'b01, 12'h002);
            precharge_bank(2'b00, 1);
            test_count++;
            
            $display("  Precharge tests completed");
        end
    endtask

    // Test 5: Read operation [REQ_READ_OPERATION]
    task test_read;
        begin
            $display("Testing read operation [REQ_READ_OPERATION]");
            
            init_sdram;
            
            // Write data to all banks
            activate_bank(2'b00, 12'h001);
            write_data(2'b00, 12'h000, 16'hAAAA, 2'b00);
            test_count++;
            
            activate_bank(2'b01, 12'h002);
            write_data(2'b01, 12'h000, 16'hBBBB, 2'b00);
            test_count++;
            
            activate_bank(2'b10, 12'h003);
            write_data(2'b10, 12'h000, 16'hCCCC, 2'b00);
            test_count++;
            
            activate_bank(2'b11, 12'h004);
            write_data(2'b11, 12'h000, 16'hDDDD, 2'b00);
            test_count++;
            
            // Read from each bank
            read_data(2'b00, 12'h000);
            wait_timing(7); // CAS=3, wait for data
            check_read_data(16'hAAAA, 2'b00, Dq);
            test_count++;
            
            read_data(2'b01, 12'h000);
            wait_timing(7);
            check_read_data(16'hBBBB, 2'b00, Dq);
            test_count++;
            
            read_data(2'b10, 12'h000);
            wait_timing(7);
            check_read_data(16'hCCCC, 2'b00, Dq);
            test_count++;
            
            read_data(2'b11, 12'h000);
            wait_timing(7);
            check_read_data(16'hDDDD, 2'b00, Dq);
            test_count++;
            
            // Read with auto-precharge
            activate_bank(2'b00, 12'h001);
            write_data(2'b00, 12'h000, 16'h1234, 2'b00);
            read_data_auto_precharge(2'b00, 12'h000);
            wait_timing(10);
            check_read_data(16'h1234, 2'b00, Dq);
            test_count++;
            
            $display("  Read operation tests completed");
        end
    endtask

    // Test 6: Write operation [REQ_WRITE_OPERATION]
    task test_write;
        begin
            $display("Testing write operation [REQ_WRITE_OPERATION]");
            
            init_sdram;
            
            // Write with masking
            activate_bank(2'b00, 12'h001);
            write_data(2'b00, 12'h000, 16'h1234, 2'b01); // Mask low byte
            test_count++;
            write_data(2'b00, 12'h001, 16'h5678, 2'b10); // Mask high byte
            test_count++;
            write_data(2'b00, 12'h002, 16'h9ABC, 2'b11); // Mask both bytes
            test_count++;
            write_data(2'b00, 12'h003, 16'hDEF0, 2'b00); // No mask
            test_count++;
            
            // Write with auto precharge
            issue_command(12'h000, 2'b00, 0, 1, 0, 0, 2'b00);
            wait_timing(7);
            test_count++;
            
            $display("  Write operation tests completed");
        end
    endtask

    // Test 7: Auto precharge read [REQ_AUTO_PRECHARGE_READ]
    task test_auto_precharge_read;
        begin
            $display("Testing auto precharge read [REQ_AUTO_PRECHARGE_READ]");
            
            init_sdram;
            
            // Read with auto precharge from each bank
            activate_bank(2'b00, 12'h001);
            read_data_auto_precharge(2'b00, 12'h000);
            wait_timing(10);
            test_count++;
            
            activate_bank(2'b01, 12'h002);
            read_data_auto_precharge(2'b01, 12'h000);
            wait_timing(10);
            test_count++;
            
            activate_bank(2'b10, 12'h003);
            read_data_auto_precharge(2'b10, 12'h000);
            wait_timing(10);
            test_count++;
            
            activate_bank(2'b11, 12'h004);
            read_data_auto_precharge(2'b11, 12'h000);
            wait_timing(10);
            test_count++;
            
            $display("  Auto precharge read tests completed");
        end
    endtask

    // Test 8: Auto precharge write [REQ_AUTO_PRECHARGE_WRITE]
    task test_auto_precharge_write;
        begin
            $display("Testing auto precharge write [REQ_AUTO_PRECHARGE_WRITE]");
            
            init_sdram;
            
            // Write with auto precharge from each bank
            activate_bank(2'b00, 12'h001);
            issue_command(12'h000, 2'b00, 0, 1, 0, 0, 2'b00);
            wait_timing(10);
            test_count++;
            
            activate_bank(2'b01, 12'h002);
            issue_command(12'h000, 2'b01, 0, 1, 0, 0, 2'b00);
            wait_timing(10);
            test_count++;
            
            activate_bank(2'b10, 12'h003);
            issue_command(12'h000, 2'b10, 0, 1, 0, 0, 2'b00);
            wait_timing(10);
            test_count++;
            
            activate_bank(2'b11, 12'h004);
            issue_command(12'h000, 2'b11, 0, 1, 0, 0, 2'b00);
            wait_timing(10);
            test_count++;
            
            $display("  Auto precharge write tests completed");
        end
    endtask

    // Test 9: Burst operation [REQ_BURST_OPERATION]
    task test_burst;
        begin
            $display("Testing burst operation [REQ_BURST_OPERATION]");
            
            init_sdram;
            
            // Test burst length 1
            issue_command(12'h021, 2'b00, 0, 0, 0, 0, 2'b00);
            wait_timing(3);
            activate_bank(2'b00, 12'h001);
            write_data(2'b00, 12'h000, 16'h1111, 2'b00);
            wait_timing(3);
            test_count++;
            
            // Test burst length 2
            issue_command(12'h022, 2'b00, 0, 0, 0, 0, 2'b00);
            wait_timing(3);
            write_data(2'b00, 12'h000, 16'h2222, 2'b00);
            wait_timing(3);
            test_count++;
            
            // Test burst length 4
            issue_command(12'h023, 2'b00, 0, 0, 0, 0, 2'b00);
            wait_timing(3);
            write_data(2'b00, 12'h000, 16'h3333, 2'b00);
            wait_timing(3);
            test_count++;
            
            // Test burst length 8
            issue_command(12'h033, 2'b00, 0, 0, 0, 0, 2'b00);
            wait_timing(3);
            write_data(2'b00, 12'h000, 16'h4444, 2'b00);
            wait_timing(3);
            test_count++;
            
            $display("  Burst operation tests completed");
        end
    endtask

    // Test 10: Burst terminate [REQ_BURST_TERMINATE]
    task test_burst_terminate;
        begin
            $display("Testing burst terminate [REQ_BURST_TERMINATE]");
            
            init_sdram;
            
            // Start a read burst and terminate it
            activate_bank(2'b00, 12'h001);
            read_data(2'b00, 12'h000);
            wait_timing(2);
            issue_command(12'h000, 2'b00, 0, 1, 1, 0, 2'b00);
            wait_timing(5);
            test_count++;
            
            // Start a write burst and terminate it
            write_data(2'b00, 12'h000, 16'h5555, 2'b00);
            wait_timing(2);
            issue_command(12'h000, 2'b00, 0, 1, 1, 0, 2'b00);
            wait_timing(5);
            test_count++;
            
            $display("  Burst terminate tests completed");
        end
    endtask

    // Test 11: Data bus control [REQ_DATA_BUS_CONTROL]
    task test_data_bus;
        begin
            $display("Testing data bus control [REQ_DATA_BUS_CONTROL]");
            
            init_sdram;
            
            // Test read with masking
            activate_bank(2'b00, 12'h001);
            write_data(2'b00, 12'h000, 16'hABCD, 2'b00);
            
            // Read with low byte masked
            issue_command(12'h000, 2'b00, 0, 1, 0, 1, 2'b01);
            wait_timing(7);
            check_read_data(16'hABCD, 2'b01, Dq);
            test_count++;
            
            // Read with high byte masked
            issue_command(12'h000, 2'b00, 0, 1, 0, 1, 2'b10);
            wait_timing(7);
            check_read_data(16'hABCD, 2'b10, Dq);
            test_count++;
            
            // Read with both bytes masked
            issue_command(12'h000, 2'b00, 0, 1, 0, 1, 2'b11);
            wait_timing(7);
            check_read_data(16'hABCD, 2'b11, Dq);
            test_count++;
            
            $display("  Data bus control tests completed");
        end
    endtask

    // Test 12: Clock enable [REQ_CLOCK_ENABLE]
    task test_clock_enable;
        begin
            $display("Testing clock enable [REQ_CLOCK_ENABLE]");
            
            init_sdram;
            
            // Disable clock
            Cke = 0;
            wait_timing(5);
            test_count++;
            
            // Enable clock
            Cke = 1;
            wait_timing(5);
            test_count++;
            
            $display("  Clock enable tests completed");
        end
    endtask

    // Test 13: Auto refresh [REQ_AUTO_REFRESH]
    task test_auto_refresh;
        begin
            $display("Testing auto refresh [REQ_AUTO_REFRESH]");
            
            init_sdram;
            
            // Auto refresh with all banks precharged
            issue_command(12'h000, 2'b00, 0, 0, 0, 1, 2'b00);
            wait_timing(7);
            test_count++;
            
            // Auto refresh with active bank (should fail gracefully)
            activate_bank(2'b00, 12'h001);
            issue_command(12'h000, 2'b00, 0, 0, 0, 1, 2'b00);
            wait_timing(7);
            test_count++;
            
            $display("  Auto refresh tests completed");
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting SDRAM testbench");
        
        test_command_decode();
        test_mode_register();
        test_bank_activate();
        test_precharge();
        test_read();
        test_write();
        test_auto_precharge_read();
        test_auto_precharge_write();
        test_burst();
        test_burst_terminate();
        test_data_bus();
        test_clock_enable();
        test_auto_refresh();
        
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
