module tb_REQ_CLOCK_ENABLE;

    // DUT interface parameters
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

    // Data bus driver
    reg  [DATA_BITS-1:0] Dq_drv;
    reg                  Dq_oe;
    assign Dq = Dq_oe ? Dq_drv : {DATA_BITS{1'bz}};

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
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // Command encoding
    localparam CMD_INHIBIT      = 4'b1111;
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_BURST_TERM   = 4'b0110;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Mode register values
    localparam MODE_BURST_LEN_1  = 13'b0000000000000;
    localparam MODE_BURST_LEN_2  = 13'b0000000000001;
    localparam MODE_BURST_LEN_4  = 13'b0000000000010;
    localparam MODE_BURST_LEN_8  = 13'b0000000000011;
    localparam MODE_CAS_LAT_2    = 13'b0000000100000;
    localparam MODE_CAS_LAT_3    = 13'b0000001100000;

    // Test variables
    reg [DATA_BITS-1:0] read_data;
    reg [DATA_BITS-1:0] expected_data;
    integer i;

    // Helper: drive command on negedge to avoid races with DUT sampling on posedge
    task automatic drive_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] a, input [1:0] b, input [1:0] dqm_val);
        @(negedge Clk);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = a;
        Ba   = b;
        Dqm  = dqm_val;
    endtask

    // Helper: wait cycles with CKE control
    task automatic wait_cycles(input int n, input bit cke_val);
        Cke = cke_val;
        repeat (n) @(posedge Clk);
    endtask

    // Helper: initialize DUT with proper timing and state sequencing
    task automatic init_dut();
        integer init_cycle;
        // Power-up: start with clock low, CKE low, all controls inactive
        Clk  = 0;
        Cke  = 0;
        Cs_n = 1;
        Ras_n= 1;
        Cas_n= 1;
        We_n = 1;
        Addr = 0;
        Ba   = 0;
        Dqm  = 2'b00;
        Dq_oe = 0;
        Dq_drv = 0;

        // Apply power and stable clock with CKE high (200 cycles for stabilization)
        wait_cycles(200, 1'b1);

        // Precharge all banks (A10=1 for all banks)
        drive_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        // tRP = 20ns minimum, at 10ns period need at least 2 cycles
        // Use 4 cycles for safety margin to ensure all banks fully precharged
        wait_cycles(4, 1'b1);

        // Auto refresh x2 with proper timing
        // First auto refresh
        drive_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        // tRC = 66ns minimum, use 8 cycles for safety
        wait_cycles(8, 1'b1);

        // Second auto refresh
        drive_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(8, 1'b1);

        // Load mode register: CAS latency 2, burst length 1
        drive_cmd(CMD_LOAD_MODE, MODE_CAS_LAT_2 | MODE_BURST_LEN_1, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        // tMRD = 2 cycles minimum, use 3 for safety
        wait_cycles(3, 1'b1);
    endtask

    // Helper: activate a row in a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        drive_cmd(CMD_ACTIVE, row, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        // tRCD = 20ns minimum, 2 cycles at 10ns period, use 3 for safety
        wait_cycles(3, 1'b1);
    endtask

    // Helper: write data to a bank/column
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input auto_pre);
        reg [ADDR_BITS-1:0] addr_val;
        addr_val = {auto_pre, 2'b00, col};
        Dq_oe  = 1;
        Dq_drv = data;
        drive_cmd(CMD_WRITE, addr_val, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        Dq_oe  = 0;
        // tWR = 2 cycles minimum, use 3 for safety
        wait_cycles(3, 1'b1);
    endtask

    // Helper: read data from a bank/column
    task automatic read_data_task(input [1:0] bank, input [COL_BITS-1:0] col, input auto_pre);
        reg [ADDR_BITS-1:0] addr_val;
        addr_val = {auto_pre, 2'b00, col};
        drive_cmd(CMD_READ, addr_val, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        // CAS latency = 2, data appears 2 cycles after read command
        @(posedge Clk);
        @(posedge Clk);
        read_data = Dq;
    endtask

    // Helper: precharge a specific bank or all banks
    task automatic precharge_bank(input [1:0] bank, input all_banks);
        reg [ADDR_BITS-1:0] addr_val;
        addr_val = {all_banks, 11'b0};
        drive_cmd(CMD_PRECHARGE, addr_val, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        // tRP = 20ns minimum, 2 cycles at 10ns period, use 3 for safety
        wait_cycles(3, 1'b1);
    endtask

    // =============================================
    // Test: external_clock_high_enabled
    // Verify that when CKE is high, the DUT responds to commands normally
    // =============================================
    task test_external_clock_high_enabled();
        $display("[TEST] external_clock_high_enabled");
        init_dut();

        // Activate bank 0, row 0
        activate_bank(2'b00, 12'd0);

        // Write data with CKE high
        write_data(2'b00, 9'd0, 16'hABCD, 1'b0);

        // Read back with CKE high
        read_data_task(2'b00, 9'd0, 1'b0);
        if (read_data !== 16'hABCD) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled: Read data mismatch. Expected 16'hABCD, got %h", read_data);
        end

        // Precharge bank 0
        precharge_bank(2'b00, 1'b0);

        $display("[PASS] external_clock_high_enabled");
    endtask

    // =============================================
    // Test: external_clock_high_disabled
    // Verify that when CKE is low, commands are ignored
    // =============================================
    task test_external_clock_high_disabled();
        $display("[TEST] external_clock_high_disabled");
        init_dut();

        // Activate bank 0, row 0
        activate_bank(2'b00, 12'd0);

        // Write known data
        write_data(2'b00, 9'd0, 16'h1234, 1'b0);

        // Now disable CKE
        Cke = 1'b0;
        @(posedge Clk);

        // Attempt a write with CKE low - should be ignored
        Dq_oe  = 1;
        Dq_drv = 16'hFFFF;
        drive_cmd(CMD_WRITE, {1'b0, 2'b00, 9'd0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        Dq_oe  = 0;
        // Wait with CKE low
        wait_cycles(3, 1'b0);

        // Re-enable CKE
        Cke = 1'b1;
        @(posedge Clk);

        // Read back - should still be original data since write was ignored
        read_data_task(2'b00, 9'd0, 1'b0);
        if (read_data !== 16'h1234) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled: Write with CKE low was not ignored. Expected 16'h1234, got %h", read_data);
        end

        // Precharge bank 0
        precharge_bank(2'b00, 1'b0);

        $display("[PASS] external_clock_high_disabled");
    endtask

    // =============================================
    // Test: internal_clock_high
    // Verify internal clock gating: operations paused when CKE low
    // =============================================
    task test_internal_clock_high();
        $display("[TEST] internal_clock_high");
        init_dut();

        // Activate bank 0, row 0
        activate_bank(2'b00, 12'd0);

        // Write data
        write_data(2'b00, 9'd0, 16'hCAFE, 1'b0);

        // Start a read command
        drive_cmd(CMD_READ, {1'b0, 2'b00, 9'd0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);

        // Now drop CKE during the CAS latency period
        Cke = 1'b0;
        @(posedge Clk); // This cycle should be paused internally
        @(posedge Clk); // Another paused cycle

        // Raise CKE
        Cke = 1'b1;
        @(posedge Clk); // Internal clock resumes, data should appear now
        read_data = Dq;

        if (read_data !== 16'hCAFE) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high: Read data mismatch after CKE low during CAS latency. Expected 16'hCAFE, got %h", read_data);
        end

        // Precharge bank 0
        precharge_bank(2'b00, 1'b0);

        $display("[PASS] internal_clock_high");
    endtask

    // =============================================
    // Test: disabled_during_read
    // Verify that disabling CKE during a read burst pauses the burst
    // =============================================
    task test_disabled_during_read();
        $display("[TEST] disabled_during_read");

        // Initialize with burst length 1 first, then reconfigure for burst length 4
        init_dut();

        // Precharge all banks before reconfiguring mode register
        precharge_bank(2'b00, 1'b1);

        // Load mode: CAS 2, burst length 4
        drive_cmd(CMD_LOAD_MODE, MODE_CAS_LAT_2 | MODE_BURST_LEN_4, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(3, 1'b1);

        // Activate bank 0, row 0
        activate_bank(2'b00, 12'd0);

        // Write 4 words sequentially using single writes
        write_data(2'b00, 9'd0, 16'h0001, 1'b0);
        write_data(2'b00, 9'd1, 16'h0002, 1'b0);
        write_data(2'b00, 9'd2, 16'h0003, 1'b0);
        write_data(2'b00, 9'd3, 16'h0004, 1'b0);

        // Start a read burst at column 0
        drive_cmd(CMD_READ, {1'b0, 2'b00, 9'd0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);

        // Wait for first data (CAS latency 2)
        @(posedge Clk);
        @(posedge Clk);
        read_data = Dq;
        if (read_data !== 16'h0001) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read: First read data mismatch. Expected 16'h0001, got %h", read_data);
        end

        // Now drop CKE after first data
        Cke = 1'b0;
        @(posedge Clk); // Second data should be paused
        @(posedge Clk); // Still paused

        // Raise CKE
        Cke = 1'b1;
        @(posedge Clk); // Second data appears
        read_data = Dq;
        if (read_data !== 16'h0002) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read: Second read data mismatch after CKE low. Expected 16'h0002, got %h", read_data);
        end

        // Third data
        @(posedge Clk);
        read_data = Dq;
        if (read_data !== 16'h0003) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read: Third read data mismatch. Expected 16'h0003, got %h", read_data);
        end

        // Fourth data
        @(posedge Clk);
        read_data = Dq;
        if (read_data !== 16'h0004) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read: Fourth read data mismatch. Expected 16'h0004, got %h", read_data);
        end

        // Precharge bank 0
        precharge_bank(2'b00, 1'b0);

        $display("[PASS] disabled_during_read");
    endtask

    // =============================================
    // Test: disabled_during_write
    // Verify that disabling CKE during a write burst pauses the burst
    // =============================================
    task test_disabled_during_write();
        $display("[TEST] disabled_during_write");

        // Initialize with burst length 1 first, then reconfigure for burst length 4
        init_dut();

        // Precharge all banks before reconfiguring mode register
        precharge_bank(2'b00, 1'b1);

        // Load mode: CAS 2, burst length 4
        drive_cmd(CMD_LOAD_MODE, MODE_CAS_LAT_2 | MODE_BURST_LEN_4, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);
        wait_cycles(3, 1'b1);

        // Activate bank 0, row 0
        activate_bank(2'b00, 12'd0);

        // Start a write burst at column 0
        Dq_oe  = 1;
        Dq_drv = 16'hAAAA;
        drive_cmd(CMD_WRITE, {1'b0, 2'b00, 9'd0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, 0, 0, 0);

        // Second data
        Dq_drv = 16'hBBBB;
        @(posedge Clk);

        // Drop CKE before third data
        Cke = 1'b0;
        Dq_drv = 16'hCCCC; // This should be ignored while CKE is low
        @(posedge Clk);
        Dq_drv = 16'hDDDD; // This should also be ignored
        @(posedge Clk);

        // Raise CKE
        Cke = 1'b1;
        Dq_drv = 16'hCCCC; // Third data should be accepted now
        @(posedge Clk);

        // Fourth data
        Dq_drv = 16'hDDDD;
        @(posedge Clk);
        Dq_oe = 0;
        wait_cycles(3, 1'b1);

        // Read back to verify all four locations
        read_data_task(2'b00, 9'd0, 1'b0);
        if (read_data !== 16'hAAAA) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write: First write data mismatch. Expected 16'hAAAA, got %h", read_data);
        end

        read_data_task(2'b00, 9'd1, 1'b0);
        if (read_data !== 16'hBBBB) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write: Second write data mismatch. Expected 16'hBBBB, got %h", read_data);
        end

        read_data_task(2'b00, 9'd2, 1'b0);
        if (read_data !== 16'hCCCC) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write: Third write data mismatch. Expected 16'hCCCC, got %h", read_data);
        end

        read_data_task(2'b00, 9'd3, 1'b0);
        if (read_data !== 16'hDDDD) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write: Fourth write data mismatch. Expected 16'hDDDD, got %h", read_data);
        end

        // Precharge bank 0
        precharge_bank(2'b00, 1'b0);

        $display("[PASS] disabled_during_write");
    endtask

    // =============================================
    // Main test sequence
    // =============================================
    initial begin
        $display("========================================");
        $display("Starting REQ_CLOCK_ENABLE tests");
        $display("========================================");

        test_external_clock_high_enabled();
        test_external_clock_high_disabled();
        test_internal_clock_high();
        test_disabled_during_read();
        test_disabled_during_write();

        $display("========================================");
        $display("PASS: [REQ_CLOCK_ENABLE]");
        $display("========================================");
        $finish;
    end

endmodule
