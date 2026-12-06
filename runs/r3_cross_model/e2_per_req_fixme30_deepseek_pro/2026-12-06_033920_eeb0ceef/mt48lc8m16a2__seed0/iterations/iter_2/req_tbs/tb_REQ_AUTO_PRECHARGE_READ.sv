// Testbench for REQ_AUTO_PRECHARGE_READ
// Verifies auto-precharge behavior after read bursts for all four banks

`timescale 1ns / 1ns

module tb_REQ_AUTO_PRECHARGE_READ;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // Timing parameters (in ns)
    localparam tRCD = 20.0;
    localparam tRP  = 20.0;
    localparam tRAS = 44.0;
    localparam tMRD = 2.0;
    localparam tWRa = 7.5;
    localparam tWRp = 15.0;
    localparam tRRD = 15.0;
    localparam tRC  = 66.0;

    // Clock period
    localparam CLK_PERIOD = 10.0;

    // DUT signals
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
    reg  [DATA_BITS-1:0] Dq_drive;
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

    // Clock generation
    initial begin
        Clk = 1'b0;
        forever #(CLK_PERIOD/2.0) Clk = ~Clk;
    end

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
    // CAS Latency = 2, Burst Length = 4 (sequential, wrap)
    localparam [ADDR_BITS-1:0] MODE_REG_VAL = {3'b000, 1'b0, 2'b00, 3'b010, 3'b000};
    // A[6:4] = 010 -> CAS Latency 2
    // A[2:0] = 010 -> Burst Length 4

    localparam CAS_LATENCY = 2;
    localparam BURST_LENGTH = 4;

    // Test data base
    localparam [DATA_BITS-1:0] TEST_DATA_BASE = 16'hA500;

    // Shared arrays for passing burst data between tasks
    reg [DATA_BITS-1:0] shared_write_data [0:BURST_LENGTH-1];
    reg [DATA_BITS-1:0] shared_read_data  [0:BURST_LENGTH-1];
    reg [DATA_BITS-1:0] shared_expected_data [0:BURST_LENGTH-1];

    // Task: Send command
    task send_command(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input [1:0] dqm_val);
        begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr;
            Ba   = bank;
            Dqm  = dqm_val;
            Dq_oe = 1'b0;
        end
    endtask

    // Task: Send NOP
    task send_nop;
        begin
            @(negedge Clk);
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Addr = {ADDR_BITS{1'b0}};
            Ba   = 2'b00;
            Dqm  = 2'b00;
            Dq_oe = 1'b0;
        end
    endtask

    // Task: Send DESELECT (chip select high)
    task send_deselect;
        begin
            @(negedge Clk);
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n  = 1'b1;
            Addr = {ADDR_BITS{1'b0}};
            Ba   = 2'b00;
            Dqm  = 2'b00;
            Dq_oe = 1'b0;
        end
    endtask

    // Task: Initialize SDRAM
    task initialize_sdram;
        integer i;
        begin
            // Initial state
            Cs_n = 1'b1;
            Ras_n = 1'b1;
            Cas_n = 1'b1;
            We_n  = 1'b1;
            Cke   = 1'b1;
            Addr  = {ADDR_BITS{1'b0}};
            Ba    = 2'b00;
            Dqm   = 2'b00;
            Dq_oe = 1'b0;
            Dq_drive = {DATA_BITS{1'b0}};

            // Wait for power-up and internal reset (200us minimum for real SDRAM)
            // Use 200 clock cycles as a safe initialization period
            repeat(200) @(posedge Clk);

            // Issue NOP commands to ensure stable state
            repeat(10) send_nop;

            // Precharge all banks (A10=1 for all banks)
            send_command(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00, 2'b00);
            // Wait tRP (20ns = 2 cycles) plus margin
            repeat(4) send_nop;

            // Two auto-refresh cycles with proper spacing
            repeat(2) begin
                send_command(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
                // Wait tRC (66ns = 7 cycles) between refreshes
                repeat(8) send_nop;
            end

            // Load mode register
            send_command(CMD_LOAD_MODE, MODE_REG_VAL, 2'b00, 2'b00);
            // Wait tMRD (2 cycles)
            repeat(3) send_nop;
        end
    endtask

    // Task: Activate a bank
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        begin
            send_command(CMD_ACTIVE, row_addr, bank, 2'b00);
            // Wait tRCD (20ns = 2 cycles)
            repeat(2) send_nop;
        end
    endtask

    // Task: Precharge a specific bank
    task precharge_bank(input [1:0] bank);
        begin
            // Precharge specific bank (A10=0 for single bank)
            send_command(CMD_PRECHARGE, {1'b0, {ADDR_BITS-1{1'b0}}}, bank, 2'b00);
            // Wait tRP (20ns = 2 cycles)
            repeat(2) send_nop;
        end
    endtask

    // Task: Write data to a bank with auto-precharge
    // Uses shared_write_data array
    task write_auto_precharge(input [1:0] bank, input [ADDR_BITS-1:0] col_addr);
        integer i;
        reg [ADDR_BITS-1:0] col_addr_ap;
        begin
            // Column address with A10=1 for auto-precharge
            col_addr_ap = col_addr;
            col_addr_ap[10] = 1'b1;

            // Issue write command with auto-precharge
            send_command(CMD_WRITE, col_addr_ap, bank, 2'b00);

            // Wait CAS latency - 1 cycles before driving data
            repeat(CAS_LATENCY - 1) send_nop;

            // Drive data for burst length
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                @(negedge Clk);
                Dq_oe = 1'b1;
                Dq_drive = shared_write_data[i];
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Addr = {ADDR_BITS{1'b0}};
                Ba   = bank;
                Dqm  = 2'b00;
            end

            // Release data bus
            @(negedge Clk);
            Dq_oe = 1'b0;
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Addr = {ADDR_BITS{1'b0}};
            Ba   = bank;
            Dqm  = 2'b00;

            // Wait for write recovery (tWRp = 15ns -> 2 cycles minimum)
            // Use 3 cycles for safety margin
            repeat(3) send_nop;

            // Wait for auto-precharge to complete (tRP = 20ns -> 2 cycles)
            // The DUT handles auto-precharge internally, but we must wait
            // for it to complete before accessing the bank again
            repeat(3) send_nop;
        end
    endtask

    // Task: Write data to a bank without auto-precharge
    // Uses shared_write_data array
    task write_without_ap(input [1:0] bank, input [ADDR_BITS-1:0] col_addr);
        integer i;
        begin
            // Issue write command without auto-precharge (A10=0)
            send_command(CMD_WRITE, col_addr, bank, 2'b00);

            // Wait CAS latency - 1 cycles before driving data
            repeat(CAS_LATENCY - 1) send_nop;

            // Drive data for burst length
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                @(negedge Clk);
                Dq_oe = 1'b1;
                Dq_drive = shared_write_data[i];
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Addr = {ADDR_BITS{1'b0}};
                Ba   = bank;
                Dqm  = 2'b00;
            end

            // Release data bus
            @(negedge Clk);
            Dq_oe = 1'b0;
            {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
            Addr = {ADDR_BITS{1'b0}};
            Ba   = bank;
            Dqm  = 2'b00;

            // Wait for write recovery (tWRp = 15ns -> 2 cycles minimum)
            // Use 3 cycles for safety margin
            repeat(3) send_nop;
        end
    endtask

    // Task: Read data from a bank with auto-precharge and check data
    // Uses shared_expected_data and shared_read_data arrays
    task read_auto_precharge_check(input [1:0] bank, input [ADDR_BITS-1:0] col_addr);
        integer i;
        reg [ADDR_BITS-1:0] col_addr_ap;
        begin
            // Column address with A10=1 for auto-precharge
            col_addr_ap = col_addr;
            col_addr_ap[10] = 1'b1;

            // Issue read command with auto-precharge
            send_command(CMD_READ, col_addr_ap, bank, 2'b00);

            // Wait CAS latency cycles before data appears
            repeat(CAS_LATENCY) send_nop;

            // Capture data for burst length
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                @(negedge Clk);
                shared_read_data[i] = Dq;
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Addr = {ADDR_BITS{1'b0}};
                Ba   = bank;
                Dqm  = 2'b00;
                Dq_oe = 1'b0;
            end

            // Check data
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                if (shared_read_data[i] !== shared_expected_data[i]) begin
                    $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d: Data mismatch at burst index %0d. Expected 0x%04h, got 0x%04h",
                           bank, i, shared_expected_data[i], shared_read_data[i]);
                end
            end

            // Wait for auto-precharge to complete (tRP = 20ns -> 2 cycles)
            // The DUT handles auto-precharge internally, but we must wait
            // for it to complete before accessing the bank again
            repeat(3) send_nop;
        end
    endtask

    // Task: Read data from a bank without auto-precharge and check data
    // Uses shared_expected_data array
    task read_without_ap_check(input [1:0] bank, input [ADDR_BITS-1:0] col_addr);
        integer i;
        begin
            // Issue read command without auto-precharge (A10=0)
            send_command(CMD_READ, col_addr, bank, 2'b00);

            // Wait CAS latency cycles before data appears
            repeat(CAS_LATENCY) send_nop;

            // Capture and check data for burst length
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                @(negedge Clk);
                if (Dq !== shared_expected_data[i]) begin
                    $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Bank %0d: Verification read mismatch at index %0d. Expected 0x%04h, got 0x%04h",
                           bank, i, shared_expected_data[i], Dq);
                end
                {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
                Addr = {ADDR_BITS{1'b0}};
                Ba   = bank;
                Dqm  = 2'b00;
                Dq_oe = 1'b0;
            end

            // Wait before next operation
            repeat(2) send_nop;
        end
    endtask

    // Task: Verify bank is precharged by attempting to activate it
    // If the bank is already precharged, activation should succeed.
    // We verify by writing and reading back data after activation.
    task verify_bank_precharged(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        reg [ADDR_BITS-1:0] col_addr;
        integer i;
        begin
            // Generate unique data for this verification
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                shared_write_data[i] = TEST_DATA_BASE + (bank * 16) + i;
                shared_expected_data[i] = shared_write_data[i];
            end

            col_addr = {ADDR_BITS{1'b0}};

            // Activate the bank - this should succeed if bank is precharged
            activate_bank(bank, row_addr);

            // Write data without auto-precharge
            write_without_ap(bank, col_addr);

            // Precharge the bank manually
            precharge_bank(bank);

            // Activate again
            activate_bank(bank, row_addr);

            // Read back data without auto-precharge
            read_without_ap_check(bank, col_addr);

            // Precharge the bank
            precharge_bank(bank);
        end
    endtask

    // Task: Test auto-precharge read for a specific bank
    task test_auto_precharge_read_bank(input [1:0] bank);
        reg [ADDR_BITS-1:0] row_addr;
        reg [ADDR_BITS-1:0] col_addr;
        integer i;
        begin
            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Testing auto-precharge read for Bank %0d", bank);

            // Use bank-specific row address
            row_addr = {ADDR_BITS{1'b0}};
            row_addr[1:0] = bank;
            col_addr = {ADDR_BITS{1'b0}};

            // Generate test data into shared array
            for (i = 0; i < BURST_LENGTH; i = i + 1) begin
                shared_write_data[i] = TEST_DATA_BASE + (bank * 16) + i;
                shared_expected_data[i] = shared_write_data[i];
            end

            // Activate bank
            activate_bank(bank, row_addr);

            // Write data with auto-precharge
            write_auto_precharge(bank, col_addr);

            // Verify bank is precharged after write with auto-precharge
            verify_bank_precharged(bank, row_addr);

            // Now test read with auto-precharge
            // Activate bank
            activate_bank(bank, row_addr);

            // Write data without auto-precharge (so bank stays active)
            write_without_ap(bank, col_addr);

            // Now issue read with auto-precharge
            read_auto_precharge_check(bank, col_addr);

            // Verify bank is precharged after auto-precharge read
            verify_bank_precharged(bank, row_addr);

            $display("INFO: [REQ_AUTO_PRECHARGE_READ] Bank %0d auto-precharge read test passed", bank);
        end
    endtask

    // Main test sequence
    initial begin
        $display("INFO: [REQ_AUTO_PRECHARGE_READ] Starting testbench");

        // Initialize SDRAM
        initialize_sdram;

        // Test auto-precharge read for all four banks
        test_auto_precharge_read_bank(2'b00); // Bank 0
        test_auto_precharge_read_bank(2'b01); // Bank 1
        test_auto_precharge_read_bank(2'b10); // Bank 2
        test_auto_precharge_read_bank(2'b11); // Bank 3

        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_READ]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Simulation timeout");
    end

endmodule
