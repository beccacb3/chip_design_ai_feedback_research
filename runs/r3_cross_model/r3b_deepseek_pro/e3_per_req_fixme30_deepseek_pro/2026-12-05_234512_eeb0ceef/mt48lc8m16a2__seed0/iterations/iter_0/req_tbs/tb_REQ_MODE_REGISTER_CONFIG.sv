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
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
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

    // Task: issue command
    task automatic issue_cmd(input sdram_cmd_t cmd, input [1:0] bank, input [ADDR_BITS-1:0] addr);
        {Cs_n, Ras_n, Cas_n, We_n} = cmd;
        Ba   = bank;
        Addr = addr;
        @(posedge Clk);
        // Return to NOP after command
        {Cs_n, Ras_n, Cas_n, We_n} = CMD_NOP;
        Ba   = 2'b00;
        Addr = {ADDR_BITS{1'b0}};
    endtask

    // Task: precharge all banks
    task automatic precharge_all();
        // Precharge all banks command: A10=1, others don't care
        issue_cmd(CMD_PRECHARGE, 2'b00, {1'b1, {(ADDR_BITS-1){1'b0}}});
        // Wait tRP (2 cycles minimum)
        repeat(2) @(posedge Clk);
    endtask

    // Task: load mode register
    task automatic load_mode_reg(input [ADDR_BITS-1:0] mode_val);
        issue_cmd(CMD_LOAD_MODE_REG, 2'b00, mode_val);
        // Wait tMRD (2 cycles)
        repeat(2) @(posedge Clk);
    endtask

    // Task: activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row_addr);
        issue_cmd(CMD_ACTIVATE, bank, row_addr);
        // Wait tRCD (2 cycles minimum)
        repeat(2) @(posedge Clk);
    endtask

    // Task: write data
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col_addr, input [DATA_BITS-1:0] data, input auto_precharge);
        Addr = {{(ADDR_BITS-COL_BITS-1){1'b0}}, auto_precharge, col_addr};
        Dq_oe = 1'b1;
        Dq_drive = data;
        Dqm = 2'b00;
        issue_cmd(CMD_WRITE, bank, Addr);
        Dq_oe = 1'b0;
        // Wait for write recovery (tWR = 2 cycles minimum)
        repeat(2) @(posedge Clk);
    endtask

    // Task: read data and check
    task automatic read_check(input [1:0] bank, input [COL_BITS-1:0] col_addr, input [DATA_BITS-1:0] expected, input auto_precharge);
        Addr = {{(ADDR_BITS-COL_BITS-1){1'b0}}, auto_precharge, col_addr};
        Dqm = 2'b00;
        issue_cmd(CMD_READ, bank, Addr);
        // Wait CAS latency (2 or 3 cycles depending on mode register)
        // We'll handle this in the test by waiting appropriate cycles
    endtask

    // Task: wait for read data (CAS latency cycles)
    task automatic wait_read_data(input int cas_latency, output [DATA_BITS-1:0] data);
        repeat(cas_latency) @(posedge Clk);
        data = Dq;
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
        // A2:A0 = burst length
        mode[2:0] = burst_length;
        // A3 = burst type
        mode[3] = burst_type[0];
        // A6:A4 = CAS latency
        mode[6:4] = cas_latency;
        // A9 = write burst mode
        mode[9] = write_burst;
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

        // Wait for initialization
        repeat(10) @(posedge Clk);

        // Precharge all banks first
        precharge_all();

        // ============================================
        // Test 1: load_mode_register_all_banks_precharged
        // ============================================
        test_num = 1;
        $display("Test %0d: load_mode_register_all_banks_precharged", test_num);
        // Load mode register with known values: BL=4, CAS=2, sequential, programmed write burst
        mode_val = build_mode_reg(3'd2, 2'd0, 3'd2, 1'b0);
        load_mode_reg(mode_val);
        // Verify by performing a write/read with expected CAS latency
        // Activate bank 0
        row_addr = 12'h100;
        activate_bank(2'b00, row_addr);
        // Write data
        col_addr = 9'h010;
        write_data_val = 16'hABCD;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        // Precharge and re-activate to ensure data is stored
        precharge_all();
        activate_bank(2'b00, row_addr);
        // Read back with CAS latency 2
        read_check(2'b00, col_addr, 16'h0000, 1'b0);
        wait_read_data(2, read_data_val);
        if (read_data_val !== write_data_val) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Expected 0x%04X, got 0x%04X", test_num, write_data_val, read_data_val);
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
        // Write single location
        col_addr = 9'h000;
        write_data_val = 16'h1111;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        precharge_all();
        activate_bank(2'b00, row_addr);
        read_check(2'b00, col_addr, 16'h0000, 1'b0);
        wait_read_data(2, read_data_val);
        if (read_data_val !== write_data_val) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Expected 0x%04X, got 0x%04X", test_num, write_data_val, read_data_val);
        end
        // Verify next location is NOT written (burst length 1)
        read_check(2'b00, col_addr + 1, 16'h0000, 1'b0);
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
        // Write two locations
        col_addr = 9'h004;
        write_data_val = 16'h2222;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        // Second write in burst
        @(posedge Clk);
        Dq_oe = 1'b1;
        Dq_drive = 16'h3333;
        Dqm = 2'b00;
        @(posedge Clk);
        Dq_oe = 1'b0;
        repeat(2) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        // Read first location
        read_check(2'b00, col_addr, 16'h0000, 1'b0);
        wait_read_data(2, read_data_val);
        if (read_data_val !== 16'h2222) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: First word mismatch", test_num);
        end
        // Read second location
        @(posedge Clk);
        read_data_val = Dq;
        if (read_data_val !== 16'h3333) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Second word mismatch", test_num);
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
        // Write 4 locations
        col_addr = 9'h008;
        write_data_val = 16'h4444;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        for (int i = 1; i < 4; i++) begin
            @(posedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'h4444 + i;
            Dqm = 2'b00;
            @(posedge Clk);
            Dq_oe = 1'b0;
        end
        repeat(2) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        // Read 4 locations
        read_check(2'b00, col_addr, 16'h0000, 1'b0);
        for (int i = 0; i < 4; i++) begin
            if (i == 0) begin
                wait_read_data(2, read_data_val);
            end else begin
                @(posedge Clk);
                read_data_val = Dq;
            end
            expected_data = 16'h4444 + i;
            if (read_data_val !== expected_data) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Word %0d mismatch. Expected 0x%04X, got 0x%04X",
                    test_num, i, expected_data, read_data_val);
            end
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // ============================================
        // Test 5: burst_length_8_configured
        // ============================================
        test_num = 5;
        $display("Test %0d: burst_length_8_configured", test_num);
        mode_val = build_mode_reg(3'd3, 2'd0, 3'd2, 1'b0); // BL=8
        load_mode_reg(mode_val);
        row_addr = 12'h500;
        activate_bank(2'b00, row_addr);
        // Write 8 locations
        col_addr = 9'h010;
        write_data_val = 16'h5555;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        for (int i = 1; i < 8; i++) begin
            @(posedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'h5555 + i;
            Dqm = 2'b00;
            @(posedge Clk);
            Dq_oe = 1'b0;
        end
        repeat(2) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        // Read 8 locations
        read_check(2'b00, col_addr, 16'h0000, 1'b0);
        for (int i = 0; i < 8; i++) begin
            if (i == 0) begin
                wait_read_data(2, read_data_val);
            end else begin
                @(posedge Clk);
                read_data_val = Dq;
            end
            expected_data = 16'h5555 + i;
            if (read_data_val !== expected_data) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Word %0d mismatch. Expected 0x%04X, got 0x%04X",
                    test_num, i, expected_data, read_data_val);
            end
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // ============================================
        // Test 6: cas_latency_2_configured
        // ============================================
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
        read_check(2'b00, col_addr, 16'h0000, 1'b0);
        // Data should appear after 2 cycles
        wait_read_data(2, read_data_val);
        if (read_data_val !== write_data_val) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: CAS latency 2 data mismatch", test_num);
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // ============================================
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
        read_check(2'b00, col_addr, 16'h0000, 1'b0);
        // Data should appear after 3 cycles
        wait_read_data(3, read_data_val);
        if (read_data_val !== write_data_val) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: CAS latency 3 data mismatch", test_num);
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // ============================================
        // Test 8: write_burst_mode_single_location
        // ============================================
        test_num = 8;
        $display("Test %0d: write_burst_mode_single_location", test_num);
        mode_val = build_mode_reg(3'd2, 2'd0, 3'd2, 1'b1); // BL=4, write burst = single location
        load_mode_reg(mode_val);
        row_addr = 12'h800;
        activate_bank(2'b00, row_addr);
        // Write single location (burst length 4, but write burst mode = single)
        col_addr = 9'h040;
        write_data_val = 16'h8888;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        // Do NOT provide additional data for burst
        repeat(4) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        // Read back - only first location should be written
        read_check(2'b00, col_addr, 16'h0000, 1'b0);
        wait_read_data(2, read_data_val);
        if (read_data_val !== write_data_val) begin
            $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Single write burst data mismatch", test_num);
        end
        // Check adjacent locations are not written
        @(posedge Clk);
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
        // Write 4 locations starting at address 0x001 (to test sequential wrapping)
        col_addr = 9'h001;
        write_data_val = 16'h9999;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        for (int i = 1; i < 4; i++) begin
            @(posedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'h9999 + i;
            Dqm = 2'b00;
            @(posedge Clk);
            Dq_oe = 1'b0;
        end
        repeat(2) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        // Read back sequentially
        read_check(2'b00, col_addr, 16'h0000, 1'b0);
        for (int i = 0; i < 4; i++) begin
            if (i == 0) begin
                wait_read_data(2, read_data_val);
            end else begin
                @(posedge Clk);
                read_data_val = Dq;
            end
            expected_data = 16'h9999 + i;
            if (read_data_val !== expected_data) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Sequential burst word %0d mismatch", test_num, i);
            end
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // ============================================
        // Test 10: interleaved_burst_configured
        // ============================================
        test_num = 10;
        $display("Test %0d: interleaved_burst_configured", test_num);
        mode_val = build_mode_reg(3'd2, 2'd1, 3'd2, 1'b0); // BL=4, interleaved
        load_mode_reg(mode_val);
        row_addr = 12'hA00;
        activate_bank(2'b00, row_addr);
        // Write 4 locations starting at address 0x002
        // Interleaved order for BL=4 starting at 2: 2, 3, 0, 1
        col_addr = 9'h002;
        write_data_val = 16'hAAAA;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        for (int i = 1; i < 4; i++) begin
            @(posedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'hAAAA + i;
            Dqm = 2'b00;
            @(posedge Clk);
            Dq_oe = 1'b0;
        end
        repeat(2) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        // Read back - should be in interleaved order
        read_check(2'b00, col_addr, 16'h0000, 1'b0);
        // Expected interleaved order for BL=4 starting at 2: 2, 3, 0, 1
        for (int i = 0; i < 4; i++) begin
            if (i == 0) begin
                wait_read_data(2, read_data_val);
            end else begin
                @(posedge Clk);
                read_data_val = Dq;
            end
            // Interleaved mapping: 0->2, 1->3, 2->0, 3->1
            case (i)
                0: expected_data = 16'hAAAA;     // addr 2
                1: expected_data = 16'hAAAA + 1; // addr 3
                2: expected_data = 16'hAAAA + 2; // addr 0
                3: expected_data = 16'hAAAA + 3; // addr 1
            endcase
            if (read_data_val !== expected_data) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Interleaved burst word %0d mismatch. Expected 0x%04X, got 0x%04X",
                    test_num, i, expected_data, read_data_val);
            end
        end
        $display("Test %0d PASSED", test_num);
        precharge_all();

        // ============================================
        // Test 11: write_burst_mode_programmed_length
        // ============================================
        test_num = 11;
        $display("Test %0d: write_burst_mode_programmed_length", test_num);
        mode_val = build_mode_reg(3'd2, 2'd0, 3'd2, 1'b0); // BL=4, write burst = programmed
        load_mode_reg(mode_val);
        row_addr = 12'hB00;
        activate_bank(2'b00, row_addr);
        // Write 4 locations (programmed length)
        col_addr = 9'h050;
        write_data_val = 16'hBBBB;
        write_data(2'b00, col_addr, write_data_val, 1'b0);
        for (int i = 1; i < 4; i++) begin
            @(posedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'hBBBB + i;
            Dqm = 2'b00;
            @(posedge Clk);
            Dq_oe = 1'b0;
        end
        repeat(2) @(posedge Clk);
        precharge_all();
        activate_bank(2'b00, row_addr);
        // Read back all 4 locations
        read_check(2'b00, col_addr, 16'h0000, 1'b0);
        for (int i = 0; i < 4; i++) begin
            if (i == 0) begin
                wait_read_data(2, read_data_val);
            end else begin
                @(posedge Clk);
                read_data_val = Dq;
            end
            expected_data = 16'hBBBB + i;
            if (read_data_val !== expected_data) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] Test %0d: Programmed write burst word %0d mismatch", test_num, i);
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
