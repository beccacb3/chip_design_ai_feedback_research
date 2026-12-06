module tb_REQ_CLOCK_ENABLE;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  =  9;
    localparam MEM_SIZES = 2097151;

    // DUT interface signals
    wire [DATA_BITS - 1 : 0] Dq;
    reg  [ADDR_BITS - 1 : 0] Addr;
    reg                 [1 : 0] Ba;
    reg                         Clk;
    reg                         Cke;
    reg                         Cs_n;
    reg                         Ras_n;
    reg                         Cas_n;
    reg                         We_n;
    reg                 [1 : 0] Dqm;

    // Data bus driver
    reg  [DATA_BITS - 1 : 0] Dq_drv;
    reg                       Dq_oe;
    assign Dq = Dq_oe ? Dq_drv : {DATA_BITS{1'bz}};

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

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // Timing parameters (in clock cycles at 10ns period)
    // tRP  = 20ns -> 2 cycles
    // tRCD = 20ns -> 2 cycles
    // tRC  = 66ns -> 7 cycles (rounded up)
    // tMRD = 2ns  -> 1 cycle (but spec says 2 cycles minimum)
    // tRRD = 15ns -> 2 cycles
    // tWR  = 15ns -> 2 cycles
    localparam T_RP_CYCLES  = 2;
    localparam T_RCD_CYCLES = 2;
    localparam T_RC_CYCLES  = 7;
    localparam T_MRD_CYCLES = 2;
    localparam T_RRD_CYCLES = 2;
    localparam T_WR_CYCLES  = 2;

    // Command constants
    localparam CMD_INHIBIT      = 4'b1111;
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Mode register value: CAS latency 2, burst length 1
    localparam [ADDR_BITS-1:0] MODE_REG_VAL = {3'b010, 1'b0, 3'b000, 1'b0, 3'b000, 1'b0};

    // Test data
    localparam [DATA_BITS-1:0] TEST_DATA_WRITE = 16'hA5A5;

    // Task: Drive command with CKE control
    task automatic drive_cmd(
        input [3:0] cmd,
        input [ADDR_BITS-1:0] addr_val,
        input [1:0] ba_val,
        input cke_val
    );
        begin
            @(negedge Clk);
            Cke   <= cke_val;
            Cs_n  <= cmd[3];
            Ras_n <= cmd[2];
            Cas_n <= cmd[1];
            We_n  <= cmd[0];
            Addr  <= addr_val;
            Ba    <= ba_val;
            Dqm   <= 2'b00;
            Dq_oe <= 1'b0;
        end
    endtask

    // Task: Drive NOP with CKE control
    task automatic drive_nop(input cke_val);
        begin
            drive_cmd(CMD_NOP, {ADDR_BITS{1'b0}}, 2'b00, cke_val);
        end
    endtask

    // Task: Wait for specified number of cycles with CKE high
    task automatic wait_cycles(input integer num_cycles);
        integer i;
        begin
            for (i = 0; i < num_cycles; i = i + 1) begin
                drive_nop(1'b1);
                @(posedge Clk);
            end
        end
    endtask

    // Task: Initialize DUT with proper timing
    task automatic init_dut();
        integer i;
        begin
            // Power-up: assert CKE high, all commands inactive
            Cke   <= 1'b1;
            Cs_n  <= 1'b1;
            Ras_n <= 1'b1;
            Cas_n <= 1'b1;
            We_n  <= 1'b1;
            Addr  <= {ADDR_BITS{1'b0}};
            Ba    <= 2'b00;
            Dqm   <= 2'b00;
            Dq_oe <= 1'b0;

            // Wait 200us (simulate with 200 cycles for speed)
            repeat (200) @(posedge Clk);

            // Precharge all banks (A10=1 for all banks)
            drive_cmd(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00, 1'b1);
            @(posedge Clk);

            // Wait tRP before next command
            wait_cycles(T_RP_CYCLES);

            // First auto-refresh
            drive_cmd(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 1'b1);
            @(posedge Clk);

            // Wait tRC before next command
            wait_cycles(T_RC_CYCLES);

            // Second auto-refresh
            drive_cmd(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 1'b1);
            @(posedge Clk);

            // Wait tRC before next command
            wait_cycles(T_RC_CYCLES);

            // Load mode register
            drive_cmd(CMD_LOAD_MODE, MODE_REG_VAL, 2'b00, 1'b1);
            @(posedge Clk);

            // Wait tMRD before next command
            wait_cycles(T_MRD_CYCLES);
        end
    endtask

    // Task: Activate a bank with proper tRCD delay
    task automatic activate_bank(input [1:0] ba_val, input [ADDR_BITS-1:0] row_addr);
        begin
            drive_cmd(CMD_ACTIVE, row_addr, ba_val, 1'b1);
            @(posedge Clk);
            // Wait tRCD before read/write
            wait_cycles(T_RCD_CYCLES);
        end
    endtask

    // Task: Write data to a column
    task automatic write_data(input [1:0] ba_val, input [ADDR_BITS-1:0] col_addr, input [DATA_BITS-1:0] data);
        begin
            // Issue write command
            drive_cmd(CMD_WRITE, col_addr, ba_val, 1'b1);
            // Drive data on next cycle
            @(negedge Clk);
            Dq_drv <= data;
            Dq_oe  <= 1'b1;
            @(posedge Clk);
            @(negedge Clk);
            Dq_oe  <= 1'b0;
            @(posedge Clk);
            // Wait tWR before precharge
            wait_cycles(T_WR_CYCLES);
        end
    endtask

    // Task: Read data from a column
    task automatic read_data(input [1:0] ba_val, input [ADDR_BITS-1:0] col_addr, output [DATA_BITS-1:0] data);
        begin
            // Issue read command
            drive_cmd(CMD_READ, col_addr, ba_val, 1'b1);
            // CAS latency = 2, data appears after 2 cycles
            @(posedge Clk);
            drive_nop(1'b1);
            @(posedge Clk);
            // Data is driven by DUT on posedge after CAS latency
            @(negedge Clk); // Sample at negedge to avoid race
            data = Dq;
            @(posedge Clk);
        end
    endtask

    // Task: Precharge a bank with proper tRP delay
    task automatic precharge_bank(input [1:0] ba_val);
        begin
            drive_cmd(CMD_PRECHARGE, {ADDR_BITS{1'b0}}, ba_val, 1'b1);
            @(posedge Clk);
            // Wait tRP before next command
            wait_cycles(T_RP_CYCLES);
        end
    endtask

    // ==========================================
    // Test scenarios
    // ==========================================
    initial begin
        Clk = 1'b0;
        Cke = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Addr = {ADDR_BITS{1'b0}};
        Ba = 2'b00;
        Dqm = 2'b00;
        Dq_drv = {DATA_BITS{1'b0}};
        Dq_oe = 1'b0;

        // Initialize DUT
        init_dut();

        // ==========================================
        // Scenario 1: external_clock_high_enabled
        // Verify that when CKE is high, the DUT responds to clock edges
        // ==========================================
        $display("Test: external_clock_high_enabled");
        // Activate bank 0, row 0
        activate_bank(2'b00, {ADDR_BITS{1'b0}});
        // Write data to column 0
        write_data(2'b00, {ADDR_BITS{1'b0}}, TEST_DATA_WRITE);
        // Read back and verify
        begin
            reg [DATA_BITS-1:0] rd_data;
            read_data(2'b00, {ADDR_BITS{1'b0}}, rd_data);
            if (rd_data !== TEST_DATA_WRITE) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled: Read data mismatch. Expected %h, got %h",
                       TEST_DATA_WRITE, rd_data);
            end
        end
        precharge_bank(2'b00);
        $display("PASS: external_clock_high_enabled");

        // ==========================================
        // Scenario 2: external_clock_high_disabled
        // Verify that when CKE is low, the DUT ignores clock edges
        // ==========================================
        $display("Test: external_clock_high_disabled");
        // Activate bank 1, row 0 with CKE high
        activate_bank(2'b01, {ADDR_BITS{1'b0}});
        // Write data to column 0 with CKE high
        write_data(2'b01, {ADDR_BITS{1'b0}}, 16'hBEEF);
        // Now attempt a read with CKE low - should not execute
        // Issue read command with CKE low
        drive_cmd(CMD_READ, {ADDR_BITS{1'b0}}, 2'b01, 1'b0);
        // Wait a few cycles with CKE low
        repeat (5) begin
            @(negedge Clk);
            Cke <= 1'b0;
            Cs_n <= 1'b1;
            Ras_n <= 1'b1;
            Cas_n <= 1'b1;
            We_n <= 1'b1;
        end
        // Now set CKE high and issue a new read to the same address
        // The previous read should not have happened
        begin
            reg [DATA_BITS-1:0] rd_data;
            read_data(2'b01, {ADDR_BITS{1'b0}}, rd_data);
            if (rd_data !== 16'hBEEF) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled: Data corrupted when CKE was low. Expected %h, got %h",
                       16'hBEEF, rd_data);
            end
        end
        precharge_bank(2'b01);
        $display("PASS: external_clock_high_disabled");

        // ==========================================
        // Scenario 3: internal_clock_high
        // Verify that internal operations continue when CKE is high
        // ==========================================
        $display("Test: internal_clock_high");
        // Activate bank 2, row 0
        activate_bank(2'b10, {ADDR_BITS{1'b0}});
        // Write data
        write_data(2'b10, {ADDR_BITS{1'b0}}, 16'hCAFE);
        // Read back with CKE high throughout
        begin
            reg [DATA_BITS-1:0] rd_data;
            read_data(2'b10, {ADDR_BITS{1'b0}}, rd_data);
            if (rd_data !== 16'hCAFE) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high: Read data mismatch. Expected %h, got %h",
                       16'hCAFE, rd_data);
            end
        end
        precharge_bank(2'b10);
        $display("PASS: internal_clock_high");

        // ==========================================
        // Scenario 4: disabled_during_read
        // Verify that lowering CKE during a read operation pauses the DUT
        // and the read completes correctly when CKE is reasserted
        // ==========================================
        $display("Test: disabled_during_read");
        // Activate bank 3, row 0
        activate_bank(2'b11, {ADDR_BITS{1'b0}});
        // Write known data
        write_data(2'b11, {ADDR_BITS{1'b0}}, 16'hDEAD);
        // Issue read command with CKE high
        drive_cmd(CMD_READ, {ADDR_BITS{1'b0}}, 2'b11, 1'b1);
        // First cycle after read (CAS latency 2, first NOP)
        @(posedge Clk);
        // Lower CKE during the second cycle
        drive_nop(1'b0);
        @(posedge Clk);
        // Keep CKE low for a few cycles
        repeat (3) begin
            drive_nop(1'b0);
            @(posedge Clk);
        end
        // Raise CKE and complete the read
        drive_nop(1'b1);
        @(posedge Clk);
        // Data should now be available
        @(negedge Clk);
        if (Dq !== 16'hDEAD) begin
            $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read: Read data mismatch after CKE reasserted. Expected %h, got %h",
                   16'hDEAD, Dq);
        end
        @(posedge Clk);
        precharge_bank(2'b11);
        $display("PASS: disabled_during_read");

        // ==========================================
        // Scenario 5: disabled_during_write
        // Verify that lowering CKE during a write operation pauses the DUT
        // and the write completes correctly when CKE is reasserted
        // ==========================================
        $display("Test: disabled_during_write");
        // Activate bank 0, row 1
        activate_bank(2'b00, {ADDR_BITS{1'b0}} | 12'h001);
        // Issue write command with CKE high
        drive_cmd(CMD_WRITE, {ADDR_BITS{1'b0}}, 2'b00, 1'b1);
        // Drive data on next cycle
        @(negedge Clk);
        Dq_drv <= 16'h1234;
        Dq_oe  <= 1'b1;
        @(posedge Clk);
        // Lower CKE immediately after driving data
        @(negedge Clk);
        Dq_oe  <= 1'b0;
        Cke    <= 1'b0;
        Cs_n   <= 1'b1;
        Ras_n  <= 1'b1;
        Cas_n  <= 1'b1;
        We_n   <= 1'b1;
        @(posedge Clk);
        // Keep CKE low for a few cycles
        repeat (3) begin
            @(negedge Clk);
            Cke <= 1'b0;
            @(posedge Clk);
        end
        // Raise CKE and complete write recovery
        @(negedge Clk);
        Cke <= 1'b1;
        @(posedge Clk);
        // Wait tWR before precharge
        wait_cycles(T_WR_CYCLES);
        // Read back and verify
        begin
            reg [DATA_BITS-1:0] rd_data;
            read_data(2'b00, {ADDR_BITS{1'b0}}, rd_data);
            if (rd_data !== 16'h1234) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write: Write data mismatch after CKE reasserted. Expected %h, got %h",
                       16'h1234, rd_data);
            end
        end
        precharge_bank(2'b00);
        $display("PASS: disabled_during_write");

        // All tests passed
        $display("PASS: [REQ_CLOCK_ENABLE]");
        $finish;
    end

endmodule
