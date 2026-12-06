`timescale 1ns / 1ps

module tb_REQ_AUTO_PRECHARGE_WRITE;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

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

    // Bidirectional Dq control
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_oe;
    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};

    // Clock generation
    always #5 Clk = ~Clk;  // 100 MHz clock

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

    // Command encoding
    localparam CMD_ACTIVE        = 4'b0011;
    localparam CMD_READ          = 4'b0101;
    localparam CMD_WRITE         = 4'b0100;
    localparam CMD_PRECHARGE     = 4'b0010;
    localparam CMD_AUTO_REFRESH  = 4'b0001;
    localparam CMD_LOAD_MODE_REG = 4'b0000;
    localparam CMD_NOP           = 4'b0111;

    // Mode register: CAS latency=2, burst length=4, sequential burst
    localparam [ADDR_BITS-1:0] MODE_REG_VAL = {3'b000, 1'b0, 2'b00, 3'b010, 1'b0, 3'b000};

    // Task to send a command
    task send_command;
        input [3:0] cmd;
        input [ADDR_BITS-1:0] addr;
        input [1:0] bank;
        input [1:0] dqm_val;
        begin
            @(negedge Clk);
            Cs_n  <= cmd[3];
            Ras_n <= cmd[2];
            Cas_n <= cmd[1];
            We_n  <= cmd[0];
            Addr  <= addr;
            Ba    <= bank;
            Dqm   <= dqm_val;
            Cke   <= 1'b1;
            Dq_oe <= 1'b0;
        end
    endtask

    // Task to send NOP
    task send_nop;
        begin
            @(negedge Clk);
            Cs_n  <= 1'b1;
            Ras_n <= 1'b1;
            Cas_n <= 1'b1;
            We_n  <= 1'b1;
            Cke   <= 1'b1;
            Dq_oe <= 1'b0;
        end
    endtask

    // Task to drive write data on DQ bus
    task write_data;
        input [DATA_BITS-1:0] data;
        input [1:0] dqm_val;
        begin
            @(negedge Clk);
            Dq_drive <= data;
            Dq_oe    <= 1'b1;
            Dqm      <= dqm_val;
        end
    endtask

    // Task to initialize the SDRAM
    task initialize_sdram;
        reg [ADDR_BITS-1:0] precharge_all_addr;
        begin
            // Power-up wait (200 ns)
            repeat(20) @(posedge Clk);

            // Precharge all banks (A10 = 1)
            precharge_all_addr = {ADDR_BITS{1'b0}};
            precharge_all_addr[10] = 1'b1;
            send_command(CMD_PRECHARGE, precharge_all_addr, 2'b00, 2'b00);
            repeat(2) send_nop(); // tRP

            // Two auto-refresh cycles
            send_command(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
            repeat(8) send_nop(); // tRC
            send_command(CMD_AUTO_REFRESH, {ADDR_BITS{1'b0}}, 2'b00, 2'b00);
            repeat(8) send_nop(); // tRC

            // Load mode register
            send_command(CMD_LOAD_MODE_REG, MODE_REG_VAL, 2'b00, 2'b00);
            repeat(2) send_nop(); // tMRD
        end
    endtask

    // Task to activate a bank
    task activate_bank;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row_addr;
        begin
            send_command(CMD_ACTIVE, row_addr, bank, 2'b00);
            repeat(2) send_nop(); // tRCD
        end
    endtask

    // Build full address from column address and auto-precharge flag
    // Column address occupies Addr[8:0] (9 bits). Addr[10] is auto-precharge.
    // Addr[11:9] are reserved/don't-care for column operations.
    function [ADDR_BITS-1:0] build_col_addr;
        input [COL_BITS-1:0] col;
        input auto_precharge;
        reg [ADDR_BITS-1:0] result;
        begin
            result = {ADDR_BITS{1'b0}};
            result[8:0] = col;
            result[10] = auto_precharge;
            build_col_addr = result;
        end
    endfunction

    // Task to write with auto-precharge (A10 = 1)
    task write_auto_precharge;
        input [1:0] bank;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] data;
        input [1:0] dqm_val;
        reg [ADDR_BITS-1:0] addr_with_ap;
        begin
            addr_with_ap = build_col_addr(col_addr, 1'b1);
            send_command(CMD_WRITE, addr_with_ap, bank, dqm_val);
            write_data(data, dqm_val);
        end
    endtask

    // Task to write without auto-precharge (A10 = 0)
    task write_no_auto_precharge;
        input [1:0] bank;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] data;
        input [1:0] dqm_val;
        reg [ADDR_BITS-1:0] addr_no_ap;
        begin
            addr_no_ap = build_col_addr(col_addr, 1'b0);
            send_command(CMD_WRITE, addr_no_ap, bank, dqm_val);
            write_data(data, dqm_val);
        end
    endtask

    // Task to precharge a specific bank
    task precharge_bank;
        input [1:0] bank;
        reg [ADDR_BITS-1:0] precharge_addr;
        begin
            precharge_addr = {ADDR_BITS{1'b0}};
            precharge_addr[10] = 1'b0; // Single bank precharge
            send_command(CMD_PRECHARGE, precharge_addr, bank, 2'b00);
            repeat(2) send_nop(); // tRP
        end
    endtask

    // Task to read data with explicit column address
    task read_data;
        input [1:0] bank;
        input [COL_BITS-1:0] col_addr;
        input [1:0] dqm_val;
        reg [ADDR_BITS-1:0] addr_no_ap;
        begin
            addr_no_ap = build_col_addr(col_addr, 1'b0);
            send_command(CMD_READ, addr_no_ap, bank, dqm_val);
            // Wait for CAS latency (2 cycles)
            repeat(2) send_nop();
        end
    endtask

    // Task to verify data on DQ bus
    task verify_read_data;
        input [DATA_BITS-1:0] expected;
        input [1:0] dqm_val;
        reg [DATA_BITS-1:0] actual;
        reg [7:0] expected_lower;
        reg [7:0] expected_upper;
        reg [7:0] actual_lower;
        reg [7:0] actual_upper;
        begin
            @(posedge Clk);
            actual = Dq;
            expected_lower = expected[7:0];
            expected_upper = expected[15:8];
            actual_lower = actual[7:0];
            actual_upper = actual[15:8];
            // Check unmasked lower byte
            if (dqm_val[0] == 1'b0) begin
                if (actual_lower !== expected_lower) begin
                    $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Read data mismatch on lower byte. Expected: %h, Actual: %h",
                           expected_lower, actual_lower);
                end
            end
            // Check unmasked upper byte
            if (dqm_val[1] == 1'b0) begin
                if (actual_upper !== expected_upper) begin
                    $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Read data mismatch on upper byte. Expected: %h, Actual: %h",
                           expected_upper, actual_upper);
                end
            end
        end
    endtask

    // Task to verify bank is precharged by activating it
    task verify_bank_precharged;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row_addr;
        begin
            activate_bank(bank, row_addr);
            $display("Bank %0d successfully activated after auto-precharge", bank);
        end
    endtask

    // Task to perform a complete write burst with auto-precharge
    task write_burst_auto_precharge;
        input [1:0] bank;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] base_data;
        input [1:0] dqm_val;
        integer i;
        reg [DATA_BITS-1:0] current_data;
        begin
            // Issue write command with auto-precharge
            write_auto_precharge(bank, col_addr, base_data, dqm_val);
            // Provide remaining burst data (burst length = 4, so 3 more writes)
            for (i = 1; i < 4; i = i + 1) begin
                current_data = base_data + i;
                write_data(current_data, dqm_val);
            end
        end
    endtask

    // Task to perform a complete read burst and verify data
    task read_burst_verify;
        input [1:0] bank;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] base_data;
        input [1:0] dqm_val;
        integer i;
        reg [DATA_BITS-1:0] expected_data;
        begin
            // Issue read command
            read_data(bank, col_addr, dqm_val);
            // Verify burst data (burst length = 4)
            for (i = 0; i < 4; i = i + 1) begin
                expected_data = base_data + i;
                verify_read_data(expected_data, dqm_val);
            end
        end
    endtask

    // Task to test write auto-precharge for a specific bank
    task test_write_auto_precharge_bank;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row_addr;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] write_data_val;
        begin
            $display("Testing write auto-precharge for Bank %0d", bank);

            // Activate the bank
            activate_bank(bank, row_addr);

            // Issue write burst with auto-precharge
            write_burst_auto_precharge(bank, col_addr, write_data_val, 2'b00);

            // Wait for write recovery and precharge (tWR + tRP)
            repeat(10) send_nop();

            // Verify bank is precharged by activating it again
            verify_bank_precharged(bank, row_addr);

            // Read back data to verify it was written correctly
            read_burst_verify(bank, col_addr, write_data_val, 2'b00);

            // Precharge the bank for next test
            precharge_bank(bank);
            repeat(2) send_nop();
        end
    endtask

    // Task to test write auto-precharge pending state
    task test_write_auto_precharge_pending;
        input [1:0] bank;
        input [ADDR_BITS-1:0] row_addr;
        input [COL_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] write_data_val;
        begin
            $display("Testing write auto-precharge pending for Bank %0d", bank);

            // Activate the bank
            activate_bank(bank, row_addr);

            // Issue write burst with auto-precharge
            write_burst_auto_precharge(bank, col_addr, write_data_val, 2'b00);

            // Wait for precharge to complete
            repeat(10) send_nop();

            // Now bank should be precharged
            verify_bank_precharged(bank, row_addr);

            // Precharge for next test
            precharge_bank(bank);
            repeat(2) send_nop();
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Cke = 1;
        Dq_oe = 0;
        Dq_drive = 0;
        Addr = 0;
        Ba = 0;
        Dqm = 0;

        // Wait for reset
        repeat(5) @(posedge Clk);

        // Initialize SDRAM
        initialize_sdram();

        $display("Starting write auto-precharge tests...");

        // Test write auto-precharge request for Bank 0
        test_write_auto_precharge_bank(2'b00, 12'h100, 9'h010, 16'hAAAA);

        // Test write auto-precharge pending for Bank 0
        test_write_auto_precharge_pending(2'b00, 12'h200, 9'h020, 16'hBBBB);

        // Test write auto-precharge request for Bank 1
        test_write_auto_precharge_bank(2'b01, 12'h300, 9'h030, 16'hCCCC);

        // Test write auto-precharge pending for Bank 1
        test_write_auto_precharge_pending(2'b01, 12'h400, 9'h040, 16'hDDDD);

        // Test write auto-precharge request for Bank 2
        test_write_auto_precharge_bank(2'b10, 12'h500, 9'h050, 16'hEEEE);

        // Test write auto-precharge pending for Bank 2
        test_write_auto_precharge_pending(2'b10, 12'h600, 9'h060, 16'hFFFF);

        // Test write auto-precharge request for Bank 3
        test_write_auto_precharge_bank(2'b11, 12'h700, 9'h070, 16'h1111);

        // Test write auto-precharge pending for Bank 3
        test_write_auto_precharge_pending(2'b11, 12'h800, 9'h080, 16'h2222);

        // Additional corner case: Write with DQM masking during auto-precharge
        $display("Testing write auto-precharge with DQM masking...");
        activate_bank(2'b00, 12'h900);
        write_burst_auto_precharge(2'b00, 9'h090, 16'h3333, 2'b01); // Mask lower byte
        repeat(10) send_nop();
        // Verify bank precharged
        verify_bank_precharged(2'b00, 12'h900);
        // Read back and verify masked data (lower byte masked, upper byte should be 0x33)
        read_data(2'b00, 9'h090, 2'b00);
        // First word: upper byte = 0x33, lower byte masked (don't care)
        verify_read_data({8'h33, 8'h00}, 2'b01);
        // Remaining burst words: upper byte = 0x34, 0x35, 0x36
        verify_read_data({8'h34, 8'h00}, 2'b01);
        verify_read_data({8'h35, 8'h00}, 2'b01);
        verify_read_data({8'h36, 8'h00}, 2'b01);
        precharge_bank(2'b00);
        repeat(2) send_nop();

        // Corner case: Interleaved bank operations with auto-precharge
        $display("Testing interleaved bank auto-precharge...");
        // Activate Bank 0 and Bank 1
        activate_bank(2'b00, 12'hA00);
        activate_bank(2'b01, 12'hA10);
        // Write to Bank 0 with auto-precharge
        write_burst_auto_precharge(2'b00, 9'h0A0, 16'h7777, 2'b00);
        // While Bank 0 is precharging, write to Bank 1 with auto-precharge
        repeat(2) send_nop();
        write_burst_auto_precharge(2'b01, 9'h0B0, 16'hBBBB, 2'b00);
        // Wait for both to complete
        repeat(10) send_nop();
        // Verify both banks precharged
        verify_bank_precharged(2'b00, 12'hA00);
        verify_bank_precharged(2'b01, 12'hA10);
        precharge_bank(2'b00);
        precharge_bank(2'b01);
        repeat(2) send_nop();

        // All tests passed
        $display("PASS: [REQ_AUTO_PRECHARGE_WRITE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_WRITE] Simulation timeout - tests did not complete");
    end

endmodule
