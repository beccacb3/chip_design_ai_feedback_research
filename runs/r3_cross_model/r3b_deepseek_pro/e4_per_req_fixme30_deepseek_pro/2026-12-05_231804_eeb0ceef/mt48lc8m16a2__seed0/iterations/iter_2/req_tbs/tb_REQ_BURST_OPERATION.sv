// Testbench for REQ_BURST_OPERATION
// Verifies burst operations: sequential, interleaved, all burst lengths (1,2,4,8)
// and write/read burst termination.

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

    // Testbench control
    reg  [DATA_BITS-1:0] Dq_drive;
    reg                  Dq_oe;
    wire [DATA_BITS-1:0] Dq_read;

    // Weak pull-down to detect Hi-Z
    assign Dq = Dq_oe ? Dq_drive : {DATA_BITS{1'bz}};
    assign Dq_read = Dq;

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

    // Timing parameters (in clock cycles at 10ns period)
    // tRP  = 20ns -> 2 cycles
    // tRCD = 20ns -> 2 cycles
    // tRC  = 66ns -> 7 cycles
    // tMRD = 2 cycles
    // tWR  = 15ns -> 2 cycles (tWRp), use 3 for margin
    // tRRD = 15ns -> 2 cycles
    localparam T_RP_CYCLES  = 2;
    localparam T_RCD_CYCLES = 2;
    localparam T_RC_CYCLES  = 7;
    localparam T_MRD_CYCLES = 2;
    localparam T_WR_CYCLES  = 3;
    localparam T_RRD_CYCLES = 2;

    // CAS latency used in tests
    localparam CAS_LAT = 2;

    // Command encoding
    localparam CMD_NOP          = 4'b0111;
    localparam CMD_ACTIVE       = 4'b0011;
    localparam CMD_READ         = 4'b0101;
    localparam CMD_WRITE        = 4'b0100;
    localparam CMD_PRECHARGE    = 4'b0010;
    localparam CMD_AUTO_REFRESH = 4'b0001;
    localparam CMD_LOAD_MODE    = 4'b0000;

    // Mode register encoding helpers
    function [ADDR_BITS-1:0] make_mode_reg(input [2:0] burst_len, input burst_type, input [2:0] cas_lat);
        reg [2:0] bl;
        begin
            case(burst_len)
                1: bl = 3'b000;
                2: bl = 3'b001;
                4: bl = 3'b010;
                8: bl = 3'b011;
                default: bl = 3'b000;
            endcase
            make_mode_reg = {7'b0, 1'b0, burst_type, 2'b00, bl, cas_lat};
        end
    endfunction

    // Task: issue command
    task issue_cmd(input [3:0] cmd, input [ADDR_BITS-1:0] addr, input [1:0] bank, input cke_val);
        begin
            Cke   <= cke_val;
            Cs_n  <= cmd[3];
            Ras_n <= cmd[2];
            Cas_n <= cmd[1];
            We_n  <= cmd[0];
            Addr  <= addr;
            Ba    <= bank;
        end
    endtask

    // Task: NOP
    task nop(input cke_val = 1'b1);
        issue_cmd(CMD_NOP, 0, 0, cke_val);
    endtask

    // Task: Precharge all banks
    task precharge_all();
        issue_cmd(CMD_PRECHARGE, {1'b1, {(ADDR_BITS-1){1'b0}}}, 2'b00, 1'b1);
    endtask

    // Task: Precharge specific bank
    task precharge_bank(input [1:0] bank);
        issue_cmd(CMD_PRECHARGE, {1'b0, {(ADDR_BITS-1){1'b0}}}, bank, 1'b1);
    endtask

    // Task: Activate
    task activate(input [1:0] bank, input [ADDR_BITS-1:0] row);
        issue_cmd(CMD_ACTIVE, row, bank, 1'b1);
    endtask

    // Task: Load Mode Register
    task load_mode(input [ADDR_BITS-1:0] mode_val);
        issue_cmd(CMD_LOAD_MODE, mode_val, 2'b00, 1'b1);
    endtask

    // Task: Read command
    task read_cmd(input [1:0] bank, input [COL_BITS-1:0] col, input auto_precharge);
        issue_cmd(CMD_READ, {auto_precharge, 2'b00, col}, bank, 1'b1);
    endtask

    // Task: Write command
    task write_cmd(input [1:0] bank, input [COL_BITS-1:0] col, input auto_precharge);
        issue_cmd(CMD_WRITE, {auto_precharge, 2'b00, col}, bank, 1'b1);
    endtask

    // Task: Auto Refresh
    task auto_refresh();
        issue_cmd(CMD_AUTO_REFRESH, 0, 0, 1'b1);
    endtask

    // Task: wait cycles
    task wait_cycles(input integer n);
        integer i;
        for(i = 0; i < n; i = i + 1) begin
            @(posedge Clk);
            nop();
        end
    endtask

    // Task: initialize DUT
    task init_dut();
        integer i;
        begin
            Clk    = 0;
            Cke    = 1'b1;
            Cs_n   = 1'b1;
            Ras_n  = 1'b1;
            Cas_n  = 1'b1;
            We_n   = 1'b1;
            Addr   = 0;
            Ba     = 0;
            Dqm    = 2'b00;
            Dq_oe  = 1'b0;
            Dq_drive = 0;

            // Power-up sequence: wait 200us (simplified to 200ns for simulation)
            repeat(20) @(posedge Clk);

            // Issue NOP with CKE high for several cycles to stabilize
            repeat(5) begin
                @(posedge Clk);
                nop(1'b1);
            end

            // Precharge all banks
            precharge_all();
            @(posedge Clk);
            nop();
            // Wait tRP before next command
            wait_cycles(T_RP_CYCLES);

            // First auto-refresh
            auto_refresh();
            @(posedge Clk);
            nop();
            // Wait tRC before next command
            wait_cycles(T_RC_CYCLES);

            // Second auto-refresh
            auto_refresh();
            @(posedge Clk);
            nop();
            // Wait tRC before load mode register
            wait_cycles(T_RC_CYCLES);

            // Load mode register: CAS latency 2, sequential burst, burst length = 1
            load_mode(make_mode_reg(1, 1'b0, 3'b010));
            @(posedge Clk);
            nop();
            // Wait tMRD before next command
            wait_cycles(T_MRD_CYCLES);
        end
    endtask

    // Task: write data with DQM
    task write_data(input [DATA_BITS-1:0] data, input [1:0] dqm_val);
        Dq_drive <= data;
        Dqm      <= dqm_val;
        Dq_oe    <= 1'b1;
    endtask

    // Task: release Dq
    task release_dq();
        Dq_oe <= 1'b0;
        Dqm   <= 2'b00;
    endtask

    // Task: configure mode register and verify burst operation
    task test_burst_config(
        input [2:0] burst_len,
        input burst_type,
        input [2:0] cas_lat,
        input [1:0] bank,
        input [ADDR_BITS-1:0] row,
        input [COL_BITS-1:0] start_col,
        input [DATA_BITS-1:0] base_data,
        input is_write
    );
        integer i;
        reg [DATA_BITS-1:0] expected_data;
        reg [COL_BITS-1:0]  current_col;
        integer             bl_int;
        reg [DATA_BITS-1:0] write_data_val;
        reg [DATA_BITS-1:0] captured_data;
        integer             cas_lat_int;

        begin
            // Determine burst length integer
            case(burst_len)
                1: bl_int = 1;
                2: bl_int = 2;
                4: bl_int = 4;
                8: bl_int = 8;
                default: bl_int = 1;
            endcase

            cas_lat_int = cas_lat;

            // Load mode register with desired burst config
            load_mode(make_mode_reg(burst_len, burst_type, cas_lat));
            @(posedge Clk);
            nop();
            // Wait tMRD + tRC before activate
            wait_cycles(T_MRD_CYCLES + T_RC_CYCLES);

            // Activate bank
            activate(bank, row);
            @(posedge Clk);
            nop();
            // Wait tRCD
            wait_cycles(T_RCD_CYCLES);

            if(is_write) begin
                // Issue write command
                write_cmd(bank, start_col, 1'b0);
                @(posedge Clk);
                nop();

                // Drive write data for burst length cycles
                current_col = start_col;
                for(i = 0; i < bl_int; i = i + 1) begin
                    write_data_val = base_data + i;
                    write_data(write_data_val, 2'b00);
                    @(posedge Clk);
                    nop();
                    // Update expected column for sequential/interleaved
                    if(burst_type == 1'b0) begin
                        current_col = current_col + 1;
                    end else begin
                        current_col = start_col ^ (i + 1);
                    end
                end
                release_dq();

                // Wait tWR (write recovery) before precharge
                // tWR is measured from last data cycle
                wait_cycles(T_WR_CYCLES);

                // Precharge
                precharge_bank(bank);
                @(posedge Clk);
                nop();
                // Wait tRP
                wait_cycles(T_RP_CYCLES);

                // Now read back and verify
                activate(bank, row);
                @(posedge Clk);
                nop();
                wait_cycles(T_RCD_CYCLES);

                read_cmd(bank, start_col, 1'b0);
                @(posedge Clk);
                nop();

                // Wait CAS latency cycles before first data appears
                // Data appears on the rising edge after CAS_LAT cycles from read command
                for(i = 0; i < cas_lat_int - 1; i = i + 1) begin
                    @(posedge Clk);
                    nop();
                end

                // Read burst data
                current_col = start_col;
                for(i = 0; i < bl_int; i = i + 1) begin
                    expected_data = base_data + i;
                    captured_data = Dq_read;
                    if(captured_data !== expected_data) begin
                        $fatal(1, "FAIL: [REQ_BURST_OPERATION] Write/Read burst verify failed. Burst len=%0d, type=%s, index=%0d. Expected %h, got %h",
                               bl_int, burst_type ? "interleaved" : "sequential", i, expected_data, captured_data);
                    end
                    if(i < bl_int - 1) begin
                        @(posedge Clk);
                        nop();
                    end
                    if(burst_type == 1'b0) begin
                        current_col = current_col + 1;
                    end else begin
                        current_col = start_col ^ (i + 1);
                    end
                end

                // After burst, Dq should be Hi-Z (no more data)
                @(posedge Clk);
                nop();

                precharge_bank(bank);
                @(posedge Clk);
                nop();
                wait_cycles(T_RP_CYCLES);

            end else begin
                // Read burst test
                // Issue read command
                read_cmd(bank, start_col, 1'b0);
                @(posedge Clk);
                nop();

                // Wait CAS latency cycles before first data appears
                for(i = 0; i < cas_lat_int - 1; i = i + 1) begin
                    @(posedge Clk);
                    nop();
                end

                // Read burst data
                current_col = start_col;
                for(i = 0; i < bl_int; i = i + 1) begin
                    expected_data = base_data + i;
                    captured_data = Dq_read;
                    if(captured_data !== expected_data) begin
                        $fatal(1, "FAIL: [REQ_BURST_OPERATION] Read burst verify failed. Burst len=%0d, type=%s, index=%0d. Expected %h, got %h",
                               bl_int, burst_type ? "interleaved" : "sequential", i, expected_data, captured_data);
                    end
                    if(i < bl_int - 1) begin
                        @(posedge Clk);
                        nop();
                    end
                    if(burst_type == 1'b0) begin
                        current_col = current_col + 1;
                    end else begin
                        current_col = start_col ^ (i + 1);
                    end
                end

                // After burst, Dq should be Hi-Z
                @(posedge Clk);
                nop();

                precharge_bank(bank);
                @(posedge Clk);
                nop();
                wait_cycles(T_RP_CYCLES);
            end
        end
    endtask

    // Task: preload memory with data for read burst tests
    task preload_memory(
        input [1:0] bank,
        input [ADDR_BITS-1:0] row,
        input [COL_BITS-1:0] start_col,
        input [DATA_BITS-1:0] base_data,
        input [2:0] burst_len,
        input burst_type
    );
        integer i;
        integer bl_int;
        reg [COL_BITS-1:0] current_col;
        begin
            case(burst_len)
                1: bl_int = 1;
                2: bl_int = 2;
                4: bl_int = 4;
                8: bl_int = 8;
                default: bl_int = 1;
            endcase

            // Activate
            activate(bank, row);
            @(posedge Clk);
            nop();
            wait_cycles(T_RCD_CYCLES);

            // Write burst
            write_cmd(bank, start_col, 1'b0);
            @(posedge Clk);
            nop();

            current_col = start_col;
            for(i = 0; i < bl_int; i = i + 1) begin
                write_data(base_data + i, 2'b00);
                @(posedge Clk);
                nop();
                if(burst_type == 1'b0) begin
                    current_col = current_col + 1;
                end else begin
                    current_col = start_col ^ (i + 1);
                end
            end
            release_dq();
            // Wait tWR after last data cycle
            wait_cycles(T_WR_CYCLES);
            precharge_bank(bank);
            @(posedge Clk);
            nop();
            wait_cycles(T_RP_CYCLES);
        end
    endtask

    // Task: verify Dq is Hi-Z (not actively driven)
    task check_dq_hiz();
        reg [DATA_BITS-1:0] dq_val;
        begin
            dq_val = Dq_read;
            // When DUT is not driving, Dq should be high-impedance
            // In simulation, this appears as 'z' bits
            if(dq_val !== {DATA_BITS{1'bz}}) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] Dq not Hi-Z after burst termination. Got %h", dq_val);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        init_dut();

        $display("Starting REQ_BURST_OPERATION tests...");

        // Test burst length 1, sequential
        $display("Test: Burst Length 1, Sequential, Write then Read");
        test_burst_config(1, 1'b0, 3'b010, 2'b00, 12'h100, 9'h000, 16'hA000, 1'b1);

        // Test burst length 1, interleaved
        $display("Test: Burst Length 1, Interleaved, Write then Read");
        test_burst_config(1, 1'b1, 3'b010, 2'b01, 12'h200, 9'h010, 16'hB000, 1'b1);

        // Test burst length 2, sequential
        $display("Test: Burst Length 2, Sequential, Write then Read");
        test_burst_config(2, 1'b0, 3'b010, 2'b10, 12'h300, 9'h020, 16'hC000, 1'b1);

        // Test burst length 2, interleaved
        $display("Test: Burst Length 2, Interleaved, Write then Read");
        test_burst_config(2, 1'b1, 3'b010, 2'b11, 12'h400, 9'h030, 16'hD000, 1'b1);

        // Test burst length 4, sequential
        $display("Test: Burst Length 4, Sequential, Write then Read");
        test_burst_config(4, 1'b0, 3'b010, 2'b00, 12'h500, 9'h040, 16'hE000, 1'b1);

        // Test burst length 4, interleaved
        $display("Test: Burst Length 4, Interleaved, Write then Read");
        test_burst_config(4, 1'b1, 3'b010, 2'b01, 12'h600, 9'h050, 16'hF000, 1'b1);

        // Test burst length 8, sequential
        $display("Test: Burst Length 8, Sequential, Write then Read");
        test_burst_config(8, 1'b0, 3'b010, 2'b10, 12'h700, 9'h060, 16'h1000, 1'b1);

        // Test burst length 8, interleaved
        $display("Test: Burst Length 8, Interleaved, Write then Read");
        test_burst_config(8, 1'b1, 3'b010, 2'b11, 12'h800, 9'h070, 16'h2000, 1'b1);

        // Additional read-only burst tests (preload then read)
        $display("Test: Read Burst Length 1, Sequential");
        preload_memory(2'b00, 12'h900, 9'h080, 16'h3000, 1, 1'b0);
        test_burst_config(1, 1'b0, 3'b010, 2'b00, 12'h900, 9'h080, 16'h3000, 1'b0);

        $display("Test: Read Burst Length 2, Interleaved");
        preload_memory(2'b01, 12'hA00, 9'h090, 16'h4000, 2, 1'b1);
        test_burst_config(2, 1'b1, 3'b010, 2'b01, 12'hA00, 9'h090, 16'h4000, 1'b0);

        $display("Test: Read Burst Length 4, Sequential");
        preload_memory(2'b10, 12'hB00, 9'h0A0, 16'h5000, 4, 1'b0);
        test_burst_config(4, 1'b0, 3'b010, 2'b10, 12'hB00, 9'h0A0, 16'h5000, 1'b0);

        $display("Test: Read Burst Length 8, Interleaved");
        preload_memory(2'b11, 12'hC00, 9'h0B0, 16'h6000, 8, 1'b1);
        test_burst_config(8, 1'b1, 3'b010, 2'b11, 12'hC00, 9'h0B0, 16'h6000, 1'b0);

        // Test burst counter termination: after burst, no extra data
        $display("Test: Burst termination check (no extra data after burst)");
        begin
            reg [DATA_BITS-1:0] captured;
            // Preload and read burst length 1, then check next cycle Dq is Hi-Z
            preload_memory(2'b00, 12'hD00, 9'h0C0, 16'h7000, 1, 1'b0);
            // Activate and read
            activate(2'b00, 12'hD00);
            @(posedge Clk);
            nop();
            wait_cycles(T_RCD_CYCLES);
            read_cmd(2'b00, 9'h0C0, 1'b0);
            @(posedge Clk);
            nop();
            // Wait CAS latency cycles
            @(posedge Clk); // CAS latency 2: second cycle after read
            nop();
            // Data should be 16'h7000
            captured = Dq_read;
            if(captured !== 16'h7000) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] Burst termination: expected 16'h7000, got %h", captured);
            end
            // Next cycle, Dq should be Hi-Z
            @(posedge Clk);
            nop();
            check_dq_hiz();
            precharge_bank(2'b00);
            @(posedge Clk);
            nop();
            wait_cycles(T_RP_CYCLES);
        end

        // Test write burst single location (burst length 1) with DQM masking
        $display("Test: Write burst single location with DQM masking");
        begin
            reg [DATA_BITS-1:0] readback_data;
            reg [7:0] upper_byte;
            reg [7:0] lower_byte;
            // Load mode: burst length 1
            load_mode(make_mode_reg(1, 1'b0, 3'b010));
            @(posedge Clk);
            nop();
            wait_cycles(T_MRD_CYCLES + T_RC_CYCLES);

            // Activate
            activate(2'b00, 12'hE00);
            @(posedge Clk);
            nop();
            wait_cycles(T_RCD_CYCLES);

            // Write full data first to establish known state
            write_cmd(2'b00, 9'h0D0, 1'b0);
            @(posedge Clk);
            nop();
            write_data(16'hABCD, 2'b00);
            @(posedge Clk);
            nop();
            release_dq();
            wait_cycles(T_WR_CYCLES);
            precharge_bank(2'b00);
            @(posedge Clk);
            nop();
            wait_cycles(T_RP_CYCLES);

            // Now write with DQM masking upper byte
            activate(2'b00, 12'hE00);
            @(posedge Clk);
            nop();
            wait_cycles(T_RCD_CYCLES);
            write_cmd(2'b00, 9'h0D0, 1'b0);
            @(posedge Clk);
            nop();
            write_data(16'h1234, 2'b10); // mask upper byte
            @(posedge Clk);
            nop();
            release_dq();
            wait_cycles(T_WR_CYCLES);
            precharge_bank(2'b00);
            @(posedge Clk);
            nop();
            wait_cycles(T_RP_CYCLES);

            // Read back and verify: lower byte should be 0x34, upper byte should remain 0xAB
            activate(2'b00, 12'hE00);
            @(posedge Clk);
            nop();
            wait_cycles(T_RCD_CYCLES);
            read_cmd(2'b00, 9'h0D0, 1'b0);
            @(posedge Clk);
            nop();
            // Wait CAS latency
            @(posedge Clk); // CAS latency 2
            nop();
            readback_data = Dq_read;
            upper_byte = readback_data[15:8];
            lower_byte = readback_data[7:0];
            // Expected: upper byte from original (AB), lower byte from masked write (34)
            if(upper_byte !== 8'hAB) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] DQM mask test: upper byte not preserved. Expected AB, got %h", upper_byte);
            end
            if(lower_byte !== 8'h34) begin
                $fatal(1, "FAIL: [REQ_BURST_OPERATION] DQM mask test: lower byte mismatch. Expected 34, got %h", lower_byte);
            end
            precharge_bank(2'b00);
            @(posedge Clk);
            nop();
            wait_cycles(T_RP_CYCLES);
        end

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_BURST_OPERATION]");
        $finish;
    end

endmodule
