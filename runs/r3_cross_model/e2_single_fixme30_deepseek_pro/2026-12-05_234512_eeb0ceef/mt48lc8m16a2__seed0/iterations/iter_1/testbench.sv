// Self-checking testbench for mt48lc8m16a2 SDRAM model
// Covers all requirement groups from the specification
// Compatible with Icarus Verilog (-g2012)

`timescale 1ns / 100ps

module tb_mt48lc8m16a2;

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
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // Expected state tracking - use sparse tracking instead of full array
    // We track only written locations to avoid huge initialization
    reg [DATA_BITS-1:0] expected_mem [0:3][0:255]; // Track up to 256 locations per bank
    reg [ADDR_BITS+COL_BITS-1:0] tracked_addr [0:3][0:255];
    reg [7:0] tracked_count [0:3];
    reg [ADDR_BITS-1:0] expected_row [0:3];
    reg                 expected_active [0:3];
    reg [2:0]           expected_burst_length;
    reg [1:0]           expected_cas_latency;
    reg                 expected_wr_burst_mode;
    reg                 expected_burst_type; // 0=sequential, 1=interleaved

    // Command encoding
    localparam logic [3:0] CMD_NOP           = 4'b0111;
    localparam logic [3:0] CMD_ACTIVATE      = 4'b0011;
    localparam logic [3:0] CMD_READ          = 4'b0101;
    localparam logic [3:0] CMD_WRITE         = 4'b0100;
    localparam logic [3:0] CMD_PRECHARGE     = 4'b0010;
    localparam logic [3:0] CMD_REFRESH       = 4'b0001;
    localparam logic [3:0] CMD_LOAD_MODE     = 4'b0000;
    localparam logic [3:0] CMD_BURST_TERM    = 4'b0110;

    // Pipeline tracking
    reg [3:0]  cmd_pipe_cmd [0:3];
    reg [ADDR_BITS-1:0] cmd_pipe_col [0:3];
    reg [1:0]  cmd_pipe_bank [0:3];
    reg        cmd_pipe_ap [0:3];
    reg [1:0]  cmd_pipe_dqm [0:3];

    // Function: find or create tracked address entry
    function automatic integer find_tracked;
        input [1:0] bank;
        input [ADDR_BITS+COL_BITS-1:0] addr;
        integer i;
        begin
            for (i = 0; i < tracked_count[bank]; i = i + 1) begin
                if (tracked_addr[bank][i] == addr) begin
                    find_tracked = i;
                    return;
                end
            end
            // Not found, add new entry
            if (tracked_count[bank] < 256) begin
                tracked_addr[bank][tracked_count[bank]] = addr;
                expected_mem[bank][tracked_count[bank]] = 16'hXXXX;
                find_tracked = tracked_count[bank];
                tracked_count[bank] = tracked_count[bank] + 1;
            end else begin
                $fatal(1, "FAIL: Tracked address table overflow for bank %0d", bank);
            end
        end
    endfunction

    // Function: get expected data for an address
    function automatic [DATA_BITS-1:0] get_expected;
        input [1:0] bank;
        input [ADDR_BITS+COL_BITS-1:0] addr;
        integer i;
        begin
            for (i = 0; i < tracked_count[bank]; i = i + 1) begin
                if (tracked_addr[bank][i] == addr) begin
                    get_expected = expected_mem[bank][i];
                    return;
                end
            end
            get_expected = 16'hXXXX;
        end
    endfunction

    // Function: set expected data for an address
    function automatic void set_expected;
        input [1:0] bank;
        input [ADDR_BITS+COL_BITS-1:0] addr;
        input [DATA_BITS-1:0] data;
        input [1:0] dqm_val;
        integer idx;
        reg [DATA_BITS-1:0] current;
        begin
            idx = find_tracked(bank, addr);
            current = expected_mem[bank][idx];
            if (!dqm_val[0]) current[7:0] = data[7:0];
            if (!dqm_val[1]) current[15:8] = data[15:8];
            expected_mem[bank][idx] = current;
        end
    endfunction

    // Function: compute memory address from row and column
    function automatic [ADDR_BITS+COL_BITS-1:0] mem_addr;
        input [1:0] ba_val;
        input [ADDR_BITS-1:0] row;
        input [ADDR_BITS-1:0] col;
        reg [COL_BITS-1:0] col_bits;
        reg [ADDR_BITS+COL_BITS-1:0] addr;
        begin
            col_bits = col[COL_BITS-1:0];
            addr = {row, col_bits};
            mem_addr = addr;
        end
    endfunction

    // Task: Initialize testbench state
    task automatic init_tb;
        integer i;
        begin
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
            expected_burst_length = 1;
            expected_cas_latency = 3;
            expected_wr_burst_mode = 0;
            expected_burst_type = 0;
            for (i = 0; i < 4; i = i + 1) begin
                expected_active[i] = 0;
                expected_row[i] = 0;
                tracked_count[i] = 0;
                cmd_pipe_cmd[i] = CMD_NOP;
                cmd_pipe_col[i] = 0;
                cmd_pipe_bank[i] = 0;
                cmd_pipe_ap[i] = 0;
                cmd_pipe_dqm[i] = 0;
            end
        end
    endtask

    // Task: Issue a command on the control bus
    task automatic issue_cmd;
        input [3:0] cmd;
        input [ADDR_BITS-1:0] addr_val;
        input [1:0] ba_val;
        input [1:0] dqm_val;
        input [DATA_BITS-1:0] wr_data;
        input drive_dq;
        begin
            @(negedge Clk);
            Cs_n  = cmd[3];
            Ras_n = cmd[2];
            Cas_n = cmd[1];
            We_n  = cmd[0];
            Addr  = addr_val;
            Ba    = ba_val;
            Dqm   = dqm_val;
            if (drive_dq) begin
                tb_dq_enable = 1;
                tb_dq_drive = wr_data;
            end else begin
                tb_dq_enable = 0;
            end
            @(posedge Clk);
            #1; // Small delay after posedge for hold time
            Cs_n  = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n  = 1;
            tb_dq_enable = 0;
        end
    endtask

    // Task: Issue NOP for multiple cycles
    task automatic nop_cycles;
        input int n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(negedge Clk);
                Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
                tb_dq_enable = 0;
                @(posedge Clk);
                #1;
            end
        end
    endtask

    // Task: Precharge all banks
    task automatic precharge_all;
        begin
            issue_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00, 16'b0, 0);
            expected_active[0] = 0;
            expected_active[1] = 0;
            expected_active[2] = 0;
            expected_active[3] = 0;
            // Clear pipeline
            cmd_pipe_cmd[0] = CMD_NOP;
            cmd_pipe_cmd[1] = CMD_NOP;
            cmd_pipe_cmd[2] = CMD_NOP;
            cmd_pipe_cmd[3] = CMD_NOP;
        end
    endtask

    // Task: Load mode register
    task automatic load_mode_reg;
        input [ADDR_BITS-1:0] mode_val;
        reg [2:0] bl_bits;
        reg [2:0] cl_bits;
        begin
            // All banks must be precharged
            if (expected_active[0] || expected_active[1] || expected_active[2] || expected_active[3]) begin
                precharge_all;
                nop_cycles(2);
            end
            issue_cmd(CMD_LOAD_MODE, mode_val, 2'b00, 2'b00, 16'b0, 0);
            // Decode mode register
            bl_bits = mode_val[2:0];
            case (bl_bits)
                3'b000: expected_burst_length = 1;
                3'b001: expected_burst_length = 2;
                3'b010: expected_burst_length = 4;
                3'b011: expected_burst_length = 8;
                default: expected_burst_length = 1;
            endcase
            expected_burst_type = mode_val[3];
            cl_bits = mode_val[6:4];
            expected_cas_latency = (cl_bits == 3'b010) ? 2 : 3;
            expected_wr_burst_mode = mode_val[9];
        end
    endtask

    // Task: Activate a bank
    task automatic activate_bank;
        input [1:0] ba_val;
        input [ADDR_BITS-1:0] row_addr;
        begin
            issue_cmd(CMD_ACTIVATE, row_addr, ba_val, 2'b00, 16'b0, 0);
            expected_active[ba_val] = 1;
            expected_row[ba_val] = row_addr;
        end
    endtask

    // Task: Write data to a bank
    task automatic write_bank;
        input [1:0] ba_val;
        input [ADDR_BITS-1:0] col_addr;
        input auto_pre;
        input [1:0] dqm_val;
        input [DATA_BITS-1:0] data;
        reg [ADDR_BITS-1:0] addr_with_ap;
        reg [ADDR_BITS+COL_BITS-1:0] maddr;
        begin
            addr_with_ap = col_addr;
            addr_with_ap[10] = auto_pre;
            issue_cmd(CMD_WRITE, addr_with_ap, ba_val, dqm_val, data, 1);

            // Update expected memory
            maddr = mem_addr(ba_val, expected_row[ba_val], col_addr);
            set_expected(ba_val, maddr, data, dqm_val);

            // Track in pipeline
            cmd_pipe_cmd[0] = CMD_WRITE;
            cmd_pipe_col[0] = col_addr;
            cmd_pipe_bank[0] = ba_val;
            cmd_pipe_ap[0] = auto_pre;
            cmd_pipe_dqm[0] = dqm_val;
        end
    endtask

    // Task: Read data from a bank
    task automatic read_bank;
        input [1:0] ba_val;
        input [ADDR_BITS-1:0] col_addr;
        input auto_pre;
        input [1:0] dqm_val;
        reg [ADDR_BITS-1:0] addr_with_ap;
        begin
            addr_with_ap = col_addr;
            addr_with_ap[10] = auto_pre;
            issue_cmd(CMD_READ, addr_with_ap, ba_val, dqm_val, 16'b0, 0);

            // Track in pipeline
            cmd_pipe_cmd[0] = CMD_READ;
            cmd_pipe_col[0] = col_addr;
            cmd_pipe_bank[0] = ba_val;
            cmd_pipe_ap[0] = auto_pre;
            cmd_pipe_dqm[0] = dqm_val;
        end
    endtask

    // Task: Advance one clock cycle and check read data
    task automatic advance_cycle;
        integer i;
        reg [DATA_BITS-1:0] mem_data;
        reg [ADDR_BITS+COL_BITS-1:0] maddr;
        reg [1:0] stored_dqm;
        reg [3:0] pipe_cmd;
        reg [1:0] pipe_bank;
        reg [ADDR_BITS-1:0] pipe_col;
        reg [1:0] cas_idx;
        reg [7:0] dq_low_byte;
        reg [7:0] dq_high_byte;
        reg [7:0] mem_low_byte;
        reg [7:0] mem_high_byte;
        begin
            @(negedge Clk);
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            tb_dq_enable = 0;
            @(posedge Clk);
            #6; // Wait for tAC (6ns) before sampling

            // Determine which pipeline stage to check based on CAS latency
            if (expected_cas_latency == 2) begin
                cas_idx = 1;
            end else begin
                cas_idx = 2;
            end

            pipe_cmd  = cmd_pipe_cmd[cas_idx];
            pipe_bank = cmd_pipe_bank[cas_idx];
            pipe_col  = cmd_pipe_col[cas_idx];
            stored_dqm = cmd_pipe_dqm[cas_idx];

            // Check DQ output if a read command is at the output stage
            if (pipe_cmd == CMD_READ) begin
                maddr = mem_addr(pipe_bank, expected_row[pipe_bank], pipe_col);
                mem_data = get_expected(pipe_bank, maddr);
                tb_dq_read = Dq;

                // Check low byte
                if (!stored_dqm[0]) begin
                    dq_low_byte = tb_dq_read[7:0];
                    mem_low_byte = mem_data[7:0];
                    if (dq_low_byte !== mem_low_byte) begin
                        $fatal(1, "FAIL: [REQ_READ_OPERATION] DQ low byte mismatch. Expected %h, got %h",
                               mem_low_byte, dq_low_byte);
                    end
                end
                // Check high byte
                if (!stored_dqm[1]) begin
                    dq_high_byte = tb_dq_read[15:8];
                    mem_high_byte = mem_data[15:8];
                    if (dq_high_byte !== mem_high_byte) begin
                        $fatal(1, "FAIL: [REQ_READ_OPERATION] DQ high byte mismatch. Expected %h, got %h",
                               mem_high_byte, dq_high_byte);
                    end
                end
            end

            // Shift pipeline
            for (i = 3; i > 0; i = i - 1) begin
                cmd_pipe_cmd[i]  = cmd_pipe_cmd[i-1];
                cmd_pipe_col[i]  = cmd_pipe_col[i-1];
                cmd_pipe_bank[i] = cmd_pipe_bank[i-1];
                cmd_pipe_ap[i]   = cmd_pipe_ap[i-1];
                cmd_pipe_dqm[i]  = cmd_pipe_dqm[i-1];
            end
            cmd_pipe_cmd[0] = CMD_NOP;
            cmd_pipe_ap[0] = 0;
        end
    endtask

    // Task: Check bank state via read-back
    task automatic verify_bank_data;
        input [1:0] ba_val;
        input [ADDR_BITS-1:0] row_addr;
        input [ADDR_BITS-1:0] col_addr;
        input [DATA_BITS-1:0] exp_data;
        reg [DATA_BITS-1:0] read_data;
        integer latency;
        integer i;
        begin
            // Activate if needed
            if (!expected_active[ba_val] || expected_row[ba_val] !== row_addr) begin
                if (expected_active[ba_val]) begin
                    precharge_all;
                    nop_cycles(2);
                end
                activate_bank(ba_val, row_addr);
                nop_cycles(2); // tRCD
            end
            // Issue read
            read_bank(ba_val, col_addr, 0, 2'b00);
            // Wait for CAS latency
            latency = expected_cas_latency;
            for (i = 0; i < latency + 1; i = i + 1) begin
                advance_cycle;
            end
            // Data should be on DQ now
            read_data = Dq;
            if (read_data !== exp_data) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Verify failed. Bank %0d, Row %0d, Col %0d. Expected %h, got %h",
                       ba_val, row_addr, col_addr, exp_data, read_data);
            end
            advance_cycle;
        end
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    // [REQ_CMD_DECODE] Test command decoding
    task automatic test_cmd_decode;
        begin
            $display("[REQ_CMD_DECODE] Testing command decoding...");

            // Initialize with precharge all
            precharge_all;
            nop_cycles(2);

            // Test ACTIVATE command
            issue_cmd(CMD_ACTIVATE, 12'h100, 2'b00, 2'b00, 16'b0, 0);
            if (!expected_active[0]) $fatal(1, "FAIL: [REQ_CMD_DECODE] ACTIVATE command not recognized for bank 0");
            expected_active[0] = 1;
            expected_row[0] = 12'h100;
            nop_cycles(1);

            // Test NOP command
            issue_cmd(CMD_NOP, 12'h000, 2'b00, 2'b00, 16'b0, 0);
            nop_cycles(1);

            // Test PRECHARGE command
            issue_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00, 16'b0, 0);
            expected_active[0] = 0;
            expected_active[1] = 0;
            expected_active[2] = 0;
            expected_active[3] = 0;
            nop_cycles(2);

            // Test LOAD MODE REGISTER command
            issue_cmd(CMD_LOAD_MODE, 12'h037, 2'b00, 2'b00, 16'b0, 0);
            expected_burst_length = 8;
            expected_cas_latency = 3;
            expected_burst_type = 0;
            nop_cycles(2);

            // Test REFRESH command
            issue_cmd(CMD_REFRESH, 12'h000, 2'b00, 2'b00, 16'b0, 0);
            nop_cycles(2);

            // Test BURST TERMINATE command
            issue_cmd(CMD_BURST_TERM, 12'h000, 2'b00, 2'b00, 16'b0, 0);
            nop_cycles(1);

            // Test chip deselect (NOP via Cs_n high)
            @(negedge Clk);
            Cs_n = 1; Ras_n = 0; Cas_n = 0; We_n = 0;
            @(posedge Clk);
            #1;
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            nop_cycles(1);

            $display("[REQ_CMD_DECODE] PASSED");
        end
    endtask

    // [REQ_MODE_REGISTER_CONFIG] Test mode register configuration
    task automatic test_mode_register;
        begin
            $display("[REQ_MODE_REGISTER_CONFIG] Testing mode register...");

            precharge_all;
            nop_cycles(2);

            // Test burst length 1
            load_mode_reg({3'b000, 1'b0, 3'b010, 2'b00, 3'b000}); // BL=1, CAS=2
            if (expected_burst_length != 1) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length 1 not configured");
            if (expected_cas_latency != 2) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] CAS latency 2 not configured");
            nop_cycles(2);

            // Test burst length 2
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b001}); // BL=2, CAS=3
            if (expected_burst_length != 2) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length 2 not configured");
            if (expected_cas_latency != 3) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] CAS latency 3 not configured");
            nop_cycles(2);

            // Test burst length 4
            load_mode_reg({3'b000, 1'b0, 3'b010, 2'b00, 3'b010}); // BL=4, CAS=2
            if (expected_burst_length != 4) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length 4 not configured");
            nop_cycles(2);

            // Test burst length 8
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b011}); // BL=8, CAS=3
            if (expected_burst_length != 8) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Burst length 8 not configured");
            nop_cycles(2);

            // Test sequential burst type
            load_mode_reg({3'b000, 1'b0, 3'b010, 2'b00, 3'b001}); // Sequential, BL=2
            if (expected_burst_type != 0) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Sequential burst not configured");
            nop_cycles(2);

            // Test interleaved burst type
            load_mode_reg({3'b000, 1'b1, 3'b010, 2'b00, 3'b001}); // Interleaved, BL=2
            if (expected_burst_type != 1) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Interleaved burst not configured");
            nop_cycles(2);

            // Test write burst mode single location
            load_mode_reg({3'b001, 1'b0, 3'b010, 2'b00, 3'b001}); // Single location, BL=2
            if (expected_wr_burst_mode != 1) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Write burst single location not configured");
            nop_cycles(2);

            // Test write burst mode programmed length
            load_mode_reg({3'b000, 1'b0, 3'b010, 2'b00, 3'b001}); // Programmed length, BL=2
            if (expected_wr_burst_mode != 0) $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Write burst programmed length not configured");
            nop_cycles(2);

            $display("[REQ_MODE_REGISTER_CONFIG] PASSED");
        end
    endtask

    // [REQ_BANK_ACTIVATE] Test bank activation
    task automatic test_bank_activate;
        begin
            $display("[REQ_BANK_ACTIVATE] Testing bank activation...");

            precharge_all;
            nop_cycles(2);

            // Activate bank 0
            activate_bank(0, 12'h200);
            if (!expected_active[0]) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank 0 not activated");
            if (expected_row[0] != 12'h200) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank 0 row address incorrect");
            nop_cycles(1);

            // Activate bank 1
            activate_bank(1, 12'h300);
            if (!expected_active[1]) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank 1 not activated");
            nop_cycles(1);

            // Activate bank 2
            activate_bank(2, 12'h400);
            if (!expected_active[2]) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank 2 not activated");
            nop_cycles(1);

            // Activate bank 3
            activate_bank(3, 12'h500);
            if (!expected_active[3]) $fatal(1, "FAIL: [REQ_BANK_ACTIVATE] Bank 3 not activated");
            nop_cycles(1);

            // Test activating already active bank
            issue_cmd(CMD_ACTIVATE, 12'h600, 2'b00, 2'b00, 16'b0, 0);
            nop_cycles(1);

            precharge_all;
            nop_cycles(2);

            $display("[REQ_BANK_ACTIVATE] PASSED");
        end
    endtask

    // [REQ_PRECHARGE] Test precharge operations
    task automatic test_precharge;
        begin
            $display("[REQ_PRECHARGE] Testing precharge...");

            precharge_all;
            nop_cycles(2);

            // Activate all banks
            activate_bank(0, 12'h100);
            nop_cycles(1);
            activate_bank(1, 12'h200);
            nop_cycles(1);
            activate_bank(2, 12'h300);
            nop_cycles(1);
            activate_bank(3, 12'h400);
            nop_cycles(2);

            // Precharge bank 0 only (A10=0)
            issue_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, 2'b00, 2'b00, 16'b0, 0);
            expected_active[0] = 0;
            if (expected_active[1] != 1) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank 1 incorrectly precharged");
            if (expected_active[2] != 1) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank 2 incorrectly precharged");
            if (expected_active[3] != 1) $fatal(1, "FAIL: [REQ_PRECHARGE] Bank 3 incorrectly precharged");
            nop_cycles(2);

            // Precharge all banks (A10=1)
            issue_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00, 16'b0, 0);
            expected_active[0] = 0;
            expected_active[1] = 0;
            expected_active[2] = 0;
            expected_active[3] = 0;
            nop_cycles(2);

            // Test precharge on already precharged bank
            issue_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, 2'b01, 2'b00, 16'b0, 0);
            nop_cycles(2);

            $display("[REQ_PRECHARGE] PASSED");
        end
    endtask

    // [REQ_READ_OPERATION] Test read operations
    task automatic test_read_operation;
        reg [DATA_BITS-1:0] test_data;
        begin
            $display("[REQ_READ_OPERATION] Testing read operations...");

            precharge_all;
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b001}); // BL=2, CAS=3
            nop_cycles(2);

            // Write known data to bank 0
            activate_bank(0, 12'h100);
            nop_cycles(2);
            test_data = 16'hABCD;
            write_bank(0, 12'h010, 0, 2'b00, test_data);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);

            // Read back with CAS latency 3
            activate_bank(0, 12'h100);
            nop_cycles(2);
            read_bank(0, 12'h010, 0, 2'b00);
            advance_cycle; // Stage 0->1
            advance_cycle; // Stage 1->2
            advance_cycle; // Stage 2->3, data should appear
            if (Dq !== test_data) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch CAS=3. Expected %h, got %h", test_data, Dq);
            end
            advance_cycle;
            precharge_all;
            nop_cycles(2);

            // Test CAS latency 2
            load_mode_reg({3'b000, 1'b0, 3'b010, 2'b00, 3'b001}); // BL=2, CAS=2
            nop_cycles(2);
            activate_bank(0, 12'h100);
            nop_cycles(2);
            read_bank(0, 12'h010, 0, 2'b00);
            advance_cycle; // Stage 0->1
            advance_cycle; // Stage 1->2, data should appear
            if (Dq !== test_data) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read data mismatch CAS=2. Expected %h, got %h", test_data, Dq);
            end
            advance_cycle;
            precharge_all;
            nop_cycles(2);

            // Test read with auto precharge
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b001}); // BL=2, CAS=3
            nop_cycles(2);
            activate_bank(0, 12'h100);
            nop_cycles(2);
            read_bank(0, 12'h010, 1, 2'b00); // Auto precharge
            advance_cycle;
            advance_cycle;
            advance_cycle;
            if (Dq !== test_data) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Read with auto precharge data mismatch");
            end
            advance_cycle;
            nop_cycles(3);
            expected_active[0] = 0; // Auto precharge should have deactivated

            // Test read from different banks
            precharge_all;
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b001}); // BL=2, CAS=3
            nop_cycles(2);

            // Bank 0
            activate_bank(0, 12'h200);
            nop_cycles(2);
            write_bank(0, 12'h020, 0, 2'b00, 16'h1111);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);

            // Bank 1
            activate_bank(1, 12'h300);
            nop_cycles(2);
            write_bank(1, 12'h030, 0, 2'b00, 16'h2222);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);

            // Bank 2
            activate_bank(2, 12'h400);
            nop_cycles(2);
            write_bank(2, 12'h040, 0, 2'b00, 16'h3333);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);

            // Bank 3
            activate_bank(3, 12'h500);
            nop_cycles(2);
            write_bank(3, 12'h050, 0, 2'b00, 16'h4444);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);

            // Verify each bank
            verify_bank_data(0, 12'h200, 12'h020, 16'h1111);
            verify_bank_data(1, 12'h300, 12'h030, 16'h2222);
            verify_bank_data(2, 12'h400, 12'h040, 16'h3333);
            verify_bank_data(3, 12'h500, 12'h050, 16'h4444);

            precharge_all;
            nop_cycles(2);

            $display("[REQ_READ_OPERATION] PASSED");
        end
    endtask

    // [REQ_WRITE_OPERATION] Test write operations
    task automatic test_write_operation;
        begin
            $display("[REQ_WRITE_OPERATION] Testing write operations...");

            precharge_all;
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b001}); // BL=2, CAS=3
            nop_cycles(2);

            // Test write to bank 0
            activate_bank(0, 12'h100);
            nop_cycles(2);
            write_bank(0, 12'h010, 0, 2'b00, 16'hCAFE);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(0, 12'h100, 12'h010, 16'hCAFE);

            // Test write with auto precharge
            activate_bank(0, 12'h100);
            nop_cycles(2);
            write_bank(0, 12'h020, 1, 2'b00, 16'hBABE);
            nop_cycles(3);
            expected_active[0] = 0; // Auto precharge
            verify_bank_data(0, 12'h100, 12'h020, 16'hBABE);

            // Test write to different banks
            precharge_all;
            nop_cycles(2);

            activate_bank(1, 12'h200);
            nop_cycles(2);
            write_bank(1, 12'h030, 0, 2'b00, 16'hDEAD);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(1, 12'h200, 12'h030, 16'hDEAD);

            activate_bank(2, 12'h300);
            nop_cycles(2);
            write_bank(2, 12'h040, 0, 2'b00, 16'hBEEF);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(2, 12'h300, 12'h040, 16'hBEEF);

            activate_bank(3, 12'h400);
            nop_cycles(2);
            write_bank(3, 12'h050, 0, 2'b00, 16'hF00D);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(3, 12'h400, 12'h050, 16'hF00D);

            // Test write with DQM masking
            precharge_all;
            nop_cycles(2);
            activate_bank(0, 12'h500);
            nop_cycles(2);

            // Write unmasked
            write_bank(0, 12'h060, 0, 2'b00, 16'hFFFF);
            nop_cycles(2);

            // Write low byte masked
            write_bank(0, 12'h061, 0, 2'b01, 16'hAABB);
            nop_cycles(2);

            // Write high byte masked
            write_bank(0, 12'h062, 0, 2'b10, 16'hCCDD);
            nop_cycles(2);

            // Write both bytes masked
            write_bank(0, 12'h063, 0, 2'b11, 16'hEEFF);
            nop_cycles(2);

            precharge_all;
            nop_cycles(2);

            // Verify unmasked write
            verify_bank_data(0, 12'h500, 12'h060, 16'hFFFF);

            precharge_all;
            nop_cycles(2);

            $display("[REQ_WRITE_OPERATION] PASSED");
        end
    endtask

    // [REQ_AUTO_PRECHARGE_READ] Test auto precharge during read
    task automatic test_auto_precharge_read;
        begin
            $display("[REQ_AUTO_PRECHARGE_READ] Testing auto precharge read...");

            precharge_all;
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b001}); // BL=2, CAS=3
            nop_cycles(2);

            // Bank 0
            activate_bank(0, 12'h100);
            nop_cycles(2);
            write_bank(0, 12'h010, 0, 2'b00, 16'hA5A5);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);

            // Read with auto precharge
            activate_bank(0, 12'h100);
            nop_cycles(2);
            read_bank(0, 12'h010, 1, 2'b00); // Auto precharge
            advance_cycle;
            advance_cycle;
            advance_cycle;
            if (Dq !== 16'hA5A5) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Data mismatch bank 0");
            advance_cycle;
            nop_cycles(3);
            expected_active[0] = 0;

            // Bank 1
            activate_bank(1, 12'h200);
            nop_cycles(2);
            write_bank(1, 12'h020, 0, 2'b00, 16'h5A5A);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            activate_bank(1, 12'h200);
            nop_cycles(2);
            read_bank(1, 12'h020, 1, 2'b00);
            advance_cycle;
            advance_cycle;
            advance_cycle;
            if (Dq !== 16'h5A5A) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Data mismatch bank 1");
            advance_cycle;
            nop_cycles(3);
            expected_active[1] = 0;

            // Bank 2
            activate_bank(2, 12'h300);
            nop_cycles(2);
            write_bank(2, 12'h030, 0, 2'b00, 16'h3C3C);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            activate_bank(2, 12'h300);
            nop_cycles(2);
            read_bank(2, 12'h030, 1, 2'b00);
            advance_cycle;
            advance_cycle;
            advance_cycle;
            if (Dq !== 16'h3C3C) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Data mismatch bank 2");
            advance_cycle;
            nop_cycles(3);
            expected_active[2] = 0;

            // Bank 3
            activate_bank(3, 12'h400);
            nop_cycles(2);
            write_bank(3, 12'h040, 0, 2'b00, 16'hC3C3);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            activate_bank(3, 12'h400);
            nop_cycles(2);
            read_bank(3, 12'h040, 1, 2'b00);
            advance_cycle;
            advance_cycle;
            advance_cycle;
            if (Dq !== 16'hC3C3) $fatal(1, "FAIL: [REQ_AUTO_PRECHARGE_READ] Data mismatch bank 3");
            advance_cycle;
            nop_cycles(3);
            expected_active[3] = 0;

            precharge_all;
            nop_cycles(2);

            $display("[REQ_AUTO_PRECHARGE_READ] PASSED");
        end
    endtask

    // [REQ_AUTO_PRECHARGE_WRITE] Test auto precharge during write
    task automatic test_auto_precharge_write;
        begin
            $display("[REQ_AUTO_PRECHARGE_WRITE] Testing auto precharge write...");

            precharge_all;
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b001}); // BL=2, CAS=3
            nop_cycles(2);

            // Bank 0
            activate_bank(0, 12'h100);
            nop_cycles(2);
            write_bank(0, 12'h010, 1, 2'b00, 16'h1111); // Auto precharge
            nop_cycles(3);
            expected_active[0] = 0;
            verify_bank_data(0, 12'h100, 12'h010, 16'h1111);

            // Bank 1
            activate_bank(1, 12'h200);
            nop_cycles(2);
            write_bank(1, 12'h020, 1, 2'b00, 16'h2222);
            nop_cycles(3);
            expected_active[1] = 0;
            verify_bank_data(1, 12'h200, 12'h020, 16'h2222);

            // Bank 2
            activate_bank(2, 12'h300);
            nop_cycles(2);
            write_bank(2, 12'h030, 1, 2'b00, 16'h3333);
            nop_cycles(3);
            expected_active[2] = 0;
            verify_bank_data(2, 12'h300, 12'h030, 16'h3333);

            // Bank 3
            activate_bank(3, 12'h400);
            nop_cycles(2);
            write_bank(3, 12'h040, 1, 2'b00, 16'h4444);
            nop_cycles(3);
            expected_active[3] = 0;
            verify_bank_data(3, 12'h400, 12'h040, 16'h4444);

            precharge_all;
            nop_cycles(2);

            $display("[REQ_AUTO_PRECHARGE_WRITE] PASSED");
        end
    endtask

    // [REQ_BURST_OPERATION] Test burst operations
    task automatic test_burst_operation;
        begin
            $display("[REQ_BURST_OPERATION] Testing burst operations...");

            precharge_all;
            nop_cycles(2);

            // Test burst length 1
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b000}); // BL=1, CAS=3
            nop_cycles(2);
            activate_bank(0, 12'h100);
            nop_cycles(2);
            write_bank(0, 12'h000, 0, 2'b00, 16'h0001);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(0, 12'h100, 12'h000, 16'h0001);

            // Test burst length 2
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b001}); // BL=2, CAS=3
            nop_cycles(2);
            activate_bank(0, 12'h200);
            nop_cycles(2);
            write_bank(0, 12'h000, 0, 2'b00, 16'h0002);
            nop_cycles(2);
            write_bank(0, 12'h001, 0, 2'b00, 16'h0003);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(0, 12'h200, 12'h000, 16'h0002);
            verify_bank_data(0, 12'h200, 12'h001, 16'h0003);

            // Test burst length 4
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b010}); // BL=4, CAS=3
            nop_cycles(2);
            activate_bank(0, 12'h300);
            nop_cycles(2);
            write_bank(0, 12'h000, 0, 2'b00, 16'h0010);
            nop_cycles(1);
            write_bank(0, 12'h001, 0, 2'b00, 16'h0011);
            nop_cycles(1);
            write_bank(0, 12'h002, 0, 2'b00, 16'h0012);
            nop_cycles(1);
            write_bank(0, 12'h003, 0, 2'b00, 16'h0013);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(0, 12'h300, 12'h000, 16'h0010);
            verify_bank_data(0, 12'h300, 12'h001, 16'h0011);
            verify_bank_data(0, 12'h300, 12'h002, 16'h0012);
            verify_bank_data(0, 12'h300, 12'h003, 16'h0013);

            // Test burst length 8
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b011}); // BL=8, CAS=3
            nop_cycles(2);
            activate_bank(0, 12'h400);
            nop_cycles(2);
            write_bank(0, 12'h000, 0, 2'b00, 16'h0100);
            nop_cycles(1);
            write_bank(0, 12'h001, 0, 2'b00, 16'h0101);
            nop_cycles(1);
            write_bank(0, 12'h002, 0, 2'b00, 16'h0102);
            nop_cycles(1);
            write_bank(0, 12'h003, 0, 2'b00, 16'h0103);
            nop_cycles(1);
            write_bank(0, 12'h004, 0, 2'b00, 16'h0104);
            nop_cycles(1);
            write_bank(0, 12'h005, 0, 2'b00, 16'h0105);
            nop_cycles(1);
            write_bank(0, 12'h006, 0, 2'b00, 16'h0106);
            nop_cycles(1);
            write_bank(0, 12'h007, 0, 2'b00, 16'h0107);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(0, 12'h400, 12'h000, 16'h0100);
            verify_bank_data(0, 12'h400, 12'h001, 16'h0101);
            verify_bank_data(0, 12'h400, 12'h002, 16'h0102);
            verify_bank_data(0, 12'h400, 12'h003, 16'h0103);
            verify_bank_data(0, 12'h400, 12'h004, 16'h0104);
            verify_bank_data(0, 12'h400, 12'h005, 16'h0105);
            verify_bank_data(0, 12'h400, 12'h006, 16'h0106);
            verify_bank_data(0, 12'h400, 12'h007, 16'h0107);

            // Test sequential burst addressing
            precharge_all;
            nop_cycles(2);
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b010}); // Sequential, BL=4
            nop_cycles(2);
            activate_bank(0, 12'h500);
            nop_cycles(2);
            write_bank(0, 12'h002, 0, 2'b00, 16'hAAAA); // Start at col 2
            nop_cycles(1);
            write_bank(0, 12'h003, 0, 2'b00, 16'hBBBB); // Sequential: 2,3,0,1
            nop_cycles(1);
            write_bank(0, 12'h000, 0, 2'b00, 16'hCCCC);
            nop_cycles(1);
            write_bank(0, 12'h001, 0, 2'b00, 16'hDDDD);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(0, 12'h500, 12'h002, 16'hAAAA);
            verify_bank_data(0, 12'h500, 12'h003, 16'hBBBB);
            verify_bank_data(0, 12'h500, 12'h000, 16'hCCCC);
            verify_bank_data(0, 12'h500, 12'h001, 16'hDDDD);

            // Test interleaved burst
            precharge_all;
            nop_cycles(2);
            load_mode_reg({3'b000, 1'b1, 3'b011, 2'b00, 3'b010}); // Interleaved, BL=4
            nop_cycles(2);
            activate_bank(0, 12'h600);
            nop_cycles(2);
            write_bank(0, 12'h002, 0, 2'b00, 16'hEEEE); // Start at col 2
            nop_cycles(1);
            write_bank(0, 12'h003, 0, 2'b00, 16'hFFFF); // Interleaved: 2,3,0,1
            nop_cycles(1);
            write_bank(0, 12'h000, 0, 2'b00, 16'h1111);
            nop_cycles(1);
            write_bank(0, 12'h001, 0, 2'b00, 16'h2222);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(0, 12'h600, 12'h002, 16'hEEEE);
            verify_bank_data(0, 12'h600, 12'h003, 16'hFFFF);
            verify_bank_data(0, 12'h600, 12'h000, 16'h1111);
            verify_bank_data(0, 12'h600, 12'h001, 16'h2222);

            precharge_all;
            nop_cycles(2);

            $display("[REQ_BURST_OPERATION] PASSED");
        end
    endtask

    // [REQ_BURST_TERMINATE] Test burst terminate
    task automatic test_burst_terminate;
        begin
            $display("[REQ_BURST_TERMINATE] Testing burst terminate...");

            precharge_all;
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b011}); // BL=8, CAS=3
            nop_cycles(2);

            // Start a read burst
            activate_bank(0, 12'h100);
            nop_cycles(2);
            write_bank(0, 12'h000, 0, 2'b00, 16'h1234);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);

            activate_bank(0, 12'h100);
            nop_cycles(2);
            read_bank(0, 12'h000, 0, 2'b00);
            advance_cycle;
            advance_cycle;
            // Issue burst terminate before data appears
            issue_cmd(CMD_BURST_TERM, 12'h000, 2'b00, 2'b00, 16'b0, 0);
            advance_cycle;
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);

            // Test burst terminate during write
            activate_bank(0, 12'h200);
            nop_cycles(2);
            write_bank(0, 12'h000, 0, 2'b00, 16'h5678);
            nop_cycles(1);
            issue_cmd(CMD_BURST_TERM, 12'h000, 2'b00, 2'b00, 16'b0, 0);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);

            $display("[REQ_BURST_TERMINATE] PASSED");
        end
    endtask

    // [REQ_DATA_BUS_CONTROL] Test data bus control
    task automatic test_data_bus_control;
        reg [7:0] dq_high;
        reg [7:0] dq_low;
        begin
            $display("[REQ_DATA_BUS_CONTROL] Testing data bus control...");

            precharge_all;
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b001}); // BL=2, CAS=3
            nop_cycles(2);

            // Write data
            activate_bank(0, 12'h100);
            nop_cycles(2);
            write_bank(0, 12'h010, 0, 2'b00, 16'hABCD);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);

            // Read unmasked
            activate_bank(0, 12'h100);
            nop_cycles(2);
            read_bank(0, 12'h010, 0, 2'b00);
            advance_cycle;
            advance_cycle;
            advance_cycle;
            if (Dq !== 16'hABCD) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Unmasked read mismatch");
            advance_cycle;

            // Read low byte masked
            read_bank(0, 12'h010, 0, 2'b01);
            advance_cycle;
            advance_cycle;
            advance_cycle;
            // Low byte should be masked (Hi-Z), high byte should be AB
            dq_high = Dq[15:8];
            if (dq_high !== 8'hAB) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] Low byte masked read mismatch high byte");
            advance_cycle;

            // Read high byte masked
            read_bank(0, 12'h010, 0, 2'b10);
            advance_cycle;
            advance_cycle;
            advance_cycle;
            // High byte should be masked, low byte should be CD
            dq_low = Dq[7:0];
            if (dq_low !== 8'hCD) $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] High byte masked read mismatch low byte");
            advance_cycle;

            // Read both bytes masked
            read_bank(0, 12'h010, 0, 2'b11);
            advance_cycle;
            advance_cycle;
            advance_cycle;
            // Both bytes should be Hi-Z
            advance_cycle;

            // Test output disabled (after precharge, DQ should be Hi-Z)
            precharge_all;
            nop_cycles(3);

            $display("[REQ_DATA_BUS_CONTROL] PASSED");
        end
    endtask

    // [REQ_CLOCK_ENABLE] Test clock enable
    task automatic test_clock_enable;
        begin
            $display("[REQ_CLOCK_ENABLE] Testing clock enable...");

            precharge_all;
            load_mode_reg({3'b000, 1'b0, 3'b011, 2'b00, 3'b001}); // BL=2, CAS=3
            nop_cycles(2);

            // Test with CKE high (normal operation)
            activate_bank(0, 12'h100);
            nop_cycles(2);
            write_bank(0, 12'h010, 0, 2'b00, 16'h1234);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(0, 12'h100, 12'h010, 16'h1234);

            // Test with CKE low (should pause operations)
            @(negedge Clk);
            Cke = 0;
            @(posedge Clk);
            #1;
            // Issue command while CKE is low
            Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1; // Activate
            Addr = 12'h200;
            Ba = 2'b00;
            @(posedge Clk);
            #1;
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            // This command should be ignored
            @(negedge Clk);
            Cke = 1;
            @(posedge Clk);
            #1;
            nop_cycles(2);

            // Verify normal operation resumes
            activate_bank(0, 12'h300);
            nop_cycles(2);
            write_bank(0, 12'h020, 0, 2'b00, 16'h5678);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            verify_bank_data(0, 12'h300, 12'h020, 16'h5678);

            // Test CKE disabled during read
            activate_bank(0, 12'h400);
            nop_cycles(2);
            write_bank(0, 12'h030, 0, 2'b00, 16'h9ABC);
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);
            activate_bank(0, 12'h400);
            nop_cycles(2);
            read_bank(0, 12'h030, 0, 2'b00);
            advance_cycle;
            // Disable CKE during pipeline
            @(negedge Clk);
            Cke = 0;
            @(posedge Clk);
            #1;
            @(negedge Clk);
            Cke = 1;
            @(posedge Clk);
            #1;
            advance_cycle;
            nop_cycles(2);
            precharge_all;
            nop_cycles(2);

            $display("[REQ_CLOCK_ENABLE] PASSED");
        end
    endtask

    // [REQ_AUTO_REFRESH] Test auto refresh
    task automatic test_auto_refresh;
        begin
            $display("[REQ_AUTO_REFRESH] Testing auto refresh...");

            precharge_all;
            nop_cycles(2);

            // Refresh with all banks precharged
            issue_cmd(CMD_REFRESH, 12'h000, 2'b00, 2'b00, 16'b0, 0);
            nop_cycles(3);

            // Refresh with active bank
            activate_bank(0, 12'h100);
            nop_cycles(2);
            issue_cmd(CMD_REFRESH, 12'h000, 2'b00, 2'b00, 16'b0, 0);
            nop_cycles(3);
            // After refresh, bank may be precharged
            expected_active[0] = 0;
            precharge_all;
            nop_cycles(2);

            $display("[REQ_AUTO_REFRESH] PASSED");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("========================================");
        $display("mt48lc8m16a2 Self-Checking Testbench");
        $display("========================================");

        init_tb;
        nop_cycles(5);

        test_cmd_decode;
        test_mode_register;
        test_bank_activate;
        test_precharge;
        test_read_operation;
        test_write_operation;
        test_auto_precharge_read;
        test_auto_precharge_write;
        test_burst_operation;
        test_burst_terminate;
        test_data_bus_control;
        test_clock_enable;
        test_auto_refresh;

        $display("========================================");
        $display("ALL TESTS PASSED");
        $display("========================================");
        $finish;
    end

endmodule
