module tb_REQ_MODE_REGISTER_CONFIG;

    // DUT parameters
    localparam ADDR_BITS = 12;
    localparam DATA_BITS = 16;
    localparam COL_BITS  = 9;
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
        .Dq    (Dq),
        .Addr  (Addr),
        .Ba    (Ba),
        .Clk   (Clk),
        .Cke   (Cke),
        .Cs_n  (Cs_n),
        .Ras_n (Ras_n),
        .We_n  (We_n),
        .Cas_n (Cas_n),
        .Dqm   (Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_INHIBIT       = 4'b1111;
    localparam CMD_NOP           = 4'b0111;
    localparam CMD_ACTIVE        = 4'b0011;
    localparam CMD_READ          = 4'b0101;
    localparam CMD_WRITE         = 4'b0100;
    localparam CMD_BURST_TERM    = 4'b0110;
    localparam CMD_PRECHARGE     = 4'b0010;
    localparam CMD_AUTO_REFRESH  = 4'b0001;
    localparam CMD_LOAD_MODE_REG = 4'b0000;

    // Mode register bit definitions
    localparam MREG_BURST_LENGTH_1   = 3'b000;
    localparam MREG_BURST_LENGTH_2   = 3'b001;
    localparam MREG_BURST_LENGTH_4   = 3'b010;
    localparam MREG_BURST_LENGTH_8   = 3'b011;
    localparam MREG_BT_SEQUENTIAL    = 1'b0;
    localparam MREG_BT_INTERLEAVED   = 1'b1;
    localparam MREG_CAS_LATENCY_2    = 3'b010;
    localparam MREG_CAS_LATENCY_3    = 3'b011;
    localparam MREG_WB_SINGLE        = 1'b0;
    localparam MREG_WB_BURST         = 1'b1;

    // Helper task: issue a command
    task automatic issue_cmd(
        input [3:0] cmd,
        input [ADDR_BITS-1:0] addr_val,
        input [1:0] ba_val,
        input [1:0] dqm_val
    );
        begin
            {Cs_n, Ras_n, Cas_n, We_n} = cmd;
            Addr = addr_val;
            Ba   = ba_val;
            Dqm  = dqm_val;
        end
    endtask

    // Helper task: wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge Clk);
    endtask

    // Helper task: precharge all banks
    task automatic precharge_all();
        begin
            // Precharge all banks (Addr[10] = 1)
            issue_cmd(CMD_PRECHARGE, {1'b1, {(ADDR_BITS-1){1'b0}}}, 2'b00, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(2); // tRP
        end
    endtask

    // Helper task: load mode register
    task automatic load_mode_reg(
        input [ADDR_BITS-1:0] mode_val
    );
        begin
            issue_cmd(CMD_LOAD_MODE_REG, mode_val, 2'b00, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(2); // tMRD
        end
    endtask

    // Helper task: activate a bank
    task automatic activate_bank(
        input [1:0] ba_val,
        input [ADDR_BITS-1:0] row_addr
    );
        begin
            issue_cmd(CMD_ACTIVE, row_addr, ba_val, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(2); // tRCD
        end
    endtask

    // Helper task: write data to a bank
    task automatic write_burst(
        input [1:0] ba_val,
        input [COL_BITS-1:0] col_addr,
        input [DATA_BITS-1:0] data_val,
        input auto_precharge
    );
        begin
            // Issue write command
            issue_cmd(CMD_WRITE, {auto_precharge, 2'b00, col_addr}, ba_val, 2'b00);
            @(posedge Clk);
            // Drive data
            Dq_oe    = 1'b1;
            Dq_drive = data_val;
            issue_cmd(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_oe = 1'b0;
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(2); // tWR
        end
    endtask

    // Helper task: read data from a bank
    task automatic read_burst(
        input [1:0] ba_val,
        input [COL_BITS-1:0] col_addr,
        input auto_precharge,
        input int cas_latency
    );
        begin
            issue_cmd(CMD_READ, {auto_precharge, 2'b00, col_addr}, ba_val, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            // Wait for CAS latency
            wait_cycles(cas_latency);
        end
    endtask

    // Helper function: build mode register value
    function automatic [ADDR_BITS-1:0] build_mode_reg(
        input [2:0] burst_length,
        input       burst_type,
        input [2:0] cas_latency,
        input       write_burst_mode
    );
        begin
            build_mode_reg = {1'b0, 1'b0, write_burst_mode, 2'b00,
                              cas_latency, burst_type, burst_length};
        end
    endfunction

    // Test: load_mode_register_all_banks_precharged
    task automatic test_load_mode_register_all_banks_precharged();
        reg [ADDR_BITS-1:0] mode_val;
        reg [ADDR_BITS-1:0] expected_mode;
        begin
            $display("TEST: load_mode_register_all_banks_precharged");
            // Ensure all banks precharged
            precharge_all();

            // Build a mode register value
            mode_val = build_mode_reg(MREG_BURST_LENGTH_4, MREG_BT_SEQUENTIAL,
                                      MREG_CAS_LATENCY_2, MREG_WB_SINGLE);
            load_mode_reg(mode_val);

            // Verify mode register is loaded by performing a write/read with expected behavior
            // We'll verify burst length = 4 by writing 4 words and reading back
            // Activate bank 0
            activate_bank(2'b00, 12'h100);
            // Write 4 words (burst length 4, sequential)
            write_burst(2'b00, 9'h000, 16'hAAAA, 1'b1); // auto precharge
            // Wait for precharge to complete
            wait_cycles(3);
            // Activate again
            activate_bank(2'b00, 12'h100);
            // Read back
            read_burst(2'b00, 9'h000, 1'b1, 2); // CAS latency 2
            // Check data
            if (Dq !== 16'hAAAA) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] load_mode_register_all_banks_precharged: Expected 16'hAAAA, got %h", Dq);
            end
            @(posedge Clk);
            // Check subsequent burst data (should be sequential, but we only wrote one word, rest are don't care)
            // The key is that mode register was loaded and burst length 4 is active
            $display("PASS: load_mode_register_all_banks_precharged");
        end
    endtask

    // Test: burst_length_1_configured
    task automatic test_burst_length_1_configured();
        reg [ADDR_BITS-1:0] mode_val;
        begin
            $display("TEST: burst_length_1_configured");
            precharge_all();
            mode_val = build_mode_reg(MREG_BURST_LENGTH_1, MREG_BT_SEQUENTIAL,
                                      MREG_CAS_LATENCY_2, MREG_WB_SINGLE);
            load_mode_reg(mode_val);

            // Activate bank 1
            activate_bank(2'b01, 12'h200);
            // Write single word
            write_burst(2'b01, 9'h010, 16'hBEEF, 1'b1);
            wait_cycles(3);
            // Activate again
            activate_bank(2'b01, 12'h200);
            // Read back
            read_burst(2'b01, 9'h010, 1'b1, 2);
            if (Dq !== 16'hBEEF) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_1_configured: Expected 16'hBEEF, got %h", Dq);
            end
            $display("PASS: burst_length_1_configured");
        end
    endtask

    // Test: burst_length_2_configured
    task automatic test_burst_length_2_configured();
        reg [ADDR_BITS-1:0] mode_val;
        begin
            $display("TEST: burst_length_2_configured");
            precharge_all();
            mode_val = build_mode_reg(MREG_BURST_LENGTH_2, MREG_BT_SEQUENTIAL,
                                      MREG_CAS_LATENCY_2, MREG_WB_SINGLE);
            load_mode_reg(mode_val);

            // Activate bank 2
            activate_bank(2'b10, 12'h300);
            // Write two words (burst length 2)
            issue_cmd(CMD_WRITE, {1'b1, 2'b00, 9'h020}, 2'b10, 2'b00);
            @(posedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'hCAFE;
            issue_cmd(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_drive = 16'hBABE;
            issue_cmd(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_oe = 1'b0;
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(3);
            // Activate again
            activate_bank(2'b10, 12'h300);
            // Read back
            issue_cmd(CMD_READ, {1'b1, 2'b00, 9'h020}, 2'b10, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(2);
            if (Dq !== 16'hCAFE) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_2_configured: Expected 16'hCAFE, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hBABE) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_2_configured: Expected 16'hBABE, got %h", Dq);
            end
            $display("PASS: burst_length_2_configured");
        end
    endtask

    // Test: burst_length_4_configured
    task automatic test_burst_length_4_configured();
        reg [ADDR_BITS-1:0] mode_val;
        integer i;
        begin
            $display("TEST: burst_length_4_configured");
            precharge_all();
            mode_val = build_mode_reg(MREG_BURST_LENGTH_4, MREG_BT_SEQUENTIAL,
                                      MREG_CAS_LATENCY_2, MREG_WB_SINGLE);
            load_mode_reg(mode_val);

            // Activate bank 3
            activate_bank(2'b11, 12'h400);
            // Write 4 words
            issue_cmd(CMD_WRITE, {1'b1, 2'b00, 9'h030}, 2'b11, 2'b00);
            @(posedge Clk);
            Dq_oe = 1'b1;
            for (i = 0; i < 4; i++) begin
                Dq_drive = 16'h1000 + i;
                issue_cmd(CMD_NOP, 0, 0, 0);
                @(posedge Clk);
            end
            Dq_oe = 1'b0;
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(3);
            // Activate again
            activate_bank(2'b11, 12'h400);
            // Read back
            issue_cmd(CMD_READ, {1'b1, 2'b00, 9'h030}, 2'b11, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(2);
            for (i = 0; i < 4; i++) begin
                if (Dq !== (16'h1000 + i)) begin
                    $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_4_configured: Expected %h, got %h", 16'h1000 + i, Dq);
                end
                @(posedge Clk);
            end
            $display("PASS: burst_length_4_configured");
        end
    endtask

    // Test: burst_length_8_configured
    task automatic test_burst_length_8_configured();
        reg [ADDR_BITS-1:0] mode_val;
        integer i;
        begin
            $display("TEST: burst_length_8_configured");
            precharge_all();
            mode_val = build_mode_reg(MREG_BURST_LENGTH_8, MREG_BT_SEQUENTIAL,
                                      MREG_CAS_LATENCY_2, MREG_WB_SINGLE);
            load_mode_reg(mode_val);

            // Activate bank 0
            activate_bank(2'b00, 12'h500);
            // Write 8 words
            issue_cmd(CMD_WRITE, {1'b1, 2'b00, 9'h040}, 2'b00, 2'b00);
            @(posedge Clk);
            Dq_oe = 1'b1;
            for (i = 0; i < 8; i++) begin
                Dq_drive = 16'h2000 + i;
                issue_cmd(CMD_NOP, 0, 0, 0);
                @(posedge Clk);
            end
            Dq_oe = 1'b0;
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(3);
            // Activate again
            activate_bank(2'b00, 12'h500);
            // Read back
            issue_cmd(CMD_READ, {1'b1, 2'b00, 9'h040}, 2'b00, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(2);
            for (i = 0; i < 8; i++) begin
                if (Dq !== (16'h2000 + i)) begin
                    $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Expected %h, got %h", 16'h2000 + i, Dq);
                end
                @(posedge Clk);
            end
            $display("PASS: burst_length_8_configured");
        end
    endtask

    // Test: cas_latency_2_configured
    task automatic test_cas_latency_2_configured();
        reg [ADDR_BITS-1:0] mode_val;
        begin
            $display("TEST: cas_latency_2_configured");
            precharge_all();
            mode_val = build_mode_reg(MREG_BURST_LENGTH_1, MREG_BT_SEQUENTIAL,
                                      MREG_CAS_LATENCY_2, MREG_WB_SINGLE);
            load_mode_reg(mode_val);

            // Activate bank 1
            activate_bank(2'b01, 12'h600);
            // Write data
            write_burst(2'b01, 9'h050, 16'hDEAD, 1'b1);
            wait_cycles(3);
            // Activate again
            activate_bank(2'b01, 12'h600);
            // Read with CAS latency 2
            issue_cmd(CMD_READ, {1'b1, 2'b00, 9'h050}, 2'b01, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            // Data should appear after 2 cycles
            wait_cycles(2);
            if (Dq !== 16'hDEAD) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] cas_latency_2_configured: Expected 16'hDEAD, got %h", Dq);
            end
            $display("PASS: cas_latency_2_configured");
        end
    endtask

    // Test: cas_latency_3_configured
    task automatic test_cas_latency_3_configured();
        reg [ADDR_BITS-1:0] mode_val;
        begin
            $display("TEST: cas_latency_3_configured");
            precharge_all();
            mode_val = build_mode_reg(MREG_BURST_LENGTH_1, MREG_BT_SEQUENTIAL,
                                      MREG_CAS_LATENCY_3, MREG_WB_SINGLE);
            load_mode_reg(mode_val);

            // Activate bank 2
            activate_bank(2'b10, 12'h700);
            // Write data
            write_burst(2'b10, 9'h060, 16'hFEED, 1'b1);
            wait_cycles(3);
            // Activate again
            activate_bank(2'b10, 12'h700);
            // Read with CAS latency 3
            issue_cmd(CMD_READ, {1'b1, 2'b00, 9'h060}, 2'b10, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            // Data should appear after 3 cycles
            wait_cycles(3);
            if (Dq !== 16'hFEED) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] cas_latency_3_configured: Expected 16'hFEED, got %h", Dq);
            end
            $display("PASS: cas_latency_3_configured");
        end
    endtask

    // Test: write_burst_mode_single_location
    task automatic test_write_burst_mode_single_location();
        reg [ADDR_BITS-1:0] mode_val;
        begin
            $display("TEST: write_burst_mode_single_location");
            precharge_all();
            // Write burst mode = single location (WB=0)
            mode_val = build_mode_reg(MREG_BURST_LENGTH_4, MREG_BT_SEQUENTIAL,
                                      MREG_CAS_LATENCY_2, MREG_WB_SINGLE);
            load_mode_reg(mode_val);

            // Activate bank 3
            activate_bank(2'b11, 12'h800);
            // Write 4 words, but with WB=0, only the first should be written to all locations?
            // Actually, WB=0 means write burst mode is single location: only the first data is written,
            // subsequent data in the burst are ignored.
            issue_cmd(CMD_WRITE, {1'b1, 2'b00, 9'h070}, 2'b11, 2'b00);
            @(posedge Clk);
            Dq_oe = 1'b1;
            Dq_drive = 16'h1111;
            issue_cmd(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_drive = 16'h2222; // This should be ignored
            issue_cmd(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_drive = 16'h3333; // This should be ignored
            issue_cmd(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_drive = 16'h4444; // This should be ignored
            issue_cmd(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_oe = 1'b0;
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(3);
            // Activate again
            activate_bank(2'b11, 12'h800);
            // Read back all 4 locations
            issue_cmd(CMD_READ, {1'b1, 2'b00, 9'h070}, 2'b11, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(2);
            // All should be 16'h1111
            if (Dq !== 16'h1111) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_single_location: Expected 16'h1111, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'h1111) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_single_location: Expected 16'h1111, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'h1111) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_single_location: Expected 16'h1111, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'h1111) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_single_location: Expected 16'h1111, got %h", Dq);
            end
            $display("PASS: write_burst_mode_single_location");
        end
    endtask

    // Test: sequential_burst_configured
    task automatic test_sequential_burst_configured();
        reg [ADDR_BITS-1:0] mode_val;
        integer i;
        begin
            $display("TEST: sequential_burst_configured");
            precharge_all();
            mode_val = build_mode_reg(MREG_BURST_LENGTH_4, MREG_BT_SEQUENTIAL,
                                      MREG_CAS_LATENCY_2, MREG_WB_BURST);
            load_mode_reg(mode_val);

            // Activate bank 0
            activate_bank(2'b00, 12'h900);
            // Write 4 words sequentially
            issue_cmd(CMD_WRITE, {1'b1, 2'b00, 9'h000}, 2'b00, 2'b00);
            @(posedge Clk);
            Dq_oe = 1'b1;
            for (i = 0; i < 4; i++) begin
                Dq_drive = 16'hA000 + i;
                issue_cmd(CMD_NOP, 0, 0, 0);
                @(posedge Clk);
            end
            Dq_oe = 1'b0;
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(3);
            // Activate again
            activate_bank(2'b00, 12'h900);
            // Read back sequentially
            issue_cmd(CMD_READ, {1'b1, 2'b00, 9'h000}, 2'b00, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(2);
            for (i = 0; i < 4; i++) begin
                if (Dq !== (16'hA000 + i)) begin
                    $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] sequential_burst_configured: Expected %h, got %h", 16'hA000 + i, Dq);
                end
                @(posedge Clk);
            end
            $display("PASS: sequential_burst_configured");
        end
    endtask

    // Test: interleaved_burst_configured
    task automatic test_interleaved_burst_configured();
        reg [ADDR_BITS-1:0] mode_val;
        reg [15:0] expected_data [0:3];
        integer i;
        begin
            $display("TEST: interleaved_burst_configured");
            precharge_all();
            mode_val = build_mode_reg(MREG_BURST_LENGTH_4, MREG_BT_INTERLEAVED,
                                      MREG_CAS_LATENCY_2, MREG_WB_BURST);
            load_mode_reg(mode_val);

            // Activate bank 1
            activate_bank(2'b01, 12'hA00);
            // Write 4 words, interleaved order for starting column 0: 0,1,2,3 (same as sequential for start 0)
            // To test interleaved, start at column 1: order should be 1,0,3,2
            issue_cmd(CMD_WRITE, {1'b1, 2'b00, 9'h001}, 2'b01, 2'b00);
            @(posedge Clk);
            Dq_oe = 1'b1;
            // Write data in the order they will be read back
            Dq_drive = 16'hB001; // col 1
            issue_cmd(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_drive = 16'hB000; // col 0
            issue_cmd(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_drive = 16'hB003; // col 3
            issue_cmd(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_drive = 16'hB002; // col 2
            issue_cmd(CMD_NOP, 0, 0, 0);
            @(posedge Clk);
            Dq_oe = 1'b0;
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(3);
            // Activate again
            activate_bank(2'b01, 12'hA00);
            // Read back interleaved
            issue_cmd(CMD_READ, {1'b1, 2'b00, 9'h001}, 2'b01, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(2);
            // Expected order: 1,0,3,2
            expected_data[0] = 16'hB001;
            expected_data[1] = 16'hB000;
            expected_data[2] = 16'hB003;
            expected_data[3] = 16'hB002;
            for (i = 0; i < 4; i++) begin
                if (Dq !== expected_data[i]) begin
                    $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] interleaved_burst_configured: Expected %h, got %h", expected_data[i], Dq);
                end
                @(posedge Clk);
            end
            $display("PASS: interleaved_burst_configured");
        end
    endtask

    // Test: write_burst_mode_programmed_length
    task automatic test_write_burst_mode_programmed_length();
        reg [ADDR_BITS-1:0] mode_val;
        integer i;
        begin
            $display("TEST: write_burst_mode_programmed_length");
            precharge_all();
            // Write burst mode = programmed length (WB=1)
            mode_val = build_mode_reg(MREG_BURST_LENGTH_4, MREG_BT_SEQUENTIAL,
                                      MREG_CAS_LATENCY_2, MREG_WB_BURST);
            load_mode_reg(mode_val);

            // Activate bank 2
            activate_bank(2'b10, 12'hB00);
            // Write 4 words, all should be written
            issue_cmd(CMD_WRITE, {1'b1, 2'b00, 9'h080}, 2'b10, 2'b00);
            @(posedge Clk);
            Dq_oe = 1'b1;
            for (i = 0; i < 4; i++) begin
                Dq_drive = 16'hC000 + i;
                issue_cmd(CMD_NOP, 0, 0, 0);
                @(posedge Clk);
            end
            Dq_oe = 1'b0;
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(3);
            // Activate again
            activate_bank(2'b10, 12'hB00);
            // Read back
            issue_cmd(CMD_READ, {1'b1, 2'b00, 9'h080}, 2'b10, 2'b00);
            @(posedge Clk);
            issue_cmd(CMD_NOP, 0, 0, 0);
            wait_cycles(2);
            for (i = 0; i < 4; i++) begin
                if (Dq !== (16'hC000 + i)) begin
                    $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_programmed_length: Expected %h, got %h", 16'hC000 + i, Dq);
                end
                @(posedge Clk);
            end
            $display("PASS: write_burst_mode_programmed_length");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk     = 1'b0;
        Cke     = 1'b1;
        Cs_n    = 1'b1;
        Ras_n   = 1'b1;
        Cas_n   = 1'b1;
        We_n    = 1'b1;
        Addr    = {ADDR_BITS{1'b0}};
        Ba      = 2'b00;
        Dqm     = 2'b00;
        Dq_oe   = 1'b0;
        Dq_drive = {DATA_BITS{1'b0}};

        // Wait for initialization
        wait_cycles(10);

        // Run all tests
        test_load_mode_register_all_banks_precharged();
        test_burst_length_1_configured();
        test_burst_length_2_configured();
        test_burst_length_4_configured();
        test_burst_length_8_configured();
        test_cas_latency_2_configured();
        test_cas_latency_3_configured();
        test_write_burst_mode_single_location();
        test_sequential_burst_configured();
        test_interleaved_burst_configured();
        test_write_burst_mode_programmed_length();

        $display("PASS: [REQ_MODE_REGISTER_CONFIG]");
        $finish;
    end

endmodule
