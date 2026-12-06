module tb_REQ_CLOCK_ENABLE;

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

    // Tri-state control for Dq
    reg [DATA_BITS-1:0]  Dq_drive;
    reg                  Dq_oe;
    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};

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

    // Clock generation: 100 MHz (10ns period)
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

    // Mode register value: CAS latency 2, burst length 1
    localparam MODE_REG_VAL = {3'b000, 1'b0, 2'b00, 3'b010, 3'b000};
    // CAS latency = 2
    localparam CAS_LAT = 2;

    // Timing parameters (in clock cycles at 100MHz, 10ns period)
    // tRP  = 20ns = 2 cycles
    // tRCD = 20ns = 2 cycles
    // tWR  = 15ns = 2 cycles (tWRp=15ns, rounded up)
    // tRC  = 66ns = 7 cycles (rounded up)
    // tMRD = 2 cycles
    // tRRD = 15ns = 2 cycles (rounded up)
    localparam T_RP  = 2;
    localparam T_RCD = 2;
    localparam T_WR  = 2;
    localparam T_RC  = 7;
    localparam T_MRD = 2;
    localparam T_RRD = 2;

    // Helper task: drive command
    task automatic drive_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] a, input [1:0] b, input [1:0] dqm_val);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = a;
        Ba   = b;
        Dqm  = dqm_val;
    endtask

    // Helper task: drive NOP command
    task automatic drive_nop();
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
        Addr = '0;
        Ba   = 2'b00;
        Dqm  = 2'b00;
    endtask

    // Helper task: wait for N clock cycles with CKE high, driving NOP
    task automatic wait_cycles(input int n);
        int i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
            drive_nop();
        end
    endtask

    // Helper task: wait for N clock cycles, driving NOP, without assuming CKE state
    task automatic wait_cycles_cke(input int n);
        int i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
            drive_nop();
        end
    endtask

    // Helper task: full initialization sequence (self-contained, assumes CKE=1)
    task automatic init_dut();
        // Precharge all banks first (A10=1) to ensure clean state
        drive_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedg Clk);
        drive_nop();
        wait_cycles(T_RP);

        // First auto-refresh
        drive_cmd(CMD_AUTO_REFESH, '0, 2'b00, 2'b00);
        @(posedg Clk);
        drive_nop();
        wait_cycles(T_RC);

        // Second auto-refresh
        drive_cmd(CMD_AUTO_REFESH, '0, 2'b00, 2'b00);
        @(posedg Clk);
        drive_nop();
        wait_cycles(T_RC);

        // Load mode register
        drive_cmd(CMD_LOAD_MODE, MODE_REG_VAL, 2'b00, 2'b00);
        @(posedg Clk);
        drive_nop();
        wait_cycles(T_MRD);
    endtask

    // Helper task: activate a row in a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        drive_cmd(CMD_ACTVE, row, bank, 2'b00);
        @(posedg Clk);
        drive_nop();
        // tRCD delay
        wait_cycles(T_RCD);
    endtask

    // Helper task: write data to a column
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input auto_precharge);
        reg [ADDR_BITS-1:0] addr_val;
        addr_val = {auto_precharge, 2'b00, col};
        drive_cmd(CMD_WRITE, addr_val, bank, 2'b00);
        Dq_oe = 1'b1;
        Dq_drive = data;
        @(posedge Clk);
        Dq_oe = 1'b0;
        drive_nop();
        // tWR delay
        wait_cycles(T_WR);
    endtask

    // Helper task: read data from a column, returns data after CAS latency
    task automatic read_data(input [1:0] bank, input [COL_BITS-1:0] col, input auto_precharge, output [DATA_BITS-1:0] data);
        reg [ADDR_BITS-1:0] addr_val;
        addr_val = {auto_precharge, 2'b00, col};
        drive_cmd(CMD_READ, addr_val, bank, 2'b00);
        @(posedge Clk);
        drive_nop();
        // Wait for CAS latency
        wait_cycles(CAS_LAT - 1);
        @(posedge Clk);
        data = Dq;
        drive_nop();
    endtask

    // Helper task: precharge a bank
    task automatic precharge_bank(input [1:0] bank);
        drive_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, bank, 2'b00);
        @(posedge Clk);
        drive_nop();
        // tRP delay
        wait_cycles(T_RP);
    endtask

    // Helper task: precharge all banks
    task automatic precharge_all();
        drive_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_nop();
        wait_cycles(T_RP);
    endtask

    // =============================================================
    // Test scenarios
    // =============================================================
    initial begin
        // Initialize signals
        Clk = 1'b0;
        Cke = 1'b0;
        Cs_n = 1'b1;
        Ras_n= 1'b1;
        Cas_n= 1'b1;
        We_n = 1'b1;
        Addr = '0;
        Ba   = 2'b00;
        Dqm  = 2'b00;
        Dq_oe = 1'b0;
        Dq_drive = '0;

        // Wait a few cycles with CKE low (power-up simulation)
        repeat (100) @(posedg Clk);

        // Bring CKE high
        Cke = 1'b1;
        @(posedg Clk);
        drive_nop();
        @(posedg Clk);
        drive_nop();

        // Initialize DUT (self-contained, precharges all banks first)
        init_dut();

        // --------------------------------------------------------
        // Scenario 1: external_clock_high_enabled
        // Verify that when CKE is high, the DUT responds to commands
        // --------------------------------------------------------
        $display("TEST: external_clock_high_enabled");
        begin
            reg [DATA_BITS-1:0] rd_data;
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            // Write data to column 0
            write_data(2'b00, 9'h000, 16'hA5A5, 1'b0);
            // Precharge bank 0
            precharge_bank(2'b00);
            // Activate again
            activate_bank(2'b00, 12'h000);
            // Read back data
            read_data(2'b00, 9'h000, 1'b0, rd_data);
            if (rd_data !== 16'hA5A5) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_enabled: Read data mismatch. Expected %h, got %h", 16'hA5A5, rd_data);
            end
            precharge_bank(2'b00);
        end
        $display("PASS: external_clock_high_enabled");

        // --------------------------------------------------------
        // Scenario 2: external_clock_high_disabled
        // Verify that when CKE is low, the DUT pauses operations
        // --------------------------------------------------------
        $display("TEST: external_clock_high_disabled");
        begin
            reg [DATA_BITS-1:0] rd_data;
            // Activate bank 1, row 0
            activate_bank(2'b01, 12'h000);
            // Write known data
            write_data(2'b01, 9'h000, 16'hBEEF, 1'b0);
            // Precharge
            precharge_bank(2'b01);
            // Activate again
            activate_bank(2'b01, 12'h000);

            // Now drive CKE low
            Cke = 1'b0;
            @(posedg Clk);
            drive_nop();

            // Issue a write command while CKE is low - should be paused/ignored
            drive_cmd(CMD_WRITE, {1'b0, 2'b00, 9'h000}, 2'b01, 2'b00);
            Dq_oe = 1'b1;
            Dq_drive = 16'hDEAD;
            @(posedge Clk);
            Dq_oe = 1'b0;
            drive_nop();

            // Wait a few cycles with CKE low
            wait_cycles_cke(3);

            // Bring CKE high
            Cke = 1'b1;
            @(posedge Clk);
            drive_nop();

            // Read back - should still be BEEF, not DEAD (write was paused/ignored)
            read_data(2'b01, 9'h000, 1'b0, rd_data);
            if (rd_data !== 16'hBEEF) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] external_clock_high_disabled: Write during CKE low was not ignored. Expected %h, got %h", 16'hBEEF, rd_data);
            end
            precharge_bank(2'b01);
        end
        $display("PASS: external_clock_high_disabled");

        // --------------------------------------------------------
        // Scenario 3: internal_clock_high
        // Verify that internal clock follows CKE: when CKE transitions
        // low, internal operations pause; when CKE returns high,
        // operations resume correctly.
        // --------------------------------------------------------
        $display("TEST: internal_clock_high");
        begin
            reg [DATA_BITS-1:0] rd_data;
            // Activate bank 2, row 0
            activate_bank(2'b10, 12'h000);
            // Write data
            write_data(2'b10, 9'h000, 16'hCAFE, 1'b0);
            // Precharge
            precharge_bank(2'b10);
            // Activate again
            activate_bank(2'b10, 12'h000);

            // Start a read command
            drive_cmd(CMD_READ, {1'b0, 2'b00, 9'h000}, 2'b10, 2'b00);
            @(posedge Clk);
            drive_nop();

            // Immediately after issuing read, drop CKE low
            Cke = 1'b0;
            // Wait several cycles with CKE low
            wait_cycles_cke(5);
            // Bring CKE high
            Cke = 1'b1;
            @(posedge Clk);
            drive_nop();
            // Wait for CAS latency (should still be valid after CKE resume)
            wait_cycles(CAS_LAT);
            @(posedg Clk);
            rd_data = Dq;
            drive_nop();

            if (rd_data !== 16'hCAFE) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] internal_clock_high: Read after CKE resume mismatch. Expected %h, got %h", 16'hCAFE, rd_data);
            end
            precharge_bank(2'b10);
        end
        $display("PASS: internal_clock_high");

        // --------------------------------------------------------
        // Scenario 4: disabled_during_read
        // Verify that disabling CKE during a read operation pauses
        // the output, and data remains valid when CKE re-enabled.
        // --------------------------------------------------------
        $display("TEST: disabled_during_read");
        begin
            reg [DATA_BITS-1:0] rd_data;
            // Activate bank 3, row 0
            activate_bank(2'b11, 12'h000);
            // Write data
            write_data(2'b11, 9'h000, 16'h1234, 1'b0);
            // Precharge
            precharge_bank(2'b11);
            // Activate again
            activate_bank(2'b11, 12'h000);

            // Issue read command
            drive_cmd(CMD_READ, {1'b0, 2'b00, 9'h000}, 2'b11, 2'b00);
            @(posedge Clk);
            drive_nop();

            // Wait one cycle, then drop CKE low during the read latency
            @(posedge Clk);
            drive_nop();
            Cke = 1'b0;
            // Wait several cycles with CKE low
            wait_cycles_cke(4);
            // Bring CKE high
            Cke = 1'b1;
            @(posedge Clk);
            drive_nop();
            // Wait remaining CAS latency (we already waited 1 cycle before CKE low)
            // CAS_LAT=2, we issued read, waited 1 cycle (posedge), then 1 more cycle (posedge) before CKE low
            // So we've consumed 2 cycles of CAS latency already
            // Data should be available now
            @(posedge Clk);
            rd_data = Dq;
            drive_nop();

            if (rd_data !== 16'h1234) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_read: Read data mismatch after CKE disable during read. Expected %h, got %h", 16'h1234, rd_data);
            end
            precharge_bank(2'b11);
        end
        $display("PASS: disabled_during_read");

        // --------------------------------------------------------
        // Scenario 5: disabled_during_write
        // Verify that disabling CKE during a write operation pauses
        // the write, and data is written when CKE re-enabled.
        // --------------------------------------------------------
        $display("TEST: disabled_during_write");
        begin
            reg [DATA_BITS-1:0] rd_data;
            // Activate bank 0, row 1
            activate_bank(2'b00, 12'h001);
            // Write initial data
            write_data(2'b00, 9'h000, 16'hAAAA, 1'b0);
            // Precharge
            precharge_bank(2'b00);
            // Activate again
            activate_bank(2'b00, 12'h001);

            // Issue write command
            drive_cmd(CMD_WRITE, {1'b0, 2'b00, 9'h000}, 2'b00, 2'b00);
            Dq_oe = 1'b1;
            Dq_drive = 16'h5555;
            @(posedg Clk);
            Dq_oe = 1'b0;
            drive_nop();

            // Immediately drop CKE low after write command
            Cke = 1'b0;
            // Wait several cycles with CKE low
            wait_cycles_cke(5);
            // Bring CKE high
            Cke = 1'b1;
            @(posedge Clk);
            drive_nop();
            // Wait for write recovery (tWR) after CKE re-enabled
            wait_cycles(T_WR);

            // Read back - should be 5555 if write completed after CKE resume
            read_data(2'b00, 9'h000, 1'b0, rd_data);
            if (rd_data !== 16'h5555) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] disabled_during_write: Write data mismatch after CKE disable during write. Expected %h, got %h", 16'h5555, rd_data);
            end
            precharge_bank(2'b00);
        end
        $display("PASS: disabled_during_write");

        // --------------------------------------------------------
        // Additional corner case: CKE low during activate
        // --------------------------------------------------------
        $display("TEST: CKE low during activate");
        begin
            reg [DATA_BITS-1:0] rd_data;
            // Drop CKE low
            Cke = 1'b0;
            @(posedge Clk);
            drive_nop();

            // Attempt to activate bank 1, row 2 while CKE low
            drive_cmd(CMD_ACTIVE, 12'h002, 2'b01, 2'b00);
            @(posedg Clk);
            drive_nop();
            // Wait
            wait_cycles_cke(3);
            // Bring CKE high
            Cke = 1'b1;
            @(posedg Clk);
            drive_nop();

            // Now properly activate bank 1, row 2
            activate_bank(2'b01, 12'h002);
            // Write data
            write_data(2'b01, 9'h000, 16'hCCCC, 1'b0);
            // Precharge
            precharge_bank(2'b01);
            // Activate again
            activate_bank(2'b01, 12'h002);
            // Read back
            read_data(2'b01, 9'h000, 1'b0, rd_data);
            if (rd_data !== 16'hCCCC) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] CKE low during activate: Data mismatch. Expected %h, got %h", 16'hCCCC, rd_data);
            end
            precharge_bank(2'b01);
        end
        $display("PASS: CKE low during activate");

        // --------------------------------------------------------
        // Additional corner case: CKE low during precharge
        // --------------------------------------------------------
        $display("TEST: CKE low during precharge");
        begin
            reg [DATA_BITS-1:0] rd_data;
            // Activate bank 2, row 3
            activate_bank(2'b10, 12'h003);
            // Write data
            write_data(2'b10, 9'h000, 16'hDDDD, 1'b0);

            // Drop CKE low
            Cke = 1'b0;
            @(posedge Clk);
            drive_nop();

            // Attempt precharge while CKE low
            drive_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, 2'b10, 2'b00);
            @(posedge Clk);
            drive_nop();
            wait_cycles_cke(3);
            // Bring CKE high
            Cke = 1'b1;
            @(posedge Clk);
            drive_nop();

            // Now properly precharge
            precharge_bank(2'b10);
            // Activate again
            activate_bank(2'b10, 12'h003);
            // Read back
            read_data(2'b10, 9'h000, 1'b0, rd_data);
            if (rd_data !== 16'hDDDD) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] CKE low during precharge: Data mismatch. Expected %h, got %h", 16'hDDDD, rd_data);
            end
            precharge_bank(2'b10);
        end
        $display("PASS: CKE low during precharge");

        // --------------------------------------------------------
        // Additional corner case: CKE low during auto-refresh
        // --------------------------------------------------------
        $display("TEST: CKE low during auto-refresh");
        begin
            reg [DATA_BITS-1:0] rd_data;
            // Ensure all banks are precharged first
            precharge_all();

            // Drop CKE low
            Cke = 1'b0;
            @(posedg Clk);
            drive_nop();

            // Attempt auto-refresh while CKE low
            drive_cmd(CMD_AUTO_REFESH, '0, 2'b00, 2'b00);
            @(posedg Clk);
            drive_nop();
            wait_cycles_cke(3);
            // Bring CKE high
            Cke = 1'b1;
            @(posedg Clk);
            drive_nop();

            // Perform a normal auto-refresh to ensure DUT is still functional
            drive_cmd(CMD_AUTO_REFESH, '0, 2'b00, 2'b00);
            @(posedg Clk);
            drive_nop();
            wait_cycles(T_RC);

            // Verify memory still works
            activate_bank(2'b00, 12'h004);
            write_data(2'b00, 9'h000, 16'hEEEE, 1'b0);
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h004);
            read_data(2'b00, 9'h000, 1'b0, rd_data);
            if (rd_data !== 16'hEEEE) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] CKE low during auto-refresh: Data mismatch. Expected %h, got %h", 16'hEEEE, rd_data);
            end
            precharge_bank(2'b00);
        end
        $display("PASS: CKE low during auto-refresh");

        // --------------------------------------------------------
        // Additional corner case: CKE low during load mode register
        // --------------------------------------------------------
        $display("TEST: CKE low during load mode register");
        begin
            reg [DATA_BITS-1:0] rd_data;
            // Ensure all banks are precharged first
            precharge_all();

            // Drop CKE low
            Cke = 1'b0;
            @(posedg Clk);
            drive_nop();

            // Attempt load mode register while CKE low
            drive_cmd(CMD_LOAD_MODE, MODE_REG_VAL, 2'b00, 2'b00);
            @(posedg Clk);
            drive_nop();
            wait_cycles_cke(3);
            // Bring CKE high
            Cke = 1'b1;
            @(posedg Clk);
            drive_nop();

            // Verify DUT still functional with original mode register
            activate_bank(2'b11, 12'h005);
            write_data(2'b11, 9'h000, 16'hFFFF, 1'b0);
            precharge_bank(2'b11);
            activate_bank(2'b11, 12'h005);
            read_data(2'b11, 9'h000, 1'b0, rd_data);
            if (rd_data !== 16'hFFFF) begin
                $fatal(1, "FAIL: [REQ_CLOCK_ENABLE] CKE low during load mode register: Data mismatch. Expected %h, got %h", 16'hFFFF, rd_data);
            end
            precharge_bank(2'b11);
        end
        $display("PASS: CKE low during load mode register");

        // All tests passed
        $display("PASS: [REQ_CLOCK_ENABLE]");
        $finish;
    end

endmodule
