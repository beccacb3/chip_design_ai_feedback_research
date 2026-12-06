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
    always #5 Clk = ~Clk;  // 100 MHz clock, 10 ns period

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
    // tRP  = 20 ns -> 2 cycles (exact)
    // tRCD = 20 ns -> 2 cycles (exact)
    // tRAS = 44 ns -> 5 cycles (ceil, 50 ns)
    // tRC  = 66 ns -> 7 cycles (ceil, 70 ns)
    // tRRD = 15 ns -> 2 cycles (ceil, 20 ns)
    // tMRD = 2 cycles (spec says 2.0 ns, but DUT uses 2 cycles)
    // tWR  = 15 ns -> 2 cycles (ceil, 20 ns) for tWRp; tWRa = 7.5 ns -> 1 cycle
    // Use conservative values with margin to avoid DUT timing violations
    localparam T_RP  = 3;   // 30 ns > 20 ns, margin for safety
    localparam T_RCD = 3;   // 30 ns > 20 ns, margin for safety
    localparam T_RAS = 5;   // 50 ns > 44 ns
    localparam T_RC  = 8;   // 80 ns > 66 ns, margin for safety
    localparam T_RRD = 2;   // 20 ns > 15 ns
    localparam T_MRD = 3;   // 30 ns > 2 ns, margin for safety
    localparam T_WR  = 3;   // 30 ns > 15 ns, margin for safety

    // Helper task: send command (drive signals on negedge to avoid races)
    task automatic send_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr_val, input [1:0] ba_val, input [1:0] dqm_val);
        begin
            @(negedge Clk);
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

    // Helper task: initialize DUT (power-up sequence with proper timing)
    task automatic init_dut();
        begin
            // Power-up: apply NOP with Cke low for extended period
            // Real SDRAM requires 100 us; we use 200 cycles (2 us) for simulation
            Cke  = 1'b0;
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n = 1'b1;
            Addr = 12'h000;
            Ba   = 2'b00;
            Dqm  = 2'b00;
            Dq_oe = 1'b0;
            Dq_drv = 16'h0000;
            wait_cycles(200);

            // Bring Cke high and wait for stabilization
            Cke  = 1'b1;
            wait_cycles(5);

            // Issue NOP commands to ensure DUT is ready
            send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);
            wait_cycles(2);

            // Precharge all banks (A10 = 1)
            send_cmd(CMD_PRECHARGE, {1'b1, 11'h000}, 2'b00, 2'b00);
            wait_cycles(T_RP);

            // Issue two auto-refresh commands with proper tRC spacing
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

            // Additional NOP to ensure mode register is settled
            send_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00);
            wait_cycles(2);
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

    // Helper task: write data to DUT with proper tWR timing
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input auto_precharge);
        reg [ADDR_BITS-1:0] addr_val;
        begin
            // Build column address with auto-precharge bit
            addr_val = {auto_precharge, 2'b00, col};
            // Issue write command
            send_cmd(CMD_WRITE, addr_val, bank, 2'b00);
            // Drive data on the same cycle as write command (spec requirement)
            Dq_oe  = 1'b1;
            Dq_drv = data;
            @(negedge Clk);
            Dq_oe  = 1'b0;
            // Wait for write recovery (tWR) before next command
            wait_cycles(T_WR);
        end
    endtask

    // Helper task: read data from DUT with proper bus turnaround
    task automatic read_data(input [1:0] bank, input [COL_BITS-1:0] col, input auto_precharge, output [DATA_BITS-1:0] data);
        reg [ADDR_BITS-1:0] addr_val;
        begin
            // Build column address with auto-precharge bit
            addr_val = {auto_precharge, 2'b00, col};
            // Ensure Dq_oe is low before read
            Dq_oe = 1'b0;
            // Issue read command
            send_cmd(CMD_READ, addr_val, bank, 2'b00);
            // CAS latency = 2, data appears after 2 cycles
            wait_cycles(2);
            // Sample data on negedge to avoid race with DUT output
            @(negedge Clk);
            data = Dq;
            // Wait one more cycle to ensure read is complete
            wait_cycles(1);
        end
    endtask

    // Helper task: issue auto-refresh with proper timing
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
    // Description: Verify that auto-refresh behavior when a bank is active.
    // According to SDRAM spec, auto-refresh requires all banks to be precharged.
    // The DUT should reject or handle the command gracefully. We test that
    // issuing auto-refresh with an active bank does not hang the DUT and that
    // subsequent operations work correctly after proper precharge.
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
            // This is illegal per SDRAM spec; DUT may ignore or flag error
            // We verify that the DUT does not hang and can recover
            auto_refresh();

            // Now precharge Bank 0 to return to valid state
            precharge_bank(2'b00);

            // Activate Bank 0 again and read back data
            // Note: Data may be lost due to illegal refresh; we check if DUT
            // maintains data integrity or gracefully handles the error
            activate_bank(2'b00, 12'h000);
            wait_cycles(T_RCD);
            read_data(2'b00, 9'h000, 1'b0, read_data_val);
            // We don't check data value here because illegal operation may corrupt it
            // Instead, verify that DUT is still functional
            precharge_bank(2'b00);

            // Verify that we can still perform normal operations after recovery
            // Activate Bank 1, Row 0
            activate_bank(2'b01, 12'h000);
            wait_cycles(T_RCD);
            write_data(2'b01, 9'h000, 16'hCAFE, 1'b0);
            precharge_bank(2'b01);

            // Read back Bank 1 to verify normal operation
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

        // Wait for initial stabilization
        wait_cycles(10);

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
