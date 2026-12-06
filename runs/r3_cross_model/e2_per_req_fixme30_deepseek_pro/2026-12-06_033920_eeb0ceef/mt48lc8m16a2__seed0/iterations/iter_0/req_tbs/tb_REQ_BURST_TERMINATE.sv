module tb_REQ_BURST_TERMINATE;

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

    // Bidirectional Dq control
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

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    typedef enum logic [3:0] {
        CMD_NOP          = 4'b0111,
        CMD_ACTIVATE     = 4'b0011,
        CMD_READ         = 4'b0101,
        CMD_WRITE        = 4'b0100,
        CMD_BURST_TERM   = 4'b0110,
        CMD_PRECHARGE    = 4'b0010,
        CMD_AUTO_REFRESH = 4'b0001,
        CMD_LOAD_MODE    = 4'b0000
    } sdram_cmd_t;

    // Mode register values
    localparam [12:0] MODE_REG_CAS2_BL1 = {3'b000, 1'b0, 2'b00, 3'b010, 1'b0, 3'b000};
    localparam [12:0] MODE_REG_CAS3_BL1 = {3'b000, 1'b0, 2'b00, 3'b011, 1'b0, 3'b000};

    // Test data
    localparam [DATA_BITS-1:0] TEST_DATA_WRITE = 16'hA5A5;
    localparam [DATA_BITS-1:0] TEST_DATA_READ  = 16'h5A5A;

    // Helper task: issue command
    task automatic issue_cmd(input sdram_cmd_t cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input [1:0] dqm);
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr;
            Ba   = bank;
            Dqm  = dqm;
        end
    endtask

    // Helper task: wait cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Helper task: initialize DUT
    task automatic init_dut();
        begin
            Clk   = 0;
            Cke   = 1;
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            Addr  = 0;
            Ba    = 0;
            Dqm   = 0;
            Dq_oe = 0;
            Dq_drv = 0;

            // Power-up sequence: wait 200us (simplified to 200 cycles)
            wait_cycles(200);

            // Precharge all banks
            issue_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
            wait_cycles(2); // tRP

            // Two auto-refresh cycles
            issue_cmd(CMD_AUTO_REFRESH, 12'b0, 2'b00, 2'b00);
            wait_cycles(8);
            issue_cmd(CMD_AUTO_REFRESH, 12'b0, 2'b00, 2'b00);
            wait_cycles(8);

            // Load mode register: CAS=2, BL=1
            issue_cmd(CMD_LOAD_MODE, MODE_REG_CAS2_BL1, 2'b00, 2'b00);
            wait_cycles(2); // tMRD
        end
    endtask

    // Helper task: activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        begin
            issue_cmd(CMD_ACTIVATE, row, bank, 2'b00);
            wait_cycles(2); // tRCD
        end
    endtask

    // Helper task: write data with auto-precharge off
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input [1:0] dqm);
        begin
            // Issue write command (A10=0 for no auto-precharge)
            issue_cmd(CMD_WRITE, {2'b00, col}, bank, dqm);
            @(posedge Clk); // Data is driven on next cycle
            Dq_oe  = 1;
            Dq_drv = data;
            @(posedge Clk);
            Dq_oe  = 0;
            Dq_drv = 0;
            // Wait for write recovery
            wait_cycles(2);
        end
    endtask

    // Helper task: read data with auto-precharge off
    task automatic read_data(input [1:0] bank, input [COL_BITS-1:0] col, output [DATA_BITS-1:0] data, input [1:0] dqm);
        begin
            // Issue read command (A10=0 for no auto-precharge)
            issue_cmd(CMD_READ, {2'b00, col}, bank, dqm);
            // CAS latency = 2, data appears after 2 cycles
            wait_cycles(2);
            data = Dq;
        end
    endtask

    // Helper task: precharge a bank
    task automatic precharge_bank(input [1:0] bank);
        begin
            issue_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, bank, 2'b00);
            wait_cycles(2); // tRP
        end
    endtask

    // =========================================================================
    // Test: burst_terminate_cas_latency_2
    // =========================================================================
    task automatic test_burst_terminate_cas_latency_2();
        reg [DATA_BITS-1:0] read_val;
        begin
            $display("Running test_burst_terminate_cas_latency_2...");

            // Initialize DUT with CAS=2, BL=1
            init_dut();

            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);

            // Write known data to column 0
            write_data(2'b00, 9'h000, TEST_DATA_WRITE, 2'b00);

            // Precharge and re-activate to ensure clean state
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h000);

            // Issue read command (CAS=2)
            issue_cmd(CMD_READ, {2'b00, 9'h000}, 2'b00, 2'b00);
            // Wait 1 cycle, then issue burst terminate
            @(posedge Clk);
            issue_cmd(CMD_BURST_TERM, 12'b0, 2'b00, 2'b00);

            // After CAS latency (2 cycles from read), Dq should be driven
            // But burst terminate should clear data output enable
            // Wait until the read data would normally appear
            wait_cycles(1); // Now at cycle 2 from read

            // Check that Dq is not driven (high-Z) because burst terminate
            // should have cleared the data output enable
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_2: Dq should be high-Z after burst terminate, got %h", Dq);
            end

            // Verify that no further data appears
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_2: Dq should remain high-Z, got %h", Dq);
            end

            $display("PASS: burst_terminate_cas_latency_2");
        end
    endtask

    // =========================================================================
    // Test: burst_terminate_cas_latency_3
    // =========================================================================
    task automatic test_burst_terminate_cas_latency_3();
        reg [DATA_BITS-1:0] read_val;
        begin
            $display("Running test_burst_terminate_cas_latency_3...");

            // Re-initialize with CAS=3, BL=1
            Clk   = 0;
            Cke   = 1;
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            Addr  = 0;
            Ba    = 0;
            Dqm   = 0;
            Dq_oe = 0;
            Dq_drv = 0;
            wait_cycles(200);

            // Precharge all banks
            issue_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
            wait_cycles(2);

            // Two auto-refresh cycles
            issue_cmd(CMD_AUTO_REFRESH, 12'b0, 2'b00, 2'b00);
            wait_cycles(8);
            issue_cmd(CMD_AUTO_REFRESH, 12'b0, 2'b00, 2'b00);
            wait_cycles(8);

            // Load mode register: CAS=3, BL=1
            issue_cmd(CMD_LOAD_MODE, MODE_REG_CAS3_BL1, 2'b00, 2'b00);
            wait_cycles(2);

            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);

            // Write known data
            write_data(2'b00, 9'h000, TEST_DATA_WRITE, 2'b00);

            // Precharge and re-activate
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h000);

            // Issue read command (CAS=3)
            issue_cmd(CMD_READ, {2'b00, 9'h000}, 2'b00, 2'b00);
            // Wait 1 cycle, then issue burst terminate
            @(posedge Clk);
            issue_cmd(CMD_BURST_TERM, 12'b0, 2'b00, 2'b00);

            // Wait until cycle 3 from read (CAS latency)
            wait_cycles(2); // Now at cycle 3 from read

            // Check that Dq is not driven
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_3: Dq should be high-Z after burst terminate, got %h", Dq);
            end

            // Verify no further data
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] burst_terminate_cas_latency_3: Dq should remain high-Z, got %h", Dq);
            end

            $display("PASS: burst_terminate_cas_latency_3");
        end
    endtask

    // =========================================================================
    // Test: terminate_active_read
    // =========================================================================
    task automatic test_terminate_active_read();
        reg [DATA_BITS-1:0] read_val;
        begin
            $display("Running test_terminate_active_read...");

            // Re-initialize with CAS=2, BL=1
            Clk   = 0;
            Cke   = 1;
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            Addr  = 0;
            Ba    = 0;
            Dqm   = 0;
            Dq_oe = 0;
            Dq_drv = 0;
            wait_cycles(200);

            issue_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
            wait_cycles(2);
            issue_cmd(CMD_AUTO_REFRESH, 12'b0, 2'b00, 2'b00);
            wait_cycles(8);
            issue_cmd(CMD_AUTO_REFRESH, 12'b0, 2'b00, 2'b00);
            wait_cycles(8);
            issue_cmd(CMD_LOAD_MODE, MODE_REG_CAS2_BL1, 2'b00, 2'b00);
            wait_cycles(2);

            // Activate bank 0
            activate_bank(2'b00, 12'h000);

            // Write data
            write_data(2'b00, 9'h000, TEST_DATA_WRITE, 2'b00);

            // Precharge and re-activate
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h000);

            // Issue read command
            issue_cmd(CMD_READ, {2'b00, 9'h000}, 2'b00, 2'b00);
            // Wait 1 cycle, then issue burst terminate
            @(posedge Clk);
            issue_cmd(CMD_BURST_TERM, 12'b0, 2'b00, 2'b00);

            // After CAS latency, Dq should be high-Z
            wait_cycles(1); // Cycle 2 from read
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_read: Dq should be high-Z after burst terminate during read, got %h", Dq);
            end

            // Verify bank remains active (can issue another read)
            issue_cmd(CMD_READ, {2'b00, 9'h001}, 2'b00, 2'b00);
            wait_cycles(2);
            read_val = Dq;
            // Data should be whatever was in memory at col 1 (uninitialized, but Dq should be driven)
            if (Dq === {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_read: Bank should still be active after burst terminate, but Dq is high-Z on subsequent read");
            end

            $display("PASS: terminate_active_read");
        end
    endtask

    // =========================================================================
    // Test: terminate_active_write
    // =========================================================================
    task automatic test_terminate_active_write();
        reg [DATA_BITS-1:0] read_val;
        begin
            $display("Running test_terminate_active_write...");

            // Re-initialize with CAS=2, BL=1
            Clk   = 0;
            Cke   = 1;
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            Addr  = 0;
            Ba    = 0;
            Dqm   = 0;
            Dq_oe = 0;
            Dq_drv = 0;
            wait_cycles(200);

            issue_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
            wait_cycles(2);
            issue_cmd(CMD_AUTO_REFRESH, 12'b0, 2'b00, 2'b00);
            wait_cycles(8);
            issue_cmd(CMD_AUTO_REFRESH, 12'b0, 2'b00, 2'b00);
            wait_cycles(8);
            issue_cmd(CMD_LOAD_MODE, MODE_REG_CAS2_BL1, 2'b00, 2'b00);
            wait_cycles(2);

            // Activate bank 0
            activate_bank(2'b00, 12'h000);

            // Issue write command
            issue_cmd(CMD_WRITE, {2'b00, 9'h000}, 2'b00, 2'b00);
            @(posedge Clk);
            Dq_oe  = 1;
            Dq_drv = TEST_DATA_WRITE;
            @(posedge Clk);
            Dq_oe  = 0;
            Dq_drv = 0;

            // Issue burst terminate during write recovery
            issue_cmd(CMD_BURST_TERM, 12'b0, 2'b00, 2'b00);

            // Wait for write recovery
            wait_cycles(2);

            // Verify bank is still active by reading
            issue_cmd(CMD_READ, {2'b00, 9'h000}, 2'b00, 2'b00);
            wait_cycles(2);
            read_val = Dq;
            if (read_val !== TEST_DATA_WRITE) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_write: Data read back (%h) does not match written data (%h)", read_val, TEST_DATA_WRITE);
            end

            // Verify Dq is not stuck
            @(posedge Clk);
            if (Dq !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_TERMINATE] terminate_active_write: Dq should be high-Z after read completes, got %h", Dq);
            end

            $display("PASS: terminate_active_write");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("Starting REQ_BURST_TERMINATE tests...");

        test_burst_terminate_cas_latency_2();
        test_burst_terminate_cas_latency_3();
        test_terminate_active_read();
        test_terminate_active_write();

        $display("PASS: [REQ_BURST_TERMINATE]");
        $finish;
    end

endmodule
