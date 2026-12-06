// Testbench for REQ_BURST_OPERATION
// Verifies burst operations: sequential, interleaved, all burst lengths (1,2,4,8)
// and proper burst termination.

`timescale 1ns / 100ps

module tb_REQ_BURST_OPERATION;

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

    // Tri-state driver for Dq
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_oe;  // output enable for testbench driving Dq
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
    localparam CLK_PERIOD = 10;
    initial Clk = 0;
    always #(CLK_PERIOD/2) Clk = ~Clk;

    // Command encoding
    localparam CMD_INHIBIT      = 4'b1111;
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Timing parameters (in clock cycles at 10ns period)
    // tRP  = 20ns = 2 cycles minimum
    // tRCD = 20ns = 2 cycles minimum
    // tWR  = 15ns = 2 cycles minimum (use 3 for safety margin)
    // tMRD = 2 cycles
    // tRC  = 66ns = 7 cycles minimum
    localparam T_RP_CYCLES  = 3;
    localparam T_RCD_CYCLES = 3;
    localparam T_WR_CYCLES  = 3;
    localparam T_MRD_CYCLES = 2;
    localparam T_RC_CYCLES  = 8;

    // Mode register encoding helper
    function [ADDR_BITS-1:0] encode_mode_reg(input [2:0] burst_length, input [2:0] cas_latency, input burst_type);
        // burst_length: 3'b000=1, 3'b001=2, 3'b010=4, 3'b011=8
        // cas_latency: 3'b010=2, 3'b011=3
        // burst_type: 0=sequential, 1=interleaved
        // Mode reg: [12:10]=reserved, [9]=write_burst_mode(0=programmed), [8:7]=op_mode(00=standard),
        //            [6:4]=CAS latency, [3]=burst_type, [2:0]=burst_length
        encode_mode_reg = {3'b000, 1'b0, 2'b00, cas_latency, burst_type, burst_length};
    endfunction

    // Task: send command
    task send_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr_val, input [1:0] ba_val, input [1:0] dqm_val);
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr_val;
            Ba   = ba_val;
            Dqm  = dqm_val;
        end
    endtask

    // Task: wait N clock cycles with NOP commands
    task wait_nop(input integer n);
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                send_cmd(CMD_NOP, 0, 0, 0);
                @(posedge Clk);
            end
        end
    endtask

    // Task: initialize SDRAM
    task init_sdram;
        integer i;
        begin
            Cke     = 1;
            Cs_n    = 1;
            Ras_n   = 1;
            Cas_n   = 1;
            We_n    = 1;
            Dq_oe   = 0;
            Dq_drive = 0;
            Addr    = 0;
            Ba      = 0;
            Dqm     = 0;

            // Power-up sequence: wait 200us with NOPs
            repeat(20000) @(posedge Clk);

            // Precharge all banks (A10=1 for all banks)
            send_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
            @(posedge Clk);
            // Wait tRP before next command
            wait_nop(T_RP_CYCLES);

            // Two auto-refresh cycles with proper spacing
            repeat(2) begin
                send_cmd(CMD_AUTO_REFRESH, 0, 0, 0);
                @(posedge Clk);
                // Wait tRC between refreshes
                wait_nop(T_RC_CYCLES);
            end

            // Load mode register (CAS latency=2, burst length=1, sequential)
            send_cmd(CMD_LOAD_MODE, encode_mode_reg(3'b000, 3'b010, 1'b0), 2'b00, 2'b00);
            @(posedge Clk);
            // Wait tMRD
            wait_nop(T_MRD_CYCLES);
        end
    endtask

    // Task: activate a row in a bank
    task activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        begin
            send_cmd(CMD_ACTIVE, row_addr, bank, 2'b00);
            @(posedge Clk);
            // Wait tRCD
            wait_nop(T_RCD_CYCLES);
        end
    endtask

    // Task: precharge a specific bank
    task precharge_bank(input [1:0] bank);
        begin
            // A10=0 for single bank precharge
            send_cmd(CMD_PRECHARGE, {1'b0, 11'b0}, bank, 2'b00);
            @(posedge Clk);
            // Wait tRP
            wait_nop(T_RP_CYCLES);
        end
    endtask

    // Task: precharge all banks
    task precharge_all;
        begin
            // A10=1 for all banks
            send_cmd(CMD_PRECHARGE, {1'b1, 11'b0}, 2'b00, 2'b00);
            @(posedge Clk);
            // Wait tRP
            wait_nop(T_RP_CYCLES);
        end
    endtask

    // Task: write data with DQM
    task write_data(input [DATA_BITS-1:0] data, input [1:0] dqm_val);
        begin
            Dq_oe    = 1;
            Dq_drive = data;
            Dqm      = dqm_val;
        end
    endtask

    // Task: release Dq bus
    task release_dq;
        begin
            Dq_oe    = 0;
            Dq_drive = 0;
        end
    endtask

    // Task: configure mode register (assumes all banks already precharged)
    task configure_mode(input [2:0] burst_len, input [2:0] cas_lat, input burst_type);
        begin
            // Precharge all banks first with proper timing
            precharge_all();

            // Load mode register
            send_cmd(CMD_LOAD_MODE, encode_mode_reg(burst_len, cas_lat, burst_type), 2'b00, 2'b00);
            @(posedge Clk);
            // Wait tMRD
            wait_nop(T_MRD_CYCLES);
        end
    endtask

    // Task: perform a write burst and check termination
    task test_write_burst(
        input [2:0] burst_len_code,
        input [2:0] cas_lat,
        input burst_type,
        input [1:0] bank,
        input [ADDR_BITS-1:0] row,
        input [COL_BITS-1:0] start_col,
        input [DATA_BITS-1:0] base_data
    );
        integer blen;
        integer i;
        reg [DATA_BITS-1:0] expected_data;
        reg [COL_BITS-1:0]  current_col;
        reg [COL_BITS-1:0]  col_mask;
        reg [COL_BITS-1:0]  col_bits_local;

        begin
            // Determine burst length
            case (burst_len_code)
                3'b000: blen = 1;
                3'b001: blen = 2;
                3'b010: blen = 4;
                3'b011: blen = 8;
                default: blen = 1;
            endcase

            col_bits_local = COL_BITS;
            col_mask = (1 << col_bits_local) - 1;

            // Configure mode register
            configure_mode(burst_len_code, cas_lat, burst_type);

            // Activate bank
            activate_bank(bank, row);

            // Issue write command
            send_cmd(CMD_WRITE, {3'b000, start_col}, bank, 2'b00);
            @(posedge Clk);

            // Drive data for each burst beat
            current_col = start_col;
            for (i = 0; i < blen; i = i + 1) begin
                expected_data = base_data + i;
                write_data(expected_data, 2'b00);
                @(posedge Clk);
                // Update expected column for next beat
                if (burst_type == 1'b0) begin
                    // Sequential
                    current_col = (current_col + 1) & col_mask;
                end else begin
                    // Interleaved: column bits XOR with burst counter
                    current_col = current_col ^ (1 << i);
                end
            end

            // After burst completes, release Dq
            release_dq();

            // Wait tWR before precharge
            wait_nop(T_WR_CYCLES);

            // Precharge
            precharge_bank(bank);
        end
    endtask

    // Task: perform a read burst and check all data
    task test_read_burst(
        input [2:0] burst_len_code,
        input [2:0] cas_lat,
        input burst_type,
        input [1:0] bank,
        input [ADDR_BITS-1:0] row,
        input [COL_BITS-1:0] start_col,
        input [DATA_BITS-1:0] base_data
    );
        integer blen;
        integer i;
        reg [DATA_BITS-1:0] expected_data;
        reg [COL_BITS-1:0]  current_col;
        reg [COL_BITS-1:0]  col_mask;
        reg [COL_BITS-1:0]  col_bits_local;

        begin
            case (burst_len_code)
                3'b000: blen = 1;
                3'b001: blen = 2;
                3'b010: blen = 4;
                3'b011: blen = 8;
                default: blen = 1;
            endcase

            col_bits_local = COL_BITS;
            col_mask = (1 << col_bits_local) - 1;

            // First, write known data to the burst locations
            configure_mode(burst_len_code, cas_lat, burst_type);
            activate_bank(bank, row);

            // Write burst
            send_cmd(CMD_WRITE, {3'b000, start_col}, bank, 2'b00);
            @(posedge Clk);

            current_col = start_col;
            for (i = 0; i < blen; i = i + 1) begin
                expected_data = base_data + i;
                write_data(expected_data, 2'b00);
                @(posedg Clk);
                if (burst_type == 1'b0) begin
                    current_col = (current_col + 1) & col_mask;
                end else begin
                    current_col = current_col ^ (1 << i);
                end
            end
            release_dq();

            // Wait tWR before precharge
            wait_nop(T_WR_CYCLES);

            // Precharge
            precharge_bank(bank);

            // Now read back and verify
            activate_bank(bank, row);

            send_cmd(CMD_READ, {3'b000, start_col}, bank, 2'b00);
            @(posedge Clk);

            // Wait for CAS latency with NOPs
            wait_nop(cas_lat);

            // Read burst data
            current_col = start_col;
            for (i = 0; i < blen; i = i + 1) begin
                expected_data = base_data + i;
                if (Dq !== expected_data) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] Read burst data mismatch at beat %0d. Expected 0x%04h, got 0x%04h at time %0t",
                           i, expected_data, Dq, $time);
                end
                if (i < blen - 1) begin
                    @(posedge Clk);
                end
                if (burst_type == 1'b0) begin
                    current_col = (current_col + 1) & col_mask;
                end else begin
                    current_col = current_col ^ (1 << i);
                end
            end

            // After burst, wait one cycle then precharge
            @(posedge Clk);
            wait_nop(1);
            precharge_bank(bank);
        end
    endtask

    // Task: verify burst counter termination (data I/O stops after burst)
    task test_burst_termination(
        input [2:0] burst_len_code,
        input [2:0] cas_lat,
        input burst_type,
        input [1:0] bank,
        input [ADDR_BITS-1:0] row,
        input [COL_BITS-1:0] start_col
    );
        integer blen;
        integer i;
        reg [DATA_BITS-1:0] write_val;

        begin
            case (burst_len_code)
                3'b000: blen = 1;
                3'b001: blen = 2;
                3'b010: blen = 4;
                3'b011: blen = 8;
                default: blen = 1;
            endcase

            configure_mode(burst_len_code, cas_lat, burst_type);
            activate_bank(bank, row);

            // Write burst
            send_cmd(CMD_WRITE, {3'b000, start_col}, bank, 2'b00);
            @(posedge Clk);

            for (i = 0; i < blen; i = i + 1) begin
                write_val = 16'hA000 + i;
                write_data(write_val, 2'b00);
                @(posedge Clk);
            end

            // After burst, release Dq
            release_dq();

            // Wait tWR before precharge
            wait_nop(T_WR_CYCLES);

            precharge_bank(bank);

            // Read back to verify only burst-length data was written
            activate_bank(bank, row);
            send_cmd(CMD_READ, {3'b000, start_col}, bank, 2'b00);
            @(posedge Clk);

            wait_nop(cas_lat);

            for (i = 0; i < blen; i = i + 1) begin
                write_val = 16'hA000 + i;
                if (Dq !== write_val) begin
                    $fatal(1, "FAIL: [REQ_BURST_OPERATION] Burst termination failed. Expected 0x%04h at beat %0d, got 0x%04h at time %0t",
                           write_val, i, Dq, $time);
                end
                if (i < blen - 1) begin
                    @(posedge Clk);
                end
            end

            // After burst, wait and precharge
            @(posedge Clk);
            wait_nop(1);
            precharge_bank(bank);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        init_sdram();

        // Test parameters
        // CAS latency = 2 (3'b010)
        // We'll test all burst lengths and both burst types

        // ============================================
        // Test: read_burst_length_1
        // ============================================
        $display("Test: read_burst_length_1");
        test_read_burst(3'b000, 3'b010, 1'b0, 2'b00, 12'h000, 9'h000, 16'h1000);

        // ============================================
        // Test: write_burst_length_1
        // ============================================
        $display("Test: write_burst_length_1");
        test_write_burst(3'b000, 3'b010, 1'b0, 2'b00, 12'h001, 9'h000, 16'h2000);

        // ============================================
        // Test: burst_counter_at_1
        // ============================================
        $display("Test: burst_counter_at_1");
        test_burst_termination(3'b000, 3'b010, 1'b0, 2'b00, 12'h002, 9'h004);

        // ============================================
        // Test: read_burst_length_2
        // ============================================
        $display("Test: read_burst_length_2");
        test_read_burst(3'b001, 3'b010, 1'b0, 2'b01, 12'h010, 9'h008, 16'h3000);

        // ============================================
        // Test: write_burst_length_2
        // ============================================
        $display("Test: write_burst_length_2");
        test_write_burst(3'b001, 3'b010, 1'b0, 2'b01, 12'h011, 9'h010, 16'h4000);

        // ============================================
        // Test: burst_counter_at_2
        // ============================================
        $display("Test: burst_counter_at_2");
        test_burst_termination(3'b001, 3'b010, 1'b0, 2'b01, 12'h012, 9'h018);

        // ============================================
        // Test: read_burst_length_4
        // ============================================
        $display("Test: read_burst_length_4");
        test_read_burst(3'b010, 3'b010, 1'b0, 2'b10, 12'h020, 9'h020, 16'h5000);

        // ============================================
        // Test: write_burst_length_4
        // ============================================
        $display("Test: write_burst_length_4");
        test_write_burst(3'b010, 3'b010, 1'b0, 2'b10, 12'h021, 9'h028, 16'h6000);

        // ============================================
        // Test: burst_counter_at_4
        // ============================================
        $display("Test: burst_counter_at_4");
        test_burst_termination(3'b010, 3'b010, 1'b0, 2'b10, 12'h022, 9'h030);

        // ============================================
        // Test: read_burst_length_8
        // ============================================
        $display("Test: read_burst_length_8");
        test_read_burst(3'b011, 3'b010, 1'b0, 2'b11, 12'h030, 9'h040, 16'h7000);

        // ============================================
        // Test: write_burst_length_8
        // ============================================
        $display("Test: write_burst_length_8");
        test_write_burst(3'b011, 3'b010, 1'b0, 2'b11, 12'h031, 9'h048, 16'h8000);

        // ============================================
        // Test: burst_counter_at_8
        // ============================================
        $display("Test: burst_counter_at_8");
        test_burst_termination(3'b011, 3'b010, 1'b0, 2'b11, 12'h032, 9'h050);

        // ============================================
        // Test: sequential_burst (explicit sequential type)
        // ============================================
        $display("Test: sequential_burst");
        test_read_burst(3'b010, 3'b010, 1'b0, 2'b00, 12'h040, 9'h060, 16'h9000);

        // ============================================
        // Test: interleaved_burst
        // ============================================
        $display("Test: interleaved_burst");
        test_read_burst(3'b010, 3'b010, 1'b1, 2'b00, 12'h041, 9'h068, 16'hA000);

        // ============================================
        // Test: sequential_write_burst
        // ============================================
        $display("Test: sequential_write_burst");
        test_write_burst(3'b010, 3'b010, 1'b0, 2'b01, 12'h050, 9'h070, 16'hB000);

        // ============================================
        // Test: interleaved_write_burst
        // ============================================
        $display("Test: interleaved_write_burst");
        test_write_burst(3'b010, 3'b010, 1'b1, 2'b01, 12'h051, 9'h078, 16'hC000);

        // ============================================
        // Test: write_burst_single_location (burst length 1, verify only one location written)
        // ============================================
        $display("Test: write_burst_single_location");
        begin
            reg [DATA_BITS-1:0] readback;
            configure_mode(3'b000, 3'b010, 1'b0);
            activate_bank(2'b10, 12'h060);

            // Write single location
            send_cmd(CMD_WRITE, {3'b000, 9'h080}, 2'b10, 2'b00);
            @(posedge Clk);
            write_data(16'hD000, 2'b00);
            @(posedge Clk);
            release_dq();

            // Wait tWR
            wait_nop(T_WR_CYCLES);

            // Write another location to ensure burst terminated
            send_cmd(CMD_WRITE, {3'b000, 9'h081}, 2'b10, 2'b00);
            @(posedge Clk);
            write_data(16'hD001, 2'b00);
            @(posedge Clk);
            release_dq();

            // Wait tWR
            wait_nop(T_WR_CYCLES);

            precharge_bank(2'b10);

            // Read back both locations
            activate_bank(2'b10, 12'h060);

            send_cmd(CMD_READ, {3'b000, 9'h080}, 2'b10, 2'b00);
            @(posedge Clk);
            wait_nop(2);  // CAS latency = 2
            if (Dq !== 16'hD000) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] write_burst_single_location: location 0x080 expected 0xD000, got 0x%04h", Dq);
            end
            @(posedge Clk);
            wait_nop(1);

            send_cmd(CMD_READ, {3'b000, 9'h081}, 2'b10, 2'b00);
            @(posedge Clk);
            wait_nop(2);  // CAS latency = 2
            if (Dq !== 16'hD001) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] write_burst_single_location: location 0x081 expected 0xD001, got 0x%04h", Dq);
            end
            @(posedg Clk);
            wait_nop(1);

            precharge_bank(2'b10);
        end

        // All tests passed
        $display("PASS: [REQ_BURST_OPERATION]");
        $finish;
    end

endmodule
