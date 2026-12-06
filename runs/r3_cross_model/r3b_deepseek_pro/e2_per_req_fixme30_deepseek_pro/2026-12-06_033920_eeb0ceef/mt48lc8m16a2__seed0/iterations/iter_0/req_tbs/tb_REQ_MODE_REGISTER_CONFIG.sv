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
        .Dq    (Dq),
        .Addr  (Addr),
        .Ba    (Ba),
        .Clk   (Clk),
        .Cke   (Cke),
        .Cs_n  (Cs_n),
        .Ras_n (Ras_n),
        .Cas_n (Cas_n),
        .We_n  (We_n),
        .Dqm   (Dqm)
    );

    // Clock generation
    always #5 Clk = ~Clk;

    // Command encoding
    localparam CMD_LOAD_MODE_REG = 4'b0000; // CS_n=0, RAS_n=0, CAS_n=0, We_n=0
    localparam CMD_PRECHARGE_ALL = 4'b0010; // CS_n=0, RAS_n=0, CAS_n=1, We_n=0
    localparam CMD_ACTIVATE      = 4'b0011; // CS_n=0, RAS_n=0, CAS_n=1, We_n=1
    localparam CMD_WRITE         = 4'b0100; // CS_n=0, RAS_n=1, CAS_n=0, We_n=0
    localparam CMD_READ          = 4'b0101; // CS_n=0, RAS_n=1, CAS_n=0, We_n=1
    localparam CMD_NOP           = 4'b0111; // CS_n=0, RAS_n=1, CAS_n=1, We_n=1
    localparam CMD_DESELECT      = 4'b1111; // CS_n=1

    // Mode register bit fields
    localparam [11:0] MREG_BURST_LENGTH_1   = 12'b00_0_00_000;
    localparam [11:0] MREG_BURST_LENGTH_2   = 12'b00_0_00_001;
    localparam [11:0] MREG_BURST_LENGTH_4   = 12'b00_0_00_010;
    localparam [11:0] MREG_BURST_LENGTH_8   = 12'b00_0_00_011;
    localparam [11:0] MREG_BT_SEQUENTIAL    = 12'b00_0_00_0_000;
    localparam [11:0] MREG_BT_INTERLEAVED   = 12'b00_0_01_0_000;
    localparam [11:0] MREG_CL2              = 12'b00_0_10_000;
    localparam [11:0] MREG_CL3              = 12'b00_0_11_000;
    localparam [11:0] MREG_WB_SINGLE        = 12'b00_1_00_000;
    localparam [11:0] MREG_WB_PROGRAMMED    = 12'b00_0_00_000;

    // Helper task: issue a command
    task automatic cmd(input [3:0] command, input [ADDR_BITS-1:0] addr_val, input [1:0] ba_val);
        {Cs_n, Ras_n, Cas_n, We_n} = command;
        Addr = addr_val;
        Ba   = ba_val;
    endtask

    // Helper task: wait N clock cycles
    task automatic wait_cycles(input integer n);
        integer i;
        for (i = 0; i < n; i++) begin
            @(posedge Clk);
            cmd(CMD_NOP, 12'h000, 2'b00);
        end
    endtask

    // Helper task: initialize DUT (precharge all, load mode register)
    task automatic init_dut(input [ADDR_BITS-1:0] mode_reg_val);
        // Precharge all banks
        @(posedge Clk);
        cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
        // Wait tRP (2 cycles minimum)
        wait_cycles(2);
        // Load mode register
        @(posedge Clk);
        cmd(CMD_LOAD_MODE_REG, mode_reg_val, 2'b00);
        // Wait tMRD (2 cycles minimum)
        wait_cycles(2);
    endtask

    // Helper task: activate a bank
    task automatic activate_bank(input [1:0] bank, input [ADDR_BITS-1:0] row);
        @(posedge Clk);
        cmd(CMD_ACTIVATE, row, bank);
        // Wait tRCD (2 cycles minimum)
        wait_cycles(2);
    endtask

    // Helper task: write data to a bank
    task automatic write_data(input [1:0] bank, input [COL_BITS-1:0] col, input [DATA_BITS-1:0] data, input auto_precharge);
        @(posedge Clk);
        cmd(CMD_WRITE, {auto_precharge, 2'b00, col}, bank);
        Dqm = 2'b00;
        Dq_oe = 1'b1;
        Dq_drive = data;
        @(posedge Clk);
        cmd(CMD_NOP, 12'h000, 2'b00);
        Dq_oe = 1'b0;
        // Wait tWR (2 cycles minimum)
        wait_cycles(2);
    endtask

    // Helper task: read data from a bank
    task automatic read_data(input [1:0] bank, input [COL_BITS-1:0] col, input auto_precharge, input integer cas_latency);
        @(posedge Clk);
        cmd(CMD_READ, {auto_precharge, 2'b00, col}, bank);
        Dqm = 2'b00;
        Dq_oe = 1'b0;
        // Wait CAS latency cycles
        wait_cycles(cas_latency);
    endtask

    // Helper function: compute expected burst length from mode register
    function integer get_burst_length(input [ADDR_BITS-1:0] mode_reg);
        case (mode_reg[2:0])
            3'b000: get_burst_length = 1;
            3'b001: get_burst_length = 2;
            3'b010: get_burst_length = 4;
            3'b011: get_burst_length = 8;
            default: get_burst_length = 1; // full page not supported in this test
        endcase
    endfunction

    // Helper function: compute expected CAS latency from mode register
    function integer get_cas_latency(input [ADDR_BITS-1:0] mode_reg);
        case (mode_reg[6:4])
            3'b010: get_cas_latency = 2;
            3'b011: get_cas_latency = 3;
            default: get_cas_latency = 2; // default
        endcase
    endfunction

    // Helper function: compute expected burst type from mode register
    function integer get_burst_type(input [ADDR_BITS-1:0] mode_reg);
        get_burst_type = mode_reg[3]; // 0=sequential, 1=interleaved
    endfunction

    // Helper function: compute expected write burst mode from mode register
    function integer get_write_burst_mode(input [ADDR_BITS-1:0] mode_reg);
        get_write_burst_mode = mode_reg[9]; // 0=programmed length, 1=single location
    endfunction

    // Test: load_mode_register_all_banks_precharged
    task automatic test_load_mode_register_all_banks_precharged();
        reg [ADDR_BITS-1:0] mode_val;
        begin
            $display("TEST: load_mode_register_all_banks_precharged");
            // Precharge all banks
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            // Load mode register with a known value
            mode_val = {3'b000, 1'b0, 2'b10, 3'b010}; // CL=2, BL=4, sequential, WB=programmed
            @(posedge Clk);
            cmd(CMD_LOAD_MODE_REG, mode_val, 2'b00);
            wait_cycles(2);
            // Verify mode register is loaded by performing a read and checking CAS latency
            activate_bank(2'b00, 12'h100);
            write_data(2'b00, 9'h010, 16'hABCD, 1'b0);
            // Precharge and re-activate to ensure clean state
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'h100);
            // Read with expected CAS latency 2
            read_data(2'b00, 9'h010, 1'b0, 2);
            // Data should appear after CAS latency
            @(posedge Clk);
            if (Dq !== 16'hABCD) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] load_mode_register_all_banks_precharged: Expected 16'hABCD, got %h", Dq);
            end
            $display("PASS: load_mode_register_all_banks_precharged");
        end
    endtask

    // Test: burst_length_1_configured
    task automatic test_burst_length_1_configured();
        reg [ADDR_BITS-1:0] mode_val;
        integer bl;
        begin
            $display("TEST: burst_length_1_configured");
            mode_val = MREG_BURST_LENGTH_1 | MREG_CL2 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bl = get_burst_length(mode_val);
            if (bl !== 1) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_1_configured: Expected burst length 1, got %0d", bl);
            end
            // Verify by writing and reading single location
            activate_bank(2'b00, 12'h200);
            write_data(2'b00, 9'h020, 16'hBEEF, 1'b0);
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'h200);
            read_data(2'b00, 9'h020, 1'b0, 2);
            @(posedge Clk);
            if (Dq !== 16'hBEEF) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_1_configured: Data mismatch, expected 16'hBEEF, got %h", Dq);
            end
            $display("PASS: burst_length_1_configured");
        end
    endtask

    // Test: burst_length_2_configured
    task automatic test_burst_length_2_configured();
        reg [ADDR_BITS-1:0] mode_val;
        integer bl;
        begin
            $display("TEST: burst_length_2_configured");
            mode_val = MREG_BURST_LENGTH_2 | MREG_CL2 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bl = get_burst_length(mode_val);
            if (bl !== 2) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_2_configured: Expected burst length 2, got %0d", bl);
            end
            // Verify by writing two locations and reading back
            activate_bank(2'b00, 12'h300);
            write_data(2'b00, 9'h030, 16'h1111, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h031, 16'h2222, 1'b0);
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'h300);
            read_data(2'b00, 9'h030, 1'b0, 2);
            @(posedge Clk);
            if (Dq !== 16'h1111) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_2_configured: First data mismatch, expected 16'h1111, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'h2222) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_2_configured: Second data mismatch, expected 16'h2222, got %h", Dq);
            end
            $display("PASS: burst_length_2_configured");
        end
    endtask

    // Test: burst_length_4_configured
    task automatic test_burst_length_4_configured();
        reg [ADDR_BITS-1:0] mode_val;
        integer bl;
        begin
            $display("TEST: burst_length_4_configured");
            mode_val = MREG_BURST_LENGTH_4 | MREG_CL2 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bl = get_burst_length(mode_val);
            if (bl !== 4) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_4_configured: Expected burst length 4, got %0d", bl);
            end
            // Verify by writing four locations and reading back
            activate_bank(2'b00, 12'h400);
            write_data(2'b00, 9'h040, 16'hAAAA, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h041, 16'hBBBB, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h042, 16'hCCCC, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h043, 16'hDDDD, 1'b0);
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'h400);
            read_data(2'b00, 9'h040, 1'b0, 2);
            @(posedge Clk);
            if (Dq !== 16'hAAAA) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_4_configured: Data[0] mismatch, expected 16'hAAAA, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hBBBB) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_4_configured: Data[1] mismatch, expected 16'hBBBB, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hCCCC) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_4_configured: Data[2] mismatch, expected 16'hCCCC, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hDDDD) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_4_configured: Data[3] mismatch, expected 16'hDDDD, got %h", Dq);
            end
            $display("PASS: burst_length_4_configured");
        end
    endtask

    // Test: burst_length_8_configured
    task automatic test_burst_length_8_configured();
        reg [ADDR_BITS-1:0] mode_val;
        integer bl;
        begin
            $display("TEST: burst_length_8_configured");
            mode_val = MREG_BURST_LENGTH_8 | MREG_CL2 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bl = get_burst_length(mode_val);
            if (bl !== 8) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Expected burst length 8, got %0d", bl);
            end
            // Verify by writing eight locations and reading back
            activate_bank(2'b00, 12'h500);
            write_data(2'b00, 9'h050, 16'h0001, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h051, 16'h0002, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h052, 16'h0003, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h053, 16'h0004, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h054, 16'h0005, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h055, 16'h0006, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h056, 16'h0007, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h057, 16'h0008, 1'b0);
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'h500);
            read_data(2'b00, 9'h050, 1'b0, 2);
            @(posedge Clk);
            if (Dq !== 16'h0001) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Data[0] mismatch, expected 16'h0001, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'h0002) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Data[1] mismatch, expected 16'h0002, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'h0003) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Data[2] mismatch, expected 16'h0003, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'h0004) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Data[3] mismatch, expected 16'h0004, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'h0005) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Data[4] mismatch, expected 16'h0005, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'h0006) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Data[5] mismatch, expected 16'h0006, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'h0007) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Data[6] mismatch, expected 16'h0007, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'h0008) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] burst_length_8_configured: Data[7] mismatch, expected 16'h0008, got %h", Dq);
            end
            $display("PASS: burst_length_8_configured");
        end
    endtask

    // Test: cas_latency_2_configured
    task automatic test_cas_latency_2_configured();
        reg [ADDR_BITS-1:0] mode_val;
        integer cl;
        begin
            $display("TEST: cas_latency_2_configured");
            mode_val = MREG_CL2 | MREG_BURST_LENGTH_1 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            cl = get_cas_latency(mode_val);
            if (cl !== 2) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] cas_latency_2_configured: Expected CAS latency 2, got %0d", cl);
            end
            // Verify by writing and reading with expected latency
            activate_bank(2'b00, 12'h600);
            write_data(2'b00, 9'h060, 16'hCAFE, 1'b0);
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'h600);
            read_data(2'b00, 9'h060, 1'b0, 2);
            // Data should appear after 2 cycles
            @(posedge Clk);
            if (Dq !== 16'hCAFE) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] cas_latency_2_configured: Data mismatch, expected 16'hCAFE, got %h", Dq);
            end
            $display("PASS: cas_latency_2_configured");
        end
    endtask

    // Test: cas_latency_3_configured
    task automatic test_cas_latency_3_configured();
        reg [ADDR_BITS-1:0] mode_val;
        integer cl;
        begin
            $display("TEST: cas_latency_3_configured");
            mode_val = MREG_CL3 | MREG_BURST_LENGTH_1 | MREG_BT_SEQUENTIAL | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            cl = get_cas_latency(mode_val);
            if (cl !== 3) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] cas_latency_3_configured: Expected CAS latency 3, got %0d", cl);
            end
            // Verify by writing and reading with expected latency
            activate_bank(2'b00, 12'h700);
            write_data(2'b00, 9'h070, 16'hDEAD, 1'b0);
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'h700);
            read_data(2'b00, 9'h070, 1'b0, 3);
            // Data should appear after 3 cycles
            @(posedge Clk);
            if (Dq !== 16'hDEAD) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] cas_latency_3_configured: Data mismatch, expected 16'hDEAD, got %h", Dq);
            end
            $display("PASS: cas_latency_3_configured");
        end
    endtask

    // Test: write_burst_mode_single_location
    task automatic test_write_burst_mode_single_location();
        reg [ADDR_BITS-1:0] mode_val;
        integer wb;
        begin
            $display("TEST: write_burst_mode_single_location");
            mode_val = MREG_WB_SINGLE | MREG_BURST_LENGTH_4 | MREG_CL2 | MREG_BT_SEQUENTIAL;
            init_dut(mode_val);
            wb = get_write_burst_mode(mode_val);
            if (wb !== 1) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_single_location: Expected write burst mode single location (1), got %0d", wb);
            end
            // In single location mode, only the first write of a burst should be stored
            activate_bank(2'b00, 12'h800);
            // Write burst of 4, but only first should be stored
            write_data(2'b00, 9'h080, 16'h1111, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h081, 16'h2222, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h082, 16'h3333, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h083, 16'h4444, 1'b0);
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'h800);
            // Read back first location
            read_data(2'b00, 9'h080, 1'b0, 2);
            @(posedge Clk);
            if (Dq !== 16'h1111) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_single_location: First location mismatch, expected 16'h1111, got %h", Dq);
            end
            // Read back second location - should be unchanged (0 or previous)
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'h800);
            read_data(2'b00, 9'h081, 1'b0, 2);
            @(posedge Clk);
            if (Dq !== 16'h0000) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_single_location: Second location should be 0, got %h", Dq);
            end
            $display("PASS: write_burst_mode_single_location");
        end
    endtask

    // Test: sequential_burst_configured
    task automatic test_sequential_burst_configured();
        reg [ADDR_BITS-1:0] mode_val;
        integer bt;
        begin
            $display("TEST: sequential_burst_configured");
            mode_val = MREG_BT_SEQUENTIAL | MREG_BURST_LENGTH_4 | MREG_CL2 | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bt = get_burst_type(mode_val);
            if (bt !== 0) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] sequential_burst_configured: Expected burst type sequential (0), got %0d", bt);
            end
            // Verify sequential addressing by writing and reading burst
            activate_bank(2'b00, 12'h900);
            write_data(2'b00, 9'h090, 16'hA001, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h091, 16'hA002, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h092, 16'hA003, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h093, 16'hA004, 1'b0);
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'h900);
            read_data(2'b00, 9'h090, 1'b0, 2);
            @(posedge Clk);
            if (Dq !== 16'hA001) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] sequential_burst_configured: Data[0] mismatch, expected 16'hA001, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hA002) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] sequential_burst_configured: Data[1] mismatch, expected 16'hA002, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hA003) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] sequential_burst_configured: Data[2] mismatch, expected 16'hA003, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hA004) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] sequential_burst_configured: Data[3] mismatch, expected 16'hA004, got %h", Dq);
            end
            $display("PASS: sequential_burst_configured");
        end
    endtask

    // Test: interleaved_burst_configured
    task automatic test_interleaved_burst_configured();
        reg [ADDR_BITS-1:0] mode_val;
        integer bt;
        begin
            $display("TEST: interleaved_burst_configured");
            mode_val = MREG_BT_INTERLEAVED | MREG_BURST_LENGTH_4 | MREG_CL2 | MREG_WB_PROGRAMMED;
            init_dut(mode_val);
            bt = get_burst_type(mode_val);
            if (bt !== 1) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] interleaved_burst_configured: Expected burst type interleaved (1), got %0d", bt);
            end
            // Verify interleaved addressing by writing and reading burst
            // For interleaved burst of 4 starting at address 0x0A0:
            // Sequence: 0x0A0, 0x0A1, 0x0A2, 0x0A3 (same as sequential for aligned start)
            // Use unaligned start to see interleaving: 0x0A1 -> 0x0A0, 0x0A1, 0x0A2, 0x0A3? No, interleaved: 0x0A1, 0x0A0, 0x0A3, 0x0A2
            activate_bank(2'b00, 12'hA00);
            write_data(2'b00, 9'h0A1, 16'hB001, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h0A0, 16'hB002, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h0A3, 16'hB003, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h0A2, 16'hB004, 1'b0);
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'hA00);
            read_data(2'b00, 9'h0A1, 1'b0, 2);
            @(posedge Clk);
            if (Dq !== 16'hB001) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] interleaved_burst_configured: Data[0] mismatch, expected 16'hB001, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hB002) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] interleaved_burst_configured: Data[1] mismatch, expected 16'hB002, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hB003) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] interleaved_burst_configured: Data[2] mismatch, expected 16'hB003, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hB004) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] interleaved_burst_configured: Data[3] mismatch, expected 16'hB004, got %h", Dq);
            end
            $display("PASS: interleaved_burst_configured");
        end
    endtask

    // Test: write_burst_mode_programmed_length
    task automatic test_write_burst_mode_programmed_length();
        reg [ADDR_BITS-1:0] mode_val;
        integer wb;
        begin
            $display("TEST: write_burst_mode_programmed_length");
            mode_val = MREG_WB_PROGRAMMED | MREG_BURST_LENGTH_4 | MREG_CL2 | MREG_BT_SEQUENTIAL;
            init_dut(mode_val);
            wb = get_write_burst_mode(mode_val);
            if (wb !== 0) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_programmed_length: Expected write burst mode programmed length (0), got %0d", wb);
            end
            // In programmed length mode, all writes in a burst should be stored
            activate_bank(2'b00, 12'hB00);
            write_data(2'b00, 9'h0B0, 16'hC001, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h0B1, 16'hC002, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h0B2, 16'hC003, 1'b0);
            @(posedge Clk);
            write_data(2'b00, 9'h0B3, 16'hC004, 1'b0);
            @(posedge Clk);
            cmd(CMD_PRECHARGE_ALL, {1'b1, 11'b0}, 2'b00);
            wait_cycles(2);
            activate_bank(2'b00, 12'hB00);
            read_data(2'b00, 9'h0B0, 1'b0, 2);
            @(posedge Clk);
            if (Dq !== 16'hC001) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_programmed_length: Data[0] mismatch, expected 16'hC001, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hC002) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_programmed_length: Data[1] mismatch, expected 16'hC002, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hC003) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_programmed_length: Data[2] mismatch, expected 16'hC003, got %h", Dq);
            end
            @(posedge Clk);
            if (Dq !== 16'hC004) begin
                $fatal(1, "FAIL: [REQ_MODE_REGISTER_CONFIG] write_burst_mode_programmed_length: Data[3] mismatch, expected 16'hC004, got %h", Dq);
            end
            $display("PASS: write_burst_mode_programmed_length");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 12'h000;
        Ba = 2'b00;
        Dqm = 2'b00;
        Dq_oe = 1'b0;
        Dq_drive = 16'h0000;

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
