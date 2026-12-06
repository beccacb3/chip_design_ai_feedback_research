module tb_REQ_AUTO_REFRESH;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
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
        .Cas_n (Cas_n),
        .We_n  (We_n),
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

    // Timing parameters (in clock cycles at 100 MHz, period = 10 ns)
    // tRP  = 20 ns -> 2 cycles
    // tRCD = 20 ns -> 2 cycles
    // tRAS = 44 ns -> 5 cycles (ceil)
    // tRC  = 66 ns -> 7 cycles (ceil)
    // tRRD = 15 ns -> 2 cycles (ceil)
    // tMRD = 2 cycles
    localparam T_RP  = 2;
    localparam T_RCD = 2;
    localparam T_RAS = 5;
    localparam T_RC  = 7;
    localparam T_RRD = 2;
    localparam T_MRD = 2;

    // Helper task: send command
    task automatic send_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr_val, input [1:0] ba_val, input [1:0] dqm_val);
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr_val;
            Ba   = ba_val;
            Dqm  = dqm_val;
        end
    endtask

    // Helper task: wait N cycles with Cke high
    task automatic wait_cycles(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(negedge Clk);
            end
        end
    endtask

    // Helper task: initialize DUT (power-up sequence)
    task automatic init_dut();
        begin
            // Power-up: apply NOP with Cke low for 100 us (simplified to a few cycles)
            Cke  = 1'b0;
            send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);
            wait_cycles(10);
            Cke  = 1'b1;
            wait_cycles(2);

            // Precharge all banks
            send_cmd(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00, 2'b00);
            wait_cycles(T_RP);

            // Two auto-refresh cycles
            send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
            wait_cycles(T_RC);
            send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
            wait_cycles(T_RC);

            // Load mode register: CAS latency = 2, burst length = 1
            // Mode register format: {reserved, WB, OpMode, CAS Latency, BT, Burst Length}
            // CAS=2 -> 010, Burst=1 -> 000, BT=0 -> 0, OpMode=00, WB=0
            // Mode reg value: 12'b00_0_00_010_0_000 = 12'h020
            send_cmd(CMD_LOAD_MODE, 12'h020, 2'b00, 2'b00);
            wait_cycles(T_MRD);
        end
    endtask

    // Helper task: activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        begin
            send_cmd(CMD_ACTIVE, row, bank, 2'b00);
            wait_cycles(1);
        end
    endtask

    // Helper task: precharge a specific bank
    task automatic precharge_bank(input [1:0] bank);
        begin
            // A10 low = single bank precharge
            send_cmd(CMD_PRECHARGE, {1'b0, 11'h000}, bank, 2'b00);
            wait_cycles(T_RP);
        end
    endtask

    // Helper task: precharge all banks
    task automatic precharge_all();
        begin
            // A10 high = all banks precharge
            send_cmd(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00, 2'b00);
            wait_cycles(T_RP);
        end
    endtask

    // Helper task: write data to DUT
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input auto_precharge);
        begin
            // Issue write command
            send_cmd(CMD_WRITE, {auto_precharge, 2'b00, col}, bank, 2'b00);
            wait_cycles(0); // Data provided same cycle as write command (per spec)
            // Drive data
            Dq_oe  = 1'b1;
            Dq_drv = data;
            @(negedge Clk);
            Dq_oe  = 1'b0;
            // Wait for write recovery (tWR)
            wait_cycles(2);
        end
    endtask

    // Helper task: read data from DUT
    task automatic read_data(input [1:0] bank, input [COL_BITS-1:0] col, input auto_precharge, output [DATA_BITS-1:0] data);
        begin
            // Issue read command
            send_cmd(CMD_READ, {auto_precharge, 2'b00, col}, bank, 2'b00);
            // CAS latency = 2, data appears after 2 cycles
            wait_cycles(2);
            data = Dq;
            wait_cycles(1);
        end
    endtask

    // Helper task: issue auto-refresh
    task automatic auto_refresh();
        begin
            send_cmd(CMD_AUTO_REFRESH, 12'h000, 2'b00, 2'b00);
            wait_cycles(T_RC);
        end
    endtask

    // =========================================================================
    // Test: refresh_all_banks_precharged
    // Description: Verify that auto-refresh works when all banks are precharged.
    // =========================================================================
    task automatic test_refresh_all_banks_precharged();
        reg [DATA_BITS-1:0] read_data_val;
        reg [DATA_BITS-1:0] expected_data;
        integer i;
        begin
            $display("Running test_refresh_all_banks_precharged...");

            // Initialize DUT
            init_dut();

            // Write data to multiple banks to verify refresh preserves data
            // Activate Bank 0, Row 0
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            // Write to Bank 0, Col 0, data = 16'hAAAA
            write_data(2'b00, 9'h000, 16'hAAAA, 1'b0);
            // Precharge Bank 0
            precharge_bank(2'b00);

            // Activate Bank 1, Row 0
            activate_bank(2'b01, 12'h000);
            wait_cycles(T_RCD);
            // Write to Bank 1, Col 0, data = 16'h5555
            write_data(2'b01, 9'h000, 16'h5555, 1'b0);
            // Precharge Bank 1
            precharge_bank(2'b01);

            // Activate Bank 2, Row 0
            activate_bank(2'b10, 12'h000);
            wait_cycles(T_RCD);
            // Write to Bank 2, Col 0, data = 16'h1234
            write_data(2'b10, 9'h000, 16'h1234, 1'b0);
            // Precharge Bank 2
            precharge_bank(2'b10);

            // Activate Bank 3, Row 0
            activate_bank(2'b11, 12'h000);
            wait_cycles(T_RCD);
            // Write to Bank 3, Col 0, data = 16'hDEAD
            write_data(2'b11, 9'h000, 16'hDEAD, 1'b0);
            // Precharge Bank 3
            precharge_bank(2'b11);

            // All banks are now precharged. Issue auto-refresh.
            auto_refresh();

            // Verify data is preserved in all banks
            // Bank 0
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'hAAAA) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Bank 0 data corrupted after refresh. Expected 16'hAAAA, got 16'h%04h", read_data_val);
            end
            precharge_bank(2'b00);

            // Bank 1
            activate_bank(2'b01, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b01, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'h5555) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Bank 1 data corrupted after refresh. Expected 16'h5555, got 16'h%04h", read_data_val);
            end
            precharge_bank(2'b01);

            // Bank 2
            activate_bank(2'b10, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b10, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'h1234) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Bank 2 data corrupted after refresh. Expected 16'h1234, got 16'h%04h", read_data_val);
            end
            precharge_bank(2'b10);

            // Bank 3
            activate_bank(2'b11, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b11, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'hDEAD) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Bank 3 data corrupted after refresh. Expected 16'hDEAD, got 16'h%04h", read_data_val);
            end
            precharge_bank(2'b11);

            $display("PASS: test_refresh_all_banks_precharged");
        end
    endtask

    // =========================================================================
    // Test: refresh_with_active_bank
    // Description: Verify that auto-refresh works when a bank is active.
    // According to SDRAM spec, auto-refresh requires all banks to be precharged.
    // The DUT should handle this correctly (either by ignoring or by requiring
    // precharge first). We test that issuing auto-refresh with an active bank
    // does not corrupt data and that subsequent operations work correctly.
    // =========================================================================
    task automatic test_refresh_with_active_bank();
        reg [DATA_BITS-1:0] read_data_val;
        begin
            $display("Running test_refresh_with_active_bank...");

            // Initialize DUT
            init_dut();

            // Activate Bank 0, Row 0
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            // Write to Bank 0, Col 0, data = 16'hBEEF
            write_data(2'b00, 9'h000, 16'hBEEF, 1'b0);
            // Do NOT precharge Bank 0 - leave it active

            // Issue auto-refresh while Bank 0 is active
            // According to SDRAM spec, this is illegal, but the DUT should
            // handle it gracefully without crashing or corrupting memory.
            // We check that the DUT does not hang and that data is preserved.
            auto_refresh();

            // Now precharge Bank 0
            precharge_bank(2'b00);

            // Activate Bank 0 again and read back data
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'hBEEF) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corrupted after refresh with active bank. Expected 16'hBEEF, got 16'h%04h", read_data_val);
            end
            precharge_bank(2'b00);

            // Also verify that we can still perform normal operations after
            // Activate Bank 1, Row 0
            activate_bank(2'b01, 12'h000);
            wait_cycles(T_RCD);
            write_data(2'b01, 9'h000, 16'hCAFE, 1'b0);
            precharge_bank(2'b01);

            // Read back Bank 1
            activate_bank(2'b01, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b01, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'hCAFE) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Normal operation failed after refresh with active bank. Expected 16'hCAFE, got 16'h%04h", read_data_val);
            end
            precharge_bank(2'b01);

            $display("PASS: test_refresh_with_active_bank");
        end
    endtask

    // =========================================================================
    // Test: refresh_timing_constraints
    // Description: Verify that auto-refresh respects tRC timing (minimum time
    // between refresh commands).
    // =========================================================================
    task automatic test_refresh_timing_constraints();
        reg [DATA_BITS-1:0] read_data_val;
        begin
            $display("Running test_refresh_timing_constraints...");

            // Initialize DUT
            init_dut();

            // Write some data
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            write_data(2'b00, 9'h000, 16'hABCD, 1'b0);
            precharge_bank(2'b00);

            // Issue back-to-back auto-refresh commands with proper tRC spacing
            auto_refresh();
            // tRC is already waited inside auto_refresh task

            // Second auto-refresh
            auto_refresh();

            // Verify data integrity
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'hABCD) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corrupted after multiple refreshes. Expected 16'hABCD, got 16'h%04h", read_data_val);
            end
            precharge_bank(2'b00);

            $display("PASS: test_refresh_timing_constraints");
        end
    endtask

    // =========================================================================
    // Test: refresh_preserves_all_rows
    // Description: Verify that auto-refresh preserves data in multiple rows
    // within the same bank.
    // =========================================================================
    task automatic test_refresh_preserves_all_rows();
        reg [DATA_BITS-1:0] read_data_val;
        begin
            $display("Running test_refresh_preserves_all_rows...");

            // Initialize DUT
            init_dut();

            // Write to Bank 0, Row 0
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            write_data(2'b00, 9'h000, 16'h1111, 1'b0);
            precharge_bank(2'b00);

            // Write to Bank 0, Row 1
            activate_bank(2'b00, 12'h001);
            wait_cycles(T_RCD);
            write_data(2'b00, 9'h000, 16'h2222, 1'b0);
            precharge_bank(2'b00);

            // Write to Bank 0, Row 2
            activate_bank(2'b00, 12'h002);
            wait_cycles(T_RCD);
            write_data(2'b00, 9'h000, 16'h3333, 1'b0);
            precharge_bank(2'b00);

            // Issue auto-refresh
            auto_refresh();

            // Verify all rows preserved
            // Row 0
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'h1111) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Row 0 data corrupted. Expected 16'h1111, got 16'h%04h", read_data_val);
            end
            precharge_bank(2'b00);

            // Row 1
            activate_bank(2'b00, 12'h001);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'h2222) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Row 1 data corrupted. Expected 16'h2222, got 16'h%04h", read_data_val);
            end
            precharge_bank(2'b00);

            // Row 2
            activate_bank(2'b00, 12'h002);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            if (read_data_val !== 16'h3333) begin
                $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Row 2 data corrupted. Expected 16'h3333, got 16'h%04h", read_data_val);
            end
            precharge_bank(2'b00);

            $display("PASS: test_refresh_preserves_all_rows");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        Clk    = 1'b0;
        Cke    = 1'b1;
        Cs_n   = 1'b1;
        Ras_n  = 1'b1;
        Cas_n  = 1'b1;
        We_n   = 1'b1;
        Addr   = 12'h000;
        Ba     = 2'b00;
        Dqm    = 2'b00;
        Dq_oe  = 1'b0;
        Dq_drv = 16'h0000;

        // Wait for reset stabilization
        wait_cycles(5);

        // Run tests
        test_refresh_all_banks_precharged();
        test_refresh_with_active_bank();
        test_refresh_timing_constraints();
        test_refresh_preserves_all_rows();

        // All tests passed
        $display("PASS: [REQ_AUTO_REFRESH]");
        $finish;
    end

endmodule
