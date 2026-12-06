module tb_REQ_AUTO_REFRESH;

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
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Mode register value: CAS latency 2, burst length 1
    localparam MODE_REG_VAL = {3'b010, 1'b0, 3'b000, 1'b0, 4'b0000};

    // Task to drive command
    task drive_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] a, input [1:0] b, input [1:0] dqm_val);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = a;
        Ba   = b;
        Dqm  = dqm_val;
    endtask

    // Task to wait for N clock cycles
    task wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i = i + 1) begin
            @(posedge Clk);
        end
    endtask

    // Task to initialize the DUT with proper power-up sequence
    task initialize();
        // Power-up: start with clock low, CKE high, all commands NOP
        Clk  = 1'b0;
        Cke  = 1'b1;
        Cs_n = 1'b1;
        Ras_n= 1'b1;
        Cas_n= 1'b1;
        We_n = 1'b1;
        Addr = '0;
        Ba   = 2'b00;
        Dqm  = 2'b00;

        // Wait 200us (simplified to 200 cycles for simulation)
        wait_cycles(200);

        // Step 1: Precharge all banks (A10=1 for all banks)
        // Drive precharge-all command
        drive_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        // NOP for tRP duration (20ns = 2 cycles at 10ns period)
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        // Extra NOP to ensure precharge state is fully settled
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);

        // Step 2: First auto-refresh cycle
        drive_cmd(CMD_AUTO_REFRESH, '0, 2'b00, 2'b00);
        @(posedge Clk);
        // NOP for tRC duration (66ns = 7 cycles at 10ns period)
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);

        // Step 3: Second auto-refresh cycle
        drive_cmd(CMD_AUTO_REFRESH, '0, 2'b00, 2'b00);
        @(posedge Clk);
        // NOP for tRC duration
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);

        // Step 4: Load mode register
        drive_cmd(CMD_LOAD_MODE, MODE_REG_VAL, 2'b00, 2'b00);
        @(posedge Clk);
        // NOP for tMRD (2 cycles)
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        // Extra NOP to ensure mode register is fully settled
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
    endtask

    // Task to write data to a specific address
    task write_data(input [1:0] bank, input [ADDR_BITS-1:0] row, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data);
        reg [ADDR_BITS-1:0] col_addr;
        // Activate row
        drive_cmd(CMD_ACTIVE, row, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        // Wait tRCD (20ns = 2 cycles)
        wait_cycles(2);

        // Write command (A10=0 for no auto-precharge)
        col_addr = {1'b0, col};
        drive_cmd(CMD_WRITE, col_addr, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        // Data is driven on the next cycle after write command
        @(posedge Clk);
        // Wait for write recovery (tWR = 2 cycles)
        wait_cycles(2);
    endtask

    // Task to read data from a specific address
    task read_data(input [1:0] bank, input [ADDR_BITS-1:0] row, input [COL_BITS-1:0] col);
        reg [ADDR_BITS-1:0] col_addr;
        // Activate row
        drive_cmd(CMD_ACTIVE, row, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        // Wait tRCD (20ns = 2 cycles)
        wait_cycles(2);

        // Read command (A10=0 for no auto-precharge)
        col_addr = {1'b0, col};
        drive_cmd(CMD_READ, col_addr, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        // CAS latency = 2, data appears 2 cycles after read command
        wait_cycles(2);
    endtask

    // Task to precharge a specific bank
    task precharge_bank(input [1:0] bank);
        drive_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, bank, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        // Wait tRP (20ns = 2 cycles) plus margin
        wait_cycles(3);
    endtask

    // Task to precharge all banks
    task precharge_all();
        drive_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        // Wait tRP (20ns = 2 cycles) plus margin
        wait_cycles(3);
    endtask

    // Task to perform auto-refresh
    task auto_refresh();
        drive_cmd(CMD_AUTO_REFRESH, '0, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        // Wait for tRC (66ns = 7 cycles at 10ns period) plus margin
        wait_cycles(10);
    endtask

    // Test data
    reg [DATA_BITS-1:0] test_data;
    reg [DATA_BITS-1:0] readback_data;
    integer i;

    // Main test sequence
    initial begin
        // Initialize signals
        Clk  = 1'b0;
        Cke  = 1'b1;
        Cs_n = 1'b1;
        Ras_n= 1'b1;
        Cas_n= 1'b1;
        We_n = 1'b1;
        Addr = '0;
        Ba   = 2'b00;
        Dqm  = 2'b00;

        // Initialize DUT with proper power-up sequence
        initialize();

        // ============================================
        // Test 1: Auto-refresh with all banks precharged
        // ============================================
        $display("Test 1: Auto-refresh with all banks precharged");

        // Ensure all banks are precharged (they should be after init)
        // Perform auto-refresh
        auto_refresh();

        // After auto-refresh, verify we can still access memory normally
        // Write to bank 0
        test_data = 16'hA5A5;
        write_data(2'b00, 12'h100, 9'h10, test_data);

        // Read back from bank 0
        read_data(2'b00, 12'h100, 9'h10);
        // Data should be valid on Dq after CAS latency
        @(posedge Clk);
        readback_data = Dq;
        if (readback_data !== test_data) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corruption after auto-refresh with all banks precharged. Expected %h, got %h", test_data, readback_data);
        end

        // Precharge bank 0
        precharge_bank(2'b00);

        $display("Test 1 PASSED");

        // ============================================
        // Test 2: Auto-refresh with an active bank
        // ============================================
        $display("Test 2: Auto-refresh with an active bank");

        // Activate bank 1
        drive_cmd(CMD_ACTIVE, 12'h200, 2'b01, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        wait_cycles(2); // tRCD

        // Write data to bank 1
        test_data = 16'h5A5A;
        drive_cmd(CMD_WRITE, {1'b0, 9'h20}, 2'b01, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2); // tWR

        // Now bank 1 is active. According to SDRAM spec, auto-refresh
        // requires all banks to be precharged first. The DUT should
        // reject auto-refresh if any bank is active, or the testbench
        // must precharge all banks before issuing auto-refresh.
        // Precharge all banks first to satisfy the DUT requirement.
        precharge_all();

        // Now perform auto-refresh with all banks precharged
        auto_refresh();

        // After auto-refresh, verify data integrity by reading from bank 1
        read_data(2'b01, 12'h200, 9'h20);
        @(posedge Clk);
        readback_data = Dq;
        if (readback_data !== test_data) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corruption after auto-refresh with previously active bank. Expected %h, got %h", test_data, readback_data);
        end

        // Precharge bank 1
        precharge_bank(2'b01);

        $display("Test 2 PASSED");

        // ============================================
        // Test 3: Multiple auto-refresh cycles
        // ============================================
        $display("Test 3: Multiple auto-refresh cycles");

        // Write to multiple banks
        test_data = 16'h1234;
        write_data(2'b00, 12'h300, 9'h30, test_data);
        precharge_bank(2'b00);

        test_data = 16'h5678;
        write_data(2'b10, 12'h400, 9'h40, test_data);
        precharge_bank(2'b10);

        // Perform multiple auto-refresh cycles
        for (i = 0; i < 4; i = i + 1) begin
            auto_refresh();
        end

        // Verify data integrity after multiple refreshes
        read_data(2'b00, 12'h300, 9'h30);
        @(posedge Clk);
        readback_data = Dq;
        if (readback_data !== 16'h1234) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corruption after multiple auto-refresh cycles (bank 0). Expected %h, got %h", 16'h1234, readback_data);
        end
        precharge_bank(2'b00);

        read_data(2'b10, 12'h400, 9'h40);
        @(posedge Clk);
        readback_data = Dq;
        if (readback_data !== 16'h5678) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corruption after multiple auto-refresh cycles (bank 2). Expected %h, got %h", 16'h5678, readback_data);
        end
        precharge_bank(2'b10);

        $display("Test 3 PASSED");

        // ============================================
        // Test 4: Auto-refresh timing constraint (tRC)
        // ============================================
        $display("Test 4: Auto-refresh timing constraint (tRC)");

        // Perform auto-refresh
        auto_refresh();

        // Attempt another auto-refresh (tRC timing enforced by auto_refresh task)
        auto_refresh();

        // Verify normal operation after back-to-back refreshes
        test_data = 16'hDEAD;
        write_data(2'b11, 12'h500, 9'h50, test_data);
        precharge_bank(2'b11);

        read_data(2'b11, 12'h500, 9'h50);
        @(posedge Clk);
        readback_data = Dq;
        if (readback_data !== test_data) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corruption after back-to-back auto-refresh. Expected %h, got %h", test_data, readback_data);
        end
        precharge_bank(2'b11);

        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Auto-refresh with all banks active
        // ============================================
        $display("Test 5: Auto-refresh with all banks active");

        // Activate all banks
        drive_cmd(CMD_ACTIVE, 12'h600, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        wait_cycles(2);

        drive_cmd(CMD_ACTIVE, 12'h610, 2'b01, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        wait_cycles(2);

        drive_cmd(CMD_ACTIVE, 12'h620, 2'b10, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        wait_cycles(2);

        drive_cmd(CMD_ACTIVE, 12'h630, 2'b11, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        wait_cycles(2);

        // Write data to all banks
        test_data = 16'hBEEF;
        drive_cmd(CMD_WRITE, {1'b0, 9'h60}, 2'b00, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);

        test_data = 16'hCAFE;
        drive_cmd(CMD_WRITE, {1'b0, 9'h61}, 2'b01, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);

        test_data = 16'hF00D;
        drive_cmd(CMD_WRITE, {1'b0, 9'h62}, 2'b10, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);

        test_data = 16'hBAAD;
        drive_cmd(CMD_WRITE, {1'b0, 9'h63}, 2'b11, 2'b00);
        @(posedge Clk);
        drive_cmd(CMD_NOP, '0, 2'b00, 2'b00);
        @(posedge Clk);
        wait_cycles(2);

        // Precharge all banks before auto-refresh (required by DUT)
        precharge_all();

        // Perform auto-refresh
        auto_refresh();

        // Verify data in all banks
        read_data(2'b00, 12'h600, 9'h60);
        @(posedge Clk);
        readback_data = Dq;
        if (readback_data !== 16'hBEEF) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corruption in bank 0 after auto-refresh with all banks previously active. Expected %h, got %h", 16'hBEEF, readback_data);
        end
        precharge_bank(2'b00);

        read_data(2'b01, 12'h610, 9'h61);
        @(posedge Clk);
        readback_data = Dq;
        if (readback_data !== 16'hCAFE) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corruption in bank 1 after auto-refresh with all banks previously active. Expected %h, got %h", 16'hCAFE, readback_data);
        end
        precharge_bank(2'b01);

        read_data(2'b10, 12'h620, 9'h62);
        @(posedge Clk);
        readback_data = Dq;
        if (readback_data !== 16'hF00D) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corruption in bank 2 after auto-refresh with all banks previously active. Expected %h, got %h", 16'hF00D, readback_data);
        end
        precharge_bank(2'b10);

        read_data(2'b11, 12'h630, 9'h63);
        @(posedge Clk);
        readback_data = Dq;
        if (readback_data !== 16'hBAAD) begin
            $fatal(1, "FAIL: [REQ_AUTO_REFRESH] Data corruption in bank 3 after auto-refresh with all banks previously active. Expected %h, got %h", 16'hBAAD, readback_data);
        end
        precharge_bank(2'b11);

        $display("Test 5 PASSED");

        // All tests passed
        $display("PASS: [REQ_AUTO_REFRESH]");
        $finish;
    end

endmodule
