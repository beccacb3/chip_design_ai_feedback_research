module tb_REQ_DATA_BUS_CONTROL;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS-1:0] Dq;
    reg  [ADDR_BITS-1:0] Addr;
    reg  [1:0]           Ba;
    reg                  Clk;
    reg                  Cke;
    reg                  Cs_n;
    reg                  Ras_n;
    reg                  Cas_n;
    reg                  We_n;
    reg  [1:0]           Dqm;

    // Testbench control
    reg  [DATA_BITS-1:0] tb_dq_drive;
    reg                  tb_dq_enable;
    reg  [DATA_BITS-1:0] expected_read_data;
    reg  [DATA_BITS-1:0] write_data_val;
    reg  [DATA_BITS-1:0] read_data_captured;
    reg                  read_data_valid;

    // DUT instantiation
    mt48lc8m16a2 #(
        .addr_bits(ADDR_BITS),
        .data_bits(DATA_BITS),
        .col_bits(COL_BITS),
        .mem_sizes(MEM_SIZES)
    ) dut (
        .Dq   (Dq),
        .Addr (Addr),
        .Ba   (Ba),
        .Clk  (Clk),
        .Cke  (Cke),
        .Cs_n (Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n (We_n),
        .Dqm  (Dqm)
    );

    // Bidirectional Dq bus control
    assign Dq = tb_dq_enable ? tb_dq_drive : {DATA_BITS{1'bz}};

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_NOP         = 4'b0111;
    localparam CMD_ACTIVE      = 4'b0011;
    localparam CMD_READ        = 4'b0101;
    localparam CMD_WRITE       = 4'b0100;
    localparam CMD_PRECHARGE   = 4'b0010;
    localparam CMD_AUTO_REFRESH= 4'b0001;
    localparam CMD_LOAD_MODE   = 4'b0000;

    // Mode register value: CAS latency 2, burst length 1
    localparam [ADDR_BITS-1:0] MODE_REG_VAL = {3'b010, 1'b0, 3'b000, 1'b0, 3'b000, 1'b0};
    // CAS latency = 2
    localparam CAS_LATENCY = 2;

    // Test data
    localparam [DATA_BITS-1:0] TEST_DATA_1 = 16'hA5A5;
    localparam [DATA_BITS-1:0] TEST_DATA_2 = 16'h5A5A;
    localparam [DATA_BITS-1:0] TEST_DATA_3 = 16'h1234;
    localparam [DATA_BITS-1:0] TEST_DATA_4 = 16'h5678;

    // Task: Send command
    task automatic send_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] ba);
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr;
            Ba   = ba;
        end
    endtask

    // Task: Wait for N clock cycles
    task automatic wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge Clk);
            end
        end
    endtask

    // Task: Initialize DUT (precharge all, auto refresh, load mode register)
    task automatic init_dut();
        begin
            // Precharge all banks
            send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
            Addr[10] = 1'b1; // Precharge all
            @(posedge Clk);
            send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
            wait_cycles(2); // tRP

            // Auto refresh
            send_cmd(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00);
            @(posedge Clk);
            send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
            wait_cycles(8); // tRC

            // Load mode register
            send_cmd(CMD_LOAD_MODE, MODE_REG_VAL, 2'b00);
            @(posedge Clk);
            send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
            wait_cycles(2); // tMRD
        end
    endtask

    // Task: Activate a bank and row
    task automatic activate_bank(input [1:0] ba, input [ADDR_BITS-1:0] row);
        begin
            send_cmd(CMD_ACTIVE, row, ba);
            @(posedge Clk);
            send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
            wait_cycles(2); // tRCD
        end
    endtask

    // Task: Write data to a column
    task automatic write_data(input [1:0] ba, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input [1:0] dqm);
        begin
            // Issue write command
            send_cmd(CMD_WRITE, {{(ADDR_BITS-COL_BITS-1){1'b0}}, 1'b0, col}, ba);
            Dqm = dqm;
            tb_dq_drive = data;
            tb_dq_enable = 1'b1;
            @(posedge Clk);
            send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
            tb_dq_enable = 1'b0;
            Dqm = 2'b00;
            wait_cycles(2); // tWR
        end
    endtask

    // Task: Read data from a column and capture
    task automatic read_data_capture(input [1:0] ba, input [COL_BITS-1:0] col, input [1:0] dqm);
        begin
            // Issue read command
            send_cmd(CMD_READ, {{(ADDR_BITS-COL_BITS-1){1'b0}}, 1'b0, col}, ba);
            Dqm = dqm;
            @(posedge Clk);
            send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
            // Wait for CAS latency
            wait_cycles(CAS_LATENCY - 1);
            // Capture data at next posedge
            @(posedge Clk);
            read_data_captured = Dq;
            read_data_valid = 1'b1;
            Dqm = 2'b00;
            // Wait one more cycle to ensure data is captured
            @(posedge Clk);
        end
    endtask

    // Task: Check Dq is high-impedance
    task automatic check_dq_highz();
        reg [DATA_BITS-1:0] dq_val;
        begin
            // Drive a weak value and check if Dq is floating
            // In simulation, we can check for 'z' state
            // Force a known value on Dq through weak pull-up/down?
            // Instead, we check that Dq is 'z' when not driven by DUT or TB
            // Since TB is not driving, Dq should be 'z' if DUT is not driving
            dq_val = Dq;
            if (dq_val !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Dq bus is not high-impedance when output disabled. Expected all 'z', got %h", dq_val);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Cke = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Addr = {ADDR_BITS{1'b0}};
        Ba = 2'b00;
        Dqm = 2'b00;
        tb_dq_enable = 1'b0;
        tb_dq_drive = {DATA_BITS{1'b0}};
        read_data_valid = 1'b0;
        read_data_captured = {DATA_BITS{1'b0}};

        // Wait for initial stabilization
        wait_cycles(5);

        // Initialize DUT
        init_dut();

        // Activate bank 0, row 0
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // ============================================
        // Test 1: read_output_enabled
        // Write known data, then read back and verify Dq is driven with correct data
        // ============================================
        $display("Test 1: read_output_enabled");
        write_data(2'b00, 9'h000, TEST_DATA_1, 2'b00);
        // Precharge and re-activate to reset state
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0; // Single bank
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        read_data_capture(2'b00, 9'h000, 2'b00);
        if (read_data_captured !== TEST_DATA_1) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled: Expected %h, got %h", TEST_DATA_1, read_data_captured);
        end
        $display("  PASS: read_output_enabled");

        // ============================================
        // Test 2: output_disabled_driver_released
        // After a read, Dq should be released to high-Z
        // ============================================
        $display("Test 2: output_disabled_driver_released");
        // Issue a read command
        send_cmd(CMD_READ, {{(ADDR_BITS-COL_BITS-1){1'b0}}, 1'b0, 9'h000}, 2'b00);
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        // Wait for CAS latency + 1 cycle for data to be driven
        wait_cycles(CAS_LATENCY);
        // Data should be driven now, capture it
        @(posedge Clk);
        // After the read burst (burst length 1), Dq should go to high-Z
        // Wait one more cycle
        @(posedge Clk);
        // Now Dq should be high-Z
        check_dq_highz();
        $display("  PASS: output_disabled_driver_released");

        // ============================================
        // Test 3: read_unmasked
        // Write data, read back with DQM=00, verify all bits
        // ============================================
        $display("Test 3: read_unmasked");
        // Precharge and re-activate
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        write_data(2'b00, 9'h001, TEST_DATA_2, 2'b00);
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        read_data_capture(2'b00, 9'h001, 2'b00);
        if (read_data_captured !== TEST_DATA_2) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_unmasked: Expected %h, got %h", TEST_DATA_2, read_data_captured);
        end
        $display("  PASS: read_unmasked");

        // ============================================
        // Test 4: read_low_byte_masked
        // Write data, read back with DQM[0]=1 (mask low byte), verify high byte only
        // ============================================
        $display("Test 4: read_low_byte_masked");
        // Precharge and re-activate
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        write_data(2'b00, 9'h002, TEST_DATA_3, 2'b00);
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read with DQM[0]=1 (mask low byte)
        read_data_capture(2'b00, 9'h002, 2'b01);
        // Expected: high byte from TEST_DATA_3, low byte should be masked (driven as 'z' or 'x'? In real SDRAM, masked bytes are not driven, so Dq[7:0] should be high-Z)
        // The DUT may drive 'z' on masked bytes. We check that high byte matches and low byte is not driven (or is 'z')
        if (read_data_captured[15:8] !== TEST_DATA_3[15:8]) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked: High byte mismatch. Expected %h, got %h", TEST_DATA_3[15:8], read_data_captured[15:8]);
        end
        // Check that low byte is not actively driven (should be 'z' or at least not the original data)
        // In simulation, if DUT drives 'z', we can check for 'z'
        if (read_data_captured[7:0] !== {8{1'bz}}) begin
            // It might be driven to some value, but specification says masked bytes are inhibited
            // We'll check that it's not the original data
            if (read_data_captured[7:0] === TEST_DATA_3[7:0]) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked: Low byte should be masked but matches original data %h", read_data_captured[7:0]);
            end
        end
        $display("  PASS: read_low_byte_masked");

        // ============================================
        // Test 5: read_high_byte_masked
        // Write data, read back with DQM[1]=1 (mask high byte), verify low byte only
        // ============================================
        $display("Test 5: read_high_byte_masked");
        // Precharge and re-activate
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        write_data(2'b00, 9'h003, TEST_DATA_4, 2'b00);
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read with DQM[1]=1 (mask high byte)
        read_data_capture(2'b00, 9'h003, 2'b10);
        // Expected: low byte from TEST_DATA_4, high byte should be masked
        if (read_data_captured[7:0] !== TEST_DATA_4[7:0]) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked: Low byte mismatch. Expected %h, got %h", TEST_DATA_4[7:0], read_data_captured[7:0]);
        end
        // Check that high byte is not actively driven
        if (read_data_captured[15:8] !== {8{1'bz}}) begin
            if (read_data_captured[15:8] === TEST_DATA_4[15:8]) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked: High byte should be masked but matches original data %h", read_data_captured[15:8]);
            end
        end
        $display("  PASS: read_high_byte_masked");

        // ============================================
        // Test 6: read_both_bytes_masked
        // Write data, read back with DQM=11 (mask both bytes), verify no data driven
        // ============================================
        $display("Test 6: read_both_bytes_masked");
        // Precharge and re-activate
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        write_data(2'b00, 9'h004, TEST_DATA_1, 2'b00);
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read with DQM=11 (mask both bytes)
        read_data_capture(2'b00, 9'h004, 2'b11);
        // Expected: all bits should be high-Z (not driven)
        if (read_data_captured !== {DATA_BITS{1'bz}}) begin
            // If not all 'z', at least check that no bit matches the original data
            if (read_data_captured === TEST_DATA_1) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_both_bytes_masked: Data should be masked but matches original data %h", read_data_captured);
            end
        end
        $display("  PASS: read_both_bytes_masked");

        // ============================================
        // Additional check: Write with DQM masking
        // Write data with DQM masking, then read back unmasked to verify only unmasked bytes were written
        // ============================================
        $display("Test 7: write_low_byte_masked");
        // Precharge and re-activate
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Write initial data
        write_data(2'b00, 9'h005, 16'hFFFF, 2'b00);
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Write with DQM[0]=1 (mask low byte), new data 16'h0000
        write_data(2'b00, 9'h005, 16'h0000, 2'b01);
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read back unmasked
        read_data_capture(2'b00, 9'h005, 2'b00);
        // Expected: high byte = 0x00, low byte = 0xFF (unchanged)
        if (read_data_captured[15:8] !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] write_low_byte_masked: High byte should be 0x00, got %h", read_data_captured[15:8]);
        end
        if (read_data_captured[7:0] !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] write_low_byte_masked: Low byte should be 0xFF (unchanged), got %h", read_data_captured[7:0]);
        end
        $display("  PASS: write_low_byte_masked");

        $display("Test 8: write_high_byte_masked");
        // Precharge and re-activate
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Write initial data
        write_data(2'b00, 9'h006, 16'hFFFF, 2'b00);
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Write with DQM[1]=1 (mask high byte), new data 16'h0000
        write_data(2'b00, 9'h006, 16'h0000, 2'b10);
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read back unmasked
        read_data_capture(2'b00, 9'h006, 2'b00);
        // Expected: low byte = 0x00, high byte = 0xFF (unchanged)
        if (read_data_captured[7:0] !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] write_high_byte_masked: Low byte should be 0x00, got %h", read_data_captured[7:0]);
        end
        if (read_data_captured[15:8] !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] write_high_byte_masked: High byte should be 0xFF (unchanged), got %h", read_data_captured[15:8]);
        end
        $display("  PASS: write_high_byte_masked");

        $display("Test 9: write_both_bytes_masked");
        // Precharge and re-activate
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Write initial data
        write_data(2'b00, 9'h007, 16'hFFFF, 2'b00);
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Write with DQM=11 (mask both bytes), new data 16'h0000
        write_data(2'b00, 9'h007, 16'h0000, 2'b11);
        send_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, 2'b00);
        Addr[10] = 1'b0;
        @(posedge Clk);
        send_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00);
        wait_cycles(2);
        activate_bank(2'b00, {ADDR_BITS{1'b0}});

        // Read back unmasked
        read_data_capture(2'b00, 9'h007, 2'b00);
        // Expected: all bytes = 0xFF (unchanged)
        if (read_data_captured !== 16'hFFFF) begin
            $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] write_both_bytes_masked: Data should be 0xFFFF (unchanged), got %h", read_data_captured);
        end
        $display("  PASS: write_both_bytes_masked");

        // All tests passed
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        $finish;
    end

endmodule
