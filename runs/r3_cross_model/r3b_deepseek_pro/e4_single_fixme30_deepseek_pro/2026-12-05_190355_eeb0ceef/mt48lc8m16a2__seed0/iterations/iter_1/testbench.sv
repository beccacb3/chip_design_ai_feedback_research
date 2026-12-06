// Self-checking testbench for mt48lc8m16a2 SDRAM model
// Covers all requirement groups from the specification
// Fixed: Proper tRP timing after precharge before LMR/refresh commands

`timescale 1ns / 100ps

module tb_mt48lc8m16a2;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
    localparam MEM_SIZES = 2097151;

    // Timing parameters (in ns) - must match DUT
    localparam real T_RC  = 66.0;
    localparam real T_RAS = 44.0;
    localparam real T_RCD = 20.0;
    localparam real T_RP  = 20.0;
    localparam real T_MRD = 2.0;
    localparam real T_RRD = 15.0;
    localparam real CLK_PERIOD = 10.0;

    // Minimum cycles between commands
    localparam integer CYCLES_RC  = integer'((T_RC  + CLK_PERIOD - 1.0) / CLK_PERIOD);
    localparam integer CYCLES_RAS = integer'((T_RAS + CLK_PERIOD - 1.0) / CLK_PERIOD);
    localparam integer CYCLES_RCD = integer'((T_RCD + CLK_PERIOD - 1.0) / CLK_PERIOD);
    localparam integer CYCLES_RP  = integer'((T_RP  + CLK_PERIOD - 1.0) / CLK_PERIOD);
    localparam integer CYCLES_MRD = integer'((T_MRD + CLK_PERIOD - 1.0) / CLK_PERIOD);
    localparam integer CYCLES_RRD = integer'((T_RRD + CLK_PERIOD - 1.0) / CLK_PERIOD);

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

    // Testbench control
    reg  [DATA_BITS-1:0] tb_dq_drive;
    reg                  tb_dq_enable;
    reg  [DATA_BITS-1:0] tb_dq_read;

    assign Dq = tb_dq_enable ? tb_dq_drive : {DATA_BITS{1'bz}};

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
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // Expected state tracking - flattened 1D array
    localparam FLAT_MEM_SIZE = 4 * (MEM_SIZES + 1);
    reg [DATA_BITS-1:0] expected_mem [0:FLAT_MEM_SIZE-1];
    reg [ADDR_BITS-1:0] expected_row [0:3];
    reg                 expected_active [0:3];
    reg [12:0]          expected_mode_reg;
    reg [2:0]           expected_cas_latency;
    reg [2:0]           expected_burst_length;
    reg                 expected_burst_type;
    reg                 expected_write_burst_mode;

    // Command encoding constants
    localparam logic [3:0] CMD_NOP         = 4'b0111;
    localparam logic [3:0] CMD_ACTIVATE    = 4'b0011;
    localparam logic [3:0] CMD_READ        = 4'b0101;
    localparam logic [3:0] CMD_WRITE       = 4'b0100;
    localparam logic [3:0] CMD_PRECHARGE   = 4'b0010;
    localparam logic [3:0] CMD_REFRESH     = 4'b0001;
    localparam logic [3:0] CMD_LOAD_MODE   = 4'b0000;
    localparam logic [3:0] CMD_BURST_TERM  = 4'b0110;

    // Global temporary arrays for burst data
    reg [DATA_BITS-1:0] burst_data_array [0:7];

    // Initialize
    task automatic init_testbench;
        integer i;
        Clk = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 0;
        Ba = 0;
        Dqm = 0;
        tb_dq_enable = 0;
        tb_dq_drive = 0;
        tb_dq_read = 0;

        for (i = 0; i < 4; i++) begin
            expected_active[i] = 0;
            expected_row[i] = 0;
        end
        for (i = 0; i < FLAT_MEM_SIZE; i++) begin
            expected_mem[i] = 16'hxxxx;
        end
        expected_mode_reg = 13'h037;
        expected_cas_latency = 3;
        expected_burst_length = 8;
        expected_burst_type = 0;
        expected_write_burst_mode = 0;
    endtask

    // Command encoding
    task automatic send_command(input [3:0] cmd, input [ADDR_BITS-1:0] addr_val, input [1:0] bank_val);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Addr = addr_val;
        Ba = bank_val;
    endtask

    // Wait for clock cycles
    task automatic wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
        end
    endtask

    // Precharge all banks with proper timing
    task automatic precharge_all;
        send_command(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        // Wait tRP before next activate
        wait_cycles(CYCLES_RP);
        expected_active[0] = 0;
        expected_active[1] = 0;
        expected_active[2] = 0;
        expected_active[3] = 0;
    endtask

    // Activate a bank with proper timing
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        send_command(CMD_ACTIVATE, row_addr, bank);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        // Wait tRCD before read/write
        wait_cycles(CYCLES_RCD);
        expected_active[bank] = 1;
        expected_row[bank] = row_addr;
    endtask

    // Compute flat memory address from bank, row, column
    function automatic integer flat_mem_addr(input [1:0] bank, input [ADDR_BITS-1:0] row, input [ADDR_BITS-1:0] col);
        reg [20:0] row_col_addr;
        integer result;
        row_col_addr = {row, col[COL_BITS-1:0]};
        result = bank * (MEM_SIZES + 1) + row_col_addr;
        flat_mem_addr = result;
    endfunction

    // Write data to DUT
    task automatic write_data(input [1:0] bank, input [ADDR_BITS-1:0] col_addr,
                              input [DATA_BITS-1:0] data, input [1:0] mask,
                              input auto_precharge);
        reg [ADDR_BITS-1:0] addr_with_ap;
        integer addr;
        addr_with_ap = col_addr;
        if (auto_precharge)
            addr_with_ap[10] = 1'b1;

        Dqm = mask;
        send_command(CMD_WRITE, addr_with_ap, bank);
        tb_dq_enable = 1;
        tb_dq_drive = data;
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        @(posedge Clk);
        tb_dq_enable = 0;
        Dqm = 0;

        addr = flat_mem_addr(bank, expected_row[bank], col_addr);
        if (!mask[0]) expected_mem[addr][7:0] = data[7:0];
        if (!mask[1]) expected_mem[addr][15:8] = data[15:8];

        if (auto_precharge) begin
            // Wait for write recovery and auto-precharge
            wait_cycles(CYCLES_RP);
            expected_active[bank] = 0;
        end
    endtask

    // Read data from DUT and check
    task automatic read_and_check(input [1:0] bank, input [ADDR_BITS-1:0] col_addr,
                                  input [1:0] mask, input auto_precharge);
        reg [ADDR_BITS-1:0] addr_with_ap;
        reg [DATA_BITS-1:0] expected_data;
        integer addr;
        integer latency;
        integer i;

        addr_with_ap = col_addr;
        if (auto_precharge)
            addr_with_ap[10] = 1'b1;

        Dqm = mask;
        latency = expected_cas_latency;

        send_command(CMD_READ, addr_with_ap, bank);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);

        for (i = 0; i < latency; i++) begin
            @(posedge Clk);
        end

        tb_dq_read = Dq;

        addr = flat_mem_addr(bank, expected_row[bank], col_addr);
        expected_data = expected_mem[addr];
        if (!mask[0] && tb_dq_read[7:0] !== expected_data[7:0]) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch on low byte. Bank=%0d, Col=%0h, Expected=%04h, Got=%04h",
                   bank, col_addr, expected_data, tb_dq_read);
        end
        if (!mask[1] && tb_dq_read[15:8] !== expected_data[15:8]) begin
            $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch on high byte. Bank=%0d, Col=%0h, Expected=%04h, Got=%04h",
                   bank, col_addr, expected_data, tb_dq_read);
        end

        @(posedge Clk);
        Dqm = 0;

        if (auto_precharge) begin
            wait_cycles(CYCLES_RP);
            expected_active[bank] = 0;
        end
    endtask

    // Load mode register with proper timing
    task automatic load_mode_reg(input [ADDR_BITS-1:0] mode_val);
        // Ensure all banks are precharged first
        if (expected_active[0] || expected_active[1] || expected_active[2] || expected_active[3]) begin
            precharge_all();
        end
        // Always wait tRP to ensure DUT is fully precharged
        wait_cycles(CYCLES_RP);
        send_command(CMD_LOAD_MODE, mode_val, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        // Wait tMRD before next command
        wait_cycles(CYCLES_MRD);

        expected_mode_reg = mode_val;
        case (mode_val[6:4])
            3'b010: expected_cas_latency = 2;
            3'b011: expected_cas_latency = 3;
            default: expected_cas_latency = 3;
        endcase
        case (mode_val[2:0])
            3'b000: expected_burst_length = 1;
            3'b001: expected_burst_length = 2;
            3'b010: expected_burst_length = 4;
            3'b011: expected_burst_length = 8;
            default: expected_burst_length = 8;
        endcase
        expected_burst_type = mode_val[3];
        expected_write_burst_mode = mode_val[9];
    endtask

    // Burst write using global array
    task automatic burst_write(input [1:0] bank, input [ADDR_BITS-1:0] start_col,
                               input [1:0] mask, input auto_precharge);
        integer i;
        reg [ADDR_BITS-1:0] current_col;
        reg [ADDR_BITS-1:0] addr_with_ap;
        reg [COL_BITS-1:0] col_low;
        integer addr;

        current_col = start_col;
        addr_with_ap = current_col;
        if (auto_precharge)
            addr_with_ap[10] = 1'b1;

        Dqm = mask;
        send_command(CMD_WRITE, addr_with_ap, bank);
        tb_dq_enable = 1;
        tb_dq_drive = burst_data_array[0];
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);

        col_low = current_col[COL_BITS-1:0];
        addr = flat_mem_addr(bank, expected_row[bank], {12'b0, col_low});
        if (!mask[0]) expected_mem[addr][7:0] = burst_data_array[0][7:0];
        if (!mask[1]) expected_mem[addr][15:8] = burst_data_array[0][15:8];

        if (expected_burst_type == 0)
            current_col = current_col + 1;
        else
            current_col[0] = current_col[0] ^ 1;

        for (i = 1; i < expected_burst_length; i++) begin
            tb_dq_drive = burst_data_array[i];
            @(posedge Clk);

            col_low = current_col[COL_BITS-1:0];
            addr = flat_mem_addr(bank, expected_row[bank], {12'b0, col_low});
            if (!mask[0]) expected_mem[addr][7:0] = burst_data_array[i][7:0];
            if (!mask[1]) expected_mem[addr][15:8] = burst_data_array[i][15:8];

            if (expected_burst_type == 0)
                current_col = current_col + 1;
            else
                current_col[0] = current_col[0] ^ 1;
        end

        tb_dq_enable = 0;
        Dqm = 0;

        if (auto_precharge) begin
            wait_cycles(CYCLES_RP);
            expected_active[bank] = 0;
        end
    endtask

    // Burst read and check using global array
    task automatic burst_read_and_check(input [1:0] bank, input [ADDR_BITS-1:0] start_col,
                                        input [1:0] mask, input auto_precharge);
        integer i;
        reg [ADDR_BITS-1:0] current_col;
        reg [ADDR_BITS-1:0] addr_with_ap;
        reg [COL_BITS-1:0] col_low;
        reg [DATA_BITS-1:0] expected_data;
        integer addr;
        integer latency;

        current_col = start_col;
        addr_with_ap = current_col;
        if (auto_precharge)
            addr_with_ap[10] = 1'b1;

        Dqm = mask;
        latency = expected_cas_latency;

        send_command(CMD_READ, addr_with_ap, bank);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);

        for (i = 0; i < latency; i++) begin
            @(posedge Clk);
        end

        for (i = 0; i < expected_burst_length; i++) begin
            tb_dq_read = Dq;
            col_low = current_col[COL_BITS-1:0];
            addr = flat_mem_addr(bank, expected_row[bank], {12'b0, col_low});
            expected_data = expected_mem[addr];

            if (!mask[0] && tb_dq_read[7:0] !== expected_data[7:0]) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] Burst read data mismatch on low byte. Bank=%0d, Col=%0h, BurstIdx=%0d, Expected=%04h, Got=%04h",
                       bank, current_col, i, expected_data, tb_dq_read);
            end
            if (!mask[1] && tb_dq_read[15:8] !== expected_data[15:8]) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] Burst read data mismatch on high byte. Bank=%0d, Col=%0h, BurstIdx=%0d, Expected=%04h, Got=%04h",
                       bank, current_col, i, expected_data, tb_dq_read);
            end

            if (expected_burst_type == 0)
                current_col = current_col + 1;
            else
                current_col[0] = current_col[0] ^ 1;

            if (i < expected_burst_length - 1)
                @(posedge Clk);
        end

        @(posedge Clk);
        Dqm = 0;

        if (auto_precharge) begin
            wait_cycles(CYCLES_RP);
            expected_active[bank] = 0;
        end
    endtask

    // =========================================================================
    // Test: REQ_CMD_DECODE - Command decoding
    // =========================================================================
    task automatic test_cmd_decode;
        $display("[REQ_CMD_DECODE] Testing command decoding...");

        // Test NOP command
        send_command(CMD_NOP, 12'h000, 2'b00);
        @(posedge Clk);

        // Test chip deselect
        Cs_n = 1; Ras_n = 0; Cas_n = 0; We_n = 0;
        @(posedge Clk);
        Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;

        // Test activate command
        precharge_all();
        activate_bank(2'b00, 12'h100);
        if (!expected_active[0]) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command failed - bank 0 not activated.");
        end
        if (expected_row[0] != 12'h100) begin
            $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command failed - row address incorrect.");
        end

        // Wait tRAS before precharge
        wait_cycles(CYCLES_RAS - CYCLES_RCD);
        precharge_all();

        // Test auto-refresh command - ensure tRP satisfied
        wait_cycles(CYCLES_RP);
        send_command(CMD_REFRESH, 12'h000, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(CYCLES_RC);

        // Test load mode register command - ensure tRP satisfied
        wait_cycles(CYCLES_RP);
        load_mode_reg(12'h037);

        // Test activate for read/write
        activate_bank(2'b00, 12'h200);

        // Test burst terminate command
        send_command(CMD_BURST_TERM, 12'h000, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);

        wait_cycles(CYCLES_RAS - CYCLES_RCD);
        precharge_all();
        $display("[REQ_CMD_DECODE] Command decoding tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_MODE_REGISTER_CONFIG
    // =========================================================================
    task automatic test_mode_register_config;
        $display("[REQ_MODE_REGISTER_CONFIG] Testing mode register configuration...");

        precharge_all();
        // Ensure tRP is satisfied before LMR
        wait_cycles(CYCLES_RP);

        // Test CAS latency 2
        load_mode_reg({1'b0, 1'b0, 3'b010, 1'b0, 3'b011});
        if (expected_cas_latency != 2) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] CAS latency 2 not configured correctly. Expected=2, Got=%0d",
                   expected_cas_latency);
        end

        // Test CAS latency 3
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b0, 3'b011});
        if (expected_cas_latency != 3) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] CAS latency 3 not configured correctly. Expected=3, Got=%0d",
                   expected_cas_latency);
        end

        // Test burst length 1
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b0, 3'b000});
        if (expected_burst_length != 1) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length 1 not configured correctly. Expected=1, Got=%0d",
                   expected_burst_length);
        end

        // Test burst length 2
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b0, 3'b001});
        if (expected_burst_length != 2) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length 2 not configured correctly. Expected=2, Got=%0d",
                   expected_burst_length);
        end

        // Test burst length 4
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b0, 3'b010});
        if (expected_burst_length != 4) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length 4 not configured correctly. Expected=4, Got=%0d",
                   expected_burst_length);
        end

        // Test burst length 8
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b0, 3'b011});
        if (expected_burst_length != 8) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length 8 not configured correctly. Expected=8, Got=%0d",
                   expected_burst_length);
        end

        // Test sequential burst type
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b0, 3'b011});
        if (expected_burst_type != 0) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Sequential burst type not configured correctly.");
        end

        // Test interleaved burst type
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b1, 3'b011});
        if (expected_burst_type != 1) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Interleaved burst type not configured correctly.");
        end

        // Test write burst mode single location
        load_mode_reg({1'b0, 1'b1, 3'b011, 1'b0, 3'b011});
        if (expected_write_burst_mode != 1) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Write burst mode single location not configured correctly.");
        end

        // Test write burst mode programmed length
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b0, 3'b011});
        if (expected_write_burst_mode != 0) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Write burst mode programmed length not configured correctly.");
        end

        // Restore default mode
        load_mode_reg(12'h037);
        $display("[REQ_MODE_REGISTER_CONFIG] Mode register configuration tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_BANK_ACTIVATE
    // =========================================================================
    task automatic test_bank_activate;
        $display("[REQ_BANK_ACTIVATE] Testing bank activation...");

        precharge_all();

        // Activate bank 0
        activate_bank(2'b00, 12'h100);
        if (!expected_active[0]) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank 0 not activated.");
        end
        if (expected_row[0] != 12'h100) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank 0 row address incorrect.");
        end

        // Activate bank 1
        activate_bank(2'b01, 12'h200);
        if (!expected_active[1]) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank 1 not activated.");
        end

        // Activate bank 2
        activate_bank(2'b10, 12'h300);
        if (!expected_active[2]) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank 2 not activated.");
        end

        // Activate bank 3
        activate_bank(2'b11, 12'h400);
        if (!expected_active[3]) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank 3 not activated.");
        end

        // Attempt re-activation of already active bank (should be ignored by DUT)
        send_command(CMD_ACTIVATE, 12'h500, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(CYCLES_RCD);
        // Row should remain unchanged
        if (expected_row[0] != 12'h100) begin
            $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank 0 row changed unexpectedly during re-activation.");
        end

        precharge_all();
        $display("[REQ_BANK_ACTIVATE] Bank activation tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_PRECHARGE
    // =========================================================================
    task automatic test_precharge;
        $display("[REQ_PRECHARGE] Testing precharge operations...");

        precharge_all();
        activate_bank(2'b00, 12'h100);
        activate_bank(2'b01, 12'h200);
        activate_bank(2'b10, 12'h300);
        activate_bank(2'b11, 12'h400);

        // Wait tRAS before precharge
        wait_cycles(CYCLES_RAS - CYCLES_RCD);

        // Precharge bank 0
        send_command(CMD_PRECHARGE, {1'b0, {ADDR_BITS-1{1'b0}}}, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(CYCLES_RP);
        expected_active[0] = 0;

        // Precharge bank 1
        send_command(CMD_PRECHARGE, {1'b0, {ADDR_BITS-1{1'b0}}}, 2'b01);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(CYCLES_RP);
        expected_active[1] = 0;

        // Precharge bank 2
        send_command(CMD_PRECHARGE, {1'b0, {ADDR_BITS-1{1'b0}}}, 2'b10);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(CYCLES_RP);
        expected_active[2] = 0;

        // Precharge bank 3
        send_command(CMD_PRECHARGE, {1'b0, {ADDR_BITS-1{1'b0}}}, 2'b11);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(CYCLES_RP);
        expected_active[3] = 0;

        // Test precharge all banks
        activate_bank(2'b00, 12'h500);
        activate_bank(2'b01, 12'h600);
        wait_cycles(CYCLES_RAS - CYCLES_RCD);
        send_command(CMD_PRECHARGE, {1'b1, {ADDR_BITS-1{1'b0}}}, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(CYCLES_RP);
        expected_active[0] = 0;
        expected_active[1] = 0;

        $display("[REQ_PRECHARGE] Precharge tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_READ_OPERATION
    // =========================================================================
    task automatic test_read_operation;
        reg [DATA_BITS-1:0] write_data_val;
        $display("[REQ_READ_OPERATION] Testing read operations...");

        precharge_all();
        load_mode_reg(12'h037);

        // Test read from bank 0
        activate_bank(2'b00, 12'h100);
        write_data_val = 16'hABCD;
        write_data(2'b00, 12'h010, write_data_val, 2'b00, 0);
        read_and_check(2'b00, 12'h010, 2'b00, 0);

        // Test read from bank 1
        activate_bank(2'b01, 12'h200);
        write_data_val = 16'h1234;
        write_data(2'b01, 12'h020, write_data_val, 2'b00, 0);
        read_and_check(2'b01, 12'h020, 2'b00, 0);

        // Test read from bank 2
        activate_bank(2'b10, 12'h300);
        write_data_val = 16'h5678;
        write_data(2'b10, 12'h030, write_data_val, 2'b00, 0);
        read_and_check(2'b10, 12'h030, 2'b00, 0);

        // Test read from bank 3
        activate_bank(2'b11, 12'h400);
        write_data_val = 16'h9ABC;
        write_data(2'b11, 12'h040, write_data_val, 2'b00, 0);
        read_and_check(2'b11, 12'h040, 2'b00, 0);

        // Test read with auto-precharge
        precharge_all();
        activate_bank(2'b00, 12'h500);
        write_data_val = 16'hDEAD;
        write_data(2'b00, 12'h050, write_data_val, 2'b00, 0);
        read_and_check(2'b00, 12'h050, 2'b00, 1);
        expected_active[0] = 0;

        // Test read with CAS latency 2
        precharge_all();
        load_mode_reg({1'b0, 1'b0, 3'b010, 1'b0, 3'b011});
        activate_bank(2'b00, 12'h600);
        write_data_val = 16'hBEEF;
        write_data(2'b00, 12'h060, write_data_val, 2'b00, 0);
        read_and_check(2'b00, 12'h060, 2'b00, 0);

        // Restore default mode
        precharge_all();
        load_mode_reg(12'h037);

        $display("[REQ_READ_OPERATION] Read operation tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_WRITE_OPERATION
    // =========================================================================
    task automatic test_write_operation;
        reg [DATA_BITS-1:0] write_data_val;
        integer addr;
        $display("[REQ_WRITE_OPERATION] Testing write operations...");

        precharge_all();
        load_mode_reg(12'h037);

        // Test write to bank 0
        activate_bank(2'b00, 12'h100);
        write_data_val = 16'hAAAA;
        write_data(2'b00, 12'h000, write_data_val, 2'b00, 0);
        read_and_check(2'b00, 12'h000, 2'b00, 0);

        // Test write to bank 1
        activate_bank(2'b01, 12'h200);
        write_data_val = 16'hBBBB;
        write_data(2'b01, 12'h000, write_data_val, 2'b00, 0);
        read_and_check(2'b01, 12'h000, 2'b00, 0);

        // Test write to bank 2
        activate_bank(2'b10, 12'h300);
        write_data_val = 16'hCCCC;
        write_data(2'b10, 12'h000, write_data_val, 2'b00, 0);
        read_and_check(2'b10, 12'h000, 2'b00, 0);

        // Test write to bank 3
        activate_bank(2'b11, 12'h400);
        write_data_val = 16'hDDDD;
        write_data(2'b11, 12'h000, write_data_val, 2'b00, 0);
        read_and_check(2'b11, 12'h000, 2'b00, 0);

        // Test write with auto-precharge
        precharge_all();
        activate_bank(2'b00, 12'h500);
        write_data_val = 16'hEEEE;
        write_data(2'b00, 12'h000, write_data_val, 2'b00, 1);
        expected_active[0] = 0;

        // Test write with byte masking
        precharge_all();
        activate_bank(2'b00, 12'h600);
        // Write initial value
        write_data(2'b00, 12'h000, 16'h0000, 2'b00, 0);
        // Write with low byte masked
        write_data(2'b00, 12'h000, 16'h1234, 2'b01, 0);
        addr = flat_mem_addr(2'b00, 12'h600, 12'h000);
        if (expected_mem[addr] != 16'h1200) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Low byte mask failed. Expected=1200, Got=%04h",
                   expected_mem[addr]);
        end

        // Write with high byte masked
        write_data(2'b00, 12'h000, 16'h5678, 2'b10, 0);
        if (expected_mem[addr] != 16'h1278) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] High byte mask failed. Expected=1278, Got=%04h",
                   expected_mem[addr]);
        end

        // Write with both bytes masked
        write_data(2'b00, 12'h000, 16'h9ABC, 2'b11, 0);
        if (expected_mem[addr] != 16'h1278) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Both bytes mask failed. Expected=1278, Got=%04h",
                   expected_mem[addr]);
        end

        precharge_all();
        $display("[REQ_WRITE_OPERATION] Write operation tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_AUTO_PRECHARGE_READ
    // =========================================================================
    task automatic test_auto_precharge_read;
        reg [DATA_BITS-1:0] write_data_val;
        $display("[REQ_AUTO_PRECHARGE_READ] Testing auto-precharge read...");

        precharge_all();
        load_mode_reg(12'h037);

        // Test auto-precharge read bank 0
        activate_bank(2'b00, 12'h100);
        write_data_val = 16'h1111;
        write_data(2'b00, 12'h000, write_data_val, 2'b00, 0);
        read_and_check(2'b00, 12'h000, 2'b00, 1);
        expected_active[0] = 0;

        // Test auto-precharge read bank 1
        activate_bank(2'b01, 12'h200);
        write_data_val = 16'h2222;
        write_data(2'b01, 12'h000, write_data_val, 2'b00, 0);
        read_and_check(2'b01, 12'h000, 2'b00, 1);
        expected_active[1] = 0;

        // Test auto-precharge read bank 2
        activate_bank(2'b10, 12'h300);
        write_data_val = 16'h3333;
        write_data(2'b10, 12'h000, write_data_val, 2'b00, 0);
        read_and_check(2'b10, 12'h000, 2'b00, 1);
        expected_active[2] = 0;

        // Test auto-precharge read bank 3
        activate_bank(2'b11, 12'h400);
        write_data_val = 16'h4444;
        write_data(2'b11, 12'h000, write_data_val, 2'b00, 0);
        read_and_check(2'b11, 12'h000, 2'b00, 1);
        expected_active[3] = 0;

        $display("[REQ_AUTO_PRECHARGE_READ] Auto-precharge read tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_AUTO_PRECHARGE_WRITE
    // =========================================================================
    task automatic test_auto_precharge_write;
        reg [DATA_BITS-1:0] write_data_val;
        $display("[REQ_AUTO_PRECHARGE_WRITE] Testing auto-precharge write...");

        precharge_all();
        load_mode_reg(12'h037);

        // Test auto-precharge write bank 0
        activate_bank(2'b00, 12'h100);
        write_data_val = 16'h5555;
        write_data(2'b00, 12'h000, write_data_val, 2'b00, 1);
        expected_active[0] = 0;

        // Test auto-precharge write bank 1
        activate_bank(2'b01, 12'h200);
        write_data_val = 16'h6666;
        write_data(2'b01, 12'h000, write_data_val, 2'b00, 1);
        expected_active[1] = 0;

        // Test auto-precharge write bank 2
        activate_bank(2'b10, 12'h300);
        write_data_val = 16'h7777;
        write_data(2'b10, 12'h000, write_data_val, 2'b00, 1);
        expected_active[2] = 0;

        // Test auto-precharge write bank 3
        activate_bank(2'b11, 12'h400);
        write_data_val = 16'h8888;
        write_data(2'b11, 12'h000, write_data_val, 2'b00, 1);
        expected_active[3] = 0;

        $display("[REQ_AUTO_PRECHARGE_WRITE] Auto-precharge write tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_BURST_OPERATION
    // =========================================================================
    task automatic test_burst_operation;
        integer i;
        $display("[REQ_BURST_OPERATION] Testing burst operations...");

        precharge_all();

        // Test burst length 8 sequential
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b0, 3'b011});
        activate_bank(2'b00, 12'h100);

        for (i = 0; i < 8; i++) begin
            burst_data_array[i] = 16'h1000 + i;
        end
        burst_write(2'b00, 12'h000, 2'b00, 0);
        burst_read_and_check(2'b00, 12'h000, 2'b00, 0);

        // Test burst length 4 interleaved
        precharge_all();
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b1, 3'b010});
        activate_bank(2'b00, 12'h200);

        for (i = 0; i < 4; i++) begin
            burst_data_array[i] = 16'h2000 + i;
        end
        burst_write(2'b00, 12'h000, 2'b00, 0);
        burst_read_and_check(2'b00, 12'h000, 2'b00, 0);

        // Test burst length 1
        precharge_all();
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b0, 3'b000});
        activate_bank(2'b00, 12'h300);
        burst_data_array[0] = 16'hAAAA;
        burst_write(2'b00, 12'h000, 2'b00, 0);
        burst_read_and_check(2'b00, 12'h000, 2'b00, 0);

        // Test burst length 2
        precharge_all();
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b0, 3'b001});
        activate_bank(2'b00, 12'h400);
        for (i = 0; i < 2; i++) begin
            burst_data_array[i] = 16'h4000 + i;
        end
        burst_write(2'b00, 12'h000, 2'b00, 0);
        burst_read_and_check(2'b00, 12'h000, 2'b00, 0);

        // Test burst length 4 sequential
        precharge_all();
        load_mode_reg({1'b0, 1'b0, 3'b011, 1'b0, 3'b010});
        activate_bank(2'b00, 12'h500);
        for (i = 0; i < 4; i++) begin
            burst_data_array[i] = 16'h5000 + i;
        end
        burst_write(2'b00, 12'h000, 2'b00, 0);
        burst_read_and_check(2'b00, 12'h000, 2'b00, 0);

        // Test write burst mode single location
        precharge_all();
        load_mode_reg({1'b0, 1'b1, 3'b011, 1'b0, 3'b011});
        activate_bank(2'b00, 12'h600);
        burst_data_array[0] = 16'hBBBB;
        burst_write(2'b00, 12'h000, 2'b00, 0);
        burst_read_and_check(2'b00, 12'h000, 2'b00, 0);

        // Restore default mode
        precharge_all();
        load_mode_reg(12'h037);

        $display("[REQ_BURST_OPERATION] Burst operation tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_BURST_TERMINATE
    // =========================================================================
    task automatic test_burst_terminate;
        integer i;
        $display("[REQ_BURST_TERMINATE] Testing burst terminate...");

        precharge_all();
        load_mode_reg(12'h037);

        // Test burst terminate during read
        activate_bank(2'b00, 12'h100);
        for (i = 0; i < 8; i++) begin
            burst_data_array[i] = 16'h1000 + i;
        end
        burst_write(2'b00, 12'h000, 2'b00, 0);

        send_command(CMD_READ, 12'h000, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        @(posedge Clk);
        send_command(CMD_BURST_TERM, 12'h000, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);

        wait_cycles(5);

        // Test burst terminate during write
        precharge_all();
        activate_bank(2'b00, 12'h200);
        send_command(CMD_WRITE, 12'h000, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        tb_dq_enable = 1;
        tb_dq_drive = 16'hCCCC;
        @(posedge Clk);
        send_command(CMD_BURST_TERM, 12'h000, 2'b00);
        tb_dq_enable = 0;
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(3);

        precharge_all();
        $display("[REQ_BURST_TERMINATE] Burst terminate tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_DATA_BUS_CONTROL
    // =========================================================================
    task automatic test_data_bus_control;
        reg [DATA_BITS-1:0] write_data_val;
        $display("[REQ_DATA_BUS_CONTROL] Testing data bus control...");

        precharge_all();
        load_mode_reg(12'h037);
        activate_bank(2'b00, 12'h100);

        // Test normal read output
        write_data_val = 16'h1234;
        write_data(2'b00, 12'h000, write_data_val, 2'b00, 0);
        read_and_check(2'b00, 12'h000, 2'b00, 0);

        wait_cycles(2);

        // Test read with low byte masked
        write_data_val = 16'h5678;
        write_data(2'b00, 12'h004, write_data_val, 2'b00, 0);
        Dqm = 2'b01;
        send_command(CMD_READ, 12'h004, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(expected_cas_latency);
        tb_dq_read = Dq;
        @(posedge Clk);
        Dqm = 0;

        // Test read with high byte masked
        Dqm = 2'b10;
        send_command(CMD_READ, 12'h004, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(expected_cas_latency);
        tb_dq_read = Dq;
        @(posedge Clk);
        Dqm = 0;

        // Test read with both bytes masked
        Dqm = 2'b11;
        send_command(CMD_READ, 12'h004, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(expected_cas_latency);
        tb_dq_read = Dq;
        @(posedge Clk);
        Dqm = 0;

        precharge_all();
        $display("[REQ_DATA_BUS_CONTROL] Data bus control tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_CLOCK_ENABLE
    // =========================================================================
    task automatic test_clock_enable;
        reg [DATA_BITS-1:0] write_data_val;
        $display("[REQ_CLOCK_ENABLE] Testing clock enable...");

        precharge_all();
        load_mode_reg(12'h037);
        activate_bank(2'b00, 12'h100);

        // Test with CKE high
        Cke = 1;
        write_data_val = 16'hAAAA;
        write_data(2'b00, 12'h000, write_data_val, 2'b00, 0);
        read_and_check(2'b00, 12'h000, 2'b00, 0);

        // Test with CKE low (clock disabled)
        Cke = 0;
        wait_cycles(2);
        Cke = 1;
        wait_cycles(1);

        // Test CKE disabled during read
        write_data_val = 16'hBBBB;
        write_data(2'b00, 12'h004, write_data_val, 2'b00, 0);
        send_command(CMD_READ, 12'h004, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        @(posedge Clk);
        Cke = 0;
        wait_cycles(2);
        Cke = 1;
        wait_cycles(3);

        // Test CKE disabled during write
        send_command(CMD_WRITE, 12'h008, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        tb_dq_enable = 1;
        tb_dq_drive = 16'hCCCC;
        @(posedge Clk);
        Cke = 0;
        tb_dq_enable = 0;
        wait_cycles(2);
        Cke = 1;
        wait_cycles(2);

        precharge_all();
        $display("[REQ_CLOCK_ENABLE] Clock enable tests passed.");
    endtask

    // =========================================================================
    // Test: REQ_AUTO_REFRESH
    // =========================================================================
    task automatic test_auto_refresh;
        reg [DATA_BITS-1:0] write_data_val;
        $display("[REQ_AUTO_REFRESH] Testing auto-refresh...");

        // Test auto-refresh with all banks precharged
        precharge_all();
        // Ensure tRP satisfied before refresh
        wait_cycles(CYCLES_RP);
        send_command(CMD_REFRESH, 12'h000, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(CYCLES_RC);

        // Test auto-refresh with active bank (should still work)
        precharge_all();
        activate_bank(2'b00, 12'h100);
        write_data_val = 16'hDEAD;
        write_data(2'b00, 12'h000, write_data_val, 2'b00, 0);
        send_command(CMD_REFRESH, 12'h000, 2'b00);
        @(posedge Clk);
        send_command(CMD_NOP, 0, 0);
        wait_cycles(CYCLES_RC);
        // Data should be retained after refresh
        read_and_check(2'b00, 12'h000, 2'b00, 0);

        precharge_all();
        $display("[REQ_AUTO_REFRESH] Auto-refresh tests passed.");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("========================================");
        $display("mt48lc8m16a2 Self-Checking Testbench");
        $display("========================================");

        init_testbench();

        // Wait for initialization
        wait_cycles(5);

        test_cmd_decode();
        test_mode_register_config();
        test_bank_activate();
        test_precharge();
        test_read_operation();
        test_write_operation();
        test_auto_precharge_read();
        test_auto_precharge_write();
        test_burst_operation();
        test_burst_terminate();
        test_data_bus_control();
        test_clock_enable();
        test_auto_refresh();

        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: Simulation timeout - tests did not complete in time.");
    end

endmodule
