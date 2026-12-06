module tb_REQ_DATA_BUS_CONTROL;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]            Ba;
    reg                   Clk;
    reg                   Cke;
    reg                   Cs_n;
    reg                   Ras_n;
    reg                   Cas_n;
    reg                   We_n;
    reg  [1:0]            Dqm;

    // Testbench control
    reg  [DATA_BITS-1:0]  drive_data;
    reg                   drive_enable;

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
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

    // Bidirectional Dq bus control
    assign Dq = drive_enable ? drive_data : {DATA_BITS{1'bz}};

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_INHIBIT     = 4'b1111;
    localparam CMD_NOP         = 4'b0111;
    localparam CMD_ACTIVE      = 4'b0011;
    localparam CMD_READ        = 4'b0101;
    localparam CMD_WRITE       = 4'b0100;
    localparam CMD_PRECHARGE   = 4'b0010;
    localparam CMD_AUTO_REFRESH= 4'b0001;
    localparam CMD_LOAD_MODE   = 4'b0000;

    // Mode register value: CAS latency 2, burst length 1
    localparam MODE_REG_VAL = {3'b010, 1'b0, 3'b000, 3'b000, 2'b00};
    // CAS latency = 2
    localparam CAS_LAT = 2;

    // Timing parameters (in clock cycles at 10ns period)
    // tMRD = 2 cycles minimum, use 3 for safety margin
    localparam TMRD_CYCLES = 3;
    // tRP = 20ns = 2 cycles minimum, use 3 for safety margin
    localparam TRP_CYCLES  = 3;
    // tRCD = 20ns = 2 cycles minimum, use 3 for safety margin
    localparam TRCD_CYCLES = 3;
    // tWR = 15ns = 2 cycles minimum, use 3 for safety margin
    localparam TWR_CYCLES  = 3;
    // tRC = 66ns = 7 cycles minimum, use 8 for safety margin
    localparam TRC_CYCLES  = 8;
    // tAC = 6.0ns, add margin for sampling after clock edge
    localparam TAC_DELAY    = 7;

    // Test data
    localparam [DATA_BITS-1:0] TEST_DATA_1 = 16'hA5A5;
    localparam [DATA_BITS-1:0] TEST_DATA_2 = 16'h5A5A;
    localparam [DATA_BITS-1:0] TEST_DATA_3 = 16'h1234;
    localparam [DATA_BITS-1:0] TEST_DATA_4 = 16'h5678;

    // Task to send a command
    task send_command(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input [1:0] dqm_val);
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr;
            Ba   = bank;
            Dqm  = dqm_val;
        end
    endtask

    // Task to send NOP command
    task send_nop();
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Addr = {ADDR_BITS{1'b0}};
            Ba   = 2'b00;
            Dqm  = 2'b00;
        end
    endtask

    // Task to wait for N clock cycles
    task wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
            end
        end
    endtask

    // Task to initialize the SDRAM with proper power-up sequence
    task initialize_sdram();
        integer i;
        begin
            // Apply NOP with CKE high for power-up stabilization
            send_nop();
            wait_cycles(200);

            // Issue precharge all banks command
            send_command(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00, 2'b00);
            @(posedge Clk);
            send_nop();
            // Wait tRP before next command
            wait_cycles(TRP_CYCLES);

            // Issue two auto-refresh commands
            for (i = 0; i < 2; i = i + 1) begin
                send_command(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
                @(posedge Clk);
                send_nop();
                // Wait tRC between auto-refresh commands
                wait_cycles(TRC_CYCLES);
            end

            // Load mode register
            send_command(CMD_LOAD_MODE, MODE_REG_VAL, 2'b00, 2'b00);
            @(posedge Clk);
            send_nop();
            // Wait tMRD before next command
            wait_cycles(TMRD_CYCLES);
        end
    endtask

    // Task to activate a bank and row
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        begin
            send_command(CMD_ACTIVE, row_addr, bank, 2'b00);
            @(posedge Clk);
            send_nop();
            // Wait tRCD before read/write
            wait_cycles(TRCD_CYCLES);
        end
    endtask

    // Task to precharge all banks
    task precharge_all();
        begin
            send_command(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00, 2'b00);
            @(posedge Clk);
            send_nop();
            // Wait tRP before next command
            wait_cycles(TRP_CYCLES);
        end
    endtask

    // Task to write data to a specific column
    task write_data(input [1:0] bank, input [COL_BITS-1:0] col_addr, input [DATA_BITS-1:0] data, input [1:0] dqm_val);
        begin
            // Issue write command
            send_command(CMD_WRITE, {1'b0, col_addr}, bank, dqm_val);
            drive_enable = 1'b1;
            drive_data   = data;
            @(posedge Clk);
            // Release bus after write
            drive_enable = 1'b0;
            send_nop();
            // Wait for write recovery (tWR) before precharge
            wait_cycles(TWR_CYCLES);
        end
    endtask

    // Task to issue a read command and return after CAS latency
    task issue_read(input [1:0] bank, input [COL_BITS-1:0] col_addr, input [1:0] dqm_val);
        begin
            // Issue read command
            send_command(CMD_READ, {1'b0, col_addr}, bank, dqm_val);
            @(posedge Clk);
            send_nop();
            // Wait CAS latency cycles (data appears after CAS_LAT cycles from read command)
            wait_cycles(CAS_LAT);
        end
    endtask

    // Task to check Dq bus value
    task check_dq_value(input [DATA_BITS-1:0] expected, input string scenario);
        begin
            // Sample Dq after tAC delay to allow for propagation
            #(TAC_DELAY);
            if (Dq !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s: Dq = %h, expected %h", scenario, Dq, expected);
            end
        end
    endtask

    // Task to check Dq bus is high-impedance
    task check_dq_highz(input string scenario);
        begin
            #(TAC_DELAY);
            // Check that all bits are 'z'
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s: Dq = %h, expected all z (high-impedance)", scenario, Dq, expected);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk          = 1'b0;
        Cke          = 1'b1;
        Cs_n         = 1'b1;
        Ras_n        = 1'b1;
        Cas_n        = 1'b1;
        We_n         = 1'b1;
        Addr         = {ADDR_BITS{1'b0}};
        Ba           = 2'b00;
        Dqm          = 2'b00;
        drive_enable = 1'b0;
        drive_data   = {DATA_BITS{1'b0}};

        // Initialize SDRAM with proper power-up sequence
        initialize_sdram();

        // Activate bank 0, row 0
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // ------------------------------------------------------------
        // Scenario 1: read_output_enabled
        // Write known data, then read it back and verify Dq is driven
        // ------------------------------------------------------------
        write_data(2'b00, 9'h000, TEST_DATA_1, 2'b00);
        // Wait for write recovery before precharge
        wait_cycles(TWR_CYCLES);
        // Precharge and re-activate to ensure clean state
        precharge_all();
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Issue read command
        issue_read(2'b00, 9'h000, 2'b00);
        check_dq_value(TEST_DATA_1, "read_output_enabled");

        // ------------------------------------------------------------
        // Scenario 2: output_disabled_driver_released
        // After a read burst completes, Dq should go to high-Z
        // ------------------------------------------------------------
        // Issue another read to ensure we are in a read state, then wait for completion
        issue_read(2'b00, 9'h001, 2'b00);
        // After the read data is driven, the bus should be released on the next cycle
        // (burst length = 1, so only one data word)
        send_nop();
        @(posedge Clk);
        check_dq_highz("output_disabled_driver_released");

        // ------------------------------------------------------------
        // Scenario 3: read_unmasked
        // Write data with DQM=00, read back with DQM=00, verify full data
        // ------------------------------------------------------------
        // Write TEST_DATA_2 to column 0x002
        write_data(2'b00, 9'h002, TEST_DATA_2, 2'b00);
        // Wait for write recovery before precharge
        wait_cycles(TWR_CYCLES);
        // Precharge and re-activate
        precharge_all();
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read with DQM=00
        issue_read(2'b00, 9'h002, 2'b00);
        check_dq_value(TEST_DATA_2, "read_unmasked");

        // ------------------------------------------------------------
        // Scenario 4: read_low_byte_masked
        // Write data with DQM=00, read back with DQM=01 (mask low byte)
        // Expected: high byte from TEST_DATA_2, low byte masked (should be z)
        // ------------------------------------------------------------
        // Precharge and re-activate
        precharge_all();
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read with DQM=01 (mask low byte)
        issue_read(2'b00, 9'h002, 2'b01);
        // Expected: high byte = TEST_DATA_2[15:8], low byte = 8'hzz
        check_dq_value({TEST_DATA_2[15:8], 8'hzz}, "read_low_byte_masked");

        // ------------------------------------------------------------
        // Scenario 5: read_high_byte_masked
        // Read with DQM=10 (mask high byte)
        // ------------------------------------------------------------
        // Precharge and re-activate
        precharge_all();
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read with DQM=10 (mask high byte)
        issue_read(2'b00, 9'h002, 2'b10);
        // Expected: high byte = 8'hzz, low byte = TEST_DATA_2[7:0]
        check_dq_value({8'hzz, TEST_DATA_2[7:0]}, "read_high_byte_masked");

        // ------------------------------------------------------------
        // Scenario 6: read_both_bytes_masked
        // Read with DQM=11 (mask both bytes)
        // ------------------------------------------------------------
        // Precharge and re-activate
        precharge_all();
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read with DQM=11 (mask both bytes)
        issue_read(2'b00, 9'h002, 2'b11);
        // Expected: all bits 'z'
        check_dq_highz("read_both_bytes_masked");

        // ------------------------------------------------------------
        // Additional check: Write with DQM masking
        // Write data with DQM=01, then read back with DQM=00 to verify only high byte was written
        // ------------------------------------------------------------
        // Write TEST_DATA_4 to column 0x003 with DQM=00 (full word)
        write_data(2'b00, 9'h003, TEST_DATA_4, 2'b00);
        // Wait for write recovery before next write
        wait_cycles(TWR_CYCLES);
        // Now write TEST_DATA_3 with DQM=01 (mask low byte)
        write_data(2'b00, 9'h003, TEST_DATA_3, 2'b01);
        // Wait for write recovery before precharge
        wait_cycles(TWR_CYCLES);
        // Precharge and re-activate
        precharge_all();
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read back with DQM=00
        issue_read(2'b00, 9'h003, 2'b00);
        // Expected: high byte = TEST_DATA_3[15:8], low byte = TEST_DATA_4[7:0] (unchanged)
        check_dq_value({TEST_DATA_3[15:8], TEST_DATA_4[7:0]}, "write_low_byte_masked_verification");

        // ------------------------------------------------------------
        // Additional check: Write with DQM=10 (mask high byte)
        // ------------------------------------------------------------
        // Write TEST_DATA_1 to column 0x004 with DQM=00 (full word)
        write_data(2'b00, 9'h004, TEST_DATA_1, 2'b00);
        // Wait for write recovery before next write
        wait_cycles(TWR_CYCLES);
        // Now write TEST_DATA_2 with DQM=10 (mask high byte)
        write_data(2'b00, 9'h004, TEST_DATA_2, 2'b10);
        // Wait for write recovery before precharge
        wait_cycles(TWR_CYCLES);
        // Precharge and re-activate
        precharge_all();
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read back with DQM=00
        issue_read(2'b00, 9'h004, 2'b00);
        // Expected: high byte = TEST_DATA_1[15:8] (unchanged), low byte = TEST_DATA_2[7:0]
        check_dq_value({TEST_DATA_1[15:8], TEST_DATA_2[7:0]}, "write_high_byte_masked_verification");

        // ------------------------------------------------------------
        // Additional check: Write with DQM=11 (mask both bytes)
        // ------------------------------------------------------------
        // Write TEST_DATA_3 to column 0x005 with DQM=00 (full word)
        write_data(2'b00, 9'h005, TEST_DATA_3, 2'b00);
        // Wait for write recovery before next write
        wait_cycles(TWR_CYCLES);
        // Now write TEST_DATA_4 with DQM=11 (mask both bytes)
        write_data(2'b00, 9'h005, TEST_DATA_4, 2'b11);
        // Wait for write recovery before precharge
        wait_cycles(TWR_CYCLES);
        // Precharge and re-activate
        precharge_all();
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read back with DQM=00
        issue_read(2'b00, 9'h005, 2'b00);
        // Expected: data unchanged (TEST_DATA_3)
        check_dq_value(TEST_DATA_3, "write_both_bytes_masked_verification");

        // ------------------------------------------------------------
        // All tests passed
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        $finish;
    end

endmodule
