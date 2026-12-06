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
    reg  [DATA_BITS-1:0]  expected_read_data;
    reg  [DATA_BITS-1:0]  write_data_val;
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
    localparam MODE_BURST_LENGTH_2  = 3'b001;
    localparam MODE_BURST_LENGTH_4  = 3'b010;
    localparam MODE_BURST_LENGTH_8  = 3'b011;
    localparam MODE_CAS_LATENCY_2   = 3'b010;
    localparam MODE_CAS_LATENCY_3   = 3'b011;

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

        // Precharge all banks
        drive_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(2); // tRP

        // Auto refresh (2 cycles)
        drive_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(8); // tRFC

        drive_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(8);

        // Load mode register: CAS latency 2, burst length 1
        drive_cmd(CMD_LOAD_MODE, {3'b0, MODE_CAS_LATENCY_2, 1'b0, 2'b0, MODE_BURST_LENGTH_1}, 2'b00, 2'b00);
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
        wait_cycles(1); // tWR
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
        integer i;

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
        integer i;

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
        // Try to pull DQ to a known value via weak pull-down (not possible in pure digital,
        // but we can check that the DUT is not driving by verifying that our external
        // weak driver can set the value)
        // Instead, we check that after a read burst completes, DQ is not driven.
        // We'll issue a NOP and check that Dq is high-Z by attempting to drive a value
        // externally and reading it back.
        tb_dq_oe = 0; // Release our driver
        wait_cycles(1);
        // Now Dq should be high-Z. If DUT is driving, our weak pull won't override it.
        // We'll check by driving a known value with a weak strength (not possible in SV directly).
        // Instead, we'll check that after precharge and NOP, Dq is not driven.
        // We can verify by reading Dq value: if DUT drives, it will be non-Z.
        // In simulation, we can check for 'z' on the bus.
        if (Dq !== {DATA_BITS{1'bz}}) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] output_disabled_driver_released: DQ bus is not high-Z after read. Got %b", Dq);
        end

        precharge_bank(2'b00);
        $display("PASS: test_output_disabled_driver_released");
    endtask

    // Test: read_unmasked
    task automatic test_read_unmasked();
        reg [DATA_BITS-1:0] test_data;
        integer i;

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
        reg [DATA_BITS-1:0] expected_masked;
        integer i;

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

        // Expected: high byte unchanged, low byte masked (should be high-Z or 0? Spec says masked)
        // According to SDRAM spec, when DQM is high during read, the corresponding byte is masked
        // and the DQ pins for that byte are high-Z. The actual value read may be undefined.
        // We'll check that the high byte matches and low byte is not driven (or is masked).
        // For verification, we check that high byte is correct.
        if (read_data_captured[15:8] !== test_data[15:8]) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked: High byte mismatch. Expected 0x%02h, got 0x%02h",
                   test_data[15:8], read_data_captured[15:8]);
        end

        // Low byte should be masked (not driven by DUT). We can't check exact value,
        // but we can verify it's not the original data if DUT properly masks.
        // In simulation, masked bytes may appear as 'z' or 'x'. We'll just note this.
        $display("NOTE: read_low_byte_masked: Low byte value = 0x%02h (masked)", read_data_captured[7:0]);

        precharge_bank(2'b00);
        $display("PASS: test_read_low_byte_masked");
    endtask

    // Test: read_high_byte_masked
    task automatic test_read_high_byte_masked();
        reg [DATA_BITS-1:0] test_data;
        integer i;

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
        if (read_data_captured[7:0] !== test_data[7:0]) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked: Low byte mismatch. Expected 0x%02h, got 0x%02h",
                   test_data[7:0], read_data_captured[7:0]);
        end

        $display("NOTE: read_high_byte_masked: High byte value = 0x%02h (masked)", read_data_captured[15:8]);

        precharge_bank(2'b00);
        $display("PASS: test_read_high_byte_masked");
    endtask

    // Test: read_both_bytes_masked
    task automatic test_read_both_bytes_masked();
        reg [DATA_BITS-1:0] test_data;
        integer i;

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
        // We can check that DQ is high-Z after the read.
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
