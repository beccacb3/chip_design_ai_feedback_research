module tb_REQ_MODE_REGISTER_CONFIG;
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
        .Cas_n(Cas_n),
        .Ras_n(Ras_n),
        .We_n(We_n),
        .Cs_n(Cs_n),
        .Dqm(Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    typedef enum logic [3:0] {
        CMD_LOAD_MODE_REG = 4'b0000,
        CMD_AUTO_REFRESH  = 4'b0001,
        CMD_PRECHARGE     = 4'b0010,
        CMD_ACTIVATE      = 4'b0011,
        CMD_WRITE         = 4'b0100,
        CMD_READ          = 4'b0101,
        CMD_NOP           = 4'b0111
    } sdram_cmd_t;

    // Task: drive command on next posedge, then return to NOP
    task automatic issue_cmd(input sdram_cmd_t cmd, input [1:0] bank, input [ADDR_BITS-1:0] addr);
        @(negedge Clk);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Ba   = bank;
        Addr = addr;
        @(negedge Clk);
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
        Ba   = 2'b00;
        Addr = {ADDR_BITS{1'b0}};
    endtask

    // Task: SDRAM initialization sequence (correct order per JEDEC spec)
    task automatic sdram_init();
        // Apply NOP with CKE high for 200us (scaled to 200 cycles for simulation)
        Cke = 1'b1;
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
        repeat(200) @(posedge Clk);

        // Step 1: Precharge all banks first
        issue_cmd(CMD_PRECHARGE, 2'b00, {1'b1, {(ADDR_BITS-1){1'b0}}});
        // Wait tRP (minimum 2 cycles, use 3 for safety)
        repeat(3) @(posedge Clk);

        // Step 2: Two auto-refresh cycles
        issue_cmd(CMD_AUTO_REFRESH, 2'b00, {ADDR_BITS{1'b0}});
        // Wait tRFC (minimum 8 cycles)
        repeat(8) @(posedge Clk);
        issue_cmd(CMD_AUTO_REFRESH, 2'b00, {ADDR_BITS{1'b0}});
        repeat(8) @(posedge Clk);

        // Step 3: Load mode register (now all banks are precharged)
        // This will be done by individual tests
    endtask

    // Task: precharge all banks with proper tWR wait
    task automatic precharge_all();
        // Wait tWR before precharge (tWR = 2 cycles + 1 extra for safety)
        repeat(3) @(posedge Clk);
        issue_cmd(CMD_PRECHARGE, 2'b00, {1'b1, {(ADDR_BITS-1){1'b0}}});
        // Wait tRP (minimum 2 cycles, use 3 for safety)
        repeat(3) @(posedge Clk);
    endtask

    // Task: load mode register
    task automatic load_mode_reg(input [ADDR_BITS-1:0] mode_val);
        issue_cmd(CMD_LOAD_MODE_REG, 2'b00, mode_val);
        // Wait tMRD (2 cycles minimum, use 3 for safety)
        repeat(3) @(posedge Clk);
    endtask

    // Task: activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        issue_cmd(CMD_ACTIVATE, bank, row_addr);
        // Wait tRCD (2 cycles minimum, use 3 for safety)
        repeat(3) @(posedge Clk);
    endtask

    // Task: write data with proper timing
    task automatic write_data(
        input [1:0] bank,
        input [COL_BITS-1:0] col_addr,
        input [DATA_BITS-1:0] data,
        input auto_precharge
    );
        reg [ADDR_BITS-1:0] addr_val;
        addr_val = {{(ADDR_BITS-COL_BITS-1){1'b0}}, auto_precharge, col_addr};
        Dq_oe = 1'b1;
        Dq_drive = data;
        Dqm = 2'b00;
        issue_cmd(CMD_WRITE, bank, addr_val);
        // Hold data for one cycle after write command
        @(posedge Clk);
        Dq_oe = 1'b0;
        // Wait tWR (2 cycles minimum, use 3 for safety)
        repeat(3) @(posedge Clk);
    endtask

    // Task: read command
    task automatic read_cmd(
        input [1:0] bank,
        input [COL_BITS-1:0] col_addr,
        input auto_precharge
    );
        reg [ADDR_BITS-1:0] addr_val;
        addr_val = {{(ADDR_BITS-COL_BITS-1){1'b0}}, auto_precharge, col_addr};
        Dqm = 2'b00;
        issue_cmd(CMD_READ, bank, addr_val);
    endtask

    // Task: wait for read data and sample
    task automatic wait_read_data(input int cas_latency, output [DATA_BITS-1:0] data);
        // Wait CAS latency cycles after read command
        repeat(cas_latency) @(posedge Clk);
        @(negedge Clk);
        data = Dq;
        @(posedge Clk);
    endtask

    // Helper function: build mode register value
    function automatic [ADDR_BITS-1:0] build_mode_reg(
        input [2:0] burst_length,  // 0=1, 1=2, 2=4, 3=8
        input [1:0] burst_type,    // 0=sequential, 1=interleaved
        input [2:0] cas_latency,   // 2 or 3
        input       write_burst    // 0=programmed, 1=single location
    );
        logic [ADDR_BITS-1:0] mode;
        mode = {ADDR_BITS{1'b0}};
        mode[2:0] = burst_length;
        mode[3]   = burst_type[0];
        mode[6:4] = cas_latency;
        mode[9]   = write_burst;
        return mode;
    endfunction

    // Test variables
    integer test_num;
    reg [ADDR_BITS-1:0] mode_val;
    reg [DATA_BITS-1:0] write_data_val;
    reg [DATA_BITS-1:0] read_data_val;
    reg [DATA_BITS-1:0] expected_data;
    reg [COL_BITS-1:0]  col_addr;
    reg [ADDR_BITS-1:0] row_addr;
    integer i;

    // Initialization
    initial begin
        // Initialize signals
        Clk = 0;
        Cke = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Addr = {ADDR_BITS{1'b0}};
        Ba = 2'b00;
        Dqm = 2'b00;
        Dq_oe = 1'b0;
        Dq_drive = {DATA_BITS{1'b0}};
        test_num = 0;

        // Perform SDRAM initialization sequence
        sdram_init();

        // =============================================
        // Test 1: load_mode_register_all_banks_precharged
        // =============================================
        test_num = 1;
        $display("Test %0d: load_mode_register_all_banks_precharged", test_num);
        mode_val = build_mode_reg(3'd2, 2'd0, 3'd2, 1'b0); // BL=4, CAS=2, sequential, programmed
        load_mode_reg(mode_val);
        row_addr = 12'h100;
        activate_bank(2'b00, row_addr);
        col_addr = 9'h010;
        write_data_val = 16'hABCD;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_cmd(2'b00, col_addr, 1'b0);
        wait_read_data(2, read_data_val);
        if (read_data_val !== write_data_val) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Expected 0x%04X, got 0x%04X",
                test_num, write_data_val, read_data_val);
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // ============================================
        // Test 2: burst_length_1_configured
        // ============================================
        test_num = 2;
        $display("Test %0d: burst_length_1_configured", test_num);
        mode_val = build_mode_reg(3'd0, 2'd0, 3'd2, 1'b0); // BL=1
        load_mode_reg(mode_val);
        row_addr = 12'h200;
        activate_bank(2'b00, row_addr);
        col_addr = 9'h000;
        write_data_val = 16'h1111;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_cmd(2'b00, col_addr, 1'b0);
        wait_read_data(2, read_data_val);
        if (read_data_val !== write_data_val) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Expected 0x%04X, got 0x%04X",
                test_num, write_data_val, read_data_val);
        end
        // Verify next location is NOT written (burst length 1)
        read_cmd(2'b00, col_addr + 9'd1, 1'b0);
        wait_read_data(2, read_data_val);
        if (read_data_val !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Burst length 1 wrote to adjacent location", test_num);
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // ============================================
        // Test 3: burst_length_2_configured
        // ============================================
        test_num = 3;
        $display("Test %0d: burst_length_2_configured", test_num);
        mode_val = build_mode_reg(3'd1, 2'd0, 3'd2, 1'b0); // BL=2
        load_mode_reg(mode_val);
        row_addr = 12'h300;
        activate_bank(2'b00, row_addr);
        col_addr = 9'h004;
        write_data_val = 16'h2222;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        // Second write in burst
        @(negedge Clk);
        Dq_oe = 1'b1;
        Dq_drive = 16'h3333;
        Dqm = 2'b00;
        @(negedge Clk);
        Dq_oe = 1'b0;
        repeat(3) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_cmd(2'b00, col_addr, 1'b0);
        wait_read_data(2, read_data_val);
        if (read_data_val !== 16'h2222) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: First word mismatch. Expected 0x2222, got 0x%04X",
                test_num, read_data_val);
        end
        @(posedge Clk);
        @(negedge Clk);
        read_data_val = Dq;
        if (read_data_val !== 16'h3333) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Second word mismatch. Expected 0x3333, got 0x%04X",
                test_num, read_data_val);
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // ============================================
        // Test 4: burst_length_4_configured
        // ============================================
        test_num = 4;
        $display("Test %0d: burst_length_4_configured", test_num);
        mode_val = build_mode_reg(3'd2, 2'd0, 3'd2, 1'b0); // BL=4
        load_mode_reg(mode_val);
        row_addr = 12'h400;
        activate_bank(2'b00, row_addr);
        col_addr = 9'h008;
        write_data_val = 16'h4444;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        for (i = 1; i < 4; i++) begin
            @(negedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'h4444 + i[15:0];
            Dqm = 2'b00;
            @(negedge Clk);
            Dq_oe = 1'b0;
        end
        repeat(3) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_cmd(2'b00, col_addr, 1'b0);
        for (i = 0; i < 4; i++) begin
            if (i == 0) begin
                wait_read_data(2, read_data_val);
            end else begin
                @(posedge Clk);
                @(negedge Clk);
                read_data_val = Dq;
            end
            expected_data = 16'h4444 + i[15:0];
            if (read_data_val !== expected_data) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Word %0d mismatch. Expected 0x%04X, got 0x%04X",
                    test_num, i, expected_data, read_data_val);
            end
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // =============================================
        // Test 5: burst_length_8_configured
        // ============================================
        test_num = 5;
        $display("Test %0d: burst_length_8_configured", test_num);
        mode_val = build_mode_reg(3'd3, 2'd0, 3'd2, 1'b0); // BL=8
        load_mode_reg(mode_val);
        row_addr = 12'h500;
        activate_bank(2'b00, row_addr);
        col_addr = 9'h010;
        write_data_val = 16'h5555;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        for (i = 1; i < 8; i++) begin
            @(negedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'h5555 + i[15:0];
            Dqm = 2'b00;
            @(negedge Clk);
            Dq_oe = 1'b0;
        end
        repeat(3) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_cmd(2'b00, col_addr, 1'b0);
        for (i = 0; i < 8; i++) begin
            if (i == 0) begin
                wait_read_data(2, read_data_val);
            end else begin
                @(posedge Clk);
                @(negedge Clk);
                read_data_val = Dq;
            end
            expected_data = 16'h5555 + i[15:0];
            if (read_data_val !== expected_data) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Word %0d mismatch. Expected 0x%04X, got 0x%04X",
                    test_num, i, expected_data, read_data_val);
            end
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // =============================================
        // Test 6: cas_latency_2_configured
        // =============================================
        test_num = 6;
        $display("Test %0d: cas_latency_2_configured", test_num);
        mode_val = build_mode_reg(3'd0, 2'd0, 3'd2, 1'b0); // CAS=2, BL=1
        load_mode_reg(mode_val);
        row_addr = 12'h600;
        activate_bank(2'b00, row_addr);
        col_addr = 9'h020;
        write_data_val = 16'h6666;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_cmd(2'b00, col_addr, 1'b0);
        wait_read_data(2, read_data_val);
        if (read_data_val !== write_data_val) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: CAS latency 2 data mismatch. Expected 0x%04X, got 0x%04X",
                test_num, write_data_val, read_data_val);
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // =============================================
        // Test 7: cas_latency_3_configured
        // ============================================
        test_num = 7;
        $display("Test %0d: cas_latency_3_configured", test_num);
        mode_val = build_mode_reg(3'd0, 2'd0, 3'd3, 1'b0); // CAS=3, BL=1
        load_mode_reg(mode_val);
        row_addr = 12'h700;
        activate_bank(2'b00, row_addr);
        col_addr = 9'h030;
        write_data_val = 16'h7777;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_cmd(2'b00, col_addr, 1'b0);
        wait_read_data(3, read_data_val);
        if (read_data_val !== write_data_val) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: CAS latency 3 data mismatch. Expected 0x%04X, got 0x%04X",
                test_num, write_data_val, read_data_val);
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // =============================================
        // Test 8: write_burst_mode_single_location
        // =============================================
        test_num = 8;
        $display("Test %0d: write_burst_mode_single_location", test_num);
        mode_val = build_mode_reg(3'd2, 2'd0, 3'd2, 1'b1); // BL=4, write burst = single location
        load_mode_reg(mode_val);
        row_addr = 12'h800;
        activate_bank(2'b00, row_addr);
        col_addr = 9'h040;
        write_data_val = 16'h8888;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        // Do NOT provide additional data for burst
        repeat(4) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_cmd(2'b00, col_addr, 1'b0);
        wait_read_data(2, read_data_val);
        if (read_data_val !== write_data_val) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Single write burst data mismatch. Expected 0x%04X, got 0x%04X",
                test_num, write_data_val, read_data_val);
        end
        // Check adjacent location is not written
        @(posedge Clk);
        @(negedge Clk);
        read_data_val = Dq;
        if (read_data_val !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Adjacent location was written in single write burst mode", test_num);
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // ============================================
        // Test 9: sequential_burst_configured
        // ============================================
        test_num = 9;
        $display("Test %0d: sequential_burst_configured", test_num);
        mode_val = build_mode_reg(3'd2, 2'd0, 3'd2, 1'b0); // BL=4, sequential
        load_mode_reg(mode_val);
        row_addr = 12'h900;
        activate_bank(2'b00, row_addr);
        col_addr = 9'h001;
        write_data_val = 16'h9999;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        for (i = 1; i < 4; i++) begin
            @(negedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'h9999 + i[15:0];
            Dqm = 2'b00;
            @(negedge Clk);
            Dq_oe = 1'b0;
        end
        repeat(3) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_cmd(2'b00, col_addr, 1'b0);
        for (i = 0; i < 4; i++) begin
            if (i == 0) begin
                wait_read_data(2, read_data_val);
            end else begin
                @(posedge Clk);
                @(negedge Clk);
                read_data_val = Dq;
            end
            expected_data = 16'h9999 + i[15:0];
            if (read_data_val !== expected_data) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Sequential burst word %0d mismatch. Expected 0x%04X, got 0x%04X",
                    test_num, i, expected_data, read_data_val);
            end
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // =============================================
        // Test 10: interleaved_burst_configured
        // =============================================
        test_num = 10;
        $display("Test %0d: interleaved_burst_configured", test_num);
        mode_val = build_mode_reg(3'd2, 2'd1, 3'd2, 1'b0); // BL=4, interleaved
        load_mode_reg(mode_val);
        row_addr = 12'hA00;
        activate_bank(2'b00, row_addr);
        col_addr = 9'h002;
        write_data_val = 16'hAAAA;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        for (i = 1; i < 4; i++) begin
            @(negedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'hAAAA + i[15:0];
            Dqm = 2'b00;
            @(negedge Clk);
            Dq_oe = 1'b0;
        end
        repeat(3) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_cmd(2'b00, col_addr, 1'b0);
        // Interleaved order for BL=4 starting at 2: 2, 3, 0, 1
        for (i = 0; i < 4; i++) begin
            if (i == 0) begin
                wait_read_data(2, read_data_val);
            end else begin
                @(posedge Clk);
                @(negedge Clk);
                read_data_val = Dq;
            end
            case (i)
                0: expected_data = 16'hAAAA;
                1: expected_data = 16'hAAAB;
                2: expected_data = 16'hAAAC;
                3: expected_data = 16'hAAAD;
            endcase
            if (read_data_val !== expected_data) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Interleaved burst word %0d mismatch. Expected 0x%04X, got 0x%04X",
                    test_num, i, expected_data, read_data_val);
            end
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // =============================================
        // Test 11: write_burst_mode_programmed_length
        // =============================================
        test_num = 11;
        $display("Test %0d: write_burst_mode_programmed_length", test_num);
        mode_val = build_mode_reg(3'd2, 2'd0, 3'd2, 1'b0); // BL=4, write burst = programmed
        load_mode_reg(mode_val);
        row_addr = 12'hB00;
        activate_bank(2'b00, row_addr);
        col_addr = 9'h050;
        write_data_val = 16'hBBBB;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        for (i = 1; i < 4; i++) begin
            @(negedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'hBBBB + i[15:0];
            Dqm = 2'b00;
            @(negedge Clk);
            Dq_oe = 1'b0;
        end
        repeat(3) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_cmd(2'b00, col_addr, 1'b0);
        for (i = 0; i < 4; i++) begin
            if (i == 0) begin
                wait_read_data(2, read_data_val);
            end else begin
                @(posedge Clk);
                @(negedge Clk);
                read_data_val = Dq;
            end
            expected_data = 16'hBBBB + i[15:0];
            if (read_data_val !== expected_data) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Programmed write burst word %0d mismatch. Expected 0x%04X, got 0x%04X",
                    test_num, i, expected_data, read_data_val);
            end
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // All tests passed
        $display("PASS: [REQ_MODE_REGISTER_CONFIG]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Simulation timeout");
    end

endmodule
