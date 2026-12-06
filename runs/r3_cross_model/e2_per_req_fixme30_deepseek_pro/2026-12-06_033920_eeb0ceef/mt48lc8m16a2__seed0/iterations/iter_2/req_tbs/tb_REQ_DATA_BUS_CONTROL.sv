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
    reg  [DATA_BITS-1:0]  tb_dq_drive;
    reg                   tb_dq_oe;        // 1 = drive, 0 = release
    reg  [DATA_BITS-1:0]  read_data_captured;
    reg                   read_data_valid;

    // Tri-state driver for Dq
    assign Dq = tb_dq_oe ? tb_dq_drive : {DATA_BITS{1'bz}};

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq    (Dq),
        .Addr  (Addr),
        .Ba    (Ba),
        .Clk   (Clk),
        .Cke   (Cke),
        .Cs_n  (Cs_n),
        .Ras_n (Ras_n),
        .We_n  (We_n),
        .Cas_n (Cas_n),
        .Dqm   (Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;  // 100 MHz clock

    // Command encoding
    localparam CMD_INHIBIT      = 4'b1111;
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Mode register values
    localparam MODE_BURST_LENGTH_1  = 3'b000;
    localparam MODE_CAS_LATENCY_2   = 3'b010;

    // Helper task: drive command
    task automatic drive_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] ba, input [1:0] dqm);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = addr;
        Ba   = ba;
        Dqm  = dqm;
    endtask

    // Helper task: wait cycles
    task automatic wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
        end
    endtask

    // Helper task: initialize DUT
    task automatic init_dut();
        integer i;
        // Power-up sequence
        Clk   = 0;
        Cke   = 1;
        Cs_n  = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n  = 1;
        Dqm   = 2'b00;
        Addr  = 0;
        Ba    = 0;
        tb_dq_oe = 0;
        tb_dq_drive = 0;

        // Wait 200 us (simplified: 200 cycles)
        wait_cycles(200);

        // Precharge all banks twice to ensure all banks are precharged
        // regardless of power-up state
        drive_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRP

        drive_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRP

        // Auto refresh (2 cycles with tRFC delay)
        drive_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(8); // tRFC

        drive_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(8);

        // Load mode register: CAS latency 2, burst length 1
        // Mode register format: Addr[11:10]=reserved, Addr[9]=write burst mode,
        // Addr[8:7]=op mode, Addr[6:4]=CAS latency, Addr[3]=burst type,
        // Addr[2:0]=burst length
        drive_cmd(CMD_LOAD_MODE, {3'b000, MODE_CAS_LATENCY_2, 1'b0, 2'b00, MODE_BURST_LENGTH_1}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tMRD
    endtask

    // Helper task: activate a row
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        drive_cmd(CMD_ACTIVE, row, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRCD
    endtask

    // Helper task: write data to a column
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input [1:0] dqm);
        // Issue write command
        drive_cmd(CMD_WRITE, {1'b0, col}, bank, dqm);
        tb_dq_drive = data;
        tb_dq_oe = 1;
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, dqm);
        tb_dq_oe = 0;
        // tWR (write recovery time): minimum 2 cycles plus 1 extra for safety
        wait_cycles(3);
    endtask

    // Helper task: read data from a column
    task automatic read_data(input [1:0] bank, input [COL_BITS-1:0] col, input [1:0] dqm);
        // Issue read command
        drive_cmd(CMD_READ, {1'b0, col}, bank, dqm);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, dqm);
        // CAS latency = 2, data appears after 2 cycles
        @(posedge Clk);
        // Capture data at next posedge
        @(posedge Clk);
        read_data_captured = Dq;
        read_data_valid = 1;
    endtask

    // Helper task: precharge bank
    task automatic precharge_bank(input [1:0] bank);
        drive_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRP
    endtask

    // Test: read_output_enabled
    task automatic test_read_output_enabled();
        reg [DATA_BITS-1:0] test_data;

        $display("Running test_read_output_enabled...");
        init_dut();

        // Write known data to bank 0, row 0, col 0
        activate_bank(2'b00, 12'h000);
        test_data = 16'hABCD;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Activate again and read
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b00);

        // Check data
        if (read_data_captured !== test_data) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled: Expected 0x%04h, got 0x%04h",
                   test_data, read_data_captured);
        end

        precharge_bank(2'b00);
        $display("PASS: test_read_output_enabled");
    endtask

    // Test: output_disabled_driver_released
    task automatic test_output_disabled_driver_released();
        reg [DATA_BITS-1:0] test_data;

        $display("Running test_output_disabled_driver_released...");
        init_dut();

        // Write data
        activate_bank(2'b00, 12'h000);
        test_data = 16'h1234;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Activate and read
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b00);

        // After read, DQ should be released (high-Z)
        // Wait a few cycles and check that DQ is high-Z
        wait_cycles(3);
        // Release our driver
        tb_dq_oe = 0;
        wait_cycles(1);
        // Now Dq should be high-Z. If DUT is driving, it will be non-Z.
        if (Dq !== {DATA_BITS{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] output_disabled_driver_released: DQ bus is not high-Z after read. Got %b", Dq);
        end

        precharge_bank(2'b00);
        $display("PASS: test_output_disabled_driver_released");
    endtask

    // Test: read_unmasked
    task automatic test_read_unmasked();
        reg [DATA_BITS-1:0] test_data;

        $display("Running test_read_unmasked...");
        init_dut();

        // Write data with both bytes
        activate_bank(2'b00, 12'h000);
        test_data = 16'hFF00;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Read with DQM = 00 (unmasked)
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b00);

        if (read_data_captured !== test_data) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_unmasked: Expected 0x%04h, got 0x%04h",
                   test_data, read_data_captured);
        end

        precharge_bank(2'b00);
        $display("PASS: test_read_unmasked");
    endtask

    // Test: read_low_byte_masked
    task automatic test_read_low_byte_masked();
        reg [DATA_BITS-1:0] test_data;
        reg [7:0] high_byte_expected;
        reg [7:0] high_byte_actual;
        reg [7:0] low_byte_actual;

        $display("Running test_read_low_byte_masked...");
        init_dut();

        // Write data
        activate_bank(2'b00, 12'h000);
        test_data = 16'hABCD;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Read with DQM[0] = 1 (mask low byte)
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b01);

        // Expected: high byte unchanged, low byte masked (high-Z)
        high_byte_expected = test_data[15:8];
        high_byte_actual = read_data_captured[15:8];
        low_byte_actual = read_data_captured[7:0];

        // Check that high byte matches
        if (high_byte_actual !== high_byte_expected) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked: High byte mismatch. Expected 0x%02h, got 0x%02h",
                   high_byte_expected, high_byte_actual);
        end

        // Low byte should be masked (not driven by DUT). Check for high-Z on low byte.
        if (low_byte_actual !== 8'hzz) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked: Low byte not masked. Expected 0xzz, got 0x%02h",
                   low_byte_actual);
        end

        precharge_bank(2'b00);
        $display("PASS: test_read_low_byte_masked");
    endtask

    // Test: read_high_byte_masked
    task automatic test_read_high_byte_masked();
        reg [DATA_BITS-1:0] test_data;
        reg [7:0] low_byte_expected;
        reg [7:0] low_byte_actual;
        reg [7:0] high_byte_actual;

        $display("Running test_read_high_byte_masked...");
        init_dut();

        // Write data
        activate_bank(2'b00, 12'h000);
        test_data = 16'hABCD;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Read with DQM[1] = 1 (mask high byte)
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b10);

        // Check low byte matches
        low_byte_expected = test_data[7:0];
        low_byte_actual = read_data_captured[7:0];
        high_byte_actual = read_data_captured[15:8];

        if (low_byte_actual !== low_byte_expected) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked: Low byte mismatch. Expected 0x%02h, got 0x%02h",
                   low_byte_expected, low_byte_actual);
        end

        // High byte should be masked (not driven by DUT). Check for high-Z on high byte.
        if (high_byte_actual !== 8'hzz) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked: High byte not masked. Expected 0xzz, got 0x%02h",
                   high_byte_actual);
        end

        precharge_bank(2'b00);
        $display("PASS: test_read_high_byte_masked");
    endtask

    // Test: read_both_bytes_masked
    task automatic test_read_both_bytes_masked();
        reg [DATA_BITS-1:0] test_data;

        $display("Running test_read_both_bytes_masked...");
        init_dut();

        // Write data
        activate_bank(2'b00, 12'h000);
        test_data = 16'hABCD;
        write_data(2'b00, 9'h000, test_data, 2'b00);
        precharge_bank(2'b00);

        // Read with DQM = 11 (mask both bytes)
        activate_bank(2'b00, 12'h000);
        read_data(2'b00, 9'h000, 2'b11);

        // Both bytes should be masked. DQ should be high-Z.
        wait_cycles(1);
        if (Dq !== {DATA_BITS{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_both_bytes_masked: DQ bus is not high-Z after masked read. Got %b", Dq);
        end

        precharge_bank(2'b00);
        $display("PASS: test_read_both_bytes_masked");
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_DATA_BUS_CONTROL tests...");

        // Initialize signals
        Clk   = 0;
        Cke   = 1;
        Cs_n  = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n  = 1;
        Dqm   = 2'b00;
        Addr  = 0;
        Ba    = 0;
        tb_dq_oe = 0;
        tb_dq_drive = 0;
        read_data_valid = 0;

        // Run all tests
        test_read_output_enabled();
        test_output_disabled_driver_released();
        test_read_unmasked();
        test_read_low_byte_masked();
        test_read_high_byte_masked();
        test_read_both_bytes_masked();

        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        $finish;
    end

endmodule
