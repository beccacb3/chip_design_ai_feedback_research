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
    reg  [DATA_BITS-1:0]  expected_read_data;
    reg                   read_data_valid;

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

    // Task to wait for N clock cycles
    task wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge Clk);
            end
        end
    endtask

    // Task to initialize the DUT: load mode register, then activate a row
    task initialize_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        begin
            // Precharge all banks
            send_command(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
            @(posedge Clk);
            // Wait tRP (2 cycles)
            wait_cycles(2);
            // Load mode register
            send_command(CMD_LOAD_MODE, MODE_REG_VAL, 2'b00, 2'b00);
            @(posedge Clk);
            // Wait tMRD (2 cycles)
            wait_cycles(2);
            // Activate the target bank
            send_command(CMD_ACTIVE, row_addr, bank, 2'b00);
            @(posedge Clk);
            // Wait tRCD (2 cycles)
            wait_cycles(2);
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
            // Data is latched on the same cycle as write command
            // Release bus after write
            drive_enable = 1'b0;
            // Wait for write recovery (tWR = 2 cycles)
            wait_cycles(2);
        end
    endtask

    // Task to issue a read command and capture data after CAS latency
    task read_data(input [1:0] bank, input [COL_BITS-1:0] col_addr, input [1:0] dqm_val);
        begin
            // Issue read command
            send_command(CMD_READ, {1'b0, col_addr}, bank, dqm_val);
            @(posedge Clk);
            // Wait CAS latency - 1 cycles (data appears after CAS_LAT cycles from read command)
            wait_cycles(CAS_LAT - 1);
            // Data is available on the next posedge
            @(posedge Clk);
        end
    endtask

    // Task to check Dq bus value
    task check_dq_value(input [DATA_BITS-1:0] expected, input string scenario);
        begin
            // Sample Dq after a small delay to allow for propagation
            #1;
            if (Dq !== expected) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s: Dq = %h, expected %h", scenario, Dq, expected);
            end
        end
    endtask

    // Task to check Dq bus is high-impedance
    task check_dq_highz(input string scenario);
        begin
            #1;
            // Check that all bits are 'z'
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] %s: Dq = %h, expected all z (high-impedance)", scenario, Dq);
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

        // Wait for initial stabilization
        wait_cycles(5);

        // Initialize bank 0 with row 0
        initialize_bank(2'b00, {ADDR_BITS{1'b0}});

        // ------------------------------------------------------------
        // Scenario 1: read_output_enabled
        // Write known data, then read it back and verify Dq is driven
        // ------------------------------------------------------------
        write_data(2'b00, 9'h000, TEST_DATA_1, 2'b00);
        // Precharge and re-activate to ensure clean state
        send_command(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);
        send_command(CMD_ACTIVE, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);

        // Issue read command
        send_command(CMD_READ, {1'b0, 9'h000}, 2'b00, 2'b00);
        @(posedge Clk);
        // Wait CAS latency - 1
        wait_cycles(CAS_LAT - 1);
        // Data should be driven on Dq at next posedge
        @(posedge Clk);
        check_dq_value(TEST_DATA_1, "read_output_enabled");

        // ------------------------------------------------------------
        // Scenario 2: output_disabled_driver_released
        // After a read burst completes, Dq should go to high-Z
        // ------------------------------------------------------------
        // Issue another read to ensure we are in a read state, then wait for completion
        send_command(CMD_READ, {1'b0, 9'h001}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(CAS_LAT - 1);
        @(posedge Clk);
        // After the read data is driven, the bus should be released on the next cycle
        // (burst length = 1, so only one data word)
        @(posedge Clk);
        check_dq_highz("output_disabled_driver_released");

        // ------------------------------------------------------------
        // Scenario 3: read_unmasked
        // Write data with DQM=00, read back with DQM=00, verify full data
        // ------------------------------------------------------------
        // Write TEST_DATA_2 to column 0x002
        write_data(2'b00, 9'h002, TEST_DATA_2, 2'b00);
        // Precharge and re-activate
        send_command(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);
        send_command(CMD_ACTIVE, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);

        // Read with DQM=00
        send_command(CMD_READ, {1'b0, 9'h002}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(CAS_LAT - 1);
        @(posedge Clk);
        check_dq_value(TEST_DATA_2, "read_unmasked");

        // ------------------------------------------------------------
        // Scenario 4: read_low_byte_masked
        // Write data with DQM=00, read back with DQM=01 (mask low byte)
        // Expected: high byte from TEST_DATA_2, low byte masked (should be z or 0? spec says masked)
        // According to SDRAM spec, when DQM is high during read, the corresponding byte is masked (output is Hi-Z or driven low? Typically Hi-Z)
        // The DUT drives Dq_reg which is masked by Dqm. We need to check that low byte is not driven (or driven to z).
        // Based on the RTL, Dq_reg is assigned with Dqm masking: Dq_reg = Dqm[1] ? 8'bz : data[15:8], etc.
        // So masked bytes should be 'z'.
        // ------------------------------------------------------------
        // Precharge and re-activate
        send_command(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);
        send_command(CMD_ACTIVE, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);

        // Read with DQM=01 (mask low byte)
        send_command(CMD_READ, {1'b0, 9'h002}, 2'b00, 2'b01);
        @(posedge Clk);
        wait_cycles(CAS_LAT - 1);
        @(posedge Clk);
        // Expected: high byte = TEST_DATA_2[15:8], low byte = 8'hzz
        check_dq_value({TEST_DATA_2[15:8], 8'hzz}, "read_low_byte_masked");

        // ------------------------------------------------------------
        // Scenario 5: read_high_byte_masked
        // Read with DQM=10 (mask high byte)
        // ------------------------------------------------------------
        // Precharge and re-activate
        send_command(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);
        send_command(CMD_ACTIVE, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);

        // Read with DQM=10 (mask high byte)
        send_command(CMD_READ, {1'b0, 9'h002}, 2'b00, 2'b10);
        @(posedge Clk);
        wait_cycles(CAS_LAT - 1);
        @(posedge Clk);
        // Expected: high byte = 8'hzz, low byte = TEST_DATA_2[7:0]
        check_dq_value({8'hzz, TEST_DATA_2[7:0]}, "read_high_byte_masked");

        // ------------------------------------------------------------
        // Scenario 6: read_both_bytes_masked
        // Read with DQM=11 (mask both bytes)
        // ------------------------------------------------------------
        // Precharge and re-activate
        send_command(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);
        send_command(CMD_ACTIVE, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);

        // Read with DQM=11 (mask both bytes)
        send_command(CMD_READ, {1'b0, 9'h002}, 2'b00, 2'b11);
        @(posedge Clk);
        wait_cycles(CAS_LAT - 1);
        @(posedge Clk);
        // Expected: all bits 'z'
        check_dq_highz("read_both_bytes_masked");

        // ------------------------------------------------------------
        // Additional check: Write with DQM masking
        // Write data with DQM=01, then read back with DQM=00 to verify only high byte was written
        // ------------------------------------------------------------
        // Write TEST_DATA_3 to column 0x003 with DQM=01 (mask low byte)
        write_data(2'b00, 9'h003, TEST_DATA_3, 2'b01);
        // Precharge and re-activate
        send_command(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);
        send_command(CMD_ACTIVE, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);

        // Read back with DQM=00
        send_command(CMD_READ, {1'b0, 9'h003}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(CAS_LAT - 1);
        @(posedge Clk);
        // Expected: high byte = TEST_DATA_3[15:8], low byte = previous value (TEST_DATA_2[7:0] if not overwritten, but we wrote to different column)
        // Since we wrote to column 0x003, low byte should be whatever was there (uninitialized or previous).
        // We only check that high byte matches and low byte is not 'z' (driven).
        // Actually, we should verify that the write mask worked: high byte written, low byte not written.
        // To do this properly, we need to know the initial value. Let's write a known value first.
        // Write TEST_DATA_4 to column 0x003 with DQM=00
        write_data(2'b00, 9'h003, TEST_DATA_4, 2'b00);
        // Now write TEST_DATA_3 with DQM=01 (mask low byte)
        write_data(2'b00, 9'h003, TEST_DATA_3, 2'b01);
        // Precharge and re-activate
        send_command(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);
        send_command(CMD_ACTIVE, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);

        // Read back with DQM=00
        send_command(CMD_READ, {1'b0, 9'h003}, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(CAS_LAT - 1);
        @(posedge Clk);
        // Expected: high byte = TEST_DATA_3[15:8], low byte = TEST_DATA_4[7:0] (unchanged)
        check_dq_value({TEST_DATA_3[15:8], TEST_DATA_4[7:0]}, "write_low_byte_masked_verification");

        // ------------------------------------------------------------
        // All tests passed
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        $finish;
    end

endmodule
